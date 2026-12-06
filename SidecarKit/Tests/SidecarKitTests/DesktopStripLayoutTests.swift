import XCTest
@testable import SidecarKit

/// Where the desktop strip puts its tray, tiles and pill, and how far it scrolls. The numbers
/// are the design's (DESIGN.md, EXPERIENCE.md "Desktop strip", `mockups/desktop-strip.html`).
/// How the phone draws them is the simulator check's to prove.
final class DesktopStripLayoutTests: XCTestCase {
    /// The deck on the iPhone Duo held like a laptop.
    private let deck = CGSize(width: 637, height: 459.5)
    /// "Desktop 2" in the row's 12.5-pt label is about this wide. The phone measures the words.
    private let labelWidth: CGFloat = 59

    private func list(_ count: Int, current: Int?) -> DesktopList {
        let ids = (1...max(count, 1)).prefix(count).map { UInt64(10 + $0) }
        return DesktopList(ids: Array(ids), current: current.map { UInt64(10 + $0) })
    }

    /// The pill's width for a label this wide: 4 before its tile, the tile, 6, the label, 9.
    private func pillWidth(_ label: CGFloat) -> CGFloat { 4 + 26 + 6 + label + 9 }

    // MARK: - The design's numbers and names

    func testTheDesignsNumbers() {
        XCTAssertEqual(DesktopStrip.trayHeight, 32)
        XCTAssertEqual(DesktopStrip.trayCornerRadius, 16)
        XCTAssertEqual(DesktopStrip.trayStrength, 0.06)
        XCTAssertEqual(DesktopStrip.trayEdgeStrength, 0.09)
        XCTAssertEqual(DesktopStrip.padding, 6)
        XCTAssertEqual(DesktopStrip.gap, 6)
        XCTAssertEqual(DesktopStrip.tileSize, CGSize(width: 26, height: 18))
        XCTAssertEqual(DesktopStrip.tileCornerRadius, 4)
        XCTAssertEqual([DesktopStrip.tileColour.red, DesktopStrip.tileColour.green, DesktopStrip.tileColour.blue], [0x4A, 0x4B, 0x52])
        XCTAssertEqual(DesktopStrip.tileEdgeStrength, 0.12)
        XCTAssertEqual(DesktopStrip.tileBarHeight, 3)
        XCTAssertEqual(DesktopStrip.tileBarStrength, 0.55)
        XCTAssertEqual(DesktopStrip.pillHeight, 26)
        XCTAssertEqual(DesktopStrip.pillCornerRadius, 13)
        XCTAssertEqual(DesktopStrip.pillStrength, 0.20)
        XCTAssertEqual(DesktopStrip.pillLeading, 4)
        XCTAssertEqual(DesktopStrip.pillLabelGap, 6)
        XCTAssertEqual(DesktopStrip.pillTrailing, 9)
        XCTAssertEqual(DesktopStrip.labelSizeInRow, 12.5)
        XCTAssertEqual(DesktopStrip.labelSizeOnTrackpad, 14)
        XCTAssertEqual(DesktopStrip.fadeWidth, 26)
    }

    /// E02-REQ-18: the identifiers and VoiceOver labels of EXPERIENCE.md, Accessibility Floor,
    /// and the pill's words.
    func testNamesAndLabels() {
        XCTAssertEqual(DesktopStrip.identifier(number: 1), "desktop-1")
        XCTAssertEqual(DesktopStrip.identifier(number: 16), "desktop-16")
        XCTAssertEqual(DesktopStrip.label(number: 3, isCurrent: false), "Desktop 3")
        XCTAssertEqual(DesktopStrip.label(number: 2, isCurrent: true), "Desktop 2, current")
        XCTAssertEqual(DesktopStrip.pillText(number: 2), "Desktop 2")
        XCTAssertEqual(DesktopStrip.pillText(number: 14), "Desktop 14")
    }

    // MARK: - Where the tray goes

