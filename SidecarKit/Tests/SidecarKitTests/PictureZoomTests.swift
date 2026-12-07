import CoreGraphics
import XCTest
@testable import SidecarKit

/// The picture's zoom on the phone: its five levels, which button is "off", the view kept
/// inside the picture, and where a touch on the magnified picture lands (E05-REQ-01 to -12).
final class PictureZoomTests: XCTestCase {
    /// A stream view that is not at the screen's corner, with the picture filling it.
    private let view = CGRect(x: 10, y: 20, width: 600, height: 400)

    /// A zoom stepped in `steps` times from 1x.
    private func zoomed(in steps: Int) -> PictureZoom {
        var zoom = PictureZoom()
        for _ in 0..<steps { zoom.step(.zoomIn) }
        return zoom
    }

    private func assertRect(_ found: CGRect, _ expected: CGRect, accuracy: CGFloat = 0.0001, _ message: String = "",
                            file: StaticString = #filePath, line: UInt = #line) {
        let worst = max(abs(found.minX - expected.minX), abs(found.minY - expected.minY),
                        abs(found.width - expected.width), abs(found.height - expected.height))
        XCTAssertLessThanOrEqual(worst, accuracy, "\(message): \(found), not \(expected)", file: file, line: line)
    }

    private func assertPoint(_ found: CGPoint, _ expected: CGPoint, accuracy: CGFloat = 0.0001, _ message: String = "",
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertLessThanOrEqual(max(abs(found.x - expected.x), abs(found.y - expected.y)), accuracy,
                                 "\(message): \(found), not \(expected)", file: file, line: line)
    }

    /// E05-REQ-01, -02: from 1x, zoom in goes to 1.5x, 2x, 3x and 4x, and at 4x changes nothing.
    func testZoomInStepsUpThroughTheFiveLevelsAndStopsAt4x() {
        XCTAssertEqual(PictureZoom.levels, [1, 1.5, 2, 3, 4])
        var zoom = PictureZoom()
        XCTAssertEqual(zoom.level, 1)
        XCTAssertEqual(zoom.middle, CGPoint(x: 0.5, y: 0.5))
        var seen: [CGFloat] = []
        for _ in 0..<5 {
            zoom.step(.zoomIn)
            seen.append(zoom.level)
        }
        XCTAssertEqual(seen, [1.5, 2, 3, 4, 4])
        // The step on the "off" button changed nothing at all.
        XCTAssertEqual(zoom, zoomed(in: 4))
    }

    /// E05-REQ-03: from 4x, zoom out goes to 3x, 2x, 1.5x and 1x, and at 1x changes nothing.
    func testZoomOutStepsDownThroughTheFiveLevelsAndStopsAt1x() {
        var zoom = zoomed(in: 4)
        XCTAssertEqual(zoom.level, 4)
        var seen: [CGFloat] = []
        for _ in 0..<5 {
            zoom.step(.zoomOut)
            seen.append(zoom.level)
        }
        XCTAssertEqual(seen, [3, 2, 1.5, 1, 1])
        XCTAssertEqual(zoom, PictureZoom())
    }

    /// E05-REQ-04, -05: zoom out is "off" only at 1x and zoom in only at 4x.
    func testZoomOutIsOffOnlyAt1xAndZoomInOnlyAt4x() {
        for (steps, level) in PictureZoom.levels.enumerated() {
            let zoom = zoomed(in: steps)
            XCTAssertEqual(zoom.level, level)
            XCTAssertEqual(zoom.isOff(.zoomOut), level == 1, "zoom out at \(level)x")
            XCTAssertEqual(zoom.isOff(.zoomIn), level == 4, "zoom in at \(level)x")
        }
    }

    /// E05-REQ-01 to -05: with the view in the middle, the picture point at the view's top-left
    /// corner is 0, 0.1667, 0.25, 0.3333 and 0.375 across and down at the five levels.
    func testTheTopLeftCornerOfTheCentredViewAtEachLevel() {
        let expected: [CGFloat] = [0, 0.1667, 0.25, 0.3333, 0.375]
        for (steps, share) in expected.enumerated() {
            let zoom = zoomed(in: steps)
            XCTAssertEqual(zoom.middle, CGPoint(x: 0.5, y: 0.5), "\(zoom.level)x")
            let corner = zoom.picturePoint(under: view.origin, view: view, picture: view)
            assertPoint(corner, CGPoint(x: share, y: share), "the corner at \(zoom.level)x")
            assertPoint(zoom.visible.origin, CGPoint(x: share, y: share), "the view at \(zoom.level)x")
            XCTAssertEqual(zoom.visible.width, 1 / zoom.level, accuracy: 0.0001)
            XCTAssertEqual(zoom.visible.height, 1 / zoom.level, accuracy: 0.0001)
        }
    }

