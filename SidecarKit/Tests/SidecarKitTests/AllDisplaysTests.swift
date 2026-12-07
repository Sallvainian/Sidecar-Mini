import CoreGraphics
import XCTest
@testable import SidecarKit

/// All Displays: where each Mac screen sits in the one picture the phone shows, which screen a
/// touch on that picture lands on, and which touches are passed on to the Mac. The frames are
/// written out by hand, so no test needs a Mac. The Mac app's own code that draws the picture
/// and posts the touches (`Host/`) needs the real Mac and is untested.
final class AllDisplaysTests: XCTestCase {
    private typealias Frame = (id: UInt32, frame: CGRect)

    /// The Mac's main screen, and the phone's own extra screen to its right, 100 points lower
    /// and shorter, so there is a gap above and below it. The phone's picture is 2064 × 1548.
    private let main: Frame = (1, CGRect(x: 0, y: 0, width: 1512, height: 982))
    private let phone: Frame = (7, CGRect(x: 1512, y: 100, width: 1032, height: 774))
    /// A monitor to the left of the main screen and higher up.
    private let monitor: Frame = (9, CGRect(x: -1920, y: -200, width: 1920, height: 1080))
    private let area = CGSize(width: 2064, height: 1548)

    /// Worked out by hand for `main` and `phone` in `area`: both screens together are
    /// 2544 × 982 points, so the width decides the scale, and the group is 375.64 down.
    private let scale: CGFloat = 2064.0 / 2544.0
    private var shiftY: CGFloat { (1548 - 982 * scale) / 2 }

    private var twoScreens: AllDisplaysLayout { AllDisplaysLayout(frames: [main, phone], pictureArea: area) }

    /// A touch on the picture at the place that shows a point of the Mac, by the numbers
    /// worked out by hand above, not by the code under test.
    private func touch(_ phase: PointerPhase = .down, atMac point: CGPoint) -> PointerEvent {
        PointerEvent(phase: phase, x: Float(point.x * scale / area.width), y: Float((point.y * scale + shiftY) / area.height))
    }

    private func assertPoint(_ found: CGPoint?, _ expected: CGPoint, _ name: String, within slack: CGFloat = 0.01,
                             file: StaticString = #filePath, line: UInt = #line) {
        guard let found else { return XCTFail("\(name): no point", file: file, line: line) }
        XCTAssertEqual(found.x, expected.x, accuracy: slack, "\(name): x", file: file, line: line)
        XCTAssertEqual(found.y, expected.y, accuracy: slack, "\(name): y", file: file, line: line)
    }

    // MARK: - Layout

    /// E04-REQ-09: one rectangle for each screen, in the order given; placed as the Mac
    /// arranges them (the left-to-right and up-and-down offsets kept); each the shape of its
    /// screen; one scale for all; all wholly inside the picture, with the group in its middle.
    func testEveryScreenGetsARectanglePlacedAsTheMacArrangesThem() {
        let layout = twoScreens
        XCTAssertEqual(layout.screens.map(\.id), [1, 7])
        XCTAssertEqual(layout.screens.map(\.frame), [main.frame, phone.frame])
        XCTAssertEqual(layout.pictureArea, area)
        XCTAssertEqual(layout.scale, scale, accuracy: 1e-9)

        // The numbers by hand.
        let mainRect = layout.screens[0].rect, phoneRect = layout.screens[1].rect
        XCTAssertEqual(mainRect.minX, 0, accuracy: 0.01)
        XCTAssertEqual(mainRect.minY, 375.64, accuracy: 0.01)
        XCTAssertEqual(mainRect.width, 1226.72, accuracy: 0.01)
        XCTAssertEqual(mainRect.height, 796.72, accuracy: 0.01)
        XCTAssertEqual(phoneRect.minX, 1226.72, accuracy: 0.01)
        XCTAssertEqual(phoneRect.minY, 456.77, accuracy: 0.01)
        XCTAssertEqual(phoneRect.width, 837.28, accuracy: 0.01)
        XCTAssertEqual(phoneRect.height, 627.96, accuracy: 0.01)

        for layout in [layout, AllDisplaysLayout(frames: [monitor, main, phone], pictureArea: area),
                       // Screens one above the other, so the height decides the scale.
                       AllDisplaysLayout(frames: [main, (7, CGRect(x: 200, y: 982, width: 1032, height: 774))], pictureArea: area),
                       // A picture taller than wide, as on the phone held upright.
                       AllDisplaysLayout(frames: [main, phone], pictureArea: CGSize(width: 1548, height: 2064))] {
            let name = "\(layout.screens.map(\.id)) in \(layout.pictureArea)"
            let first = layout.screens[0]
            var all = first.rect
            for screen in layout.screens {
                // Its screen's shape, at the one scale.
                XCTAssertEqual(screen.rect.width / screen.rect.height, screen.frame.width / screen.frame.height, accuracy: 1e-9, name)
                XCTAssertEqual(screen.rect.width, screen.frame.width * layout.scale, accuracy: 1e-6, name)
                XCTAssertEqual(screen.rect.height, screen.frame.height * layout.scale, accuracy: 1e-6, name)
                // As far right of the first screen, and as far below it, as on the Mac.
                XCTAssertEqual(screen.rect.minX - first.rect.minX, (screen.frame.minX - first.frame.minX) * layout.scale, accuracy: 1e-6, name)
                XCTAssertEqual(screen.rect.minY - first.rect.minY, (screen.frame.minY - first.frame.minY) * layout.scale, accuracy: 1e-6, name)
                // Wholly inside the picture.
                XCTAssertGreaterThanOrEqual(screen.rect.minX, -1e-6, name)
                XCTAssertGreaterThanOrEqual(screen.rect.minY, -1e-6, name)
                XCTAssertLessThanOrEqual(screen.rect.maxX, layout.pictureArea.width + 1e-6, name)
                XCTAssertLessThanOrEqual(screen.rect.maxY, layout.pictureArea.height + 1e-6, name)
                all = all.union(screen.rect)
            }
            // The group is in the picture's middle and reaches two opposite edges.
            XCTAssertEqual(all.midX, layout.pictureArea.width / 2, accuracy: 1e-6, name)
            XCTAssertEqual(all.midY, layout.pictureArea.height / 2, accuracy: 1e-6, name)
            XCTAssertTrue(abs(all.width - layout.pictureArea.width) < 1e-6 || abs(all.height - layout.pictureArea.height) < 1e-6,
                          "\(name): the screens fill neither the width nor the height")
        }
    }

