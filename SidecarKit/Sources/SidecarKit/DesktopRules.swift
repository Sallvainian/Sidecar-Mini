import Foundation

/// What the Mac app can find out about its desktops, as three questions it answers by asking
/// macOS. The rules below make every decision from the answers, so the tests can give them
/// answers written out by hand and need no Mac.
public struct DesktopSource {
    /// Whether the private Apple function of that name was found when the app looked it up.
    public var hasFunction: (String) -> Bool
    /// macOS's description of every screen's desktops, as `CGSCopyManagedDisplaySpaces` returns
    /// it; nil when it could not be read. The send rule asks only when `hasFunction` said yes
    /// for every name in `DesktopFunctions.required`.
    public var description: () -> [[String: Any]]?
    /// The identifier of the phone's display, and of the display it mirrors (nil when it
    /// mirrors none). Either is nil when macOS gives none.
    public var screen: () -> (identifier: String?, mirrors: String?)

    public init(hasFunction: @escaping (String) -> Bool,
                description: @escaping () -> [[String: Any]]?,
                screen: @escaping () -> (identifier: String?, mirrors: String?)) {
        self.hasFunction = hasFunction
        self.description = description
        self.screen = screen
    }
}

/// The private Apple functions the desktop list needs. No header declares them: the Mac app
/// looks each one up by name while it runs and calls them only when every one was found.
public enum DesktopFunctions {
    /// Gives this app's connection to the window server.
    public static let mainConnection = "CGSMainConnectionID"
    /// Describes every screen's desktops, for a connection.
    public static let copySpaces = "CGSCopyManagedDisplaySpaces"

    public static let required = [mainConnection, copySpaces]

    /// The required functions the source could not find. Empty means all are there.
    public static func missing(in source: DesktopSource) -> [String] {
        required.filter { !source.hasFunction($0) }
    }
}

/// Turns macOS's description of its desktops into the list for the phone.
///
/// The description has one entry per screen: "Display Identifier" (the screen's identifier, or
/// "Main" when all screens share one set of desktops), "Spaces" (that screen's spaces in order)
/// and "Current Space" (the one it shows now). A space has an id under "ManagedSpaceID" or
/// "id64" and a "type": 0 or none is a desktop, 4 is an app in full screen.
public enum DesktopListRule {
    /// One screen's entry in macOS's description, as chosen for the phone's screen.
    struct Entry {
        var entry: [String: Any]
        /// Whether it is the one entry named "Main" that macOS gives while all screens share
        /// one set of desktops, and not a screen's own.
        var isShared: Bool
    }

    /// The entry that holds the desktops of the phone's screen, for the list and for a switch
    /// alike. `screen` is the identifier of the phone's display and `mirrors` that of the
    /// display it mirrors, nil when it mirrors none.
    ///
    /// The entry used is the mirrored display's when the phone mirrors one, otherwise the
    /// phone's own, with upper and lower case counted as the same. When no entry matches and
    /// macOS describes exactly one screen under the name "Main" (case ignored too), that one is
    /// used: with "Displays have separate Spaces" off all screens share its desktops. Otherwise
    /// there is none. A lone entry under another screen's identifier is that screen's alone:
    /// the phone's display may not be described yet, and using it would show the phone another
    /// screen's desktops.
    static func entry(in displays: [[String: Any]], screen: String?, mirrors: String?) -> Entry? {
        let wanted = mirrors ?? screen
        let own = wanted.flatMap { wanted in
            displays.first { ($0["Display Identifier"] as? String)?.caseInsensitiveCompare(wanted) == .orderedSame }
        }
        if let own { return Entry(entry: own, isShared: isSharedEntry(own)) }
        if displays.count == 1, isSharedEntry(displays[0]) { return Entry(entry: displays[0], isShared: true) }
        return nil
    }

    private static func isSharedEntry(_ entry: [String: Any]) -> Bool {
        (entry["Display Identifier"] as? String)?.caseInsensitiveCompare(sharedName) == .orderedSame
    }

    /// The list for the phone, from the entry `entry(in:screen:mirrors:)` chooses; nil when it
    /// chooses none or the entry has no list of spaces.
    ///
    /// The list holds the desktops only, in macOS's order: an app in full screen gets no
    /// entry, and a space with no id is skipped. `current` is the current space when it is one
    /// of those desktops, and nil otherwise.
    public static func list(from displays: [[String: Any]], screen: String?, mirrors: String?) -> DesktopList? {
        entry(in: displays, screen: screen, mirrors: mirrors).flatMap { list(of: $0.entry) }
    }

    /// The list one entry gives; nil when the entry has no list of spaces.
    static func list(of entry: [String: Any]) -> DesktopList? {
        guard let spaces = entry["Spaces"] as? [[String: Any]] else { return nil }
        var ids: [UInt64] = []
        for space in spaces {
            guard let id = id(of: space), isDesktop(space) else { continue }
            ids.append(id)
        }
        let current = (entry["Current Space"] as? [String: Any]).flatMap(id(of:))
        return DesktopList(ids: ids, current: current.flatMap { ids.contains($0) ? $0 : nil })
    }

    /// The "Display Identifier" of the one entry macOS gives while all screens share one set of
    /// desktops.
    private static let sharedName = "Main"

    static func id(of space: [String: Any]) -> UInt64? {
        wholeNumber(space["ManagedSpaceID"]) ?? wholeNumber(space["id64"])
    }

    /// A desktop has type 0 or no type at all. Anything else, such as 4 for an app in full
    /// screen, is not one.
    static func isDesktop(_ space: [String: Any]) -> Bool {
        guard let type = space["type"] else { return true }
        return wholeNumber(type) == 0
    }

    /// macOS gives its numbers as `NSNumber`; nil for anything that is not a whole number of
    /// zero or more.
    private static func wholeNumber(_ value: Any?) -> UInt64? {
        (value as? NSNumber).flatMap { UInt64(exactly: $0) }
    }
}

/// Decides when the Mac sends the phone a desktop list: whenever the list for the phone's
/// screen differs from the last one sent, and never otherwise.
///
/// It has no clock of its own. The Mac app calls `check` every `checkEvery` seconds, and at
/// once when macOS announces a new active desktop, so a change reaches the phone well within
/// one second. Each new phone gets a new rule, and with it the list as it stands.
public struct DesktopSendRule {
    /// Seconds between two checks.
    public static let checkEvery: TimeInterval = 0.5

    /// The list the phone has; nil until one was sent.
    public private(set) var lastSent: DesktopList?

    public init() {}

    /// The list to send now, or nil for "send nothing". There is no third answer: with a
    /// required function missing the description is never asked for, so nothing private is
    /// called, and with no list to be read the phone keeps the last one.
    public mutating func check(_ source: DesktopSource) -> DesktopList? {
        guard DesktopFunctions.missing(in: source).isEmpty, let displays = source.description() else { return nil }
        let screen = source.screen()
        guard let list = DesktopListRule.list(from: displays, screen: screen.identifier, mirrors: screen.mirrors),
              list != lastSent else { return nil }
        lastSent = list
        return list
    }
}
