import Foundation
import Testing
@testable import SwipeAndChill

struct LibraryTests {
    private let user = "user"

    @Test func guestDataSurvivesARestart() {
        let file = temporaryFile()
        let library = Library(file: file, remote: nil)
        library.setProvider(8, selected: true)
        library.hide(makeCard(1), as: .seen)
        library.hide(makeCard(2), as: .skip)

        let reopened = Library(file: file, remote: nil)
        #expect(reopened.data.providers == [8])
        #expect(reopened.seen.map(\.id) == ["movie:1"])
        #expect(reopened.skipped.map(\.id) == ["movie:2"])
    }

    @Test func firstSignInMovesGuestDataIntoTheAccount() async {
        var stored = LibrarySnapshot()
        stored.name = "Ada"
        stored.providers = [9]
        let remote = FakeRemote(stored)
        let library = Library(file: temporaryFile(), remote: remote)
        library.hide(makeCard(1), as: .seen)
        library.setProvider(8, selected: true)

        await library.attach(to: user)
        #expect(library.data.name == "Ada")
        #expect(Set(library.data.providers) == [8, 9])
        #expect(library.seen.count == 1)

        await library.attach(to: user)
        #expect(await remote.merged.count == 1)
    }

    @Test func theAccountWinsAfterwards() async {
        let remote = FakeRemote()
        let library = Library(file: temporaryFile(), remote: remote)
        await library.attach(to: user, fallbackName: "ada")
        #expect(library.data.name == "ada")

        var changed = LibrarySnapshot()
        changed.name = "Ada"
        changed.providers = [337]
        await remote.setStored(changed)
        await library.refresh()
        #expect(library.data.name == "Ada")
        #expect(library.data.providers == [337])
    }

    @Test func signingOutClearsTheDevice() async {
        let library = Library(file: temporaryFile(), remote: FakeRemote())
        await library.attach(to: user)
        library.setProvider(8, selected: true)
        await library.attach(to: nil)
        #expect(library.data == LibrarySnapshot())
    }

    @Test func aGuestKeepsEverythingWhenNobodyIsSignedIn() async {
        let library = Library(file: temporaryFile(), remote: FakeRemote())
        library.setProvider(8, selected: true)
        await library.attach(to: nil)
        #expect(library.data.providers == [8])
    }

    @Test func changesArriveInOrder() async {
        let remote = FakeRemote()
        let library = Library(file: temporaryFile(), remote: remote)
        await library.attach(to: user)
        library.setProvider(1, selected: true)
        library.setProvider(1, selected: false)
        library.setProvider(2, selected: true)
        await library.refresh() // waits for pending changes
        #expect(await remote.changes == [
            .provider(1, selected: true), .provider(1, selected: false), .provider(2, selected: true)
        ])
    }

    @Test func offlineChangesAreReported() async {
        let remote = FakeRemote()
        let library = Library(file: temporaryFile(), remote: remote)
        await library.attach(to: user)
        await remote.setOffline(true)
        await library.refresh()
        #expect(library.syncFailed)
        await remote.setOffline(false)
        await library.refresh()
        #expect(!library.syncFailed)
    }

    @Test func theSyncStateFollowsTheAccount() async {
        let remote = FakeRemote()
        let library = Library(file: temporaryFile(), remote: remote)
        library.setProvider(8, selected: true)
        await remote.setOffline(true)
        await library.attach(to: user)
        #expect(library.syncState == .failed)
        #expect(library.data.providers == [8])

        // The first load failed, and trying again still moves the guest's data.
        await remote.setOffline(false)
        await remote.setDuringLoad { @MainActor in
            #expect(library.syncState == .syncing)
            #expect(library.isLoadingAccount)
        }
        await library.refresh()
        #expect(library.syncState != .failed && library.syncState != .syncing)
        #expect(!library.isLoadingAccount)
        #expect(await remote.merged.count == 1)

        library.setProvider(9, selected: true)
        #expect(library.syncState == .syncing)
    }

    @Test func aChangeDuringARefreshIsKept() async {
        let remote = FakeRemote()
        let library = Library(file: temporaryFile(), remote: remote)
        await library.attach(to: user)
        await remote.setDuringLoad { @MainActor in library.setProvider(8, selected: true) }
        await library.refresh()
        #expect(library.data.providers == [8])
    }

    @Test func aResetForgetsOnlyWhatWasSwiped() async {
        let remote = FakeRemote()
        let library = Library(file: temporaryFile(), remote: remote)
        await library.attach(to: user, fallbackName: "Ada")
        library.setProvider(8, selected: true)
        library.hide(makeCard(1), as: .seen)
        library.hide(makeCard(2), as: .skip)
        library.addMatch(roundID: "a", source: .local, outcome: Outcome(kind: .final, items: [makeCard(3)]))
        library.reset()
        #expect(library.data.matches.isEmpty && library.data.hidden.isEmpty)
        #expect(library.data.providers == [8])
        #expect(library.data.name == "Ada")
        await library.refresh() // waits for pending changes
        #expect(await remote.changes.last == .reset)
    }

    @Test func aRoundIsRecordedOnce() {
        let library = Library(file: temporaryFile(), remote: nil)
        let outcome = Outcome(kind: .final, items: [makeCard(1)])
        library.addMatch(roundID: "a", source: .room, outcome: outcome)
        library.addMatch(roundID: "a", source: .room, outcome: outcome)
        library.addMatch(roundID: "b", source: .room, outcome: .empty)
        #expect(library.data.matches.count == 1)
    }

    @Test func movieAndSeriesWithTheSameIDAreDifferent() {
        let library = Library(file: temporaryFile(), remote: nil)
        library.hide(makeCard(7, .movie), as: .seen)
        library.hide(makeCard(7, .tv), as: .seen)
        library.unhide(makeCard(7, .tv), as: .seen)
        #expect(library.hiddenKeys == ["movie:7"])
    }
}
