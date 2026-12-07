import Foundation

/// The phone's decisions for the launcher sheet, the sheet the deck's Apps button raises: which
/// apps each of its two sections shows and in what order, what the search keeps, each app's
/// identifier, the wording, what the list area shows while the Mac has not answered, and the
/// Mac's name for the title; and for Edit mode, in which the user changes My Apps, each app's
/// badge, the hint for an empty My Apps, when an app can be dragged to another place, when My
/// Apps' apps slide to their places and whether a tap on an app opens it. The list My Apps is
/// kept in is `MyApps`, below; what a touch on My Apps does in Edit mode is
/// `LauncherSheetLayout.myAppsTouch`. The phone's sheet (`Phone/LauncherSheet.swift`) draws what
/// these say and decides nothing itself; the simulator check finds the sheet's parts by the
/// same identifiers.
public enum AppLauncher {
    // MARK: - The two sections

    /// The apps My Apps starts with, in this order, until the user changes it. One the Mac did
    /// not list is left out.
    public static let startingApps = ["Finder", "Safari", "Google Chrome", "Mail", "Messages", "Notes", "Calendar", "Photos"]

    /// The sheet's two sections, top to bottom.
    public enum Section: String, CaseIterable, Sendable {
        case myApps
        case allApps

        /// The section's title, as the sheet shows it.
        public var title: String {
            switch self {
            case .myApps: "My Apps"
            case .allApps: "All Apps"
            }
        }

        /// The identifier of the section's title.
        public var titleIdentifier: String {
            switch self {
            case .myApps: "launcher-my-apps"
            case .allApps: "launcher-all-apps"
            }
        }

        /// What the identifier of each app in the section begins with.
        public var cellPrefix: String {
            switch self {
            case .myApps: "myapp-"
            case .allApps: "allapp-"
            }
        }
    }

    /// The mark on an app's icon in Edit mode.
    public struct Badge: Equatable, Sendable {
        public enum Kind: Equatable, Sendable {
            /// The red minus on an app in My Apps: a tap takes the app out of My Apps.
            case remove
            /// The green plus on an app in All Apps that is not in My Apps: a tap adds it.
            case add
            /// The grey tick on an app in All Apps that is in My Apps already.
            case added
        }

        public var kind: Kind
        /// `myapp-remove-<name>`, `allapp-add-<name>` or `allapp-added-<name>`, with the same
        /// `-2` for a second app of one name as the cell's own identifier has.
        public var identifier: String
        /// What VoiceOver reads for the badge.
        public var label: String

        /// Whether the badge takes a tap. The tick does not: it only says the app is there.
        public var isButton: Bool { kind != .added }
    }

    /// One app in one section: what the sheet draws a cell for.
    public struct Cell: Equatable, Identifiable, Sendable {
        public var section: Section
        public var app: MacApp
        /// The cell's identifier: `myapp-<name>` or `allapp-<name>`, where a second app of the
        /// same name in the same section ends in `-2`, a third in `-3`.
        public var identifier: String
        /// The badge on the app's icon; nil outside Edit mode.
        public var badge: Badge? = nil

        /// Which cell this is among all the sheet's cells: the section and the app's place on
        /// the Mac. The identifier would not do: an app named "Tool-2" has the same one as a
        /// second "Tool".
        public var id: String { "\(section.rawValue)|\(app.id)" }
        /// What VoiceOver reads for the cell: the app's name and nothing else.
        public var label: String { app.name }
    }

    /// My Apps for a Mac that sent `apps`, on a phone whose My Apps was never changed: the
    /// starting apps it has, in the starting order, with no gap for one it has not. An app is
    /// a starting app when its name is one of `startingApps`, letter for letter; of two apps
    /// with one such name the first in the Mac's order is taken.
    public static func myApps(in apps: [MacApp]) -> [MacApp] {
        MyApps.starting.apps(in: apps)
    }

    /// All Apps for a Mac that sent `apps`: every one of them, A to Z by name with upper and
    /// lower case counting as the same. Apps with one name stay in the Mac's order.
    public static func allApps(in apps: [MacApp]) -> [MacApp] {
        apps.enumerated().sorted { first, second in
            switch first.element.name.compare(second.element.name, options: [.caseInsensitive]) {
            case .orderedAscending: true
            case .orderedDescending: false
            case .orderedSame: first.offset < second.offset
            }
        }.map(\.element)
    }

