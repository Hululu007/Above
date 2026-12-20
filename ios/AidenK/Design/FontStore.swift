import UIKit
import CoreText

/// One optional user-selected face for the whole app. The system font stays the
/// default; a picked font only overrides the family, weights are preserved when
/// the family has them. Font files imported from the Files app are copied into
/// Application Support and registered again on every launch.
final class FontStore {
    static let shared = FontStore()
    static let changed = Notification.Name("Above.fontChanged")

    enum ImportError: LocalizedError {
        case badExtension
        case copyFailed
        case unreadable

        var errorDescription: String? {
            switch self {
            case .badExtension: return "只支持 .ttf / .otf / .ttc / .otc 字体文件"
            case .copyFailed: return "字体文件复制失败"
            case .unreadable: return "读不出这个字体，换一个文件试试"
            }
        }
    }

    private enum Keys {
        static let postScriptName = "Above.font.postScriptName"
        static let importedFile = "Above.font.importedFile"
    }

    private let defaults = UserDefaults.standard
    private(set) var postScriptName: String?

    var displayName: String {
        guard let postScriptName,
              let font = UIFont(name: postScriptName, size: 15) else { return "系统字体" }
        return font.familyName
    }

    private init() {
        if let path = defaults.string(forKey: Keys.importedFile) {
            registerSilently(URL(fileURLWithPath: path))
        }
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
            defaults.removeObject(forKey: Keys.importedFile)
        }
        NotificationCenter.default.post(name: FontStore.changed, object: self)
    }

    /// Copies a picked font into Application Support, registers it for this
    /// process and selects it. Returns the family name for the confirmation.
    @discardableResult
    func importFont(from url: URL) throws -> String {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }

        let ext = url.pathExtension.lowercased()
        guard ["ttf", "otf", "ttc", "otc"].contains(ext) else { throw ImportError.badExtension }

        let folder = Self.fontFolder()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = folder.appendingPathComponent("imported-\(UUID().uuidString).\(ext)")
        do {
            try FileManager.default.copyItem(at: url, to: destination)
        } catch {
            throw ImportError.copyFailed
        }

        registerSilently(destination)
        guard let name = Self.postScriptName(for: destination),
              UIFont(name: name, size: 15) != nil else {
            try? FileManager.default.removeItem(at: destination)
            throw ImportError.unreadable
        }

        defaults.set(destination.path, forKey: Keys.importedFile)
        setFont(postScriptName: name)
        return UIFont(name: name, size: 15)?.familyName ?? name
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

    private func registerSilently(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        var error: Unmanaged<CFError>?
        _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
    }

    private static func postScriptName(for url: URL) -> String? {
        let attributes: [CFString: Any] = [kCTFontURLAttribute: url]
        let descriptor = CTFontDescriptorCreateWithAttributes(attributes as CFDictionary)
        guard let raw = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) else { return nil }
        return raw as? String
    }

    private static func fontFolder() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Above", isDirectory: true)
            .appendingPathComponent("Fonts", isDirectory: true)
    }
}
