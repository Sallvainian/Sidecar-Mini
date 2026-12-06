import XCTest
@testable import SidecarKit

/// Layout A's rectangles against EXPERIENCE.md, "Sizes on the iPhone Duo".
final class DeckLayoutTests: XCTestCase {
    /// The deck on the iPhone Duo: 637 pt wide, 459.5 pt tall.
    private let duo = CGSize(width: 637, height: 459.5)

    func testTheButtonRowHoldsElevenSlotsAtTheDesignWidths() {
        let frames = DeckLayoutA.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(frames.buttonRow, CGRect(x: 0, y: 6, width: 637, height: 40))

        let order = DeckLayoutA.buttonsBeforeDesktops + DeckLayoutA.buttonsAfterDesktops
        XCTAssertEqual(order, [.apps, .microphone, .keyboard, .escape, .tab, .emoji, .displays, .zoom, .extraKeys, .more])
        XCTAssertEqual(Set(order), Set(DeckButton.allCases))

        var rects = DeckLayoutA.buttonsBeforeDesktops.map { frames.slots[$0]! }
        rects.append(frames.desktopSlot)
        rects += DeckLayoutA.buttonsAfterDesktops.map { frames.slots[$0]! }
        XCTAssertEqual(rects.map(\.width), [40, 40, 40, 50, 50, 217, 40, 40, 40, 40, 40])
        var x: CGFloat = 0
        for rect in rects {
            XCTAssertEqual(rect.minX, x)
            XCTAssertEqual(rect.minY, 6)
            XCTAssertEqual(rect.height, 40)
            x = rect.maxX
        }
        XCTAssertEqual(x, 637)
    }

    func testKeysShowing() {
        let frames = DeckLayoutA.frames(deck: duo, keyboardHidden: false)
        // Gap 6, row 40, gap 6, keyboard 170, gap 8, trackpad 229.5.
        XCTAssertEqual(frames.keyboard, CGRect(x: 0, y: 52, width: 637, height: 170))
        XCTAssertEqual(frames.trackpad, CGRect(x: 6, y: 230, width: 625, height: 229.5))
        XCTAssertEqual(frames.trackpadArea, CGRect(x: 0, y: 230, width: 637, height: 229.5))
        XCTAssertNil(frames.clickButtons, "the small trackpad has no click buttons")
        XCTAssertEqual(frames.trackpad.maxY, duo.height)
    }

    func testTheKeyboardHasFourRowsOf38WithSixPointGaps() {
        var bottom: CGFloat = -6
        for index in 0..<DeckLayoutA.keyboardRows {
            let row = DeckLayoutA.keyboardRow(index)
            XCTAssertEqual(row.height, 38)
            XCTAssertEqual(row.y, bottom + 6)
            bottom = row.y + row.height
        }
        XCTAssertEqual(bottom, 170)
    }

    func testKeysHidden() throws {
        let frames = DeckLayoutA.frames(deck: duo, keyboardHidden: true)
        XCTAssertNil(frames.keyboard)
        // The design says 625 × 354; the room left is half a point less.
        XCTAssertEqual(frames.trackpad.minX, 6)
        XCTAssertEqual(frames.trackpad.minY, 52)
        XCTAssertEqual(frames.trackpad.width, 625)
        XCTAssertEqual(frames.trackpad.height, 354, accuracy: 1)
        let clicks = try XCTUnwrap(frames.clickButtons)
        for button in [clicks.left, clicks.right] {
            XCTAssertEqual(button.height, 48)
            XCTAssertEqual(button.minY, frames.trackpad.maxY + 6)
            XCTAssertEqual(button.maxY, duo.height)
        }
        XCTAssertEqual(clicks.left.minX, 6)
        XCTAssertEqual(clicks.right.minX, clicks.left.maxX + 6)
        XCTAssertEqual(clicks.right.maxX, 631)
        XCTAssertEqual(frames.trackpadArea, frames.trackpad.union(clicks.left).union(clicks.right).insetBy(dx: -6, dy: 0))
        // The button row does not move.
        XCTAssertEqual(frames.slots, DeckLayoutA.frames(deck: duo, keyboardHidden: false).slots)
    }

