import UIKit

/// One optional user-selected face for the whole app. The system font stays the
/// default; a picked font only overrides the family, weights are preserved when
/// the family has them.
final class FontStore {
    static let shared = FontStore()
    static let changed = Notification.Name("Above.fontChanged")

    private enum Keys {
        static let postScriptName = "Above.font.postScriptName"
    }

    private let defaults = UserDefaults.standard
    private(set) var postScriptName: String?

    var displayName: String {
        guard let postScriptName,
              let font = UIFont(name: postScriptName, size: 15) else { return "系统字体" }
        return font.familyName
    }

    private init() {
        postScriptName = defaults.string(forKey: Keys.postScriptName)
    }

    func setFont(postScriptName name: String?) {
        let clean = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let clean, !clean.isEmpty, UIFont(name: clean, size: 15) != nil {
            postScriptName = clean
            defaults.set(clean, forKey: Keys.postScriptName)
        } else {
            postScriptName = nil
            defaults.removeObject(forKey: Keys.postScriptName)
        }
        NotificationCenter.default.post(name: FontStore.changed, object: self)
    }

    func reset() {
        setFont(postScriptName: nil)
    }

    func font(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        guard let postScriptName,
              let base = UIFont(name: postScriptName, size: size) else {
            return .systemFont(ofSize: size, weight: weight)
        }
        let traits: [UIFontDescriptor.TraitKey: Any] = [.weight: weight.rawValue]
        let weighted = base.fontDescriptor.addingAttributes([.traits: traits])
        return UIFont(descriptor: weighted, size: size) ?? base
    }
}
