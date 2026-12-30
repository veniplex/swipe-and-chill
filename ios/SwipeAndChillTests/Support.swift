import Foundation
@testable import SwipeAndChill

nonisolated func makeCard(_ id: Int, _ type: MediaType = .movie, score: Int = 80) -> ResultCard {
    ResultCard(
        tmdbID: id, mediaType: type, title: "Title \(id)", overview: "", posterUrl: nil, backdropUrl: nil,
        year: 2020, genres: [], rating: 7, matchScore: score, tmdbUrl: nil
    )
}

/// An account that lives in memory.
actor FakeRemote: LibraryRemote {
    var stored = LibrarySnapshot()
    private(set) var merged: [LibrarySnapshot] = []
    private(set) var changes: [LibraryChange] = []
    private var isOffline = false
    private var duringLoad: (@Sendable () async -> Void)?

    init(_ stored: LibrarySnapshot = .init()) { self.stored = stored }

    func setOffline(_ value: Bool) { isOffline = value }
    func setStored(_ value: LibrarySnapshot) { stored = value }

    func merge(_ guest: LibrarySnapshot, into user: String) throws {
        try check()
        merged.append(guest)
        stored.matches += guest.matches
        stored.hidden += guest.hidden
        stored.providers = Array(Set(stored.providers + guest.providers))
    }

    /// Runs once, after the next load has read the account.
    func setDuringLoad(_ action: @escaping @Sendable () async -> Void) { duringLoad = action }

    func load(for user: String) async throws -> LibrarySnapshot {
        try check()
        let result = stored
        let action = duringLoad
        duringLoad = nil
        await action?()
        return result
    }

    func apply(_ change: LibraryChange, for user: String) throws {
        try check()
        changes.append(change)
        if case .provider(let id, selected: true) = change { stored.providers.append(id) }
    }

    private func check() throws {
        if isOffline { throw URLError(.notConnectedToInternet) }
    }
}

func temporaryFile() -> URL {
    .temporaryDirectory.appending(path: UUID().uuidString).appending(path: "library.json")
}