    /// A bottom safe area over 16 pt makes the deck shorter: only the trackpad gives way.
    func testAShorterDeckShortensOnlyTheTrackpad() {
        let short = CGSize(width: 637, height: 459.5 - 18)
        let tall = DeckLayoutA.frames(deck: duo, keyboardHidden: false)
        let frames = DeckLayoutA.frames(deck: short, keyboardHidden: false)
        XCTAssertEqual(frames.buttonRow, tall.buttonRow)
        XCTAssertEqual(frames.slots, tall.slots)
        XCTAssertEqual(frames.keyboard, tall.keyboard)
        XCTAssertEqual(frames.trackpad, CGRect(x: 6, y: 230, width: 625, height: 211.5))

        let hidden = DeckLayoutA.frames(deck: short, keyboardHidden: true)
        XCTAssertEqual(hidden.trackpad.height, 354 - 18, accuracy: 1)
        XCTAssertEqual(hidden.clickButtons?.left.height, 48)
        XCTAssertEqual(hidden.clickButtons?.left.maxY, short.height)
    }

    /// Too little room never gives a negative size.
    func testADeckTooSmallForItsPartsHasNoNegativeSizes() {
        for hidden in [false, true] {
            let frames = DeckLayoutA.frames(deck: CGSize(width: 300, height: 100), keyboardHidden: hidden)
            XCTAssertEqual(frames.desktopSlot.width, 0)
            XCTAssertGreaterThanOrEqual(frames.trackpad.height, 0)
            XCTAssertGreaterThanOrEqual(frames.trackpadArea.height, 0)
        }
    }

    /// A deck wider than the iPhone Duo's gives the extra room to the desktops only.
    func testAWiderDeckWidensOnlyTheDesktopSpace() {
        let frames = DeckLayoutA.frames(deck: CGSize(width: 700, height: 459.5), keyboardHidden: false)
        XCTAssertEqual(frames.desktopSlot.width, 280)
        XCTAssertEqual(frames.slots[.more]?.maxX, 700)
        XCTAssertEqual(frames.slots[.more]?.width, 40)
    }

    // MARK: - Buttons

    /// E01-REQ-35: the identifiers and VoiceOver labels of EXPERIENCE.md, Accessibility Floor.
    func testIdentifiersAndLabels() {
        let expected: [DeckButton: (String, String)] = [
            .apps: ("deck-apps", "Apps"), .microphone: ("deck-mic", "Dictate"),
            .keyboard: ("deck-keyboard", "Hide keyboard"), .escape: ("key-esc", "Escape"),
            .tab: ("key-⇥", "Tab"), .emoji: ("deck-emoji", "Emoji"), .displays: ("deck-displays", "Displays"),
            .zoom: ("deck-zoom", "Zoom"), .extraKeys: ("deck-extra", "Extra keys"), .more: ("deck-more", "More"),
        ]
        XCTAssertEqual(expected.count, DeckButton.allCases.count)
        for (button, (identifier, label)) in expected {
            XCTAssertEqual(button.identifier, identifier)
            XCTAssertEqual(button.label(), label)
        }
        XCTAssertEqual(DeckButton.keyboard.label(isOn: true), "Show keyboard")
        XCTAssertEqual(DeckButton.more.label(isOn: true), "More")
    }

    /// E01-REQ-12, -15, -16: esc and tab are keys; Keyboard, Zoom, Extra keys and More act on
    /// lift; the rest are off.
    func testBehaviours() {
        XCTAssertEqual(DeckButton.escape.behaviour, .key(MacKey.escape))
        XCTAssertEqual(DeckButton.tab.behaviour, .key(MacKey.tab))
        for button in [DeckButton.keyboard, .zoom, .extraKeys, .more] {
            XCTAssertEqual(button.behaviour, .actsOnLift, "\(button)")
        }
        XCTAssertEqual(DeckButton.emoji.behaviour, DeckButton.emojiIsWired ? .actsOnLift : .off)
        for button in [DeckButton.apps, .microphone, .displays] {
            XCTAssertEqual(button.behaviour, .off, "\(button)")
        }
        XCTAssertEqual(DeckButton.allCases.filter { !$0.hasOnState }, [.escape, .tab, .emoji])
        XCTAssertFalse(ZoomButton.isWired, "zoom out and zoom in stay off until epic-picture-zoom")
    }

