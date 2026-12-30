import Foundation

/// A failure reported by the server, with a stable code such as `room_full`.
nonisolated struct APIError: Error, Equatable {
    let status: Int
    let code: String
}

nonisolated enum ErrorText {
    static func message(for error: any Error) -> String {
        guard let error = error as? APIError else {
            return text("No connection. Check your internet and try again.")
        }
        return switch error.code {
        case "room_not_found", "not_in_room", "invalid_code": text("This room no longer exists.")
        case "room_full": text("The room is full.")
        case "room_started": text("A round is already running in this room.")
        case "accounts_not_configured": text("Rooms aren’t set up on this server.")
        case "tmdb_not_configured": text("The movie database isn’t set up on this server.")
        case "tmdb_unavailable": text("The movie database isn’t responding right now.")
        default: text("The server isn’t responding right now. Try again in a moment.")
        }
    }

    /// In the language chosen in the app, which may differ from the one it was started in.
    private static func text(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = AppConfig.locale
        return String(localized: resource)
    }
}

/// The API served by the web app.
nonisolated struct API: Sendable {
    static let shared = API(baseURL: AppConfig.apiBaseURL)

    let baseURL: URL
    var session = URLSession.shared

    // MARK: Titles

    func deck(preferences: [Preferences], filters: SessionFilters, hidden: [String]) async throws -> [ResultCard] {
        struct Body: Encodable {
            let preferences: [Preferences], filters: SessionFilters, hidden: [String], locale: String
        }
        struct Reply: Decodable { let results: [ResultCard] }
        let body = Body(preferences: preferences, filters: filters, hidden: hidden, locale: AppConfig.language)
        let reply: Reply = try await post("match/results", body)
        return reply.results
    }

    func detail(_ mediaType: MediaType, _ id: Int) async throws -> TitleDetail {
        try await get("tmdb/detail", [
            URLQueryItem(name: "type", value: mediaType.rawValue),
            URLQueryItem(name: "id", value: String(id))
        ])
    }

    func providers() async throws -> [StreamingProvider] {
        struct Reply: Decodable { let providers: [StreamingProvider] }
        let reply: Reply = try await get("tmdb/providers")
        return reply.providers
    }

    func posters() async throws -> [URL] {
        struct Reply: Decodable { let posters: [URL] }
        let reply: Reply = try await get("tmdb/trending")
        return reply.posters
    }

    // MARK: Account

    func deleteAccount(accessToken: String) async throws {
        var request = URLRequest(url: endpoint("account"))
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        // Without a type the live server takes this for a form from another site.
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        _ = try await data(for: request)
    }

    // MARK: Rooms

    /// Fields of every room request. Unused ones are left out of the JSON.
    struct RoomRequest: Encodable, Sendable {
        var code: String?
        let token: String
        var name: String?
        var filters: SessionFilters?
        var preferences: Preferences?
        var hidden: [String]?
        var locale = AppConfig.language
    }

    func room(_ action: String, _ body: RoomRequest) async throws -> RoomState {
        try await post("room/\(action)", body)
    }

    /// `decision` nil takes the last swipe back.
    func swipe(code: String, token: String, card: ResultCard, decision: Decision?) async throws -> RoomState {
        try await post("room/swipe", SwipeRequest(code: code, token: token, card: card, decision: decision))
    }

    struct SwipeRequest: Encodable, Sendable {
        let code: String
        let token: String
        let card: ResultCard
        let decision: Decision?

        enum CodingKeys: String, CodingKey { case code, token, id, mediaType, decision, locale }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(code, forKey: .code)
            try container.encode(token, forKey: .token)
            try container.encode(card.tmdbID, forKey: .id)
            try container.encode(card.mediaType, forKey: .mediaType)
            // Written as null when missing: that is how the server knows it is an undo.
            try container.encode(decision, forKey: .decision)
            try container.encode(AppConfig.language, forKey: .locale)
        }
    }

    func leaveRoom(code: String, token: String) async throws {
        struct Reply: Decodable {}
        let _: Reply = try await post("room/leave", RoomRequest(code: code, token: token))
    }

    // MARK: Transport

    private func endpoint(_ path: String) -> URL {
        baseURL.appending(path: "api/\(path)")
    }

    private func get<Reply: Decodable>(_ path: String, _ query: [URLQueryItem] = []) async throws -> Reply {
        let language = URLQueryItem(name: "lang", value: AppConfig.language)
        return try await decode(URLRequest(url: endpoint(path).appending(queryItems: query + [language])))
    }

    private func post<Reply: Decodable>(_ path: String, _ body: some Encodable) async throws -> Reply {
        var request = URLRequest(url: endpoint(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return try await decode(request)
    }

    private func decode<Reply: Decodable>(_ request: URLRequest) async throws -> Reply {
        try JSONDecoder().decode(Reply.self, from: await data(for: request))
    }

    private func data(for request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            struct Failure: Decodable { let message: String }
            let code = (try? JSONDecoder().decode(Failure.self, from: data))?.message ?? "generic"
            throw APIError(status: status, code: code)
        }
        return data
    }
}
