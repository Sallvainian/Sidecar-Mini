import CoreGraphics
import Foundation

extension DisplayChoice {
    /// The choices in the order the Displays sheet shows them, left to right.
    public static let sheetOrder: [DisplayChoice] = [.all, .builtIn, .external]

    /// The name under the choice's picture in the Displays sheet, and what VoiceOver reads.
    public var title: String {
        switch self {
        case .all: "All Displays"
        case .builtIn: "Built-in Display"
        case .external: "External Display"
        }
    }

    /// The identifier the simulator check finds the choice by.
    public var identifier: String {
        switch self {
        case .all: "displays-all"
        case .builtIn: "displays-builtin"
        case .external: "displays-external"
        }
    }

    /// False draws the choice "off" in the sheet and ignores taps on it. All Displays is not
    /// built yet: neither app can show every screen at once.
    public var isAvailable: Bool { self != .all }
}

/// The sizes of the Displays sheet, the panel the deck's Displays button raises over the deck:
/// three choices side by side, each a picture with its name under it. The phone lays the sheet
/// out from these and the simulator check finds the pictures by them, so the two cannot drift
/// apart.
public enum DisplaysSheetLayout {
    /// The sheet's content stops this far from its left and right edges.
    public static let sideInset: CGFloat = 16
    /// A picture's room at its widest, as wide as a layout picture in the More panel, and its
    /// shape: 16 to 10, a Mac display's.
    public static let widestPicture: CGFloat = 182
    public static let pictureShape: CGFloat = 1.6
    /// The least room left free between two pictures.
    public static let leastGap: CGFloat = 12
    /// The outline around the choice the Mac reports, drawn inside the picture's edge.
    public static let outlineWidth: CGFloat = 3
    /// From a picture's bottom to its name.
    public static let nameGap: CGFloat = 8
    /// How strong a choice that cannot be picked is drawn: DESIGN.md's `opacity.off`.
    public static let offStrength = 0.35
    /// All Displays draws the other two pictures side by side, each in a room this much of the
    /// picture's width, this far apart.
    public static let smallPictureShare: CGFloat = 0.44
    public static let smallPictureGap: CGFloat = 6

    /// The room for one choice's picture in a sheet `sheetWidth` wide: 182 × 114 pt on the
    /// iPhone Duo's 637-pt deck, and smaller on a deck too narrow for three of those.
    public static func pictureSize(sheetWidth: CGFloat) -> CGSize {
        let column = (sheetWidth - sideInset * 2) / CGFloat(DisplayChoice.sheetOrder.count)
        let width = max(1, min(widestPicture, column - leastGap))
        return CGSize(width: width, height: (width / pictureShape).rounded())
    }

    /// Where a choice's picture room is, given the choice's own frame on screen (`tile`: the
    /// picture with its name under it): at the tile's top, in the middle of its width.
    public static func pictureRoom(inTile tile: CGRect, sheetWidth: CGFloat) -> CGRect {
        let size = pictureSize(sheetWidth: sheetWidth)
        return CGRect(x: tile.midX - size.width / 2, y: tile.minY, width: size.width, height: size.height)
    }

    /// Where All Displays draws the other two pictures inside its picture room `room`: Built-in
    /// Display on the left, External Display on the right, side by side in the room's middle.
    public static func smallPictureRooms(in room: CGRect) -> (builtIn: CGRect, external: CGRect) {
        let width = (room.width * smallPictureShare).rounded(), height = (width / pictureShape).rounded()
        let left = room.midX - smallPictureGap / 2 - width, top = room.midY - height / 2
        return (CGRect(x: left, y: top, width: width, height: height),
                CGRect(x: room.midX + smallPictureGap / 2, y: top, width: width, height: height))
    }
}

extension DisplayPicture {
    /// The size, in pixels, of the picture of a display `width` by `height`: the same shape,
    /// its longer side `longestSide` at most, never larger than the display itself, and at
    /// least one pixel each way.
    public static func size(forWidth width: Int, height: Int) -> (width: Int, height: Int) {
        let longer = max(width, height)
        guard longer > longestSide else { return (max(1, width), max(1, height)) }
        let scale = Double(longestSide) / Double(longer)
        return (max(1, Int((Double(width) * scale).rounded())), max(1, Int((Double(height) * scale).rounded())))
    }
}

