import CoreGraphics
import XCTest
@testable import SidecarKit

/// The Mac's decisions for the launcher: which apps it lists, the order names and icons go in,
/// which apps a phone may ask for, which screen and where on it a window goes, and the answer
/// to an open request. Everything here runs on lists and screen frames written out by hand:
/// that the real Mac finds, draws, opens and moves anything is untested.
final class AppLauncherMacRulesTests: XCTestCase {
    private typealias Found = AppLauncherMacRules.Found

    private let applications = "/Applications"
    private let system = "/System/Applications"
    private let own = "/Users/sam/Applications"

    /// An app that is no link, found where it is.
    private func found(_ path: String, in folder: String?, name: String? = nil) -> Found {
        Found(folder: folder, path: path, realPath: path, displayName: name)
    }

    // MARK: - Which apps

    /// E06-REQ-05: the three Applications folders.
    func testTheMacLooksThroughItsThreeApplicationsFolders() {
        XCTAssertEqual(AppLauncherMacRules.folders(home: "/Users/sam"), [applications, system, own])
        XCTAssertEqual(AppLauncherMacRules.folders(home: "/Users/sam/"), [applications, system, own])
        XCTAssertEqual(AppLauncherMacRules.finder, "/System/Library/CoreServices/Finder.app")
    }

