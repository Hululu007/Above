import UIKit

/// The app's cinema-first palette. Colour values are dynamic so the shell can
/// switch between 跟随系统 / 浅色 / 深色 without rebuilding every screen. Each
/// platform keeps one accent colour so a card's origin is readable at a glance.
enum Theme {
    private static func dynamic(dark: UIColor, light: UIColor) -> UIColor {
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

    static let background = skinDynamic(
        dark: UIColor(hex: 0x08080B), light: UIColor(hex: 0xF4F4F7),
        glassDark: UIColor(hex: 0x081210), glassLight: UIColor(hex: 0xF1F7F3)
    )
    // Surfaces stay translucent in both skins. The background must remain
    // visible through cards; opaque black/white cards made the chosen artwork
    // look broken and also made the light mode read as a flat white sheet.
    static let elevated = skinDynamic(
        dark: UIColor(hex: 0x121217, alpha: 0.78), light: UIColor(white: 1, alpha: 0.72),
        glassDark: UIColor(white: 1, alpha: 0.075), glassLight: UIColor(white: 1, alpha: 0.58)
    )
    static let card = skinDynamic(
        dark: UIColor(hex: 0x1A1A21, alpha: 0.84), light: UIColor(white: 1, alpha: 0.84),
        glassDark: UIColor(white: 1, alpha: 0.095), glassLight: UIColor(white: 1, alpha: 0.68)
    )
    static let chip = skinDynamic(
        dark: UIColor(hex: 0x22222B), light: UIColor(hex: 0xEBEBF0),
        glassDark: UIColor(white: 1, alpha: 0.14), glassLight: UIColor(white: 0, alpha: 0.06)
    )
    static let separator = skinDynamic(
        dark: UIColor(white: 1, alpha: 0.08), light: UIColor(white: 0, alpha: 0.08),
        glassDark: UIColor(white: 1, alpha: 0.16), glassLight: UIColor(white: 0, alpha: 0.10)
    )
    static let textPrimary = dynamic(dark: UIColor(white: 1, alpha: 0.96), light: UIColor(hex: 0x111114))
    static let textSecondary = dynamic(dark: UIColor(white: 1, alpha: 0.64), light: UIColor(hex: 0x5A5A64))
    static let textTertiary = dynamic(dark: UIColor(white: 1, alpha: 0.42), light: UIColor(hex: 0x8C8C96))
    static let accent = UIColor { _ in
        if let custom = AppearanceStore.shared.customAccent { return custom }
        return AppearanceStore.shared.visualTheme.isGlass
            ? UIColor(hex: 0xB6F36B)
            : UIColor(hex: 0xFF3B5C)
    }

    static let navBackground = skinDynamic(
        dark: UIColor(hex: 0x1B1B1E).withAlphaComponent(0.96),
        light: UIColor(white: 1, alpha: 0.94),
        glassDark: UIColor(white: 1, alpha: 0.10),
        glassLight: UIColor(white: 1, alpha: 0.58)
    )
    static let navBorder = skinDynamic(
        dark: UIColor(white: 1, alpha: 0.08),
        light: UIColor(white: 0, alpha: 0.08),
        glassDark: UIColor(white: 1, alpha: 0.24),
        glassLight: UIColor(white: 1, alpha: 0.72)
    )
    static let navText = dynamic(dark: UIColor(white: 1, alpha: 0.90),
                                 light: UIColor(hex: 0x2B2B31))
    static let navSelectedBackground = UIColor { traits in
        if let custom = AppearanceStore.shared.customAccent {
            return custom.withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.20 : 0.16)
        }
        let glass = AppearanceStore.shared.visualTheme.isGlass
        if glass {
            return traits.userInterfaceStyle == .dark
                ? UIColor(hex: 0xB6F36B, alpha: 0.22)
                : UIColor(hex: 0x6B8B25, alpha: 0.16)
        }
        return traits.userInterfaceStyle == .dark
            ? UIColor(hex: 0x3A0D12)
            : UIColor(hex: 0xFFE4E9)
    }
    static let navSelectedText = UIColor { traits in
        if let custom = AppearanceStore.shared.customAccent { return custom }
        if AppearanceStore.shared.visualTheme.isGlass {
            return traits.userInterfaceStyle == .dark
                ? UIColor(hex: 0xC9FF7A)
                : UIColor(hex: 0x4F6B18)
        }
        return traits.userInterfaceStyle == .dark
            ? UIColor(hex: 0xFF3B5C)
            : UIColor(hex: 0xD81E43)
    }

    static let douyin = UIColor(hex: 0xFE2C55)
    static let hongguo = UIColor(hex: 0xFF6A1A)
    static let renren = UIColor(hex: 0x2FA8FF)
    static let bili = UIColor(hex: 0xFB7299)
    static let tiktok = UIColor(hex: 0x25F4EE)
    static let tvbox = UIColor(hex: 0x0EA5E9)
    static let dongpian = UIColor(hex: 0x8B5CF6)
    static let fanqie = UIColor(hex: 0xFA541C)
    static let weread = UIColor(hex: 0x1B6FF2)
    static let ximalaya = UIColor(hex: 0xF86442)
    static let xhs = UIColor(hex: 0xFF2442)
    static let kuaishou = UIColor(hex: 0xFF5000)
    static let kanju = UIColor(hex: 0x7C5CFF)
    static let weibo = UIColor(hex: 0xE6162D)
    static let douban = UIColor(hex: 0x2E963D)

    static let corner: CGFloat = 14
    static let posterCorner: CGFloat = 12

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

    static func accent(for mode: String) -> UIColor {
        switch mode {
        case "douyin": return douyin
        case "hongguo": return hongguo
        case "renren": return renren
        case "bili": return bili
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
        default: return accent
        }
    }

    static func name(for mode: String) -> String {
        switch mode {
        case "douyin": return "抖音"
        case "hongguo": return "红果短剧"
        case "renren": return "人人影视"
        case "bili": return "哔哩哔哩"
        case "tiktok": return "TikTok"
        case "tvbox": return "TVBox"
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
        case "tiktok": return "TikTok"
        case "tvbox": return "TVBox"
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
