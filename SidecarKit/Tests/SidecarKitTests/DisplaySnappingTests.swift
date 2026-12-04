import CoreGraphics
import XCTest
@testable import SidecarKit

final class DisplaySnappingTests: XCTestCase {
    private let main = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    /// The phone's display; where it starts doesn't matter, only its size.
    private let phone = CGRect(x: 5000, y: 5000, width: 500, height: 1000)

    private func snap(_ x: CGFloat, _ y: CGFloat, others: [CGRect]? = nil) -> CGPoint {
        DisplaySnapping.snappedOrigin(moving: phone, others: others ?? [main], proposed: CGPoint(x: x, y: y))
    }

    func testDroppedPastTheRightEdgeLandsFlushAgainstIt() {
        XCTAssertEqual(snap(2000, 100), CGPoint(x: 1920, y: 100))
    }

    func testDroppedPastTheLeftEdgeLandsFlushAgainstIt() {
        XCTAssertEqual(snap(-600, 50), CGPoint(x: -500, y: 50))
    }

    func testDroppedBelowLandsFlushAgainstTheBottomEdge() {
        XCTAssertEqual(snap(700, 1200), CGPoint(x: 700, y: 1080))
    }

    func testDroppedAboveLandsFlushAgainstTheTopEdge() {
        XCTAssertEqual(snap(700, -1100), CGPoint(x: 700, y: -1000))
    }

    /// Dropped on top of the other display, 120 points from its right edge: that edge is nearest.
    func testDroppedOnTopOfADisplayMovesToItsNearestEdge() {
        XCTAssertEqual(snap(1800, 100), CGPoint(x: 1920, y: 100))
    }

    func testDroppedFarPastACornerKeeps40PointsOfSharedEdgeBelow() {
        // Below the main display, pulled left until 40 points (x 1880...1920) still touch.
        XCTAssertEqual(snap(2000, 5000), CGPoint(x: 1880, y: 1080))
    }

    func testDroppedFarPastACornerKeeps40PointsOfSharedEdgeBeside() {
        // Right of the main display, pulled down until 40 points (y 0...40) still touch.
        XCTAssertEqual(snap(9000, -2000), CGPoint(x: 1920, y: -960))
    }

    func testNeverLandsOnAThirdDisplay() {
        let third = CGRect(x: 1920, y: 0, width: 1000, height: 1000)
        // The nearest edge is the main display's right one, 20 points away, but the third
        // display is there; below the main display is the nearest free place.
        let landed = snap(1900, 100, others: [main, third])
        XCTAssertEqual(landed, CGPoint(x: 1880, y: 1080))
        let frame = CGRect(origin: landed, size: phone.size).insetBy(dx: 1, dy: 1)
        XCTAssertFalse(frame.intersects(main))
        XCTAssertFalse(frame.intersects(third))
    }

    func testResultIsRoundedToWholePoints() {
        XCTAssertEqual(snap(2000.4, 100.6), CGPoint(x: 1920, y: 101))
    }

    func testWithNoOtherDisplayItStaysWhereDropped() {
        XCTAssertEqual(snap(12.4, 7.6, others: []), CGPoint(x: 12, y: 8))
    }
}
