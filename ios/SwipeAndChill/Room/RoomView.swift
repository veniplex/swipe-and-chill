import SwiftUI

struct RoomView: View {
    @State var room: RoomClient
    let name: String

    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var failure: String?
    @State private var alert: String?
    @State private var isBusy = false
    @State private var preferences = Preferences()
    /// Minutes, set by the host.
    @State private var timeLimit: Int?
    /// What this player swiped, newest last, for undo.
    @State private var history: [(card: ResultCard, decision: Decision)] = []

    private var leave: LeaveButton {
        let isPlaying = room.state?.phase == .preferences || room.state?.phase == .swiping
        return LeaveButton(title: "Leave this room?", needsConfirmation: isPlaying && failure == nil) { dismiss() }
    }

    var body: some View {
        content
            .errorAlert($alert)
            .task { await enter() }
            // Back in the app: don't wait for the next poll.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active, room.state != nil { Task { await room.refresh() } }
            }
            .onChange(of: room.lost) { _, lost in
                if let lost { fail(lost) }
            }
            .onChange(of: room.state?.filters.timeLimit, initial: true) { _, new in timeLimit = new }
            .task(id: room.state?.endsAt) {
                guard let end = room.state?.end else { return }
                try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow) + 0.3))
                if !Task.isCancelled { await room.refresh() }
            }
            .onChange(of: room.state?.roundId, initial: true) {
                history = []
                preferences = library.startingPreferences
            }
            .onChange(of: room.state?.outcome, initial: true) { _, outcome in
                if let outcome, let round = room.state?.roundId {
                    library.addMatch(roundID: round, source: .room, outcome: outcome)
                }
            }
    }

    @ViewBuilder private var content: some View {
        if failure == nil, let state = room.state, state.phase == .preferences, state.me?.isReady == false, !isBusy {
            PreferenceSteps(preferences: $preferences, leave: leave, done: submit).id(state.roundId)
        } else {
            NavigationStack {
                stage
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) { leave }
                        if failure == nil, room.state?.phase == .swiping, let end = room.state?.end {
                            ToolbarItem(placement: .principal) {
                                Label {
                                    Text(timerInterval: min(.now, end)...end)
                                } icon: {
                                    Image(systemName: "timer")
                                }
                                .labelStyle(.titleAndIcon).font(.headline.monospacedDigit())
                            }
                        }
                    }
                    .safeAreaInset(edge: .top) {
                        if !room.isConnected, failure == nil {
                            Label("Connection lost. Trying again …", systemImage: "wifi.exclamationmark")
                                .font(.subheadline.weight(.medium)).padding(.horizontal, 16).padding(.vertical, 10)
                                .glassEffect()
                        }
                    }
            }
        }
    }

    @ViewBuilder private var stage: some View {
        if let failure {
            ContentUnavailableView {
                Label(failure, systemImage: "door.left.hand.closed")
            } actions: {
                Button("Close") { dismiss() }.buttonStyle(.glassProminent).tint(.brandFill)
            }
        } else if let state = room.state {
            switch state.phase {
            case .lobby:
                LobbyView(state: state, isBusy: isBusy, timeLimit: $timeLimit, start: start)
            case .preferences:
                if isBusy {
                    LoadingDeck()
                } else {
                    PlayersWaiting(title: "Waiting for everyone’s preferences …", players: state.players) { player in
                        if player.isReady { Image(systemName: "checkmark").foregroundStyle(Color.like).accessibilityLabel("Ready") }
                    }
                }
            case .swiping:
                let remaining = state.cards.filter { !state.swiped.contains($0.id) }
                if remaining.isEmpty {
                    PlayersWaiting(title: "All swiped! Waiting for the others …", players: state.players.filter(\.isOnline)) { player in
                        ProgressView(value: Double(min(player.swiped, state.cards.count)), total: Double(state.cards.count))
                            .frame(width: 110).tint(.like)
                            .accessibilityLabel("\(player.swiped) of \(state.cards.count)")
                    }
                } else {
                    SwipeDeck(cards: remaining, canUndo: !history.isEmpty, decide: decide, undo: undo)
                }
            case .finished:
                if let outcome = state.outcome {
                    ResultView(outcome: outcome) {
                        if state.me?.isHost == true {
                            Button(action: start) { BusyLabel("Another round", isBusy: isBusy) }.secondaryAction().disabled(isBusy)
                        } else {
                            Text("The host can start another round.").font(.footnote).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .id(state.roundId)
                }
            }
        } else {
            LoadingDeck(text: "Opening the room …")
        }
    }

    private func enter() async {
        do {
            try await room.join(name: name)
            Identity.lastRoom = room.code
            room.startSync()
        } catch {
            if !Task.isCancelled { fail(ErrorText.message(for: error)) }
        }
    }

    private func fail(_ message: String) {
        Identity.lastRoom = nil
        failure = message
    }

    private func act(_ action: @escaping () async throws -> Void) {
        isBusy = true
        Task {
            do { try await action() } catch { alert = ErrorText.message(for: error) }
            isBusy = false
        }
    }

    private func start() {
        var filters = library.filters
        filters.timeLimit = timeLimit
        act { [filters] in try await room.start(filters: filters) }
    }

    private func submit() {
        library.setPreferences(preferences)
        act { try await room.submit(preferences, hidden: library.hiddenKeys) }
    }

    private func decide(_ card: ResultCard, _ decision: Decision) {
        history.append((card, decision))
        if decision == .seen { library.hide(card, as: .seen) }
        Task {
            do {
                try await room.swipe(card, decision)
            } catch {
                history.removeAll { $0.card == card }
                alert = ErrorText.message(for: error)
            }
        }
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        if last.decision == .seen { library.unhide(last.card, as: .seen) }
        Task {
            do { try await room.swipe(last.card, nil) } catch { alert = ErrorText.message(for: error) }
        }
    }
}

private struct LobbyView: View {
    let state: RoomState
    let isBusy: Bool
    @Binding var timeLimit: Int?
    let start: () -> Void

    private var isHost: Bool { state.me?.isHost == true }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 14) {
                    Text(state.code)
                        .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                        .kerning(6).minimumScaleFactor(0.5).lineLimit(1)
                        .textSelection(.enabled)
                        .accessibilityLabel(Text(verbatim: state.code.map(String.init).joined(separator: " ")))
                    ShareLink(item: RoomLink.url(for: state.code), message: Text("Swipe with me! Room code \(state.code)")) {
                        Label("Invite friends", systemImage: "person.badge.plus")
                    }
                    .buttonStyle(.glass).controlSize(.large)
                }
                .frame(maxWidth: .infinity)
            }
            .listRowBackground(Color.clear)

            Section("Here: \(state.players.count) of \(Catalog.maxPlayers)") {
                ForEach(state.players) { PlayerRow(player: $0) {} }
            }
            if isHost {
                Section {
                    ProviderGrid().listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                } header: {
                    Text("Streaming services")
                } footer: {
                    Text("Pick none to see everything.")
                }
                Section {
                    Picker("Time limit", selection: $timeLimit) {
                        Text("None").tag(Int?.none)
                        ForEach(Catalog.timeLimits, id: \.self) { Text("\($0) min").tag(Int?($0)) }
                    }
                } footer: {
                    Text("After that, the title with the most likes wins.")
                }
            }
        }
        .animation(.default, value: state.players)
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Room")
        .navigationBarTitleDisplayMode(.inline)
        .bottomAction {
            if isHost {
                Button(action: start) { BusyLabel("Start round", isBusy: isBusy) }.primaryAction().disabled(isBusy)
            } else {
                Text("Waiting for the host to start …").foregroundStyle(.secondary).padding(.vertical, 12)
            }
        }
    }
}

private struct PlayerRow<Accessory: View>: View {
    let player: RoomPlayer
    @ViewBuilder let accessory: Accessory

    var body: some View {
        HStack {
            Label(player.name, systemImage: "person.crop.circle.fill")
            Spacer()
            HStack(spacing: 8) {
                if player.isMe { Text("You") }
                if player.isHost { Text("Host") }
                if !player.isOnline { Text("Offline") }
            }
            .font(.subheadline).foregroundStyle(.secondary)
            accessory
        }
        .opacity(player.isOnline ? 1 : 0.5)
        .accessibilityElement(children: .combine)
    }
}

private struct PlayersWaiting<Accessory: View>: View {
    let title: LocalizedStringKey
    let players: [RoomPlayer]
    @ViewBuilder let accessory: (RoomPlayer) -> Accessory

    var body: some View {
        List {
            Section {
                ForEach(players) { player in PlayerRow(player: player) { accessory(player) } }
            } header: {
                LoadingDeck(text: title).frame(maxWidth: .infinity).foregroundStyle(.primary).textCase(nil)
            }
        }
        .animation(.default, value: players)
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
    }
}
