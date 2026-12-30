import Foundation
import Observation

/// One round on this device: everybody answers in turn, then you swipe together.
@Observable
final class LocalGame {
    enum Stage: Equatable {
        case setup
        case handover
        case preferences
        case loading
        case swiping
        case result(Outcome)
        case failed(String)
    }

    typealias Deal = @Sendable ([Preferences], SessionFilters, [String]) async throws -> [ResultCard]

    private(set) var stage = Stage.setup
    /// Skips all questions and hides the match score.
    private(set) var isSurprise: Bool
    var playerCount = 2
    /// Index of the person answering right now.
    private(set) var turn = 0
    var preferences: [Preferences] = []
    private(set) var cards: [ResultCard] = []
    private var decisions: [(card: ResultCard, decision: Decision)] = []
    private var roundID = ""
    /// Running while more titles are on their way.
    @ObservationIgnored private(set) var refill: Task<Void, Never>?
    /// No more titles to deal.
    @ObservationIgnored private var isComplete = false
    /// Matches of earlier rounds, so the next one brings something new.
    private var matched: [String] = []

    @ObservationIgnored private let library: Library
    @ObservationIgnored private let dealCards: Deal

    init(
        surprise: Bool = false,
        library: Library,
        deal: @escaping Deal = { try await API.shared.deck(preferences: $0, filters: $1, hidden: $2) }
    ) {
        isSurprise = surprise
        self.library = library
        dealCards = deal
        if surprise {
            preferences = [Preferences(chaos: true)]
            stage = .loading
        }
    }

    var remaining: [ResultCard] { Array(cards.dropFirst(decisions.count)) }
    var canUndo: Bool { !decisions.isEmpty }
    /// Leaving now would lose answers or swipes.
    var isInProgress: Bool {
        switch stage {
        case .handover, .preferences, .loading, .swiping: true
        case .setup, .result, .failed: false
        }
    }

    func begin() {
        // The device's owner usually goes first, so their last answers are the start.
        preferences = (0..<playerCount).map { $0 == 0 ? library.startingPreferences : Preferences() }
        turn = 0
        stage = playerCount > 1 ? .handover : .preferences
    }

    func startAnswering() {
        stage = .preferences
    }

    /// Back from the first question.
    func leaveQuestions() {
        stage = turn > 0 ? .handover : .setup
    }

    func finishAnswering() {
        if turn == 0 { library.setPreferences(preferences[0]) }
        if turn < playerCount - 1 {
            turn += 1
            stage = .handover
        } else {
            stage = .loading
        }
    }

    /// Fetches the deck. Runs while the loading screen is visible.
    func deal() async {
        do {
            async let pause: Void = Task.sleep(for: .seconds(1.2)) // long enough to read
            cards = try await dealCards(preferences, library.filters, library.hiddenKeys + matched)
            try await pause
            decisions = []
            refill = nil
            isComplete = false
            roundID = UUID().uuidString.lowercased()
            stage = cards.isEmpty ? .result(.empty) : .swiping
        } catch {
            if Task.isCancelled { return }
            stage = .failed(ErrorText.message(for: error))
        }
    }

    func decide(_ card: ResultCard, _ decision: Decision) {
        guard stage == .swiping, remaining.first == card else { return }
        if decision == .like {
            matched.append(card.id)
            return finish(Outcome(kind: .final, items: [card]))
        }
        library.hide(card, as: decision)
        decisions.append((card, decision))
        if isComplete { finishWithoutMatch() } else { dealMore() }
    }

    /// Adds titles before the deck runs out, so the round goes on until there is a match.
    private func dealMore() {
        guard refill == nil, remaining.count < Catalog.refillBelow else { return }
        let round = roundID
        refill = Task {
            let new = try? await dealCards(preferences, library.filters, library.hiddenKeys + matched + cards.map(\.id))
            guard round == roundID, stage == .swiping else { return }
            refill = nil
            let known = Set(cards.map(\.id))
            let fresh = (new ?? []).filter { !known.contains($0.id) }
            cards += fresh
            // After an error the next swipe tries again.
            isComplete = new != nil && fresh.isEmpty
            finishWithoutMatch()
        }
    }

    private func finishWithoutMatch() {
        guard remaining.isEmpty else { return }
        // Titles already seen are no suggestion.
        let skipped = decisions.filter { $0.decision == .skip }.map(\.card).sorted { $0.matchScore > $1.matchScore }
        finish(skipped.isEmpty ? .empty : Outcome(kind: .close, items: Array(skipped.prefix(3))))
    }

    func undo() {
        guard stage == .swiping, let last = decisions.popLast() else { return }
        library.unhide(last.card, as: last.decision)
    }

    func playAgain() {
        stage = .loading
    }

    /// Back to the start with looser filters.
    func adjust() {
        isSurprise = false
        stage = .setup
    }

    private func finish(_ outcome: Outcome) {
        library.addMatch(roundID: roundID, source: .local, outcome: outcome)
        stage = .result(outcome)
    }
}