/// The Mac's decisions about what the phone's screen shows: which choice it has now, which one
/// it keeps between launches, and which item of the Mac menu's "Use As" goes with each.
///
/// The Mac app asks macOS to mirror or not, then asks macOS what the phone's display does and
/// hands the answer to this rule. So the current choice is always what macOS says, never what
/// was asked for: a pick that macOS did not apply leaves the choice as it was.
///
/// The rule calls nothing itself, and the tests give it answers written out by hand and a
/// settings store of their own, so they need no Mac.
public struct DisplayChoiceRule {
    /// The key the last choice is kept under between launches, as the choice's raw value.
    public static let key = "displayChoice"
    /// The key of the Mirror switch that builds before the Displays sheet kept: true for
    /// "Mirror of Main Display". Read only when nothing usable is under `key`; never written.
    public static let oldMirrorKey = "mirror"

    /// An item of the Mac menu's "Use As", in the menu's order. All Displays has no item yet.
    public enum MenuItem: String, CaseIterable, Sendable {
        case extendedDisplay, mirrorOfMainDisplay

        public var title: String {
            switch self {
            case .extendedDisplay: "Extended Display"
            case .mirrorOfMainDisplay: "Mirror of Main Display"
            }
        }
    }

    private let store: SettingsStore
    /// The choice the Mac has now. While the phone has a display it is what macOS last said of
    /// that display; with no display it is the saved choice, the one the next display gets.
    public private(set) var current: DisplayChoice
    /// Whether the display in use has had the saved choice applied to it, or a pick since. Only
    /// then is a change found on that display the user's doing and worth saving.
    public private(set) var hasAppliedSavedChoice = false

    public init(store: SettingsStore) {
        self.store = store
        current = Self.saved(in: store)
    }

    // MARK: Between launches

    /// The choice to apply to a new display: the saved one. With nothing saved, or text this
    /// build does not know, it is what the old Mirror switch says: Built-in Display when that
    /// is on, External Display otherwise. A saved All Displays counts as text this build does
    /// not know, because this build cannot apply it.
    public static func saved(in store: SettingsStore) -> DisplayChoice {
        if let text = store.object(forKey: key) as? String, let choice = DisplayChoice(rawValue: text),
           mirroring(for: choice) != nil {
            return choice
        }
        return choice(isMirroring: store.object(forKey: oldMirrorKey) as? Bool ?? false)
    }

    /// The choice to apply to a new display, read afresh from the store.
    public var saved: DisplayChoice { Self.saved(in: store) }

    // MARK: Choices and macOS

    /// What a choice asks of macOS for the phone's display: true to mirror the Mac's main
    /// display, false to mirror none. Nil for a choice this build cannot apply, All Displays:
    /// macOS is then asked for nothing.
    public static func mirroring(for choice: DisplayChoice) -> Bool? {
        switch choice {
        case .builtIn: true
        case .external: false
        case .all: nil
        }
    }

    /// The choice macOS's answer names: Built-in Display while the phone's display mirrors
    /// another, External Display while it mirrors none.
    public static func choice(isMirroring: Bool) -> DisplayChoice {
        isMirroring ? .builtIn : .external
    }

    // MARK: The Mac menu

    /// The "Use As" item that shows a choice as picked; nil for All Displays, which has none.
    public static func menuItem(for choice: DisplayChoice) -> MenuItem? {
        switch choice {
        case .builtIn: .mirrorOfMainDisplay
        case .external: .extendedDisplay
        case .all: nil
        }
    }

    /// The choice a "Use As" item picks.
    public static func choice(for item: MenuItem) -> DisplayChoice {
        switch item {
        case .mirrorOfMainDisplay: .builtIn
        case .extendedDisplay: .external
        }
    }

    // MARK: What happened

    /// A display has just come up for the phone and the saved choice was applied to it.
    /// `isMirroring` is what macOS says of that display afterwards. The answer becomes the
    /// current choice and is not saved: if macOS did not apply the saved choice this once, the
    /// next display still gets it.
    @discardableResult
    public mutating func appliedSavedChoice(isMirroring: Bool) -> DisplayChoice {
        current = Self.choice(isMirroring: isMirroring)
        hasAppliedSavedChoice = true
        return current
    }

