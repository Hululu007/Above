import UIKit

/// The app's cinema-first palette. Colour values are dynamic so the shell can
/// switch between 跟随系统 / 浅色 / 深色 without rebuilding every screen. Each
/// platform keeps one accent colour so a card's origin is readable at a glance.
enum Theme {
    private static func dynamic(light: UIColor, dark: UIColor) -> UIColor {
        UIColor { traits in traits.userInterfaceStyle == .dark ? dark : light }
    }

    /// Skin-aware dynamic colour. 曜石 stays matte and near-black; 液态玻璃
    /// lifts the same surface into a translucent pane over the shared artwork.
    private static func skinDynamic(
        dark: UIColor,
        light: UIColor,
        glassDark: UIColor? = nil,
        glassLight: UIColor? = nil
    ) -> UIColor {
        UIColor { traits in
            let glass = AppearanceStore.shared.visualTheme.isGlass
            let isDark = traits.userInterfaceStyle == .dark
            if glass {
                return isDark ? (glassDark ?? dark) : (glassLight ?? light)
            }
            return isDark ? dark : light
        }
    }

    // MARK: - MyDouyin canvas & surfaces
    // Porcelain light / Black Hole dark. The shared artwork remains available
    // underneath, so the surfaces are opaque enough to read like MyDouyin cards
    // but not a flat pure black or pure white slab.
    static let background = skinDynamic(
        dark: UIColor(hex: 0x000000), light: UIColor(hex: 0xF5F7FB),
        glassDark: UIColor(hex: 0x07100F), glassLight: UIColor(hex: 0xF1F7F3)
    )
    static let elevated = skinDynamic(
        dark: UIColor(hex: 0x15161C, alpha: 0.96), light: UIColor(hex: 0xFFFFFF, alpha: 0.96),
        glassDark: UIColor(white: 1, alpha: 0.075), glassLight: UIColor(white: 1, alpha: 0.58)
    )
    static let card = skinDynamic(
        dark: UIColor(hex: 0x1F2028, alpha: 0.96), light: UIColor(hex: 0xEDF1F7, alpha: 0.96),
        glassDark: UIColor(white: 1, alpha: 0.095), glassLight: UIColor(white: 1, alpha: 0.68)
    )
    static let chip = skinDynamic(
        dark: UIColor(hex: 0x181920), light: UIColor(hex: 0xE4E7EE),
        glassDark: UIColor(white: 1, alpha: 0.14), glassLight: UIColor(white: 0, alpha: 0.06)
    )
    static let separator = skinDynamic(
        dark: UIColor(white: 1, alpha: 0.10), light: UIColor(hex: 0x0F172A, alpha: 0.08),
        glassDark: UIColor(white: 1, alpha: 0.16), glassLight: UIColor(white: 0, alpha: 0.10)
    )
    static let textPrimary = dynamic(
        light: UIColor(hex: 0x11141E, alpha: 0.94),
        dark: UIColor(white: 1, alpha: 0.94)
    )
    static let textSecondary = dynamic(
        light: UIColor(hex: 0x11141E, alpha: 0.58),
        dark: UIColor(white: 1, alpha: 0.58)
    )
    static let textTertiary = dynamic(
        light: UIColor(hex: 0x11141E, alpha: 0.40),
        dark: UIColor(white: 1, alpha: 0.36)
    )
    static let cardShadow = dynamic(
        light: UIColor(hex: 0x0F172A, alpha: 0.09),
        dark: UIColor.clear
    )

    static let appAccent = UIColor { _ in
        if let custom = AppearanceStore.shared.customAccent { return custom }
        return Theme.douyin
    }

