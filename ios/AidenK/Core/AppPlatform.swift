import UIKit

/// One platform on the home bar: the three bundled sites plus whatever plugins
/// are installed in the core.
struct AppPlatform {
    let id: String
    let title: String
    let tagline: String
    let defaultChannel: String
    let accent: UIColor
    let isPlugin: Bool
    let supportsSearch: Bool
    let iconURL: String?

    static let builtins: [AppPlatform] = [
        AppPlatform(id: "douyin", title: "抖音", tagline: "短视频热榜",
                    defaultChannel: "recommend", accent: Theme.douyin,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "hongguo", title: "红果短剧", tagline: "刷剧不停",
                    defaultChannel: "recommend", accent: Theme.hongguo,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "renren", title: "人人影视", tagline: "精选剧集",
                    defaultChannel: "home", accent: Theme.renren,
                    isPlugin: false, supportsSearch: true, iconURL: nil)
    ]
}

/// Keeps the platform list in one place so 首页、搜索、详情 know about newly
/// installed plugins without each screen asking `/api/v1/modes` on its own.
final class PlatformCatalog {
    static let shared = PlatformCatalog()

    private(set) var platforms: [AppPlatform] = AppPlatform.builtins
    private var refreshing = false
    private var waiters: [() -> Void] = []

    private init() {}

    func platform(for id: String) -> AppPlatform? {
        platforms.first { $0.id == id }
    }

    func title(for id: String) -> String? {
        platform(for: id)?.title
    }

    /// Re-reads `/api/v1/modes`. Callbacks run on the main queue, and a change
    /// posts `.abovePlatformsChanged` so the home bar can rebuild itself.
    func refresh(completion: (() -> Void)? = nil) {
        if Thread.isMainThread {
            begin(completion)
        } else {
            DispatchQueue.main.async { self.begin(completion) }
        }
    }

    private func begin(_ completion: (() -> Void)?) {
        if let completion { waiters.append(completion) }
        guard !refreshing else { return }
        refreshing = true
        CoreAPI.shared.modes { [weak self] result in
            guard let self else { return }
            var modes: [ModeInfo] = []
            if case .success(let list) = result { modes = list }
            // Builtin plugins ship inside the core (懂片帝、微信读书…). Only
            // plugins the user actually added should become extra platforms.
            CoreAPI.shared.installedPlugins { pluginResult in
                var builtin: Set<String> = []
                if case .success(let installed) = pluginResult {
                    builtin = Set(installed.filter { $0.builtin == true }.map { $0.id })
                }
                let changed = self.apply(modes, builtinIDs: builtin)
                self.finish(changed)
            }
        }
    }

    private func finish(_ changed: Bool) {
        refreshing = false
        let waiters = self.waiters
        self.waiters = []
        waiters.forEach { $0() }
        if changed {
            NotificationCenter.default.post(name: .abovePlatformsChanged, object: nil)
        }
    }

    private func apply(_ modes: [ModeInfo], builtinIDs: Set<String>) -> Bool {
        var next = AppPlatform.builtins
        let known = Set(next.map { $0.id })
        for mode in modes {
            guard mode.isPlugin == true, mode.ready != false, !known.contains(mode.id) else { continue }
            guard !builtinIDs.contains(mode.id) else { continue }
            let title = Self.clean(mode.label) ?? Self.clean(mode.name) ?? mode.id
            let group = Self.groupTitle(mode.group)
            let caps = mode.capabilities ?? []
            next.append(AppPlatform(
                id: mode.id,
                title: title,
                tagline: group,
                defaultChannel: "home",
                accent: Self.color(mode.accentColor) ?? Theme.accent,
                isPlugin: true,
                supportsSearch: caps.isEmpty || caps.contains("search"),
                iconURL: Self.clean(mode.id).map { "/api/v1/modes/\($0)/icon" }
            ))
        }
        let old = platforms
        platforms = next
        guard old.count == next.count else { return true }
        for (a, b) in zip(old, next) {
            if a.id != b.id || a.title != b.title || a.tagline != b.tagline || a.supportsSearch != b.supportsSearch {
                return true
            }
        }
        return false
    }

    private static func clean(_ value: String?) -> String? {
        let text = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private static func groupTitle(_ group: String?) -> String {
        switch group {
        case "live_hub": return "插件 · 直播"
        case "reading", "novel": return "插件 · 阅读"
        case "video_community": return "插件 · 社区"
        case "hongguo": return "插件 · 短剧"
        default: return "插件平台"
        }
    }

    private static func color(_ raw: String?) -> UIColor? {
        guard var text = clean(raw) else { return nil }
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = Int(text, radix: 16) else { return nil }
        return UIColor(hex: value)
    }
}