    /// The cells of one section, in the order the sheet shows them, for the text in the
    /// search field. Each cell's identifier is counted in the whole section, so it is the same
    /// with and without a search. `myApps` is the list My Apps is kept in, the starting list
    /// when none is given. In Edit mode each cell has its badge: a minus in My Apps, and in
    /// All Apps a plus, or a tick on an app that My Apps shows.
    public static func cells(of section: Section, in apps: [MacApp], search: String = "",
                             myApps: MyApps = .starting, isEditing: Bool = false) -> [Cell] {
        let mine = myApps.apps(in: apps)
        let shown = section == .myApps ? mine : allApps(in: apps)
        let inMyApps = Set(mine.map(\.id))
        var seen: [String: Int] = [:]
        let cells = shown.map { app in
            let count = seen[app.name, default: 0] + 1
            seen[app.name] = count
            let name = app.name + (count > 1 ? "-\(count)" : "")
            var cell = Cell(section: section, app: app, identifier: section.cellPrefix + name)
            if isEditing {
                let kind: Badge.Kind = section == .myApps ? .remove : inMyApps.contains(app.id) ? .added : .add
                cell.badge = badge(kind, in: section, appName: app.name, identifierName: name)
            }
            return cell
        }
        return cells.filter { matches($0.app.name, search: search) }
    }

    private static func badge(_ kind: Badge.Kind, in section: Section, appName: String, identifierName: String) -> Badge {
        switch kind {
        case .remove:
            Badge(kind: kind, identifier: "\(section.cellPrefix)remove-\(identifierName)", label: "Remove \(appName) from My Apps")
        case .add:
            Badge(kind: kind, identifier: "\(section.cellPrefix)add-\(identifierName)", label: "Add \(appName) to My Apps")
        case .added:
            Badge(kind: kind, identifier: "\(section.cellPrefix)added-\(identifierName)", label: "\(appName) is in My Apps")
        }
    }

    /// What the list shows for a list from the Mac and the text in the search field.
    public struct Sections: Equatable, Sendable {
        public var myApps: [Cell]
        public var allApps: [Cell]
        /// The text in the search field, without the spaces around it; empty with no search.
        public var search: String
        /// Whether the sheet is in Edit mode.
        public var isEditing = false

        public var isSearching: Bool { !search.isEmpty }

        /// Whether a section shows, title included. With no search both show, My Apps also
        /// with no app in it. While searching, a section with no app that matches hides.
        public func shows(_ section: Section) -> Bool {
            !isSearching || !cells(of: section).isEmpty
        }

        public func cells(of section: Section) -> [Cell] {
            section == .myApps ? myApps : allApps
        }

        /// The line that takes the list's place when no app in either section matches the
        /// search; nil while any does, and with no search.
        public var noMatch: String? {
            isSearching && myApps.isEmpty && allApps.isEmpty ? AppLauncher.noMatch(search: search) : nil
        }

        /// The line under My Apps' title when My Apps shows no app of this Mac: how to fill
        /// it, worded for Edit mode or for outside it. Nil while My Apps shows an app, and
        /// while searching, when a section with no match hides.
        public var myAppsHint: String? {
            guard !isSearching, myApps.isEmpty else { return nil }
            return isEditing ? AppLauncher.myAppsEmptyEditing : AppLauncher.myAppsEmpty
        }

        /// Whether a drag on an app in My Apps moves it to another place: in Edit mode, and
        /// not while the search field holds text.
        public var reorderIsOn: Bool { isEditing && !isSearching }

        /// Whether My Apps' apps slide to their new places when their order changes: in Edit
        /// mode only. Outside it they change place at once, also while the search narrows them.
        public var myAppsSlide: Bool { isEditing }
    }

    public static func sections(in apps: [MacApp], search: String = "", myApps: MyApps = .starting,
                                isEditing: Bool = false) -> Sections {
        Sections(myApps: cells(of: .myApps, in: apps, search: search, myApps: myApps, isEditing: isEditing),
                 allApps: cells(of: .allApps, in: apps, search: search, myApps: myApps, isEditing: isEditing),
                 search: searchText(search), isEditing: isEditing)
    }

    /// Whether a tap on Done closes the sheet: outside Edit mode. In Edit mode it ends Edit
    /// mode and the sheet stays open.
    public static func doneClosesSheet(isEditing: Bool) -> Bool {
        !isEditing
    }

