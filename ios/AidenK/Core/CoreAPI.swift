import Foundation

/// Typed client for the Go core's loopback API. Every request carries the
/// bearer token `MyDouyinCoreStart` handed back.
final class CoreAPI {
    static let shared = CoreAPI()

    private let lock = NSLock()
    private var endpointStorage: CoreEndpoint?
    private let session: URLSession

    private init() {
        let configuration = URLSessionConfiguration.default
        configuration.connectionProxyDictionary = [:]
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration)
    }

    var endpoint: CoreEndpoint? {
        lock.lock()
        defer { lock.unlock() }
        return endpointStorage
    }

    func configure(_ endpoint: CoreEndpoint) {
        lock.lock()
        endpointStorage = endpoint
        lock.unlock()
        ImageLoader.shared.configure(endpoint: endpoint)
    }

    var isReady: Bool { endpoint != nil }

    // MARK: - URL helpers

    private func baseURL() -> URL? {
        guard let endpoint, let url = URL(string: endpoint.api) else { return nil }
        return url
    }

    func makeURL(path: String, query: [String: String] = [:]) -> URL? {
        guard let endpoint else { return nil }
        var base = endpoint.api
        if base.hasSuffix("/") { base.removeLast() }
        guard var components = URLComponents(string: base + path) else { return nil }
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return components.url
    }

    /// Cover addresses the sites return are remote; the core proxies them with
    /// the right Referer, user agent and HEIC decoding. Add the token so a
    /// plain URLSession can fetch the result.
    func imageURL(raw: String?, source: String) -> URL? {
        guard var text = raw, !text.isEmpty else { return nil }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("//") { text = "https:" + text }
        guard let endpoint = self.endpoint else {
            guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" else { return nil }
            return url
        }

        // Core-relative paths: plugin icons (`/api/v1/modes/x/icon`) and the
        // image proxy itself. The token rides along so URLSession can read them.
        if text.hasPrefix("/") {
            var base = endpoint.api
            if base.hasSuffix("/") { base.removeLast() }
            var absolute = base + text
            if !absolute.contains("token=") {
                absolute += absolute.contains("?") ? "&token=\(endpoint.authToken)" : "?token=\(endpoint.authToken)"
            }
            return URL(string: absolute)
        }

        guard let parsed = URL(string: text), let scheme = parsed.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }

        if let coreHost = URL(string: endpoint.api)?.host, parsed.host == coreHost {
            // Already a core URL: make sure the token is on it.
            if parsed.absoluteString.contains("/api/v1/image"), !parsed.absoluteString.contains("token=") {
                var components = URLComponents(url: parsed, resolvingAgainstBaseURL: false)
                var items = components?.queryItems ?? []
                items.append(URLQueryItem(name: "token", value: endpoint.authToken))
                components?.queryItems = items
                return components?.url ?? parsed
            }
            return parsed
        }

        var base = endpoint.api
        if base.hasSuffix("/") { base.removeLast() }
        guard var components = URLComponents(string: base + "/api/v1/image") else { return parsed }
        components.queryItems = [
            URLQueryItem(name: "url", value: text),
            URLQueryItem(name: "source", value: source),
            URLQueryItem(name: "token", value: endpoint.authToken)
        ]
        return components.url
    }

    /// Resolves a media address that the core returned relative to its media base.
    func mediaURL(_ raw: String?) -> URL? {
        guard let raw, !raw.isEmpty else { return nil }
        if raw.hasPrefix("http://") || raw.hasPrefix("https://") { return URL(string: raw) }
        guard let endpoint else { return nil }
        var base = endpoint.media.isEmpty ? endpoint.api : endpoint.media
        if base.hasSuffix("/"), raw.hasPrefix("/") { base.removeLast() }
        return URL(string: base + raw)
    }

    // MARK: - Transport

    func send(path: String,
                      method: String = "GET",
                      query: [String: String] = [:],
                      json: Any? = nil,
                      rawBody: Data? = nil,
                      completion: @escaping (Result<Data, Error>) -> Void) {
        guard let endpoint else {
            completion(.failure(APIError(message: "内核还没有启动")))
            return
        }
        guard let url = makeURL(path: path, query: query) else {
            completion(.failure(APIError(message: "接口地址无效")))
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(endpoint.authToken)", forHTTPHeaderField: "Authorization")
        request.setValue("Above/2.0 (iOS)", forHTTPHeaderField: "User-Agent")
        if let json {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONSerialization.data(withJSONObject: json, options: [])
        } else if let rawBody {
            request.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = rawBody
        }
        session.dataTask(with: request) { data, response, error in
            if let error {
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }
            guard let http = response as? HTTPURLResponse, let data else {
                DispatchQueue.main.async { completion(.failure(APIError(message: "内核没有返回数据"))) }
                return
            }
            guard (200..<300).contains(http.statusCode) else {
                var message = "请求失败（HTTP \(http.statusCode)）"
                if let body = try? JSONDecoder().decode(CoreErrorBody.self, from: data),
                   let detail = body.error?.message, !detail.isEmpty {
                    message = detail
                }
                DispatchQueue.main.async { completion(.failure(APIError(message: message))) }
                return
            }
            DispatchQueue.main.async { completion(.success(data)) }
        }.resume()
    }

    func get<T: Decodable>(_ path: String,
                                   query: [String: String] = [:],
                                   as type: T.Type,
                                   completion: @escaping (Result<T, Error>) -> Void) {
        send(path: path, query: query) { result in
            switch result {
            case .success(let data):
                do {
                    completion(.success(try JSONDecoder().decode(T.self, from: data)))
                } catch {
                    completion(.failure(APIError(message: "数据解析失败：\(error.localizedDescription)")))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    func post<T: Decodable>(_ path: String,
                                    json: Any,
                                    as type: T.Type,
                                    completion: @escaping (Result<T, Error>) -> Void) {
        send(path: path, method: "POST", json: json) { result in
            switch result {
            case .success(let data):
                if data.isEmpty {
                    completion(.failure(APIError(message: "内核没有返回内容")))
                    return
                }
                do {
                    completion(.success(try JSONDecoder().decode(T.self, from: data)))
                } catch {
                    completion(.failure(APIError(message: "数据解析失败：\(error.localizedDescription)")))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    // MARK: - Endpoints

    func modes(completion: @escaping (Result<[ModeInfo], Error>) -> Void) {
        get("/api/v1/modes", as: ModesReply.self) { result in
            completion(result.map { $0.modes ?? [] })
        }
    }

    func channels(mode: String, completion: @escaping (Result<[ChannelTab], Error>) -> Void) {
        get("/api/v1/modes/\(mode)/channels", as: ChannelsReply.self) { result in
            completion(result.map { $0.channels ?? [] })
        }
    }

    func feed(mode: String,
              channel: String,
              cursor: String? = nil,
              completion: @escaping (Result<FeedPage, Error>) -> Void) {
        var query = ["channel": channel]
        if let cursor, !cursor.isEmpty { query["cursor"] = cursor }
        get("/api/v1/modes/\(mode)/feed", query: query, as: FeedPage.self, completion: completion)
    }

    func detail(mode: String, id: String, completion: @escaping (Result<Detail, Error>) -> Void) {
        get("/api/v1/modes/\(mode)/detail", query: ["id": id], as: Detail.self, completion: completion)
    }

    func play(mode: String,
              id: String,
              episodeIndex: Int,
              routeId: String? = nil,
              completion: @escaping (Result<PlaySession, Error>) -> Void) {
        var body: [String: Any] = [
            "source": mode,
            "id": id,
            "episodeIndex": episodeIndex
        ]
        if let routeId, !routeId.isEmpty { body["routeId"] = routeId }
        post("/api/v1/play", json: body, as: PlaySession.self, completion: completion)
    }

    func closePlay(id: String) {
        send(path: "/api/v1/play/\(id)", method: "DELETE") { _ in }
    }

    func saveProgress(mode: String,
                      id: String,
                      episodeIndex: Int,
                      positionSec: Int,
                      durationSec: Int,
                      card: MediaCard) {
        let body: [String: Any] = [
            "source": mode,
            "id": id,
            "episodeIndex": episodeIndex,
            "positionSec": positionSec,
            "durationSec": durationSec,
            "card": [
                "source": card.source,
                "id": card.id,
                "title": card.title ?? "",
                "cover": card.cover ?? "",
                "author": card.author ?? "",
                "durationSec": card.durationSec ?? 0
            ]
        ]
        send(path: "/api/v1/play/progress", method: "POST", json: body) { _ in }
    }

    /// Only the platforms this app shows are queried: the core's `mode=all`
    /// would also drag in every other mode it ships with.
    func search(text: String, modes requested: [String], completion: @escaping (Result<[SearchSection], Error>) -> Void) {
        let modes = requested.isEmpty ? ["douyin", "hongguo", "renren"] : requested
        var collected: [String: SearchSection] = [:]
        var remaining = modes.count
        var lastError: Error?

        for mode in modes {
            get("/api/v1/search", query: ["q": text, "mode": mode], as: SearchReply.self) { result in
                switch result {
                case .success(let reply):
                    let section = reply.sections?.first { $0.source == mode } ?? reply.sections?.first
                    if let section {
                        collected[mode] = section
                    } else {
                        collected[mode] = SearchSection(source: mode, kind: nil, label: nil, items: [],
                                                        error: nil, errorCode: nil, nextCursor: nil)
                    }
                case .failure(let error):
                    lastError = error
                    collected[mode] = SearchSection(source: mode, kind: nil, label: nil, items: [],
                                                    error: error.localizedDescription,
                                                    errorCode: nil, nextCursor: nil)
                }
                remaining -= 1
                guard remaining == 0 else { return }
                let sections = modes.compactMap { collected[$0] }
                if sections.contains(where: { !($0.items ?? []).isEmpty }) {
                    completion(.success(sections))
                } else if let lastError, sections.allSatisfy({ ($0.error ?? "").isEmpty }) {
                    completion(.failure(lastError))
                } else {
                    completion(.success(sections))
                }
            }
        }
    }

    func authStatus(completion: @escaping (Result<[String: AuthState], Error>) -> Void) {
        get("/api/v1/auth/status", as: AuthStatusReply.self) { result in
            completion(result.map { $0.modes ?? [:] })
        }
    }

    func qrStart(mode: String, completion: @escaping (Result<QRStart, Error>) -> Void) {
        post("/api/v1/auth/\(mode)/qr/start", json: [:], as: QRStart.self, completion: completion)
    }

    func qrPoll(mode: String, sessionId: String, completion: @escaping (Result<QRPoll, Error>) -> Void) {
        get("/api/v1/auth/\(mode)/qr/poll", query: ["sessionId": sessionId], as: QRPoll.self, completion: completion)
    }

    func importCookies(mode: String,
                       cookies: String,
                       completion: @escaping (Result<AuthState, Error>) -> Void) {
        guard let data = cookies.data(using: .utf8) else {
            completion(.failure(APIError(message: "Cookie 文本无效")))
            return
        }
        send(path: "/api/v1/auth/\(mode)/import", method: "POST", rawBody: data) { result in
            switch result {
            case .success(let data):
                do {
                    completion(.success(try JSONDecoder().decode(AuthState.self, from: data)))
                } catch {
                    completion(.failure(APIError(message: "登录结果无法解析")))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    func logout(mode: String, completion: @escaping (Result<Void, Error>) -> Void) {
        send(path: "/api/v1/auth/\(mode)/logout", method: "POST", json: [:]) { result in
            completion(result.map { _ in () })
        }
    }
}
