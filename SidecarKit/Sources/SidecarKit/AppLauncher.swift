import Foundation

/// The phone's decisions for the launcher sheet, the sheet the deck's Apps button raises: which
/// apps each of its two sections shows and in what order, what the search keeps, each app's
/// identifier, the wording, what the list area shows while the Mac has not answered, and the
/// Mac's name for the title. The phone's sheet (`Phone/LauncherSheet.swift`) draws what these
/// say and decides nothing itself; the simulator check finds the sheet's parts by the same
/// identifiers.
public enum AppLauncher {
    // MARK: - The two sections

    /// The apps My Apps starts with, in this order. One the Mac did not list is left out.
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

    /// One app in one section: what the sheet draws a cell for.
    public struct Cell: Equatable, Identifiable, Sendable {
        public var section: Section
        public var app: MacApp
        /// The cell's identifier: `myapp-<name>` or `allapp-<name>`, where a second app of the
        /// same name in the same section ends in `-2`, a third in `-3`.
        public var identifier: String

        /// Which cell this is among all the sheet's cells: the section and the app's place on
        /// the Mac. The identifier would not do: an app named "Tool-2" has the same one as a
        /// second "Tool".
        public var id: String { "\(section.rawValue)|\(app.id)" }
        /// What VoiceOver reads for the cell: the app's name and nothing else.
        public var label: String { app.name }
    }

    /// My Apps for a Mac that sent `apps`: the starting apps it has, in the starting order,
    /// with no gap for one it has not. An app is a starting app when its name is one of
    /// `startingApps`, letter for letter; of two apps with one such name the first in the
    /// Mac's order is taken.
    public static func myApps(in apps: [MacApp]) -> [MacApp] {
        startingApps.compactMap { name in apps.first { $0.name == name } }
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
    /// with and without a search.
    public static func cells(of section: Section, in apps: [MacApp], search: String = "") -> [Cell] {
        let shown = section == .myApps ? myApps(in: apps) : allApps(in: apps)
        var seen: [String: Int] = [:]
        let cells = shown.map { app in
            let count = seen[app.name, default: 0] + 1
            seen[app.name] = count
            let identifier = section.cellPrefix + app.name + (count > 1 ? "-\(count)" : "")
            return Cell(section: section, app: app, identifier: identifier)
        }
        return cells.filter { matches($0.app.name, search: search) }
    }

    /// What the list shows for a list from the Mac and the text in the search field.
    public struct Sections: Equatable, Sendable {
        public var myApps: [Cell]
        public var allApps: [Cell]
        /// The text in the search field, without the spaces around it; empty with no search.
        public var search: String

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
    }

    public static func sections(in apps: [MacApp], search: String = "") -> Sections {
        Sections(myApps: cells(of: .myApps, in: apps, search: search),
                 allApps: cells(of: .allApps, in: apps, search: search),
                 search: searchText(search))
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

    /// The sheet's top, from the top of the screen: the fold line, where the deck's room
    /// begins, or `searchingTop` while the search field has the keyboard. On a screen whose
    /// fold line is higher than that, the sheet stays at the fold line.
    public static func sheetTop(foldLine: CGFloat, isSearching: Bool) -> CGFloat {
        isSearching ? min(foldLine, searchingTop) : foldLine
    }
}
