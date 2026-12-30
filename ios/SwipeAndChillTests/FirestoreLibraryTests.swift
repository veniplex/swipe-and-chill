import FirebaseFirestore
import Testing
@testable import SwipeAndChill

/// The web app reads and writes the same documents, so their shape is fixed.
struct FirestoreLibraryTests {
    @Test func readsWhatTheWebAppWrites() throws {
        let card: [String: Any] = [
            "id": 27205, "mediaType": "movie", "title": "Inception", "overview": "", "posterUrl": "https://example.com/a.jpg",
            "backdropUrl": NSNull(), "year": 2010, "genres": ["Sci-Fi"], "rating": 8, "matchScore": 91, "tmdbUrl": NSNull()
        ]
        let match = try Firestore.Decoder().decode(FirestoreLibrary.StoredMatch.self, from: [
            "source": "room", "kind": "final", "items": [card], "createdAt": 1_798_000_000_000
        ]).record(roundID: "r")
        #expect(match.items.first?.id == "movie:27205")
        #expect(match.items.first?.posterUrl?.absoluteString == "https://example.com/a.jpg")
        #expect(match.createdAt.timeIntervalSince1970 == 1_798_000_000)

        let profile = try Firestore.Decoder().decode(FirestoreLibrary.Profile.self, from: [
            "providers": [8, 9],
            "seen": [
                "movie:1": ["title": "Older", "posterUrl": NSNull(), "addedAt": 1],
                "tv:1": ["title": "Newer", "posterUrl": "https://example.com/b.jpg", "addedAt": 2]
            ]
        ])
        #expect(profile.providers == [8, 9])
        #expect(FirestoreLibrary.titles(profile.seen).map(\.id) == ["tv:1", "movie:1"])
    }

    @Test func writesWhatTheWebAppReads() throws {
        let until = Date(timeIntervalSince1970: 1_798_000_000)
        let title = HiddenTitle(tmdbID: 1, mediaType: .tv, title: "A", posterUrl: URL(string: "https://example.com/a.jpg"), expiresAt: until)
        let stored = try Firestore.Encoder().encode(FirestoreLibrary.StoredTitle(title, addedAt: until))
        #expect(stored["posterUrl"] as? String == "https://example.com/a.jpg")
        #expect(stored["expiresAt"] as? Int == 1_798_000_000_000)

        let match = MatchRecord(roundID: "r", source: .local, kind: .close, items: [makeCard(5, .tv)], createdAt: until)
        let data = try Firestore.Encoder().encode(FirestoreLibrary.StoredMatch(match))
        #expect(data["kind"] as? String == "close")
        #expect((data["items"] as? [[String: Any]])?.first?["mediaType"] as? String == "tv")
    }
}
