import FirebaseFirestore
import Foundation

/// The library in the account, in the same shape as in the web app
/// (web/src/lib/client/library.svelte.ts):
///
///     users/{uid}                    name, providers, preferences, seen, skipped
///     users/{uid}/matches/{roundId}  one match each
///
/// firestore.rules limits every request to the signed-in user.
nonisolated struct FirestoreLibrary: LibraryRemote {
    /// Seen and skipped titles are maps keyed by `movie:27205`. Times are in milliseconds.
    struct StoredTitle: Codable, Equatable {
        let title: String
        let posterUrl: URL?
        let addedAt: Int
        let expiresAt: Int?
    }

    struct StoredMatch: Codable, Equatable {
        let source: MatchRecord.Source
        let kind: MatchKind
        let items: [ResultCard]
        let createdAt: Int
    }

    struct Profile: Decodable {
        let name: String?
        let providers: [Int]?
        let seen: [String: StoredTitle]?
        let skipped: [String: StoredTitle]?
    }

    private func reference(_ user: String) -> DocumentReference {
        Firestore.firestore().collection("users").document(user)
    }

    // MARK: Remote

    func merge(_ guest: LibrarySnapshot, into user: String) async throws {
        let reference = reference(user)
        var fields: [String: Any] = [:]
        for seen in [true, false] {
            // The first title is the newest one. An empty map would replace the account's list.
            let titles = guest.hidden.filter { $0.isSeen == seen && $0.isActive }
            guard !titles.isEmpty else { continue }
            let stored = titles.enumerated().map { ($1.id, StoredTitle($1, addedAt: .now.addingTimeInterval(-Double($0) / 1000))) }
            fields[list(seen: seen)] = try Dictionary(stored) { first, _ in first }.mapValues(Firestore.Encoder().encode)
        }
        if !guest.providers.isEmpty { fields["providers"] = FieldValue.arrayUnion(guest.providers) }
        if let preferences = guest.preferences, try await reference.getDocument().get("preferences") == nil {
            fields["preferences"] = try Firestore.Encoder().encode(preferences)
        }

        let batch = Firestore.firestore().batch()
        if !fields.isEmpty { batch.setData(fields, forDocument: reference, merge: true) }
        for match in guest.matches {
            try batch.setData(from: StoredMatch(match), forDocument: reference.collection("matches").document(match.roundID))
        }
        try await confirmed { batch.commit(completion: $0) }
    }

    func load(for user: String) async throws -> LibrarySnapshot {
        let reference = reference(user)
        // Straight from the server: offline, the default would quietly return this device's own copy.
        try await confirmed { Firestore.firestore().waitForPendingWrites(completion: $0) }
        let document = try await reference.getDocument(source: .server)
        let matches = try await reference.collection("matches").order(by: "createdAt", descending: true).getDocuments(source: .server)
        let profile = document.exists ? try document.data(as: Profile.self) : nil

        let skipped = Self.titles(profile?.skipped)
        removeExpired(skipped.filter { !$0.isActive }, in: reference)
        return LibrarySnapshot(
            ownerID: user,
            name: profile?.name ?? "",
            matches: try matches.documents.map { try $0.data(as: StoredMatch.self).record(roundID: $0.documentID) },
            hidden: Self.titles(profile?.seen) + skipped.filter(\.isActive),
            providers: profile?.providers ?? [],
            // Only a starting point for the next round, so an unreadable one is no reason to fail.
            preferences: document.get("preferences").flatMap { try? Firestore.Decoder().decode(Preferences.self, from: $0) }
        )
    }

    func apply(_ change: LibraryChange, for user: String) async throws {
        let reference = reference(user)
        let matches = reference.collection("matches")
        switch change {
        case .addMatch(let match):
            let data = try Firestore.Encoder().encode(StoredMatch(match))
            try await confirmed { matches.document(match.roundID).setData(data, completion: $0) }
        case .removeMatch(let roundID):
            try await confirmed { matches.document(roundID).delete(completion: $0) }
        case .hide(let title):
            try await set([list(seen: title.isSeen), title.id], to: Firestore.Encoder().encode(StoredTitle(title, addedAt: .now)), in: reference)
        case .unhide(let title):
            try await set([list(seen: title.isSeen), title.id], to: FieldValue.delete(), in: reference)
        case .clearHidden(let seen):
            try await set([list(seen: seen)], to: FieldValue.delete(), in: reference)
        case .reset:
            // Asks for all of them: another device may have added some.
            let documents = try await matches.getDocuments().documents
            // One batch holds 500 changes.
            for start in stride(from: 0, to: max(documents.count, 1), by: 400) {
                let batch = Firestore.firestore().batch()
                for document in documents.dropFirst(start).prefix(400) { batch.deleteDocument(document.reference) }
                if start == 0 {
                    batch.setData(["seen": FieldValue.delete(), "skipped": FieldValue.delete()], forDocument: reference, merge: true)
                }
                try await confirmed { batch.commit(completion: $0) }
            }
        case .provider(let id, let selected):
            // Not `set`: replacing the field would drop the other services first.
            let providers = selected ? FieldValue.arrayUnion([id]) : FieldValue.arrayRemove([id])
            try await confirmed { reference.setData(["providers": providers], merge: true, completion: $0) }
        case .preferences(let preferences):
            try await set(["preferences"], to: Firestore.Encoder().encode(preferences), in: reference)
        case .name(let name):
            try await set(["name"], to: name, in: reference)
        }
    }

    // MARK: Helpers

    private func list(seen: Bool) -> String { seen ? "seen" : "skipped" }

    /// Replaces one field of the account's document, or one entry of a map in it.
    private func set(_ path: [String], to value: Any, in document: DocumentReference) async throws {
        let data: [String: Any] = path.count == 2 ? [path[0]: [path[1]: value]] : [path[0]: value]
        try await confirmed { document.setData(data, mergeFields: [FieldPath(path)], completion: $0) }
    }

    /// Nothing waits for this; the next load tries again if it fails.
    private func removeExpired(_ titles: [HiddenTitle], in document: DocumentReference) {
        guard !titles.isEmpty else { return }
        let gone = Dictionary(uniqueKeysWithValues: titles.map { ($0.id, FieldValue.delete()) })
        document.setData(["skipped": gone], merge: true)
    }

    /// Waits until the server has a change, but not forever: Firestore keeps it on
    /// this device and sends it once there is a connection again.
    private func confirmed(_ write: (@escaping @Sendable ((any Error)?) -> Void) -> Void) async throws {
        let (results, continuation) = AsyncStream<Result<Void, any Error>>.makeStream()
        write { error in continuation.yield(error.map(Result.failure) ?? .success(())) }
        let timeout = Task {
            try await Task.sleep(for: .seconds(10))
            continuation.yield(.failure(URLError(.timedOut)))
        }
        defer { timeout.cancel() }
        for await result in results { return try result.get() }
        throw CancellationError()
    }

    /// Newest first.
    static func titles(_ stored: [String: StoredTitle]?) -> [HiddenTitle] {
        (stored ?? [:]).sorted { $0.value.addedAt > $1.value.addedAt }.compactMap { key, title in
            let parts = key.split(separator: ":")
            guard parts.count == 2, let type = MediaType(rawValue: String(parts[0])), let id = Int(parts[1]) else { return nil }
            return HiddenTitle(
                tmdbID: id, mediaType: type, title: title.title, posterUrl: title.posterUrl,
                expiresAt: title.expiresAt.map(Date.init(milliseconds:))
            )
        }
    }
}

nonisolated extension FirestoreLibrary.StoredTitle {
    init(_ title: HiddenTitle, addedAt: Date) {
        self.init(title: title.title, posterUrl: title.posterUrl, addedAt: addedAt.milliseconds, expiresAt: title.expiresAt?.milliseconds)
    }
}

nonisolated extension FirestoreLibrary.StoredMatch {
    init(_ match: MatchRecord) {
        self.init(source: match.source, kind: match.kind, items: match.items, createdAt: match.createdAt.milliseconds)
    }

    func record(roundID: String) -> MatchRecord {
        MatchRecord(roundID: roundID, source: source, kind: kind, items: items, createdAt: Date(milliseconds: createdAt))
    }
}

private nonisolated extension Date {
    init(milliseconds: Int) { self.init(timeIntervalSince1970: Double(milliseconds) / 1000) }
    var milliseconds: Int { Int(timeIntervalSince1970 * 1000) }
}