    // MARK: - Extra keys and the Zoom pair

    /// E01-REQ-35: the order, identifiers and VoiceOver labels of EXPERIENCE.md.
    func testExtraKeyAndZoomNames() {
        XCTAssertEqual(ExtraKey.allCases, [.undo, .redo, .copy, .paste, .volumeDown, .volumeUp])
        XCTAssertEqual(ExtraKey.allCases.map(\.identifier),
                       ["extra-undo", "extra-redo", "extra-copy", "extra-paste", "extra-volume-down", "extra-volume-up"])
        XCTAssertEqual(ExtraKey.allCases.map(\.label), ["Undo", "Redo", "Copy", "Paste", "Volume down", "Volume up"])
        XCTAssertEqual(ZoomButton.allCases, [.zoomOut, .zoomIn])
        XCTAssertEqual(ZoomButton.allCases.map(\.identifier), ["deck-zoom-out", "deck-zoom-in"])
        XCTAssertEqual(ZoomButton.allCases.map(\.label), ["Zoom out", "Zoom in"])
    }

    /// E01-REQ-20, -14: each key's own shortcut, and which keys repeat while held.
    func testExtraKeyShortcuts() {
        let expected: [ExtraKey: (code: UInt16, modifiers: KeyModifiers, repeats: Bool)] = [
            .undo: (MacKey.z, .command, true),
            .redo: (MacKey.z, [.shift, .command], true),
            .copy: (MacKey.c, .command, false),
            .paste: (MacKey.v, .command, false),
            .volumeDown: (73, [], true),
            .volumeUp: (72, [], true),
        ]
        XCTAssertEqual(expected.count, ExtraKey.allCases.count)
        for (key, shortcut) in expected {
            XCTAssertEqual(key.keyCode, shortcut.code, "\(key)")
            XCTAssertEqual(key.modifiers, shortcut.modifiers, "\(key)")
            XCTAssertEqual(key.repeats, shortcut.repeats, "\(key)")
        }
    }

    /// E01-REQ-18, -19: on the iPhone Duo the six keys fill the desktops' 217-pt room, 36 pt
    /// each from x 220.5, and the desktops move to the top of the small trackpad.
    func testExtraKeysOpenWithKeysShowing() {
        let closed = DeckLayoutA.frames(deck: duo, keyboardHidden: false)
        XCTAssertTrue(closed.extraKeys.isEmpty)
        XCTAssertEqual(closed.desktops, CGRect(x: 220, y: 6, width: 217, height: 40), "closed: the desktops are in the row")
        XCTAssertEqual(closed.desktops, closed.desktopSlot)
        XCTAssertEqual(DeckLayoutA.frames(deck: duo, keyboardHidden: false, extraKeysOpen: false), closed)

        let open = DeckLayoutA.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(open.extraKeys.count, 6)
        for (index, key) in ExtraKey.allCases.enumerated() {
            XCTAssertEqual(open.extraKeys[key], CGRect(x: 220.5 + 36 * CGFloat(index), y: 6, width: 36, height: 40), "\(key)")
        }
        XCTAssertEqual(open.desktops, CGRect(x: 14, y: 238, width: 609, height: 26))
        XCTAssertTrue(open.trackpad.contains(open.desktops))
        // Nothing else moves.
        XCTAssertEqual(open.slots, closed.slots)
        XCTAssertEqual(open.desktopSlot, closed.desktopSlot)
        XCTAssertEqual(open.keyboard, closed.keyboard)
        XCTAssertEqual(open.trackpad, closed.trackpad)
        XCTAssertEqual(open.zoomPair, closed.zoomPair)
    }