    /// E02-REQ-06, -07, -08: four desktops with the second current fit layout A's 217-pt slot.
    /// The tray is 32 pt tall and centred in the slot; inside it, left to right with 6 pt
    /// between: a tile, the pill, two tiles.
    func testFourDesktopsInLayoutAsSlot() throws {
        let slot = DeckLayoutA.frames(deck: deck, keyboardHidden: false).desktopSlot
        XCTAssertEqual(slot, CGRect(x: 220, y: 6, width: 217, height: 40))
        let frames = try XCTUnwrap(DesktopStrip.frames(list: list(4, current: 2), room: slot, labelWidth: labelWidth))

        let pill = pillWidth(labelWidth)
        XCTAssertEqual(pill, 104)
        XCTAssertEqual(frames.contentWidth, 6 + 26 + 6 + pill + 6 + 26 + 6 + 26 + 6)
        XCTAssertEqual(frames.contentWidth, 212)
        XCTAssertEqual(frames.tray.size, CGSize(width: 212, height: 32), "the tray is as wide as its tiles")
        XCTAssertEqual(frames.tray.midX, slot.midX, "centred sideways")
        XCTAssertEqual(frames.tray.midY, slot.midY, "centred in the row's height")
        XCTAssertEqual(frames.tray.minY, slot.minY + 4)

        XCTAssertEqual(frames.items, [
            CGRect(x: 6, y: 7, width: 26, height: 18),
            CGRect(x: 38, y: 3, width: 104, height: 26),
            CGRect(x: 148, y: 7, width: 26, height: 18),
            CGRect(x: 180, y: 7, width: 26, height: 18),
        ])
        XCTAssertEqual(frames.currentTile, CGRect(x: 42, y: 7, width: 26, height: 18), "4 pt inside the pill")
        XCTAssertEqual(frames.label, CGRect(x: 74, y: 3, width: 59, height: 26), "6 pt after the tile, 9 pt before the pill's end")
    }

    /// E02-REQ-06: on the trackpad the room is 26 pt tall and starts 8 pt below the pad's top.
    /// The tray's top is the room's top and it is centred sideways, in layout A with the extra
    /// keys open and in layouts B and C.
    func testOnTheTrackpadTheTraysTopIsTheRoomsTop() throws {
        let a = DeckLayoutA.frames(deck: deck, keyboardHidden: false, extraKeysOpen: true)
        let b = DeckLayoutB.frames(deck: deck, keyboardHidden: false)
        let c = DeckLayoutC.frames(deck: deck, keyboardHidden: false)
        let rooms: [(name: String, room: CGRect, pad: CGRect, width: CGFloat)] = [
            ("A with the extra keys open", a.desktops, a.trackpad, 609),
            ("B", try XCTUnwrap(b.desktops), b.trackpad, 521),
            ("C", try XCTUnwrap(c.desktops), c.trackpad, 513),
        ]
        let label: CGFloat = 66
        for (name, room, pad, width) in rooms {
            XCTAssertEqual(room.width, width, name)
            XCTAssertEqual(room.height, 26, name)
            let frames = try XCTUnwrap(DesktopStrip.frames(list: list(4, current: 2), room: room, labelWidth: label), name)
            XCTAssertEqual(frames.tray.height, 32, name)
            XCTAssertEqual(frames.tray.minY, room.minY, name)
            XCTAssertEqual(frames.tray.minY, pad.minY + 8, "\(name): 8 pt below the trackpad's top")
            XCTAssertEqual(frames.tray.midX, room.midX, "\(name): centred sideways")
            XCTAssertEqual(frames.tray.midX, pad.midX, accuracy: 0.001, "\(name): centred on the trackpad")
            XCTAssertEqual(frames.tray.width, 12 + pillWidth(label) + 3 * 26 + 3 * 6, name)
            XCTAssertEqual(frames.tray.width, frames.contentWidth, "\(name): room to spare, nothing scrolls")
        }
        // With the keys hidden the room is at the top of the big trackpad.
        let big = DeckLayoutB.frames(deck: deck, keyboardHidden: true)
        let onBig = try XCTUnwrap(DesktopStrip.frames(list: list(4, current: 2), room: try XCTUnwrap(big.desktops), labelWidth: label))
        XCTAssertEqual(onBig.tray.minY, big.trackpad.minY + 8)
    }

