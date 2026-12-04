import CoreGraphics
import XCTest
@testable import SidecarKit

final class PointerTrackerTests: XCTestCase {
    /// A tracker that has already seen one (empty) movement at 10 s, so the next call is timed from there.
    private func startedTracker(sensitivity: CGFloat? = nil) -> PointerTracker {
        var tracker = PointerTracker()
        if let sensitivity { tracker.sensitivity = sensitivity }
        _ = tracker.delta(for: .zero, now: 10)
        return tracker
    }

    func testSensitivityStartsAt1Point6() {
        XCTAssertEqual(PointerTracker().sensitivity, 1.6)
    }

    func testNoMovementGivesNoMovement() {
        var tracker = startedTracker()
        XCTAssertEqual(tracker.delta(for: .zero, now: 10.5), .zero)
    }

    func testSlowMovementIsScaledByAboutTheSensitivity() {
        var tracker = startedTracker()
        // 6 points in 1 s: gain 1.6 × (1 + 6/600) = 1.616, so 9.696, of which 9 whole points are sent.
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 6, y: 0), now: 11), CGPoint(x: 9, y: 0))
    }

    func testAt600PointsPerSecondTheGainIsTwiceTheSensitivity() {
        var tracker = startedTracker()
        // 300 points (84, 288) in 0.5 s: gain 3.2, so (268.8, 921.6).
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 84, y: 288), now: 10.5), CGPoint(x: 268, y: 921))
    }

    func testAt600PointsPerSecondWithSensitivity1TheGainIs2() {
        var tracker = startedTracker(sensitivity: 1)
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 300, y: 0), now: 10.5), CGPoint(x: 600, y: 0))
    }

    func testAt1500PointsPerSecondTheGainIs3Point5TimesTheSensitivity() {
        var tracker = startedTracker()
        // 150 points (42, 144) in 0.1 s: gain 5.6, so (235.2, 806.4).
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 42, y: 144), now: 10.1), CGPoint(x: 235, y: 806))
    }

    func testAbove1500PointsPerSecondTheGainStaysAt3Point5TimesTheSensitivity() {
        var tracker = startedTracker()
        // The same 150 points in 0.025 s, 6000 points per second, move the cursor no farther.
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 42, y: 144), now: 10.025), CGPoint(x: 235, y: 806))
    }

    func testMovementBackwardsGivesNegativeMovement() {
        var tracker = startedTracker()
        XCTAssertEqual(tracker.delta(for: CGPoint(x: -84, y: -288), now: 10.5), CGPoint(x: -268, y: -921))
    }

    func testTheFirstCallIsTimedAsOneFrameAt60PerSecond() {
        var tracker = PointerTracker()
        // 4 points in 1/60 s is 240 points per second: gain 1.6 × 1.4 = 2.24, so 8.96.
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 4, y: 0), now: 10), CGPoint(x: 8, y: 0))
    }

    func testTwoCallsAtTheSameTimeAreTimedAsOneFrameAt240PerSecond() {
        var tracker = startedTracker()
        // 1 point in 1/240 s is 240 points per second: gain 2.24, not the 5.6 of an instant movement.
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 1, y: 0), now: 10), CGPoint(x: 2, y: 0))
    }

    func testTheFractionalRemainderIsAddedToTheNextCall() {
        var tracker = startedTracker(sensitivity: 1)
        // 0.4 points a second is barely accelerated: each call adds just over 0.4.
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 0.4, y: 0), now: 11), .zero)
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 0.4, y: 0), now: 12), .zero)
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 0.4, y: 0), now: 13), CGPoint(x: 1, y: 0))
    }

    func testTheRemainderIsKeptForEachDirectionSeparately() {
        var tracker = startedTracker(sensitivity: 1)
        _ = tracker.delta(for: CGPoint(x: 0.4, y: -0.4), now: 11)
        _ = tracker.delta(for: CGPoint(x: 0.4, y: -0.4), now: 12)
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 0.4, y: -0.4), now: 13), CGPoint(x: 1, y: -1))
    }

    func testResetClearsTheRemainder() {
        var tracker = startedTracker(sensitivity: 1)
        _ = tracker.delta(for: CGPoint(x: 0.4, y: 0), now: 11)
        _ = tracker.delta(for: CGPoint(x: 0.4, y: 0), now: 12)
        tracker.reset()
        // Without the reset this third 0.4 would complete a whole point.
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 0.4, y: 0), now: 13), .zero)
    }

    func testResetMakesTheNextCallAFirstCall() {
        var tracker = startedTracker()
        tracker.reset()
        // Timed as 1/60 s (60 points per second, gain 1.76), not as 1/240 s after the call at 10 s (gain 2.24).
        XCTAssertEqual(tracker.delta(for: CGPoint(x: 1, y: 0), now: 10), CGPoint(x: 1, y: 0))
    }

    func testResetKeepsTheSensitivity() {
        var tracker = startedTracker(sensitivity: 1)
        tracker.reset()
        XCTAssertEqual(tracker.sensitivity, 1)
    }
}
