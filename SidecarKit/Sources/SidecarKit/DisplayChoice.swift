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
/// The Mac app asks macOS to mirror or not and, for All Displays, starts drawing every screen
/// into the phone's picture. Then it asks macOS what the phone's display does, looks whether
/// it is drawing every screen, and hands both answers to this rule. So the current choice is
/// always what is really so, never what was asked for: a pick that was not applied leaves the
/// choice as it was.
///
/// The rule calls nothing itself, and the tests give it answers written out by hand and a
/// settings store of their own, so they need no Mac.
public struct DisplayChoiceRule {
    /// The key the last choice is kept under between launches, as the choice's raw value.
    public static let key = "displayChoice"
    /// The key of the Mirror switch that builds before the Displays sheet kept: true for
    /// "Mirror of Main Display". Read only when nothing usable is under `key`; never written.
    public static let oldMirrorKey = "mirror"

    /// An item of the Mac menu's "Use As", in the menu's order.
    public enum MenuItem: String, CaseIterable, Sendable {
        case extendedDisplay, mirrorOfMainDisplay, allDisplays

        public var title: String {
            switch self {
            case .extendedDisplay: "Extended Display"
            case .mirrorOfMainDisplay: "Mirror of Main Display"
            case .allDisplays: "All Displays"
            }
        }
    }

    private let store: SettingsStore
    /// The choice the Mac has now. While the phone has a display it is what macOS last said of
    /// that display, together with whether the Mac was drawing every screen; with no display
    /// it is the saved choice, the one the next display gets.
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
    /// is on, External Display otherwise.
    public static func saved(in store: SettingsStore) -> DisplayChoice {
        if let text = store.object(forKey: key) as? String, let choice = DisplayChoice(rawValue: text) {
            return choice
        }
        return choice(isMirroring: store.object(forKey: oldMirrorKey) as? Bool ?? false)
    }

    /// The choice to apply to a new display, read afresh from the store.
    public var saved: DisplayChoice { Self.saved(in: store) }

    // MARK: Choices and macOS

    /// What a choice asks of macOS for the phone's display: true to mirror the Mac's main
    /// display, false to mirror none. All Displays asks for none too: the phone's display
    /// stays an extra screen, one of the screens the picture then shows.
    public static func mirroring(for choice: DisplayChoice) -> Bool {
        switch choice {
        case .builtIn: true
        case .external, .all: false
        }
    }

    /// The choice the two answers name. `isMirroring`: macOS says the phone's display mirrors
    /// another. `showsAll`: the Mac is drawing every screen into the phone's picture. Built-in
    /// Display while the display mirrors, whatever the Mac draws; otherwise All Displays while
    /// the Mac draws every screen, and External Display while it does not.
    public static func choice(isMirroring: Bool, showsAll: Bool = false) -> DisplayChoice {
        if isMirroring { return .builtIn }
        return showsAll ? .all : .external
    }

    // MARK: What the Mac app does for All Displays

    /// Whether the Mac app starts drawing every screen for a choice it is applying, a pick or
    /// the saved choice on a new display: for All Displays only, and only once macOS says the
    /// phone's display mirrors none (`isMirroring`; nil with no display), because the picture
    /// of every screen needs the phone's display to stay an extra screen.
    public static func drawsEveryScreen(for choice: DisplayChoice, isMirroring: Bool?) -> Bool {
        choice == .all && isMirroring == false
    }

    /// All Displays was picked and the Mac is not drawing every screen: what the Mac app asks
    /// of macOS then, so that the choice before the pick stands again. It asked macOS to
    /// mirror nothing before it tried, so after Built-in Display it asks macOS to mirror again.
    public static func mirroringAfterAllDisplaysDidNotStart(previous: DisplayChoice) -> Bool {
        mirroring(for: previous)
    }

    // MARK: The Mac menu

    /// The "Use As" item that shows a choice as picked.
    public static func menuItem(for choice: DisplayChoice) -> MenuItem {
        switch choice {
        case .builtIn: .mirrorOfMainDisplay
        case .external: .extendedDisplay
        case .all: .allDisplays
        }
    }

