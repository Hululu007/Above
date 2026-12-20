import UIKit

enum AppearanceMode: String, CaseIterable {
    case system
    case light
    case dark

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var style: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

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

    var lightColors: [UIColor] {
        switch self {
        case .deepSpace:
            return [UIColor(hex: 0xF7F7FA), UIColor(hex: 0xE9E9F2), UIColor(hex: 0xF7F7FA)]
        case .midnight:
            return [UIColor(hex: 0xEFF5FF), UIColor(hex: 0xDCE8FA), UIColor(hex: 0xF6F9FF)]
        case .dusk:
            return [UIColor(hex: 0xFBF3FF), UIColor(hex: 0xF0E3FA), UIColor(hex: 0xFFF8FF)]
        case .ember:
            return [UIColor(hex: 0xFFF7EF), UIColor(hex: 0xF7E8D7), UIColor(hex: 0xFFFBF6)]
        case .black:
            return [UIColor(hex: 0xFFFFFF), UIColor(hex: 0xF2F2F5), UIColor(hex: 0xFFFFFF)]
        }
    }
}

/// Persists the app background, colour mode and typography. The shell owns one
/// `ThemeBackgroundView`, so every page can stay transparent and the chosen
/// background shows through.
final class AppearanceStore {
    static let shared = AppearanceStore()
    static let changed = Notification.Name("Above.appearanceChanged")

    private enum Keys {
        static let preset = "Above.appearance.preset"
        static let mode = "Above.appearance.mode"
        static let dim = "Above.appearance.dim"
        static let blur = "Above.appearance.blur"
    }

    private let defaults = UserDefaults.standard
    private let photoURL: URL

    private(set) var preset: BackgroundPreset
    private(set) var mode: AppearanceMode
    private(set) var photo: UIImage?
    private(set) var dim: CGFloat
    private(set) var blur: CGFloat

    var usesPhoto: Bool { photo != nil }
    var summary: String {
        let background = photo != nil ? "自定义图片" : preset.title
        return "\(mode.title) · \(background)"
    }

    private init() {
        let raw = defaults.string(forKey: Keys.preset) ?? BackgroundPreset.deepSpace.rawValue
        preset = BackgroundPreset(rawValue: raw) ?? .deepSpace
        let modeRaw = defaults.string(forKey: Keys.mode) ?? AppearanceMode.dark.rawValue
        mode = AppearanceMode(rawValue: modeRaw) ?? .dark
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

    func setMode(_ value: AppearanceMode) {
        mode = value
        defaults.set(value.rawValue, forKey: Keys.mode)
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
        dim = min(max(value, 0), 0.82)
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
        mode = .dark
        photo = nil
        dim = 0.30
        blur = 0
        try? FileManager.default.removeItem(at: photoURL)
        defaults.set(preset.rawValue, forKey: Keys.preset)
        defaults.set(mode.rawValue, forKey: Keys.mode)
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
/// blur and dim so text stays readable in both colour modes.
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
        isOpaque = false
        backgroundColor = .clear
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

        vignette.startPoint = CGPoint(x: 0.5, y: 0)
        vignette.endPoint = CGPoint(x: 0.5, y: 1)
        vignette.locations = [0, 0.26, 0.62, 1]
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

    override func didMoveToWindow() {
        super.didMoveToWindow()
        apply()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        apply()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        vignette.frame = bounds
        imageView.frame = bounds
        blurView.frame = bounds
        dimView.frame = bounds
    }

    /// Re-applies the current preset, photo, dim and blur. The shell calls this
    /// explicitly when the appearance changes so changing a background is
    /// visible immediately, even while the settings sheet is still on screen.
    func refresh() {
        apply()
    }

    private func apply() {
        let store = AppearanceStore.shared
        let light = traitCollection.userInterfaceStyle == .light
        let colors = light ? store.preset.lightColors : store.preset.colors
        gradient.colors = colors.map { $0.resolvedColor(with: traitCollection).cgColor }

        if let photo = store.photo {
            imageView.image = photo
            imageView.isHidden = false
        } else {
            imageView.image = nil
            imageView.isHidden = true
        }

        blurView.effect = UIBlurEffect(style: light ? .systemUltraThinMaterialLight : .systemUltraThinMaterialDark)
        blurView.alpha = min(1, store.blur / 24)
        blurView.isHidden = store.blur < 0.5

        dimView.backgroundColor = light ? .white : .black
        // A light theme used to paint a nearly opaque white sheet over the
        // chosen photo/gradient. Keep only a soft scrim so the background is
        // actually visible; 暗度 = 0 means no scrim at all.
        dimView.alpha = light ? min(0.40, max(0, store.dim * 0.55)) : store.dim
        vignette.colors = [
            (light ? UIColor(white: 1, alpha: 0.12) : UIColor(white: 0, alpha: 0.34)).cgColor,
            UIColor.clear.cgColor,
            UIColor.clear.cgColor,
            (light ? UIColor(white: 1, alpha: 0.20) : UIColor(white: 0, alpha: 0.62)).cgColor
        ]
    }
}
