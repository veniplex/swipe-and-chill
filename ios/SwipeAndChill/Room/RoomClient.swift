import FirebaseFirestore
import Foundation
import Observation

/// Keeps one room in sync. The server decides everything; this class fetches
/// the state, sends actions, and refetches when the server pings or a poll is due.
@Observable
final class RoomClient {
    let code: String
    private(set) var state: RoomState?
    /// False while the server cannot be reached.
    private(set) var isConnected = true
    /// Why the room is gone, once it is.
    private(set) var lost: String?

    private let token = Identity.token
    /// Older responses must not overwrite newer ones.
    @ObservationIgnored private var sent = 0
    @ObservationIgnored private var applied = 0

    init(code: String, state: RoomState? = nil) {
        self.code = code
        self.state = state
    }

    static func create(name: String) async throws -> RoomClient {
        let state = try await API.shared.room("create", .init(token: Identity.token, name: name))
        return RoomClient(code: state.code, state: state)
    }

    private func run(_ request: () async throws -> RoomState) async throws {
        sent += 1
        let ticket = sent
        let new = try await request()
        isConnected = true
        if ticket > applied {
            applied = ticket
            if new != state { state = new }
        }
    }

    private func request(_ change: (inout API.RoomRequest) -> Void = { _ in }) -> API.RoomRequest {
        var body = API.RoomRequest(code: code, token: token)
        change(&body)
        return body
    }

    func join(name: String) async throws {
        try await run { try await API.shared.room("join", request { $0.name = name }) }
    }

    /// Runs until cancelled or until the room is gone.
    func stayInSync() async {
        async let pings: Void = listen()
        while !Task.isCancelled, lost == nil {
            await refresh()
            try? await Task.sleep(for: .seconds(10))
        }
        await pings
    }

    /// The server touches a document whenever something happens in the room.
    /// Polling covers for it if this fails.
    private func listen() async {
        guard Backend.isConfigured else { return }
        let (pings, continuation) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let listener = Firestore.firestore().collection("pings").document(code)
            .addSnapshotListener { _, _ in continuation.yield() }
        defer { listener.remove() }
        for await _ in pings {
            if lost != nil { break }
            await refresh()
        }
    }

    func refresh() async {
        do {
            try await run { try await API.shared.room("state", request()) }
        } catch let error as APIError where error.status == 404 || error.status == 403 {
            lost = ErrorText.message(for: error)
        } catch {
            if !Task.isCancelled { isConnected = false }
        }
    }

    func start(filters: SessionFilters) async throws {
        try await run { try await API.shared.room("start", request { $0.filters = filters }) }
    }

    func submit(_ preferences: Preferences, hidden: [String]) async throws {
        try await run {
            try await API.shared.room("preferences", request {
                $0.preferences = preferences
                $0.hidden = hidden
            })
        }
    }

    /// Shown immediately, then confirmed by the server. Nil takes a swipe back.
    func swipe(_ card: ResultCard, _ decision: Decision?) async throws {
        state?.swiped.removeAll { $0 == card.id }
        if decision != nil { state?.swiped.append(card.id) }
        do {
            try await run { try await API.shared.swipe(code: code, token: token, card: card, decision: decision) }
        } catch {
            await refresh()
            throw error
        }
    }

    func leave() {
        guard lost == nil, state != nil else { return }
        let (code, token) = (code, token)
        Task { try? await API.shared.leaveRoom(code: code, token: token) }
    }
}
