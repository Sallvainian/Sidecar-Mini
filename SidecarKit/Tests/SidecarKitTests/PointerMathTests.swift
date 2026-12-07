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

    // MARK: - Where the Mac's pointer is in the picture (E05-REQ-13)

    /// The part of the Mac the picture shows: 1000 by 800 points, 2000 to the right of the
    /// main display's corner.
    private let frame = CGRect(x: 2000, y: 0, width: 1000, height: 800)

    private func assertPosition(_ found: PointerPosition?, _ x: Float, _ y: Float, _ message: String = "",
                                file: StaticString = #filePath, line: UInt = #line) {
        guard let found else { return XCTFail("no position, not \(x), \(y). \(message)", file: file, line: line) }
        XCTAssertEqual(found.x, x, accuracy: 0.0001, "across. \(message)", file: file, line: line)
        XCTAssertEqual(found.y, y, accuracy: 0.0001, "down. \(message)", file: file, line: line)
    }

    /// E05-REQ-13: a pointer a quarter of the way across and down the frame is at (0.25, 0.25),
    /// one on the frame's top-left corner at (0, 0) and one on its bottom-right corner at (1, 1).
    func testPositionIsThePointersShareOfTheFrame() {
        assertPosition(PointerMath.position(of: CGPoint(x: 2250, y: 200), in: frame), 0.25, 0.25)
        assertPosition(PointerMath.position(of: CGPoint(x: 2000, y: 0), in: frame), 0, 0)
        assertPosition(PointerMath.position(of: CGPoint(x: 3000, y: 800), in: frame), 1, 1)
        XCTAssertEqual(PointerMath.position(of: CGPoint(x: 2250, y: 200), in: frame), PointerPosition(x: 0.25, y: 0.25))
        XCTAssertEqual(PointerMath.position(of: CGPoint(x: 2250, y: 200), in: frame)?.isInPicture, true)
    }

    /// E05-REQ-13: a pointer beside the frame is not moved to its nearest edge: 100 points to
    /// its left is −0.1 across, and 100 to its right 1.1, so the phone can tell it is elsewhere.
    func testPositionOutsideTheFrameIsBelow0OrAbove1() {
        let left = PointerMath.position(of: CGPoint(x: 1900, y: 400), in: frame)
        assertPosition(left, -0.1, 0.5)
        XCTAssertEqual(left?.isInPicture, false)
        let right = PointerMath.position(of: CGPoint(x: 3100, y: 400), in: frame)
        assertPosition(right, 1.1, 0.5)
        XCTAssertEqual(right?.isInPicture, false)
        assertPosition(PointerMath.position(of: CGPoint(x: 2500, y: -160), in: frame), 0.5, -0.2, "above")
        assertPosition(PointerMath.position(of: CGPoint(x: 2500, y: 1040), in: frame), 0.5, 1.3, "below")
    }

    /// E05-REQ-13: with a frame or a point that gives no answer there is no position, so the
    /// Mac sends nothing and never a number that is none.
    func testPositionIsNilForAnUnusableFrameOrPoint() {
        let point = CGPoint(x: 2250, y: 200)
        let frames: [CGRect] = [
            .zero, .null, .infinite,
            CGRect(x: 2000, y: 0, width: 0, height: 800), CGRect(x: 2000, y: 0, width: 1000, height: 0),
            CGRect(x: 2000, y: 0, width: CGFloat.infinity, height: 800), CGRect(x: 2000, y: 0, width: 1000, height: CGFloat.nan),
            CGRect(x: CGFloat.nan, y: 0, width: 1000, height: 800), CGRect(x: 2000, y: -CGFloat.infinity, width: 1000, height: 800),
        ]
        for unusable in frames {
            XCTAssertNil(PointerMath.position(of: point, in: unusable), "\(unusable)")
        }
        let points = [CGPoint(x: CGFloat.nan, y: 200), CGPoint(x: 2250, y: CGFloat.nan), CGPoint(x: CGFloat.infinity, y: 200),
                      CGPoint(x: 2250, y: -CGFloat.infinity), CGPoint(x: CGFloat.greatestFiniteMagnitude, y: 200)]
        for unusable in points {
            XCTAssertNil(PointerMath.position(of: unusable, in: frame), "\(unusable)")
        }
        // Every answer there is can be sent and read back.
        for x in stride(from: CGFloat(-5000), through: 9000, by: 875) {
            guard let position = PointerMath.position(of: CGPoint(x: x, y: x / 3), in: frame) else {
                XCTFail("no position for a pointer at \(x)")
                continue
            }
            XCTAssertTrue(position.x.isFinite && position.y.isFinite, "\(x)")
            let (type, payload) = Message.pointerPosition(position).encoded()
            XCTAssertEqual(try Message.decode(type: type.rawValue, payload: payload), .pointerPosition(position), "\(x)")
        }
    }

    /// E05-REQ-13: the position is the inverse of the touch mapping. A touch at (0.25, 0.75)
    /// of the picture puts the Mac's pointer on a screen point, and that point's position in
    /// the same frame is (0.25, 0.75) again; so too in a frame that starts nowhere near zero.
    func testPositionIsTheInverseOfTheTouchMapping() {
        for area in [frame, bounds, CGRect(x: -1512, y: 982, width: 1512, height: 982)] {
            for (x, y): (Float, Float) in [(0.25, 0.75), (0, 0), (0.5, 0.5), (0.9, 0.1)] {
                let onTheMac = PointerMath.location(of: PointerEvent(phase: .hover, x: x, y: y), in: area)
                assertPosition(PointerMath.position(of: onTheMac, in: area), x, y, "a touch at \(x), \(y) in \(area)")
            }
        }
        XCTAssertEqual(PointerMath.position(of: PointerMath.location(of: PointerEvent(phase: .hover, x: 0.25, y: 0.75), in: frame), in: frame),
                       PointerPosition(x: 0.25, y: 0.75))
    }

    /// E05-REQ-13: the Mac sends a position only when it differs from the last one sent. Of
    /// p, p, q, nothing, q it sends p, then q, and nothing the other three times: no position
    /// (no usable frame) is not sent and not remembered, so the q after it is still the one
    /// the phone has.
    func testThePositionIsSentOnlyWhenItMoved() {
        let p = PointerPosition(x: 0.25, y: 0.75), q = PointerPosition(x: 0.5, y: 0.75)
        var rule = PointerPositionSendRule()
        XCTAssertNil(rule.lastSent)
        XCTAssertEqual(rule.check(p), p, "the first position of a session is sent as it stands")
        XCTAssertNil(rule.check(p), "the pointer did not move")
        XCTAssertEqual(rule.check(q), q)
        XCTAssertNil(rule.check(nil), "no position is not sent")
        XCTAssertEqual(rule.lastSent, q, "no position is not remembered")
        XCTAssertNil(rule.check(q), "the phone has this position already")
        // Back where it was is a move like any other, and so is a pointer leaving the picture.
        XCTAssertEqual(rule.check(p), p)
        let away = PointerPosition(x: 1.1, y: 0.5)
        XCTAssertEqual(rule.check(away), away, "a position off the picture is sent as it is")
        XCTAssertNil(rule.check(away))
        // A new phone gets a new rule, and with it the position as it stands.
        var next = PointerPositionSendRule()
        XCTAssertEqual(next.check(away), away)
        // One check for each picture at 60 pictures a second.
        XCTAssertEqual(PointerPositionSendRule.checkEvery, 1.0 / 60, accuracy: 1e-12)
    }
}