    static let navBackground = skinDynamic(
        dark: UIColor(hex: 0x15161C, alpha: 0.94),
        light: UIColor(white: 1, alpha: 0.94),
        glassDark: UIColor(white: 1, alpha: 0.10),
        glassLight: UIColor(white: 1, alpha: 0.58)
    )
    static let navBorder = skinDynamic(
        dark: UIColor(white: 1, alpha: 0.10),
        light: UIColor(hex: 0x0F172A, alpha: 0.08),
        glassDark: UIColor(white: 1, alpha: 0.24),
        glassLight: UIColor(white: 1, alpha: 0.72)
    )
    static let navText = dynamic(light: UIColor(hex: 0x11141E, alpha: 0.88),
                                 dark: UIColor(white: 1, alpha: 0.90))
    static let navSelectedBackground = UIColor { traits in
        let base = AppearanceStore.shared.customAccent ?? Theme.douyin
        return base.withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.18 : 0.12)
    }
    static let navSelectedText = UIColor { _ in
        AppearanceStore.shared.customAccent ?? Theme.douyin
    }

    static let douyin = dynamic(light: UIColor(hex: 0xE61F47), dark: UIColor(hex: 0xFE2C55))
    static let hongguo = dynamic(light: UIColor(hex: 0xE23D2D), dark: UIColor(hex: 0xFF4D3D))
    static let renren = dynamic(light: UIColor(hex: 0x006CE0), dark: UIColor(hex: 0x0A84FF))
    static let bili = dynamic(light: UIColor(hex: 0xD64371), dark: UIColor(hex: 0xFB7299))
    static let youtube = dynamic(light: UIColor(hex: 0xD9002B), dark: UIColor(hex: 0xFF284D))
    static let tiktok = dynamic(light: UIColor(hex: 0x008A82), dark: UIColor(hex: 0x25F4EE))
    static let tvbox = dynamic(light: UIColor(hex: 0x6242E6), dark: UIColor(hex: 0x8B6FFF))
    static let live = dynamic(light: UIColor(hex: 0x059669), dark: UIColor(hex: 0x10B981))
    static let dongpian = dynamic(light: UIColor(hex: 0x6D4AFF), dark: UIColor(hex: 0x9B7CFF))
    static let fanqie = dynamic(light: UIColor(hex: 0xDC4410), dark: UIColor(hex: 0xFA541C))
    static let weread = dynamic(light: UIColor(hex: 0x1B6FF2), dark: UIColor(hex: 0x4C9AFF))
    static let ximalaya = dynamic(light: UIColor(hex: 0xD94E2C), dark: UIColor(hex: 0xF86442))
    static let xhs = dynamic(light: UIColor(hex: 0xE61E3C), dark: UIColor(hex: 0xFF2442))
    static let kuaishou = dynamic(light: UIColor(hex: 0xE64A00), dark: UIColor(hex: 0xFF5000))
    static let kanju = dynamic(light: UIColor(hex: 0x6242E6), dark: UIColor(hex: 0x7C5CFF))
    static let weibo = dynamic(light: UIColor(hex: 0xD61A22), dark: UIColor(hex: 0xE6162D))
    static let douban = dynamic(light: UIColor(hex: 0x2E963D), dark: UIColor(hex: 0x41C95A))

    static let corner: CGFloat = 14
    static let posterCorner: CGFloat = 14


    /// i短剧 uses a calmer scale than a stock UIKit screen: body copy sits one
    /// point above the old Above sizes, while very large display headings are
    /// pulled back so the page title does not overpower cards.
    private static func scaled(_ size: CGFloat) -> CGFloat {
        switch size {
        case 28...: return (size * 0.76).rounded()
        case 22..<28: return (size * 0.84).rounded()
        case ...17: return size + 1
        default: return size
        }
    }

    static func font(ofSize size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        FontStore.shared.font(size: scaled(size), weight: weight)
    }

    /// MyDouyin's fixed design-system sizes, bypassing the Above compact scale.
    static func exactFont(ofSize size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        FontStore.shared.font(size: size, weight: weight)
    }

    static func accent(for mode: String) -> UIColor {
        switch mode {
        case "douyin": return douyin
        case "hongguo": return hongguo
        case "renren": return renren
        case "bili": return bili
        case "youtube": return youtube
        case "live": return live
        case "tiktok": return tiktok
        case "tvbox": return tvbox
        case "dongpian": return dongpian
        case "fanqie": return fanqie
        case "weread": return weread
        case "ximalaya": return ximalaya
        case "xhs": return xhs
        case "kuaishou": return kuaishou
        case "kanju": return kanju
        case "weibo": return weibo
        case "douban": return douban
        default: return appAccent
        }
    }

    static func name(for mode: String) -> String {
        switch mode {
        case "douyin": return "抖音"
        case "hongguo": return "红果短剧"
        case "renren": return "人人视频"
        case "bili": return "哔哩哔哩"
        case "youtube": return "YouTube"
        case "live": return "聚合直播"
        case "tiktok": return "TikTok"
        case "tvbox": return "TVBox 影视"
        case "dongpian": return "懂片帝"
        case "fanqie": return "番茄小说"
        case "weread": return "微信读书"
        case "ximalaya": return "喜马拉雅"
        case "xhs": return "小红书"
        case "kuaishou": return "快手"
        case "kanju": return "看剧AI"
        case "weibo": return "微博"
        case "douban": return "豆瓣"
        default: return PlatformCatalog.shared.title(for: mode) ?? mode
        }
    }

    static func shortName(for mode: String) -> String {
        switch mode {
        case "douyin": return "抖音"
        case "hongguo": return "红果"
        case "renren": return "人人"
        case "bili": return "B站"
        case "youtube": return "YouTube"
        case "live": return "直播"
        case "tiktok": return "TikTok"
        case "tvbox": return "影视"
        case "dongpian": return "懂片帝"
        case "fanqie": return "番茄"
        case "weread": return "微信读书"
        case "ximalaya": return "喜马拉雅"
        case "xhs": return "小红书"
        case "kuaishou": return "快手"
        case "kanju": return "看剧AI"
        case "weibo": return "微博"
        case "douban": return "豆瓣"
        default: return mode
        }
    }
}

