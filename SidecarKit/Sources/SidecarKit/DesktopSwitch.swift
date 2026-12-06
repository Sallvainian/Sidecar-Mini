import Foundation

/// How the Mac goes to the desktop the phone asked for: by pressing Control-Left or
/// Control-Right, macOS's own shortcut for "the desktop one to the left or right", as often as
/// the desktop is places away. The Mac app sends the presses and decides nothing; every number
/// is here, where the tests can check it without a Mac.
///
/// UNVERIFIED on a real Mac: that the shortcut switches the desktops of the screen the pointer
/// is on, that an app in full screen counts as one press, and how fast macOS takes repeated
/// presses. With the shortcut turned off in System Settings, or set to other keys, no press is
/// sent (`DesktopShortcutRule`); the phone then keeps showing the desktop the Mac reports.
public struct DesktopSwitchPlan: Equatable, Sendable {
    public enum Direction: Equatable, Sendable {
        case left, right
    }

    public var direction: Direction
    /// How many times the shortcut is pressed: one for each place between the current space
    /// and the desktop asked for. At least 1.
    public var presses: Int
    /// Whether the Mac's pointer must be on the phone's screen (or the screen it mirrors)
    /// before the first press: true when that screen has desktops of its own, because the
    /// shortcut then switches only the screen the pointer is on. False when all screens share
    /// one set of desktops: they all switch together wherever the pointer is.
    public var bringsPointerOver: Bool

    public init(direction: Direction, presses: Int, bringsPointerOver: Bool) {
        self.direction = direction
        self.presses = presses
        self.bringsPointerOver = bringsPointerOver
    }

    /// Seconds between two presses when there are few of them.
    public static let pressGap: TimeInterval = 0.1
    /// The last press is due no later than this many seconds after the first, however many
    /// there are, so the Mac is on its way to the desktop well within one second.
    public static let lastPressBy: TimeInterval = 0.9

    /// When each press is due, in seconds after the request: the first at once, the others
    /// `pressGap` apart, or closer together when that would put the last after `lastPressBy`.
    public var dueTimes: [TimeInterval] {
        guard presses > 1 else { return presses == 1 ? [0] : [] }
        let gap = min(Self.pressGap, Self.lastPressBy / Double(presses - 1))
        return (0..<presses).map { min(Double($0) * gap, Self.lastPressBy) }
    }

    /// The arrow key of one press.
    public var keyCode: UInt16 {
        direction == .left ? MacKey.leftArrow : MacKey.rightArrow
    }

    /// What a press carries with the arrow key: Control, and the function flag. No Fn key is
    /// held: macOS sets that flag on every press of a real arrow key, so a press without it is
    /// not what Control and an arrow key make. UNVERIFIED on a real Mac: whether macOS takes a
    /// press without the flag for its desktop shortcut.
    public static let modifiers: KeyModifiers = [.control, .function]

    /// One half of a press, for the Mac app to post: the arrow key with `modifiers`, going down
    /// or coming up. A press is the two in turn.
    public func key(isDown: Bool) -> KeyEvent {
        KeyEvent(keyCode: keyCode, isDown: isDown, modifiers: Self.modifiers)
    }
}