    /// E04-REQ-09: with no screens, and with a picture that has no width or no height, there
    /// are no rectangles, and no touch lands anywhere. A frame with no size is left out.
    func testNoFramesOrAnEmptyPictureGiveNoRectangles() {
        let empties = [AllDisplaysLayout(frames: [], pictureArea: area),
                       AllDisplaysLayout(frames: [main, phone], pictureArea: .zero),
                       AllDisplaysLayout(frames: [main, phone], pictureArea: CGSize(width: 2064, height: 0)),
                       AllDisplaysLayout(frames: [main, phone], pictureArea: CGSize(width: 0, height: 1548)),
                       AllDisplaysLayout(frames: [(3, .zero), (4, .null)], pictureArea: area)]
        for layout in empties {
            XCTAssertTrue(layout.screens.isEmpty, "\(layout)")
            XCTAssertEqual(layout.scale, 0)
            XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: 0.5, y: 0.5)))
            XCTAssertTrue(layout.report.screens.isEmpty)
        }
        let withAnEmptyFrame = AllDisplaysLayout(frames: [main, (3, CGRect(x: 5000, y: 0, width: 0, height: 900)), phone], pictureArea: area)
        XCTAssertEqual(withAnEmptyFrame, twoScreens)
    }

    /// E04-REQ-12: a screen is added, then one is taken away. Each layout has one rectangle
    /// more, then one fewer, and differs from the one before, which is how the Mac app knows
    /// to draw anew. A screen that moves or changes size gives a new layout too, and the same
    /// screens in the same places give an equal one.
    func testAScreenAddedOrRemovedGivesANewLayout() {
        let two = twoScreens
        let three = AllDisplaysLayout(frames: [main, phone, monitor], pictureArea: area)
        XCTAssertEqual(three.screens.count, two.screens.count + 1)
        XCTAssertEqual(three.screens.map(\.id), [1, 7, 9])
        XCTAssertNotEqual(three, two)
        // The monitor is on the left on the Mac, and so in the picture.
        XCTAssertLessThan(three.screens[2].rect.maxX, three.screens[0].rect.minX + 1e-6)

        let back = AllDisplaysLayout(frames: [main, phone], pictureArea: area)
        XCTAssertEqual(back.screens.count, three.screens.count - 1)
        XCTAssertNotEqual(back, three)
        XCTAssertEqual(back, two, "the same screens in the same places")

        let one = AllDisplaysLayout(frames: [phone], pictureArea: area)
        XCTAssertEqual(one.screens.count, 1)
        XCTAssertNotEqual(one, two)
        XCTAssertEqual(one.screens[0].rect, CGRect(origin: .zero, size: area), "one screen the picture's shape fills it")

        let moved = AllDisplaysLayout(frames: [main, (7, phone.frame.offsetBy(dx: 0, dy: 50))], pictureArea: area)
        XCTAssertNotEqual(moved, two, "a screen moved in the arrangement")
        let resized = AllDisplaysLayout(frames: [main, (7, CGRect(x: 1512, y: 100, width: 774, height: 1032))], pictureArea: area)
        XCTAssertNotEqual(resized, two, "the phone turned, so its screen changed size")
        XCTAssertNotEqual(AllDisplaysLayout(frames: [main, phone], pictureArea: CGSize(width: 1548, height: 2064)), two,
                          "the phone's picture changed size")
    }

    // MARK: - Taps

    /// E04-REQ-10: a touch at the middle of each screen in the picture lands on that screen,
    /// at the middle of its frame on the Mac; so do touches near each screen's corners.
    func testATouchLandsAtTheMatchingPointOfTheScreenUnderTheFinger() {
        let layout = twoScreens
        for (screen, name) in [(main, "the main screen"), (phone, "the phone's screen")] {
            let frame = screen.frame
            let points = [CGPoint(x: frame.midX, y: frame.midY),
                          CGPoint(x: frame.minX + 3, y: frame.minY + 3), CGPoint(x: frame.maxX - 3, y: frame.minY + 3),
                          CGPoint(x: frame.minX + 3, y: frame.maxY - 3), CGPoint(x: frame.maxX - 3, y: frame.maxY - 3)]
            for point in points {
                let place = layout.place(of: touch(atMac: point))
                XCTAssertEqual(place?.screen, screen.id, "\(name) at \(point)")
                assertPoint(place?.point, point, "\(name) at \(point)")
                XCTAssertEqual(place.map { frame.contains($0.point) }, true, "\(name): the point is outside its frame")
            }
        }
        // The middle of each screen's rectangle in the picture is the middle of its frame.
        for screen in layout.screens {
            let event = PointerEvent(phase: .down, x: Float(screen.rect.midX / area.width), y: Float(screen.rect.midY / area.height))
            XCTAssertEqual(layout.place(of: event)?.screen, screen.id)
            assertPoint(layout.place(of: event)?.point, CGPoint(x: screen.frame.midX, y: screen.frame.midY), "screen \(screen.id)")
        }
    }

    /// E04-REQ-10: the two screens meet at x = 1512 on the Mac, 59.4 % across the picture. A
    /// touch 2 % of the picture to the left of that edge lands on the main screen and one 2 %
    /// to the right on the phone's screen, each at its own point. So do touches 2 % of each
    /// screen's own width inside it, and touches one point either side of the edge.
    func testTouchesJustInsideTheEdgeWhereTwoScreensMeetLandOnTheirOwnScreen() {
        let layout = twoScreens
        let edge = Float(1512 * scale / area.width)
        XCTAssertEqual(edge, 0.5943, accuracy: 0.0001)
        // Where both screens are: between y = 100 and y = 874 on the Mac.
        for macY: CGFloat in [101, 487, 873] {
            let y = Float((macY * scale + shiftY) / area.height)
            let left = layout.place(of: PointerEvent(phase: .down, x: edge - 0.02, y: y))
            XCTAssertEqual(left?.screen, main.id, "2 % left of the edge at y \(macY)")
            assertPoint(left?.point, CGPoint(x: 1512 - 0.02 * 2544, y: macY), "2 % left of the edge at y \(macY)")
            let right = layout.place(of: PointerEvent(phase: .down, x: edge + 0.02, y: y))
            XCTAssertEqual(right?.screen, phone.id, "2 % right of the edge at y \(macY)")
            assertPoint(right?.point, CGPoint(x: 1512 + 0.02 * 2544, y: macY), "2 % right of the edge at y \(macY)")

            for (point, screen) in [(CGPoint(x: 1512 - 0.02 * 1512, y: macY), main), (CGPoint(x: 1512 + 0.02 * 1032, y: macY), phone),
                                    (CGPoint(x: 1511, y: macY), main), (CGPoint(x: 1513, y: macY), phone)] {
                let place = layout.place(of: touch(atMac: point))
                XCTAssertEqual(place?.screen, screen.id, "\(point)")
                assertPoint(place?.point, point, "\(point)")
                XCTAssertEqual(place.map { screen.frame.contains($0.point) }, true, "\(point) is outside its screen's frame")
            }
        }
    }

    /// E04-REQ-10: the same with a monitor to the left of the main screen and higher up, so
    /// the Mac's points start below zero both ways. Worked out by hand: the three screens
    /// together reach from x = −1920 to 2544 and from y = −200 to 982, 4464 × 1182 points, so
    /// the width decides the scale, 2064 / 4464, and the group is 500.74 down in the picture.
    func testTouchesLandOnTheRightScreenWithAMonitorLeftOfAndAboveTheMainScreen() {
        let layout = AllDisplaysLayout(frames: [monitor, main, phone], pictureArea: area)
        let scale: CGFloat = 2064.0 / 4464.0
        let down = (1548 - 1182 * scale) / 2
        func touch(atMac point: CGPoint) -> PointerEvent {
            PointerEvent(phase: .down, x: Float((point.x + 1920) * scale / 2064), y: Float(((point.y + 200) * scale + down) / 1548))
        }
        for (screen, name) in [(monitor, "the monitor"), (main, "the main screen"), (phone, "the phone's screen")] {
            let frame = screen.frame
            for point in [CGPoint(x: frame.midX, y: frame.midY), CGPoint(x: frame.minX + 3, y: frame.minY + 3),
                          CGPoint(x: frame.maxX - 3, y: frame.maxY - 3)] {
                let place = layout.place(of: touch(atMac: point))
                XCTAssertEqual(place?.screen, screen.id, "\(name) at \(point)")
                assertPoint(place?.point, point, "\(name) at \(point)")
            }
        }
        // The middle of the main screen, with the numbers written out: 59.946 % across the
        // picture and 52.987 % down.
        let middle = layout.place(of: PointerEvent(phase: .down, x: 0.59946, y: 0.52987))
        XCTAssertEqual(middle?.screen, main.id)
        assertPoint(middle?.point, CGPoint(x: 756, y: 491), "the middle of the main screen", within: 0.2)

        // The monitor and the main screen meet at x = 0 on the Mac, 43.011 % across the
        // picture, between y = 0 and y = 880. 2 % of the picture is 89.28 points.
        let edge = Float(1920.0 / 4464.0)
        for macY: CGFloat in [3, 440, 877] {
            let y = touch(atMac: CGPoint(x: 0, y: macY)).y
            let left = layout.place(of: PointerEvent(phase: .down, x: edge - 0.02, y: y))
            XCTAssertEqual(left?.screen, monitor.id, "2 % left of the edge at y \(macY)")
            assertPoint(left?.point, CGPoint(x: -89.28, y: macY), "2 % left of the edge at y \(macY)")
            let right = layout.place(of: PointerEvent(phase: .down, x: edge + 0.02, y: y))
            XCTAssertEqual(right?.screen, main.id, "2 % right of the edge at y \(macY)")
            assertPoint(right?.point, CGPoint(x: 89.28, y: macY), "2 % right of the edge at y \(macY)")
        }
        // Above the main screen beside the monitor, below the monitor beside the main screen,
        // above the phone's screen, and in the black above and below all of them.
        for gap in [CGPoint(x: 700, y: -100), CGPoint(x: -900, y: 930), CGPoint(x: 2000, y: 50)] {
            XCTAssertNil(layout.place(of: touch(atMac: gap)), "\(gap) is on no screen")
        }
        XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: 0.5, y: 0.1)))
        XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: 0.5, y: 0.9)))
    }

    /// E04-REQ-10: two screens one above the other in a wide picture, so the black is at the
    /// picture's left and right. Worked out by hand: the screens together reach from x = 100 to
    /// 1100 and from y = −500 to 500, 1000 × 1000 points, in a picture of 2000 × 1000: the
    /// height decides the scale, 1, and the group is 500 across. So a Mac point is 400 further
    /// right in the picture and 500 further down.
    func testTouchesLandOnTheRightScreenWithScreensStackedAndBlackAtTheSides() {
        let above: Frame = (4, CGRect(x: 100, y: -500, width: 1000, height: 500))
        let below: Frame = (5, CGRect(x: 300, y: 0, width: 600, height: 500))
        let layout = AllDisplaysLayout(frames: [above, below], pictureArea: CGSize(width: 2000, height: 1000))
        func touch(atMac point: CGPoint) -> PointerEvent {
            PointerEvent(phase: .down, x: Float((point.x + 400) / 2000), y: Float((point.y + 500) / 1000))
        }
        for (screen, name) in [(above, "the screen above"), (below, "the screen below")] {
            let frame = screen.frame
            for point in [CGPoint(x: frame.midX, y: frame.midY), CGPoint(x: frame.minX + 3, y: frame.minY + 3),
                          CGPoint(x: frame.maxX - 3, y: frame.maxY - 3)] {
                let place = layout.place(of: touch(atMac: point))
                XCTAssertEqual(place?.screen, screen.id, "\(name) at \(point)")
                assertPoint(place?.point, point, "\(name) at \(point)")
            }
        }
        // The middles, with the numbers written out.
        XCTAssertEqual(layout.place(of: PointerEvent(phase: .down, x: 0.5, y: 0.25)),
                       AllDisplaysLayout.Place(screen: 4, point: CGPoint(x: 600, y: -250)))
        XCTAssertEqual(layout.place(of: PointerEvent(phase: .down, x: 0.5, y: 0.75)),
                       AllDisplaysLayout.Place(screen: 5, point: CGPoint(x: 600, y: 250)))
        // The two meet at y = 0 on the Mac, half way down the picture, between x = 300 and
        // x = 900. 2 % of the picture is 20 points.
        for macX: CGFloat in [303, 600, 897] {
            let x = touch(atMac: CGPoint(x: macX, y: 0)).x
            let over = layout.place(of: PointerEvent(phase: .down, x: x, y: 0.48))
            XCTAssertEqual(over?.screen, 4, "2 % above the edge at x \(macX)")
            assertPoint(over?.point, CGPoint(x: macX, y: -20), "2 % above the edge at x \(macX)")
            let under = layout.place(of: PointerEvent(phase: .down, x: x, y: 0.52))
            XCTAssertEqual(under?.screen, 5, "2 % below the edge at x \(macX)")
            assertPoint(under?.point, CGPoint(x: macX, y: 20), "2 % below the edge at x \(macX)")
        }
        // The black at the picture's left and right, and beside the narrower screen below.
        XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: 0.1, y: 0.25)))
        XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: 0.9, y: 0.75)))
        XCTAssertNil(layout.place(of: touch(atMac: CGPoint(x: 150, y: 250))))
        XCTAssertNil(layout.place(of: touch(atMac: CGPoint(x: 1000, y: 250))))
        // A drag from the screen below into the black on its left, to x = 200 and y = 250 on
        // the Mac, is released at the nearest point on a screen: that screen's left edge, 100
        // points away (the screen above is 251 points away).
        var rule = AllDisplaysTouchRule(layout: layout)
        XCTAssertEqual(rule.point(for: touch(atMac: CGPoint(x: 600, y: 250))), CGPoint(x: 600, y: 250))
        assertPoint(rule.point(for: PointerEvent(phase: .up, x: 0.3, y: 0.75)), CGPoint(x: 300, y: 250), "the release")
    }

    /// E04-REQ-10: a point exactly on the edge two screens share belongs to one of them only,
    /// the one whose left or top edge it is. The picture's own far edges still land on a
    /// screen: one point inside it.
    func testAPointExactlyOnASharedEdgeBelongsToOneScreenOnly() {
        // Two screens side by side that fill a picture of their shape, so the shared edge is
        // exactly half-way across and the numbers are whole.
        let left: Frame = (1, CGRect(x: 0, y: 0, width: 1000, height: 500))
        let right: Frame = (2, CGRect(x: 1000, y: 0, width: 1000, height: 500))
        let layout = AllDisplaysLayout(frames: [left, right], pictureArea: CGSize(width: 2000, height: 500))
        XCTAssertEqual(layout.scale, 1)
        let onTheEdge = PointerEvent(phase: .down, x: 0.5, y: 0.5)
        XCTAssertEqual(layout.macPoint(of: onTheEdge), CGPoint(x: 1000, y: 250))
        XCTAssertEqual(layout.screens.filter { $0.frame.contains(layout.macPoint(of: onTheEdge)) }.map(\.id), [2])
        XCTAssertEqual(layout.place(of: onTheEdge), AllDisplaysLayout.Place(screen: 2, point: CGPoint(x: 1000, y: 250)))

        // One above the other: the shared edge is the lower screen's top.
        let below: Frame = (3, CGRect(x: 0, y: 500, width: 1000, height: 500))
        let stacked = AllDisplaysLayout(frames: [left, below], pictureArea: CGSize(width: 1000, height: 1000))
        XCTAssertEqual(stacked.place(of: onTheEdge), AllDisplaysLayout.Place(screen: 3, point: CGPoint(x: 500, y: 500)))

        // The picture's corners.
        XCTAssertEqual(layout.place(of: PointerEvent(phase: .down, x: 0, y: 0)), AllDisplaysLayout.Place(screen: 1, point: .zero))
        XCTAssertEqual(layout.place(of: PointerEvent(phase: .down, x: 1, y: 1)),
                       AllDisplaysLayout.Place(screen: 2, point: CGPoint(x: 1999, y: 499)))
    }

    /// E04-REQ-10: a touch on no screen has no point: beside the shorter screen, where its
    /// taller neighbour goes on; in the black margin above and below all the screens; and
    /// outside the picture.
    func testATouchOnNoScreenHasNoPoint() {
        let layout = twoScreens
        // Above and below the phone's screen, right of the main screen's edge.
        for point in [CGPoint(x: 2000, y: 50), CGPoint(x: 1513, y: 99), CGPoint(x: 2000, y: 930), CGPoint(x: 2543, y: 875)] {
            XCTAssertNil(layout.place(of: touch(atMac: point)), "beside the shorter screen at \(point)")
        }
        // The margin: the screens start 375.64 of the picture's 1548 down, 24.3 % of the way.
        for y: Float in [0, 0.1, 0.24, 0.76, 0.9, 1] {
            for x: Float in [0, 0.3, 0.7, 1] {
                XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: x, y: y)), "the margin at \(x), \(y)")
            }
        }
        XCTAssertNotNil(layout.place(of: PointerEvent(phase: .down, x: 0.3, y: 0.25)), "just inside the main screen's top")
        // Outside the picture, even level with a screen.
        for (x, y): (Float, Float) in [(-0.01, 0.5), (1.01, 0.5), (0.3, -0.2), (0.3, 1.2), (-3, -3), (2, 2)] {
            XCTAssertNil(layout.place(of: PointerEvent(phase: .down, x: x, y: y)), "outside the picture at \(x), \(y)")
        }
    }

    // MARK: - Which touches are passed on

    /// E04-REQ-10: a tap on a screen, as the phone sends it (the pointer put there, a press, a
    /// release), is passed on whole at the matching point; so is a drag across the edge onto
    /// the other screen.
    func testATouchThatBeginsOnAScreenIsPassedOn() {
        var rule = AllDisplaysTouchRule(layout: twoScreens)
        let spot = CGPoint(x: 400, y: 300)
        assertPoint(rule.point(for: touch(.hover, atMac: spot)), spot, "the pointer put on the main screen")
        assertPoint(rule.point(for: touch(.down, atMac: spot)), spot, "the press")
        assertPoint(rule.point(for: touch(.up, atMac: spot)), spot, "the release")

        let onThePhone = CGPoint(x: 2000, y: 500)
        assertPoint(rule.point(for: touch(.hover, atMac: spot)), spot, "the pointer")
        assertPoint(rule.point(for: touch(.down, atMac: spot)), spot, "the press")
        assertPoint(rule.point(for: touch(.drag, atMac: CGPoint(x: 1500, y: 400))), CGPoint(x: 1500, y: 400), "a move on the main screen")
        assertPoint(rule.point(for: touch(.drag, atMac: onThePhone)), onThePhone, "a move onto the phone's screen")
        assertPoint(rule.point(for: touch(.up, atMac: onThePhone)), onThePhone, "the release on the phone's screen")
    }

    /// E04-REQ-10: a touch that begins between the screens is ignored whole: the pointer is
    /// not put there, and its press, its moves and its release are not passed on, even where
    /// the finger has slid onto a screen. A scroll that starts there is not passed on. The
    /// touch after it counts afresh.
    func testATouchThatBeginsBetweenScreensIsIgnoredWhole() {
        let gaps: [(String, PointerEvent)] = [
            ("beside the shorter screen", touch(.down, atMac: CGPoint(x: 2000, y: 50))),
            ("the margin around all screens", PointerEvent(phase: .down, x: 0.5, y: 0.1)),
            ("outside the picture", PointerEvent(phase: .down, x: 1.2, y: 0.5)),
        ]
        for (name, press) in gaps {
            var rule = AllDisplaysTouchRule(layout: twoScreens)
            // The pointer was on a screen before, so a scroll would have passed.
            XCTAssertNotNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 400, y: 300))))
            XCTAssertTrue(rule.passesScroll)

            XCTAssertNil(rule.point(for: PointerEvent(phase: .hover, x: press.x, y: press.y)), "\(name): the pointer was put in the gap")
            XCTAssertFalse(rule.passesScroll, "\(name): a scroll that starts there was passed on")
            XCTAssertNil(rule.point(for: press), "\(name): the press was passed on")
            XCTAssertNil(rule.point(for: PointerEvent(phase: .drag, x: press.x, y: press.y)), "\(name): a move was passed on")
            XCTAssertNil(rule.point(for: touch(.drag, atMac: CGPoint(x: 400, y: 300))), "\(name): a move onto a screen was passed on")
            XCTAssertFalse(rule.passesScroll, name)
            XCTAssertNil(rule.point(for: touch(.up, atMac: CGPoint(x: 400, y: 300))), "\(name): the release was passed on")

            // The next touch, on a screen, is passed on.
            assertPoint(rule.point(for: touch(.hover, atMac: CGPoint(x: 400, y: 300))), CGPoint(x: 400, y: 300), name)
            assertPoint(rule.point(for: touch(.down, atMac: CGPoint(x: 400, y: 300))), CGPoint(x: 400, y: 300), name)
            assertPoint(rule.point(for: touch(.up, atMac: CGPoint(x: 400, y: 300))), CGPoint(x: 400, y: 300), name)
        }
    }

    /// E04-REQ-10: a press on a screen, moves into the gap, and a release there. The moves and
    /// the release go to the nearest point that is on a screen, so the release always reaches
    /// the Mac. The same when the finger leaves the picture altogether.
    func testADragThatLeavesTheScreensGoesToTheNearestPointOnAScreenAndIsReleased() {
        var rule = AllDisplaysTouchRule(layout: twoScreens)
        let start = CGPoint(x: 2000, y: 500)
        assertPoint(rule.point(for: touch(.hover, atMac: start)), start, "the pointer")
        assertPoint(rule.point(for: touch(.down, atMac: start)), start, "the press on the phone's screen")
        // Above the phone's screen: its top edge is 50 points away, the main screen 489.
        let inTheGap = CGPoint(x: 2000, y: 50)
        assertPoint(rule.point(for: touch(.drag, atMac: inTheGap)), CGPoint(x: 2000, y: 100), "a move into the gap")
        assertPoint(rule.point(for: touch(.up, atMac: inTheGap)), CGPoint(x: 2000, y: 100), "the release in the gap")
        // The touch is over: the pointer is not put in the gap afterwards.
        XCTAssertNil(rule.point(for: touch(.hover, atMac: inTheGap)))

        // Below the phone's screen, whose last row of points is y = 873.
        assertPoint(rule.point(for: touch(.down, atMac: start)), start, "a second press")
        assertPoint(rule.point(for: touch(.drag, atMac: CGPoint(x: 2100, y: 900))), CGPoint(x: 2100, y: 873), "a move below the screen")
        // Into the margin above everything, over the main screen: its top row.
        let aboveTheMain = PointerEvent(phase: .drag, x: 0.2, y: 0.05)
        assertPoint(rule.point(for: aboveTheMain), CGPoint(x: 0.2 * 2544, y: 0), "a move into the margin")
        // Off the picture's right edge, level with the phone's screen: its last column.
        let offThePicture = PointerEvent(phase: .up, x: 1.4, y: Float((500 * scale + shiftY) / area.height))
        assertPoint(rule.point(for: offThePicture), CGPoint(x: 2543, y: 500), "the release outside the picture")
        XCTAssertNil(rule.point(for: touch(.up, atMac: start)), "a second release with no press before it was passed on")
    }

    /// E04-REQ-10, E04-REQ-11: a scroll is passed on unless it starts on no screen. The deck's
    /// trackpad sends its scrolls with no pointer place before them, so before any touch on
    /// the picture, and after the trackpad was used, a scroll is passed on. Two fingers that
    /// start a scroll on the picture send the pointer's place first: on a screen the scroll is
    /// passed on, in a gap it is not. Once a touch has ended a scroll is passed on again.
    func testAScrollIsPassedOnUnlessItStartsOnNoScreen() {
        var rule = AllDisplaysTouchRule(layout: twoScreens)
        XCTAssertTrue(rule.passesScroll, "the trackpad's scroll, before any touch on the picture")
        // Two fingers start a scroll on the main screen: the phone puts the pointer there first.
        XCTAssertNotNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 400, y: 300))))
        XCTAssertTrue(rule.passesScroll)
        // A scroll that starts beside the shorter screen.
        XCTAssertNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 2000, y: 50))))
        XCTAssertFalse(rule.passesScroll, "a scroll that starts in a gap")
        // The trackpad moves the Mac's pointer, then scrolls.
        rule.trackpadUsed()
        XCTAssertTrue(rule.passesScroll, "the trackpad's scroll after a scroll in a gap")
        // A scroll in the margin above the screens, then one on the phone's screen.
        XCTAssertNil(rule.point(for: PointerEvent(phase: .hover, x: 0.5, y: 0.05)))
        XCTAssertFalse(rule.passesScroll, "a scroll that starts in the margin")
        XCTAssertNotNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 2000, y: 500))))
        XCTAssertTrue(rule.passesScroll)
        // A tap in the margin, as the phone sends it: the pointer's place, the press, the
        // release. While it lasts nothing is passed on; after it the trackpad's scroll is.
        XCTAssertNil(rule.point(for: PointerEvent(phase: .hover, x: 0.5, y: 0.05)))
        XCTAssertFalse(rule.passesScroll)
        XCTAssertNil(rule.point(for: PointerEvent(phase: .down, x: 0.5, y: 0.05)))
        XCTAssertFalse(rule.passesScroll)
        XCTAssertNil(rule.point(for: PointerEvent(phase: .up, x: 0.5, y: 0.05)))
        XCTAssertTrue(rule.passesScroll, "the trackpad's scroll after a tap on the black")
        // A drag that began on a screen and is now in a gap: scrolls are still passed on.
        _ = rule.point(for: touch(.hover, atMac: CGPoint(x: 2000, y: 500)))
        _ = rule.point(for: touch(.down, atMac: CGPoint(x: 2000, y: 500)))
        _ = rule.point(for: touch(.drag, atMac: CGPoint(x: 2000, y: 50)))
        XCTAssertTrue(rule.passesScroll)
        _ = rule.point(for: touch(.up, atMac: CGPoint(x: 2000, y: 50)))
        XCTAssertTrue(rule.passesScroll)
        // A rule that takes over during a press passes scrolls on, too.
        XCTAssertTrue(AllDisplaysTouchRule(layout: twoScreens, pressInProgress: true).passesScroll)
    }

    /// The Mac cannot tell the trackpad's scrolls from the picture's, and the phone does not say
    /// when a scroll on the picture is over. So a scroll that started on no screen is held back
    /// for as long as its steps keep coming, and the first scroll after a pause is passed on:
    /// two fingers on the trackpad scroll again with no pointer move before them.
    func testAScrollAfterAPauseIsPassedOnThoughTheOneBeforeStartedOnNoScreen() {
        var rule = AllDisplaysTouchRule(layout: twoScreens)
        XCTAssertTrue(rule.passesScroll(at: 10), "the trackpad's scroll, before any touch on the picture")
        // Two fingers start a scroll beside the shorter screen and keep going for a second.
        XCTAssertNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 2000, y: 50))))
        for step in 0...10 {
            XCTAssertFalse(rule.passesScroll(at: 20 + Double(step) * 0.1), "the scroll in the gap, \(step) tenths of a second in")
        }
        XCTAssertFalse(rule.passesScroll(at: 21.2), "a step after less than the pause is the same scroll")
        // The fingers go to the trackpad and scroll there. Nothing moved the pointer first.
        XCTAssertGreaterThan(21.7 - 21.2, AllDisplaysTouchRule.scrollPause)
        XCTAssertTrue(rule.passesScroll(at: 21.7), "the trackpad's scroll after the pause")
        XCTAssertTrue(rule.passesScroll(at: 21.71), "and its next step")
        XCTAssertTrue(rule.passesScroll)
        // A new scroll in the gap is held back from its first step.
        XCTAssertNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 2000, y: 50))))
        XCTAssertFalse(rule.passesScroll(at: 30))
        XCTAssertFalse(rule.passesScroll(at: 30.1))
        // And so is one that starts on the black long after it: the steps held back before
        // were another scroll's, and are no pause before this one.
        XCTAssertNil(rule.point(for: PointerEvent(phase: .hover, x: 0.5, y: 0.05)))
        XCTAssertFalse(rule.passesScroll(at: 40), "a second scroll on the black, long after the first")
        // A scroll that starts on a screen is passed on at once.
        XCTAssertNotNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 400, y: 300))))
        XCTAssertTrue(rule.passesScroll(at: 40.05), "a scroll on a screen, straight after one on the black")
        // The trackpad's pointer move ends the holding back without a pause.
        XCTAssertNil(rule.point(for: touch(.hover, atMac: CGPoint(x: 2000, y: 50))))
        XCTAssertFalse(rule.passesScroll(at: 50))
        rule.trackpadUsed()
        XCTAssertTrue(rule.passesScroll(at: 50.01), "the trackpad's scroll straight after its pointer move")
    }

    /// A press that reached the Mac before the rule took over, as when All Displays starts
    /// under a finger, still gets its release, wherever the finger lifts. And when the screens
    /// change under a finger, the touch goes on by the new layout and is still released.
    func testAPressFromBeforeTheRuleAndAPressAcrossANewLayoutAreReleased() {
        var takingOver = AllDisplaysTouchRule(layout: twoScreens, pressInProgress: true)
        assertPoint(takingOver.point(for: touch(.drag, atMac: CGPoint(x: 2000, y: 50))), CGPoint(x: 2000, y: 100), "a move in the gap")
        assertPoint(takingOver.point(for: touch(.up, atMac: CGPoint(x: 2000, y: 50))), CGPoint(x: 2000, y: 100), "the release in the gap")
        XCTAssertNil(takingOver.point(for: touch(.up, atMac: CGPoint(x: 400, y: 300))))

        var rule = AllDisplaysTouchRule(layout: twoScreens)
        XCTAssertNotNil(rule.point(for: touch(.down, atMac: CGPoint(x: 2000, y: 500))))
        // The phone's screen is taken away under the finger: only the main screen is left,
        // and it fills the picture's width.
        rule.layout = AllDisplaysLayout(frames: [main], pictureArea: area)
        let release = rule.point(for: PointerEvent(phase: .up, x: 0.5, y: 0.02))
        XCTAssertNotNil(release, "the release after the screens changed was not passed on")
        XCTAssertEqual(release.map { main.frame.contains($0) }, true, "the release is on no screen: \(String(describing: release))")

        // With no screens left at all the release is still passed on.
        XCTAssertNotNil(rule.point(for: touch(.down, atMac: CGPoint(x: 400, y: 300))))
        rule.layout = AllDisplaysLayout(frames: [], pictureArea: area)
        XCTAssertNotNil(rule.point(for: PointerEvent(phase: .up, x: 0.5, y: 0.5)))
    }

    // MARK: - What the phone and the sheet are given

    /// E04-REQ-09, -12: the layout as the Mac sends it (code 18): All Displays, and each
    /// screen's number with its rectangle as shares of the picture.
    func testTheLayoutAsTheMacSendsIt() throws {
        let report = twoScreens.report
        XCTAssertEqual(report.choice, .all)
        XCTAssertEqual(report.screens.map(\.id), [1, 7])
        let first = report.screens[0], second = report.screens[1]
        XCTAssertEqual(first.x, 0, accuracy: 1e-9)
        XCTAssertEqual(first.y, 375.6415 / 1548, accuracy: 1e-6)
        XCTAssertEqual(first.width, 1512.0 / 2544.0, accuracy: 1e-9)
        XCTAssertEqual(first.height, 796.7170 / 1548, accuracy: 1e-6)
        XCTAssertEqual(second.x, 1512.0 / 2544.0, accuracy: 1e-9)
        XCTAssertEqual(second.y, 456.7736 / 1548, accuracy: 1e-6)
        XCTAssertEqual(second.width, 1032.0 / 2544.0, accuracy: 1e-9)
        XCTAssertEqual(second.height, 627.9623 / 1548, accuracy: 1e-6)
        XCTAssertEqual(first.x + first.width, second.x, accuracy: 1e-9, "the two meet")
        // It travels as it is.
        let (type, payload) = Message.displayLayout(report).encoded()
        XCTAssertEqual(try Message.decode(type: type.rawValue, payload: payload), .displayLayout(report))
        XCTAssertEqual(AllDisplaysLayout(frames: [main, phone, monitor], pictureArea: area).report.screens.count, 3)
    }

    /// E04-REQ-03: the Displays sheet's picture of all screens together is the shape of the
    /// screens together, 480 pixels on its longer side at most, with the screens arranged in
    /// it as in the phone's picture.
    func testTheSheetsPictureOfAllScreensTogether() {
        // 2544 × 982 points together: 480 × 185 pixels.
        let layout = AllDisplaysLayout.sheetPicture(frames: [main, phone])
        XCTAssertEqual(layout.pictureArea, CGSize(width: 480, height: 185))
        XCTAssertEqual(layout.screens.map(\.id), [1, 7])
        let bounds = CGRect(origin: .zero, size: layout.pictureArea).insetBy(dx: -1e-6, dy: -1e-6)
        for screen in layout.screens {
            XCTAssertTrue(bounds.contains(screen.rect), "\(screen.rect) is not inside the picture")
            XCTAssertEqual(screen.rect.width / screen.rect.height, screen.frame.width / screen.frame.height, accuracy: 1e-9)
        }
        XCTAssertEqual(layout.screens[0].rect.maxX, layout.screens[1].rect.minX, accuracy: 1e-6)
        XCTAssertLessThan(layout.screens[0].rect.minY, layout.screens[1].rect.minY, "the phone's screen sits lower")
        // Taller than wide: one screen above the other.
        let stacked = AllDisplaysLayout.sheetPicture(frames: [main, (7, CGRect(x: 0, y: 982, width: 1512, height: 2018))])
        XCTAssertEqual(stacked.pictureArea, CGSize(width: 242, height: 480))
        // Screens smaller than the picture's limit are not enlarged.
        XCTAssertEqual(AllDisplaysLayout.sheetPicture(frames: [(1, CGRect(x: 0, y: 0, width: 300, height: 200))]).pictureArea,
                       CGSize(width: 300, height: 200))
        XCTAssertTrue(AllDisplaysLayout.sheetPicture(frames: []).screens.isEmpty)
    }
}
