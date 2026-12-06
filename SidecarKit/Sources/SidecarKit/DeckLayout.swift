import CoreGraphics
import Foundation

/// The round buttons and the esc and tab keys of the laptop deck, in layout A's order.
/// Sizes, labels and identifiers come from the deck's design (EXPERIENCE.md, "Sizes on the
/// iPhone Duo" and "Accessibility Floor").
public enum DeckButton: String, CaseIterable, Sendable {
    case apps, microphone, keyboard, escape, tab, emoji, displays, zoom, extraKeys, more

    public enum Behaviour: Equatable, Sendable {
        /// Acts like a key: down when the finger touches, repeating while it stays, up on lift.
        case key(UInt16)
        /// Acts when the finger lifts; sliding off first cancels.
        case actsOnLift
        /// Drawn faint and ignores touches, until a later change wires it.
        case off
    }

    /// The one switch for the Emoji fallback: false draws the button "off".
    /// UNVERIFIED on the real Mac in this build: the device check that proves ⌃⌘Space opens the
    /// emoji picker has not passed yet.
    public static let emojiIsWired = true

    /// The identifier the simulator and device checks find the button by.
    public var identifier: String {
        switch self {
        case .apps: "deck-apps"
        case .microphone: "deck-mic"
        case .keyboard: "deck-keyboard"
        case .escape: "key-esc"
        case .tab: "key-⇥"
        case .emoji: "deck-emoji"
        case .displays: "deck-displays"
        case .zoom: "deck-zoom"
        case .extraKeys: "deck-extra"
        case .more: "deck-more"
        }
    }

    /// What VoiceOver reads. Only the Keyboard button's label depends on whether it is on.
    public func label(isOn: Bool = false) -> String {
        switch self {
        case .apps: "Apps"
        case .microphone: "Dictate"
        case .keyboard: isOn ? "Show keyboard" : "Hide keyboard"
        case .escape: "Escape"
        case .tab: "Tab"
        case .emoji: "Emoji"
        case .displays: "Displays"
        case .zoom: "Zoom"
        case .extraKeys: "Extra keys"
        case .more: "More"
        }
    }

    /// Width of the button's place in layout A's row, in points.
    public var slotWidth: CGFloat {
        switch self {
        case .escape, .tab: 50
        default: 40
        }
    }

    public var behaviour: Behaviour {
        switch self {
        case .escape: .key(MacKey.escape)
        case .tab: .key(MacKey.tab)
        case .keyboard, .more: .actsOnLift
        case .emoji: Self.emojiIsWired ? .actsOnLift : .off
        case .apps, .microphone, .displays, .zoom, .extraKeys: .off
        }
    }

    /// Whether the button turns blue while its panel or mode is active.
    public var hasOnState: Bool {
        switch self {
        case .escape, .tab, .emoji: false
        default: true
        }
    }
}

/// Which of the three deck layouts is shown. Only A is built; B and C are drawn "off" in the picker.
public enum DeckLayoutChoice: String, CaseIterable, Sendable {
    case a, b, c

    /// The key the choice is saved under.
    public static let storageKey = "deckLayout"

    /// The layout for a saved value; nothing saved or a value this build doesn't know gives A.
    public static func saved(_ rawValue: String?) -> DeckLayoutChoice {
        rawValue.flatMap(DeckLayoutChoice.init(rawValue:)) ?? .a
    }

    public var title: String {
        switch self {
        case .a: "A · Button row"
        case .b: "B · Side buttons"
        case .c: "C · Icons on trackpad"
        }
    }

    public var identifier: String { "layout-" + rawValue }

    /// False draws the picture "off" and ignores taps.
    public var isAvailable: Bool { self == .a }
}

/// Where every part of layout A sits inside the deck (the area below the fold, 637 × 459.5 pt on
/// the iPhone Duo). The phone lays its views out from these rectangles and the tests compare
/// them with the design, so the two cannot drift apart.
public enum DeckLayoutA {
    public static let buttonsBeforeDesktops: [DeckButton] = [.apps, .microphone, .keyboard, .escape, .tab]
    public static let buttonsAfterDesktops: [DeckButton] = [.emoji, .displays, .zoom, .extraKeys, .more]