    /// E01-REQ-21: with the keys hidden the row is the same and the desktops sit at the top of
    /// the big trackpad.
    func testExtraKeysOpenWithKeysHidden() {
        let hidden = DeckLayoutA.frames(deck: duo, keyboardHidden: true, extraKeysOpen: true)
        XCTAssertEqual(hidden.extraKeys, DeckLayoutA.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true).extraKeys)
        XCTAssertEqual(hidden.desktops, CGRect(x: 14, y: 60, width: 609, height: 26))
        XCTAssertTrue(hidden.trackpad.contains(hidden.desktops))
        XCTAssertEqual(DeckLayoutA.frames(deck: duo, keyboardHidden: true).desktops, CGRect(x: 220, y: 6, width: 217, height: 40))
    }

    /// E01-REQ-19: a room narrower than six 36-pt places shrinks the six evenly, and a deck with
    /// no room at all gives no negative size.
    func testANarrowerDeckShrinksTheSixKeysEvenly() {
        let narrow = DeckLayoutA.frames(deck: CGSize(width: 600, height: 459.5), keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(narrow.desktopSlot, CGRect(x: 220, y: 6, width: 180, height: 40))
        for (index, key) in ExtraKey.allCases.enumerated() {
            XCTAssertEqual(narrow.extraKeys[key], CGRect(x: 220 + 30 * CGFloat(index), y: 6, width: 30, height: 40), "\(key)")
        }
        XCTAssertEqual(narrow.desktops, CGRect(x: 14, y: 238, width: 572, height: 26))

        // A wider room keeps the six at 36 pt, centred.
        let wide = DeckLayoutA.frames(deck: CGSize(width: 700, height: 459.5), keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(wide.extraKeys[.undo], CGRect(x: 252, y: 6, width: 36, height: 40))
        XCTAssertEqual(wide.extraKeys[.volumeUp]?.maxX, 468)

        for hidden in [false, true] {
            let tiny = DeckLayoutA.frames(deck: CGSize(width: 300, height: 100), keyboardHidden: hidden, extraKeysOpen: true)
            XCTAssertEqual(tiny.extraKeys.count, 6)
            XCTAssertTrue(tiny.extraKeys.values.allSatisfy { $0.width == 0 })
            XCTAssertGreaterThanOrEqual(tiny.desktops.width, 0)
            XCTAssertGreaterThanOrEqual(tiny.desktops.height, 0)
        }
    }

    /// E01-REQ-23: an 88 × 38-pt capsule whose right edge is on the Zoom button's left edge, so
    /// it covers Emoji and Displays; zoom out is its left half and zoom in its right.
    func testTheZoomPair() throws {
        for hidden in [false, true] {
            let frames = DeckLayoutA.frames(deck: duo, keyboardHidden: hidden)
            let pair = frames.zoomPair
            XCTAssertEqual(pair.capsule, CGRect(x: 429, y: 7, width: 88, height: 38))
            XCTAssertEqual(pair.capsule.maxX, frames.slots[.zoom]?.minX)
            XCTAssertEqual(pair.buttons[.zoomOut], CGRect(x: 429, y: 7, width: 44, height: 38))
            XCTAssertEqual(pair.buttons[.zoomIn], CGRect(x: 473, y: 7, width: 44, height: 38))
            let emoji = try XCTUnwrap(frames.slots[.emoji]), displays = try XCTUnwrap(frames.slots[.displays])
            XCTAssertLessThanOrEqual(pair.capsule.minX, emoji.minX)
            XCTAssertEqual(pair.capsule.maxX, displays.maxX)
            XCTAssertTrue(frames.buttonRow.contains(pair.capsule))
        }
        // On a wider deck it follows the Zoom button.
        let wide = DeckLayoutA.frames(deck: CGSize(width: 700, height: 459.5), keyboardHidden: false)
        XCTAssertEqual(wide.zoomPair.capsule, CGRect(x: 492, y: 7, width: 88, height: 38))
    }

    // MARK: - Saved layout

    /// E01-REQ-03, -29: nothing saved, or a value this build doesn't know, gives layout A.
    func testSavedLayout() {
        XCTAssertEqual(DeckLayoutChoice.saved(nil), .a)
        XCTAssertEqual(DeckLayoutChoice.saved("a"), .a)
        XCTAssertEqual(DeckLayoutChoice.saved("c"), .c)
        XCTAssertEqual(DeckLayoutChoice.saved("z"), .a)
        XCTAssertEqual(DeckLayoutChoice.saved(""), .a)
        XCTAssertEqual(DeckLayoutChoice.allCases.map(\.title), ["A · Button row", "B · Side buttons", "C · Icons on trackpad"])
        XCTAssertEqual(DeckLayoutChoice.allCases.map(\.identifier), ["layout-a", "layout-b", "layout-c"])
        XCTAssertEqual(DeckLayoutChoice.allCases.filter(\.isAvailable), [.a])
    }
}