    /// Whether a tap on an app asks the Mac to open it: outside Edit mode. In Edit mode a tap
    /// on an app's icon or name does nothing, in both sections; only its badge takes a tap.
    public static func tapOpensApp(isEditing: Bool) -> Bool {
        !isEditing
    }

    // MARK: - Search

    /// The text the search looks for: what is in the field without the spaces and line ends
    /// around it. Text of spaces only is no search.
    public static func searchText(_ typed: String) -> String {
        typed.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether an app named `name` stays while the search field holds `search`: when the name
    /// contains the text anywhere, upper and lower case counting as the same. With no text
    /// every app stays.
    public static func matches(_ name: String, search: String) -> Bool {
        let text = searchText(search)
        return text.isEmpty || name.range(of: text, options: [.caseInsensitive]) != nil
    }

    // MARK: - Wording

    public static let editTitle = "Edit"
    public static let doneTitle = "Done"
    public static let searchPlaceholder = "Search apps"
    public static let loading = "Loading apps…"
    /// The second line of the no-answer message.
    public static let noAnswerHint = "Its Sidecar Mini may need an update."
    public static let tryAgain = "Try Again"
    /// Under My Apps' title when it shows no app, outside Edit mode.
    public static let myAppsEmpty = "Tap Edit to add apps here."
    /// The same in Edit mode, in a dashed area.
    public static let myAppsEmptyEditing = "Tap + on an app below to add it here."

    /// A name the phone can show: nil for none and for one that is empty or only spaces.
    private static func shown(_ name: String?) -> String? {
        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        return name
    }

    /// The sheet's title: "Apps on" and the Mac's name, or "Apps on Mac" with no name known.
    public static func title(macName: String?) -> String {
        "Apps on \(shown(macName) ?? "Mac")"
    }

    /// The first line of the message for a Mac that sent no list in time.
    public static func noAnswer(macName: String?) -> String {
        "\(shown(macName) ?? "The Mac") sent no apps."
    }

    /// The message for a Mac that answered with an empty list.
    public static func macEmpty(macName: String?) -> String {
        "\(shown(macName) ?? "The Mac") has no apps in its Applications folders."
    }

    /// The line for a search that no app matches. The quotes around the text are curly.
    public static func noMatch(search: String) -> String {
        "No apps match \u{201C}\(searchText(search))\u{201D}."
    }

    /// The note over the Mac picture when the Mac could not open an app. The apostrophe is a
    /// straight one.
    public static func couldntOpen(name: String) -> String {
        "Couldn't open \(name)"
    }

    /// A name for an app the phone knows only by its id, its place on the Mac: the last part
    /// of that place without ".app". "/Applications/Broken App.app" gives "Broken App".
    public static func name(forID id: String) -> String {
        var last = id.split(separator: "/", omittingEmptySubsequences: true).last.map(String.init) ?? id
        if last.lowercased().hasSuffix(".app") { last.removeLast(4) }
        return last.isEmpty ? id : last
    }

    // MARK: - Identifiers

    /// The identifiers the simulator check finds the sheet's controls and messages by. The
    /// sections' titles and the apps have theirs in `Section` and `Cell`.
    public enum Identifier {
        public static let sheet = "launcher-sheet"
        public static let title = "launcher-title"
        public static let edit = "launcher-edit"
        public static let done = "launcher-done"
        public static let search = "launcher-search"
        public static let searchClear = "launcher-search-clear"
        public static let loading = "launcher-loading"
        public static let noAnswer = "launcher-no-answer"
        public static let retry = "launcher-retry"
        public static let macEmpty = "launcher-mac-empty"
        public static let noMatch = "launcher-no-match"
        /// The hint under My Apps' title when it shows no app.
        public static let myAppsEmpty = "launcher-my-apps-empty"
        public static let couldntOpen = "launcher-couldnt-open"
    }

    /// What a simulator build of the phone app writes into each app cell's accessibility
    /// value, so the simulator check can tell an icon from the grey square that holds its
    /// place until it arrives.
    public static func iconReading(hasIcon: Bool) -> String {
        hasIcon ? "icon" : "no icon"
    }

    // MARK: - The list area

    /// What the part of the sheet under the search field shows.
    public enum ListArea: Equatable, Sendable {
        /// Nothing: the Mac was asked a moment ago, and a fast Mac never flashes a spinner.
        case nothing
        /// The spinner and "Loading apps…".
        case loading
        /// "… sent no apps.", the hint under it and Try Again.
        case noAnswer
        /// My Apps and All Apps, or the no-match line.
        case list
        /// "… has no apps in its Applications folders.", with no Try Again.
        case macEmpty

        /// Whether the search field takes touches: only with a list to search.
        public var searchIsOn: Bool { self == .list }
        /// Whether Edit takes touches: only while the list shows.
        public var editIsOn: Bool { self == .list }
    }

    /// How long after the sheet opens the spinner shows, when the Mac has not answered.
    public static let loadingAfter: TimeInterval = 0.3
    /// How long after a request the sheet says the Mac sent no apps.
    public static let noAnswerAfter: TimeInterval = 5

    /// What the list area shows. `apps` is the list the Mac sent for this opening, nil while it
    /// has sent none; `sinceAsking` is how long ago the phone last asked, in seconds;
    /// `askedAgain` says that request was Try Again, after which the spinner shows at once.
    /// A list is shown whenever there is one, however late it came.
    public static func listArea(apps: [MacApp]?, sinceAsking: TimeInterval, askedAgain: Bool) -> ListArea {
        if let apps { return apps.isEmpty ? .macEmpty : .list }
        if sinceAsking >= noAnswerAfter { return .noAnswer }
        if askedAgain || sinceAsking >= loadingAfter { return .loading }
        return .nothing
    }

    /// The moments after a request at which the list area changes by itself while no list has
    /// arrived, in seconds: the phone looks again at each.
    public static func changeTimes(askedAgain: Bool) -> [TimeInterval] {
        askedAgain ? [noAnswerAfter] : [loadingAfter, noAnswerAfter]
    }

    // MARK: - The Mac's name

    /// The Mac's name for the title and the messages; nil when the phone knows none. It is the
    /// name the Mac's app list carried, else the name in the key the session was dialled with,
    /// else, for a connection the Mac opened, the name of the only key the phone knows: with
    /// two keys or more the phone cannot tell which Mac called. An empty name is no name.
    public static func macName(listName: String?, dialledKeyName: String?, connectionOpenedByMac: Bool,
                               knownKeyNames: [String]) -> String? {
        if let name = shown(listName) { return name }
        if connectionOpenedByMac {
            return knownKeyNames.count == 1 ? shown(knownKeyNames[0]) : nil
        }
        return shown(dialledKeyName)
    }
}

/// My Apps, the launcher sheet's top section, as the phone keeps it: one list for every Mac,
/// which the user changes in the sheet's Edit mode. It starts as the eight starting apps.
///
/// An entry is an app's name and, when the user added the app, the app's place on the Mac it
/// was added from. For a Mac's list an entry shows the app at that place; failing that, the
/// first app of its name, in the Mac's order, that no other entry shows. Places are matched
/// for every entry before names, so a name never takes an app another entry owns. That keeps
/// one list working on two Macs, where Safari sits at different places, and keeps two apps
/// named "Tool" apart. An entry the Mac has no app for is hidden and stays in the list, in its
/// place, so the app is back where it was when the Mac lists it again.
public struct MyApps: Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var name: String
        /// The app's id, its place on the Mac it was added from; nil for a starting app.
        public var path: String?

