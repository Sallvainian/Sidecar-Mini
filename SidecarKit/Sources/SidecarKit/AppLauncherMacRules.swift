import Foundation

/// The Mac's decisions for the launcher: which folders it looks through, which of the entries
/// it finds there are listed and under what name, which screen an opened app's window goes to
/// and where on it, and the answer to an open request. The Mac app (`Host/AppLauncher.swift`,
/// `Host/HostController.swift`) asks macOS and does what these say; nothing here touches macOS,
/// so all of it is tested on lists and screen frames written out by hand.
public enum AppLauncherMacRules {
    // MARK: - Which apps

    /// Finder's place. It is in none of the Applications folders and is listed all the same.
    public static let finder = "/System/Library/CoreServices/Finder.app"

    /// The folders the Mac looks through, with all their subfolders: /Applications,
    /// /System/Applications and the user's own Applications folder. `home` is the user's home
    /// folder, such as "/Users/sam".
    public static func folders(home: String) -> [String] {
        let home = home.hasSuffix("/") ? String(home.dropLast()) : home
        return ["/Applications", "/System/Applications", home + "/Applications"]
    }

    /// One entry the Mac's look through its folders found: an app, or an alias or link that
    /// leads to one.
    public struct Found: Equatable, Sendable {
        /// The Applications folder it was found under, one of `folders`; nil for an entry that
        /// is in none of them, which is how Finder is handed in.
        public var folder: String?
        /// Where it was found: "/Applications/Utilities/Terminal.app".
        public var path: String
        /// The app's real place, with every alias and link followed. For an app that is no
        /// link it equals `path`.
        public var realPath: String
        /// The name macOS shows for the app at `realPath`; nil when it gave none.
        public var displayName: String?

        public init(folder: String?, path: String, realPath: String, displayName: String? = nil) {
            self.folder = folder
            self.path = path
            self.realPath = realPath
            self.displayName = displayName
        }
    }

    /// The apps the Mac lists, from the entries it found, in the order it found them:
    ///
    /// 1. An entry found inside an app is skipped: the Mac does not look inside apps.
    /// 2. An entry that leads to something that is no app is skipped.
    /// 3. An alias or link counts as the app it leads to: the listed app's id is its real
    ///    place, and its name is that app's.
    /// 4. Each app is listed once, however many entries lead to it.
    /// 5. An entry in a subfolder is skipped when the app's name contains "uninstall", upper
    ///    and lower case counting as the same. At a folder's top level such an app stays.
    /// 6. Two different apps with one name both stay.
    public static func listed(_ found: [Found]) -> [MacApp] {
        var listed: [MacApp] = []
        var seen: Set<String> = []
        for entry in found {
            guard isApp(entry.realPath) else { continue }
            let below = partsBelowFolder(of: entry)
            // Every part but the last is a folder on the way: none of them may be an app.
            guard !below.dropLast().contains(where: isApp) else { continue }
            let name = name(of: entry)
            let inSubfolder = below.count > 1
            if inSubfolder, name.range(of: "uninstall", options: [.caseInsensitive]) != nil { continue }
            guard seen.insert(entry.realPath).inserted else { continue }
            listed.append(MacApp(id: entry.realPath, name: name))
        }
        return listed
    }

    /// Whether a path leads to an app: its last part ends in ".app" and has a name before it.
    private static func isApp(_ path: String) -> Bool {
        guard let last = path.split(separator: "/", omittingEmptySubsequences: true).last else { return false }
        return isApp(last)
    }

    private static func isApp(_ part: Substring) -> Bool {
        part.count > 4 && part.lowercased().hasSuffix(".app")
    }

    /// The parts of an entry's path below its Applications folder: one for an entry at the
    /// folder's top level, more for one in a subfolder. An entry in no folder has one.
    private static func partsBelowFolder(of entry: Found) -> [Substring] {
        let parts = entry.path.split(separator: "/", omittingEmptySubsequences: true)
        guard let folder = entry.folder else { return Array(parts.suffix(1)) }
        let folderParts = folder.split(separator: "/", omittingEmptySubsequences: true)
        guard parts.count > folderParts.count, Array(parts.prefix(folderParts.count)) == folderParts else {
            return Array(parts.suffix(1))
        }
        return Array(parts.dropFirst(folderParts.count))
    }

    /// The listed name: the name macOS shows for the real app, else the last part of its real
    /// place; either without a ".app" at its end.
    private static func name(of entry: Found) -> String {
        func bare(_ name: String) -> String {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.lowercased().hasSuffix(".app") ? String(trimmed.dropLast(4)) : trimmed
        }
        if let shown = entry.displayName.map(bare), !shown.isEmpty { return shown }
        let last = entry.realPath.split(separator: "/", omittingEmptySubsequences: true).last.map(String.init) ?? entry.realPath
        return bare(last)
    }

    // MARK: - Which screen, and where on it

