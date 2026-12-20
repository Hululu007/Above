import UIKit

enum BackgroundPreset: String, CaseIterable {
    case deepSpace
    case midnight
    case dusk
    case ember
    case black

    var title: String {
        switch self {
        case .deepSpace: return "深空"
        case .midnight: return "午夜蓝"
        case .dusk: return "暮色紫"
        case .ember: return "暖棕"
        case .black: return "纯黑"
        }
    }

    var colors: [UIColor] {
        switch self {
        case .deepSpace:
            return [UIColor(hex: 0x08080B), UIColor(hex: 0x171120), UIColor(hex: 0x08080B)]
        case .midnight:
            return [UIColor(hex: 0x050B16), UIColor(hex: 0x0B1D36), UIColor(hex: 0x04070D)]
        case .dusk:
            return [UIColor(hex: 0x150A1E), UIColor(hex: 0x2A1030), UIColor(hex: 0x08060C)]
        case .ember:
            return [UIColor(hex: 0x1A110B), UIColor(hex: 0x2C1A12), UIColor(hex: 0x0A0705)]
        case .black:
            return [UIColor(hex: 0x000000), UIColor(hex: 0x050505), UIColor(hex: 0x000000)]
        }
    }
}

/// Persists the app background. The shell owns one `ThemeBackgroundView`, so
/// every page can stay transparent and the chosen background shows through.
final class AppearanceStore {
    static let shared = AppearanceStore()
    static let changed = Notification.Name("Above.appearanceChanged")

    private enum Keys {
        static let preset = "Above.appearance.preset"
        static let dim = "Above.appearance.dim"
        static let blur = "Above.appearance.blur"
    }

    private let defaults = UserDefaults.standard
    private let photoURL: URL

    private(set) var preset: BackgroundPreset
    private(set) var photo: UIImage?
    private(set) var dim: CGFloat
    private(set) var blur: CGFloat

    var usesPhoto: Bool { photo != nil }
    var summary: String { photo != nil ? "自定义图片" : preset.title }

    private init() {
        let raw = defaults.string(forKey: Keys.preset) ?? BackgroundPreset.deepSpace.rawValue
        preset = BackgroundPreset(rawValue: raw) ?? .deepSpace
        let storedDim = defaults.object(forKey: Keys.dim) as? Double
        let storedBlur = defaults.object(forKey: Keys.blur) as? Double
        dim = CGFloat(storedDim ?? 0.30)
        blur = CGFloat(storedBlur ?? 0)
        photoURL = AppearanceStore.makePhotoURL()
        photo = UIImage(contentsOfFile: photoURL.path)
    }

    func setPreset(_ value: BackgroundPreset) {
        preset = value
        photo = nil
        try? FileManager.default.removeItem(at: photoURL)
        defaults.set(value.rawValue, forKey: Keys.preset)
        notify()
    }

    func setPhoto(_ image: UIImage) {
        let prepared = AppearanceStore.downscaled(image)
        guard let data = prepared.jpegData(compressionQuality: 0.9) else { return }
        try? data.write(to: photoURL, options: .atomic)
        photo = prepared
        notify()
    }

    func removePhoto() {
        photo = nil
        try? FileManager.default.removeItem(at: photoURL)
        notify()
    }

    func setDim(_ value: CGFloat) {
        dim = min(max(value, 0.08), 0.82)
        defaults.set(Double(dim), forKey: Keys.dim)
        notify()
    }

    func setBlur(_ value: CGFloat) {
        blur = min(max(value, 0), 30)
        defaults.set(Double(blur), forKey: Keys.blur)
        notify()
    }

    func reset() {
        preset = .deepSpace
        photo = nil
        dim = 0.30
        blur = 0
        try? FileManager.default.removeItem(at: photoURL)
        defaults.set(preset.rawValue, forKey: Keys.preset)
        defaults.set(0.30, forKey: Keys.dim)
        defaults.set(0, forKey: Keys.blur)
        notify()
    }

    private func notify() {
        NotificationCenter.default.post(name: AppearanceStore.changed, object: self)
    }

    private static func makePhotoURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = base.appendingPathComponent("Above", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("appearance-background.jpg")
    }

    private static func downscaled(_ image: UIImage) -> UIImage {
        let maxSide: CGFloat = 2400
        let side = max(image.size.width, image.size.height)
        guard side > maxSide else { return image }
        let scale = maxSide / side
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

/// Full-screen background: preset gradient or picked photo, with adjustable
/// blur and dim so text stays readable.
final class ThemeBackgroundView: UIView {
    private let gradient = CAGradientLayer()
    private let imageView = UIImageView()
    private let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let dimView = UIView()
    private let vignette = CAGradientLayer()
    private var observer: NSObjectProtocol?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        clipsToBounds = true

        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.locations = [0, 0.52, 1]
        layer.addSublayer(gradient)

        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        addSubview(imageView)

        blurView.isUserInteractionEnabled = false
        addSubview(blurView)

        dimView.isUserInteractionEnabled = false
        addSubview(dimView)

        vignette.colors = [
            UIColor(white: 0, alpha: 0.34).cgColor,
            UIColor.clear.cgColor,
            UIColor.clear.cgColor,
            UIColor(white: 0, alpha: 0.62).cgColor
        ]
        vignette.locations = [0, 0.26, 0.62, 1]
        vignette.startPoint = CGPoint(x: 0.5, y: 0)
        vignette.endPoint = CGPoint(x: 0.5, y: 1)
        layer.addSublayer(vignette)

        observer = NotificationCenter.default.addObserver(
            forName: AppearanceStore.changed,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.apply()
        }
        apply()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        vignette.frame = bounds
        imageView.frame = bounds
        blurView.frame = bounds
        dimView.frame = bounds
    }

    private func apply() {
        let store = AppearanceStore.shared
        gradient.colors = store.preset.colors.map(\.cgColor)

        if let photo = store.photo {
            imageView.image = photo
            imageView.isHidden = false
        } else {
            imageView.image = nil
            imageView.isHidden = true
        }

        blurView.alpha = min(1, store.blur / 24)
        blurView.isHidden = store.blur < 0.5
        dimView.backgroundColor = .black
        dimView.alpha = store.dim
    }
}
