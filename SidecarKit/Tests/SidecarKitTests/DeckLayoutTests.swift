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

    /// E01-REQ-12, -15, -16: esc and tab are keys, Keyboard and More act on lift, the rest are off.
    func testBehaviours() {
        XCTAssertEqual(DeckButton.escape.behaviour, .key(MacKey.escape))
        XCTAssertEqual(DeckButton.tab.behaviour, .key(MacKey.tab))
        XCTAssertEqual(DeckButton.keyboard.behaviour, .actsOnLift)
        XCTAssertEqual(DeckButton.more.behaviour, .actsOnLift)
        XCTAssertEqual(DeckButton.emoji.behaviour, DeckButton.emojiIsWired ? .actsOnLift : .off)
        for button in [DeckButton.apps, .microphone, .displays, .zoom, .extraKeys] {
            XCTAssertEqual(button.behaviour, .off, "\(button)")
        }
        XCTAssertEqual(DeckButton.allCases.filter { !$0.hasOnState }, [.escape, .tab, .emoji])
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
