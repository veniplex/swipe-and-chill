import Foundation

// The JSON shapes of the web API, see web/src/lib/types.ts.

nonisolated enum MediaType: String, Codable, Sendable {
    case movie, tv
}

/// `like` = watch it, `skip` = not tonight, `seen` = already seen.
nonisolated enum Decision: String, Codable, Sendable, CaseIterable {
    case skip, seen, like
}

nonisolated struct ResultCard: Codable, Hashable, Identifiable, Sendable {
    let tmdbID: Int
    let mediaType: MediaType
    let title: String
    let overview: String
    let posterUrl: URL?
    let backdropUrl: URL?
    let year: Int?
    let genres: [String]
    let rating: Double
    let matchScore: Int
    let tmdbUrl: URL?

    /// A movie and a series can share a TMDB id, so the key includes the type.
    var id: String { "\(mediaType.rawValue):\(tmdbID)" }

    enum CodingKeys: String, CodingKey {
        case tmdbID = "id"
        case mediaType, title, overview, posterUrl, backdropUrl, year, genres, rating, matchScore, tmdbUrl
    }
}

nonisolated struct StreamingProvider: Codable, Hashable, Identifiable, Sendable {
    let id: Int
    let name: String
    let logo: URL?
}

nonisolated struct TitleDetail: Codable, Sendable {
    let title: String
    let overview: String
    let posterUrl: URL?
    let backdropUrl: URL?
    let year: Int?
    let rating: Double
    let runtime: Int?
    let genres: [String]
    let providers: [StreamingProvider]
    let watchUrl: URL?
    let trailerUrl: URL?
    let tmdbUrl: URL
    // Older servers don't send these.
    let tagline: String?
    let voteCount: Int?
    let certification: String?
    let seasons: Int?
    /// Directors of a movie, creators of a series.
    let makers: [String]?
    let cast: [CastMember]?
    let originalTitle: String?
    let countries: [String]?
    /// Such as "2024-03-14".
    let releasedOn: String?
    let similar: [SimilarTitle]?

    struct CastMember: Codable, Hashable, Identifiable, Sendable {
        let id: Int
        let name: String
        let role: String
        let photo: URL?
    }

    struct SimilarTitle: Codable, Hashable, Sendable {
        let id: Int
        let mediaType: MediaType
        let title: String
        let posterUrl: URL?
    }

    var releaseDate: Date? { releasedOn.flatMap { try? Date($0, strategy: .iso8601.year().month().day()) } }
}

nonisolated enum MatchKind: String, Codable, Sendable {
    case final, close
}

nonisolated struct Outcome: Codable, Hashable, Sendable {
    /// `empty`: nothing on TMDB fits everyone's wishes.
    enum Kind: String, Codable, Sendable {
        case final, close, empty
    }

    let kind: Kind
    let items: [ResultCard]
    /// The time ran out, so the most liked title won.
    var timeUp: Bool?

    static let empty = Outcome(kind: .empty, items: [])
}

nonisolated struct SessionFilters: Codable, Hashable, Sendable {
    var providers: [Int]
    var region = "DE"
    /// Minutes until the most liked title wins, in rooms only.
    var timeLimit: Int?
}

nonisolated struct RoomPlayer: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let isHost: Bool
    let isOnline: Bool
    let isMe: Bool
    let isReady: Bool
    let swiped: Int
}

/// Everything needed to draw a room. Computed on the server.
nonisolated struct RoomState: Codable, Hashable, Sendable {
    enum Phase: String, Codable, Sendable {
        case lobby, preferences, swiping, finished
    }

    let code: String
    let phase: Phase
    let roundId: String?
    let filters: SessionFilters
    let players: [RoomPlayer]
    let cards: [ResultCard]
    /// Keys of the cards this player has already swiped.
    var swiped: [String]
    let outcome: Outcome?
    /// When the time is up, in milliseconds.
    let endsAt: Int?

    var end: Date? { endsAt.map { Date(timeIntervalSince1970: Double($0) / 1000) } }
    var me: RoomPlayer? { players.first(where: \.isMe) }
}