    /// E02-REQ-06, error handling: a room narrower than the pill with 6 pt on each side shows
    /// no strip, and neither does an empty list.
    func testNoStripInARoomTooNarrowOrForAnEmptyList() {
        let pill = pillWidth(labelWidth)
        func room(_ width: CGFloat) -> CGRect { CGRect(x: 100, y: 6, width: width, height: 40) }
        XCTAssertNil(DesktopStrip.frames(list: list(4, current: 2), room: room(pill + 11.5), labelWidth: labelWidth))
        XCTAssertNotNil(DesktopStrip.frames(list: list(4, current: 2), room: room(pill + 12), labelWidth: labelWidth))
        // The folded front screen's deck leaves 14 pt between tab and Emoji.
        let folded = DeckLayoutA.frames(deck: CGSize(width: 434, height: 300), keyboardHidden: false).desktopSlot
        XCTAssertEqual(folded.width, 14)
        XCTAssertNil(DesktopStrip.frames(list: list(4, current: 2), room: folded, labelWidth: labelWidth))
        XCTAssertNil(DesktopStrip.frames(list: list(4, current: nil), room: folded, labelWidth: labelWidth))
        // Without a pill, one tile and the padding is the least: 38 pt.
        XCTAssertNil(DesktopStrip.frames(list: list(4, current: nil), room: room(37.5), labelWidth: labelWidth))
        XCTAssertNotNil(DesktopStrip.frames(list: list(4, current: nil), room: room(38), labelWidth: labelWidth))

        XCTAssertNil(DesktopStrip.frames(list: DesktopList(ids: []), room: room(217), labelWidth: labelWidth))
        XCTAssertNil(DesktopStrip.frames(list: DesktopList(ids: [], current: 3), room: room(217), labelWidth: labelWidth))
    }

    /// E02-REQ-09: with no current desktop, as while an app in full screen is in front, every
    /// tile is 26 pt wide and there is no pill.
    func testNoCurrentDesktopGivesOnlyGreyTiles() throws {
        let room = CGRect(x: 220, y: 6, width: 217, height: 40)
        for lone in [list(4, current: nil), DesktopList(ids: [11, 12, 13, 14], current: 99)] {
            let frames = try XCTUnwrap(DesktopStrip.frames(list: lone, room: room, labelWidth: labelWidth))
            XCTAssertEqual(frames.items.count, 4)
            XCTAssertTrue(frames.items.allSatisfy { $0.size == CGSize(width: 26, height: 18) }, "\(frames.items)")
            XCTAssertEqual(frames.items.map(\.minX), [6, 38, 70, 102])
            XCTAssertNil(frames.currentTile)
            XCTAssertNil(frames.label)
            XCTAssertEqual(frames.contentWidth, 134)
            XCTAssertEqual(frames.tray, CGRect(x: room.midX - 67, y: 10, width: 134, height: 32))
        }
    }

    /// E02-REQ-10: one desktop, and it is current: the pill alone, in a tray just wider.
    func testOneDesktopIsThePillAlone() throws {
        let room = CGRect(x: 220, y: 6, width: 217, height: 40)
        let frames = try XCTUnwrap(DesktopStrip.frames(list: list(1, current: 1), room: room, labelWidth: labelWidth))
        XCTAssertEqual(frames.items, [CGRect(x: 6, y: 3, width: 104, height: 26)])
        XCTAssertEqual(frames.currentTile, CGRect(x: 10, y: 7, width: 26, height: 18))
        XCTAssertEqual(frames.tray, CGRect(x: room.midX - 58, y: 10, width: 116, height: 32))
        XCTAssertEqual(frames.contentWidth, 116)
    }

    // MARK: - Which tile a tap means

