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
    /// Web platforms open the site's official mobile page inside the app. They
    /// have no core mode yet, so they are kept out of feed/search aggregation.
    let webURL: URL?

    var isWeb: Bool { webURL != nil }

    init(id: String, title: String, tagline: String, defaultChannel: String, accent: UIColor,
         isPlugin: Bool, supportsSearch: Bool, iconURL: String?, webURL: URL? = nil) {
        self.id = id
        self.title = title
        self.tagline = tagline
        self.defaultChannel = defaultChannel
        self.accent = accent
        self.isPlugin = isPlugin
        self.supportsSearch = supportsSearch
        self.iconURL = iconURL
        self.webURL = webURL
    }

    static let builtins: [AppPlatform] = [
        // MyDouyin's built-in order first: people should see the same first
        // row of services as the reference app. Above-only sites follow below.
        AppPlatform(id: "douyin", title: "抖音", tagline: "短视频、精选长视频与直播",
                    defaultChannel: "recommend", accent: Theme.douyin,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "tiktok", title: "TikTok", tagline: "For You · 字幕译中 · 海外代理隔离",
                    defaultChannel: "foryou", accent: Theme.tiktok,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "hongguo", title: "红果短剧", tagline: "免登录看真人短剧与漫剧",
                    defaultChannel: "recommend", accent: Theme.hongguo,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "bili", title: "哔哩哔哩", tagline: "App / 网页双推荐 · 分段弹幕",
                    defaultChannel: "home", accent: Theme.bili,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "youtube", title: "YouTube", tagline: "纯原生硬解 · 双语字幕与章节",
                    defaultChannel: "home", accent: Theme.youtube,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "renren", title: "人人视频", tagline: "美剧、韩剧、日剧、电影与动漫",
                    defaultChannel: "home", accent: Theme.renren,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "tvbox", title: "TVBox 影视", tagline: "订阅源、网盘与 M3U 直播",
                    defaultChannel: "discover", accent: Theme.tvbox,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "live", title: "聚合直播", tagline: "虎牙、斗鱼、B 站、抖音四平台同播",
                    defaultChannel: "live", accent: Theme.live,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "fanqie", title: "番茄小说", tagline: "免登录直读免费章节与听书",
                    defaultChannel: "discover", accent: Theme.fanqie,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "ximalaya", title: "喜马拉雅", tagline: "有声书与播客 · 后台常驻续播",
                    defaultChannel: "home", accent: Theme.ximalaya,
                    isPlugin: false, supportsSearch: true, iconURL: nil),

        // Above-only built-ins and web fallbacks. They stay after the shared
        // MyDouyin set so the first screen reads identically.
        AppPlatform(id: "dongpian", title: "懂片帝", tagline: "影视聚合",
                    defaultChannel: "home", accent: Theme.dongpian,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "weread", title: "微信读书", tagline: "出版书与笔记",
                    defaultChannel: "shelf", accent: Theme.weread,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "xhs", title: "小红书", tagline: "笔记与视频",
                    defaultChannel: "explore", accent: Theme.xhs,
                    isPlugin: false, supportsSearch: true, iconURL: nil),
        AppPlatform(id: "kuaishou", title: "快手", tagline: "网页登录 · 短视频",
                    defaultChannel: "home", accent: Theme.kuaishou,
                    isPlugin: false, supportsSearch: false, iconURL: nil,
                    webURL: URL(string: "https://www.kuaishou.com/")),
        AppPlatform(id: "kanju", title: "看剧AI", tagline: "网页登录 · 影视",
                    defaultChannel: "home", accent: Theme.kanju,
                    isPlugin: false, supportsSearch: false, iconURL: nil,
                    webURL: URL(string: "https://www.kanju2.ai/")),
        AppPlatform(id: "weibo", title: "微博", tagline: "网页登录 · 热点",
                    defaultChannel: "home", accent: Theme.weibo,
                    isPlugin: false, supportsSearch: false, iconURL: nil,
                    webURL: URL(string: "https://m.weibo.cn/")),
        AppPlatform(id: "douban", title: "豆瓣", tagline: "网页登录 · 书影音",
                    defaultChannel: "home", accent: Theme.douban,
                    isPlugin: false, supportsSearch: false, iconURL: nil,
                    webURL: URL(string: "https://m.douban.com/"))
    ]
}

/// Keeps the platform list in one place so 首页、搜索、详情 know about newly
/// installed plugins without each screen asking `/api/v1/modes` on its own.
final class PlatformCatalog {
    static let shared = PlatformCatalog()

    private(set) var platforms: [AppPlatform] = AppPlatform.builtins
    private var refreshing = false
    private var officialInstallTried = false
    private var bundledInstallTried = false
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
                var installedIDs: Set<String> = []
                if case .success(let installed) = pluginResult {
                    builtin = Set(installed.filter { $0.builtin == true }.map { $0.id })
                    installedIDs = Set(installed.compactMap { $0.id })
                }
                let changed = self.apply(modes, builtinIDs: builtin)
                self.finish(changed)

                // 小红书 ships inside the core as an official seed, but unlike
                // 懂片帝/微信读书 it is mounted on demand. Pull that seed once so
                // the platform is really built in for a fresh install.
                if !self.officialInstallTried, !installedIDs.contains("xhs") {
                    self.officialInstallTried = true
                    CoreAPI.shared.installMarketPlugin(id: "xhs") { _ in
                        self.refresh()
                    }
                }
                if !self.bundledInstallTried, !installedIDs.contains("com.kanju2.video") {
                    self.bundledInstallTried = true
                    self.installBundledKanju()
                }
            }
        }
    }

    /// 看剧AI ships as an i短剧 plugin. Keep the package in the app bundle,
    /// convert it once on first launch, and then treat it like any other mode.
    private func installBundledKanju() {
        guard let url = Bundle.main.url(forResource: "kanju", withExtension: "idjplugin"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data),
              let object = raw as? [String: Any],
              IDJPluginConverter.looksLikeIDJ(object),
              let bundle = try? IDJPluginConverter.bundleData(from: object) else { return }
        CoreAPI.shared.installPlugin(bundleData: bundle) { [weak self] _ in
            self?.refresh()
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
            let platform = AppPlatform(
                id: mode.id,
                title: title,
                tagline: group,
                defaultChannel: "home",
                accent: Self.color(mode.accentColor) ?? Theme.appAccent,
                isPlugin: true,
                supportsSearch: caps.isEmpty || caps.contains("search"),
                iconURL: Self.clean(mode.id).map { "/api/v1/modes/\($0)/icon" }
            )
            // A plugin with the same name replaces its web fallback (看剧AI).
            if let index = next.firstIndex(where: { $0.isWeb && $0.title == title }) {
                next[index] = platform
            } else {
                next.append(platform)
            }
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
