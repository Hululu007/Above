import UIKit

/// The app's dark, cinema-first palette. One accent per platform so a card's
/// origin is readable at a glance.
enum Theme {
    static let background = UIColor(hex: 0x08080B)
    static let elevated = UIColor(hex: 0x121217)
    static let card = UIColor(hex: 0x1A1A21)
    static let chip = UIColor(hex: 0x22222B)
    static let separator = UIColor(white: 1, alpha: 0.08)
    static let textPrimary = UIColor(white: 1, alpha: 0.96)
    static let textSecondary = UIColor(white: 1, alpha: 0.64)
    static let textTertiary = UIColor(white: 1, alpha: 0.42)
    static let accent = UIColor(hex: 0xFF3B5C)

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

    static let corner: CGFloat = 14
    static let posterCorner: CGFloat = 12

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
    label.font = .systemFont(ofSize: 14, weight: .medium)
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