        public init(name: String, path: String? = nil) {
            self.name = name
            self.path = path
        }
    }

    public var entries: [Entry]

    public init(entries: [Entry]) {
        self.entries = entries
    }

    /// The list of a phone whose My Apps was never changed.
    public static let starting = MyApps(entries: AppLauncher.startingApps.map { Entry(name: $0) })

    /// The entries that show an app of a Mac that sent `apps`, in the list's order: each
    /// entry's place in `entries` and the app it shows.
    private func shown(in apps: [MacApp]) -> [(entry: Int, app: MacApp)] {
        var taken: Set<String> = []
        var found: [Int: MacApp] = [:]
        for (index, entry) in entries.enumerated() {
            guard let path = entry.path, !taken.contains(path), let app = apps.first(where: { $0.id == path }) else { continue }
            found[index] = app
            taken.insert(path)
        }
        for (index, entry) in entries.enumerated() where found[index] == nil {
            guard let app = apps.first(where: { $0.name == entry.name && !taken.contains($0.id) }) else { continue }
            found[index] = app
            taken.insert(app.id)
        }
        return entries.indices.compactMap { index in found[index].map { (index, $0) } }
    }

    /// My Apps for a Mac that sent `apps`: the apps of the list that Mac has, in the list's
    /// order, with no gap for one it has not.
    public func apps(in apps: [MacApp]) -> [MacApp] {
        shown(in: apps).map(\.app)
    }

    /// Takes `app` out of My Apps. An app My Apps does not show changes nothing. Returns
    /// whether the list changed.
    @discardableResult
    public mutating func remove(_ app: MacApp, in apps: [MacApp]) -> Bool {
        guard let found = shown(in: apps).first(where: { $0.app.id == app.id }) else { return false }
        entries.remove(at: found.entry)
        return true
    }

    /// Adds `app` at the end of My Apps. An app My Apps shows already is not added a second
    /// time. Returns whether the list changed.
    @discardableResult
    public mutating func add(_ app: MacApp, in apps: [MacApp]) -> Bool {
        let entry = Entry(name: app.name, path: app.id)
        guard !entries.contains(entry), !shown(in: apps).contains(where: { $0.app.id == app.id }) else { return false }
        entries.append(entry)
        return true
    }

    /// Moves `app` to `place` among the apps My Apps shows for this Mac, counted from 0; a
    /// place past the end means the last place. Only the entries that show change places
    /// among themselves: an entry the Mac has no app for stays where it was. Returns whether
    /// the list changed.
    @discardableResult
    public mutating func move(_ app: MacApp, to place: Int, in apps: [MacApp]) -> Bool {
        let shown = shown(in: apps)
        guard let from = shown.firstIndex(where: { $0.app.id == app.id }) else { return false }
        let to = min(max(place, 0), shown.count - 1)
        guard to != from else { return false }
        var order = shown.map { entries[$0.entry] }
        order.insert(order.remove(at: from), at: to)
        for (slot, entry) in zip(shown.map(\.entry), order) {
            entries[slot] = entry
        }
        return true
    }

    /// The list as it would be after `move`: what the sheet draws while an app is held over
    /// a place, before the finger lifts.
    public func moved(_ app: MacApp, to place: Int, in apps: [MacApp]) -> MyApps {
        var list = self
        list.move(app, to: place, in: apps)
        return list
    }
}

