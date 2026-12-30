import Foundation
import Testing
@testable import SwipeAndChill

@MainActor
struct RoomClientTests {
    /// Fails for the first requests, then answers.
    private actor Server {
        private var failures: Int
        private(set) var requests = 0

        init(failures: Int) {
            self.failures = failures
        }

        func answer(_ request: API.RoomRequest) throws -> RoomState {
            requests += 1
            if failures > 0 {
                failures -= 1
                throw URLError(.networkConnectionLost)
            }
            let json = #"{"code":"ABC234","phase":"finished","filters":{"providers":[],"region":"DE"},"players":[],"cards":[],"swiped":[]}"#
            return try JSONDecoder().decode(RoomState.self, from: Data(json.utf8))
        }
    }

    private func client(_ server: Server) -> RoomClient {
        RoomClient(code: "ABC234", retryDelay: .zero) { try await server.answer($0) }
    }

    @Test func oneFailedRequestIsNoLostConnection() async {
        let server = Server(failures: 1)
        let room = client(server)
        await room.refresh()
        #expect(room.isConnected)
        #expect(room.state != nil)
        #expect(await server.requests == 2)
    }

    @Test func aServerThatStaysAwayIsReportedUntilItIsBack() async {
        let room = client(Server(failures: 2))
        await room.refresh()
        #expect(!room.isConnected)
        await room.refresh()
        #expect(room.isConnected)
    }
}
