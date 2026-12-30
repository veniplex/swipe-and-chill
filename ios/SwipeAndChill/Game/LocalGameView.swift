import SwiftUI

struct LocalGameView: View {
    @State var game: LocalGame
    @Environment(\.dismiss) private var dismiss

    private var leave: LeaveButton {
        LeaveButton(title: "End this round?", needsConfirmation: game.isInProgress && !game.isSurprise) { dismiss() }
    }

    var body: some View {
        switch game.stage {
        case .preferences:
            PreferenceSteps(
                preferences: $game.preferences[game.turn],
                person: game.playerCount > 1 ? game.turn + 1 : nil,
                back: game.leaveQuestions,
                leave: leave,
                done: game.finishAnswering
            )
            .id(game.turn)
        default:
            NavigationStack {
                stage.toolbar { ToolbarItem(placement: .topBarTrailing) { leave } }
            }
        }
    }

    @ViewBuilder private var stage: some View {
        switch game.stage {
        case .setup:
            SetupView(game: game)
        case .handover:
            HandoverView(person: game.turn + 1, ready: game.startAnswering)
        case .preferences:
            EmptyView()
        case .loading:
            LoadingDeck().task { await game.deal() }
        case .swiping:
            if game.remaining.isEmpty {
                LoadingDeck()
            } else {
                SwipeDeck(
                    cards: game.remaining, showScore: !game.isSurprise, canUndo: game.canUndo,
                    decide: { game.decide($0, $1) }, undo: { game.undo() }
                )
            }
        case .result(let outcome):
            ResultView(outcome: outcome, showScore: !game.isSurprise) {
                if outcome.kind == .empty, !game.isSurprise {
                    Button("Change preferences", action: game.adjust).primaryAction()
                } else {
                    Button("Another round", action: game.playAgain).secondaryAction()
                }
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("That didn’t work", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try again", action: game.playAgain).buttonStyle(.glassProminent).tint(.brandFill)
            }
        }
    }
}

private struct SetupView: View {
    @Bindable var game: LocalGame

    var body: some View {
        Form {
            Section {
                Stepper(value: $game.playerCount, in: 1...Catalog.maxPlayers) {
                    Text("\(game.playerCount) people").font(.title2.bold()).contentTransition(.numericText())
                }
                .animation(.snappy, value: game.playerCount)
            }
            Section {
                ProviderRows()
            } header: {
                Text("Streaming services")
            } footer: {
                Text("Pick none to see everything.")
            }
        }
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Who’s watching?")
        .sensoryFeedback(.selection, trigger: game.playerCount)
        .bottomAction { Button("Next", action: game.begin).primaryAction() }
    }
}

private struct HandoverView: View {
    let person: Int
    let ready: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Person \(person), you’re up", systemImage: "iphone.gen3.radiowaves.left.and.right")
        } description: {
            Text("Pass the device on. Everyone’s answers stay private.")
        }
        .bottomAction { Button("I’m ready", action: ready).primaryAction() }
        .id(person)
    }
}
