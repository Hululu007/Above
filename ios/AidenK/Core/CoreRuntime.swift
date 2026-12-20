import Foundation
import UIKit
#if canImport(MyDouyinCore)
import MyDouyinCore
#endif

/// Boots the in-process Go core (`MyDouyinCoreStart`) and hands back the
/// loopback API endpoint. The core carries the real site clients, so the
/// UIKit shell never talks to 抖音/红果/人人 directly.
final class CoreRuntime {
    static let shared = CoreRuntime()

    enum State {
        case idle
        case starting
        case running(CoreEndpoint)
        case failed(String)
    }

    private var state: State = .idle
    private var waiters: [(Result<CoreEndpoint, Error>) -> Void] = []
    private let bootQueue = DispatchQueue(label: "com.aidenk.core.boot", qos: .userInitiated)

    var endpoint: CoreEndpoint? {
        if case .running(let endpoint) = state { return endpoint }
        return nil
    }

    var statusText: String {
        switch state {
        case .idle: return "未启动"
        case .starting: return "正在启动"
        case .running: return "运行中"
        case .failed(let message): return "启动失败：\(message)"
        }
    }

    func start(completion: @escaping (Result<CoreEndpoint, Error>) -> Void) {
        if Thread.isMainThread {
            begin(completion)
        } else {
            DispatchQueue.main.async { self.begin(completion) }
        }
    }

    /// After a failed boot the splash can try again; the Go core has no
    /// partial state to clean up at this point.
    func restart(completion: @escaping (Result<CoreEndpoint, Error>) -> Void) {
        DispatchQueue.main.async {
            if case .running(let endpoint) = self.state {
                completion(.success(endpoint))
                return
            }
            self.state = .idle
            self.waiters = []
            self.begin(completion)
        }
    }

    private func begin(_ completion: @escaping (Result<CoreEndpoint, Error>) -> Void) {
        switch state {
        case .running(let endpoint):
            completion(.success(endpoint))
        case .failed(let message):
            completion(.failure(APIError(message: message)))
        case .starting:
            waiters.append(completion)
        case .idle:
            state = .starting
            waiters.append(completion)
            let deviceName = UIDevice.current.name
            bootQueue.async { [weak self] in
                self?.boot(deviceName: deviceName)
            }
        }
    }

    private func finish(_ result: Result<CoreEndpoint, Error>) {
        DispatchQueue.main.async {
            switch result {
            case .success(let endpoint):
                self.state = .running(endpoint)
            case .failure(let error):
                self.state = .failed(error.localizedDescription)
            }
            let waiters = self.waiters
            self.waiters = []
            waiters.forEach { $0(result) }
        }
    }

    private func boot(deviceName: String) {
        #if canImport(MyDouyinCore)
        do {
            let directories = try Self.directories()
            let config = Self.startConfig(deviceName: deviceName)
            let configData = try JSONSerialization.data(withJSONObject: config, options: [])
            let configJSON = String(decoding: configData, as: UTF8.self)

            let raw = directories.data.withCString { dataPtr in
                directories.cache.withCString { cachePtr in
                    configJSON.withCString { jsonPtr in
                        MyDouyinCoreStart(dataPtr, cachePtr, jsonPtr)
                    }
                }
            }
            guard let raw else {
                finish(.failure(APIError(message: "内核没有返回启动信息")))
                return
            }
            let json = String(cString: raw)
            MyDouyinCoreFreeString(raw)

            guard let data = json.data(using: .utf8) else {
                finish(.failure(APIError(message: "内核启动信息无法解析")))
                return
            }
            let endpoint = try JSONDecoder().decode(CoreEndpoint.self, from: data)
            if !endpoint.startError.isEmpty {
                finish(.failure(APIError(message: endpoint.startError)))
                return
            }
            if let error = waitForHealth(endpoint: endpoint) {
                finish(.failure(error))
            } else {
                finish(.success(endpoint))
            }
        } catch {
            finish(.failure(error))
        }
        #else
        finish(.failure(APIError(message: "本构建没有链接 MyDouyinCore.xcframework")))
        #endif
    }

    /// The core reports its listener before the handlers are warm; poll
    /// /api/v1/health until it answers or gives up.
    private func waitForHealth(endpoint: CoreEndpoint) -> Error? {
        guard let url = URL(string: endpoint.api + "/api/v1/health") else {
            return APIError(message: "内核地址无效")
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.connectionProxyDictionary = [:]
        configuration.timeoutIntervalForRequest = 2
        configuration.waitsForConnectivity = false
        let session = URLSession(configuration: configuration)
        for _ in 0..<25 {
            var request = URLRequest(url: url)
            request.setValue("Bearer \(endpoint.authToken)", forHTTPHeaderField: "Authorization")
            let semaphore = DispatchSemaphore(value: 0)
            var ok = false
            session.dataTask(with: request) { _, response, _ in
                if let http = response as? HTTPURLResponse, http.statusCode == 200 { ok = true }
                semaphore.signal()
            }.resume()
            _ = semaphore.wait(timeout: .now() + 2.5)
            if ok {
                session.invalidateAndCancel()
                return nil
            }
            Thread.sleep(forTimeInterval: 0.3)
        }
        session.invalidateAndCancel()
        return APIError(message: "内核健康检查超时")
    }

    /// The core rejects any dataDir that is not the app's Application Support
    /// root (`os.UserConfigDir()`): it keeps the Douyin profile and cookies
    /// beside hub.json there. Passing a subdirectory makes startup fail.
    private static func directories() throws -> (data: String, cache: String) {
        let manager = FileManager.default
        let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let cache = try manager.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        try manager.createDirectory(at: support, withIntermediateDirectories: true)
        try manager.createDirectory(at: cache, withIntermediateDirectories: true)
        return (support.path, cache.path)
    }

    private static func startConfig(deviceName: String) -> [String: Any] {
        let defaults = UserDefaults.standard
        let key = "Above.core.deviceId"
        let deviceID: String
        if let saved = defaults.string(forKey: key), !saved.isEmpty {
            deviceID = saved
        } else {
            deviceID = UUID().uuidString.lowercased()
            defaults.set(deviceID, forKey: key)
        }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0.0"
        return [
            "deviceId": deviceID,
            "deviceName": deviceName,
            "appVersion": version + "-ios-aggregator",
            "systemProxy": "",
            "enableRemoteWeb": false,
            "apiPort": 0,
            "remotePort": 0
        ]
    }
}