    /// E02-REQ-16: a tap means the desktop nearest its x. Four desktops with the second
    /// current lie at 6-32, 38-142 (the pill), 148-174 and 180-206, with 6 pt between them and
    /// 6 pt of padding at each end.
    func testATapMeansTheNearestDesktop() throws {
        let slot = DeckLayoutA.frames(deck: deck, keyboardHidden: false).desktopSlot
        let frames = try XCTUnwrap(DesktopStrip.frames(list: list(4, current: 2), room: slot, labelWidth: labelWidth))
        XCTAssertEqual(frames.items.map(\.minX), [6, 38, 148, 180])
        XCTAssertEqual(frames.items.map(\.maxX), [32, 142, 174, 206])
        func number(_ x: CGFloat) -> Int? { DesktopStrip.number(at: x, items: frames.items) }

        // Inside tile 3, at its edges and in its middle.
        for x: CGFloat in [148, 161, 173.9] { XCTAssertEqual(number(x), 3, "x \(x)") }
        // In the gap between 3 and 4 (174 to 180): the nearer one, and at the exact middle
        // the one on the right.
        XCTAssertEqual(number(175), 3)
        XCTAssertEqual(number(176.9), 3)
        XCTAssertEqual(number(177), 4)
        XCTAssertEqual(number(179), 4)
        // In the padding before tile 1 and after tile 4, and past either end of the content.
        for x: CGFloat in [0, 3, 5.9, -40] { XCTAssertEqual(number(x), 1, "x \(x)") }
        for x: CGFloat in [206, 209, 212, 400] { XCTAssertEqual(number(x), 4, "x \(x)") }
        // On the pill: its tile, its words, its ends, and the half gap on each side.
        for x: CGFloat in [35, 38, 55, 100, 141.9, 144.9] { XCTAssertEqual(number(x), 2, "x \(x)") }
        XCTAssertEqual(number(34.9), 1)
        XCTAssertEqual(number(145), 3)

        // A tile's touch area is the tile and half the gap on each side: 32 pt wide.
        let widths = (1...4).map { wanted in stride(from: CGFloat(0), to: 212, by: 0.5).filter { number($0) == wanted }.count / 2 }
        XCTAssertEqual(widths, [35, 110, 32, 35], "tile 1 and tile 4 also have the 3 pt of padding next to them")
        XCTAssertEqual(DesktopStrip.tileSize.width + DesktopStrip.gap, 32, "EXPERIENCE.md, Touch Targets: a desktop tile is 32 pt wide to the touch")

        // No desktop, or an x that is not a finite number: no tile.
        XCTAssertNil(DesktopStrip.number(at: 20, items: []))
        for x: CGFloat in [.nan, .infinity, -.infinity] { XCTAssertNil(number(x), "x \(x)") }
    }

    /// The strip scrolls, and the tap's x is measured in what scrolls: with sixteen desktops
    /// every x of the content means one desktop, each desktop has some x, and the numbers
    /// never go down from left to right.
    func testEveryPlaceInAScrollingStripMeansOneDesktop() throws {
        let slot = DeckLayoutA.frames(deck: deck, keyboardHidden: false).desktopSlot
        for current in [nil, 1, 9, 16] {
            let frames = try XCTUnwrap(DesktopStrip.frames(list: list(16, current: current), room: slot, labelWidth: 66))
            var seen: [Int] = []
            for x in stride(from: CGFloat(0), through: frames.contentWidth, by: 0.25) {
                let number = try XCTUnwrap(DesktopStrip.number(at: x, items: frames.items), "x \(x)")
                XCTAssertGreaterThanOrEqual(number, seen.last ?? 1, "x \(x), current \(String(describing: current))")
                if number != seen.last { seen.append(number) }
            }
            XCTAssertEqual(seen, Array(1...16), "current \(String(describing: current))")
            for (index, item) in frames.items.enumerated() {
                XCTAssertEqual(DesktopStrip.number(at: item.midX, items: frames.items), index + 1)
            }
        }
    }

    /// E02-REQ-15, -16: a tap on a grey tile asks for that desktop by its id, and a tap on the
    /// current desktop's pill asks for nothing. An empty list or a number it does not have
    /// asks for nothing either.
    func testATapOnAGreyTileAsksForItsDesktopAndThePillAsksForNothing() {
        let four = DesktopList(ids: [11, 12, 13, 14], current: 12)
        XCTAssertEqual(DesktopStrip.request(tapping: 1, in: four), DesktopRequest(id: 11))
        XCTAssertNil(DesktopStrip.request(tapping: 2, in: four), "the current desktop's pill is not a button")
        XCTAssertEqual(DesktopStrip.request(tapping: 3, in: four), DesktopRequest(id: 13))
        XCTAssertEqual(DesktopStrip.request(tapping: 4, in: four), DesktopRequest(id: 14))
        for number in [0, 5, -1, 99, Int.min, Int.max] {
            XCTAssertNil(DesktopStrip.request(tapping: number, in: four), "desktop \(number) of four")
        }
        for number in [0, 1, 2] { XCTAssertNil(DesktopStrip.request(tapping: number, in: DesktopList(ids: [])), "an empty list") }
        XCTAssertNil(DesktopStrip.request(tapping: 1, in: DesktopList(ids: [], current: 11)))
        XCTAssertNil(DesktopStrip.request(tapping: 1, in: DesktopList(ids: [21], current: 21)), "one desktop: the pill alone")

        // No desktop current, as while an app in full screen is in front: every tile asks.
        let none = DesktopList(ids: [11, 12, 13])
        XCTAssertEqual((1...3).map { DesktopStrip.request(tapping: $0, in: none) },
                       [DesktopRequest(id: 11), DesktopRequest(id: 12), DesktopRequest(id: 13)])
        XCTAssertEqual(DesktopStrip.request(tapping: 2, in: DesktopList(ids: [11, 12, 13], current: 99)), DesktopRequest(id: 12),
                       "a current desktop that is not in the list")

        // From the x of a tap to the request, as the phone does it.
        let slot = DeckLayoutA.frames(deck: deck, keyboardHidden: false).desktopSlot
        let items = DesktopStrip.frames(list: four, room: slot, labelWidth: labelWidth)?.items ?? []
        func asked(_ x: CGFloat) -> DesktopRequest? {
            DesktopStrip.number(at: x, items: items).flatMap { DesktopStrip.request(tapping: $0, in: four) }
        }
        XCTAssertEqual(asked(161), DesktopRequest(id: 13))
        XCTAssertEqual(asked(2), DesktopRequest(id: 11))
        XCTAssertNil(asked(90), "a tap on the pill")
    }

