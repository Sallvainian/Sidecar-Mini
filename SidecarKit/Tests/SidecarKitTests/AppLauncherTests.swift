import CoreGraphics
import XCTest
@testable import SidecarKit

/// The phone's decisions for the launcher sheet: the two sections and their order, the search,
/// the identifiers, the wording, what the list area shows while the Mac has not answered, the
/// Mac's name, the "Couldn't open" note's time and the sheet's sizes.
final class AppLauncherTests: XCTestCase {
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
