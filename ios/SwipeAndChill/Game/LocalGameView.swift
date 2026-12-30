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
        ScrollView {
            VStack(spacing: 14) {
                players
                Text("\(game.playerCount) people").font(.title.bold()).contentTransition(.numericText())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Streaming services").font(.headline).accessibilityAddTraits(.isHeader)
                    Text("Pick none to see everything.").font(.subheadline).foregroundStyle(.secondary)
                    ProviderGrid().padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10)
            }
            .padding(20)
            .readableWidth(760)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Who’s watching?")
        .sensoryFeedback(.selection, trigger: game.playerCount)
        .bottomAction { Button("Next", action: game.begin).primaryAction() }
    }

    /// One card with sunglasses per person. Tapping the third makes it three.
    private var players: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3), spacing: 14) {
            ForEach(1...Catalog.maxPlayers, id: \.self) { number in
                let isIn = number <= game.playerCount
                Button {
                    withAnimation(.spring(duration: 0.4, bounce: 0.5)) { game.playerCount = number }
                } label: {
                    Image(.logo).resizable().scaledToFit()
                        // The card is almost as light as the page.
                        .shadow(color: .black.opacity(0.22), radius: 5, y: 2)
                        .saturation(isIn ? 1 : 0).opacity(isIn ? 1 : 0.35)
                        .scaleEffect(isIn ? 1 : 0.86)
                        .rotationEffect(.degrees(isIn ? (number.isMultiple(of: 2) ? 5 : -5) : 0))
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: 360)
        .accessibilityRepresentation {
            Stepper("\(game.playerCount) people", value: $game.playerCount, in: 1...Catalog.maxPlayers)
        }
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