    /// E05-REQ-07: at 4x, a view pushed to or past any corner stops at the picture's edges.
    func testTheViewPushedToEachCornerStaysInsideThePicture() {
        let cases: [(middle: CGPoint, shown: CGRect)] = [
            (CGPoint(x: 0, y: 0), CGRect(x: 0, y: 0, width: 0.25, height: 0.25)),
            (CGPoint(x: 1, y: 0), CGRect(x: 0.75, y: 0, width: 0.25, height: 0.25)),
            (CGPoint(x: 0, y: 1), CGRect(x: 0, y: 0.75, width: 0.25, height: 0.25)),
            (CGPoint(x: 1, y: 1), CGRect(x: 0.75, y: 0.75, width: 0.25, height: 0.25)),
            (CGPoint(x: -1, y: -1), CGRect(x: 0, y: 0, width: 0.25, height: 0.25)),
            (CGPoint(x: 2, y: 2), CGRect(x: 0.75, y: 0.75, width: 0.25, height: 0.25)),
        ]
        for (middle, shown) in cases {
            var zoom = zoomed(in: 4)
            zoom.centre(on: middle)
            assertRect(zoom.visible, shown, "middle set to \(middle)")
            XCTAssertGreaterThanOrEqual(zoom.visible.minX, 0, "\(middle)")
            XCTAssertGreaterThanOrEqual(zoom.visible.minY, 0, "\(middle)")
            XCTAssertLessThanOrEqual(zoom.visible.maxX, 1 + 1e-9, "\(middle)")
            XCTAssertLessThanOrEqual(zoom.visible.maxY, 1 + 1e-9, "\(middle)")
        }
        // A place the view can show whole is put exactly in the middle.
        var zoom = zoomed(in: 4)
        zoom.centre(on: CGPoint(x: 0.3, y: 0.6))
        XCTAssertEqual(zoom.middle, CGPoint(x: 0.3, y: 0.6))
        assertRect(zoom.visible, CGRect(x: 0.175, y: 0.475, width: 0.25, height: 0.25), "middle set to (0.3, 0.6)")
        // At every level and from every middle, the view is inside the picture. At 1x there is
        // only one place for it.
        for steps in 0...4 {
            for x in stride(from: CGFloat(-0.5), through: 1.5, by: 0.125) {
                for y in stride(from: CGFloat(-0.5), through: 1.5, by: 0.125) {
                    var moved = zoomed(in: steps)
                    moved.centre(on: CGPoint(x: x, y: y))
                    let shown = moved.visible
                    XCTAssertTrue(shown.minX >= 0 && shown.minY >= 0 && shown.maxX <= 1 + 1e-9 && shown.maxY <= 1 + 1e-9,
                                  "\(moved.level)x with the middle set to (\(x), \(y)) shows \(shown)")
                }
            }
        }
        var whole = PictureZoom()
        whole.centre(on: CGPoint(x: 0.1, y: 0.9))
        XCTAssertEqual(whole, PictureZoom())
        // A point that is no number changes nothing.
        var kept = zoomed(in: 2)
        kept.centre(on: CGPoint(x: 0.4, y: 0.4))
        let before = kept
        kept.centre(on: CGPoint(x: CGFloat.nan, y: 0.5))
        kept.centre(on: CGPoint(x: 0.5, y: CGFloat.infinity))
        XCTAssertEqual(kept, before)
    }

