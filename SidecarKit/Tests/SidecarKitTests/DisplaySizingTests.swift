import XCTest
@testable import SidecarKit

final class DisplaySizingTests: XCTestCase {
    private func screen(_ width: Int, _ height: Int, refreshRate: Int = 60) -> ScreenInfo {
        ScreenInfo(deviceName: "Phone", widthPixels: width, heightPixels: height, scale: 3, maxRefreshRate: refreshRate)
    }

    func testPixelSizeKeepsAScreenThatFits() {
        let (width, height) = DisplaySizing.pixelSize(for: screen(1878, 2670))
        XCTAssertEqual(width, 1878)
        XCTAssertEqual(height, 2670)
    }

    func testPixelSizeCapsTheLongerSideAndKeepsTheShape() {
        let (width, height) = DisplaySizing.pixelSize(for: screen(7680, 4320))
        XCTAssertEqual(width, 3840)
        XCTAssertEqual(height, 2160)

        let (tallWidth, tallHeight) = DisplaySizing.pixelSize(for: screen(4320, 7680))
        XCTAssertEqual(tallWidth, 2160)
        XCTAssertEqual(tallHeight, 3840)
    }

    func testPixelSizeRaisesASideBelow320() {
        let (width, height) = DisplaySizing.pixelSize(for: screen(100, 200))
        XCTAssertEqual(width, 320)
        XCTAssertEqual(height, 320)

        let (zeroWidth, zeroHeight) = DisplaySizing.pixelSize(for: screen(0, -5))
        XCTAssertEqual(zeroWidth, 320)
        XCTAssertEqual(zeroHeight, 320)
    }

    func testPixelSizeReturnsEvenNumbersForOddInput() {
        let (width, height) = DisplaySizing.pixelSize(for: screen(1179, 2555))
        XCTAssertEqual(width, 1178)
        XCTAssertEqual(height, 2554)
    }

    /// Scaling down can land on an odd number too: 2003 × 3840 / 5001 is 1537.99…, cut to 1537.
    func testPixelSizeIsEvenAfterCapping() {
        let (width, height) = DisplaySizing.pixelSize(for: screen(5001, 2003))
        XCTAssertEqual(width, 3840)
        XCTAssertEqual(height, 1536)
    }

    func testFrameRateBelow30Gives30() {
        XCTAssertEqual(DisplaySizing.frameRate(for: screen(1000, 2000, refreshRate: 24)), 30)
        XCTAssertEqual(DisplaySizing.frameRate(for: screen(1000, 2000, refreshRate: 0)), 30)
    }

    func testFrameRateAbove120Gives120() {
        XCTAssertEqual(DisplaySizing.frameRate(for: screen(1000, 2000, refreshRate: 144)), 120)
    }

    func testFrameRateInRangeIsKept() {
        XCTAssertEqual(DisplaySizing.frameRate(for: screen(1000, 2000, refreshRate: 60)), 60)
        XCTAssertEqual(DisplaySizing.frameRate(for: screen(1000, 2000, refreshRate: 120)), 120)
    }

    func testBitrateUpTo60FramesIs20Megabits() {
        XCTAssertEqual(DisplaySizing.bitrate(fps: 60), 20_000_000)
        XCTAssertEqual(DisplaySizing.bitrate(fps: 30), 20_000_000)
    }

    func testBitrateAbove60FramesIs30Megabits() {
        XCTAssertEqual(DisplaySizing.bitrate(fps: 120), 30_000_000)
        XCTAssertEqual(DisplaySizing.bitrate(fps: 61), 30_000_000)
    }
}
