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
        case .apps, .microphone, .keyboard, .displays, .zoom, .extraKeys, .more: .actsOnLift
        case .emoji: Self.emojiIsWired ? .actsOnLift : .off
        }
    }

    /// The buttons that are "off" just now although they are wired: Apps and Microphone, while
    /// the Mac's picture is not showing (connecting, waiting for the first picture, or the
    /// connection gone), because there is no Mac then to ask for its apps or to type what is
    /// dictated. `behaviour` cannot say this: it never changes. The phone hands this set to its
    /// deck views, as it hands them which half of the Zoom pair is "off".
    public static func offNow(isStreaming: Bool) -> Set<DeckButton> {
        isStreaming ? [] : [.apps, .microphone]
    }

    /// Whether the button is drawn faint and ignores touches now: one not built yet
    /// (`behaviour` is `.off`), or one of `offNow`. An "off" button gives no vibration and does
    /// nothing on lift.
    public func isOff(offNow: Set<DeckButton> = []) -> Bool {
        behaviour == .off || offNow.contains(self)
    }

    /// How long a finger stays on a button before the press is a hold: iOS's own long-press
    /// time.
    public static let holdDuration: TimeInterval = 0.5

    /// Whether a finger that stays on the button for `holdDuration`, without sliding off,
    /// opens something else than a tap does. Only Microphone: a hold opens the dictation
    /// history, and lifting afterwards does not start listening. A button that is "off" takes
    /// no touch, so it takes no hold either.
    public var opensOnHold: Bool {
        self == .microphone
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

    /// The narrowest a key's place in layout A's row may shrink to, half its designed width. A
    /// row with less room than six of these shows no extra keys: `DeckLayoutA.hasRoomForExtraKeys`.
    public static let smallestSlotWidth: CGFloat = 18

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

/// The two buttons of the pair the Zoom button opens, left to right. Each steps the picture's
/// zoom one level (`PictureZoom`), and is "off" while it has no level left to go to.
public enum ZoomButton: String, CaseIterable, Sendable {
    case zoomOut, zoomIn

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

/// What a touch on the deck's buttons view landed on.
public enum DeckTarget: Equatable, Sendable {
    case button(DeckButton)
    case extraKey(ExtraKey)
    /// The open Zoom pair: zoom out on its left half, zoom in on its right
    /// (`DeckLayoutA.ZoomPair.button(at:)`). A touch on a half that is "off" does nothing; it
    /// still belongs to the pair, so that whatever lies under it gets nothing either.
    case zoomPair
}

/// Which of the three deck layouts is shown. All three are built and can be picked.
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

    /// False draws the picture "off" and ignores taps. Every layout is built, so it is true for
    /// all three.
    public var isAvailable: Bool { true }

    /// The layout the deck draws for a saved value: the saved one, or A when this build cannot
    /// show it (nothing saved, a value it doesn't know).
    public static func shown(_ rawValue: String?) -> DeckLayoutChoice {
        let choice = saved(rawValue)
        return choice.isAvailable ? choice : .a
    }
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
        /// Where the desktops go, empty until the Mac reports them: `desktopSlot`, or the top of
        /// the trackpad while the extra keys show.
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

        /// Which half a touch at `x` is on, in the coordinates the capsule is given in: zoom
        /// out on the left half, zoom in on the right, nil left or right of the capsule. Only
        /// `x` counts. How far above or below the capsule a touch still belongs to the pair is
        /// the caller's to decide: layout A gives the pair the row's whole height.
        public func button(at x: CGFloat) -> ZoomButton? {
            ZoomButton.allCases.first { button in
                guard let half = buttons[button] else { return false }
                return half.minX <= x && x < half.maxX
            }
        }
    }

    /// Top of one keyboard row and its height, inside the keyboard's own area.
    public static func keyboardRow(_ index: Int, height: CGFloat = keyboardHeight) -> (y: CGFloat, height: CGFloat) {
        let rowHeight = (height - keyGap * CGFloat(keyboardRows - 1)) / CGFloat(keyboardRows)
        return (CGFloat(index) * (rowHeight + keyGap), rowHeight)
    }

    /// Whether a deck this wide has room in the row for the six extra keys, each at least
    /// `ExtraKey.smallestSlotWidth` wide. The iPhone Duo's folded front screen has not: with
    /// Laptop layout "On" its deck is at most 434 pt wide, which leaves 14 pt for all six. There
    /// the Extra keys button stays off, instead of turning blue over keys too thin to draw or
    /// touch. The design shows no deck on that screen; only "On" puts one there.
    public static func hasRoomForExtraKeys(deckWidth: CGFloat) -> Bool {
        let fixed = (buttonsBeforeDesktops + buttonsAfterDesktops).reduce(0) { $0 + $1.slotWidth }
        return deckWidth - fixed >= ExtraKey.smallestSlotWidth * CGFloat(ExtraKey.allCases.count)
    }

    /// A deck narrower or wider than 637 pt changes only the desktops' room; a shorter one
    /// changes only the trackpad. With `extraKeysOpen` the six extra keys take the desktops' room
    /// (each narrower if the room is under 216 pt) and the desktops move onto the trackpad. On a
    /// deck without room for the keys (`hasRoomForExtraKeys`) `extraKeysOpen` changes nothing.
    public static func frames(deck: CGSize, keyboardHidden: Bool, extraKeysOpen: Bool = false) -> Frames {
        let extraKeysOpen = extraKeysOpen && hasRoomForExtraKeys(deckWidth: deck.width)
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

/// Where every part of layout B sits inside the deck: the keyboard on top, and under it the
/// trackpad with a column of five key-shaped buttons on each side. The desktops' room, the six
/// extra keys and the Zoom pair lie on the trackpad. Sizes from EXPERIENCE.md, "Sizes on the
/// iPhone Duo" and "Touch Targets".
public enum DeckLayoutB {
    public static let leftColumn: [DeckButton] = [.escape, .tab, .apps, .microphone, .keyboard]
    public static let rightColumn: [DeckButton] = [.emoji, .displays, .zoom, .extraKeys, .more]

    public static let topGap: CGFloat = 6
    public static let keyboardHeight: CGFloat = 198
    public static let gapAboveBottomArea: CGFloat = 8
    /// Where the columns start, measured from the deck's top, whether the keys show or not.
    public static let columnTop: CGFloat = topGap + keyboardHeight + gapAboveBottomArea
    public static let columnWidth: CGFloat = 44
    /// Between a column and the trackpad.
    public static let columnGap: CGFloat = 6
    public static let buttonHeight: CGFloat = 40
    /// The first button of each column also takes touches this far above it, in the gap under
    /// the keyboard.
    public static let touchReachAboveColumns: CGFloat = 6
    /// An extra key as drawn on the trackpad, and the room each of the six has there.
    public static let extraKeySize = CGSize(width: 44, height: 36)
    public static let extraKeySlotWidth: CGFloat = 50
    /// An extra key takes touches this far above and below the key as drawn.
    public static let extraKeyTouchReach: CGFloat = 4
    /// The Zoom pair's right edge stops this far left of the Zoom button.
    public static let zoomPairGap: CGFloat = 4

    public struct Frames: Equatable, Sendable {
        /// Nil while the keys are hidden.
        public var keyboard: CGRect?
        /// The area the trackpad view fills: the pad with 6 pt free on each side, plus the click
        /// buttons when shown. Layout B: from column to column. Layout C: the deck's full width.
        public var trackpadArea: CGRect
        /// The surface a finger moves on.
        public var trackpad: CGRect
        /// Nil while the keys show: the small trackpad has no click buttons.
        public var clickButtons: DeckLayoutA.ClickButtons?
        /// Each button as drawn. Layout B: a key in a column. Layout C: the picture of an icon.
        public var buttons: [DeckButton: CGRect]
        /// The area in which a touch counts for each button. Layout B: the key and the gaps
        /// around it. Layout C: the area around the icon's picture, 44 × 44 pt on the iPhone Duo.
        public var touchAreas: [DeckButton: CGRect]
        /// The desktops' room at the top of the trackpad, empty until the Mac reports them. Nil
        /// while the six extra keys show in its place.
        public var desktops: CGRect?
        /// Each extra key as drawn. Empty while the extra keys are closed.
        public var extraKeys: [ExtraKey: CGRect]
        /// The area in which a touch counts for each extra key.
        public var extraKeyTouchAreas: [ExtraKey: CGRect]
        /// Where the Zoom button's pair sits while it is open: over the trackpad's right edge
        /// (layout B) or on the trackpad, left of the magnifier icon (layout C).
        public var zoomPair: DeckLayoutA.ZoomPair

        /// What a point in the deck is on. Nil leaves the touch to the trackpad or the keyboard
        /// beneath: the empty desktops' room, the rest of the trackpad, the keys.
        public func target(at point: CGPoint, zoomPairOpen: Bool) -> DeckTarget? {
            if zoomPairOpen, zoomPair.capsule.contains(point) { return .zoomPair }
            if let key = ExtraKey.allCases.first(where: { extraKeyTouchAreas[$0]?.contains(point) == true }) {
                return .extraKey(key)
            }
            if let button = DeckButton.allCases.first(where: { touchAreas[$0]?.contains(point) == true }) {
                return .button(button)
            }
            return nil
        }
    }

    /// A shorter deck shortens only the trackpad: the buttons beside it keep their size and
    /// close up, and under 200 pt of room they share it evenly with no gaps. A narrower deck
    /// narrows the trackpad, and with it the desktops' room and, under 300 pt, the six extra
    /// keys' places. The columns stay where they are when the keys hide.
    public static func frames(deck: CGSize, keyboardHidden: Bool, extraKeysOpen: Bool = false) -> Frames {
        let inset = DeckLayoutA.trackpadInset
        let areaX = columnWidth + columnGap - inset
        let areaWidth = max(0, deck.width - areaX * 2)
        let padX = columnWidth + columnGap
        let padWidth = max(0, deck.width - padX * 2)

        // The columns.
        let columnHeight = max(0, deck.height - columnTop)
        let count = CGFloat(leftColumn.count)
        let height = min(buttonHeight, columnHeight / count)
        let gap = max(0, (columnHeight - height * count) / (count - 1))
        var buttons: [DeckButton: CGRect] = [:]
        var touchAreas: [DeckButton: CGRect] = [:]
        for (column, x) in [(leftColumn, CGFloat(0)), (rightColumn, max(0, deck.width - columnWidth))] {
            for (index, button) in column.enumerated() {
                let top = columnTop + (height + gap) * CGFloat(index)
                buttons[button] = CGRect(x: x, y: top, width: columnWidth, height: height)
                // Half the gap to each neighbour; the first reaches up under the keyboard, the
                // last ends with its key at the deck's bottom.
                // A deck with no room for the columns has no touch areas either.
                let reach = height > 0 ? touchReachAboveColumns : 0
                let areaTop = index == 0 ? top - reach : top - gap / 2
                let areaBottom = index == column.count - 1 ? top + height : top + height + gap / 2
                touchAreas[button] = CGRect(x: x, y: areaTop, width: columnWidth, height: areaBottom - areaTop)
            }
        }

        // The keyboard, the trackpad and the click buttons.
        let keyboard: CGRect?
        let area: CGRect
        let pad: CGRect
        let clicks: DeckLayoutA.ClickButtons?
        if keyboardHidden {
            area = CGRect(x: areaX, y: topGap, width: areaWidth, height: max(0, deck.height - topGap))
            let padHeight = max(0, area.height - DeckLayoutA.clickButtonGap - DeckLayoutA.clickButtonHeight)
            pad = CGRect(x: padX, y: area.minY, width: padWidth, height: padHeight)
            let half = max(0, (area.width - inset * 3) / 2)
            let buttonY = pad.maxY + DeckLayoutA.clickButtonGap
            clicks = DeckLayoutA.ClickButtons(
                left: CGRect(x: area.minX + inset, y: buttonY, width: half, height: DeckLayoutA.clickButtonHeight),
                right: CGRect(x: area.minX + inset * 2 + half, y: buttonY, width: half, height: DeckLayoutA.clickButtonHeight))
            keyboard = nil
        } else {
            keyboard = CGRect(x: 0, y: topGap, width: deck.width, height: keyboardHeight)
            area = CGRect(x: areaX, y: columnTop, width: areaWidth, height: columnHeight)
            pad = CGRect(x: padX, y: columnTop, width: padWidth, height: columnHeight)
            clicks = nil
        }

        // The desktops' room at the top of the trackpad, or the six extra keys in its place.
        let roomInset = DeckLayoutA.desktopsOnTrackpadInset
        let room = CGRect(x: pad.minX + roomInset, y: pad.minY + roomInset, width: max(0, pad.width - roomInset * 2),
                          height: min(DeckLayoutA.desktopsOnTrackpadHeight, max(0, pad.height - roomInset)))
        var extraKeys: [ExtraKey: CGRect] = [:]
        var extraKeyTouchAreas: [ExtraKey: CGRect] = [:]
        if extraKeysOpen {
            let keys = ExtraKey.allCases
            let slot = min(extraKeySlotWidth, room.width / CGFloat(keys.count))
            let side = (extraKeySlotWidth - extraKeySize.width) / 2
            let keyWidth = max(0, slot - side * 2)
            let keyHeight = min(extraKeySize.height, max(0, pad.height - roomInset))
            let left = room.midX - slot * CGFloat(keys.count) / 2
            for (index, key) in keys.enumerated() {
                let x = left + slot * CGFloat(index)
                extraKeys[key] = CGRect(x: x + (slot - keyWidth) / 2, y: room.minY, width: keyWidth, height: keyHeight)
                extraKeyTouchAreas[key] = CGRect(x: x, y: room.minY - extraKeyTouchReach, width: slot,
                                                 height: keyHeight + extraKeyTouchReach * 2)
            }
        }

        // The capsule sits left of the Zoom button, centred on it.
        let zoom = buttons[.zoom] ?? .zero
        let size = DeckLayoutA.zoomPairSize
        let capsule = CGRect(x: zoom.minX - zoomPairGap - size.width, y: zoom.midY - size.height / 2,
                             width: size.width, height: size.height)
        var zoomButtons: [ZoomButton: CGRect] = [:]
        let halfCapsule = capsule.width / CGFloat(ZoomButton.allCases.count)
        for (index, button) in ZoomButton.allCases.enumerated() {
            zoomButtons[button] = CGRect(x: capsule.minX + halfCapsule * CGFloat(index), y: capsule.minY,
                                         width: halfCapsule, height: capsule.height)
        }

        return Frames(keyboard: keyboard, trackpadArea: area, trackpad: pad, clickButtons: clicks,
                      buttons: buttons, touchAreas: touchAreas, desktops: extraKeysOpen ? nil : room,
                      extraKeys: extraKeys, extraKeyTouchAreas: extraKeyTouchAreas,
                      zoomPair: DeckLayoutA.ZoomPair(capsule: capsule, buttons: zoomButtons))
    }
}

/// Where every part of layout C sits inside the deck: the keyboard on top and under it a
/// trackpad as wide as layout A's, with the ten buttons drawn on it as plain icons, five along
/// its left edge and five along its right. The desktops' room, the six extra keys and the Zoom
/// pair lie on the trackpad between the two columns of icons. Sizes from EXPERIENCE.md, "Sizes on
/// the iPhone Duo" and "Touch Targets".
///
/// The rectangles come back in layout B's `Frames`, so the phone places both layouts with the
/// same code: `buttons` holds each icon's picture and `touchAreas` the area around it in which a
/// touch counts as a press of the icon (`DeckTouchRule`).
public enum DeckLayoutC {
    public static let leftIcons: [DeckButton] = [.escape, .tab, .apps, .microphone, .keyboard]
    public static let rightIcons: [DeckButton] = [.emoji, .displays, .zoom, .extraKeys, .more]

    public static let topGap: CGFloat = 6
    public static let keyboardHeight: CGFloat = 202
    public static let gapAboveTrackpad: CGFloat = 8
    /// The area in which a touch counts as a press of an icon.
    public static let touchAreaSize = CGSize(width: 44, height: 44)
    /// An icon's touch area starts this far inside the trackpad's left or right edge.
    public static let iconInset: CGFloat = 12
    /// The picture drawn in the middle of an icon's touch area is this wide and tall.
    public static let pictureSize: CGFloat = 23
    /// The icons leave this much of the trackpad free above the first and below the last. On a
    /// trackpad too short for that, these two strips shrink before the touch areas do.
    public static let freeStrip: CGFloat = 8
    /// The Zoom pair's right edge stops this far left of the magnifier icon's touch area.
    public static let zoomPairGap: CGFloat = 2

    public typealias Frames = DeckLayoutB.Frames

    /// A shorter deck shortens only the trackpad: the icons keep their 44 × 44 touch areas and
    /// sit closer together, and on a trackpad under 220 pt tall the five areas of a column share
    /// its height evenly. A narrower deck narrows the trackpad, and with it the desktops' room
    /// and, under 300 pt of room, the six extra keys' places. The icons are on the trackpad, so
    /// when the keys hide they spread over the big trackpad's height.
    public static func frames(deck: CGSize, keyboardHidden: Bool, extraKeysOpen: Bool = false) -> Frames {
        let inset = DeckLayoutA.trackpadInset
        let padWidth = max(0, deck.width - inset * 2)

        // The keyboard, the trackpad and the click buttons.
        let keyboard: CGRect?
        let area: CGRect
        let pad: CGRect
        let clicks: DeckLayoutA.ClickButtons?
        if keyboardHidden {
            area = CGRect(x: 0, y: topGap, width: deck.width, height: max(0, deck.height - topGap))
            let padHeight = max(0, area.height - DeckLayoutA.clickButtonGap - DeckLayoutA.clickButtonHeight)
            pad = CGRect(x: inset, y: area.minY, width: padWidth, height: padHeight)
            let half = max(0, (deck.width - inset * 3) / 2)
            let buttonY = pad.maxY + DeckLayoutA.clickButtonGap
            clicks = DeckLayoutA.ClickButtons(
                left: CGRect(x: inset, y: buttonY, width: half, height: DeckLayoutA.clickButtonHeight),
                right: CGRect(x: inset * 2 + half, y: buttonY, width: half, height: DeckLayoutA.clickButtonHeight))
            keyboard = nil
        } else {
            let keys = CGRect(x: 0, y: topGap, width: deck.width, height: keyboardHeight)
            let padY = keys.maxY + gapAboveTrackpad
            area = CGRect(x: 0, y: padY, width: deck.width, height: max(0, deck.height - padY))
            pad = CGRect(x: inset, y: padY, width: padWidth, height: area.height)
            keyboard = keys
            clicks = nil
        }

        // The icons. The trackpad's height, less a free strip at its top and bottom, is split
        // into five equal bands, and each touch area is centred in its band.
        let count = CGFloat(leftIcons.count)
        let strip = min(freeStrip, max(0, (pad.height - touchAreaSize.height * count) / 2))
        let band = max(0, pad.height - strip * 2) / count
        let areaHeight = min(touchAreaSize.height, band)
        // A trackpad too narrow for two columns gives each half of what is left.
        let areaWidth = min(touchAreaSize.width, max(0, (pad.width - iconInset * 2) / 2))
        let picture = min(pictureSize, areaWidth, areaHeight)
        var buttons: [DeckButton: CGRect] = [:]
        var touchAreas: [DeckButton: CGRect] = [:]
        for (column, x) in [(leftIcons, pad.minX + iconInset), (rightIcons, pad.maxX - iconInset - areaWidth)] {
            for (index, button) in column.enumerated() {
                let top = pad.minY + strip + band * CGFloat(index) + (band - areaHeight) / 2
                let touchArea = CGRect(x: x, y: top, width: areaWidth, height: areaHeight)
                touchAreas[button] = touchArea
                buttons[button] = CGRect(x: touchArea.midX - picture / 2, y: touchArea.midY - picture / 2,
                                         width: picture, height: picture)
            }
        }

        // The desktops' room at the top of the trackpad, between the two columns of icons, or
        // the six extra keys in its place.
        let roomTop = DeckLayoutA.desktopsOnTrackpadInset
        let roomSide = iconInset + touchAreaSize.width
        let room = CGRect(x: pad.minX + roomSide, y: pad.minY + roomTop, width: max(0, pad.width - roomSide * 2),
                          height: min(DeckLayoutA.desktopsOnTrackpadHeight, max(0, pad.height - roomTop)))
        var extraKeys: [ExtraKey: CGRect] = [:]
        var extraKeyTouchAreas: [ExtraKey: CGRect] = [:]
        if extraKeysOpen {
            // The same keys and places as on layout B's trackpad.
            let keys = ExtraKey.allCases
            let slot = min(DeckLayoutB.extraKeySlotWidth, room.width / CGFloat(keys.count))
            let side = (DeckLayoutB.extraKeySlotWidth - DeckLayoutB.extraKeySize.width) / 2
            let keyWidth = max(0, slot - side * 2)
            let keyHeight = min(DeckLayoutB.extraKeySize.height, max(0, pad.height - roomTop))
            let reach = DeckLayoutB.extraKeyTouchReach
            let left = room.midX - slot * CGFloat(keys.count) / 2
            for (index, key) in keys.enumerated() {
                let x = left + slot * CGFloat(index)
                extraKeys[key] = CGRect(x: x + (slot - keyWidth) / 2, y: room.minY, width: keyWidth, height: keyHeight)
                extraKeyTouchAreas[key] = CGRect(x: x, y: room.minY - reach, width: slot, height: keyHeight + reach * 2)
            }
        }

        // The capsule sits left of the magnifier icon's touch area, centred on it.
        let zoom = touchAreas[.zoom] ?? .zero
        let size = DeckLayoutA.zoomPairSize
        let capsule = CGRect(x: zoom.minX - zoomPairGap - size.width, y: zoom.midY - size.height / 2,
                             width: size.width, height: size.height)
        var zoomButtons: [ZoomButton: CGRect] = [:]
        let halfCapsule = capsule.width / CGFloat(ZoomButton.allCases.count)
        for (index, button) in ZoomButton.allCases.enumerated() {
            zoomButtons[button] = CGRect(x: capsule.minX + halfCapsule * CGFloat(index), y: capsule.minY,
                                         width: halfCapsule, height: capsule.height)
        }

        return Frames(keyboard: keyboard, trackpadArea: area, trackpad: pad, clickButtons: clicks,
                      buttons: buttons, touchAreas: touchAreas, desktops: extraKeysOpen ? nil : room,
                      extraKeys: extraKeys, extraKeyTouchAreas: extraKeyTouchAreas,
                      zoomPair: DeckLayoutA.ZoomPair(capsule: capsule, buttons: zoomButtons))
    }
}
