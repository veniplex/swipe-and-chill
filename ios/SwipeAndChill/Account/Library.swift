import Foundation
import Observation

nonisolated struct HiddenTitle: Codable, Hashable, Identifiable, Sendable {
    let tmdbID: Int
    let mediaType: MediaType
    let title: String
    let posterUrl: URL?
    /// Set for "not tonight", nil for "already seen".
    let expiresAt: Date?

    var id: String { "\(mediaType.rawValue):\(tmdbID)" }
    var isSeen: Bool { expiresAt == nil }
    var isActive: Bool { expiresAt.map { $0 > .now } ?? true }
}

nonisolated struct MatchRecord: Codable, Hashable, Identifiable, Sendable {
    enum Source: String, Codable, Sendable { case local, room }

    let roundID: String
    let source: Source
    let kind: MatchKind
    let items: [ResultCard]
    let createdAt: Date

    var id: String { roundID }
}

nonisolated struct LibrarySnapshot: Codable, Equatable, Sendable {
    var ownerID: String?
    var name = ""
    var matches: [MatchRecord] = []
    var hidden: [HiddenTitle] = []
    var providers: [Int] = []
    var preferences: Preferences?
}

nonisolated enum LibraryChange: Equatable, Sendable {
    case addMatch(MatchRecord)
    case removeMatch(roundID: String)
    case hide(HiddenTitle)
    case unhide(HiddenTitle)
    case clearHidden(seen: Bool)
    case reset
    case provider(Int, selected: Bool)
    case preferences(Preferences)
    case name(String)
}

/// The account's copy of the library.
nonisolated protocol LibraryRemote: Sendable {
    /// Adds a guest's data to the account without overwriting what is there.
    func merge(_ guest: LibrarySnapshot, into user: String) async throws
    func load(for user: String) async throws -> LibrarySnapshot
    func apply(_ change: LibraryChange, for user: String) async throws
}

/// What the app remembers about you: matches, seen and skipped titles,
/// streaming services and your last preferences.
///
/// Guests keep it on this device. Signing in moves it into the account once;
/// from then on the account is the source of truth and this is a cache of it.
/// The web app does the same in web/src/lib/client/library.svelte.ts.
@Observable
final class Library {
    private(set) var data: LibrarySnapshot
    /// True from the first change or refresh that didn't reach the account until a refresh does.
    private(set) var syncFailed = false
    private var syncedAt: Date?
    /// Changes and refreshes on their way right now.
    private var running = 0
    private var user: String?

    @ObservationIgnored private let file: URL
    @ObservationIgnored private let remote: (any LibraryRemote)?
    /// Changes reach the account one after the other, in the order they were made.
    @ObservationIgnored private var queue: Task<Void, Never>?
    @ObservationIgnored private var changeCount = 0

    init(file: URL = .applicationSupportDirectory.appending(path: "library.json"), remote: (any LibraryRemote)?) {
        self.file = file
        self.remote = remote
        data = (try? JSONDecoder().decode(LibrarySnapshot.self, from: Data(contentsOf: file))) ?? LibrarySnapshot()
        data.hidden.removeAll { !$0.isActive }
    }

    var seen: [HiddenTitle] { data.hidden.filter(\.isSeen) }
    var skipped: [HiddenTitle] { data.hidden.filter { !$0.isSeen && $0.isActive } }
    var hiddenKeys: [String] { Array(Set(data.hidden.filter(\.isActive).map(\.id))) }
    var filters: SessionFilters { SessionFilters(providers: data.providers) }

    /// A fresh set of answers, starting from the last ones.
    var startingPreferences: Preferences {
        var preferences = data.preferences ?? Preferences()
        preferences.watchLanguage = AppConfig.language
        preferences.chaos = false
        return preferences
    }

    // MARK: Account

    enum SyncState: Equatable { case syncing, synced(Date), failed }

    var syncState: SyncState {
        if running > 0 { return .syncing }
        guard let syncedAt, !syncFailed else { return .failed }
        return .synced(syncedAt)
    }

    /// Between signing in and seeing the account's data for the first time.
    var isLoadingAccount: Bool { user != nil && data.ownerID == nil && running > 0 }

