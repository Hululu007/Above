import Foundation

struct PluginSubscription: Codable, Equatable {
    let url: String
    let addedAt: Date
}

/// Local list of subscription index URLs. The entry is intentionally kept
/// separate from plugin packages: a subscription only tells Above where to
/// discover plugins and updates.
final class SubscriptionStore {
    static let shared = SubscriptionStore()

    private let key = "Above.plugin.subscriptions"
    private let defaults = UserDefaults.standard
    private(set) var items: [PluginSubscription] = []

    private init() {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([PluginSubscription].self, from: data) else {
            return
        }
        items = decoded
    }

    /// Returns an error message, or nil when the link was added.
    func add(_ raw: String) -> String? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host?.isEmpty == false else {
            return "请输入完整的 http(s) 订阅链接"
        }
        guard !items.contains(where: { $0.url == text }) else {
            return "这个订阅已经在列表里了"
        }
        items.insert(PluginSubscription(url: text, addedAt: Date()), at: 0)
        save()
        return nil
    }

    func remove(at index: Int) {
        guard items.indices.contains(index) else { return }
        items.remove(at: index)
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: key)
    }
}