/// My Apps and where the phone keeps it between launches. The list is read once, when this is
/// made, and each edit is written to the store in the call that makes it.
///
/// The saved form is the entries as JSON under the setting `myApps`. With no value there, or
/// one that is no such list, My Apps was never changed and is the starting list. A saved list
/// with no entry is a My Apps the user emptied, not the starting list.
public struct MyAppsSetting {
    public static let key = "myApps"

    private let store: SettingsStore
    public private(set) var list: MyApps

    public init(store: SettingsStore) {
        self.store = store
        if let data = store.object(forKey: Self.key) as? Data,
           let entries = try? JSONDecoder().decode([MyApps.Entry].self, from: data) {
            list = MyApps(entries: entries)
        } else {
            list = .starting
        }
    }

    /// `MyApps.remove`, saved. Returns whether the list changed.
    @discardableResult
    public mutating func remove(_ app: MacApp, in apps: [MacApp]) -> Bool {
        let changed = list.remove(app, in: apps)
        return saved(changed)
    }

    /// `MyApps.add`, saved. Returns whether the list changed.
    @discardableResult
    public mutating func add(_ app: MacApp, in apps: [MacApp]) -> Bool {
        let changed = list.add(app, in: apps)
        return saved(changed)
    }

    /// `MyApps.move`, saved. Returns whether the list changed.
    @discardableResult
    public mutating func move(_ app: MacApp, to place: Int, in apps: [MacApp]) -> Bool {
        let changed = list.move(app, to: place, in: apps)
        return saved(changed)
    }

    /// Writes the list as it is now when an edit changed it. An edit that changed nothing
    /// writes nothing. Called once the edit is made: the list is read here.
    private func saved(_ changed: Bool) -> Bool {
        if changed, let data = try? JSONEncoder().encode(list.entries) {
            store.set(data, forKey: Self.key)
        }
        return changed
    }
}

/// When the "Couldn't open …" note shows. The phone tells it of each failure and of a tap on
/// the note, and asks it what shows at a moment; times are seconds on any clock that only
/// runs forward.
public struct AppLauncherNote: Equatable, Sendable {
    /// How long the note shows after the failure it names.
    public static let duration: TimeInterval = 4

