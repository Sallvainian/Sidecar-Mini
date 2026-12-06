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
        case .keyboard, .zoom, .extraKeys, .more: .actsOnLift
        case .emoji: Self.emojiIsWired ? .actsOnLift : .off
        case .apps, .microphone, .displays: .off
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

/// The six keys the Extra keys button shows, in the order they are drawn.
///
/// Each sends only its own shortcut through the ordinary key message: a latched or held ⌘, ⌥, ⌃
/// or ⇧ is neither added to it nor used up by it.
public enum ExtraKey: String, CaseIterable, Sendable {
    case undo, redo, copy, paste, volumeDown, volumeUp

    /// Width of one key's place in layout A's row, in points. Six fit the desktops' 217-pt room.
    public static let slotWidth: CGFloat = 36

    /// The identifier the simulator check finds the key by.
    public var identifier: String {
        switch self {
        case .undo: "extra-undo"
        case .redo: "extra-redo"
        case .copy: "extra-copy"
        case .paste: "extra-paste"
        case .volumeDown: "extra-volume-down"
        case .volumeUp: "extra-volume-up"
        }
    }

    /// What VoiceOver reads.
    public var label: String {
        switch self {
        case .undo: "Undo"
        case .redo: "Redo"
        case .copy: "Copy"
        case .paste: "Paste"
        case .volumeDown: "Volume down"
        case .volumeUp: "Volume up"
        }
    }

    public var keyCode: UInt16 {
        switch self {
        case .undo, .redo: MacKey.z
        case .copy: MacKey.c
        case .paste: MacKey.v
        case .volumeDown: MacKey.volumeDown
        case .volumeUp: MacKey.volumeUp
        }
    }

    /// The modifiers that make the key its shortcut. Nothing else is sent with it.
    public var modifiers: KeyModifiers {
        switch self {
        case .undo, .copy, .paste: .command
        case .redo: [.shift, .command]
        case .volumeDown, .volumeUp: []
        }
    }

    /// Whether the key repeats while the finger stays on it. Copy and Paste do not, so a long
    /// press cannot paste 25 times a second.
    public var repeats: Bool {
        switch self {
        case .undo, .redo, .volumeDown, .volumeUp: true
        case .copy, .paste: false
        }
    }
}

/// The two buttons of the pair the Zoom button opens, left to right.
public enum ZoomButton: String, CaseIterable, Sendable {
    case zoomOut, zoomIn

    /// False draws both "off": what they do belongs to a later change (epic-picture-zoom).
    public static let isWired = false

    /// The identifier the simulator check finds the button by.
    public var identifier: String {
        switch self {
        case .zoomOut: "deck-zoom-out"
        case .zoomIn: "deck-zoom-in"
        }
    }

