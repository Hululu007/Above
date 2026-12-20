import Foundation

/// Where the Go core listens, as `MyDouyinCoreStart` returns it.
struct CoreEndpoint: Decodable {
    let apiBaseUrl: String?
    let mediaBaseUrl: String?
    let remoteWebUrl: String?
    let token: String?
    let error: String?

    var api: String { apiBaseUrl ?? "" }
    var media: String { mediaBaseUrl ?? "" }
    var authToken: String { token ?? "" }
    var startError: String { error ?? "" }
}

struct ModeInfo: Decodable {
    let id: String
    let name: String?
    let label: String?
    let group: String?
    let accentColor: String?
    let isVertical: Bool?
    let ready: Bool?
    let signedIn: Bool?
    let needsLogin: Bool?
    let capabilities: [String]?
    let isPlugin: Bool?
}

struct ModesReply: Decodable { let modes: [ModeInfo]? }
struct ChannelsReply: Decodable { let channels: [ChannelTab]? }

struct ChannelTab: Decodable {
    let id: String
    let title: String
    let kind: String?
}

struct MediaCard: Decodable {
    let source: String
    let id: String
    let title: String?
    let subtitle: String?
    let author: String?
    let authorId: String?
    let cover: String?
    let coverFormat: String?
    let aspect: String?
    let badge: String?
    let score: String?
    let durationSec: Int?
    let progressSec: Int?
    let episode: Int?
    let totalEpisodes: Int?
    let ref: Int64?
    let isLive: Bool?
    let isVertical: Bool?
    let watchedAt: String?

    var displayTitle: String { (title?.isEmpty == false ? title! : subtitle) ?? "未命名" }
    var identity: String { "\(source)|\(id)" }
    var platformName: String { Theme.name(for: source) }
    var progress: Double {
        guard let total = durationSec, total > 0, let played = progressSec, played > 0 else { return 0 }
        return min(1, Double(played) / Double(total))
    }
}

struct Shelf: Decodable {
    let id: String?
    let title: String?
    let aspect: String?
    let items: [MediaCard]?
    let hasMore: Bool?
    let cursor: String?
}

struct FilterOption: Decodable { let value: String; let label: String }
struct FilterGroup: Decodable { let key: String; let label: String; let options: [FilterOption]? }

struct FeedPage: Decodable {
    let hero: MediaCard?
    let shelves: [Shelf]?
    let items: [MediaCard]?
    let filters: [FilterGroup]?
    let nextCursor: String?
    let hasMore: Bool?
}

struct Episode: Decodable {
    let index: Int
    let id: String?
    let title: String?
    let ref: Int64?
    let durationSec: Int?
    let url: String?
    let watched: Bool?
}

struct Route: Decodable {
    let id: String?
    let name: String?
    let episodes: [Episode]?
}

struct Detail: Decodable {
    let card: MediaCard?
    let description: String?
    let tags: [String]?
    let year: String?
    let area: String?
    let actors: [String]?
    let routes: [Route]?
    let resumeRouteId: String?
    let resumeEpisodeIndex: Int?
    let resumePositionSec: Int?
    let related: [MediaCard]?
    let canCollect: Bool?
    let collected: Bool?
}

struct PlaySession: Decodable {
    let sessionId: String?
    let source: String?
    let id: String?
    let title: String?
    let subtitle: String?
    let author: String?
    let cover: String?
    let description: String?
    let isLive: Bool?
    let isVertical: Bool?
    let aspectRatio: Double?
    let streamUrl: String?
    let streamType: String?
    let headers: [String: String]?
    let audioUrl: String?
    let durationSec: Int?
    let resumePositionSec: Int?
    let qualities: [Quality]?
    let routes: [RouteRef]?
    let episodes: [Episode]?
    let currentEpisodeIndex: Int?
    let subtitles: [Subtitle]?
}

struct Quality: Decodable { let id: String?; let label: String?; let active: Bool? }
struct RouteRef: Decodable { let id: String?; let name: String?; let active: Bool?; let episodes: [Episode]? }
struct Subtitle: Decodable { let id: String?; let label: String?; let lang: String?; let url: String?; let format: String? }

struct SearchSection: Decodable {
    let source: String
    let kind: String?
    let label: String?
    let items: [MediaCard]?
    let error: String?
    let errorCode: String?
    let nextCursor: String?
}

struct SearchReply: Decodable { let sections: [SearchSection]? }

struct AuthState: Decodable {
    let signedIn: Bool?
    let account: String?
    let canQr: Bool?
    let canImport: Bool?
    let multiAccount: Bool?
}

struct AuthStatusReply: Decodable { let modes: [String: AuthState]? }

struct QRStart: Decodable {
    let sessionId: String?
    let qrUrl: String?
    let userCode: String?
    let verificationUrl: String?
    let expiresInSec: Int?
    let pollIntervalSec: Int?
    let hint: String?
}

struct QRPoll: Decodable {
    let qrUrl: String?
    let slowDown: Bool?
    let status: String?
    let account: String?
    let message: String?
}

/// The core's error body: {"error":{"code":…,"message":…}}.
struct CoreErrorBody: Decodable {
    struct Detail: Decodable {
        let code: String?
        let message: String?
        let action: String?
    }
    let error: Detail?
}

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
