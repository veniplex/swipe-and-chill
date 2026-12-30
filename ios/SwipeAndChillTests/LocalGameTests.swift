import Foundation
import Testing
@testable import SwipeAndChill

struct LocalGameTests {
    private let library = Library(file: temporaryFile(), remote: nil)

    private func dealt(_ cards: [ResultCard]) async -> LocalGame {
        let game = LocalGame(library: library) { _, _, _ in cards }
        game.playerCount = 1
        game.begin()
        game.finishAnswering()
        await game.deal()
        return game
    }

    @Test func everyoneAnswersInTurn() {
        let game = LocalGame(library: library) { _, _, _ in [] }
        game.begin()
        #expect(game.stage == .handover)
        game.startAnswering()
        game.preferences[0].moods = ["funny"]
        game.finishAnswering()
        #expect(game.stage == .handover)
        #expect(game.turn == 1)
        #expect(game.preferences[1].moods.isEmpty)
        game.startAnswering()
        game.finishAnswering()
        #expect(game.stage == .loading)
        #expect(library.data.preferences?.moods == ["funny"])
    }

    @Test func aLikeEndsTheRound() async {
        let game = await dealt([makeCard(1), makeCard(2)])
        game.decide(makeCard(1), .skip)
        game.decide(makeCard(2), .like)
        #expect(game.stage == .result(Outcome(kind: .final, items: [makeCard(2)])))
        #expect(library.data.matches.count == 1)
    }

    @Test func skippedTitlesAreTheNextBestThing() async {
        let game = await dealt((1...5).map { makeCard($0) })
        game.decide(makeCard(1), .seen)
        for id in 2...5 { game.decide(makeCard(id), .skip) }
        await game.refill?.value // finds nothing new
        #expect(game.stage == .result(Outcome(kind: .close, items: [makeCard(2), makeCard(3), makeCard(4)])))
    }

    @Test func moreTitlesFollowUntilThereIsAMatch() async {
        let all = (1...12).map { makeCard($0) }
        let game = LocalGame(surprise: true, library: library) { _, _, hidden in
            Array(all.filter { !hidden.contains($0.id) }.prefix(6))
        }
        await game.deal()
        for id in 1...6 { game.decide(makeCard(id), .skip) }
        #expect(game.stage == .swiping)
        await game.refill?.value
        #expect(game.remaining == Array(all.suffix(6)))
        game.decide(makeCard(7), .like)
        #expect(game.stage == .result(Outcome(kind: .final, items: [makeCard(7)])))
    }

    @Test func anErrorWhileDealingMoreEndsTheRoundWithWhatThereIs() async {
        let game = LocalGame(surprise: true, library: library) { _, _, hidden in
            if hidden.isEmpty { return [makeCard(1)] }
            throw APIError(status: 502, code: "tmdb_unavailable")
        }
        await game.deal()
        game.decide(makeCard(1), .skip)
        await game.refill?.value
        #expect(game.stage == .result(Outcome(kind: .close, items: [makeCard(1)])))
    }

    @Test func undoAlsoUnhides() async {
        let game = await dealt([makeCard(1), makeCard(2)])
        game.decide(makeCard(1), .seen)
        #expect(library.seen.count == 1)
        game.undo()
        #expect(library.seen.isEmpty)
        #expect(game.remaining.first == makeCard(1))
        #expect(!game.canUndo)
    }

    @Test func theNextRoundLeavesOutMatches() async {
        let deck = [makeCard(1), makeCard(2)]
        let game = LocalGame(surprise: true, library: library) { _, _, hidden in
            deck.filter { !hidden.contains($0.id) }
        }
        await game.deal()
        game.decide(makeCard(1), .like)
        game.playAgain()
        await game.deal()
        #expect(game.remaining == [makeCard(2)])
    }

    @Test func anEmptyDeckIsExplained() async {
        let game = await dealt([])
        #expect(game.stage == .result(.empty))
        #expect(library.data.matches.isEmpty)
    }

    @Test func serverErrorsAreShown() async {
        let game = LocalGame(surprise: true, library: library) { _, _, _ in throw APIError(status: 502, code: "tmdb_unavailable") }
        await game.deal()
        guard case .failed = game.stage else { Issue.record("unexpected stage"); return }
    }
}