    /// The phone's sheet or the Mac menu picked a choice. `isMirroring` is what macOS says of
    /// the phone's display after the Mac app applied the pick, and nil when the phone has no
    /// display to apply it to.
    ///
    /// macOS's answer becomes the current choice and is saved: the pick when macOS applied it,
    /// the previous choice when it did not. With no display, and for All Displays, nothing
    /// changes and nothing is saved. Returns the current choice, which the phone is told
    /// either way.
    @discardableResult
    public mutating func picked(_ pick: DisplayChoice, isMirroring: Bool?) -> DisplayChoice {
        guard Self.mirroring(for: pick) != nil, let isMirroring else { return current }
        current = Self.choice(isMirroring: isMirroring)
        hasAppliedSavedChoice = true
        store.set(current.rawValue, forKey: Self.key)
        return current
    }

    /// The Mac app looked at the phone's display, as it does every second: `isMirroring` is
    /// what macOS says of it, and nil when the phone has no display. This is how a change made
    /// in System Settings is found. Returns whether the current choice changed.
    ///
    /// A change found on a display counts as the last choice and is saved, but only while that
    /// display is streaming and has had the saved choice applied: a display that has just come
    /// up is extended until then, and that must not overwrite the saved choice. With no
    /// display the current choice goes back to the saved one and nothing is saved, so a
    /// display that is taken down does not overwrite it either.
    @discardableResult
    public mutating func found(isMirroring: Bool?, isStreaming: Bool) -> Bool {
        guard let isMirroring else {
            hasAppliedSavedChoice = false
            let saved = saved
            guard saved != current else { return false }
            current = saved
            return true
        }
        let found = Self.choice(isMirroring: isMirroring)
        guard found != current else { return false }
        current = found
        if isStreaming, hasAppliedSavedChoice { store.set(found.rawValue, forKey: Self.key) }
        return true
    }
}

/// Decides when the Mac tells the phone its choice: whenever the choice differs from the last
/// one this phone was told, and once more after each pick the phone sent, so a pick the Mac
/// did not apply is answered too. Each new phone gets a new rule, and with it the choice as
/// it stands.
public struct DisplayChoiceSendRule {
    /// The choice the phone was last told; nil until it was told one.
    public private(set) var lastSent: DisplayChoice?

    public init() {}

    /// The choice to send now, or nil for "send nothing". `afterPick`: the phone has just
    /// picked a choice and is told what the Mac has now, changed or not.
    public mutating func check(_ choice: DisplayChoice, afterPick: Bool = false) -> DisplayChoice? {
        guard afterPick || choice != lastSent else { return nil }
        lastSent = choice
        return choice
    }
}

/// Decides when the Mac takes the Displays sheet's pictures: at once when the phone asks for
/// them, then a round every `interval` seconds until the phone says stop, and never a round
/// while the one before is still being taken.
///
/// It has no clock of its own. The Mac app asks `startsRound` every `checkEvery` seconds, and
/// at once when the phone's request arrives, with a clock that only counts up. So while a round
/// takes less than about a second and a half, two rounds start at most 2 seconds apart. Each
/// new phone gets a new rule, and with it pictures off.
public struct DisplayPictureRule {
    /// Seconds from the start of one round of pictures to the start of the next.
    public static let interval: TimeInterval = 1
    /// Seconds between two questions from the Mac app's timer.
    public static let checkEvery: TimeInterval = 0.25

    /// Whether the phone asked for pictures and has not said stop since.
    public private(set) var isOn = false
    /// When the last round started, on the caller's clock; nil when the next is due at once.
    private var lastStart: TimeInterval?
    /// Whether a round is being taken.
    public private(set) var isTakingRound = false

    public init() {}

    /// The phone's request: on when its sheet opened, off when it closed. Turning them on makes
    /// a round due at once; a second "on" while they are on changes nothing.
    public mutating func set(on: Bool) {
        guard on != isOn else { return }
        isOn = on
        lastStart = nil
    }

    /// Whether to start a round of pictures at `now`. A yes counts as the start: the caller
    /// takes the pictures and says `roundEnded` when it has them or has failed to.
    public mutating func startsRound(at now: TimeInterval) -> Bool {
        guard isOn, !isTakingRound else { return false }
        if let lastStart, now - lastStart < Self.interval { return false }
        lastStart = now
        isTakingRound = true
        return true
    }

    /// The round that `startsRound` began is over. Returns whether its pictures are still
    /// wanted: not once the phone has said stop.
    @discardableResult
    public mutating func roundEnded() -> Bool {
        isTakingRound = false
        return isOn
    }
}