    /// The choice a "Use As" item picks.
    public static func choice(for item: MenuItem) -> DisplayChoice {
        switch item {
        case .mirrorOfMainDisplay: .builtIn
        case .extendedDisplay: .external
        case .allDisplays: .all
        }
    }

    // MARK: What happened

    /// A display has just come up for the phone and the saved choice was applied to it.
    /// `isMirroring` is what macOS says of that display afterwards, and `showsAll` whether the
    /// Mac is drawing every screen now. The answers become the current choice and are not
    /// saved: if the saved choice was not applied this once, as when a saved All Displays did
    /// not start, the next display still gets it.
    @discardableResult
    public mutating func appliedSavedChoice(isMirroring: Bool, showsAll: Bool = false) -> DisplayChoice {
        current = Self.choice(isMirroring: isMirroring, showsAll: showsAll)
        hasAppliedSavedChoice = true
        return current
    }

    /// The phone's sheet or the Mac menu picked a choice. `isMirroring` is what macOS says of
    /// the phone's display after the Mac app applied the pick, and nil when the phone has no
    /// display to apply it to. `showsAll` is whether the Mac is drawing every screen after it.
    ///
    /// The two answers become the current choice, which is saved: the pick when it was
    /// applied, the previous choice when it was not. For All Displays that takes the Mac app
    /// putting things back first: it asked macOS to mirror nothing before it tried to draw
    /// every screen, so when the drawing did not start and the previous choice was Built-in
    /// Display it asks macOS to mirror again, and only then asks what the display does. With
    /// no display nothing changes and nothing is saved. Returns the current choice, which the
    /// phone is told either way.
    @discardableResult
    public mutating func picked(_ pick: DisplayChoice, isMirroring: Bool?, showsAll: Bool = false) -> DisplayChoice {
        guard let isMirroring else { return current }
        current = Self.choice(isMirroring: isMirroring, showsAll: showsAll)
        hasAppliedSavedChoice = true
        store.set(current.rawValue, forKey: Self.key)
        return current
    }

    /// The Mac app looked at the phone's display, as it does every second: `isMirroring` is
    /// what macOS says of it, and nil when the phone has no display; `showsAll` is whether the
    /// Mac is drawing every screen. This is how a change made in System Settings is found.
    /// Returns whether the current choice changed.
    ///
    /// A change found on a display counts as the last choice and is saved, but only while that
    /// display is streaming and has had the saved choice applied: a display that has just come
    /// up is extended until then, and that must not overwrite the saved choice. With no
    /// display the current choice goes back to the saved one and nothing is saved, so a
    /// display that is taken down does not overwrite it either.
    ///
    /// One change found is not saved: All Displays that turned into External Display. Nobody
    /// chose that; the Mac stopped drawing every screen by itself, and the next display gets
    /// All Displays again.
    @discardableResult
    public mutating func found(isMirroring: Bool?, showsAll: Bool = false, isStreaming: Bool) -> Bool {
        guard let isMirroring else {
            hasAppliedSavedChoice = false
            let saved = saved
            guard saved != current else { return false }
            current = saved
            return true
        }
        let found = Self.choice(isMirroring: isMirroring, showsAll: showsAll)
        guard found != current else { return false }
        let stoppedByItself = current == .all && found == .external
        current = found
        if isStreaming, hasAppliedSavedChoice, !stoppedByItself { store.set(found.rawValue, forKey: Self.key) }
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

/// Decides when the Mac takes the Displays sheet's pictures, and which: at once when the phone
/// asks for them, then a round every `interval` seconds until the phone says stop, and never a
/// round while the one before is still being taken. Each round holds a picture for every
/// choice of the sheet (`roundPictures`).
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
    /// The pictures one round holds, by the choice each is shown under, in the order the Mac
    /// sends them: the main display for Built-in Display, the phone's display for External
    /// Display, and all screens together for All Displays, which is put together from the
    /// round's other pictures and so comes last.
    public static let roundPictures: [DisplayChoice] = [.builtIn, .external, .all]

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