    /// The screen an app the phone asked for goes to, by macOS's number for it. While the
    /// phone's display is a copy of the main screen (Mirror), the main screen, which the phone
    /// shows. While the Mac draws every screen into the phone's picture (All Displays,
    /// `allDisplays` holding those screens' frames in global screen points), the screen the
    /// pointer is on; with the pointer on none of them, or nowhere, the phone's own display.
    /// Otherwise the phone's own display.
    public static func targetScreen(phoneDisplay: UInt32, mainDisplay: UInt32, isMirror: Bool,
                                    allDisplays: [(id: UInt32, frame: CGRect)]?, pointer: CGPoint?) -> UInt32 {
        if isMirror { return mainDisplay }
        if let allDisplays, let pointer, let under = allDisplays.first(where: { $0.frame.contains(pointer) }) {
            return under.id
        }
        return phoneDisplay
    }

    /// The part of the target screen a window is put in, in global screen points counted from
    /// the main screen's top-left corner, as windows are placed. `usable` is the part macOS
    /// keeps free of the menu bar and the Dock, as AppKit gives it, counted up from the main
    /// screen's bottom edge; `mainScreenHeight` turns it over. With no such part, or an empty
    /// one, the whole screen (`bounds`) is the area.
    public static func targetArea(usable: CGRect?, mainScreenHeight: CGFloat, bounds: CGRect) -> CGRect {
        guard let usable, usable.width > 0, usable.height > 0 else { return bounds }
        return CGRect(x: usable.minX, y: mainScreenHeight - usable.maxY, width: usable.width, height: usable.height)
    }

    /// What is done with an opened app's front window.
    public enum Placement: Equatable, Sendable {
        /// Its middle is in the target area already: it stays where it is.
        case stays
        /// Its top-left corner goes to this point; its size is kept.
        case moves(to: CGPoint)
    }

    /// Where a window with frame `window` goes for a target area `area`, both in global screen
    /// points from the main screen's top-left corner. A window whose middle is in the area
    /// stays. One that fits the area is put in its middle. One wider or taller than the area
    /// goes to the area's top-left corner and keeps its size. With an area that has no width
    /// or no height there is nowhere to put it, and it stays.
    public static func placement(of window: CGRect, in area: CGRect) -> Placement {
        guard area.width > 0, area.height > 0 else { return .stays }
        if area.contains(CGPoint(x: window.midX, y: window.midY)) { return .stays }
        if window.width > area.width || window.height > area.height {
            return .moves(to: area.origin)
        }
        return .moves(to: CGPoint(x: (area.midX - window.width / 2).rounded(), y: (area.midY - window.height / 2).rounded()))
    }

    // MARK: - The answer

    /// What came of an open request.
    public enum Outcome: Equatable, Sendable {
        /// The id is not in the list the phone was last sent: nothing was opened.
        case notInList
        /// macOS could not open the app.
        case openFailed
        /// The app opened or came forward. `windowMoved` says whether its front window is on
        /// the target screen now.
        case opened(windowMoved: Bool)
    }

    /// The Mac's answer to the phone. Only a failure to open is "could not open": an app that
    /// opened and whose window could not be moved counts as opened, and the phone shows
    /// nothing for it.
    public static func result(for id: String, outcome: Outcome) -> AppOpenResult {
        switch outcome {
        case .notInList, .openFailed: AppOpenResult(id: id, opened: false)
        case .opened: AppOpenResult(id: id, opened: true)
        }
    }
}

/// What the Mac has sent one phone of its apps this session, and so which icon goes next and
/// which apps that phone may ask it to open. Each new phone gets a new rule.
///
/// The names go first: no icon is due before a list was sent. Each icon goes once a session,
/// so a second request brings the names again and only the icons of apps not seen before. And
/// no icon goes while more than `FrameDropper.backlogLimit` bytes wait to be sent to the phone,
/// the limit above which pictures are dropped, so the icons never hold the picture up.
public struct AppListSendRule: Sendable {
    public enum Next: Equatable, Sendable {
        /// No icon waits.
        case done
        /// Too much is waiting to be sent: ask again shortly.
        case wait
        /// Send the icon of the app with this id. It is counted as sent from here on.
        case send(String)
    }

    /// The ids in the list last sent: the apps the phone may ask for.
    private var lastList: Set<String> = []
    /// The ids whose icon was handed out with `next`, this session.
    private var sent: Set<String> = []
    /// The ids whose icon still waits, in the order of the lists that brought them.
    public private(set) var waiting: [String] = []

    public init() {}

    /// A list with these apps was sent to the phone: its names. Their icons wait from now on,
    /// except those that went earlier this session or wait already.
    public mutating func listSent(_ apps: [MacApp]) {
        lastList = Set(apps.map(\.id))
        var queued = Set(waiting)
        for app in apps where !sent.contains(app.id) && queued.insert(app.id).inserted {
            waiting.append(app.id)
        }
    }

    /// What to do next about the icons. `unsentBytes` is how much is waiting to be sent to
    /// the phone now.
    public mutating func next(unsentBytes: Int) -> Next {
        guard let id = waiting.first else { return .done }
        guard unsentBytes <= FrameDropper.backlogLimit else { return .wait }
        waiting.removeFirst()
        sent.insert(id)
        return .send(id)
    }

    /// Whether the phone may ask for the app with this id: only one in the list it was last
    /// sent. Before any list, none.
    public func mayOpen(_ id: String) -> Bool {
        lastList.contains(id)
    }
}