extension UIColor {
    convenience init(hex: Int, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// `#RRGGBB` persistence for the custom accent colour. Dynamic colours are
    /// resolved against the current trait collection before serialising.
    var aboveHexString: String {
        let resolved = resolvedColor(with: UITraitCollection.current)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard resolved.getRed(&r, green: &g, blue: &b, alpha: &a) else { return "#FF3B5C" }
        return String(format: "#%02X%02X%02X",
                      Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }

    static func fromHexString(_ string: String) -> UIColor? {
        var raw = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("#") { raw.removeFirst() }
        guard raw.count == 6, let value = Int(raw, radix: 16) else { return nil }
        return UIColor(hex: value)
    }
}

extension UIView {
    func pinToEdges(of view: UIView, insets: UIEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: insets.left),
            trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -insets.right),
            topAnchor.constraint(equalTo: view.topAnchor, constant: insets.top),
            bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -insets.bottom)
        ])
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

/// A one-line status message that fades away, used instead of alerts for
/// lightweight confirmations (登录成功、已清除缓存).
func showToast(_ text: String, in view: UIView) {
    let label = UILabel()
    label.text = text
    label.font = Theme.font(ofSize: 14, weight: .medium)
    label.textColor = .white
    label.textAlignment = .center
    label.numberOfLines = 2
    label.backgroundColor = UIColor(white: 0.1, alpha: 0.94)
    label.layer.cornerRadius = 18
    label.layer.masksToBounds = true
    label.alpha = 0
    label.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(label)
    NSLayoutConstraint.activate([
        label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        label.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -44),
        label.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, multiplier: 0.8),
        label.heightAnchor.constraint(greaterThanOrEqualToConstant: 36)
    ])
    label.layoutMargins = UIEdgeInsets(top: 8, left: 18, bottom: 8, right: 18)
    UIView.animate(withDuration: 0.2) { label.alpha = 1 }
    UIView.animate(withDuration: 0.25, delay: 1.6, options: []) {
        label.alpha = 0
    } completion: { _ in
        label.removeFromSuperview()
    }
}

/// Builds the small vertical gradient used behind poster captions.
func makeBottomShadow(height: CGFloat = 90) -> CAGradientLayer {
    let gradient = CAGradientLayer()
    gradient.colors = [UIColor.clear.cgColor, UIColor(white: 0, alpha: 0.82).cgColor]
    gradient.locations = [0, 1]
    gradient.startPoint = CGPoint(x: 0.5, y: 0)
    gradient.endPoint = CGPoint(x: 0.5, y: 1)
    gradient.frame = CGRect(x: 0, y: 0, width: 1, height: height)
    return gradient
}

extension Notification.Name {
    static let aidenkAuthChanged = Notification.Name("Above.authChanged")
    static let abovePlatformsChanged = Notification.Name("Above.platformsChanged")
}
