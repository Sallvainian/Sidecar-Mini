import CoreGraphics
import XCTest
@testable import SidecarKit

/// The phone's decisions for the launcher sheet: the two sections and their order, the search,
/// the identifiers, the wording, what the list area shows while the Mac has not answered, the
/// Mac's name, the "Couldn't open" note's time and the sheet's sizes; and for Edit mode the
/// list My Apps is kept in, its edits and its saved form, the badges, the hint for an empty My
/// Apps, when an app can be dragged, which place is under a finger, what a touch on My Apps
/// does, when My Apps' apps slide and whether a tap on an app opens it.
final class AppLauncherTests: XCTestCase {
    /// A settings store of the test's own, so no test reads or writes the Mac's settings.
    private final class TestStore: SettingsStore {
        var values: [String: Any] = [:]
        /// Every key written, oldest first.
        var writes: [String] = []
        func object(forKey defaultName: String) -> Any? { values[defaultName] }
        func set(_ value: Any?, forKey defaultName: String) {
            values[defaultName] = value
            writes.append(defaultName)
        }
    }

    private func app(_ name: String, in folder: String = "/Applications") -> MacApp {
        MacApp(id: "\(folder)/\(name).app", name: name)
    }

    /// A Mac's list holding all eight starting apps among others, out of order.
    private var eightAndMore: [MacApp] {
        [app("Xcode"), app("Photos", in: "/System/Applications"), app("Notes", in: "/System/Applications"),
         app("Google Chrome"), app("Calculator", in: "/System/Applications"),
         MacApp(id: "/System/Library/CoreServices/Finder.app", name: "Finder"),
         app("Messages", in: "/System/Applications"), app("Calendar", in: "/System/Applications"),
         app("Mail", in: "/System/Applications"), app("Safari"), app("App Store", in: "/System/Applications")]
    }

    private let three = [MacApp(id: "/Applications/safari.app", name: "safari"),
                         MacApp(id: "/System/Applications/Calculator.app", name: "Calculator"),
                         MacApp(id: "/System/Applications/App Store.app", name: "App Store")]

    // MARK: - My Apps

