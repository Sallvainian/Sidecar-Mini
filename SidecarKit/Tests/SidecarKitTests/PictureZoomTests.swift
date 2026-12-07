import CoreGraphics
import XCTest
@testable import SidecarKit

/// The picture's zoom on the phone: its five levels, which button is "off", the view kept
/// inside the picture, and where a touch on the magnified picture lands (E05-REQ-01 to -12);
/// and the view following the pointer the Mac reports (E05-REQ-14 to -16).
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

    // MARK: - Following the Mac's pointer (E05-REQ-14 to -16)

    private func pointer(_ x: Float, _ y: Float) -> PointerPosition {
        PointerPosition(x: x, y: y)
    }

    /// The view as its left, top, right and bottom edges.
    private func edges(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) -> CGRect {
        CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    private func assertInsideThePicture(_ zoom: PictureZoom, _ message: String,
                                        file: StaticString = #filePath, line: UInt = #line) {
        let shown = zoom.visible
        XCTAssertTrue(shown.minX >= 0 && shown.minY >= 0 && shown.maxX <= 1 + 1e-9 && shown.maxY <= 1 + 1e-9,
                      "\(message): the view \(shown) reaches outside the picture", file: file, line: line)
    }

    /// E05-REQ-15: at 3x with the view in the middle (0.3333 to 0.6667), a pointer at 0.75
    /// across is right of the view. The view moves just far enough to put the pointer an
    /// eighth of its width, 0.0417, inside its right edge: 0.4583 to 0.7917. Up and down it
    /// does not move.
    func testAPointerOutsideTheViewMovesTheViewJustFarEnough() {
        XCTAssertEqual(PictureZoom.pointerMargin, 0.125)
        var zoom = zoomed(in: 3)
        assertRect(zoom.visible, edges(0.3333, 0.3333, 0.6667, 0.6667), "3x in the middle")
        zoom.follow(pointer(0.75, 0.5))
        assertRect(zoom.visible, edges(0.4583, 0.3333, 0.7917, 0.6667), "after a pointer at (0.75, 0.5)")
        XCTAssertEqual(zoom.middle.y, 0.5, "the view moved down or up for a pointer that left it sideways")
        XCTAssertEqual(zoom.level, 3)
        XCTAssertEqual(zoom.visible.maxX - 0.75, 0.125 / 3, accuracy: 0.0001, "the pointer's distance from the right edge")
        XCTAssertTrue(zoom.shows(CGPoint(x: 0.75, y: 0.5)))

        // The other three ways, each from the middle: left, up, down.
        var left = zoomed(in: 3)
        left.follow(pointer(0.25, 0.5))
        assertRect(left.visible, edges(0.2083, 0.3333, 0.5417, 0.6667), "after a pointer at (0.25, 0.5)")
        var up = zoomed(in: 3)
        up.follow(pointer(0.5, 0.25))
        assertRect(up.visible, edges(0.3333, 0.2083, 0.6667, 0.5417), "after a pointer at (0.5, 0.25)")
        var down = zoomed(in: 3)
        down.follow(pointer(0.5, 0.75))
        assertRect(down.visible, edges(0.3333, 0.4583, 0.6667, 0.7917), "after a pointer at (0.5, 0.75)")
        // Both ways at once.
        var both = zoomed(in: 3)
        both.follow(pointer(0.25, 0.25))
        assertRect(both.visible, edges(0.2083, 0.2083, 0.5417, 0.5417), "after a pointer at (0.25, 0.25)")
        // The margin is an eighth of the view at every level: at 2x a sixteenth of the picture.
        var twice = zoomed(in: 2)
        twice.follow(pointer(0.9, 0.5))
        assertRect(twice.visible, edges(0.4625, 0.25, 0.9625, 0.75), "2x after a pointer at (0.9, 0.5)")
    }

    /// E05-REQ-15, -07: a pointer in the picture's corner takes the view to that corner and no
    /// further: at 3x to 0.6667 to 1 both ways for (1, 1), then to 0 to 0.3333 for (0, 0).
    func testFollowingToACornerKeepsTheViewInsideThePicture() {
        var zoom = zoomed(in: 3)
        zoom.follow(pointer(1, 1))
        assertRect(zoom.visible, edges(0.6667, 0.6667, 1, 1), "after a pointer at (1, 1)")
        assertInsideThePicture(zoom, "after a pointer at (1, 1)")
        XCTAssertTrue(zoom.shows(CGPoint(x: 1, y: 1)))
        zoom.follow(pointer(0, 0))
        assertRect(zoom.visible, edges(0, 0, 0.3333, 0.3333), "after a pointer at (0, 0)")
        assertInsideThePicture(zoom, "after a pointer at (0, 0)")
        XCTAssertTrue(zoom.shows(.zero))
        // The other two corners.
        zoom.follow(pointer(1, 0))
        assertRect(zoom.visible, edges(0.6667, 0, 1, 0.3333), "after a pointer at (1, 0)")
        zoom.follow(pointer(0, 1))
        assertRect(zoom.visible, edges(0, 0.6667, 0.3333, 1), "after a pointer at (0, 1)")
    }

    /// E05-REQ-15: a pointer that moves within the view leaves the view where it is: in its
    /// middle, near a corner, and exactly on its edge, which belongs to the view. A position
    /// arrives as two 4-byte numbers, so one that is on the edge is off it by their rounding
    /// (about 0.00000002) and still counts as on it.
    func testAPointerInsideTheViewLeavesItStill() {
        let centred = zoomed(in: 3)
        let third = Float(1.0 / 3), twoThirds = Float(2.0 / 3)
        for inside in [pointer(0.5, 0.5), pointer(0.34, 0.66), pointer(twoThirds, third), pointer(third, twoThirds),
                       pointer(third, third), pointer(twoThirds, twoThirds)] {
            var zoom = centred
            zoom.follow(inside)
            XCTAssertEqual(zoom, centred, "a pointer at \(inside.x), \(inside.y) moved the view to \(zoom.visible)")
            XCTAssertTrue(centred.shows(CGPoint(x: CGFloat(inside.x), y: CGFloat(inside.y))), "\(inside.x), \(inside.y)")
        }
        // Just past the edge is outside: by a thousandth, and by a hundred-thousandth.
        XCTAssertFalse(centred.shows(CGPoint(x: 0.668, y: 0.5)))
        XCTAssertFalse(centred.shows(CGPoint(x: 0.5, y: 2.0 / 3 + 0.00001)))
        XCTAssertFalse(centred.shows(CGPoint(x: 1.0 / 3 - 0.00001, y: 0.5)))
        // A view that followed stays still for a pointer inside the margin it left.
        var moved = centred
        moved.follow(pointer(0.75, 0.5))
        let after = moved
        for inside in [pointer(0.75, 0.5), pointer(0.78, 0.5), pointer(0.79, 0.34), pointer(0.46, 0.66)] {
            moved.follow(inside)
            XCTAssertEqual(moved, after, "a pointer at \(inside.x), \(inside.y), inside the view, moved it")
        }
        // A pointer that left the view sideways by a rounding error up and down moves the view
        // sideways only.
        var sideways = centred
        sideways.follow(PointerPosition(x: 0.75, y: twoThirds))
        XCTAssertEqual(sideways.middle.y, 0.5)
        assertRect(sideways.visible, edges(0.4583, 0.3333, 0.7917, 0.6667), "after a pointer at (0.75, 0.6667)")
    }

    /// E05-REQ-15, -18: nine pointers from the picture's top-left corner to its bottom-right,
    /// (0, 0), (0.125, 0.125) and so on to (1, 1). After each the pointer is in the view and
    /// the view is in the picture, at every magnified level.
    func testThePointerStaysInViewFromCornerToCorner() {
        for steps in 1...4 {
            var zoom = zoomed(in: steps)
            var views: [CGRect] = []
            for index in 0...8 {
                let share = Float(index) * 0.125
                zoom.follow(pointer(share, share))
                XCTAssertTrue(zoom.shows(CGPoint(x: CGFloat(share), y: CGFloat(share))),
                              "\(zoom.level)x: the pointer at \(share), \(share) is outside the view \(zoom.visible)")
                assertInsideThePicture(zoom, "\(zoom.level)x with the pointer at \(share)")
                views.append(zoom.visible)
            }
            XCTAssertEqual(zoom.level, PictureZoom.levels[steps], "following changed the level")
            // It started at the top-left corner and ended at the bottom-right.
            assertPoint(views[0].origin, .zero, "\(zoom.level)x with the pointer at (0, 0)")
            assertPoint(CGPoint(x: views[8].maxX, y: views[8].maxY), CGPoint(x: 1, y: 1), "\(zoom.level)x with the pointer at (1, 1)")
        }
        // At 3x the nine views' left edges, worked out by hand: the view waits while the
        // pointer crosses it, then keeps the pointer 0.0417 inside its right edge.
        var zoom = zoomed(in: 3)
        let left: [CGFloat] = [0, 0, 0, 0.0833, 0.2083, 0.3333, 0.4583, 0.5833, 0.6667]
        for (index, expected) in left.enumerated() {
            let share = Float(index) * 0.125
            zoom.follow(pointer(share, share))
            assertPoint(zoom.visible.origin, CGPoint(x: expected, y: expected), "3x with the pointer at \(share)")
        }
        // And back: every pointer on the way up and left is in view too.
        for index in (0...8).reversed() {
            let share = Float(index) * 0.125
            zoom.follow(pointer(share, share))
            XCTAssertTrue(zoom.shows(CGPoint(x: CGFloat(share), y: CGFloat(share))), "on the way back at \(share)")
            assertInsideThePicture(zoom, "on the way back at \(share)")
        }
        assertRect(zoom.visible, edges(0, 0, 0.3333, 0.3333), "back at (0, 0)")
    }

    /// E05-REQ-16: a pointer that is off the picture, as on another Mac screen, leaves the
    /// view where it is, wherever the view is: left of the picture, right of it, above, below.
    func testAPointerOffThePictureLeavesTheViewWhereItIs() {
        let elsewhere = [pointer(-0.1, 0.5), pointer(1.1, 0.5), pointer(0.5, -0.2), pointer(0.5, 1.3),
                         pointer(-0.1, -0.1), pointer(1.5, 0.2), pointer(1e30, -1e30)]
        var starts = [zoomed(in: 3)]
        var corner = zoomed(in: 3)
        corner.centre(on: .zero)
        starts.append(corner)
        var followed = zoomed(in: 3)
        followed.follow(pointer(0.75, 0.9))
        starts.append(followed)
        starts.append(zoomed(in: 4))
        for start in starts {
            for away in elsewhere {
                var zoom = start
                zoom.follow(away)
                XCTAssertEqual(zoom, start, "a pointer at \(away.x), \(away.y), off the picture, moved the view from \(start.visible) to \(zoom.visible)")
            }
        }
        // A position that is no number is off the picture too.
        var zoom = zoomed(in: 3)
        zoom.follow(PointerPosition(x: .nan, y: 0.5))
        zoom.follow(PointerPosition(x: 0.5, y: .infinity))
        XCTAssertEqual(zoom, zoomed(in: 3))
    }

    /// E05-REQ-15: at 1x the whole picture shows, whatever the pointer does.
    func testAt1xNoPointerMovesTheView() {
        for x in stride(from: Float(-0.5), through: 1.5, by: 0.125) {
            for y in stride(from: Float(-0.5), through: 1.5, by: 0.125) {
                var zoom = PictureZoom()
                zoom.follow(pointer(x, y))
                XCTAssertEqual(zoom, PictureZoom(), "a pointer at \(x), \(y)")
                XCTAssertEqual(zoom.visible, CGRect(x: 0, y: 0, width: 1, height: 1))
            }
        }
    }

    /// E05-REQ-14: with the Mac's pointer at the picture's right edge, half-way down, three
    /// steps in from 1x show it each time: the view is 0.3333 to 1 across at 1.5x, 0.5 to 1 at
    /// 2x and 0.6667 to 1 at 3x, and centred on 0.5 down. Steps out show it too.
    func testAStepPutsThePointerInTheView() {
        let atTheEdge = pointer(1, 0.5)
        var zoom = PictureZoom()
        let expected: [(level: CGFloat, left: CGFloat)] = [(1.5, 0.3333), (2, 0.5), (3, 0.6667)]
        for (level, left) in expected {
            zoom.step(.zoomIn, pointer: atTheEdge)
            XCTAssertEqual(zoom.level, level)
            assertRect(zoom.visible, edges(left, 0.5 - 0.5 / level, 1, 0.5 + 0.5 / level), "\(level)x with the pointer at (1, 0.5)")
            XCTAssertEqual(zoom.middle.y, 0.5, accuracy: 0.0001)
            XCTAssertTrue(zoom.shows(CGPoint(x: 1, y: 0.5)), "\(level)x does not show the pointer")
            assertInsideThePicture(zoom, "\(level)x with the pointer at (1, 0.5)")
        }
        for level in [CGFloat(2), 1.5, 1] {
            zoom.step(.zoomOut, pointer: atTheEdge)
            XCTAssertEqual(zoom.level, level)
            assertRect(zoom.visible, edges(1 - 1 / level, 0.5 - 0.5 / level, 1, 0.5 + 0.5 / level), "\(level)x on the way out")
            XCTAssertTrue(zoom.shows(CGPoint(x: 1, y: 0.5)), "\(level)x does not show the pointer on the way out")
        }
        XCTAssertEqual(zoom, PictureZoom())

        // A pointer the view can show whole is put exactly in its middle, whatever was there.
        var moved = zoomed(in: 2)
        moved.centre(on: CGPoint(x: 0.3, y: 0.3))
        moved.step(.zoomIn, pointer: pointer(0.5, 0.75))
        XCTAssertEqual(moved.level, 3)
        assertPoint(moved.middle, CGPoint(x: 0.5, y: 0.75), "3x with the pointer at (0.5, 0.75)")
        // At every level, from every pointer in the picture, a step shows the pointer.
        for steps in 0...3 {
            for x in stride(from: Float(0), through: 1, by: 0.125) {
                for y in stride(from: Float(0), through: 1, by: 0.125) {
                    var stepped = zoomed(in: steps)
                    stepped.step(.zoomIn, pointer: pointer(x, y))
                    XCTAssertTrue(stepped.shows(CGPoint(x: CGFloat(x), y: CGFloat(y))),
                                  "\(stepped.level)x does not show the pointer at \(x), \(y): \(stepped.visible)")
                    assertInsideThePicture(stepped, "\(stepped.level)x with the pointer at \(x), \(y)")
                }
            }
        }
    }

    /// E05-REQ-14, -16: with no pointer reported, or one that is off the picture, a step does
    /// what it did before the Mac reported any: the middle of the view stays where it was.
    func testAStepWithNoPointerInThePictureKeepsTheMiddle() {
        for none in [nil, pointer(1.2, 0.5), pointer(0.5, -0.1), pointer(-3, 7)] {
            let name = none.map { "a pointer at \($0.x), \($0.y)" } ?? "no pointer"
            // From the middle, all the way in and out: the same as a step that is told nothing.
            var zoom = PictureZoom(), plain = PictureZoom()
            for button in [ZoomButton.zoomIn, .zoomIn, .zoomIn, .zoomIn, .zoomIn, .zoomOut, .zoomOut, .zoomOut, .zoomOut, .zoomOut] {
                zoom.step(button, pointer: none)
                plain.step(button)
                XCTAssertEqual(zoom, plain, "\(name), after \(button)")
                XCTAssertEqual(zoom.middle, CGPoint(x: 0.5, y: 0.5), "\(name), after \(button)")
            }
            // From a view that is not in the middle: it stays where it was.
            var kept = zoomed(in: 2)
            kept.centre(on: CGPoint(x: 0.4, y: 0.6))
            kept.step(.zoomIn, pointer: none)
            XCTAssertEqual(kept.level, 3, name)
            XCTAssertEqual(kept.middle, CGPoint(x: 0.4, y: 0.6), name)
        }
        // The first step in from 1x: 0.1667 to 0.8333 both ways.
        var first = PictureZoom()
        first.step(.zoomIn, pointer: pointer(1.2, 0.5))
        assertRect(first.visible, edges(0.1667, 0.1667, 0.8333, 0.8333), "1.5x with the pointer off the picture")
    }

    /// E05-REQ-14: a step on a button that is "off" changes nothing, pointer or no pointer:
    /// zoom in at 4x, zoom out at 1x.
    func testAStepOnAnOffButtonChangesNothingWithAPointer() {
        let most = zoomed(in: 4)
        var zoom = most
        zoom.step(.zoomIn, pointer: pointer(0.1, 0.1))
        XCTAssertEqual(zoom, most)
        assertRect(zoom.visible, edges(0.375, 0.375, 0.625, 0.625), "4x after a tap on the off zoom in")
        var whole = PictureZoom()
        whole.step(.zoomOut, pointer: pointer(0.1, 0.1))
        XCTAssertEqual(whole, PictureZoom())
    }

    /// E05-REQ-15: the line the phone app writes for the simulator check reads back as the
    /// same pointer and view, with a pointer and before any.
    func testTheZoomReadingsLineReadsBack() throws {
        let view = edges(0.20833, 0.20833, 0.54167, 0.54167)
        let withPointer = ZoomReading(pointer: pointer(0.25, 0.75), view: view)
        XCTAssertEqual(withPointer.line, "pointer=0.25000,0.75000;view=0.20833,0.20833,0.54167,0.54167;")
        let none = ZoomReading(pointer: nil, view: view)
        XCTAssertEqual(none.line, "pointer=none;view=0.20833,0.20833,0.54167,0.54167;")
        XCTAssertEqual(ZoomReading(pointer: nil, view: CGRect(x: 0, y: 0, width: 1, height: 1)).line,
                       "pointer=none;view=0.00000,0.00000,1.00000,1.00000;")

        var followed = zoomed(in: 3)
        followed.follow(pointer(0.25, 0.25))
        let readings = [withPointer, none, ZoomReading(pointer: pointer(-0.1, 1.3), view: PictureZoom().visible),
                        ZoomReading(pointer: pointer(1.0 / 3, 2.0 / 3), view: zoomed(in: 4).visible),
                        ZoomReading(pointer: pointer(0.25, 0.25), view: followed.visible)]
        for reading in readings {
            let back = try XCTUnwrap(ZoomReading(line: reading.line), reading.line)
            XCTAssertEqual(back.pointer == nil, reading.pointer == nil, reading.line)
            if let found = back.pointer, let sent = reading.pointer {
                XCTAssertEqual(found.x, sent.x, accuracy: 0.00001, reading.line)
                XCTAssertEqual(found.y, sent.y, accuracy: 0.00001, reading.line)
            }
            assertRect(back.view, reading.view, accuracy: 0.00001, reading.line)
        }
        assertRect(try XCTUnwrap(ZoomReading(line: ZoomReading(pointer: nil, view: followed.visible).line)).view,
                   edges(0.2083, 0.2083, 0.5417, 0.5417), "the view after a pointer at (0.25, 0.25)")

        // A line that is no reading.
        let bad = ["", "none", "pointer=none;", "view=0,0,1,1;", "pointer=none;view=0,0,1;", "pointer=none;view=0,0,1,1,1;",
                   "pointer=0.5;view=0,0,1,1;", "pointer=0.5,0.5,0.5;view=0,0,1,1;", "pointer=left,top;view=0,0,1,1;",
                   "pointer=none;view=0,0,one,1;", "pointer=nan,0.5;view=0,0,1,1;", "pointer=none;view=0,0,inf,1;",
                   "pointer=none;view=0.5,0,0.25,1;", "pointer=none;view=0,0,1,1;angle=90;", "pointer none view 0 0 1 1",
                   "now=1.000;category=playback;"]
        for line in bad {
            XCTAssertNil(ZoomReading(line: line), line)
        }
    }
}
