import XCTest
@testable import SidecarKit

/// Layout A's, B's and C's rectangles against EXPERIENCE.md, "Sizes on the iPhone Duo".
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

    /// E01-REQ-12, -15, -16, E04-REQ-01, E06-REQ-01, E07-REQ-01: esc and tab are keys; Apps,
    /// Microphone, Keyboard, Displays, Zoom, Extra keys and More act on lift; no button is
    /// left that a later change wires.
    func testBehaviours() {
        XCTAssertEqual(DeckButton.escape.behaviour, .key(MacKey.escape))
        XCTAssertEqual(DeckButton.tab.behaviour, .key(MacKey.tab))
        for button in [DeckButton.apps, .microphone, .keyboard, .displays, .zoom, .extraKeys, .more] {
            XCTAssertEqual(button.behaviour, .actsOnLift, "\(button)")
        }
        XCTAssertEqual(DeckButton.emoji.behaviour, DeckButton.emojiIsWired ? .actsOnLift : .off)
        XCTAssertEqual(DeckButton.allCases.filter { $0.behaviour == .off }, DeckButton.emojiIsWired ? [] : [.emoji])
        XCTAssertTrue(DeckButton.apps.hasOnState, "Apps shows on while the launcher sheet is open")
        XCTAssertTrue(DeckButton.microphone.hasOnState, "Microphone shows on while the phone listens")
        XCTAssertEqual(DeckButton.microphone.label(), "Dictate")
        XCTAssertEqual(DeckButton.microphone.label(isOn: true), "Dictate", "the label is the same while listening")
        XCTAssertTrue(DeckButton.displays.hasOnState, "Displays shows on while its sheet is open")
        XCTAssertEqual(DeckButton.allCases.filter { !$0.hasOnState }, [.escape, .tab, .emoji])
    }

    /// E06-REQ-01, E07-REQ-01: Apps and Microphone are "off" just now while the Mac's picture
    /// is not showing, and only those two; while it is showing nothing is. An "off just now"
    /// button is off like one whose behaviour is off.
    func testAppsAndMicrophoneAreOffJustNowWhileNotStreaming() {
        XCTAssertEqual(DeckButton.offNow(isStreaming: false), [.apps, .microphone])
        XCTAssertEqual(DeckButton.offNow(isStreaming: true), [])
        let off = DeckButton.offNow(isStreaming: false)
        let unwired: [DeckButton] = DeckButton.emojiIsWired ? [] : [.emoji]
        XCTAssertEqual(DeckButton.allCases.filter { $0.isOff(offNow: off) }, [.apps, .microphone] + unwired)
        XCTAssertEqual(DeckButton.allCases.filter { $0.isOff(offNow: DeckButton.offNow(isStreaming: true)) }, unwired)
        XCTAssertEqual(DeckButton.allCases.filter { $0.isOff() }, unwired)
        XCTAssertEqual(DeckButton.apps.behaviour, .actsOnLift, "what Apps does when it is not off never changes")
        XCTAssertEqual(DeckButton.microphone.behaviour, .actsOnLift, "what Microphone does when it is not off never changes")
    }

    /// E07-REQ-21: only Microphone opens something when a finger stays on it, after half a
    /// second, iOS's own long-press time. It still acts on lift: a tap listens.
    func testOnlyMicrophoneOpensOnAHold() {
        XCTAssertEqual(DeckButton.holdDuration, 0.5)
        XCTAssertEqual(DeckButton.allCases.filter(\.opensOnHold), [.microphone])
        XCTAssertEqual(DeckButton.microphone.behaviour, .actsOnLift)
        // No button that opens on a hold is a key: a held key repeats instead.
        XCTAssertTrue(DeckButton.allCases.filter(\.opensOnHold).allSatisfy { $0.behaviour == .actsOnLift })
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
    /// no room for them shows none and gives no negative size.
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
            XCTAssertTrue(tiny.extraKeys.isEmpty)
            XCTAssertGreaterThanOrEqual(tiny.desktops.width, 0)
            XCTAssertGreaterThanOrEqual(tiny.desktops.height, 0)
        }
    }

    /// E01-REQ-19, PR #2 review of 250d7f4: the folded front screen is 466 pt wide, so with Laptop
    /// layout "On" and its 16-pt margins the deck is 434 pt wide. That leaves 14 pt for six keys,
    /// 2 pt each: Extra keys stays off there, and the deck is as with the keys closed.
    func testADeckWithNoRoomForTheSixKeysShowsNone() {
        let folded = CGSize(width: 434, height: 323)
        XCTAssertFalse(DeckLayoutA.hasRoomForExtraKeys(deckWidth: folded.width))
        for hidden in [false, true] {
            let open = DeckLayoutA.frames(deck: folded, keyboardHidden: hidden, extraKeysOpen: true)
            XCTAssertEqual(open.desktopSlot.width, 14)
            XCTAssertTrue(open.extraKeys.isEmpty, "keys 2 pt wide can be neither drawn nor touched")
            XCTAssertEqual(open, DeckLayoutA.frames(deck: folded, keyboardHidden: hidden, extraKeysOpen: false))
            XCTAssertEqual(open.desktops, open.desktopSlot, "the desktops stay in the row")
        }

        // The unfolded iPhone Duo and the 600-pt deck of the test above have room.
        XCTAssertTrue(DeckLayoutA.hasRoomForExtraKeys(deckWidth: duo.width))
        XCTAssertTrue(DeckLayoutA.hasRoomForExtraKeys(deckWidth: 600))
        // The edge: six places of 18 pt, half the designed 36, beside the row's 420 pt of buttons.
        XCTAssertTrue(DeckLayoutA.hasRoomForExtraKeys(deckWidth: 528))
        XCTAssertFalse(DeckLayoutA.hasRoomForExtraKeys(deckWidth: 527.5))
        XCTAssertEqual(DeckLayoutA.frames(deck: CGSize(width: 528, height: 459.5), keyboardHidden: false, extraKeysOpen: true)
            .extraKeys[.undo]?.width, 18)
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

    /// E05-REQ-02, -03: which button a touch on the pair means, by how far across it is: zoom
    /// out on the capsule's left half, zoom in on its right, neither left or right of the
    /// capsule. The same in layouts A, B and C, each with its own capsule.
    func testWhichHalfOfTheZoomPairATouchIsOn() {
        let pairs: [(name: String, pair: DeckLayoutA.ZoomPair, left: CGFloat)] = [
            ("A", DeckLayoutA.frames(deck: duo, keyboardHidden: false).zoomPair, 429),
            ("B", DeckLayoutB.frames(deck: duo, keyboardHidden: false).zoomPair, 501),
            ("C", DeckLayoutC.frames(deck: duo, keyboardHidden: false).zoomPair, 485),
            ("C, keys hidden", DeckLayoutC.frames(deck: duo, keyboardHidden: true).zoomPair, 485),
        ]
        for (name, pair, left) in pairs {
            XCTAssertEqual(pair.capsule.minX, left, name)
            // The left half: its first point, its middle and its last.
            for x in [left, left + 22, left + 43.99] {
                XCTAssertEqual(pair.button(at: x), .zoomOut, "\(name) at \(x)")
            }
            // The right half starts at the capsule's middle.
            for x in [left + 44, left + 66, left + 87.99] {
                XCTAssertEqual(pair.button(at: x), .zoomIn, "\(name) at \(x)")
            }
            // Left of the capsule and from its right edge on: neither.
            for x in [left - 0.01, left - 40, left + 88, left + 130] {
                XCTAssertNil(pair.button(at: x), "\(name) at \(x)")
            }
            // The middle of each half as drawn is that half.
            for button in ZoomButton.allCases {
                XCTAssertEqual(pair.buttons[button].flatMap { pair.button(at: $0.midX) }, button, "\(name) \(button)")
            }
        }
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
        XCTAssertEqual(DeckLayoutChoice.allCases.filter(\.isAvailable), [.a, .b, .c], "every layout can be picked")
    }

    /// E01-REQ-27, -29: the deck draws the saved layout, or A for a value this build does not know.
    func testShownLayout() {
        XCTAssertEqual(DeckLayoutChoice.shown("a"), .a)
        XCTAssertEqual(DeckLayoutChoice.shown("b"), .b)
        XCTAssertEqual(DeckLayoutChoice.shown("c"), .c)
        XCTAssertEqual(DeckLayoutChoice.shown(nil), .a)
        XCTAssertEqual(DeckLayoutChoice.shown("z"), .a)
        XCTAssertEqual(DeckLayoutChoice.shown(""), .a)
        for choice in DeckLayoutChoice.allCases where choice.isAvailable {
            XCTAssertEqual(DeckLayoutChoice.shown(choice.rawValue), choice)
        }
    }

    // MARK: - Layout B

    /// E01-REQ-06: no button row; the keyboard, 198 pt with rows of 45, above a bottom area of
    /// 247.5 pt: left column 44, gap 6, trackpad 537, gap 6, right column 44.
    func testLayoutBKeysShowing() throws {
        let frames = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(frames.keyboard, CGRect(x: 0, y: 6, width: 637, height: 198))
        XCTAssertEqual(frames.trackpad, CGRect(x: 50, y: 212, width: 537, height: 247.5))
        XCTAssertEqual(frames.trackpadArea, CGRect(x: 44, y: 212, width: 549, height: 247.5))
        XCTAssertNil(frames.clickButtons, "the small trackpad has no click buttons")
        XCTAssertEqual(frames.trackpad.maxY, duo.height)

        var bottom: CGFloat = -6
        for index in 0..<DeckLayoutA.keyboardRows {
            let row = DeckLayoutA.keyboardRow(index, height: DeckLayoutB.keyboardHeight)
            XCTAssertEqual(row.height, 45)
            XCTAssertEqual(row.y, bottom + 6)
            bottom = row.y + row.height
        }
        XCTAssertEqual(bottom, 198)

        // Nothing above the keyboard but the 6-pt gap: every button is below it.
        let keyboard = try XCTUnwrap(frames.keyboard)
        XCTAssertEqual(frames.buttons.count, DeckButton.allCases.count)
        for (button, frame) in frames.buttons {
            XCTAssertGreaterThanOrEqual(frame.minY, keyboard.maxY + 8, "\(button)")
        }
        // Left column x 0–44, right column x 593–637, the trackpad 6 pt from each.
        for button in DeckLayoutB.leftColumn {
            XCTAssertEqual(frames.buttons[button]?.minX, 0, "\(button)")
            XCTAssertEqual(frames.buttons[button]?.maxX, 44, "\(button)")
        }
        for button in DeckLayoutB.rightColumn {
            XCTAssertEqual(frames.buttons[button]?.minX, 593, "\(button)")
            XCTAssertEqual(frames.buttons[button]?.maxX, 637, "\(button)")
        }
        XCTAssertEqual(frames.trackpad.minX - 44, 6)
        XCTAssertEqual(593 - frames.trackpad.maxX, 6)
    }

    /// E01-REQ-06: five 44 × 40 buttons per column in the design's order, 11.875 pt apart.
    func testLayoutBColumns() {
        XCTAssertEqual(DeckLayoutB.leftColumn, [.escape, .tab, .apps, .microphone, .keyboard])
        XCTAssertEqual(DeckLayoutB.rightColumn, [.emoji, .displays, .zoom, .extraKeys, .more])
        XCTAssertEqual(Set(DeckLayoutB.leftColumn + DeckLayoutB.rightColumn), Set(DeckButton.allCases))

        let frames = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        let tops: [CGFloat] = [212, 263.875, 315.75, 367.625, 419.5]
        for (column, x) in [(DeckLayoutB.leftColumn, CGFloat(0)), (DeckLayoutB.rightColumn, CGFloat(593))] {
            for (index, button) in column.enumerated() {
                XCTAssertEqual(frames.buttons[button], CGRect(x: x, y: tops[index], width: 44, height: 40), "\(button)")
            }
        }
        XCTAssertEqual(frames.buttons[.keyboard]?.maxY, duo.height)
        XCTAssertEqual(frames.buttons[.more]?.maxY, duo.height)
    }

    /// E01-REQ-06: a button's touch area is its column's 44 pt wide and reaches half-way into
    /// the gap to its neighbour. esc and Emoji reach 6 pt up into the gap under the keyboard;
    /// Keyboard and More end at the deck's bottom.
    func testLayoutBTouchAreas() throws {
        let frames = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(frames.touchAreas.count, DeckButton.allCases.count)
        let half = 11.875 / 2
        for (column, x) in [(DeckLayoutB.leftColumn, CGFloat(0)), (DeckLayoutB.rightColumn, CGFloat(593))] {
            var bottom: CGFloat = 206
            for (index, button) in column.enumerated() {
                let key = try XCTUnwrap(frames.buttons[button]), area = try XCTUnwrap(frames.touchAreas[button])
                XCTAssertEqual(area.minX, x, "\(button)")
                XCTAssertEqual(area.width, 44, "\(button)")
                XCTAssertEqual(area.minY, bottom, "\(button): the areas of a column leave no strip between them")
                XCTAssertEqual(area.minY, index == 0 ? 206 : key.minY - half, "\(button)")
                XCTAssertEqual(area.maxY, index == 4 ? 459.5 : key.maxY + half, "\(button)")
                XCTAssertTrue(area.contains(key), "\(button)")
                bottom = area.maxY
            }
            XCTAssertEqual(bottom, duo.height)
        }
        // 44 × 51.9 for the middle three.
        for button in [DeckButton.tab, .apps, .microphone, .displays, .zoom, .extraKeys] {
            XCTAssertEqual(frames.touchAreas[button]?.height, 51.875, "\(button)")
        }
        XCTAssertEqual(frames.touchAreas[.escape], CGRect(x: 0, y: 206, width: 44, height: 51.9375))
        XCTAssertEqual(frames.touchAreas[.more], CGRect(x: 593, y: 413.5625, width: 44, height: 45.9375))
        // The areas do not move when the keys hide or the extra keys open.
        XCTAssertEqual(DeckLayoutB.frames(deck: duo, keyboardHidden: true).touchAreas, frames.touchAreas)
        XCTAssertEqual(DeckLayoutB.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true).touchAreas, frames.touchAreas)
    }

    /// E01-REQ-10: the big trackpad, 537 × 399.5, with Click and Right-click between the
    /// columns; every column button exactly where it was.
    func testLayoutBKeysHidden() throws {
        let frames = DeckLayoutB.frames(deck: duo, keyboardHidden: true)
        XCTAssertNil(frames.keyboard)
        XCTAssertEqual(frames.trackpad, CGRect(x: 50, y: 6, width: 537, height: 399.5))
        // The design says 537 × 400; the room left is half a point less.
        XCTAssertEqual(frames.trackpad.height, 400, accuracy: 1)
        let clicks = try XCTUnwrap(frames.clickButtons)
        XCTAssertEqual(clicks.left, CGRect(x: 50, y: 411.5, width: 265.5, height: 48))
        XCTAssertEqual(clicks.right, CGRect(x: 321.5, y: 411.5, width: 265.5, height: 48))
        XCTAssertEqual(clicks.left.minY, frames.trackpad.maxY + 6)
        XCTAssertEqual(clicks.left.maxY, duo.height)
        XCTAssertEqual(clicks.right.maxX, frames.trackpad.maxX)
        XCTAssertEqual(frames.trackpadArea, CGRect(x: 44, y: 6, width: 549, height: 453.5))
        XCTAssertEqual(frames.trackpadArea, frames.trackpad.union(clicks.left).union(clicks.right).insetBy(dx: -6, dy: 0))

        let showing = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(frames.buttons, showing.buttons, "a column button moved when the keys hid")
        XCTAssertEqual(frames.zoomPair, showing.zoomPair)
    }

    /// E01-REQ-06, -18: a bottom safe area over 16 pt makes the deck shorter. Only the trackpad
    /// gives way; the buttons beside it keep 44 × 40 and close up.
    func testLayoutBOnAShorterDeck() throws {
        let short = CGSize(width: 637, height: 459.5 - 18)
        let tall = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        let frames = DeckLayoutB.frames(deck: short, keyboardHidden: false)
        XCTAssertEqual(frames.keyboard, tall.keyboard)
        XCTAssertEqual(frames.trackpad, CGRect(x: 50, y: 212, width: 537, height: 229.5))
        for (column, x) in [(DeckLayoutB.leftColumn, CGFloat(0)), (DeckLayoutB.rightColumn, CGFloat(593))] {
            for (index, button) in column.enumerated() {
                XCTAssertEqual(frames.buttons[button],
                               CGRect(x: x, y: 212 + (40 + 7.375) * CGFloat(index), width: 44, height: 40), "\(button)")
            }
        }
        XCTAssertEqual(frames.buttons[.keyboard]?.maxY, short.height)
        XCTAssertEqual(frames.touchAreas[.tab]?.height, 47.375)
        XCTAssertEqual(frames.desktops, CGRect(x: 58, y: 220, width: 521, height: 26))

        let hidden = DeckLayoutB.frames(deck: short, keyboardHidden: true)
        XCTAssertEqual(hidden.trackpad, CGRect(x: 50, y: 6, width: 537, height: 381.5))
        XCTAssertEqual(hidden.clickButtons?.left.height, 48)
        XCTAssertEqual(hidden.clickButtons?.left.maxY, short.height)
        XCTAssertEqual(hidden.buttons, frames.buttons)
    }

    /// E01-REQ-06: under 200 pt of room the buttons share it evenly with no gaps, and too little
    /// room never gives a negative size.
    func testLayoutBOnADeckTooSmallForItsParts() {
        let cramped = DeckLayoutB.frames(deck: CGSize(width: 637, height: 212 + 150), keyboardHidden: false)
        for column in [DeckLayoutB.leftColumn, DeckLayoutB.rightColumn] {
            for (index, button) in column.enumerated() {
                XCTAssertEqual(cramped.buttons[button]?.minY, 212 + 30 * CGFloat(index), "\(button)")
                XCTAssertEqual(cramped.buttons[button]?.height, 30, "\(button)")
            }
        }
        XCTAssertEqual(cramped.buttons[.more]?.maxY, 362)

        for hidden in [false, true] {
            for extraKeysOpen in [false, true] {
                let frames = DeckLayoutB.frames(deck: CGSize(width: 300, height: 100), keyboardHidden: hidden,
                                                extraKeysOpen: extraKeysOpen)
                var rects = [frames.trackpad, frames.trackpadArea, frames.zoomPair.capsule]
                rects += frames.buttons.values
                rects += frames.touchAreas.values
                rects += frames.extraKeys.values
                rects += frames.extraKeyTouchAreas.values
                rects += [frames.keyboard, frames.desktops, frames.clickButtons?.left, frames.clickButtons?.right].compactMap { $0 }
                for rect in rects {
                    // `CGRect.width` hides a negative size, so the stored size is what is checked.
                    XCTAssertGreaterThanOrEqual(rect.size.width, 0, "\(rect)")
                    XCTAssertGreaterThanOrEqual(rect.size.height, 0, "\(rect)")
                }
                XCTAssertTrue(frames.buttons.values.allSatisfy { $0.height == 0 }, "no room for the columns")
                XCTAssertNil(frames.target(at: CGPoint(x: 20, y: 209), zoomPairOpen: false),
                             "a button with no room still takes touches")
            }
        }
        // No width at all.
        let none = DeckLayoutB.frames(deck: .zero, keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(none.trackpad.size.width, 0)
        XCTAssertTrue(none.extraKeys.values.allSatisfy { $0.size.width == 0 })
    }

    /// E01-REQ-18: the desktops' empty room at the top of the trackpad, 8 pt down, centred,
    /// 521 pt wide; on a narrower trackpad, the trackpad's width less 16.
    func testLayoutBDesktopSpace() throws {
        let showing = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(showing.desktops, CGRect(x: 58, y: 220, width: 521, height: 26))
        XCTAssertEqual(showing.desktops?.midX, showing.trackpad.midX)
        XCTAssertTrue(showing.extraKeys.isEmpty)
        XCTAssertTrue(showing.extraKeyTouchAreas.isEmpty)
        let hidden = DeckLayoutB.frames(deck: duo, keyboardHidden: true)
        XCTAssertEqual(hidden.desktops, CGRect(x: 58, y: 14, width: 521, height: 26))

        let narrow = DeckLayoutB.frames(deck: CGSize(width: 500, height: 459.5), keyboardHidden: false)
        XCTAssertEqual(narrow.trackpad, CGRect(x: 50, y: 212, width: 400, height: 247.5))
        XCTAssertEqual(narrow.desktops, CGRect(x: 58, y: 220, width: 384, height: 26))
        XCTAssertEqual(narrow.buttons[.more]?.minX, 456)
    }

    /// E01-REQ-19, -20: six 44 × 36 keys at x 171.5 + 50·n, 8 pt below the trackpad's top, in
    /// place of the desktops' room; each takes touches in 50 × 44.
    func testLayoutBExtraKeys() throws {
        let closed = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(DeckLayoutB.frames(deck: duo, keyboardHidden: false, extraKeysOpen: false), closed)
        for (hidden, top) in [(false, CGFloat(212)), (true, CGFloat(6))] {
            let open = DeckLayoutB.frames(deck: duo, keyboardHidden: hidden, extraKeysOpen: true)
            XCTAssertNil(open.desktops, "the six keys take the desktops' room")
            XCTAssertEqual(open.extraKeys.count, 6)
            for (index, key) in ExtraKey.allCases.enumerated() {
                let n = CGFloat(index)
                XCTAssertEqual(open.extraKeys[key], CGRect(x: 171.5 + 50 * n, y: top + 8, width: 44, height: 36), "\(key)")
                XCTAssertEqual(open.extraKeyTouchAreas[key], CGRect(x: 168.5 + 50 * n, y: top + 4, width: 50, height: 44), "\(key)")
                XCTAssertTrue(open.trackpad.contains(try XCTUnwrap(open.extraKeyTouchAreas[key])), "\(key)")
            }
            // Centred on the trackpad, inside the room the desktops had.
            XCTAssertEqual(try XCTUnwrap(open.extraKeys[.undo]).minX - open.trackpad.minX,
                           open.trackpad.maxX - (try XCTUnwrap(open.extraKeys[.volumeUp])).maxX)
            // Nothing else moves.
            let same = DeckLayoutB.frames(deck: duo, keyboardHidden: hidden)
            XCTAssertEqual(open.buttons, same.buttons)
            XCTAssertEqual(open.trackpad, same.trackpad)
            XCTAssertEqual(open.keyboard, same.keyboard)
            XCTAssertEqual(open.zoomPair, same.zoomPair)
        }

        // A room under 300 pt shrinks the six places evenly: 240 pt gives six of 40.
        let narrow = DeckLayoutB.frames(deck: CGSize(width: 356, height: 459.5), keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(narrow.trackpad.width, 256)
        for (index, key) in ExtraKey.allCases.enumerated() {
            let n = CGFloat(index)
            XCTAssertEqual(narrow.extraKeyTouchAreas[key], CGRect(x: 58 + 40 * n, y: 216, width: 40, height: 44), "\(key)")
            XCTAssertEqual(narrow.extraKeys[key], CGRect(x: 61 + 40 * n, y: 220, width: 34, height: 36), "\(key)")
        }
    }

    /// E01-REQ-23: an 88 × 38-pt capsule at (501, 316.75): its right edge 4 pt left of the
    /// magnifier, centred on it, over the trackpad's right edge; the same with the keys hidden.
    func testLayoutBZoomPair() throws {
        for hidden in [false, true] {
            let frames = DeckLayoutB.frames(deck: duo, keyboardHidden: hidden)
            let pair = frames.zoomPair, zoom = try XCTUnwrap(frames.buttons[.zoom])
            XCTAssertEqual(pair.capsule, CGRect(x: 501, y: 316.75, width: 88, height: 38))
            XCTAssertEqual(pair.capsule.maxX, zoom.minX - 4)
            XCTAssertEqual(pair.capsule.midY, zoom.midY)
            XCTAssertEqual(pair.buttons[.zoomOut], CGRect(x: 501, y: 316.75, width: 44, height: 38))
            XCTAssertEqual(pair.buttons[.zoomIn], CGRect(x: 545, y: 316.75, width: 44, height: 38))
            // Over the trackpad's right edge: it starts on the trackpad and ends past it.
            XCTAssertLessThan(pair.capsule.minX, frames.trackpad.maxX)
            XCTAssertGreaterThan(pair.capsule.maxX, frames.trackpad.maxX)
        }
        // On a shorter deck it follows the Zoom button.
        let short = DeckLayoutB.frames(deck: CGSize(width: 637, height: 441.5), keyboardHidden: false)
        XCTAssertEqual(short.zoomPair.capsule, CGRect(x: 501, y: 307.75, width: 88, height: 38))
    }

    /// What a touch is on (E01-REQ-06 touch areas, -18, -19, -23, -24). Nothing means the touch
    /// is left to the trackpad or the keyboard beneath.
    func testLayoutBTouchTargets() throws {
        let closed = DeckLayoutB.frames(deck: duo, keyboardHidden: false)
        let esc = try XCTUnwrap(closed.buttons[.escape])
        // On esc's key, and in the gap 5 pt above and 5 pt below it.
        XCTAssertEqual(closed.target(at: CGPoint(x: esc.midX, y: esc.midY), zoomPairOpen: false), .button(.escape))
        XCTAssertEqual(closed.target(at: CGPoint(x: esc.midX, y: esc.minY - 5), zoomPairOpen: false), .button(.escape))
        XCTAssertEqual(closed.target(at: CGPoint(x: esc.midX, y: esc.maxY + 5), zoomPairOpen: false), .button(.escape))
        // Past the half-way line the gap is tab's; above the 6-pt reach it is the keyboard's.
        XCTAssertEqual(closed.target(at: CGPoint(x: esc.midX, y: esc.maxY + 7), zoomPairOpen: false), .button(.tab))
        XCTAssertNil(closed.target(at: CGPoint(x: esc.midX, y: esc.minY - 7), zoomPairOpen: false))
        // Every button is found on its own key, and at the deck's last point for the bottom two.
        for button in DeckButton.allCases {
            let key = try XCTUnwrap(closed.buttons[button])
            XCTAssertEqual(closed.target(at: CGPoint(x: key.midX, y: key.midY), zoomPairOpen: false), .button(button))
        }
        XCTAssertEqual(closed.target(at: CGPoint(x: 10, y: 459), zoomPairOpen: false), .button(.keyboard))
        XCTAssertEqual(closed.target(at: CGPoint(x: 630, y: 459), zoomPairOpen: false), .button(.more))
        // The 6-pt gaps beside the trackpad, the trackpad and the keys belong to no button.
        XCTAssertNil(closed.target(at: CGPoint(x: 47, y: 300), zoomPairOpen: false))
        XCTAssertNil(closed.target(at: CGPoint(x: 590, y: 300), zoomPairOpen: false))
        XCTAssertNil(closed.target(at: CGPoint(x: 318, y: 380), zoomPairOpen: false))
        XCTAssertNil(closed.target(at: CGPoint(x: 318, y: 100), zoomPairOpen: false))
        XCTAssertNil(closed.target(at: CGPoint(x: 20, y: 100), zoomPairOpen: false))

        // The middle of the empty desktops' room is the trackpad's; with the six keys showing
        // the same point is a key.
        let room = try XCTUnwrap(closed.desktops)
        let middle = CGPoint(x: room.midX - 10, y: room.midY)
        XCTAssertNil(closed.target(at: CGPoint(x: room.midX, y: room.midY), zoomPairOpen: false))
        XCTAssertNil(closed.target(at: middle, zoomPairOpen: false))
        let open = DeckLayoutB.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(open.target(at: middle, zoomPairOpen: false), .extraKey(.copy))
        for key in ExtraKey.allCases {
            let drawn = try XCTUnwrap(open.extraKeys[key])
            XCTAssertEqual(open.target(at: CGPoint(x: drawn.midX, y: drawn.midY), zoomPairOpen: false), .extraKey(key))
            // 3 pt left of the key and 3 pt above it are still its own.
            XCTAssertEqual(open.target(at: CGPoint(x: drawn.minX - 2, y: drawn.minY - 3), zoomPairOpen: false), .extraKey(key))
        }
        // Beside and below the six keys the trackpad is still the trackpad.
        XCTAssertNil(open.target(at: CGPoint(x: 100, y: 240), zoomPairOpen: false))
        XCTAssertNil(open.target(at: CGPoint(x: 318, y: 262), zoomPairOpen: false))
        // With the keys hidden the six are at the big trackpad's top, and their old place is not.
        let hidden = DeckLayoutB.frames(deck: duo, keyboardHidden: true, extraKeysOpen: true)
        XCTAssertEqual(hidden.target(at: CGPoint(x: middle.x, y: 32), zoomPairOpen: false), .extraKey(.copy))
        XCTAssertNil(hidden.target(at: middle, zoomPairOpen: false))

        // A point on the open pair is the pair's; once it is closed the same point is nobody's.
        let pair = closed.zoomPair.capsule
        for point in [CGPoint(x: pair.midX, y: pair.midY), CGPoint(x: pair.minX + 1, y: pair.minY + 1),
                      CGPoint(x: pair.maxX - 1, y: pair.maxY - 1)] {
            XCTAssertEqual(closed.target(at: point, zoomPairOpen: true), .zoomPair)
            XCTAssertNil(closed.target(at: point, zoomPairOpen: false))
        }
        // The open pair takes nothing outside its capsule: the trackpad left of it and above
        // it, and the Zoom button itself.
        XCTAssertNil(closed.target(at: CGPoint(x: pair.minX - 5, y: pair.midY), zoomPairOpen: true))
        XCTAssertNil(closed.target(at: CGPoint(x: pair.midX, y: pair.minY - 5), zoomPairOpen: true))
        let zoom = try XCTUnwrap(closed.buttons[.zoom])
        XCTAssertEqual(closed.target(at: CGPoint(x: zoom.midX, y: zoom.midY), zoomPairOpen: true), .button(.zoom))
    }

    // MARK: - Layout C

    /// E01-REQ-07: no button row and nothing beside the trackpad. The keyboard, 202 pt tall with
    /// rows of 46, above a trackpad 625 pt wide that reaches the deck's bottom.
    func testLayoutCKeysShowing() {
        let frames = DeckLayoutC.frames(deck: duo, keyboardHidden: false)
        // Gap 6, keyboard 202, gap 8, trackpad 243.5.
        XCTAssertEqual(frames.keyboard, CGRect(x: 0, y: 6, width: 637, height: 202))
        XCTAssertEqual(frames.trackpad, CGRect(x: 6, y: 216, width: 625, height: 243.5))
        XCTAssertEqual(frames.trackpadArea, CGRect(x: 0, y: 216, width: 637, height: 243.5))
        XCTAssertEqual(frames.trackpad.maxY, duo.height)
        XCTAssertNil(frames.clickButtons, "the small trackpad has no click buttons")
        // The trackpad is as wide as layout A's, 6 pt in from each side of the deck.
        XCTAssertEqual(frames.trackpad.minX, DeckLayoutA.frames(deck: duo, keyboardHidden: false).trackpad.minX)
        XCTAssertEqual(frames.trackpad.width, DeckLayoutA.frames(deck: duo, keyboardHidden: false).trackpad.width)

        var bottom: CGFloat = -6
        for index in 0..<DeckLayoutA.keyboardRows {
            let row = DeckLayoutA.keyboardRow(index, height: DeckLayoutC.keyboardHeight)
            XCTAssertEqual(row.height, 46)
            XCTAssertEqual(row.y, bottom + 6)
            bottom = row.y + row.height
        }
        XCTAssertEqual(bottom, 202)
    }

    /// E01-REQ-07: ten 44 × 44 touch areas on the trackpad, five 12 pt in from its left edge and
    /// five 12 pt in from its right, evenly spaced, in layout B's order; a 23 × 23 picture in
    /// the middle of each.
    func testLayoutCIcons() throws {
        XCTAssertEqual(DeckLayoutC.leftIcons, [.escape, .tab, .apps, .microphone, .keyboard])
        XCTAssertEqual(DeckLayoutC.rightIcons, [.emoji, .displays, .zoom, .extraKeys, .more])
        XCTAssertEqual(DeckLayoutC.leftIcons, DeckLayoutB.leftColumn, "the same order as layout B")
        XCTAssertEqual(DeckLayoutC.rightIcons, DeckLayoutB.rightColumn, "the same order as layout B")
        XCTAssertEqual(Set(DeckLayoutC.leftIcons + DeckLayoutC.rightIcons), Set(DeckButton.allCases))

        let frames = DeckLayoutC.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(frames.touchAreas.count, 10)
        XCTAssertEqual(frames.buttons.count, 10)
        let tops: [CGFloat] = [224.75, 270.25, 315.75, 361.25, 406.75]
        for (column, x) in [(DeckLayoutC.leftIcons, CGFloat(18)), (DeckLayoutC.rightIcons, CGFloat(575))] {
            for (index, button) in column.enumerated() {
                let area = try XCTUnwrap(frames.touchAreas[button]), picture = try XCTUnwrap(frames.buttons[button])
                XCTAssertEqual(area, CGRect(x: x, y: tops[index], width: 44, height: 44), "\(button)")
                XCTAssertEqual(picture, CGRect(x: x + 10.5, y: tops[index] + 10.5, width: 23, height: 23), "\(button)")
                XCTAssertEqual(picture.midX, area.midX, "\(button)")
                XCTAssertEqual(picture.midY, area.midY, "\(button)")
                XCTAssertTrue(frames.trackpad.contains(area), "\(button) is not on the trackpad")
            }
        }
        // 12 pt from the trackpad's edge to the touch area, on both sides.
        XCTAssertEqual(try XCTUnwrap(frames.touchAreas[.escape]).minX - frames.trackpad.minX, 12)
        XCTAssertEqual(frames.trackpad.maxX - (try XCTUnwrap(frames.touchAreas[.emoji])).maxX, 12)
        // Evenly spaced: 8 pt of the trackpad free above and below, five bands of 45.5 between.
        XCTAssertEqual(try XCTUnwrap(frames.touchAreas[.escape]).minY - frames.trackpad.minY, 8.75)
        XCTAssertEqual(frames.trackpad.maxY - (try XCTUnwrap(frames.touchAreas[.keyboard])).maxY, 8.75)
        // The extra keys opening moves no icon.
        let open = DeckLayoutC.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(open.touchAreas, frames.touchAreas)
        XCTAssertEqual(open.buttons, frames.buttons)
    }

    /// E01-REQ-10: the big trackpad, 625 × 399.5, with Click and Right-click below it, and the
    /// icons spread over its height.
    func testLayoutCKeysHidden() throws {
        let frames = DeckLayoutC.frames(deck: duo, keyboardHidden: true)
        XCTAssertNil(frames.keyboard)
        XCTAssertEqual(frames.trackpad, CGRect(x: 6, y: 6, width: 625, height: 399.5))
        // The design says 625 × 400; the room left is half a point less.
        XCTAssertEqual(frames.trackpad.height, 400, accuracy: 1)
        let clicks = try XCTUnwrap(frames.clickButtons)
        XCTAssertEqual(clicks.left, CGRect(x: 6, y: 411.5, width: 309.5, height: 48))
        XCTAssertEqual(clicks.right, CGRect(x: 321.5, y: 411.5, width: 309.5, height: 48))
        XCTAssertEqual(clicks.left.minY, frames.trackpad.maxY + 6)
        XCTAssertEqual(clicks.left.maxY, duo.height)
        XCTAssertEqual(clicks.right.maxX, frames.trackpad.maxX)
        XCTAssertEqual(frames.trackpadArea, CGRect(x: 0, y: 6, width: 637, height: 453.5))
        XCTAssertEqual(frames.trackpadArea, frames.trackpad.union(clicks.left).union(clicks.right).insetBy(dx: -6, dy: 0))
        // The same trackpad and click buttons the trackpad view draws for layout A's sums.
        XCTAssertEqual(clicks.left.width, (637 - 6 * 3) / 2)

        let tops: [CGFloat] = [30.35, 107.05, 183.75, 260.45, 337.15]
        for (column, x) in [(DeckLayoutC.leftIcons, CGFloat(18)), (DeckLayoutC.rightIcons, CGFloat(575))] {
            for (index, button) in column.enumerated() {
                let area = try XCTUnwrap(frames.touchAreas[button]), picture = try XCTUnwrap(frames.buttons[button])
                XCTAssertEqual(area.minX, x, "\(button)")
                XCTAssertEqual(area.minY, tops[index], accuracy: 0.001, "\(button)")
                XCTAssertEqual(area.size, CGSize(width: 44, height: 44), "\(button)")
                XCTAssertEqual(picture.size, CGSize(width: 23, height: 23), "\(button)")
                XCTAssertEqual(picture.midX, area.midX, accuracy: 0.001, "\(button)")
                XCTAssertEqual(picture.midY, area.midY, accuracy: 0.001, "\(button)")
                XCTAssertTrue(frames.trackpad.contains(area), "\(button) is not on the big trackpad")
            }
        }
    }

    /// E01-REQ-07, -18: a bottom safe area over 16 pt makes the deck shorter. Only the trackpad
    /// gives way: the keyboard is unchanged and the touch areas stay 44 × 44, closer together.
    func testLayoutCOnAShorterDeck() throws {
        let short = CGSize(width: 637, height: 441.5)
        let tall = DeckLayoutC.frames(deck: duo, keyboardHidden: false)
        let frames = DeckLayoutC.frames(deck: short, keyboardHidden: false)
        XCTAssertEqual(frames.keyboard, tall.keyboard)
        XCTAssertEqual(frames.trackpad, CGRect(x: 6, y: 216, width: 625, height: 225.5))
        for (column, x) in [(DeckLayoutC.leftIcons, CGFloat(18)), (DeckLayoutC.rightIcons, CGFloat(575))] {
            for (index, button) in column.enumerated() {
                XCTAssertEqual(frames.touchAreas[button],
                               CGRect(x: x, y: 218.75 + 44 * CGFloat(index), width: 44, height: 44), "\(button)")
                XCTAssertEqual(frames.buttons[button]?.size, CGSize(width: 23, height: 23), "\(button)")
            }
        }
        XCTAssertEqual(frames.desktops, CGRect(x: 62, y: 224, width: 513, height: 26))
        // The Zoom pair follows the magnifier.
        XCTAssertEqual(frames.zoomPair.capsule, CGRect(x: 485, y: 309.75, width: 88, height: 38))

        let hidden = DeckLayoutC.frames(deck: short, keyboardHidden: true)
        XCTAssertEqual(hidden.trackpad, CGRect(x: 6, y: 6, width: 625, height: 381.5))
        XCTAssertEqual(hidden.clickButtons?.left.height, 48)
        XCTAssertEqual(hidden.clickButtons?.left.maxY, short.height)
    }

    /// E01-REQ-07: on a trackpad under 220 pt tall the five touch areas of a column share its
    /// height evenly, and too little room never gives a negative size.
    func testLayoutCOnADeckTooSmallForItsParts() throws {
        // A 150-pt trackpad: five areas of 30, with no strip above, below or between them.
        let cramped = DeckLayoutC.frames(deck: CGSize(width: 637, height: 216 + 150), keyboardHidden: false)
        XCTAssertEqual(cramped.trackpad.height, 150)
        for column in [DeckLayoutC.leftIcons, DeckLayoutC.rightIcons] {
            for (index, button) in column.enumerated() {
                let area = try XCTUnwrap(cramped.touchAreas[button])
                XCTAssertEqual(area.minY, 216 + 30 * CGFloat(index), "\(button)")
                XCTAssertEqual(area.size, CGSize(width: 44, height: 30), "\(button)")
                XCTAssertEqual(cramped.buttons[button]?.size, CGSize(width: 23, height: 23), "\(button)")
            }
        }
        XCTAssertEqual(cramped.touchAreas[.more]?.maxY, 366)
        // Exactly 220 pt: the areas are 44 again and touch.
        let exact = DeckLayoutC.frames(deck: CGSize(width: 637, height: 216 + 220), keyboardHidden: false)
        XCTAssertEqual(exact.touchAreas[.escape], CGRect(x: 18, y: 216, width: 44, height: 44))
        XCTAssertEqual(exact.touchAreas[.keyboard], CGRect(x: 18, y: 392, width: 44, height: 44))
        // Between 220 and 236 pt the free strips shrink first and the areas stay 44.
        let tight = DeckLayoutC.frames(deck: CGSize(width: 637, height: 216 + 230), keyboardHidden: false)
        XCTAssertEqual(tight.touchAreas[.escape], CGRect(x: 18, y: 221, width: 44, height: 44))
        XCTAssertEqual(tight.touchAreas[.tab], CGRect(x: 18, y: 265, width: 44, height: 44))

        for hidden in [false, true] {
            for extraKeysOpen in [false, true] {
                let frames = DeckLayoutC.frames(deck: CGSize(width: 300, height: 100), keyboardHidden: hidden,
                                                extraKeysOpen: extraKeysOpen)
                var rects = [frames.trackpad, frames.trackpadArea, frames.zoomPair.capsule]
                rects += frames.buttons.values
                rects += frames.touchAreas.values
                rects += frames.extraKeys.values
                rects += frames.extraKeyTouchAreas.values
                rects += [frames.keyboard, frames.desktops, frames.clickButtons?.left, frames.clickButtons?.right].compactMap { $0 }
                for rect in rects {
                    // `CGRect.width` hides a negative size, so the stored size is what is checked.
                    XCTAssertGreaterThanOrEqual(rect.size.width, 0, "\(rect)")
                    XCTAssertGreaterThanOrEqual(rect.size.height, 0, "\(rect)")
                }
                if !hidden {
                    XCTAssertTrue(frames.touchAreas.values.allSatisfy { $0.height == 0 }, "no room for the icons")
                    XCTAssertNil(frames.target(at: CGPoint(x: 30, y: 216), zoomPairOpen: false),
                                 "an icon with no room still takes touches")
                }
            }
        }
        // No width at all.
        let none = DeckLayoutC.frames(deck: .zero, keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(none.trackpad.size.width, 0)
        XCTAssertTrue(none.touchAreas.values.allSatisfy { $0.size.width == 0 })
        XCTAssertTrue(none.extraKeys.values.allSatisfy { $0.size.width == 0 })
    }

    /// E01-REQ-18: the desktops' empty room at the top of the trackpad, 8 pt down, centred
    /// between the two columns of icons, 513 pt wide; on a narrower trackpad, its width less 112.
    func testLayoutCDesktopSpace() throws {
        let showing = DeckLayoutC.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(showing.desktops, CGRect(x: 62, y: 224, width: 513, height: 26))
        XCTAssertEqual(showing.desktops?.midX, showing.trackpad.midX)
        // Exactly the space between the columns: it starts where esc's touch area ends and ends
        // where Emoji's starts.
        XCTAssertEqual(showing.desktops?.minX, showing.touchAreas[.escape]?.maxX)
        XCTAssertEqual(showing.desktops?.maxX, showing.touchAreas[.emoji]?.minX)
        XCTAssertTrue(showing.extraKeys.isEmpty)
        XCTAssertTrue(showing.extraKeyTouchAreas.isEmpty)
        let hidden = DeckLayoutC.frames(deck: duo, keyboardHidden: true)
        XCTAssertEqual(hidden.desktops, CGRect(x: 62, y: 14, width: 513, height: 26))

        let narrow = DeckLayoutC.frames(deck: CGSize(width: 500, height: 459.5), keyboardHidden: false)
        XCTAssertEqual(narrow.trackpad, CGRect(x: 6, y: 216, width: 488, height: 243.5))
        XCTAssertEqual(narrow.desktops, CGRect(x: 62, y: 224, width: 376, height: 26))
        XCTAssertEqual(narrow.touchAreas[.more]?.minX, 438)
    }

    /// E01-REQ-19: six 44 × 36 keys at x 171.5 + 50·n, 8 pt below the trackpad's top, in place
    /// of the desktops' room; each takes touches in 50 × 44. The same places as in layout B.
    func testLayoutCExtraKeys() throws {
        let closed = DeckLayoutC.frames(deck: duo, keyboardHidden: false)
        XCTAssertEqual(DeckLayoutC.frames(deck: duo, keyboardHidden: false, extraKeysOpen: false), closed)
        for (hidden, top) in [(false, CGFloat(216)), (true, CGFloat(6))] {
            let open = DeckLayoutC.frames(deck: duo, keyboardHidden: hidden, extraKeysOpen: true)
            XCTAssertNil(open.desktops, "the six keys take the desktops' room")
            XCTAssertEqual(open.extraKeys.count, 6)
            for (index, key) in ExtraKey.allCases.enumerated() {
                let n = CGFloat(index)
                XCTAssertEqual(open.extraKeys[key], CGRect(x: 171.5 + 50 * n, y: top + 8, width: 44, height: 36), "\(key)")
                XCTAssertEqual(open.extraKeyTouchAreas[key], CGRect(x: 168.5 + 50 * n, y: top + 4, width: 50, height: 44), "\(key)")
                XCTAssertTrue(open.trackpad.contains(try XCTUnwrap(open.extraKeyTouchAreas[key])), "\(key)")
                // No extra key's touch area reaches an icon's.
                for area in open.touchAreas.values {
                    XCTAssertFalse(area.intersects(try XCTUnwrap(open.extraKeyTouchAreas[key])), "\(key)")
                }
            }
            XCTAssertEqual(try XCTUnwrap(open.extraKeys[.undo]).minX - open.trackpad.minX,
                           open.trackpad.maxX - (try XCTUnwrap(open.extraKeys[.volumeUp])).maxX)
            // Nothing else moves.
            let same = DeckLayoutC.frames(deck: duo, keyboardHidden: hidden)
            XCTAssertEqual(open.buttons, same.buttons)
            XCTAssertEqual(open.touchAreas, same.touchAreas)
            XCTAssertEqual(open.trackpad, same.trackpad)
            XCTAssertEqual(open.keyboard, same.keyboard)
            XCTAssertEqual(open.zoomPair, same.zoomPair)
        }
        // The same x as on layout B's trackpad.
        let b = DeckLayoutB.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true)
        let c = DeckLayoutC.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true)
        for key in ExtraKey.allCases {
            XCTAssertEqual(c.extraKeys[key]?.minX, b.extraKeys[key]?.minX, "\(key)")
        }

        // A room under 300 pt shrinks the six places evenly: 240 pt gives six of 40.
        let narrow = DeckLayoutC.frames(deck: CGSize(width: 364, height: 459.5), keyboardHidden: false, extraKeysOpen: true)
        XCTAssertEqual(narrow.trackpad.width, 352)
        for (index, key) in ExtraKey.allCases.enumerated() {
            let n = CGFloat(index)
            XCTAssertEqual(narrow.extraKeyTouchAreas[key], CGRect(x: 62 + 40 * n, y: 220, width: 40, height: 44), "\(key)")
            XCTAssertEqual(narrow.extraKeys[key], CGRect(x: 65 + 40 * n, y: 224, width: 34, height: 36), "\(key)")
        }
    }

    /// E01-REQ-23: an 88 × 38-pt capsule at (485, 318.75): its right edge 2 pt left of the
    /// magnifier's touch area, centred on it, over the trackpad. With the keys hidden the same
    /// rule from the icon's new place.
    func testLayoutCZoomPair() throws {
        let frames = DeckLayoutC.frames(deck: duo, keyboardHidden: false)
        let pair = frames.zoomPair, zoom = try XCTUnwrap(frames.touchAreas[.zoom])
        XCTAssertEqual(pair.capsule, CGRect(x: 485, y: 318.75, width: 88, height: 38))
        XCTAssertEqual(pair.capsule.maxX, zoom.minX - 2)
        XCTAssertEqual(pair.capsule.midY, zoom.midY)
        XCTAssertEqual(pair.buttons[.zoomOut], CGRect(x: 485, y: 318.75, width: 44, height: 38))
        XCTAssertEqual(pair.buttons[.zoomIn], CGRect(x: 529, y: 318.75, width: 44, height: 38))
        XCTAssertTrue(frames.trackpad.contains(pair.capsule), "the pair is not over the trackpad")
        // It covers no icon's touch area.
        for area in frames.touchAreas.values {
            XCTAssertFalse(area.intersects(pair.capsule))
        }

        let hidden = DeckLayoutC.frames(deck: duo, keyboardHidden: true)
        let zoomHidden = try XCTUnwrap(hidden.touchAreas[.zoom])
        XCTAssertEqual(zoomHidden.minY, 183.75, accuracy: 0.001)
        XCTAssertEqual(hidden.zoomPair.capsule.minX, 485)
        XCTAssertEqual(hidden.zoomPair.capsule.minY, 186.75, accuracy: 0.001)
        XCTAssertEqual(hidden.zoomPair.capsule.size, CGSize(width: 88, height: 38))
        XCTAssertEqual(hidden.zoomPair.capsule.maxX, zoomHidden.minX - 2)
        XCTAssertEqual(hidden.zoomPair.capsule.midY, zoomHidden.midY, accuracy: 0.001)
        XCTAssertTrue(hidden.trackpad.contains(hidden.zoomPair.capsule))
    }
}
