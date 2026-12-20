import Foundation

/// One destination that the floating navigation can show. The page index is
/// fixed by the shell; the preference only decides visibility and order.
struct NavItem: Equatable {
    let id: String
    let title: String
    let pageIndex: Int
}

enum NavCatalog {
    static let all: [NavItem] = [
        NavItem(id: "discover", title: "发现", pageIndex: 0),
        NavItem(id: "search", title: "搜索", pageIndex: 1),
        NavItem(id: "library", title: "片库", pageIndex: 2),
        NavItem(id: "resources", title: "资源", pageIndex: 3),
        NavItem(id: "music", title: "音乐", pageIndex: 4),
        NavItem(id: "me", title: "我的", pageIndex: 5)
    ]

    static let defaultIDs = ["discover", "search", "library", "resources", "me"]

    static func item(_ id: String) -> NavItem? {
        all.first { $0.id == id }
    }
}

/// Navigation visibility and ordering. All six pages stay alive in the shell;
/// the user may pin any number of them (the pill scrolls only when space runs
/// out on a narrow phone).
final class NavPreferences {
    static let shared = NavPreferences()
    static let changed = Notification.Name("Above.navPreferencesChanged")

    private enum Keys {
        static let custom = "Above.nav.customEnabled"
        static let order = "Above.nav.visibleOrder"
    }

    private let defaults = UserDefaults.standard
    private(set) var customEnabled: Bool
    private(set) var visibleIDs: [String]

    /// 自定义导航内容已经从设置里移除；壳只使用固定的默认入口。
    var visibleItems: [NavItem] {
        NavCatalog.defaultIDs.compactMap { NavCatalog.item($0) }
    }

    var canSelectMore: Bool { visibleIDs.count < NavCatalog.all.count }

    private init() {
        customEnabled = defaults.bool(forKey: Keys.custom)
        let stored = defaults.stringArray(forKey: Keys.order) ?? NavCatalog.defaultIDs
        visibleIDs = Self.sanitize(stored)
    }

    func setCustomEnabled(_ enabled: Bool) {
        customEnabled = enabled
        if !enabled {
            visibleIDs = NavCatalog.defaultIDs
        }
        defaults.set(enabled, forKey: Keys.custom)
        defaults.set(visibleIDs, forKey: Keys.order)
        notify()
    }

    /// Adds or removes one destination. Removing the last visible item is
    /// refused so the pill can never become an empty bar; there is no upper
    /// limit now that the pill can size itself for all six destinations.
    @discardableResult
    func toggle(_ id: String) -> Bool {
        guard customEnabled, NavCatalog.item(id) != nil else { return false }
        if let index = visibleIDs.firstIndex(of: id) {
            guard visibleIDs.count > 1 else { return false }
            visibleIDs.remove(at: index)
        } else {
            visibleIDs.append(id)
        }
        persist()
        return true
    }

    func setVisible(_ ids: [String]) {
        visibleIDs = Self.sanitize(ids)
        persist()
    }

    func move(from: Int, to: Int) {
        guard visibleIDs.indices.contains(from) else { return }
        var next = visibleIDs
        let value = next.remove(at: from)
        next.insert(value, at: min(max(to, 0), next.count))
        visibleIDs = Self.sanitize(next)
        persist()
    }

    func reset() {
        customEnabled = false
        visibleIDs = NavCatalog.defaultIDs
        defaults.set(false, forKey: Keys.custom)
        defaults.set(visibleIDs, forKey: Keys.order)
        notify()
    }

    private func persist() {
        defaults.set(visibleIDs, forKey: Keys.order)
        notify()
    }

    private func notify() {
        NotificationCenter.default.post(name: NavPreferences.changed, object: self)
    }

    private static func sanitize(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for id in ids where NavCatalog.item(id) != nil && !seen.contains(id) {
            seen.insert(id)
            out.append(id)
        }
        if out.isEmpty { out = NavCatalog.defaultIDs }
        return out
    }
}