    /// E05-REQ-07: zooming out from a corner moves the middle only as far as it must. From 4x
    /// showing the top-left sixteenth, 3x shows the top-left ninth.
    func testSteppingOutFromACornerMovesTheMiddleOnlyAsFarAsNeeded() {
        var zoom = zoomed(in: 4)
        zoom.centre(on: .zero)
        assertRect(zoom.visible, CGRect(x: 0, y: 0, width: 0.25, height: 0.25), "4x at the corner")
        zoom.step(.zoomOut)
        XCTAssertEqual(zoom.level, 3)
        assertRect(zoom.visible, CGRect(x: 0, y: 0, width: 1.0 / 3, height: 1.0 / 3), "3x from the corner")
        assertPoint(zoom.middle, CGPoint(x: 1.0 / 6, y: 1.0 / 6), "3x from the corner")
        // A step that needs no move leaves the middle exactly where it was, in and out.
        var kept = zoomed(in: 2)
        kept.centre(on: CGPoint(x: 0.4, y: 0.6))
        kept.step(.zoomIn)
        XCTAssertEqual(kept.middle, CGPoint(x: 0.4, y: 0.6))
        kept.step(.zoomOut)
        XCTAssertEqual(kept.middle, CGPoint(x: 0.4, y: 0.6))
        // The bottom-right corner, all the way out: the view ends as the whole picture.
        var far = zoomed(in: 4)
        far.centre(on: CGPoint(x: 1, y: 1))
        for level in [CGFloat(3), 2, 1.5, 1] {
            far.step(.zoomOut)
            assertRect(far.visible, CGRect(x: 1 - 1 / level, y: 1 - 1 / level, width: 1 / level, height: 1 / level),
                       "\(level)x from the bottom-right corner")
        }
        XCTAssertEqual(far, PictureZoom())
    }

    /// E05-REQ-08: at 2x with the view in the middle, a finger on the view's centre is on the
    /// picture's centre, and a finger on the view's top-left corner a quarter of the way in.
    func testATouchAt2xLandsOnThePointUnderTheFinger() {
        let zoom = zoomed(in: 2)
        XCTAssertEqual(zoom.level, 2)
        assertPoint(zoom.picturePoint(under: CGPoint(x: view.midX, y: view.midY), view: view, picture: view),
                    CGPoint(x: 0.5, y: 0.5), "the view's centre")
        assertPoint(zoom.picturePoint(under: view.origin, view: view, picture: view),
                    CGPoint(x: 0.25, y: 0.25), "the view's top-left corner")
        assertPoint(zoom.picturePoint(under: CGPoint(x: view.maxX, y: view.maxY), view: view, picture: view),
                    CGPoint(x: 0.75, y: 0.75), "the view's bottom-right corner")
    }

    /// E05-REQ-08: two fingers use the same mapping as one, at the point between them.
    func testTheMidpointOfTwoFingersLandsLikeOneFinger() {
        let zoom = zoomed(in: 2)
        // 40 pt apart, either side of the view's top-left corner.
        let first = CGPoint(x: view.minX - 20, y: view.minY), second = CGPoint(x: view.minX + 20, y: view.minY)
        let midpoint = CGPoint(x: (first.x + second.x) / 2, y: (first.y + second.y) / 2)
        XCTAssertEqual(midpoint, view.origin)
        assertPoint(zoom.picturePoint(under: midpoint, view: view, picture: view), CGPoint(x: 0.25, y: 0.25),
                    "the midpoint of two fingers")
        XCTAssertEqual(zoom.picturePoint(under: midpoint, view: view, picture: view),
                       zoom.picturePoint(under: view.origin, view: view, picture: view))
    }

    /// E05-REQ-08: at 1x the mapping is the one from before there was a zoom, to the last
    /// digit, also while the picture is larger than the view (cropped to fill it).
    func testAt1xTheMappingIsTheOneFromBeforeZoom() {
        let zoom = PictureZoom()
        // A picture wider than the view, centred on it: 100 pt hidden on each side.
        let picture = CGRect(x: -90, y: 20, width: 800, height: 400)
        for point in [CGPoint(x: 10, y: 20), CGPoint(x: 310, y: 220), CGPoint(x: 37.3, y: 411.7), CGPoint(x: 610, y: 420)] {
            let expected = CGPoint(x: (point.x - picture.minX) / picture.width, y: (point.y - picture.minY) / picture.height)
            XCTAssertEqual(zoom.picturePoint(under: point, view: view, picture: picture), expected, "\(point)")
        }
        XCTAssertEqual(zoom.picturePoint(under: view.origin, view: view, picture: picture), CGPoint(x: 0.125, y: 0))
        // Stepped in and back out is 1x again.
        var back = zoomed(in: 3)
        for _ in 0..<3 { back.step(.zoomOut) }
        XCTAssertEqual(back.picturePoint(under: CGPoint(x: 37.3, y: 411.7), view: view, picture: picture),
                       zoom.picturePoint(under: CGPoint(x: 37.3, y: 411.7), view: view, picture: picture))
        XCTAssertEqual(zoom.magnified(view, in: view), view)
    }

