import Foundation
import Testing
@testable import SwipeAndChill

struct APITests {
    @Test func readsARoom() throws {
        let json = """
        {"code":"ABC234","phase":"swiping","roundId":"r","filters":{"providers":[8],"region":"DE"},
         "players":[{"id":"1","name":"Ada","isHost":true,"isOnline":true,"isMe":true,"isReady":true,"swiped":0}],
         "cards":[{"id":5,"mediaType":"tv","title":"T","overview":"","posterUrl":null,"backdropUrl":null,"year":null,
         "genres":["Drama"],"rating":8,"matchScore":71,"tmdbUrl":"https://www.themoviedb.org/tv/5"}],
         "swiped":["tv:5"],"outcome":null}
        """
        let state = try JSONDecoder().decode(RoomState.self, from: Data(json.utf8))
        #expect(state.me?.name == "Ada")
        #expect(state.cards.first?.id == "tv:5")
    }

    @Test func undoIsSentAsNull() throws {
        let request = API.SwipeRequest(code: "ABC234", token: "t", card: makeCard(1), decision: nil)
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(request)) as? [String: Any]
        #expect(json?["decision"] is NSNull)
        #expect(json?["id"] as? Int == 1)
    }

    @Test(arguments: [
        ("swipeandchill://room/abc234", "ABC234"),
        ("https://example.com/room/ABC234", "ABC234"),
        ("https://example.com/room/ABC", nil),
        ("https://example.com/m/movie/1", nil),
        ("swipeandchill://auth-callback?code=1", nil)
    ])
    func readsRoomLinks(link: String, code: String?) throws {
        #expect(RoomLink.code(in: try #require(URL(string: link))) == code)
    }

    @Test func picksAreLimited() {
        var moods = ["a", "b", "c"]
        moods.toggle("d", limit: 3)
        #expect(moods == ["a", "b", "c"])
        moods.toggle("b", limit: 3)
        #expect(moods == ["a", "c"])
    }
}