    // MARK: - More desktops than fit

    /// E02-REQ-11, -12: sixteen desktops are wider than layout A's slot, so the tray takes the
    /// slot's width and the tiles scroll. With the fourteenth current and then the third, the
    /// scroll position puts the pill fully inside the tray and clear of the edge that fades,
    /// and an edge fades only where tiles are hidden past it.
    func testSixteenDesktopsScrollToKeepThePillInClearView() throws {
        let slot = DeckLayoutA.frames(deck: deck, keyboardHidden: false).desktopSlot
        let label: CGFloat = 66
        let fourteenth = try XCTUnwrap(DesktopStrip.frames(list: list(16, current: 14), room: slot, labelWidth: label))
        XCTAssertEqual(fourteenth.items.count, 16)
        XCTAssertEqual(fourteenth.contentWidth, 12 + pillWidth(label) + 15 * 26 + 15 * 6)
        XCTAssertGreaterThan(fourteenth.contentWidth, slot.width)
        XCTAssertEqual(fourteenth.tray, CGRect(x: slot.minX, y: slot.minY + 4, width: 217, height: 32), "the tray fills the slot")
        let viewport = fourteenth.tray.width, content = fourteenth.contentWidth
        let furthest = content - viewport

        // First shown, from the left end: scrolled just far enough to clear the right fade.
        let pill14 = fourteenth.items[13]
        let first = DesktopStrip.offset(showing: pill14, from: 0, viewport: viewport, content: content)
        XCTAssertEqual(first, pill14.maxX - viewport + 26)
        XCTAssertGreaterThan(first, 0)
        XCTAssertLessThan(first, furthest)
        XCTAssertGreaterThanOrEqual(pill14.minX - first, 26, "the pill is not clear of the left fade")
        XCTAssertLessThanOrEqual(pill14.maxX - first, viewport - 26, "the pill is not clear of the right fade")
        XCTAssertEqual(DesktopStrip.fades(offset: first, viewport: viewport, content: content), .init(left: true, right: true))

        // The third becomes current: the pill is another one now, and the strip scrolls back
        // just far enough to clear the left fade.
        let third = try XCTUnwrap(DesktopStrip.frames(list: list(16, current: 3), room: slot, labelWidth: 59))
        let pill3 = third.items[2]
        let second = DesktopStrip.offset(showing: pill3, from: first, viewport: viewport, content: third.contentWidth)
        XCTAssertEqual(second, pill3.minX - 26)
        XCTAssertLessThan(second, first)
        XCTAssertGreaterThanOrEqual(pill3.minX - second, 26)
        XCTAssertLessThanOrEqual(pill3.maxX - second, viewport - 26)

        // A pill already in clear view leaves the user's position alone.
        XCTAssertEqual(DesktopStrip.offset(showing: pill3, from: second - 10, viewport: viewport, content: third.contentWidth), second - 10)

        // The first and the last desktop: the strip stops at that end, where nothing fades.
        let firstCurrent = try XCTUnwrap(DesktopStrip.frames(list: list(16, current: 1), room: slot, labelWidth: 59))
        XCTAssertEqual(DesktopStrip.offset(showing: firstCurrent.items[0], from: 300, viewport: viewport, content: firstCurrent.contentWidth), 0)
        let lastCurrent = try XCTUnwrap(DesktopStrip.frames(list: list(16, current: 16), room: slot, labelWidth: label))
        XCTAssertEqual(DesktopStrip.offset(showing: lastCurrent.items[15], from: 0, viewport: viewport, content: lastCurrent.contentWidth),
                       lastCurrent.contentWidth - viewport)
    }