    /// E05-REQ-08: the frame the picture is drawn in and the touch mapping agree. For any
    /// level, middle and point of the view, the point's share of the magnified picture is the
    /// picture point the mapping gives.
    func testTheMagnifiedFrameAgreesWithTheTouchMapping() {
        // The picture filling the view, and a picture larger than the view.
        let pictures = [view, CGRect(x: -90, y: 20, width: 800, height: 400)]
        let middles = [CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0.3, y: 0.8)]
        let points = [view.origin, CGPoint(x: view.midX, y: view.midY), CGPoint(x: view.maxX, y: view.maxY),
                      CGPoint(x: 133.5, y: 77.25), CGPoint(x: 590, y: 30)]
        for steps in 0...4 {
            for middle in middles {
                var zoom = zoomed(in: steps)
                zoom.centre(on: middle)
                // The layer the picture is drawn in: the level times the view's size, placed so
                // that the part that shows fills the view.
                let layer = zoom.magnified(view, in: view)
                XCTAssertEqual(layer.width, view.width * zoom.level, accuracy: 0.0001)
                XCTAssertEqual(layer.height, view.height * zoom.level, accuracy: 0.0001)
                XCTAssertEqual(layer.minX, view.minX - zoom.visible.minX * view.width * zoom.level, accuracy: 0.0001)
                XCTAssertEqual(layer.minY, view.minY - zoom.visible.minY * view.height * zoom.level, accuracy: 0.0001)
                // It covers the whole view: nothing outside the picture shows.
                XCTAssertTrue(layer.insetBy(dx: -0.0001, dy: -0.0001).contains(view), "\(zoom.level)x, middle \(middle): \(layer)")
                for picture in pictures {
                    let drawn = zoom.magnified(picture, in: view)
                    for point in points {
                        let share = CGPoint(x: (point.x - drawn.minX) / drawn.width, y: (point.y - drawn.minY) / drawn.height)
                        assertPoint(zoom.picturePoint(under: point, view: view, picture: picture), share,
                                    "\(zoom.level)x, middle \(middle), picture \(picture), finger at \(point)")
                    }
                }
            }
        }
    }

    /// E05-REQ-10, -11, -12: the return to 1x puts the whole picture back, from any level and
    /// any middle.
    func testResetReturnsTo1xWithTheWholePictureShowing() {
        var zoom = zoomed(in: 3)
        zoom.centre(on: CGPoint(x: 0.2, y: 0.7))
        XCTAssertEqual(zoom.level, 3)
        XCTAssertNotEqual(zoom.middle, CGPoint(x: 0.5, y: 0.5))
        zoom.reset()
        XCTAssertEqual(zoom.level, 1)
        XCTAssertEqual(zoom.middle, CGPoint(x: 0.5, y: 0.5))
        XCTAssertEqual(zoom.visible, CGRect(x: 0, y: 0, width: 1, height: 1))
        XCTAssertEqual(zoom, PictureZoom())
        XCTAssertTrue(zoom.isOff(.zoomOut))
        XCTAssertFalse(zoom.isOff(.zoomIn))
    }

    /// E05-REQ-02, -03: a touch on the pair's left half is zoom out, on its right half zoom
    /// in, and beside the capsule neither, in each layout. With that, the two halves step the
    /// zoom the two ways.
    func testWhichHalfOfThePairStepsWhichWay() throws {
        let duo = CGSize(width: 637, height: 459.5)
        let pairs = [DeckLayoutA.frames(deck: duo, keyboardHidden: false).zoomPair,
                     DeckLayoutB.frames(deck: duo, keyboardHidden: false).zoomPair,
                     DeckLayoutC.frames(deck: duo, keyboardHidden: false).zoomPair]
        for pair in pairs {
            let capsule = pair.capsule
            XCTAssertEqual(pair.button(at: capsule.minX + capsule.width * 0.25), .zoomOut)
            XCTAssertEqual(pair.button(at: capsule.minX + capsule.width * 0.75), .zoomIn)
            XCTAssertNil(pair.button(at: capsule.minX - 1))
            XCTAssertNil(pair.button(at: capsule.maxX + 1))

            var zoom = PictureZoom()
            zoom.step(try XCTUnwrap(pair.button(at: capsule.minX + capsule.width * 0.75)))
            XCTAssertEqual(zoom.level, 1.5)
            zoom.step(try XCTUnwrap(pair.button(at: capsule.minX + capsule.width * 0.25)))
            XCTAssertEqual(zoom.level, 1)
        }
    }
}