/// Decides what the Mac does with a desktop request, afresh for each one, from what macOS says
/// about its desktops at that moment.
public enum DesktopSwitchRule {
    /// The plan that takes the phone's screen to the desktop `request` names, or nil when the
    /// Mac must send no key.
    ///
    /// The screen's entry is the one the desktop list is made from
    /// (`DesktopListRule.entry`). The desktop must be in that list now: the phone may still
    /// hold an older one. Places are counted in the entry's whole "Spaces" array, apps in full
    /// screen included, from the current space to the desktop: further right in the array is
    /// Control-Right. So the plan also starts from an app in full screen, and an app in full
    /// screen in between is one press more.
    ///
    /// Nil when the desktop is the current space, is not one of the screen's desktops (unknown,
    /// an app in full screen, another screen's), when there is no current space, when the
    /// phone's screen is not described or macOS's description cannot be read, and when a
    /// required private function is missing: then the description is never asked for.
    public static func plan(for request: DesktopRequest, from source: DesktopSource) -> DesktopSwitchPlan? {
        guard DesktopFunctions.missing(in: source).isEmpty, let displays = source.description() else { return nil }
        let screen = source.screen()
        guard let chosen = DesktopListRule.entry(in: displays, screen: screen.identifier, mirrors: screen.mirrors),
              let list = DesktopListRule.list(of: chosen.entry), list.ids.contains(request.id),
              let spaces = chosen.entry["Spaces"] as? [[String: Any]],
              let current = (chosen.entry["Current Space"] as? [String: Any]).flatMap(DesktopListRule.id(of:)),
              let from = spaces.firstIndex(where: { DesktopListRule.id(of: $0) == current }),
              let to = spaces.firstIndex(where: { DesktopListRule.id(of: $0) == request.id && DesktopListRule.isDesktop($0) }),
              from != to else { return nil }
        return DesktopSwitchPlan(direction: to > from ? .right : .left, presses: abs(to - from),
                                 bringsPointerOver: !chosen.isShared)
    }
}

/// Whether macOS's own shortcut for "the desktop one to the left or right" is on and still
/// Control with that arrow key, as macOS's keyboard-shortcut settings have it. When it is not,
/// a press would switch nothing: it would go on to the app in front, where Control and an arrow
/// key move the text cursor to the end of its line. So the Mac app sends no press then.
///
/// The settings are the dictionary `key` in the settings domain `domain`. The Mac app reads
/// it and decides nothing. Entry "79" is the shortcut to the left and "81" the one to the
/// right. Apple documents neither number: both are in the settings file of macOS 27, each as
/// `{ enabled = 1; }`, and are the numbers others have written down for these two shortcuts.
/// UNVERIFIED on a real Mac: that unticking a shortcut in System Settings writes `enabled = 0`
/// to its entry, that setting other keys writes them as read here, and that the Mac app sees a
/// change without being started again.
public enum DesktopShortcutRule {
    /// macOS's settings domain for its own keyboard shortcuts.
    public static let domain = "com.apple.symbolichotkeys"
    /// The dictionary in `domain` that holds one entry for each shortcut.
    public static let key = "AppleSymbolicHotKeys"

    /// The name of the entry for the shortcut that goes one desktop that way.
    public static func entry(for direction: DesktopSwitchPlan.Direction) -> String {
        direction == .left ? "79" : "81"
    }

    /// Shift, Control, Option and Command as macOS numbers them in a shortcut's entry.
    private static let shift = 1 << 17, control = 1 << 18, option = 1 << 19, command = 1 << 20

    /// False only when the settings say plainly that the shortcut is off, or that it is set to
    /// a key other than that arrow key or to modifier keys other than Control alone. True in
    /// every other case: no settings, no entry (macOS's default is on, with Control), an entry
    /// that names no keys, and an entry in a shape this does not know. So a Mac whose settings
    /// cannot be read switches desktops as if they were never changed.
    ///
    /// An entry is `enabled` (0 or 1) and, when keys are named, `value` with `parameters`:
    /// a character code, the key code and the modifier keys, in that order.
    public static func isOn(_ direction: DesktopSwitchPlan.Direction, in hotKeys: [String: Any]?) -> Bool {
        guard let entry = hotKeys?[entry(for: direction)] as? [String: Any] else { return true }
        if let enabled = entry["enabled"] as? Bool, !enabled { return false }
        if let enabled = entry["enabled"] as? Int, enabled == 0 { return false }
        guard let value = entry["value"] as? [String: Any],
              let parameters = value["parameters"] as? [Int], parameters.count >= 3 else { return true }
        let arrow = Int(direction == .left ? MacKey.leftArrow : MacKey.rightArrow)
        return parameters[1] == arrow && parameters[2] & (shift | control | option | command) == control
    }
}
