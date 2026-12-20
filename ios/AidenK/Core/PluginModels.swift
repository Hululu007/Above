import Foundation

/// One installed or built-in plugin, from `GET /api/v1/plugins`.
struct PluginInfo: Decodable {
    let id: String
    let name: String?
    let label: String?
    let version: String?
    let group: String?
    let accentColor: String?
    let isVertical: Bool?
    let builtin: Bool?
    let capabilities: [String]?
    let iconUrl: String?
    let layout: String?

    var title: String {
        let label = (self.label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !label.isEmpty { return label }
        let name = (self.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? id : name
    }

    var supportsSearch: Bool {
        guard let capabilities else { return true }
        return capabilities.contains("search")
    }
}

struct PluginsReply: Decodable {
    let plugins: [PluginInfo]?
}

/// One card of `GET /api/v1/plugins/market`.
struct MarketPlugin: Decodable {
    let id: String
    let label: String?
    let description: String?
    let author: String?
    let version: String?
    let installedVersion: String?
    let state: String?
    let group: String?
    let accentColor: String?
    let capabilities: [String]?
    let tags: [String]?
    let official: Bool?
    let iconUrl: String?

    var title: String {
        let label = (self.label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return label.isEmpty ? id : label
    }

    var isInstalled: Bool { state == "installed" }
    var hasUpdate: Bool { state == "update_available" }
}

struct PluginMarketReply: Decodable {
    let plugins: [MarketPlugin]?
}

struct PluginInstallReply: Decodable {
    let ok: Bool?
    let plugin: PluginInfo?
}