    /// E06-REQ-05, the rule of EXPERIENCE.md, "Which apps the Mac lists": apps in the three
    /// folders and their subfolders; Finder, which is in none, once; a link listed once as the
    /// app it leads to; an app reached twice listed once; an uninstaller in a subfolder and an
    /// app inside an app skipped; two different apps named "Tool" both kept.
    func testWhichOfTheEntriesFoundAreListed() {
        let safariReal = "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        let entries: [Found] = [
            // Finder is handed in with no folder.
            found(AppLauncherMacRules.finder, in: nil, name: "Finder"),
            found("/Applications/Xcode.app", in: applications, name: "Xcode"),
            // A link in /Applications to the real Safari, which is in none of the folders.
            Found(folder: applications, path: "/Applications/Safari.app", realPath: safariReal, displayName: "Safari"),
            found("/Applications/Utilities/Tool.app", in: applications, name: "Tool"),
            found("/Applications/Adobe/Creative Cloud Uninstaller.app", in: applications, name: "Creative Cloud Uninstaller"),
            // An app inside an app: the Mac does not look inside apps.
            found("/Applications/Xcode.app/Contents/Applications/Instruments.app", in: applications, name: "Instruments"),
            found("/System/Applications/Calculator.app", in: system, name: "Calculator"),
            found("/System/Applications/Utilities/Terminal.app", in: system, name: "Terminal"),
            // Safari again, through a second link, and Finder again.
            Found(folder: system, path: "/System/Applications/Safari.app", realPath: safariReal, displayName: "Safari"),
            found(AppLauncherMacRules.finder, in: nil, name: "Finder"),
            // The same app reached a second time, by an alias in the user's own folder.
            Found(folder: own, path: "/Users/sam/Applications/Calc alias", realPath: "/System/Applications/Calculator.app", displayName: "Calculator"),
            found("/Users/sam/Applications/Tool.app", in: own, name: "Tool"),
            found("/Users/sam/Applications/Games/Chess Club.app", in: own, name: "Chess Club"),
        ]
        let listed = AppLauncherMacRules.listed(entries)
        XCTAssertEqual(listed, [
            MacApp(id: AppLauncherMacRules.finder, name: "Finder"),
            MacApp(id: "/Applications/Xcode.app", name: "Xcode"),
            MacApp(id: safariReal, name: "Safari"),
            MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool"),
            MacApp(id: "/System/Applications/Calculator.app", name: "Calculator"),
            MacApp(id: "/System/Applications/Utilities/Terminal.app", name: "Terminal"),
            MacApp(id: "/Users/sam/Applications/Tool.app", name: "Tool"),
            MacApp(id: "/Users/sam/Applications/Games/Chess Club.app", name: "Chess Club"),
        ])
        XCTAssertEqual(listed.filter { $0.name == "Finder" }.count, 1, "Finder once")
        XCTAssertEqual(listed.filter { $0.name == "Safari" }.count, 1, "the link once, as Safari")
        XCTAssertEqual(listed.filter { $0.name == "Calculator" }.count, 1, "the app reached twice once")
        XCTAssertEqual(listed.filter { $0.name == "Tool" }.count, 2, "both apps named Tool")
        XCTAssertFalse(listed.contains { $0.name.contains("Uninstaller") }, "the uninstaller in a subfolder")
        XCTAssertFalse(listed.contains { $0.name == "Instruments" }, "the app inside an app")
        XCTAssertEqual(Set(listed.map(\.id)).count, listed.count, "every id once")
        XCTAssertEqual(AppLauncherMacRules.listed([]), [])
    }

    /// E06-REQ-05: an uninstaller at a folder's top level stays; in a subfolder it is skipped
    /// whatever the case of its name; another app in that subfolder stays.
    func testAnUninstallerIsSkippedOnlyInASubfolder() {
        let top = found("/Applications/Uninstall Tool.app", in: applications, name: "Uninstall Tool")
        let nested = found("/Applications/Vendor/UNINSTALL Vendor.app", in: applications, name: "UNINSTALL Vendor")
        let nestedLower = found("/Users/sam/Applications/Vendor/Kit/vendor uninstaller.app", in: own, name: "vendor uninstaller")
        let neighbour = found("/Applications/Vendor/Vendor.app", in: applications, name: "Vendor")
        XCTAssertEqual(AppLauncherMacRules.listed([top, nested, nestedLower, neighbour]).map(\.name), ["Uninstall Tool", "Vendor"])
        // The name counts, not the file's: an app in a subfolder that macOS shows under an
        // uninstaller's name is skipped, and one whose file only says so is not.
        let shownAsUninstaller = found("/Applications/Vendor/Remove.app", in: applications, name: "Vendor Uninstaller")
        let fileOnly = found("/Applications/Vendor/uninstall-helper.app", in: applications, name: "Helper")
        XCTAssertEqual(AppLauncherMacRules.listed([shownAsUninstaller, fileOnly]).map(\.name), ["Helper"])
        // Reached at a top level too, the app is listed: one way to it is not in a subfolder.
        let alias = Found(folder: own, path: "/Users/sam/Applications/Vendor Uninstaller", realPath: "/Applications/Vendor/Remove.app",
                          displayName: "Vendor Uninstaller")
        XCTAssertEqual(AppLauncherMacRules.listed([shownAsUninstaller, alias]),
                       [MacApp(id: "/Applications/Vendor/Remove.app", name: "Vendor Uninstaller")])
    }

    /// E06-REQ-05: an app's name is the one macOS shows for the real app, without ".app"; with
    /// none, the last part of its real place. Something that is no app is not listed.
    func testAnAppsNameAndWhatIsNoApp() {
        let link = Found(folder: applications, path: "/Applications/Browser", realPath: "/Volumes/Apps/Safari.app")
        XCTAssertEqual(AppLauncherMacRules.listed([link]), [MacApp(id: "/Volumes/Apps/Safari.app", name: "Safari")])
        let withExtension = found("/Applications/Notes.app", in: applications, name: "Notes.app")
        let localised = found("/System/Applications/Calendar.app", in: system, name: "Kalender")
        let blank = found("/Applications/Plain.app", in: applications, name: "  ")
        XCTAssertEqual(AppLauncherMacRules.listed([withExtension, localised, blank]).map(\.name), ["Notes", "Kalender", "Plain"])
        // A link that leads to a folder or a document, and a bare ".app".
        let toFolder = Found(folder: applications, path: "/Applications/Stuff", realPath: "/Users/sam/Documents/Stuff")
        let toDocument = Found(folder: applications, path: "/Applications/Read Me", realPath: "/Users/sam/Read Me.pdf")
        let bare = found("/Applications/.app", in: applications)
        XCTAssertEqual(AppLauncherMacRules.listed([toFolder, toDocument, bare]), [])
        // An entry found outside the folder it names counts as at a top level.
        let stray = found("/Volumes/Other/Uninstall Me.app", in: applications, name: "Uninstall Me")
        XCTAssertEqual(AppLauncherMacRules.listed([stray]).map(\.name), ["Uninstall Me"])
        // The order is the order found.
        let b = found("/Applications/B.app", in: applications), a = found("/Applications/A.app", in: applications)
        XCTAssertEqual(AppLauncherMacRules.listed([b, a]).map(\.name), ["B", "A"])
    }

    // MARK: - Sending order, and which apps may be opened

    private let three = [MacApp(id: "/Applications/A.app", name: "A"), MacApp(id: "/Applications/B.app", name: "B"),
                         MacApp(id: "/Applications/C.app", name: "C")]

    /// E06-REQ-05: no icon is due before a list was sent, so all three names go before the
    /// first icon; then each icon once, in the list's order.
    func testEveryNameGoesBeforeTheFirstIcon() {
        var rule = AppListSendRule()
        XCTAssertEqual(rule.waiting, [])
        XCTAssertEqual(rule.next(unsentBytes: 0), .done, "no icon before any list")
        rule.listSent(three)
        XCTAssertEqual(rule.waiting, three.map(\.id), "all three icons wait once the names have gone")
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/A.app"))
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/B.app"))
        XCTAssertEqual(rule.waiting, ["/Applications/C.app"])
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/C.app"))
        XCTAssertEqual(rule.next(unsentBytes: 0), .done)
        XCTAssertEqual(rule.next(unsentBytes: 0), .done)
        XCTAssertEqual(rule.waiting, [])
    }

    /// E06-REQ-05: a second request in the same session brings no icon a second time, also
    /// when it comes while icons still wait; only an app not seen before gets one. A new
    /// phone's rule starts over.
    func testNoIconIsSentTwiceInASession() {
        var rule = AppListSendRule()
        rule.listSent(three)
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/A.app"))
        // Asked again with B and C still waiting: they wait once, and A does not come back.
        rule.listSent(three)
        XCTAssertEqual(rule.waiting, ["/Applications/B.app", "/Applications/C.app"])
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/B.app"))
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/C.app"))
        XCTAssertEqual(rule.next(unsentBytes: 0), .done)
        // Asked a third time, with one app new on the Mac: its icon alone.
        let fresh = MacApp(id: "/Applications/D.app", name: "D")
        rule.listSent([fresh] + three)
        XCTAssertEqual(rule.waiting, ["/Applications/D.app"])
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/D.app"))
        XCTAssertEqual(rule.next(unsentBytes: 0), .done)
        rule.listSent([fresh] + three)
        XCTAssertEqual(rule.next(unsentBytes: 0), .done, "every icon has gone once")
        // One id twice in a list waits once.
        var twice = AppListSendRule()
        twice.listSent([three[0], three[0]])
        XCTAssertEqual(twice.waiting, ["/Applications/A.app"])
        // Another phone: everything goes again.
        var other = AppListSendRule()
        other.listSent(three)
        XCTAssertEqual(other.waiting.count, 3)
    }

    /// E06-REQ-05: no icon goes while more waits to be sent to the phone than the limit above
    /// which pictures are dropped; the icon is kept and goes once the backlog is down.
    func testNoIconGoesWhileTheBacklogIsOverTheLimit() {
        var rule = AppListSendRule()
        rule.listSent(three)
        XCTAssertEqual(rule.next(unsentBytes: FrameDropper.backlogLimit + 1), .wait)
        XCTAssertEqual(rule.next(unsentBytes: 50_000_000), .wait)
        XCTAssertEqual(rule.waiting.count, 3, "waiting used no icon up")
        XCTAssertEqual(rule.next(unsentBytes: FrameDropper.backlogLimit), .send("/Applications/A.app"), "at the limit it goes")
        XCTAssertEqual(rule.next(unsentBytes: FrameDropper.backlogLimit + 1), .wait)
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/B.app"))
        XCTAssertEqual(rule.next(unsentBytes: 0), .send("/Applications/C.app"))
        // With none waiting there is nothing to hold back.
        XCTAssertEqual(rule.next(unsentBytes: 50_000_000), .done)
    }

    /// E06-REQ-08: only an app in the list last sent may be opened; before any list, none.
    func testOnlyAnAppInTheListLastSentMayBeOpened() {
        var rule = AppListSendRule()
        XCTAssertFalse(rule.mayOpen("/Applications/A.app"), "before any list")
        XCTAssertFalse(rule.mayOpen(""))
        rule.listSent(three)
        XCTAssertTrue(rule.mayOpen("/Applications/A.app"))
        XCTAssertTrue(rule.mayOpen("/Applications/C.app"))
        XCTAssertFalse(rule.mayOpen("/Applications/D.app"))
        XCTAssertFalse(rule.mayOpen("/usr/bin/open"))
        XCTAssertFalse(rule.mayOpen("/Applications/a.app"), "letter for letter")
        XCTAssertFalse(rule.mayOpen("/Applications/A.app/"))
        // It does not depend on whether the icon has gone.
        _ = rule.next(unsentBytes: 0)
        XCTAssertTrue(rule.mayOpen("/Applications/A.app"))
        XCTAssertTrue(rule.mayOpen("/Applications/B.app"))
        // The list last sent, not one before it.
        rule.listSent([three[1]])
        XCTAssertFalse(rule.mayOpen("/Applications/A.app"))
        XCTAssertTrue(rule.mayOpen("/Applications/B.app"))
        rule.listSent([])
        XCTAssertFalse(rule.mayOpen("/Applications/B.app"))
        // An id that may not be opened is answered "could not open".
        XCTAssertEqual(AppLauncherMacRules.result(for: "/Applications/D.app", outcome: .notInList),
                       AppOpenResult(id: "/Applications/D.app", opened: false))
    }

    // MARK: - Target screen

    /// A main screen, the phone's display to its right and a monitor to its left.
    private let mainFrame = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private let phoneFrame = CGRect(x: 1512, y: 100, width: 1032, height: 774)
    private let monitorFrame = CGRect(x: -1920, y: -200, width: 1920, height: 1080)

    /// E06-REQ-09, -10: the phone's own display; in Mirror mode the main screen; in All
    /// Displays the screen the pointer is on, and the phone's display with the pointer on none.
    func testWhichScreenAnAppGoesTo() {
        let screens: [(id: UInt32, frame: CGRect)] = [(id: 1, frame: mainFrame), (id: 2, frame: monitorFrame)]
        func target(mirror: Bool = false, all: [(id: UInt32, frame: CGRect)]? = nil, pointer: CGPoint? = nil) -> UInt32 {
            AppLauncherMacRules.targetScreen(phoneDisplay: 7, mainDisplay: 1, isMirror: mirror, allDisplays: all, pointer: pointer)
        }
        // The phone shows its own display, wherever the pointer is.
        XCTAssertEqual(target(), 7)
        XCTAssertEqual(target(pointer: CGPoint(x: 100, y: 100)), 7)
        XCTAssertEqual(target(pointer: CGPoint(x: -500, y: 300)), 7)
        // All Displays: the screen under the pointer.
        XCTAssertEqual(target(all: screens, pointer: CGPoint(x: -500, y: 300)), 2, "the pointer is on screen 2")
        XCTAssertEqual(target(all: screens, pointer: CGPoint(x: 700, y: 500)), 1)
        XCTAssertEqual(target(all: screens + [(id: 7, frame: phoneFrame)], pointer: CGPoint(x: 2000, y: 400)), 7)
        // All Displays with the pointer on no listed screen, or with none read: the phone's display.
        XCTAssertEqual(target(all: screens, pointer: CGPoint(x: 2000, y: 400)), 7)
        XCTAssertEqual(target(all: screens, pointer: CGPoint(x: 5000, y: 5000)), 7)
        XCTAssertEqual(target(all: screens, pointer: nil), 7)
        XCTAssertEqual(target(all: [], pointer: CGPoint(x: 700, y: 500)), 7)
        // Mirror mode: the main screen, which the phone shows.
        XCTAssertEqual(target(mirror: true), 1)
        XCTAssertEqual(target(mirror: true, all: screens, pointer: CGPoint(x: -500, y: 300)), 1)
    }

    /// E06-REQ-09, -10: the area a window goes to is the screen's part free of the menu bar
    /// and the Dock, turned over to count from the main screen's top; with none, the screen.
    func testTheTargetAreaIsTheScreensFreePart() {
        // The main screen, 1512 × 982: a 38-pt menu bar and a Dock 70 pt high. AppKit counts
        // up from the bottom, so the free part starts 70 up.
        let free = AppLauncherMacRules.targetArea(usable: CGRect(x: 0, y: 70, width: 1512, height: 874),
                                                  mainScreenHeight: 982, bounds: mainFrame)
        XCTAssertEqual(free, CGRect(x: 0, y: 38, width: 1512, height: 874))
        // The phone's display, right of the main screen and 100 pt lower: AppKit has its
        // bottom edge at 982 - 100 - 774 = 108.
        let phone = AppLauncherMacRules.targetArea(usable: CGRect(x: 1512, y: 108, width: 1032, height: 774),
                                                   mainScreenHeight: 982, bounds: phoneFrame)
        XCTAssertEqual(phone, phoneFrame)
        // A monitor above the main screen's top has a negative top.
        let monitor = AppLauncherMacRules.targetArea(usable: CGRect(x: -1920, y: 102, width: 1920, height: 1055),
                                                     mainScreenHeight: 982, bounds: monitorFrame)
        XCTAssertEqual(monitor, CGRect(x: -1920, y: -175, width: 1920, height: 1055))
        // No free part known, or an empty one: the whole screen.
        XCTAssertEqual(AppLauncherMacRules.targetArea(usable: nil, mainScreenHeight: 982, bounds: phoneFrame), phoneFrame)
        XCTAssertEqual(AppLauncherMacRules.targetArea(usable: .zero, mainScreenHeight: 982, bounds: phoneFrame), phoneFrame)
    }

    // MARK: - Window placement

    /// E06-REQ-09, -10: a window on the main screen lands with its middle inside the phone's
    /// display; one larger than that display lands with its top-left corner at the display's
    /// top-left corner and keeps its size; one already on it stays where it is.
    func testWhereAWindowGoes() {
        let area = phoneFrame
        // On the main screen, and small enough: into the middle of the phone's display.
        let onMain = CGRect(x: 200, y: 150, width: 800, height: 600)
        guard case .moves(let origin) = AppLauncherMacRules.placement(of: onMain, in: area) else {
            return XCTFail("a window on the main screen stayed there")
        }
        let moved = CGRect(origin: origin, size: onMain.size)
        XCTAssertTrue(area.contains(CGPoint(x: moved.midX, y: moved.midY)), "its middle is not in the phone's display: \(moved)")
        XCTAssertTrue(area.contains(moved), "a window that fits is not whole on the phone's display: \(moved)")
        XCTAssertEqual(moved.midX, area.midX, accuracy: 1)
        XCTAssertEqual(moved.midY, area.midY, accuracy: 1)
        XCTAssertEqual(AppLauncherMacRules.placement(of: moved, in: area), .stays, "once there it stays")

        // Larger than the phone's display: to its top-left corner, size kept.
        let wide = CGRect(x: 100, y: 100, width: 1400, height: 700)
        XCTAssertEqual(AppLauncherMacRules.placement(of: wide, in: area), .moves(to: CGPoint(x: 1512, y: 100)))
        let tall = CGRect(x: 100, y: 50, width: 600, height: 900)
        XCTAssertEqual(AppLauncherMacRules.placement(of: tall, in: area), .moves(to: area.origin))
        let both = CGRect(x: -1800, y: -100, width: 1900, height: 1000)
        XCTAssertEqual(AppLauncherMacRules.placement(of: both, in: area), .moves(to: area.origin))

        // Already on the phone's display: it stays, also when part of it hangs over the edge.
        XCTAssertEqual(AppLauncherMacRules.placement(of: CGRect(x: 1600, y: 200, width: 500, height: 400), in: area), .stays)
        XCTAssertEqual(AppLauncherMacRules.placement(of: CGRect(x: 2200, y: 600, width: 500, height: 400), in: area), .stays)
        XCTAssertEqual(AppLauncherMacRules.placement(of: CGRect(x: 1400, y: 0, width: 1400, height: 1000), in: area), .stays,
                       "a large window whose middle is on the phone's display")
        // Its middle just off the display: it moves.
        XCTAssertNotEqual(AppLauncherMacRules.placement(of: CGRect(x: 1100, y: 200, width: 800, height: 400), in: area), .stays)
        // A window exactly as large as the area fits: it covers it.
        XCTAssertEqual(AppLauncherMacRules.placement(of: CGRect(x: 0, y: 0, width: 1032, height: 774), in: area), .moves(to: area.origin))
        // On another screen to the left, the same.
        guard case .moves(let fromMonitor) = AppLauncherMacRules.placement(of: CGRect(x: -1500, y: 0, width: 400, height: 300), in: area) else {
            return XCTFail("a window on the monitor stayed there")
        }
        XCTAssertEqual(fromMonitor, CGPoint(x: 1828, y: 337))
        // No area to put it in: it stays.
        XCTAssertEqual(AppLauncherMacRules.placement(of: onMain, in: .zero), .stays)
    }

    // MARK: - The answer

    /// E06-REQ-25: only a failure to open is "could not open"; an app that opened and whose
    /// window did not move is "opened", so the phone shows nothing.
    func testTheAnswerToAnOpenRequest() {
        let id = "/Applications/Broken App.app"
        XCTAssertEqual(AppLauncherMacRules.result(for: id, outcome: .openFailed), AppOpenResult(id: id, opened: false))
        XCTAssertEqual(AppLauncherMacRules.result(for: id, outcome: .opened(windowMoved: true)), AppOpenResult(id: id, opened: true))
        XCTAssertEqual(AppLauncherMacRules.result(for: id, outcome: .opened(windowMoved: false)), AppOpenResult(id: id, opened: true))
        XCTAssertEqual(AppLauncherMacRules.result(for: id, outcome: .notInList), AppOpenResult(id: id, opened: false))
        XCTAssertEqual(AppLauncherMacRules.result(for: "", outcome: .openFailed).id, "", "the id asked for comes back as it was")
    }
}
