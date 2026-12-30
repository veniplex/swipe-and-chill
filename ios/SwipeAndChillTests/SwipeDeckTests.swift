import CoreGraphics
import Testing
@testable import SwipeAndChill

struct SwipeDeckTests {
    @Test func aCardFliesWhereItWasSwiped() {
        let upLeft = Fling(from: CGSize(width: -90, height: -60), toward: CGSize(width: -300, height: -200), speed: 1500)
        #expect(upLeft.end.width < -900)
        #expect(upLeft.end.height < -600)

        let downRight = Fling(from: CGSize(width: 90, height: 60), toward: CGSize(width: 300, height: 200), speed: 1500)
        #expect(downRight.end.width > 900)
        #expect(downRight.end.height > 600)
    }

    @Test func aFasterSwipeFliesFaster() {
        let direction = CGSize(width: 1, height: 0)
        let slow = Fling(from: .zero, toward: direction, speed: 0)
        let fast = Fling(from: .zero, toward: direction, speed: 4000)
        #expect(fast.duration < slow.duration)
        #expect(slow.duration <= 0.38)
    }

    @Test func theDirectionDecides() {
        #expect(Decision(swipe: CGSize(width: 120, height: -80), beyond: 100) == .like)
        #expect(Decision(swipe: CGSize(width: -120, height: -80), beyond: 100) == .skip)
        #expect(Decision(swipe: CGSize(width: -80, height: -120), beyond: 100) == .seen)
        #expect(Decision(swipe: CGSize(width: 40, height: 300), beyond: 100) == nil)
    }
}