    /// E06-REQ-22: with all eight starting apps on the Mac, My Apps holds them in the starting
    /// order, whatever order the Mac sent them in.
    func testMyAppsStartsWithTheEightStartingAppsInOrder() {
        XCTAssertEqual(AppLauncher.startingApps,
                       ["Finder", "Safari", "Google Chrome", "Mail", "Messages", "Notes", "Calendar", "Photos"])
        XCTAssertEqual(AppLauncher.myApps(in: eightAndMore).map(\.name), AppLauncher.startingApps)
        XCTAssertEqual(AppLauncher.myApps(in: eightAndMore.reversed()).map(\.name), AppLauncher.startingApps)
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: eightAndMore).map(\.identifier),
                       ["myapp-Finder", "myapp-Safari", "myapp-Google Chrome", "myapp-Mail", "myapp-Messages",
                        "myapp-Notes", "myapp-Calendar", "myapp-Photos"])
        // The app, id and all, is the Mac's own entry.
        XCTAssertEqual(AppLauncher.myApps(in: eightAndMore).first, MacApp(id: "/System/Library/CoreServices/Finder.app", name: "Finder"))
    }

    /// E06-REQ-23: a starting app the Mac did not list is left out, with no gap; with none of
    /// them My Apps is empty.
    func testAStartingAppTheMacDoesNotHaveIsLeftOut() {
        let withoutChrome = eightAndMore.filter { $0.name != "Google Chrome" }
        XCTAssertEqual(AppLauncher.myApps(in: withoutChrome).map(\.name),
                       ["Finder", "Safari", "Mail", "Messages", "Notes", "Calendar", "Photos"])
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: withoutChrome).count, 7)
        XCTAssertEqual(AppLauncher.myApps(in: [app("Xcode"), app("Calculator")]), [])
        XCTAssertEqual(AppLauncher.myApps(in: []), [])
        // A name that only looks like a starting app is not one.
        XCTAssertEqual(AppLauncher.myApps(in: [app("safari"), app("Mail Merge"), app("Notes 2")]), [])
        // Of two apps with a starting app's name, the first in the Mac's order is taken, once.
        let twoSafaris = [app("Safari", in: "/Applications/Old"), app("Safari")]
        XCTAssertEqual(AppLauncher.myApps(in: twoSafaris).map(\.id), ["/Applications/Old/Safari.app"])
    }

    // MARK: - All Apps

    /// E06-REQ-06: All Apps is A to Z by name, upper and lower case counting as the same, and
    /// also holds the apps that are in My Apps.
    func testAllAppsIsInAlphabeticalOrderIgnoringCase() {
        XCTAssertEqual(AppLauncher.allApps(in: three).map(\.name), ["App Store", "Calculator", "safari"])
        XCTAssertEqual(AppLauncher.allApps(in: three.reversed()).map(\.name), ["App Store", "Calculator", "safari"])
        XCTAssertEqual(AppLauncher.cells(of: .allApps, in: three).map(\.identifier),
                       ["allapp-App Store", "allapp-Calculator", "allapp-safari"])
        let all = AppLauncher.allApps(in: eightAndMore).map(\.name)
        XCTAssertEqual(all, ["App Store", "Calculator", "Calendar", "Finder", "Google Chrome", "Mail", "Messages",
                             "Notes", "Photos", "Safari", "Xcode"])
        XCTAssertEqual(AppLauncher.allApps(in: [app("iTerm"), app("Zoom"), app("Books"), app("automator")]).map(\.name),
                       ["automator", "Books", "iTerm", "Zoom"])
        XCTAssertEqual(AppLauncher.allApps(in: []), [])
    }

    /// E06-REQ-06, -15: two apps with one name both stay, in the Mac's order, and the second
    /// one's identifier ends in `-2`.
    func testTwoAppsWithOneNameBothStayInTheMacsOrder() {
        let first = MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool")
        let second = MacApp(id: "/Applications/Other/Tool.app", name: "Tool")
        let third = MacApp(id: "/Applications/tool.app", name: "tool")
        let apps = [first, app("Zebra"), second, app("Apple"), third]
        let cells = AppLauncher.cells(of: .allApps, in: apps)
        XCTAssertEqual(cells.map(\.app.id), ["/Applications/Apple.app", first.id, second.id, third.id, "/Applications/Zebra.app"])
        XCTAssertEqual(cells.map(\.identifier), ["allapp-Apple", "allapp-Tool", "allapp-Tool-2", "allapp-tool", "allapp-Zebra"])
        XCTAssertEqual(cells.map(\.label), ["Apple", "Tool", "Tool", "tool", "Zebra"], "the label is the name alone")
        XCTAssertEqual(Set(cells.map(\.id)).count, cells.count, "every cell has an identifier of its own")
        // The other way round on the Mac, the other way round in the sheet.
        XCTAssertEqual(AppLauncher.cells(of: .allApps, in: [second, first]).map(\.app.id), [second.id, first.id])
        // Three of a name: -2 and -3.
        let threeTools = [first, second, MacApp(id: "/Users/sam/Applications/Tool.app", name: "Tool")]
        XCTAssertEqual(AppLauncher.cells(of: .allApps, in: threeTools).map(\.identifier), ["allapp-Tool", "allapp-Tool-2", "allapp-Tool-3"])
    }

    /// E06-REQ-15: the sections' titles and identifiers, and what an app's identifier begins with.
    func testTheSectionsNamesAndIdentifiers() {
        XCTAssertEqual(AppLauncher.Section.allCases, [.myApps, .allApps], "My Apps is above All Apps")
        XCTAssertEqual(AppLauncher.Section.myApps.title, "My Apps")
        XCTAssertEqual(AppLauncher.Section.allApps.title, "All Apps")
        XCTAssertEqual(AppLauncher.Section.myApps.titleIdentifier, "launcher-my-apps")
        XCTAssertEqual(AppLauncher.Section.allApps.titleIdentifier, "launcher-all-apps")
        XCTAssertEqual(AppLauncher.Section.myApps.cellPrefix, "myapp-")
        XCTAssertEqual(AppLauncher.Section.allApps.cellPrefix, "allapp-")
        XCTAssertEqual(AppLauncher.Identifier.sheet, "launcher-sheet")
        XCTAssertEqual(AppLauncher.Identifier.title, "launcher-title")
        XCTAssertEqual(AppLauncher.Identifier.edit, "launcher-edit")
        XCTAssertEqual(AppLauncher.Identifier.done, "launcher-done")
        XCTAssertEqual(AppLauncher.Identifier.search, "launcher-search")
        XCTAssertEqual(AppLauncher.Identifier.searchClear, "launcher-search-clear")
        XCTAssertEqual(AppLauncher.Identifier.loading, "launcher-loading")
        XCTAssertEqual(AppLauncher.Identifier.noAnswer, "launcher-no-answer")
        XCTAssertEqual(AppLauncher.Identifier.retry, "launcher-retry")
        XCTAssertEqual(AppLauncher.Identifier.macEmpty, "launcher-mac-empty")
        XCTAssertEqual(AppLauncher.Identifier.noMatch, "launcher-no-match")
        XCTAssertEqual(AppLauncher.Identifier.couldntOpen, "launcher-couldnt-open")
        XCTAssertEqual(AppLauncher.iconReading(hasIcon: true), "icon")
        XCTAssertEqual(AppLauncher.iconReading(hasIcon: false), "no icon")
    }

    // MARK: - Search

    /// E06-REQ-07: an app stays when its name contains the text, upper and lower case counting
    /// as the same; text of spaces only is no search.
    func testSearchKeepsTheAppsWhoseNamesContainTheText() {
        func kept(_ search: String) -> [String] {
            AppLauncher.cells(of: .allApps, in: three, search: search).map(\.app.name)
        }
        XCTAssertEqual(kept("CALC"), ["Calculator"])
        XCTAssertEqual(kept("calc"), ["Calculator"])
        XCTAssertEqual(kept("store"), ["App Store"])
        XCTAssertEqual(kept("zzz"), [])
        XCTAssertEqual(kept(""), ["App Store", "Calculator", "safari"])
        XCTAssertEqual(kept("   "), ["App Store", "Calculator", "safari"], "spaces only count as empty")
        XCTAssertEqual(kept(" calc "), ["Calculator"], "spaces around the text are not looked for")
        XCTAssertEqual(kept("p s"), ["App Store"], "a space inside the text is")
        XCTAssertEqual(kept("a"), ["App Store", "Calculator", "safari"], "any part of the name")
        XCTAssertEqual(kept("SAF"), ["safari"])
        XCTAssertTrue(AppLauncher.matches("Calculator", search: "ATO"))
        XCTAssertFalse(AppLauncher.matches("Calendar", search: "calc"))
        XCTAssertEqual(AppLauncher.searchText("  App Store \n"), "App Store")
    }

    /// E06-REQ-07: both sections are narrowed at once; a section with no match hides, title
    /// included; with no match at all one line says so; an app keeps its identifier.
    func testSearchNarrowsBothSectionsAndSaysWhenNothingMatches() {
        let all = AppLauncher.sections(in: eightAndMore)
        XCTAssertFalse(all.isSearching)
        XCTAssertEqual(all.myApps.count, 8)
        XCTAssertEqual(all.allApps.count, 11)
        XCTAssertTrue(all.shows(.myApps) && all.shows(.allApps))
        XCTAssertNil(all.noMatch)

        let ca = AppLauncher.sections(in: eightAndMore, search: "ca")
        XCTAssertTrue(ca.isSearching)
        XCTAssertEqual(ca.myApps.map(\.identifier), ["myapp-Calendar"])
        XCTAssertEqual(ca.allApps.map(\.identifier), ["allapp-Calculator", "allapp-Calendar"])
        XCTAssertNil(ca.noMatch)

        let calc = AppLauncher.sections(in: eightAndMore, search: "calc")
        XCTAssertEqual(calc.myApps, [])
        XCTAssertFalse(calc.shows(.myApps), "My Apps hides with its title when none of its apps matches")
        XCTAssertTrue(calc.shows(.allApps))
        XCTAssertEqual(calc.allApps.map(\.app.name), ["Calculator"])
        XCTAssertNil(calc.noMatch)

        let none = AppLauncher.sections(in: eightAndMore, search: "zzz")
        XCTAssertFalse(none.shows(.myApps) || none.shows(.allApps))
        XCTAssertEqual(none.noMatch, "No apps match \u{201C}zzz\u{201D}.")
        XCTAssertEqual(AppLauncher.noMatch(search: " zzz "), "No apps match “zzz”.")

        // The second "Tool" is `-2` also when a search leaves it alone in the section.
        let tools = [MacApp(id: "/Applications/Tool.app", name: "Tool"), MacApp(id: "/Applications/Old/Tool.app", name: "Tool 2"),
                     MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool")]
        XCTAssertEqual(AppLauncher.cells(of: .allApps, in: tools, search: "tool").map(\.identifier),
                       ["allapp-Tool", "allapp-Tool-2", "allapp-Tool 2"])

        // No search and no starting app: My Apps keeps its title and shows nothing under it.
        let noStarting = AppLauncher.sections(in: [app("Xcode")])
        XCTAssertTrue(noStarting.shows(.myApps))
        XCTAssertEqual(noStarting.myApps, [])
        XCTAssertNil(noStarting.noMatch)
        XCTAssertEqual(AppLauncher.sections(in: [app("Xcode")], search: "  ").search, "")
    }

    // MARK: - Wording

    /// E06-REQ-02, -13: the title and the two messages name the Mac, and say "Mac" or "The
    /// Mac" with no name; an empty name is no name.
    func testTheWordingNamesTheMacOrSaysMac() {
        XCTAssertEqual(AppLauncher.title(macName: "Studio Mac"), "Apps on Studio Mac")
        XCTAssertEqual(AppLauncher.noAnswer(macName: "Studio Mac"), "Studio Mac sent no apps.")
        XCTAssertEqual(AppLauncher.macEmpty(macName: "Studio Mac"), "Studio Mac has no apps in its Applications folders.")
        for none in [nil, "", "   "] as [String?] {
            XCTAssertEqual(AppLauncher.title(macName: none), "Apps on Mac")
            XCTAssertEqual(AppLauncher.noAnswer(macName: none), "The Mac sent no apps.")
            XCTAssertEqual(AppLauncher.macEmpty(macName: none), "The Mac has no apps in its Applications folders.")
        }
        XCTAssertEqual(AppLauncher.title(macName: "Sallvain's MacBook Pro"), "Apps on Sallvain's MacBook Pro")
        XCTAssertEqual(AppLauncher.noAnswerHint, "Its Sidecar Mini may need an update.")
        XCTAssertEqual(AppLauncher.tryAgain, "Try Again")
        XCTAssertEqual(AppLauncher.loading, "Loading apps…")
        XCTAssertEqual(AppLauncher.searchPlaceholder, "Search apps")
        XCTAssertEqual(AppLauncher.editTitle, "Edit")
        XCTAssertEqual(AppLauncher.doneTitle, "Done")
    }

    /// E06-REQ-25: "Couldn't open" and the app's name, with a straight apostrophe; and a name
    /// for an app known only by its place on the Mac.
    func testCouldntOpenNamesTheApp() {
        XCTAssertEqual(AppLauncher.couldntOpen(name: "Broken App"), "Couldn't open Broken App")
        XCTAssertTrue(AppLauncher.couldntOpen(name: "X").contains("'"))
        XCTAssertEqual(AppLauncher.name(forID: "/Applications/Broken App.app"), "Broken App")
        XCTAssertEqual(AppLauncher.name(forID: "/System/Applications/Utilities/Terminal.app/"), "Terminal")
        XCTAssertEqual(AppLauncher.name(forID: "/Applications/Loud.APP"), "Loud")
        XCTAssertEqual(AppLauncher.name(forID: "Tool"), "Tool")
        XCTAssertEqual(AppLauncher.name(forID: ""), "")
        XCTAssertEqual(AppLauncher.name(forID: "/Applications/.app"), "/Applications/.app", "no name left: the id itself")
    }

    // MARK: - The Mac's name

    /// E06-REQ-02: the name in the app list, else the name in the key the session was dialled
    /// with, else, for a connection the Mac opened, the name of the only key the phone knows.
    func testWhichNameTheMacHas() {
        // The list's name wins.
        XCTAssertEqual(AppLauncher.macName(listName: "Studio Mac", dialledKeyName: "Old Name", connectionOpenedByMac: false,
                                           knownKeyNames: ["Old Name"]), "Studio Mac")
        XCTAssertEqual(AppLauncher.macName(listName: "Studio Mac", dialledKeyName: nil, connectionOpenedByMac: true,
                                           knownKeyNames: ["A", "B"]), "Studio Mac")
        // None in the list: the dialled key's.
        XCTAssertEqual(AppLauncher.macName(listName: nil, dialledKeyName: "Key Mac", connectionOpenedByMac: false,
                                           knownKeyNames: ["Key Mac", "Other Mac"]), "Key Mac")
        XCTAssertEqual(AppLauncher.macName(listName: "", dialledKeyName: "Key Mac", connectionOpenedByMac: false,
                                           knownKeyNames: ["Key Mac"]), "Key Mac", "an empty name in the list is no name")
        // A connection the Mac opened: the only known key's name, and none with two keys.
        XCTAssertEqual(AppLauncher.macName(listName: nil, dialledKeyName: nil, connectionOpenedByMac: true,
                                           knownKeyNames: ["Only Mac"]), "Only Mac")
        XCTAssertNil(AppLauncher.macName(listName: nil, dialledKeyName: nil, connectionOpenedByMac: true,
                                         knownKeyNames: ["One Mac", "Other Mac"]))
        XCTAssertNil(AppLauncher.macName(listName: nil, dialledKeyName: nil, connectionOpenedByMac: true, knownKeyNames: []))
        // A key from an earlier dial is not asked when the Mac opened this connection.
        XCTAssertNil(AppLauncher.macName(listName: nil, dialledKeyName: "Dialled Earlier", connectionOpenedByMac: true,
                                         knownKeyNames: ["One Mac", "Other Mac"]))
        // An empty name counts as no name, wherever it comes from.
        XCTAssertNil(AppLauncher.macName(listName: nil, dialledKeyName: "", connectionOpenedByMac: false, knownKeyNames: [""]))
        XCTAssertNil(AppLauncher.macName(listName: "  ", dialledKeyName: nil, connectionOpenedByMac: true, knownKeyNames: [""]))
        XCTAssertNil(AppLauncher.macName(listName: nil, dialledKeyName: nil, connectionOpenedByMac: false, knownKeyNames: ["Only Mac"]))
    }

    // MARK: - The list area

    /// E06-REQ-04, -13: nothing for the first 0.3 s, then the spinner, then at 5 s the
    /// no-answer message; a list whenever there is one, and "has no apps" for an empty one.
    func testWhatTheListAreaShowsWhileTheMacHasNotAnswered() {
        func area(_ apps: [MacApp]?, _ seconds: TimeInterval, again: Bool = false) -> AppLauncher.ListArea {
            AppLauncher.listArea(apps: apps, sinceAsking: seconds, askedAgain: again)
        }
        XCTAssertEqual(area(nil, 0), .nothing)
        XCTAssertEqual(area(nil, 0.2), .nothing)
        XCTAssertEqual(area(nil, 0.3), .loading)
        XCTAssertEqual(area(nil, 4.9), .loading)
        XCTAssertEqual(area(nil, 5), .noAnswer)
        XCTAssertEqual(area(nil, 60), .noAnswer, "the phone does not ask again by itself")
        // A list, at any moment; an empty one is an answer too.
        for seconds in [0, 0.2, 0.3, 4.9, 5, 7] {
            XCTAssertEqual(area(three, seconds), .list, "\(seconds) s")
            XCTAssertEqual(area([], seconds), .macEmpty, "\(seconds) s")
            XCTAssertEqual(area(three, seconds, again: true), .list, "\(seconds) s after Try Again")
        }
        // Try Again: the spinner at once, and a new wait of 5 s.
        XCTAssertEqual(area(nil, 0, again: true), .loading)
        XCTAssertEqual(area(nil, 0.2, again: true), .loading)
        XCTAssertEqual(area(nil, 4.9, again: true), .loading)
        XCTAssertEqual(area(nil, 5, again: true), .noAnswer)
        // A list that comes after the message takes its place.
        XCTAssertEqual(area(three, 7), .list)

        XCTAssertEqual(AppLauncher.loadingAfter, 0.3)
        XCTAssertEqual(AppLauncher.noAnswerAfter, 5)
        XCTAssertEqual(AppLauncher.changeTimes(askedAgain: false), [0.3, 5])
        XCTAssertEqual(AppLauncher.changeTimes(askedAgain: true), [5])
        // Each of those moments is one at which the area is another than just before it.
        for again in [false, true] {
            for time in AppLauncher.changeTimes(askedAgain: again) {
                XCTAssertNotEqual(area(nil, time - 0.001, again: again), area(nil, time, again: again), "\(time) s, again \(again)")
            }
        }
        // The search field takes touches only with a list to search.
        XCTAssertTrue(AppLauncher.ListArea.list.searchIsOn)
        for other in [AppLauncher.ListArea.nothing, .loading, .noAnswer, .macEmpty] {
            XCTAssertFalse(other.searchIsOn, "\(other)")
        }
    }

    // MARK: - The note

    /// E06-REQ-25: the note shows for 4 s; a second failure replaces it and starts the 4 s
    /// again; a tap hides it at once.
    func testTheCouldntOpenNoteShowsForFourSeconds() {
        XCTAssertEqual(AppLauncherNote.duration, 4)
        var note = AppLauncherNote()
        XCTAssertNil(note.shown(at: 0), "no note before any failure")
        note.failed(name: "Broken App", at: 0)
        XCTAssertEqual(note.shown(at: 0), "Broken App")
        XCTAssertEqual(note.shown(at: 3.9), "Broken App")
        XCTAssertNil(note.shown(at: 4))
        XCTAssertNil(note.shown(at: 100))

        // A second failure at 2 s: its name, until 6 s.
        note = AppLauncherNote()
        note.failed(name: "Broken App", at: 0)
        note.failed(name: "Other App", at: 2)
        XCTAssertEqual(note.shown(at: 2), "Other App")
        XCTAssertEqual(note.shown(at: 4), "Other App", "the first note's 4 s no longer count")
        XCTAssertEqual(note.shown(at: 5.9), "Other App")
        XCTAssertNil(note.shown(at: 6))

        // A tap: gone at once, and a later failure shows again.
        note.failed(name: "Broken App", at: 10)
        XCTAssertEqual(note.shown(at: 10.5), "Broken App")
        note.hide()
        XCTAssertNil(note.shown(at: 10.5))
        XCTAssertNil(note.shown(at: 10))
        note.failed(name: "Broken App", at: 11)
        XCTAssertEqual(note.shown(at: 12), "Broken App")
    }

    // MARK: - Sizes

    /// E06-REQ-03: the sheet's parts on the iPhone Duo's 637-pt deck, as EXPERIENCE.md,
    /// "Layout and Sizes", gives them.
    func testTheSheetsSizesAreTheDesigns() {
        let width: CGFloat = 637
        XCTAssertEqual(LauncherSheetLayout.grabberFrame(sheetWidth: width), CGRect(x: 300.5, y: 6, width: 36, height: 5))
        XCTAssertEqual(LauncherSheetLayout.editFrame(), CGRect(x: 16, y: 16, width: 64, height: 36))
        XCTAssertEqual(LauncherSheetLayout.doneFrame(sheetWidth: width), CGRect(x: 549, y: 16, width: 72, height: 36))
        XCTAssertEqual(LauncherSheetLayout.pillTouchHeight, 44)
        XCTAssertEqual(LauncherSheetLayout.titleWidth(sheetWidth: width), 437)
        let title = LauncherSheetLayout.titleFrame(sheetWidth: width)
        XCTAssertEqual(title, CGRect(x: 100, y: 16, width: 437, height: 36))
        XCTAssertEqual(title.midX, width / 2, "the title is centred")
        XCTAssertGreaterThanOrEqual(title.minX, LauncherSheetLayout.editFrame().maxX)
        XCTAssertLessThanOrEqual(title.maxX, LauncherSheetLayout.doneFrame(sheetWidth: width).minX)
        XCTAssertEqual(LauncherSheetLayout.searchFrame(sheetWidth: width), CGRect(x: 16, y: 64, width: 605, height: 36))
        XCTAssertEqual(LauncherSheetLayout.clearSize, CGSize(width: 44, height: 36))
        // The field takes touches 44 pt high, which still fits between Edit's line and the list.
        XCTAssertEqual(LauncherSheetLayout.searchTouchHeight, 44)
        let reach = (LauncherSheetLayout.searchTouchHeight - LauncherSheetLayout.searchHeight) / 2
        XCTAssertGreaterThanOrEqual(LauncherSheetLayout.searchTop - reach, LauncherSheetLayout.editFrame().maxY)
        XCTAssertLessThanOrEqual(LauncherSheetLayout.searchTop + LauncherSheetLayout.searchHeight + reach, LauncherSheetLayout.listTop)
        XCTAssertEqual(LauncherSheetLayout.listFrame(sheet: CGSize(width: width, height: 459.5)), CGRect(x: 0, y: 112, width: 637, height: 347.5))
        XCTAssertEqual(LauncherSheetLayout.listFrame(sheet: CGSize(width: width, height: 100)).height, 0)
        XCTAssertEqual(LauncherSheetLayout.sectionTitleHeight, 28)
        XCTAssertEqual(LauncherSheetLayout.sectionGap, 8)

        // An app: a cell 86.4 × 96, seven to a row, the icon 52 × 52 and 6 from the cell's top.
        XCTAssertEqual(LauncherSheetLayout.columns, 7)
        XCTAssertEqual(LauncherSheetLayout.cellWidth(sheetWidth: width), 86.4, accuracy: 0.05)
        XCTAssertEqual(LauncherSheetLayout.cellHeight, 96)
        XCTAssertEqual(LauncherSheetLayout.iconSide, 52)
        XCTAssertEqual(LauncherSheetLayout.iconTop, 6)
        // Under the icon two lines of the name, 15 pt each, still fit the cell.
        XCTAssertLessThanOrEqual(LauncherSheetLayout.iconTop + LauncherSheetLayout.iconSide + LauncherSheetLayout.nameGap + 2 * 15,
                                 LauncherSheetLayout.cellHeight)
        let first = LauncherSheetLayout.cellFrame(at: 0, sheetWidth: width)
        XCTAssertEqual(first.origin, CGPoint(x: 16, y: 0))
        XCTAssertEqual(first.height, 96)
        let seventh = LauncherSheetLayout.cellFrame(at: 6, sheetWidth: width)
        XCTAssertEqual(seventh.maxX, 621, accuracy: 0.001, "the seventh cell ends at the right inset")
        XCTAssertEqual(seventh.minY, 0)
        let eighth = LauncherSheetLayout.cellFrame(at: 7, sheetWidth: width)
        XCTAssertEqual(eighth.origin, CGPoint(x: 16, y: 96), "the eighth app starts the second row")
        for index in 0..<6 {
            XCTAssertEqual(LauncherSheetLayout.cellFrame(at: index, sheetWidth: width).maxX,
                           LauncherSheetLayout.cellFrame(at: index + 1, sheetWidth: width).minX, accuracy: 0.001, "no gap after cell \(index)")
        }
        XCTAssertEqual(LauncherSheetLayout.rows(for: 0), 0)
        XCTAssertEqual(LauncherSheetLayout.rows(for: 1), 1)
        XCTAssertEqual(LauncherSheetLayout.rows(for: 7), 1)
        XCTAssertEqual(LauncherSheetLayout.rows(for: 8), 2)
        XCTAssertEqual(LauncherSheetLayout.rows(for: 154), 22, "a Mac with 154 apps gives All Apps 22 rows")
        XCTAssertEqual(LauncherSheetLayout.cellWidth(sheetWidth: 10), 0, "a sheet narrower than its insets")
    }

    // MARK: - My Apps as the user keeps it

    /// A Mac's list with the eight starting apps, Books and others.
    private var eightAndBooks: [MacApp] {
        eightAndMore + [app("Books", in: "/System/Applications")]
    }

    private func named(_ name: String, in apps: [MacApp]) -> MacApp {
        apps.first { $0.name == name }!
    }

    /// E06-REQ-18, -19, -20: on a Mac with the eight starting apps and Books, removing Notes,
    /// adding Books, moving Photos to the first place and adding Books again leaves Photos
    /// first, Books last, no Notes and one Books.
    func testRemovingAddingAndMovingChangeMyApps() {
        let mac = eightAndBooks
        var list = MyApps.starting
        XCTAssertEqual(list.apps(in: mac).map(\.name), AppLauncher.startingApps, "nothing changed yet")

        XCTAssertTrue(list.remove(named("Notes", in: mac), in: mac))
        XCTAssertEqual(list.apps(in: mac).map(\.name), ["Finder", "Safari", "Google Chrome", "Mail", "Messages", "Calendar", "Photos"])
        XCTAssertTrue(list.add(named("Books", in: mac), in: mac))
        XCTAssertEqual(list.apps(in: mac).map(\.name).last, "Books", "an added app is the last")
        XCTAssertTrue(list.move(named("Photos", in: mac), to: 0, in: mac))
        XCTAssertFalse(list.add(named("Books", in: mac), in: mac), "adding an app that is there changes nothing")
        let after = ["Photos", "Finder", "Safari", "Google Chrome", "Mail", "Messages", "Calendar", "Books"]
        XCTAssertEqual(list.apps(in: mac).map(\.name), after)
        XCTAssertEqual(list.apps(in: mac).filter { $0.name == "Books" }.count, 1, "one Books")
        XCTAssertEqual(list.apps(in: mac).last, app("Books", in: "/System/Applications"), "the app, id and all, is the Mac's own entry")
        // The sheet's cells are the list's apps.
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: mac, myApps: list).map(\.identifier), after.map { "myapp-\($0)" })
        XCTAssertEqual(AppLauncher.sections(in: mac, myApps: list).myApps.map(\.label), after)
        XCTAssertEqual(AppLauncher.sections(in: mac, myApps: list).allApps.count, mac.count, "All Apps still lists every app")

        // Removing an app that is not in My Apps changes nothing.
        let before = list
        XCTAssertFalse(list.remove(named("Notes", in: mac), in: mac))
        XCTAssertFalse(list.remove(named("Xcode", in: mac), in: mac))
        XCTAssertFalse(list.move(named("Xcode", in: mac), to: 0, in: mac), "nor does moving one")
        XCTAssertEqual(list, before)

        // A place past the end means the last place; one before the start the first.
        XCTAssertTrue(list.move(named("Photos", in: mac), to: 99, in: mac))
        XCTAssertEqual(list.apps(in: mac).map(\.name), ["Finder", "Safari", "Google Chrome", "Mail", "Messages", "Calendar", "Books", "Photos"])
        XCTAssertFalse(list.move(named("Photos", in: mac), to: 7, in: mac), "an app moved to its own place changes nothing")
        XCTAssertTrue(list.move(named("Photos", in: mac), to: -3, in: mac))
        XCTAssertEqual(list.apps(in: mac).map(\.name).first, "Photos")
        // A move to the middle keeps the others in their order.
        XCTAssertTrue(list.move(named("Mail", in: mac), to: 6, in: mac))
        XCTAssertEqual(list.apps(in: mac).map(\.name), ["Photos", "Finder", "Safari", "Google Chrome", "Messages", "Calendar", "Mail", "Books"])
        // What the sheet draws while an app is held over a place is the list after that move.
        let held = list.moved(named("Books", in: mac), to: 1, in: mac)
        XCTAssertEqual(held.apps(in: mac).map(\.name), ["Photos", "Books", "Finder", "Safari", "Google Chrome", "Messages", "Calendar", "Mail"])
        XCTAssertEqual(list.apps(in: mac).map(\.name).last, "Books", "the list itself is not changed by that")
    }

    /// E06-REQ-22, -23: with nothing changed, My Apps is what it was before it could be
    /// changed, for any list a Mac sends.
    func testWithNothingChangedMyAppsIsTheStartingApps() {
        XCTAssertEqual(MyApps.starting.entries, AppLauncher.startingApps.map { MyApps.Entry(name: $0, path: nil) })
        let twoSafaris = [app("Safari", in: "/Applications/Old"), app("Safari")]
        for mac in [eightAndMore, eightAndMore.reversed(), eightAndMore.filter { $0.name != "Google Chrome" }, twoSafaris, three, []] {
            XCTAssertEqual(MyApps.starting.apps(in: mac), AppLauncher.myApps(in: mac))
            XCTAssertEqual(AppLauncher.cells(of: .myApps, in: mac, myApps: .starting), AppLauncher.cells(of: .myApps, in: mac))
            XCTAssertEqual(AppLauncher.sections(in: mac, myApps: .starting, isEditing: false), AppLauncher.sections(in: mac))
        }
        XCTAssertEqual(MyApps.starting.apps(in: twoSafaris).map(\.id), ["/Applications/Old/Safari.app"])
    }

    /// E06-REQ-12: an edited list read back from the store is the same apps in the same
    /// order; nothing saved, and bytes that are no list, give the starting list; a saved list
    /// with no app gives an empty My Apps. Each edit is written in the call that makes it.
    func testMyAppsIsSavedByEachEditAndReadBack() {
        let mac = eightAndBooks
        let store = TestStore()
        var setting = MyAppsSetting(store: store)
        XCTAssertEqual(MyAppsSetting.key, "myApps")
        XCTAssertEqual(setting.list, .starting, "a store with nothing saved")
        XCTAssertTrue(store.writes.isEmpty, "reading wrote to the store")

        XCTAssertTrue(setting.remove(named("Notes", in: mac), in: mac))
        XCTAssertEqual(store.writes, ["myApps"], "the edit was not saved in the call that made it")
        XCTAssertEqual(MyAppsSetting(store: store).list, setting.list, "what is read back after the first edit")
        XCTAssertTrue(setting.add(named("Books", in: mac), in: mac))
        XCTAssertEqual(store.writes.count, 2)
        XCTAssertTrue(setting.move(named("Photos", in: mac), to: 0, in: mac))
        XCTAssertEqual(store.writes.count, 3)
        // An edit that changes nothing writes nothing.
        XCTAssertFalse(setting.add(named("Books", in: mac), in: mac))
        XCTAssertFalse(setting.remove(named("Notes", in: mac), in: mac))
        XCTAssertFalse(setting.move(named("Photos", in: mac), to: 0, in: mac))
        XCTAssertEqual(store.writes.count, 3)
        XCTAssertTrue(store.values["myApps"] is Data, "the saved form is not bytes")

        // Read back: the same apps in the same order, hidden entries included.
        let readBack = MyAppsSetting(store: store).list
        XCTAssertEqual(readBack, setting.list)
        XCTAssertEqual(readBack.apps(in: mac).map(\.name), ["Photos", "Finder", "Safari", "Google Chrome", "Mail", "Messages", "Calendar", "Books"])
        // The first edit saved all eight starting entries with the edit applied.
        XCTAssertEqual(readBack.entries.count, 8)
        XCTAssertEqual(readBack.entries.last, MyApps.Entry(name: "Books", path: "/System/Applications/Books.app"))
        XCTAssertEqual(readBack.entries.first, MyApps.Entry(name: "Photos", path: nil), "a starting entry keeps a name only")

        // Bytes that are no list, and values that are no bytes: the starting list.
        for junk in [Data("not a list".utf8), Data(), Data("{\"name\":\"Safari\"}".utf8), "Safari", 3, ["Safari"]] as [Any] {
            let other = TestStore()
            other.values["myApps"] = junk
            XCTAssertEqual(MyAppsSetting(store: other).list, .starting, "\(junk)")
        }

        // A saved list with no app is an empty My Apps, not the starting list.
        let emptied = TestStore()
        var all = MyAppsSetting(store: emptied)
        for name in AppLauncher.startingApps {
            XCTAssertTrue(all.remove(named(name, in: mac), in: mac), name)
        }
        XCTAssertEqual(emptied.writes.count, 8)
        XCTAssertEqual(all.list.entries, [])
        let readEmpty = MyAppsSetting(store: emptied).list
        XCTAssertEqual(readEmpty.entries, [], "a saved list with no app read back as the starting list")
        XCTAssertEqual(readEmpty.apps(in: mac), [])
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: mac, myApps: readEmpty), [])
    }

    /// E06-REQ-12: an app the Mac does not list is hidden with no gap and stays in the saved
    /// list, in its place: it is back between the same two apps when the Mac lists it again,
    /// also after another app was moved while it was hidden.
    func testAnAppThatLeftTheMacIsHiddenAndKeepsItsPlace() {
        let withBooks = eightAndBooks
        let without = eightAndMore
        var list = MyApps.starting
        list.add(named("Books", in: withBooks), in: withBooks)
        list.move(named("Books", in: withBooks), to: 2, in: withBooks)
        XCTAssertEqual(list.apps(in: withBooks).map(\.name),
                       ["Finder", "Safari", "Books", "Google Chrome", "Mail", "Messages", "Notes", "Calendar", "Photos"])

        // Books left the Mac: hidden, with no gap, and still in the list.
        XCTAssertEqual(list.apps(in: without).map(\.name), AppLauncher.startingApps)
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: without, myApps: list).count, 8)
        XCTAssertEqual(list.entries.map(\.name)[2], "Books")
        // Books is back: between Safari and Google Chrome, as before.
        XCTAssertEqual(Array(list.apps(in: withBooks).map(\.name)[1...3]), ["Safari", "Books", "Google Chrome"])

        // Photos moved first while Books is hidden: Books is still in its saved place.
        XCTAssertTrue(list.move(named("Photos", in: without), to: 0, in: without))
        XCTAssertEqual(list.apps(in: without).map(\.name),
                       ["Photos", "Finder", "Safari", "Google Chrome", "Mail", "Messages", "Notes", "Calendar"])
        XCTAssertEqual(list.entries.map(\.name)[2], "Books", "the hidden entry moved")
        XCTAssertEqual(list.apps(in: withBooks).map(\.name),
                       ["Photos", "Finder", "Books", "Safari", "Google Chrome", "Mail", "Messages", "Notes", "Calendar"])

        // Removing an app while another is hidden removes that app's entry, not the hidden one.
        XCTAssertTrue(list.remove(named("Safari", in: without), in: without))
        XCTAssertTrue(list.entries.contains { $0.name == "Books" })
        XCTAssertFalse(list.remove(named("Books", in: withBooks), in: without), "an app the Mac does not list cannot be removed there")

        // A starting app the Mac lacks is kept the same way: the first edit on a Mac
        // without Google Chrome leaves it in the list, in its place.
        let noChrome = eightAndMore.filter { $0.name != "Google Chrome" }
        var other = MyApps.starting
        XCTAssertTrue(other.remove(named("Notes", in: noChrome), in: noChrome))
        XCTAssertEqual(other.entries.map(\.name), ["Finder", "Safari", "Google Chrome", "Mail", "Messages", "Calendar", "Photos"])
        XCTAssertEqual(other.apps(in: noChrome).map(\.name), ["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos"])
        XCTAssertEqual(other.apps(in: eightAndMore).map(\.name), ["Finder", "Safari", "Google Chrome", "Mail", "Messages", "Calendar", "Photos"])
    }

    /// E06-REQ-12: one list for every Mac. Safari added on a Mac that has it at one place
    /// shows on a Mac that has it at another; of two apps named "Tool" only the one that was
    /// added is in My Apps.
    func testOneListWorksForEveryMac() {
        let safariHere = MacApp(id: "/Applications/Safari.app", name: "Safari")
        let safariThere = MacApp(id: "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app", name: "Safari")
        let firstTool = MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool")
        let secondTool = MacApp(id: "/Applications/Other/Tool.app", name: "Tool")
        let here = [firstTool, safariHere, app("Mail"), secondTool]
        let there = [app("Mail"), safariThere, firstTool, secondTool]

        var list = MyApps(entries: [])
        XCTAssertTrue(list.add(safariHere, in: here))
        XCTAssertEqual(list.entries, [MyApps.Entry(name: "Safari", path: "/Applications/Safari.app")])
        XCTAssertEqual(list.apps(in: here), [safariHere])
        XCTAssertEqual(list.apps(in: there), [safariThere], "Safari at another place on the other Mac")
        XCTAssertFalse(list.add(safariThere, in: there), "the Safari My Apps shows there was added a second time")

        // The second of two apps named "Tool": only that one is in My Apps.
        XCTAssertTrue(list.add(secondTool, in: here))
        XCTAssertEqual(list.apps(in: here), [safariHere, secondTool])
        XCTAssertEqual(list.apps(in: there), [safariThere, secondTool])
        let cells = AppLauncher.cells(of: .allApps, in: here, myApps: list, isEditing: true)
        XCTAssertEqual(cells.map(\.badge?.identifier), ["allapp-add-Mail", "allapp-added-Safari", "allapp-add-Tool", "allapp-added-Tool-2"])
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: here, myApps: list, isEditing: true).map(\.identifier), ["myapp-Safari", "myapp-Tool"])
        // The first can be added too, and each entry keeps its own app.
        XCTAssertTrue(list.add(firstTool, in: here))
        XCTAssertEqual(list.apps(in: here), [safariHere, secondTool, firstTool])
        XCTAssertEqual(AppLauncher.cells(of: .myApps, in: here, myApps: list).map(\.identifier), ["myapp-Safari", "myapp-Tool", "myapp-Tool-2"])
        XCTAssertTrue(list.remove(secondTool, in: here))
        XCTAssertEqual(list.apps(in: here), [safariHere, firstTool])

        // An entry whose place the Mac lacks takes the first app of its name that no other
        // entry shows: places are matched before names.
        let elsewhere = MyApps(entries: [MyApps.Entry(name: "Tool", path: "/Volumes/Gone/Tool.app"),
                                         MyApps.Entry(name: "Tool", path: firstTool.id)])
        XCTAssertEqual(elsewhere.apps(in: here), [secondTool, firstTool], "the name took the app another entry owns")
        XCTAssertEqual(elsewhere.apps(in: [firstTool]), [firstTool], "with one Tool the entry without its place is hidden")
        // A starting entry, which has a name only, and an added app of that name.
        var twoSafaris = MyApps.starting
        let both = [safariHere, MacApp(id: "/Applications/Old/Safari.app", name: "Safari")]
        XCTAssertTrue(twoSafaris.add(both[1], in: both))
        XCTAssertEqual(twoSafaris.apps(in: both), both)
        XCTAssertFalse(twoSafaris.add(both[0], in: both))
        // Two entries never show one app.
        let twice = MyApps(entries: [MyApps.Entry(name: "Mail", path: "/Applications/Mail.app"), MyApps.Entry(name: "Mail")])
        XCTAssertEqual(twice.apps(in: here), [app("Mail")])
    }

    // MARK: - Edit mode

    /// E06-REQ-17, -15: in Edit mode an app in My Apps has a minus, an app in All Apps a plus,
    /// or a tick when My Apps shows it; outside Edit mode no app has a badge. A cell's own
    /// label stays the app's name.
    func testEachCellsBadgeInEditMode() {
        let mac = [MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool"), app("Safari"),
                   app("Books", in: "/System/Applications"), MacApp(id: "/Applications/Other/Tool.app", name: "Tool")]
        let editing = AppLauncher.sections(in: mac, isEditing: true)
        XCTAssertTrue(editing.isEditing)

        XCTAssertEqual(editing.myApps.map(\.identifier), ["myapp-Safari"])
        let remove = editing.myApps[0].badge
        XCTAssertEqual(remove?.kind, .remove)
        XCTAssertEqual(remove?.identifier, "myapp-remove-Safari")
        XCTAssertEqual(remove?.label, "Remove Safari from My Apps")
        XCTAssertEqual(remove?.isButton, true)

        XCTAssertEqual(editing.allApps.map(\.identifier), ["allapp-Books", "allapp-Safari", "allapp-Tool", "allapp-Tool-2"])
        let add = editing.allApps[0].badge
        XCTAssertEqual(add?.kind, .add)
        XCTAssertEqual(add?.identifier, "allapp-add-Books")
        XCTAssertEqual(add?.label, "Add Books to My Apps")
        XCTAssertEqual(add?.isButton, true)
        let added = editing.allApps[1].badge
        XCTAssertEqual(added?.kind, .added)
        XCTAssertEqual(added?.identifier, "allapp-added-Safari")
        XCTAssertEqual(added?.label, "Safari is in My Apps")
        XCTAssertEqual(added?.isButton, false, "the tick is a button")
        XCTAssertEqual(editing.allApps[2].badge?.identifier, "allapp-add-Tool")
        XCTAssertEqual(editing.allApps[3].badge?.identifier, "allapp-add-Tool-2")
        XCTAssertEqual(editing.allApps[3].badge?.label, "Add Tool to My Apps", "the label names the app, without the -2")

        // Each cell's own label stays the app's name, and its identifier is what it was.
        XCTAssertEqual(editing.myApps.map(\.label) + editing.allApps.map(\.label), ["Safari", "Books", "Safari", "Tool", "Tool"])
        let outside = AppLauncher.sections(in: mac)
        XCTAssertFalse(outside.isEditing)
        XCTAssertEqual(outside.myApps.map(\.identifier) + outside.allApps.map(\.identifier),
                       editing.myApps.map(\.identifier) + editing.allApps.map(\.identifier))
        XCTAssertEqual(outside.myApps.map(\.id) + outside.allApps.map(\.id), editing.myApps.map(\.id) + editing.allApps.map(\.id))
        // Edit mode off: no badge at all.
        XCTAssertTrue((outside.myApps + outside.allApps).allSatisfy { $0.badge == nil })
        XCTAssertTrue((AppLauncher.cells(of: .myApps, in: mac) + AppLauncher.cells(of: .allApps, in: mac)).allSatisfy { $0.badge == nil })

        // The badges follow the list: Safari removed gives its All Apps cell a plus.
        var list = MyApps.starting
        list.remove(app("Safari"), in: mac)
        list.add(app("Books", in: "/System/Applications"), in: mac)
        let after = AppLauncher.sections(in: mac, myApps: list, isEditing: true)
        XCTAssertEqual(after.myApps.map(\.badge?.identifier), ["myapp-remove-Books"])
        XCTAssertEqual(after.allApps.map(\.badge?.identifier),
                       ["allapp-added-Books", "allapp-add-Safari", "allapp-add-Tool", "allapp-add-Tool-2"])
        // No badge's identifier is a cell's.
        let cellIdentifiers = Set((after.myApps + after.allApps).map(\.identifier))
        XCTAssertTrue((after.myApps + after.allApps).allSatisfy { !cellIdentifiers.contains($0.badge?.identifier ?? "") })
    }

    /// E06-REQ-07, -20: the search narrows both sections in Edit mode as outside it, each app
    /// keeping its badge and its identifier; an app can be dragged only in Edit mode with no
    /// text in the search field.
    func testSearchInEditModeKeepsTheBadgesAndTurnsDraggingOff() {
        let calc = AppLauncher.sections(in: eightAndMore, search: "calc", isEditing: true)
        XCTAssertEqual(calc.myApps, [])
        XCTAssertFalse(calc.shows(.myApps))
        XCTAssertEqual(calc.allApps.map(\.identifier), ["allapp-Calculator"])
        XCTAssertEqual(calc.allApps.map(\.badge?.identifier), ["allapp-add-Calculator"])
        XCTAssertFalse(calc.reorderIsOn, "an app can be dragged while the search field holds text")

        let ca = AppLauncher.sections(in: eightAndMore, search: "ca", isEditing: true)
        XCTAssertEqual(ca.myApps.map(\.identifier), ["myapp-Calendar"])
        XCTAssertEqual(ca.myApps.map(\.badge?.identifier), ["myapp-remove-Calendar"])
        XCTAssertEqual(ca.allApps.map(\.identifier), ["allapp-Calculator", "allapp-Calendar"])
        XCTAssertEqual(ca.allApps.map(\.badge?.identifier), ["allapp-add-Calculator", "allapp-added-Calendar"])
        XCTAssertFalse(ca.reorderIsOn)
        // The same apps and identifiers as outside Edit mode.
        let caOutside = AppLauncher.sections(in: eightAndMore, search: "ca")
        XCTAssertEqual(ca.myApps.map(\.identifier) + ca.allApps.map(\.identifier),
                       caOutside.myApps.map(\.identifier) + caOutside.allApps.map(\.identifier))

        // Spaces only, and no text: every app, and dragging on.
        for none in ["  ", ""] {
            let all = AppLauncher.sections(in: eightAndMore, search: none, isEditing: true)
            XCTAssertEqual(all.myApps.count, 8, "\"\(none)\"")
            XCTAssertEqual(all.allApps.count, 11, "\"\(none)\"")
            XCTAssertTrue((all.myApps + all.allApps).allSatisfy { $0.badge != nil }, "\"\(none)\"")
            XCTAssertTrue(all.reorderIsOn, "\"\(none)\"")
        }
        // Outside Edit mode an app is never dragged.
        XCTAssertFalse(AppLauncher.sections(in: eightAndMore).reorderIsOn)
        XCTAssertFalse(AppLauncher.sections(in: eightAndMore, search: "ca").reorderIsOn)
        // My Apps' apps slide to their places in Edit mode only, with and without search
        // text: outside it they change place at once, also while the search narrows them.
        XCTAssertTrue(AppLauncher.sections(in: eightAndMore, isEditing: true).myAppsSlide)
        XCTAssertTrue(ca.myAppsSlide)
        XCTAssertFalse(AppLauncher.sections(in: eightAndMore).myAppsSlide)
        XCTAssertFalse(caOutside.myAppsSlide, "My Apps' apps slide outside Edit mode when the search narrows them")
        // Nothing matches in Edit mode: the same line.
        XCTAssertEqual(AppLauncher.sections(in: eightAndMore, search: "zzz", isEditing: true).noMatch, "No apps match \u{201C}zzz\u{201D}.")
    }

    /// E06-REQ-03: with no My Apps app on this Mac the section says how to fill it, in the
    /// words for Edit mode or for outside it; with search text, and with an app, it says
    /// nothing.
    func testAnEmptyMyAppsSaysHowToFillIt() {
        XCTAssertEqual(AppLauncher.myAppsEmpty, "Tap Edit to add apps here.")
        XCTAssertEqual(AppLauncher.myAppsEmptyEditing, "Tap + on an app below to add it here.")
        XCTAssertEqual(AppLauncher.Identifier.myAppsEmpty, "launcher-my-apps-empty")
        let none = [app("Xcode"), app("Calculator")]
        XCTAssertEqual(AppLauncher.sections(in: none).myAppsHint, "Tap Edit to add apps here.")
        XCTAssertTrue(AppLauncher.sections(in: none).shows(.myApps), "My Apps keeps its title")
        XCTAssertEqual(AppLauncher.sections(in: none, isEditing: true).myAppsHint, "Tap + on an app below to add it here.")
        XCTAssertTrue(AppLauncher.sections(in: none, isEditing: true).shows(.myApps))
        // With search text: no hint, and the section hides.
        XCTAssertNil(AppLauncher.sections(in: none, search: "x").myAppsHint)
        XCTAssertNil(AppLauncher.sections(in: none, search: "x", isEditing: true).myAppsHint)
        XCTAssertFalse(AppLauncher.sections(in: none, search: "x", isEditing: true).shows(.myApps))
        XCTAssertNil(AppLauncher.sections(in: eightAndMore, search: "calc", isEditing: true).myAppsHint,
                     "the hint shows for a My Apps whose apps the search hides")
        // One app in My Apps: no hint.
        let one = none + [app("Safari")]
        XCTAssertNil(AppLauncher.sections(in: one).myAppsHint)
        XCTAssertNil(AppLauncher.sections(in: one, isEditing: true).myAppsHint)
        // A My Apps the user emptied, on a Mac with all eight starting apps.
        let emptied = MyApps(entries: [])
        XCTAssertEqual(AppLauncher.sections(in: eightAndMore, myApps: emptied).myAppsHint, "Tap Edit to add apps here.")
        XCTAssertEqual(AppLauncher.sections(in: eightAndMore, myApps: emptied, isEditing: true).myAppsHint,
                       "Tap + on an app below to add it here.")
        // Every app of the list hidden on this Mac counts as empty too.
        XCTAssertEqual(AppLauncher.sections(in: none, myApps: MyApps(entries: [MyApps.Entry(name: "Books")])).myAppsHint,
                       "Tap Edit to add apps here.")
    }

    /// E06-REQ-02, -21: Edit takes touches only while the list shows, and Done closes the
    /// sheet only outside Edit mode.
    func testEditIsOnOnlyWhileTheListShows() {
        XCTAssertTrue(AppLauncher.ListArea.list.editIsOn)
        for other in [AppLauncher.ListArea.nothing, .loading, .noAnswer, .macEmpty] {
            XCTAssertFalse(other.editIsOn, "\(other)")
        }
        XCTAssertTrue(AppLauncher.doneClosesSheet(isEditing: false))
        XCTAssertFalse(AppLauncher.doneClosesSheet(isEditing: true), "Done in Edit mode ends Edit mode and leaves the sheet open")
    }

    /// E06-REQ-03, -08: a tap on an app asks the Mac to open it outside Edit mode and does
    /// nothing in Edit mode.
    func testATapOnAnAppOpensItOnlyOutsideEditMode() {
        XCTAssertTrue(AppLauncher.tapOpensApp(isEditing: false))
        XCTAssertFalse(AppLauncher.tapOpensApp(isEditing: true), "a tap on an app opens it in Edit mode")
    }

    /// E06-REQ-20: the place in My Apps under a finger, on a 637-pt sheet with eight apps in
    /// My Apps: the cell's own place, the last place in the empty room after the last app,
    /// and none above, below and beside the rows.
    func testThePlaceInMyAppsUnderAFinger() {
        let width: CGFloat = 637
        func place(_ x: CGFloat, _ y: CGFloat, count: Int = 8) -> Int? {
            LauncherSheetLayout.myAppsPlace(at: CGPoint(x: x, y: y), count: count, sheetWidth: width)
        }
        XCTAssertEqual(place(20, 10), 0, "in the first cell")
        XCTAssertEqual(place(60, 150), 7, "in the eighth cell, the first of the second row")
        XCTAssertEqual(place(400, 150), 7, "in the empty room right of the eighth")
        XCTAssertNil(place(60, -1), "above the grid")
        XCTAssertNil(place(60, 192), "below the grid")
        XCTAssertNil(place(15.9, 10), "left of the 16-pt inset")
        XCTAssertNil(place(621, 10), "right of the right inset")
        XCTAssertEqual(place(620.9, 10), 6, "the seventh cell runs to the right inset")
        // The middle of each cell is that cell's place.
        for index in 0..<8 {
            let cell = LauncherSheetLayout.cellFrame(at: index, sheetWidth: width)
            XCTAssertEqual(place(cell.midX, cell.midY), index, "cell \(index)")
        }
        XCTAssertEqual(place(16, 0), 0, "the grid's own corner")
        XCTAssertEqual(place(16, 95.9), 0)
        XCTAssertEqual(place(16, 96), 7)
        // Seven apps make one row: the second row's room is outside My Apps.
        XCTAssertNil(place(60, 100, count: 7))
        XCTAssertEqual(place(600, 50, count: 7), 6)
        XCTAssertEqual(place(600, 50, count: 3), 2, "the empty room of a row that is not full")
        // No apps gives none everywhere.
        for point in [CGPoint(x: 20, y: 10), CGPoint(x: 60, y: 150), CGPoint(x: 400, y: 150), CGPoint(x: 60, y: -1), .zero] {
            XCTAssertNil(LauncherSheetLayout.myAppsPlace(at: point, count: 0, sheetWidth: width), "\(point)")
        }
        XCTAssertNil(LauncherSheetLayout.myAppsPlace(at: CGPoint(x: 5, y: 5), count: 3, sheetWidth: 10), "a sheet narrower than its insets")

        // Which cell a touch starts on: the same, but the empty room is no cell.
        func cell(_ x: CGFloat, _ y: CGFloat, count: Int = 8) -> Int? {
            LauncherSheetLayout.cell(at: CGPoint(x: x, y: y), count: count, sheetWidth: width)
        }
        XCTAssertEqual(cell(20, 10), 0)
        XCTAssertEqual(cell(60, 150), 7)
        XCTAssertNil(cell(400, 150), "the empty room right of the eighth is a cell")
        XCTAssertNil(cell(60, -1))
        XCTAssertNil(cell(60, 192))
        XCTAssertNil(cell(15.9, 10))
        XCTAssertNil(cell(621, 10))
        XCTAssertNil(cell(20, 10, count: 0))
        for index in 0..<8 {
            let frame = LauncherSheetLayout.cellFrame(at: index, sheetWidth: width)
            XCTAssertEqual(cell(frame.midX, frame.midY), index, "cell \(index)")
        }
        XCTAssertEqual(LauncherSheetLayout.pickUpDistance, 4)
    }

    /// E06-REQ-18, -20: the one rule for a touch on My Apps while apps can be dragged, on a
    /// 637-pt sheet with eight apps in My Apps. A touch that begins on a cell and moves 4 pt
    /// picks that cell's app up, wherever on the cell it began; one that lifts before that is a
    /// tap, on the minus whose 44 × 44 square holds the point where it began and on nothing
    /// otherwise; one that begins off every cell is not taken. Each kind of starting point is
    /// tried lifted at once and moved 4 pt or more.
    func testATouchOnMyAppsPicksTheAppUpOrTapsAMinus() {
        typealias Touch = LauncherSheetLayout.MyAppsTouch
        let width: CGFloat = 637
        func touch(_ x: CGFloat, _ y: CGFloat, moved: CGFloat, lifted: Bool, count: Int = 8) -> Touch {
            LauncherSheetLayout.myAppsTouch(began: CGPoint(x: x, y: y), moved: moved, lifted: lifted, count: count, sheetWidth: width)
        }
        /// A touch from this point in its four states: down and still, lifted at once, moved
        /// 4 pt with the finger down, and moved further and lifted in one go.
        func states(_ x: CGFloat, _ y: CGFloat, count: Int = 8) -> [Touch] {
            [touch(x, y, moved: 0, lifted: false, count: count), touch(x, y, moved: 0, lifted: true, count: count),
             touch(x, y, moved: 4, lifted: false, count: count), touch(x, y, moved: 30, lifted: true, count: count)]
        }
        let cell = LauncherSheetLayout.cellWidth(sheetWidth: width)
        func frame(_ index: Int) -> CGRect { LauncherSheetLayout.cellFrame(at: index, sheetWidth: width) }
        func icon(_ index: Int) -> CGRect {
            CGRect(x: frame(index).minX + (cell - LauncherSheetLayout.iconSide) / 2, y: frame(index).minY + LauncherSheetLayout.iconTop,
                   width: LauncherSheetLayout.iconSide, height: LauncherSheetLayout.iconSide)
        }
        func square(_ index: Int) -> CGRect {
            LauncherSheetLayout.badgeTouchFrame(cellWidth: cell).offsetBy(dx: frame(index).minX, dy: frame(index).minY)
        }

        // On the icon's middle, which is outside the minus badge's square: a tap does
        // nothing, and a move picks the app up.
        for index in [0, 3, 7] {
            XCTAssertFalse(square(index).contains(CGPoint(x: icon(index).midX, y: icon(index).midY)))
            XCTAssertEqual(states(icon(index).midX, icon(index).midY), [.undecided, .nothing, .pickUp(index), .pickUp(index)],
                           "the middle of the icon of cell \(index)")
        }
        // The same on the app's name, and on the cell's corners.
        XCTAssertEqual(states(frame(2).midX, frame(2).minY + 80), [.undecided, .nothing, .pickUp(2), .pickUp(2)], "the name of cell 2")
        XCTAssertEqual(states(frame(6).maxX - 0.5, 95.5), [.undecided, .nothing, .pickUp(6), .pickUp(6)], "the bottom-right corner of cell 6")

        // Inside the minus badge's square: on the badge's own middle, and on the part of the
        // icon the square covers. A tap removes that app; a move picks it up all the same.
        for index in [0, 1, 7] {
            let badge = LauncherSheetLayout.badgeFrame(cellWidth: cell).offsetBy(dx: frame(index).minX, dy: frame(index).minY)
            XCTAssertEqual(states(badge.midX, badge.midY), [.undecided, .remove(index), .pickUp(index), .pickUp(index)],
                           "the middle of the minus of cell \(index)")
            let covered = icon(index).intersection(square(index))
            XCTAssertGreaterThan(covered.width, 20, "the square covers none of the icon")
            XCTAssertGreaterThan(covered.height, 20, "the square covers none of the icon")
            XCTAssertEqual(states(covered.midX, covered.midY), [.undecided, .remove(index), .pickUp(index), .pickUp(index)],
                           "the part of the icon of cell \(index) under its minus")
        }
        // Moved less than 4 pt and lifted: still a tap.
        XCTAssertEqual(touch(square(1).midX, square(1).midY, moved: 3.9, lifted: true), .remove(1))
        XCTAssertEqual(touch(square(1).midX, square(1).midY, moved: 3.9, lifted: false), .undecided)
        XCTAssertEqual(touch(icon(1).midX, icon(1).midY, moved: 3.9, lifted: true), .nothing)

        // In the strip of a square that lies on the cell above: the eighth cell starts the
        // second row, and its minus reaches 13 pt up into the first cell. A tap there is a
        // tap on the eighth app's minus; a move picks up the first app, the cell it began on.
        let onTheCellAbove = CGPoint(x: square(7).midX, y: frame(7).minY - 6)
        XCTAssertTrue(frame(0).contains(onTheCellAbove))
        XCTAssertTrue(square(7).contains(onTheCellAbove))
        XCTAssertFalse(square(0).contains(onTheCellAbove))
        XCTAssertEqual(states(onTheCellAbove.x, onTheCellAbove.y), [.undecided, .remove(7), .pickUp(0), .pickUp(0)],
                       "the strip of the eighth app's minus that lies on the first cell")
        // The same strip with seven apps, where no eighth app has a minus: a tap on nothing.
        XCTAssertEqual(states(onTheCellAbove.x, onTheCellAbove.y, count: 7), [.undecided, .nothing, .pickUp(0), .pickUp(0)])
        // The strip that lies on the cell to the left: the second app's minus reaches 2 pt
        // into the first cell.
        let onTheCellBeside = CGPoint(x: frame(1).minX - 1, y: 10)
        XCTAssertTrue(frame(0).contains(onTheCellBeside))
        XCTAssertTrue(square(1).contains(onTheCellBeside))
        XCTAssertEqual(states(onTheCellBeside.x, onTheCellBeside.y), [.undecided, .remove(1), .pickUp(0), .pickUp(0)],
                       "the strip of the second app's minus that lies on the first cell")

        // Off every cell: not taken, whatever the finger does. The strip of a first-row
        // minus above the grid and the strip left of the 16-pt inset are the badge's own
        // button's; the empty room after the last app, and above and below the grid, is the
        // list's.
        let notTaken = [Touch](repeating: .notTaken, count: 4)
        XCTAssertTrue(square(0).contains(CGPoint(x: square(0).midX, y: -5)))
        XCTAssertEqual(states(square(0).midX, -5), notTaken, "the strip of the first app's minus above the grid")
        XCTAssertTrue(square(0).contains(CGPoint(x: 15, y: 10)))
        XCTAssertEqual(states(15, 10), notTaken, "the strip of the first app's minus left of the inset")
        XCTAssertEqual(states(400, 150), notTaken, "the empty room right of the eighth app")
        XCTAssertEqual(states(60, -20), notTaken, "above the grid")
        XCTAssertEqual(states(60, 192), notTaken, "below the grid")
        XCTAssertEqual(states(621, 10), notTaken, "right of the right inset")
        XCTAssertEqual(states(60, 100, count: 7), notTaken, "the second row's room with seven apps")
        XCTAssertEqual(states(icon(0).midX, icon(0).midY, count: 0), notTaken, "no apps")
        XCTAssertEqual(LauncherSheetLayout.myAppsTouch(began: CGPoint(x: 5, y: 5), moved: 9, lifted: true, count: 3, sheetWidth: 10), .notTaken,
                       "a sheet narrower than its insets")

        // Which minus a point is on: the square of one cell at most, off the cells too.
        func minus(_ x: CGFloat, _ y: CGFloat, count: Int = 8) -> Int? {
            LauncherSheetLayout.myAppsMinus(at: CGPoint(x: x, y: y), count: count, sheetWidth: width)
        }
        XCTAssertEqual(minus(square(0).midX, -5), 0, "the strip above the grid is the first app's minus")
        XCTAssertEqual(minus(15, 10), 0)
        XCTAssertEqual(minus(onTheCellAbove.x, onTheCellAbove.y), 7)
        XCTAssertNil(minus(onTheCellAbove.x, onTheCellAbove.y, count: 7))
        XCTAssertNil(minus(icon(0).midX, icon(0).midY))
        XCTAssertNil(minus(400, 150))
        XCTAssertNil(minus(square(0).midX, 9, count: 0))
        for index in 0..<8 {
            XCTAssertEqual(minus(square(index).midX, square(index).midY), index, "the minus of cell \(index)")
            XCTAssertEqual((0..<8).filter { square($0).intersects(square(index)) }, [index], "two minus squares share a point")
        }
    }

    /// E06-REQ-17, -03: the badge is 22 × 22 on the icon's top-left corner and takes touches
    /// 44 × 44 around its middle, which leaves the icon's middle outside it; the hint for an
    /// empty My Apps is 605 wide, 6 pt under the title, 72 high in Edit mode.
    func testTheBadgesAndTheEmptyHintsSizesAreTheDesigns() {
        let width: CGFloat = 637
        let cell = LauncherSheetLayout.cellWidth(sheetWidth: width)
        let badge = LauncherSheetLayout.badgeFrame(cellWidth: cell)
        XCTAssertEqual(badge.size, CGSize(width: 22, height: 22))
        // The mockup draws it at 9, −2 in the cell.
        XCTAssertEqual(badge.minX, 9, accuracy: 0.05)
        XCTAssertEqual(badge.minY, -2, accuracy: 0.001)
        let icon = CGRect(x: (cell - LauncherSheetLayout.iconSide) / 2, y: LauncherSheetLayout.iconTop,
                          width: LauncherSheetLayout.iconSide, height: LauncherSheetLayout.iconSide)
        XCTAssertTrue(badge.contains(icon.origin), "the badge is not on the icon's top-left corner")
        let touch = LauncherSheetLayout.badgeTouchFrame(cellWidth: cell)
        XCTAssertEqual(touch.width, 44, accuracy: 0.001)
        XCTAssertEqual(touch.height, 44, accuracy: 0.001)
        XCTAssertEqual(touch.midX, badge.midX, accuracy: 0.001)
        XCTAssertEqual(touch.midY, badge.midY, accuracy: 0.001)
        // A tap on the icon's middle is no tap on the badge, by a point each way.
        XCTAssertFalse(touch.contains(CGPoint(x: icon.midX, y: icon.midY)))
        XCTAssertGreaterThanOrEqual(icon.midX - touch.maxX, 1)
        XCTAssertGreaterThanOrEqual(icon.midY - touch.maxY, 1)
        // It stays clear of the next cell's badge.
        XCTAssertLessThan(touch.maxX, cell + touch.minX)

        XCTAssertEqual(LauncherSheetLayout.emptyFrame(sheetWidth: width, isEditing: true), CGRect(x: 16, y: 6, width: 605, height: 72))
        XCTAssertEqual(LauncherSheetLayout.emptyFrame(sheetWidth: width, isEditing: false), CGRect(x: 16, y: 6, width: 605, height: 22))
        XCTAssertEqual(LauncherSheetLayout.emptyAreaCorner, 12)
        // As the mockups draw the sheet: All Apps' title 122 pt under My Apps' in Edit mode,
        // 72 pt outside it.
        func allAppsTitle(isEditing: Bool) -> CGFloat {
            LauncherSheetLayout.sectionTitleHeight + LauncherSheetLayout.emptyFrame(sheetWidth: width, isEditing: isEditing).maxY
                + LauncherSheetLayout.emptyBottom + LauncherSheetLayout.sectionGap
        }
        XCTAssertEqual(allAppsTitle(isEditing: true), 234 - 112)
        XCTAssertEqual(allAppsTitle(isEditing: false), 184 - 112)
        XCTAssertEqual(LauncherSheetLayout.emptyFrame(sheetWidth: 10, isEditing: true).width, 0, "a sheet narrower than its insets")
    }

    /// E06-REQ-07, -25: the sheet's top is the fold line, or 60 pt from the top of the screen
    /// while the search field has the keyboard; the note is 40 pt tall, 12 pt above the fold.
    func testTheSheetsTopAndTheNotesPlace() {
        XCTAssertEqual(LauncherSheetLayout.searchingTop, 60)
        XCTAssertEqual(LauncherSheetLayout.sheetTop(foldLine: 475.5, isSearching: false), 475.5)
        XCTAssertEqual(LauncherSheetLayout.sheetTop(foldLine: 475.5, isSearching: true), 60)
        XCTAssertEqual(LauncherSheetLayout.sheetTop(foldLine: 40, isSearching: true), 40, "never below the fold line")
        XCTAssertEqual(LauncherSheetLayout.noteHeight, 40)
        XCTAssertEqual(LauncherSheetLayout.noteAboveFold, 12)
        XCTAssertEqual(LauncherSheetLayout.noteTouchMargin, 4)
    }
}