    private var name: String?
    private var since: TimeInterval = 0

    public init() {}

    /// The Mac answered that it could not open the app named `name`. A note already showing
    /// is replaced and its time starts again.
    public mutating func failed(name: String, at time: TimeInterval) {
        self.name = name
        since = time
    }

    /// The name in the note at `time`; nil when no note shows: before any failure, once
    /// `duration` has passed since the last one, and after a tap.
    public func shown(at time: TimeInterval) -> String? {
        guard let name, time - since < Self.duration else { return nil }
        return name
    }

    /// The note was tapped: it goes at once.
    public mutating func hide() {
        name = nil
    }
}

/// The launcher sheet's sizes, in points from the sheet's top-left corner, as EXPERIENCE.md,
/// "Layout and Sizes", gives them for the iPhone Duo's 637-pt deck. The phone lays the sheet
/// out from these and the tests compare them with the design, so the two cannot drift apart.
public enum LauncherSheetLayout {
    /// The sheet's content stops this far from its left and right edges.
    public static let sideInset: CGFloat = 16
    public static let grabberSize = CGSize(width: 36, height: 5)
    public static let grabberTop: CGFloat = 6
    /// Edit, the title and Done share one line: its top, and the pills' height.
    public static let headerTop: CGFloat = 16
    public static let pillHeight: CGFloat = 36
    public static let editWidth: CGFloat = 64
    public static let doneWidth: CGFloat = 72
    /// A pill takes touches this high, around its middle.
    public static let pillTouchHeight: CGFloat = 44
    /// The room kept free between a pill and the title.
    public static let titleGap: CGFloat = 12
    public static let searchTop: CGFloat = 64
    public static let searchHeight: CGFloat = 36
    /// The search field takes touches this high, around its middle: the gaps over and under
    /// it count as the field.
    public static let searchTouchHeight: CGFloat = 44
    /// The clear button's touch area inside the search field, at its right end.
    public static let clearSize = CGSize(width: 44, height: 36)
    /// The list starts here and runs to the sheet's bottom.
    public static let listTop: CGFloat = 112
    public static let sectionTitleHeight: CGFloat = 28
    /// Between the last row of My Apps and All Apps' title.
    public static let sectionGap: CGFloat = 8
    /// Apps in a row.
    public static let columns = 7
    public static let cellHeight: CGFloat = 96
    public static let iconSide: CGFloat = 52
    /// From a cell's top to its icon.
    public static let iconTop: CGFloat = 6
    /// From the icon's bottom to the app's name.
    public static let nameGap: CGFloat = 4
    /// The badge on an icon in Edit mode: a circle this wide, its top-left corner this far
    /// left of and above the icon's, and the square around its middle that takes its touch.
    public static let badgeSide: CGFloat = 22
    public static let badgeLeftOfIcon: CGFloat = 8.2
    public static let badgeAboveIcon: CGFloat = 8
    public static let badgeTouchSide: CGFloat = 44
    /// How far a finger on an app in My Apps moves, in Edit mode, before the app is picked
    /// up: a finger that lifts before that made a tap (`myAppsTouch`).
    public static let pickUpDistance: CGFloat = 4
    /// The hint that takes the place of My Apps' apps when it shows none: this far under
    /// the section's title, with this much room under it. Outside Edit mode it is one line
    /// of this height; in Edit mode a dashed area of this height, with this corner.
    public static let emptyTop: CGFloat = 6
    public static let emptyBottom: CGFloat = 8
    public static let emptyLineHeight: CGFloat = 22
    public static let emptyAreaHeight: CGFloat = 72
    public static let emptyAreaCorner: CGFloat = 12
    /// The sheet's top, from the top of the screen, while the search field has the keyboard.
    public static let searchingTop: CGFloat = 60
    /// The "Couldn't open" note: its height, how far its bottom is above the fold line, and how
    /// far around it a touch still counts as on it.
    public static let noteHeight: CGFloat = 40
    public static let noteAboveFold: CGFloat = 12
    public static let noteTouchMargin: CGFloat = 4

    /// An app's cell is a seventh of the room between the side insets: 86.4 pt on a 637-pt sheet.
    public static func cellWidth(sheetWidth: CGFloat) -> CGFloat {
        max(0, sheetWidth - sideInset * 2) / CGFloat(columns)
    }