    /// E02-REQ-11: an edge fades only while part of a tile is hidden past it.
    func testAnEdgeFadesOnlyWhereTilesHide() {
        let viewport: CGFloat = 217, content: CGFloat = 603
        let furthest = content - viewport
        XCTAssertEqual(DesktopStrip.fades(offset: 0, viewport: viewport, content: content), .init(left: false, right: true))
        XCTAssertEqual(DesktopStrip.fades(offset: 100, viewport: viewport, content: content), .init(left: true, right: true))
        XCTAssertEqual(DesktopStrip.fades(offset: furthest, viewport: viewport, content: content), .init(left: true, right: false))
        // Scrolled only into the 6-pt padding, no tile is hidden yet.
        XCTAssertEqual(DesktopStrip.fades(offset: 6, viewport: viewport, content: content), .init(left: false, right: true))
        XCTAssertEqual(DesktopStrip.fades(offset: 6.5, viewport: viewport, content: content), .init(left: true, right: true))
        XCTAssertEqual(DesktopStrip.fades(offset: furthest - 6, viewport: viewport, content: content), .init(left: true, right: false))
        // Everything fits: nothing fades, wherever a bounce puts the strip.
        for offset: CGFloat in [-20, 0, 20] {
            XCTAssertEqual(DesktopStrip.fades(offset: offset, viewport: 217, content: 212), .init(left: false, right: false))
        }
        XCTAssertEqual(DesktopStrip.fades(offset: 0, viewport: 212, content: 212), .init(left: false, right: false))
    }

    /// E02-REQ-12, error handling: for every number of desktops, current desktop, tray width and
    /// starting position, the answer stays in the scroll range, the pill is whole inside the
    /// tray, and it is clear of each edge that fades whenever the tray is wide enough for that.
    func testTheScrollPositionIsAlwaysInRangeWithThePillInView() throws {
        for count in 1...16 {
            for current in 1...count {
                for label: CGFloat in [59, 66] {
                    let pill = pillWidth(label)
                    for width in [pill + 12, pill + 40, pill + 52, 217, 513, 609] {
                        let room = CGRect(x: 0, y: 0, width: width, height: 26)
                        let frames = try XCTUnwrap(DesktopStrip.frames(list: list(count, current: current), room: room, labelWidth: label))
                        let viewport = frames.tray.width, content = frames.contentWidth
                        let furthest = max(0, content - viewport)
                        let item = frames.items[current - 1]
                        for start in [-50, 0, furthest / 3, furthest, furthest + 50] {
                            let offset = DesktopStrip.offset(showing: item, from: start, viewport: viewport, content: content)
                            let name = "\(count) desktops, \(current) current, tray \(viewport), from \(start): \(offset)"
                            XCTAssertGreaterThanOrEqual(offset, 0, name)
                            XCTAssertLessThanOrEqual(offset, furthest, name)
                            XCTAssertGreaterThanOrEqual(item.minX - offset, -0.001, name)
                            XCTAssertLessThanOrEqual(item.maxX - offset, viewport + 0.001, name)
                            guard viewport >= pill + 52 else { continue }
                            let fades = DesktopStrip.fades(offset: offset, viewport: viewport, content: content)
                            if fades.left { XCTAssertGreaterThanOrEqual(item.minX - offset, 26 - 0.001, name) }
                            if fades.right { XCTAssertLessThanOrEqual(item.maxX - offset, viewport - 26 + 0.001, name) }
                        }
                    }
                }
            }
        }
        // Everything fits: the strip does not scroll at all.
        let four = try XCTUnwrap(DesktopStrip.frames(list: list(4, current: 2), room: CGRect(x: 0, y: 0, width: 217, height: 40),
                                                     labelWidth: 59))
        XCTAssertEqual(DesktopStrip.offset(showing: four.items[1], from: 80, viewport: four.tray.width, content: four.contentWidth), 0)
    }
}
