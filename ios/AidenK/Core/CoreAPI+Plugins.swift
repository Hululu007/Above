import Foundation

extension CoreAPI {

    // MARK: - Modes

    func modes(completion: @escaping (Result<[ModeInfo], Error>) -> Void) {
        get("/api/v1/modes", as: ModesReply.self) { result in
            completion(result.map { $0.modes ?? [] })
        }
    }

    // MARK: - Plugins

    func installedPlugins(completion: @escaping (Result<[PluginInfo], Error>) -> Void) {
        get("/api/v1/plugins", as: PluginsReply.self) { result in
            completion(result.map { $0.plugins ?? [] })
        }
    }

    func pluginMarket(completion: @escaping (Result<[MarketPlugin], Error>) -> Void) {
        get("/api/v1/plugins/market", as: PluginMarketReply.self) { result in
            completion(result.map { $0.plugins ?? [] })
        }
    }

    /// `bundleData` is the JSON bundle `PluginBundleBuilder` assembles from a
    /// `.zip` / `.mdp` archive (or passes through when already assembled).
    func installPlugin(bundleData: Data, completion: @escaping (Result<PluginInfo?, Error>) -> Void) {
        send(path: "/api/v1/plugins", method: "POST", rawBody: bundleData) { result in
            switch result {
            case .success(let data):
                do {
                    let reply = try JSONDecoder().decode(PluginInstallReply.self, from: data)
                    completion(.success(reply.plugin))
                } catch {
                    completion(.failure(APIError(message: "插件安装结果无法解析")))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    func installMarketPlugin(id: String, completion: @escaping (Result<PluginInfo?, Error>) -> Void) {
        post("/api/v1/plugins/market/\(id)/install", json: [String: Any](), as: PluginInstallReply.self) { result in
            completion(result.map { $0.plugin })
        }
    }

    func removePlugin(id: String, completion: @escaping (Result<Void, Error>) -> Void) {
        send(path: "/api/v1/plugins/\(id)", method: "DELETE") { result in
            switch result {
            case .success: completion(.success(()))
            case .failure(let error): completion(.failure(error))
            }
        }
    }
}

/// Small async helper for the plugin screens: run a few core calls and only
/// fire when all of them came back.
final class DispatchGroupLite {
    private let group = DispatchGroup()

    func enter() { group.enter() }
    func leave() { group.leave() }
    func notify(_ block: @escaping () -> Void) { group.notify(queue: .main, execute: block) }
}