    /// The widest the title is drawn: what is left between Edit and Done when both sides keep
    /// the room of the wider pill, 437 pt on a 637-pt sheet. A longer title ends with "…".
    public static func titleWidth(sheetWidth: CGFloat) -> CGFloat {
        max(0, sheetWidth - 2 * (sideInset + max(editWidth, doneWidth) + titleGap))
    }

    public static func editFrame() -> CGRect {
        CGRect(x: sideInset, y: headerTop, width: editWidth, height: pillHeight)
    }

    public static func doneFrame(sheetWidth: CGFloat) -> CGRect {
        CGRect(x: sheetWidth - sideInset - doneWidth, y: headerTop, width: doneWidth, height: pillHeight)
    }

    public static func titleFrame(sheetWidth: CGFloat) -> CGRect {
        let width = titleWidth(sheetWidth: sheetWidth)
        return CGRect(x: (sheetWidth - width) / 2, y: headerTop, width: width, height: pillHeight)
    }

    public static func grabberFrame(sheetWidth: CGFloat) -> CGRect {
        CGRect(x: (sheetWidth - grabberSize.width) / 2, y: grabberTop, width: grabberSize.width, height: grabberSize.height)
    }

    /// The search field: 605 × 36 on a 637-pt sheet.
    public static func searchFrame(sheetWidth: CGFloat) -> CGRect {
        CGRect(x: sideInset, y: searchTop, width: max(0, sheetWidth - sideInset * 2), height: searchHeight)
    }

    /// The list's room in a sheet of this size.
    public static func listFrame(sheet: CGSize) -> CGRect {
        CGRect(x: 0, y: listTop, width: sheet.width, height: max(0, sheet.height - listTop))
    }

    /// How many rows a section needs for `count` apps: 154 apps make 22.
    public static func rows(for count: Int) -> Int {
        count <= 0 ? 0 : (count + columns - 1) / columns
    }

    /// Where the cell at `index` of a section is, counted from the sheet's left edge and from
    /// the top of the section's first row.
    public static func cellFrame(at index: Int, sheetWidth: CGFloat) -> CGRect {
        let width = cellWidth(sheetWidth: sheetWidth)
        return CGRect(x: sideInset + CGFloat(index % columns) * width, y: CGFloat(index / columns) * cellHeight,
                      width: width, height: cellHeight)
    }

    /// The badge's circle, counted from the top-left corner of its app's cell: 22 × 22 on the
    /// icon's top-left corner, which puts its top 2 pt above the cell.
    public static func badgeFrame(cellWidth: CGFloat) -> CGRect {
        CGRect(x: (cellWidth - iconSide) / 2 - badgeLeftOfIcon, y: iconTop - badgeAboveIcon, width: badgeSide, height: badgeSide)
    }

    /// Where a touch counts as on the badge, counted like `badgeFrame`: 44 × 44 around the
    /// circle's middle. The middle of the icon is just outside it.
    public static func badgeTouchFrame(cellWidth: CGFloat) -> CGRect {
        let reach = (badgeTouchSide - badgeSide) / 2
        return badgeFrame(cellWidth: cellWidth).insetBy(dx: -reach, dy: -reach)
    }

    /// The hint for a My Apps with no app, counted from the sheet's left edge and from the
    /// bottom of the section's title: 605 × 72 on a 637-pt sheet in Edit mode, where it is a
    /// dashed area, and one line of the same width outside it.
    public static func emptyFrame(sheetWidth: CGFloat, isEditing: Bool) -> CGRect {
        CGRect(x: sideInset, y: emptyTop, width: max(0, sheetWidth - sideInset * 2),
               height: isEditing ? emptyAreaHeight : emptyLineHeight)
    }

    /// Which cell of a section with `count` apps a point is on, counted like `cellFrame`: x
    /// from the sheet's left edge, y from the top of the section's first row. Nil off the
    /// cells, also in the empty room after the last one.
    public static func cell(at point: CGPoint, count: Int, sheetWidth: CGFloat) -> Int? {
        let width = cellWidth(sheetWidth: sheetWidth)
        guard count > 0, width > 0, point.y >= 0, point.x >= sideInset else { return nil }
        let column = Int((point.x - sideInset) / width), row = Int(point.y / cellHeight)
        let index = row * columns + column
        return column < columns && index < count ? index : nil
    }

