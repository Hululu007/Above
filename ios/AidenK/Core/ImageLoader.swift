import UIKit
import ObjectiveC

/// Cover loader for the core's image proxy: memory cache, deduplicated
/// in-flight requests, and cancellation when a cell is reused.
final class ImageLoader {
    static let shared = ImageLoader()

    private let cache = NSCache<NSString, UIImage>()
    private let session: URLSession
    private var inFlight: [String: [(UIImage?) -> Void]] = [:]
    private let stateQueue = DispatchQueue(label: "com.aidenk.image.state")

    private init() {
        cache.countLimit = 600
        cache.totalCostLimit = 120 * 1024 * 1024
        let configuration = URLSessionConfiguration.default
        configuration.connectionProxyDictionary = [:]
        configuration.timeoutIntervalForRequest = 25
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.urlCache = URLCache(memoryCapacity: 40 * 1024 * 1024, diskCapacity: 200 * 1024 * 1024, directory: nil)
        session = URLSession(configuration: configuration)
    }

    func configure(endpoint: CoreEndpoint) {}

    @discardableResult
    func load(url: URL, completion: @escaping (UIImage?) -> Void) -> URLSessionDataTask? {
        let key = url.absoluteString as NSString
        if let cached = cache.object(forKey: key) {
            completion(cached)
            return nil
        }
        var shouldStart = false
        stateQueue.sync {
            if var waiters = inFlight[url.absoluteString] {
                waiters.append(completion)
                inFlight[url.absoluteString] = waiters
            } else {
                inFlight[url.absoluteString] = [completion]
                shouldStart = true
            }
        }
        guard shouldStart else { return nil }

        let task = session.dataTask(with: url) { [weak self] data, _, _ in
            guard let self else { return }
            var decoded: UIImage?
            if let data, let image = UIImage(data: data) {
                decoded = image
                self.cache.setObject(image, forKey: key, cost: data.count)
            }
            var waiters: [(UIImage?) -> Void] = []
            self.stateQueue.sync {
                waiters = self.inFlight[url.absoluteString] ?? []
                self.inFlight[url.absoluteString] = nil
            }
            DispatchQueue.main.async {
                waiters.forEach { $0(decoded) }
            }
        }
        task.resume()
        return task
    }

    func clear() {
        cache.removeAllObjects()
        URLCache.shared.removeAllCachedResponses()
    }
}

private var imageTaskKey: UInt8 = 0

extension UIImageView {
    private var imageTask: URLSessionDataTask? {
        get { objc_getAssociatedObject(self, &imageTaskKey) as? URLSessionDataTask }
        set {
            imageTask?.cancel()
            objc_setAssociatedObject(self, &imageTaskKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    /// Loads `url`, cancelling whatever this view was loading before.
    func setImage(_ url: URL?, placeholder: UIImage? = nil) {
        imageTask = nil
        image = placeholder
        guard let url else { return }
        imageTask = ImageLoader.shared.load(url: url) { [weak self] loaded in
            guard let self, let loaded else { return }
            self.image = loaded
        }
    }
}