    /// Connects the library to the signed-in user, or disconnects it.
    func attach(to user: String?, fallbackName: String = "") async {
        self.user = user
        guard let user, let remote else {
            syncFailed = false
            syncedAt = nil
            if data.ownerID != nil {
                data = LibrarySnapshot()
                save()
            }
            return
        }
        running += 1
        defer { running -= 1 }
        do {
            var loaded: LibrarySnapshot
            var known: Int
            repeat {
                known = changeCount
                await queue?.value
                if data.ownerID == nil { try await remote.merge(data, into: user) }
                loaded = try await remote.load(for: user)
                guard self.user == user else { return }
            } while known != changeCount // Changed meanwhile, so what was loaded is already old.
            loaded.ownerID = user
            if loaded.name.isEmpty { loaded.name = fallbackName }
            loaded.preferences = loaded.preferences ?? data.preferences
            loaded.hidden.removeAll { !$0.isActive }
            data = loaded
            syncFailed = false
            syncedAt = .now
            save()
        } catch is CancellationError {
            return
        } catch {
            syncFailed = true
        }
    }

    /// Fetches what changed on other devices.
    func refresh() async {
        // The first load can have failed, so the data may not have an owner yet.
        guard let user, !isLoadingAccount else { return }
        await attach(to: user, fallbackName: data.name)
    }

    private func commit(_ change: LibraryChange) {
        save()
        changeCount += 1
        guard let owner = data.ownerID, let remote else { return }
        running += 1
        queue = Task { [queue] in
            defer { running -= 1 }
            await queue?.value
            do {
                try await remote.apply(change, for: owner)
                syncedAt = .now
            } catch {
                syncFailed = true
            }
        }
    }

    private func save() {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(data).write(to: file, options: .atomic)
    }

    // MARK: Changes

    func addMatch(roundID: String, source: MatchRecord.Source, outcome: Outcome) {
        guard let kind = MatchKind(rawValue: outcome.kind.rawValue),
              !data.matches.contains(where: { $0.roundID == roundID }) else { return }
        let match = MatchRecord(roundID: roundID, source: source, kind: kind, items: outcome.items, createdAt: .now)
        data.matches.insert(match, at: 0)
        commit(.addMatch(match))
    }

    func removeMatch(_ match: MatchRecord) {
        data.matches.removeAll { $0.id == match.id }
        commit(.removeMatch(roundID: match.roundID))
    }

    /// `.seen` hides a title for good, `.skip` for a day.
    func hide(_ card: ResultCard, as decision: Decision) {
        guard decision != .like else { return }
        let title = HiddenTitle(
            tmdbID: card.tmdbID, mediaType: card.mediaType, title: card.title, posterUrl: card.posterUrl,
            expiresAt: decision == .skip ? .now.addingTimeInterval(24 * 60 * 60) : nil
        )
        data.hidden.removeAll { $0.id == title.id && $0.isSeen == title.isSeen }
        data.hidden.insert(title, at: 0)
        commit(.hide(title))
    }

    func unhide(_ card: ResultCard, as decision: Decision) {
        if let title = data.hidden.first(where: { $0.id == card.id && $0.isSeen == (decision == .seen) }) {
            unhide(title)
        }
    }

    func unhide(_ title: HiddenTitle) {
        data.hidden.removeAll { $0.id == title.id && $0.isSeen == title.isSeen }
        commit(.unhide(title))
    }

    func clearHidden(seen: Bool) {
        data.hidden.removeAll { $0.isSeen == seen }
        commit(.clearHidden(seen: seen))
    }

    /// Forgets everything swiped. Name, streaming services and preferences stay.
    func reset() {
        data.matches = []
        data.hidden = []
        commit(.reset)
    }

    func setProvider(_ id: Int, selected: Bool) {
        data.providers.removeAll { $0 == id }
        if selected { data.providers.append(id) }
        commit(.provider(id, selected: selected))
    }

    func setPreferences(_ preferences: Preferences) {
        data.preferences = preferences
        commit(.preferences(preferences))
    }

    func setName(_ name: String) {
        data.name = name
        commit(.name(name))
    }
}