    /// The place in My Apps a dragged app lands at when the finger lifts at `point`, counted
    /// like `cell(at:)`, for a My Apps of `count` apps: the place of the cell under the
    /// finger, and the last place in the empty room after the last app. Nil outside My Apps'
    /// rows, above, below and beside them: there the app returns to where it was.
    public static func myAppsPlace(at point: CGPoint, count: Int, sheetWidth: CGFloat) -> Int? {
        let width = cellWidth(sheetWidth: sheetWidth)
        guard count > 0, width > 0, point.y >= 0, point.y < CGFloat(rows(for: count)) * cellHeight,
              point.x >= sideInset, point.x < sheetWidth - sideInset else { return nil }
        let column = min(Int((point.x - sideInset) / width), columns - 1), row = Int(point.y / cellHeight)
        return min(row * columns + column, count - 1)
    }

    /// Which app's minus badge a point of My Apps is on, in a My Apps of `count` apps: the
    /// place of the cell whose badge's touch square (`badgeTouchFrame`) holds the point,
    /// counted like `cell(at:)`. Nil off every such square. A square reaches 13 pt above its
    /// cell and 2 pt left of it, so the point may lie on the cell above or on the cell to the
    /// left, or off every cell. No two squares share a point.
    public static func myAppsMinus(at point: CGPoint, count: Int, sheetWidth: CGFloat) -> Int? {
        let width = cellWidth(sheetWidth: sheetWidth)
        guard count > 0, width > 0 else { return nil }
        let square = badgeTouchFrame(cellWidth: width)
        return (0..<count).first { index in
            let cell = cellFrame(at: index, sheetWidth: sheetWidth)
            return square.offsetBy(dx: cell.minX, dy: cell.minY).contains(point)
        }
    }

    /// What a touch on My Apps does while apps can be dragged (`AppLauncher.Sections.reorderIsOn`).
    public enum MyAppsTouch: Equatable, Sendable {
        /// The touch is not My Apps' to take: it began off every cell. It goes to what lies
        /// there: the part of a minus badge's square that is off every cell, which is that
        /// badge's button, or the list, which scrolls.
        case notTaken
        /// It began on a cell, has not moved `pickUpDistance` and has not lifted: nothing yet.
        case undecided
        /// It moved `pickUpDistance`: the app of the cell at this place, the cell it began on,
        /// is picked up and follows the finger.
        case pickUp(Int)
        /// It lifted before that, having begun in the minus badge's square of the cell at this
        /// place: that app leaves My Apps.
        case remove(Int)
        /// It lifted before that, having begun on a cell away from every minus: nothing happens.
        case nothing
    }

    /// The one rule for a touch on My Apps while apps can be dragged. `began` is where the
    /// finger came down, counted like `cell(at:)`; `moved` how far the finger now is from
    /// there; `lifted` whether it has left the screen; `count` how many apps My Apps shows.
    ///
    /// A touch that begins on a cell and moves `pickUpDistance` picks that cell's app up,
    /// wherever on the cell it began: the part under a minus badge's 44 × 44 square too, also
    /// the square of the cell below or beside it. One that lifts before that is a tap: on the
    /// minus whose square holds the point where it began, and on nothing otherwise. So a minus
    /// keeps its 44 × 44, and a drag that starts on the icon's top-left quarter moves the app
    /// instead of scrolling the list. A touch that begins off every cell is not taken.
    public static func myAppsTouch(began: CGPoint, moved: CGFloat, lifted: Bool, count: Int, sheetWidth: CGFloat) -> MyAppsTouch {
        guard let onCell = cell(at: began, count: count, sheetWidth: sheetWidth) else { return .notTaken }
        if moved >= pickUpDistance { return .pickUp(onCell) }
        guard lifted else { return .undecided }
        if let minus = myAppsMinus(at: began, count: count, sheetWidth: sheetWidth) { return .remove(minus) }
        return .nothing
    }

    /// The sheet's top, from the top of the screen: the fold line, where the deck's room
    /// begins, or `searchingTop` while the search field has the keyboard. On a screen whose
    /// fold line is higher than that, the sheet stays at the fold line.
    public static func sheetTop(foldLine: CGFloat, isSearching: Bool) -> CGFloat {
        isSearching ? min(foldLine, searchingTop) : foldLine
    }
}