    public static let topGap: CGFloat = 6
    public static let buttonRowHeight: CGFloat = 40
    public static let keyboardHeight: CGFloat = 170
    public static let keyboardRows = 4
    public static let keyGap: CGFloat = 6
    public static let gapAboveTrackpad: CGFloat = 8
    /// The trackpad and the click buttons stop this far from the deck's left and right edges.
    public static let trackpadInset: CGFloat = 6
    public static let clickButtonHeight: CGFloat = 48
    public static let clickButtonGap: CGFloat = 6

    public struct Frames: Equatable, Sendable {
        public var buttonRow: CGRect
        /// Each button's place in the row.
        public var slots: [DeckButton: CGRect]
        /// The room kept for the desktops, empty until they are built.
        public var desktopSlot: CGRect
        /// Nil while the keys are hidden.
        public var keyboard: CGRect?
        /// The full-width area the trackpad view fills: the pad, plus the click buttons when shown.
        public var trackpadArea: CGRect
        /// The surface a finger moves on.
        public var trackpad: CGRect
        /// Nil while the keys show: the small trackpad has no click buttons.
        public var clickButtons: ClickButtons?
    }

    public struct ClickButtons: Equatable, Sendable {
        public var left: CGRect
        public var right: CGRect
    }

    /// Top of one keyboard row and its height, inside the keyboard's own area.
    public static func keyboardRow(_ index: Int, height: CGFloat = keyboardHeight) -> (y: CGFloat, height: CGFloat) {
        let rowHeight = (height - keyGap * CGFloat(keyboardRows - 1)) / CGFloat(keyboardRows)
        return (CGFloat(index) * (rowHeight + keyGap), rowHeight)
    }

    /// A deck narrower or wider than 637 pt changes only the desktops' room; a shorter one
    /// changes only the trackpad.
    public static func frames(deck: CGSize, keyboardHidden: Bool) -> Frames {
        let row = CGRect(x: 0, y: topGap, width: deck.width, height: buttonRowHeight)
        var slots: [DeckButton: CGRect] = [:]
        var x: CGFloat = 0
        for button in buttonsBeforeDesktops {
            slots[button] = CGRect(x: x, y: row.minY, width: button.slotWidth, height: row.height)
            x += button.slotWidth
        }
        let trailingWidth = buttonsAfterDesktops.reduce(0) { $0 + $1.slotWidth }
        let desktopSlot = CGRect(x: x, y: row.minY, width: max(0, deck.width - x - trailingWidth), height: row.height)
        x = desktopSlot.maxX
        for button in buttonsAfterDesktops {
            slots[button] = CGRect(x: x, y: row.minY, width: button.slotWidth, height: row.height)
            x += button.slotWidth
        }

        let belowRow = row.maxY + topGap
        let padWidth = max(0, deck.width - trackpadInset * 2)
        if keyboardHidden {
            let area = CGRect(x: 0, y: belowRow, width: deck.width, height: max(0, deck.height - belowRow))
            let padHeight = max(0, area.height - clickButtonGap - clickButtonHeight)
            let pad = CGRect(x: trackpadInset, y: area.minY, width: padWidth, height: padHeight)
            let half = max(0, (deck.width - trackpadInset * 3) / 2)
            let buttonY = pad.maxY + clickButtonGap
            let clicks = ClickButtons(
                left: CGRect(x: trackpadInset, y: buttonY, width: half, height: clickButtonHeight),
                right: CGRect(x: trackpadInset * 2 + half, y: buttonY, width: half, height: clickButtonHeight))
            return Frames(buttonRow: row, slots: slots, desktopSlot: desktopSlot, keyboard: nil,
                          trackpadArea: area, trackpad: pad, clickButtons: clicks)
        }
        let keyboard = CGRect(x: 0, y: belowRow, width: deck.width, height: keyboardHeight)
        let padY = keyboard.maxY + gapAboveTrackpad
        let area = CGRect(x: 0, y: padY, width: deck.width, height: max(0, deck.height - padY))
        let pad = CGRect(x: trackpadInset, y: padY, width: padWidth, height: area.height)
        return Frames(buttonRow: row, slots: slots, desktopSlot: desktopSlot, keyboard: keyboard,
                      trackpadArea: area, trackpad: pad, clickButtons: nil)
    }
}
