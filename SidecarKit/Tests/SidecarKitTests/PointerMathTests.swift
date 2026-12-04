import CoreGraphics
import XCTest
@testable import SidecarKit

final class ClickCounterTests: XCTestCase {
    private func time(_ seconds: TimeInterval) -> Date {
        Date(timeIntervalSinceReferenceDate: seconds)
    }

    func testFirstPressCountsOne() {
        var counter = ClickCounter()
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0)), 1)
    }

    func testSecondPressSoonAndNearbyCountsTwo() {
        var counter = ClickCounter()
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 104, y: 104), now: time(0.3)), 2)
    }

    func testThirdPressSoonAndNearbyCountsThree() {
        var counter = ClickCounter()
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0.3))
        // 0.6 s after the first press but 0.3 s after the second: each press is timed from the last.
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0.6)), 3)
    }

    func testALaterPressCountsOne() {
        var counter = ClickCounter()
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0.5)), 1)
    }

    func testAPressExactly400MillisecondsLaterCountsOne() {
        var counter = ClickCounter()
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0.4)), 1)
    }

    func testAFartherPressCountsOne() {
        var counter = ClickCounter()
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 120, y: 100), now: time(0.1)), 1)
    }

    func testAPressExactly8PointsAwayCountsOne() {
        var counter = ClickCounter()
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        XCTAssertEqual(counter.nextClickCount(at: CGPoint(x: 108, y: 100), now: time(0.1)), 1)
    }

    /// The mouse-up that follows a press reports the same click state, read from here.
    func testLastDownRemembersTheLatestPress() {
        var counter = ClickCounter()
        XCTAssertNil(counter.lastDown)
        _ = counter.nextClickCount(at: CGPoint(x: 100, y: 100), now: time(0))
        _ = counter.nextClickCount(at: CGPoint(x: 101, y: 102), now: time(0.2))
        XCTAssertEqual(counter.lastDown?.clicks, 2)
        XCTAssertEqual(counter.lastDown?.point, CGPoint(x: 101, y: 102))
        XCTAssertEqual(counter.lastDown?.time, time(0.2))
    }
}

final class PointerMathTests: XCTestCase {
    /// A display to the right of the main one and higher up, so nothing starts at zero.
    private let bounds = CGRect(x: 1920, y: -300, width: 1000, height: 600)

    func testLocationScalesIntoTheDisplay() {
        let point = PointerMath.location(of: PointerEvent(phase: .hover, x: 0.25, y: 0.5), in: bounds)
        XCTAssertEqual(point, CGPoint(x: 2170, y: 0))
    }

    func testLocationAtZeroIsTheDisplaysOrigin() {
        let point = PointerMath.location(of: PointerEvent(phase: .hover, x: 0, y: 0), in: bounds)
        XCTAssertEqual(point, CGPoint(x: 1920, y: -300))
    }

    func testLocationAtOneIsTheLastPointInsideTheDisplay() {
        let point = PointerMath.location(of: PointerEvent(phase: .hover, x: 1, y: 1), in: bounds)
        XCTAssertEqual(point, CGPoint(x: 2919, y: 299))
    }

    func testLocationBelowZeroIsClampedInsideTheDisplay() {
        let point = PointerMath.location(of: PointerEvent(phase: .drag, x: -0.5, y: -1e30), in: bounds)
        XCTAssertEqual(point, CGPoint(x: 1920, y: -300))
    }

    func testLocationAboveOneIsClampedInsideTheDisplay() {
        let point = PointerMath.location(of: PointerEvent(phase: .drag, x: 1.5, y: 1e30), in: bounds)
        XCTAssertEqual(point, CGPoint(x: 2919, y: 299))
    }

    private let displays = [
        CGRect(x: 0, y: 0, width: 1920, height: 1080),
        CGRect(x: 1920, y: 0, width: 1000, height: 2000),
    ]

    func testClampLeavesAPointOnADisplayAlone() {
        XCTAssertEqual(PointerMath.clampToDisplays(CGPoint(x: 2500, y: 1500), displays: displays), CGPoint(x: 2500, y: 1500))
    }

    func testClampMovesAPointOffEveryDisplayToTheNearestOne() {
        // Below the first display (421 points away) and left of the second (1420 away).
        XCTAssertEqual(PointerMath.clampToDisplays(CGPoint(x: 500, y: 1500), displays: displays), CGPoint(x: 500, y: 1079))
    }

    func testClampStopsOnePointInsideTheFarEdges() {
        XCTAssertEqual(PointerMath.clampToDisplays(CGPoint(x: 3000, y: 2500), displays: displays), CGPoint(x: 2919, y: 1999))
    }

    func testClampStopsAtTheNearEdges() {
        XCTAssertEqual(PointerMath.clampToDisplays(CGPoint(x: -50, y: -50), displays: displays), CGPoint(x: 0, y: 0))
    }

    /// A display's right and bottom edges are just outside it.
    func testClampPullsAPointOnTheFarEdgeInside() {
        XCTAssertEqual(PointerMath.clampToDisplays(CGPoint(x: 2920, y: 500), displays: displays), CGPoint(x: 2919, y: 500))
    }

    func testClampWithNoDisplaysLeavesThePointAlone() {
        XCTAssertEqual(PointerMath.clampToDisplays(CGPoint(x: 12, y: 34), displays: []), CGPoint(x: 12, y: 34))
    }
}