    /// What VoiceOver reads.
    public var label: String {
        switch self {
        case .zoomOut: "Zoom out"
        case .zoomIn: "Zoom in"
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
    /// The capsule the Zoom button opens, directly left of that button.
    public static let zoomPairSize = CGSize(width: 88, height: 38)
    /// While the extra keys show, the desktops sit this far inside the trackpad's top, left and
    /// right edges, and are this tall.
    public static let desktopsOnTrackpadInset: CGFloat = 8
    public static let desktopsOnTrackpadHeight: CGFloat = 26

    public struct Frames: Equatable, Sendable {
        public var buttonRow: CGRect
        /// Each button's place in the row.
        public var slots: [DeckButton: CGRect]
        /// The room in the row between tab and Emoji: the desktops' place, or the extra keys'
        /// while those show.
        public var desktopSlot: CGRect
        /// Each extra key's place in `desktopSlot`. Empty while the extra keys are closed.
        public var extraKeys: [ExtraKey: CGRect]
        /// Where the desktops go, empty until they are built: `desktopSlot`, or the top of the
        /// trackpad while the extra keys show.
        public var desktops: CGRect
        /// Where the Zoom button's pair sits while it is open.
        public var zoomPair: ZoomPair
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

    public struct ZoomPair: Equatable, Sendable {
        /// The whole capsule. It covers Emoji and Displays.
        public var capsule: CGRect
        /// The capsule's left and right halves: every touch on the capsule belongs to one of them.
        public var buttons: [ZoomButton: CGRect]
    }

    /// Top of one keyboard row and its height, inside the keyboard's own area.
    public static func keyboardRow(_ index: Int, height: CGFloat = keyboardHeight) -> (y: CGFloat, height: CGFloat) {
        let rowHeight = (height - keyGap * CGFloat(keyboardRows - 1)) / CGFloat(keyboardRows)
        return (CGFloat(index) * (rowHeight + keyGap), rowHeight)
    }

    /// A deck narrower or wider than 637 pt changes only the desktops' room; a shorter one
    /// changes only the trackpad. With `extraKeysOpen` the six extra keys take the desktops' room
    /// (each narrower if the room is under 216 pt) and the desktops move onto the trackpad.
    public static func frames(deck: CGSize, keyboardHidden: Bool, extraKeysOpen: Bool = false) -> Frames {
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

        var extraKeys: [ExtraKey: CGRect] = [:]
        if extraKeysOpen {
            // Centred in the room; a room too narrow for six 36-pt places shrinks them evenly.
            let keys = ExtraKey.allCases
            let width = min(ExtraKey.slotWidth, desktopSlot.width / CGFloat(keys.count))
            let left = desktopSlot.midX - width * CGFloat(keys.count) / 2
            for (index, key) in keys.enumerated() {
                extraKeys[key] = CGRect(x: left + width * CGFloat(index), y: row.minY, width: width, height: row.height)
            }
        }
        /// The desktops' place for a trackpad at `pad`.
        func desktops(on pad: CGRect) -> CGRect {
            guard extraKeysOpen else { return desktopSlot }
            let inset = desktopsOnTrackpadInset
            return CGRect(x: pad.minX + inset, y: pad.minY + inset, width: max(0, pad.width - inset * 2),
                          height: min(desktopsOnTrackpadHeight, max(0, pad.height - inset)))
        }

        // The capsule's right edge is on the Zoom button's left edge, centred on the row's height.
        let zoomSlot = slots[.zoom] ?? .zero
        let capsule = CGRect(x: zoomSlot.minX - zoomPairSize.width, y: row.midY - zoomPairSize.height / 2,
                             width: zoomPairSize.width, height: zoomPairSize.height)
        var zoomButtons: [ZoomButton: CGRect] = [:]
        let halfCapsule = capsule.width / CGFloat(ZoomButton.allCases.count)
        for (index, button) in ZoomButton.allCases.enumerated() {
            zoomButtons[button] = CGRect(x: capsule.minX + halfCapsule * CGFloat(index), y: capsule.minY,
                                         width: halfCapsule, height: capsule.height)
        }
        let zoomPair = ZoomPair(capsule: capsule, buttons: zoomButtons)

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
            return Frames(buttonRow: row, slots: slots, desktopSlot: desktopSlot, extraKeys: extraKeys,
                          desktops: desktops(on: pad), zoomPair: zoomPair, keyboard: nil,
                          trackpadArea: area, trackpad: pad, clickButtons: clicks)
        }
        let keyboard = CGRect(x: 0, y: belowRow, width: deck.width, height: keyboardHeight)
        let padY = keyboard.maxY + gapAboveTrackpad
        let area = CGRect(x: 0, y: padY, width: deck.width, height: max(0, deck.height - padY))
        let pad = CGRect(x: trackpadInset, y: padY, width: padWidth, height: area.height)
        return Frames(buttonRow: row, slots: slots, desktopSlot: desktopSlot, extraKeys: extraKeys,
                      desktops: desktops(on: pad), zoomPair: zoomPair, keyboard: keyboard,
                      trackpadArea: area, trackpad: pad, clickButtons: nil)
    }
}
