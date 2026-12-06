import XCTest
@testable import SidecarKit

/// The Mac's three decisions about its desktops: which belong to the phone's screen, when to
/// send a new list, and what to do when a private Apple function is missing.
///
/// The descriptions below are written out by hand in the shape macOS uses for its answer to
/// `CGSCopyManagedDisplaySpaces`: one entry per screen with "Display Identifier", "Spaces" and
/// "Current Space", and for each space "ManagedSpaceID", "id64", "type" (0 a desktop, 4 an app
/// in full screen), "uuid" and "wsid". They are not recordings: that a real Mac answers in
/// this shape is untested, and so is the Mac app reading it.
final class DesktopRulesTests: XCTestCase {
    private let phoneScreen = "5A2C7E10-91B4-4D6F-8E33-0C1D2B3A4F55"
    private let builtInScreen = "37D8832A-2D66-02CA-B9F7-8F30A301B230"

    // MARK: - Descriptions in macOS's shape

    private func space(_ id: Int, type: Int = 0) -> [String: Any] {
        ["ManagedSpaceID": id, "id64": id, "type": type, "uuid": "SPACE-\(id)", "wsid": id]
    }

    /// An app in full screen: type 4, with the tiles macOS lists for it.
    private func fullScreenApp(_ id: Int) -> [String: Any] {
        var entry = space(id, type: 4)
        entry["pid"] = 4242
        entry["TileLayoutManager"] = ["TileSpaces": [["appName": "Safari", "pid": 4242, "name": "Start Page"]]]
        return entry
    }

    private func screen(_ identifier: String, _ spaces: [[String: Any]], current: [String: Any]?) -> [String: Any] {
        var entry: [String: Any] = ["Display Identifier": identifier, "Spaces": spaces]
        if let current { entry["Current Space"] = current }
        return entry
    }

    /// The phone's screen with desktops 11 to 14 on desktop 12, and the built-in screen with
    /// desktops 1 to 3 on desktop 3.
    private var twoScreens: [[String: Any]] {
        [
            screen(builtInScreen, [space(1), space(2), space(3)], current: space(3)),
            screen(phoneScreen, [space(11), space(12), space(13), space(14)], current: space(12)),
        ]
    }

    /// A source in which every function is there and macOS describes `displays`.
    private func source(_ displays: [[String: Any]]?, screen: String? = nil, mirrors: String? = nil,
                        missing: Set<String> = []) -> DesktopSource {
        DesktopSource(hasFunction: { !missing.contains($0) },
                      description: { displays },
                      screen: { (screen ?? self.phoneScreen, mirrors) })
    }

    // MARK: - Which desktops belong to the phone's screen

    /// E02-REQ-01: the phone screen's four desktops in order, the second current, and nothing
    /// from the built-in screen, which is on another desktop.
    func testTheListIsThePhoneScreensDesktopsNotTheBuiltInScreens() {
        let list = DesktopListRule.list(from: twoScreens, screen: phoneScreen, mirrors: nil)
        XCTAssertEqual(list, DesktopList(ids: [11, 12, 13, 14], current: 12))
        XCTAssertEqual(list?.currentNumber, 2)
        // The order of the screens does not matter, nor does upper or lower case.
        XCTAssertEqual(DesktopListRule.list(from: twoScreens.reversed(), screen: phoneScreen.lowercased(), mirrors: nil),
                       DesktopList(ids: [11, 12, 13, 14], current: 12))
        // The built-in screen's own list is the other one.
        XCTAssertEqual(DesktopListRule.list(from: twoScreens, screen: builtInScreen, mirrors: nil),
                       DesktopList(ids: [1, 2, 3], current: 3))
    }

    /// E02-REQ-01, error handling: when macOS describes several screens and the phone's is not
    /// among them, there is no list. Guessing would show another screen's desktops.
    func testNoListWhenThePhoneScreenIsNotAmongSeveral() {
        XCTAssertNil(DesktopListRule.list(from: twoScreens, screen: "SOME-OTHER-SCREEN", mirrors: nil))
        XCTAssertNil(DesktopListRule.list(from: twoScreens, screen: nil, mirrors: nil), "macOS gave the phone's display no identifier")
        XCTAssertNil(DesktopListRule.list(from: [], screen: phoneScreen, mirrors: nil), "macOS described no screen")
        // An entry without a list of spaces cannot be read.
        XCTAssertNil(DesktopListRule.list(from: [["Display Identifier": phoneScreen]], screen: phoneScreen, mirrors: nil))
        // "Main" is the shared list only when it is the one entry. Beside another screen's entry
        // it is one screen among several, and the phone's is still not among them.
        let mainAndAnother = [
            screen("Main", [space(31), space(32)], current: space(31)),
            screen(builtInScreen, [space(1), space(2), space(3)], current: space(3)),
        ]
        XCTAssertNil(DesktopListRule.list(from: mainAndAnother, screen: phoneScreen, mirrors: nil))
        XCTAssertNil(DesktopListRule.list(from: mainAndAnother.reversed(), screen: phoneScreen, mirrors: nil))
    }

    /// E02-REQ-03: while the phone's display mirrors the main display, the list is the main
    /// display's, which has its own entry. The phone's display has none of its own then.
    func testAMirroringPhoneGetsTheMirroredDisplaysDesktops() {
        let external = "9F1E2D3C-4B5A-6978-8A9B-0C1D2E3F4A5B"
        let displays = [
            screen(builtInScreen, [space(1), space(2), space(3)], current: space(2)),
            screen(external, [space(21), space(22)], current: space(21)),
        ]
        XCTAssertEqual(DesktopListRule.list(from: displays, screen: phoneScreen, mirrors: builtInScreen),
                       DesktopList(ids: [1, 2, 3], current: 2))
        // The mirrored display's entry is used even if the phone's display had one too.
        XCTAssertEqual(DesktopListRule.list(from: twoScreens, screen: phoneScreen, mirrors: builtInScreen),
                       DesktopList(ids: [1, 2, 3], current: 3))
    }

    /// E02-REQ-04: with "Displays have separate Spaces" off, macOS describes one screen, named
    /// "Main", whose desktops every screen shares. That one list is the phone's.
    func testSharedDesktopsGiveTheOneList() {
        let shared = [screen("Main", [space(1), space(2), space(3)], current: space(3))]
        XCTAssertEqual(DesktopListRule.list(from: shared, screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [1, 2, 3], current: 3))
        XCTAssertEqual(DesktopListRule.list(from: shared, screen: phoneScreen, mirrors: builtInScreen),
                       DesktopList(ids: [1, 2, 3], current: 3))
        XCTAssertEqual(DesktopListRule.list(from: shared, screen: nil, mirrors: nil), DesktopList(ids: [1, 2, 3], current: 3))
    }

    /// E02-REQ-04, and the story's high-risk case: only an entry named "Main" is shared. When
    /// macOS describes one screen under that screen's own identifier, and it is not the phone's,
    /// there is no list: the phone's new display is not described yet, and the built-in
    /// screen's desktops are not the phone's.
    func testALoneEntryForAnotherScreenGivesNoList() {
        let builtInOnly = [screen(builtInScreen, [space(1), space(2), space(3)], current: space(3))]
        XCTAssertNil(DesktopListRule.list(from: builtInOnly, screen: phoneScreen, mirrors: nil))
        XCTAssertNil(DesktopListRule.list(from: builtInOnly, screen: nil, mirrors: nil), "macOS gave the phone's display no identifier")
        XCTAssertNil(DesktopListRule.list(from: [screen("", [space(1)], current: space(1))], screen: phoneScreen, mirrors: nil))
        XCTAssertNil(DesktopListRule.list(from: [["Spaces": [space(1)]]], screen: phoneScreen, mirrors: nil), "an entry with no identifier")
        // The lone entry is used when it is the screen asked for: the phone's own, or the one it mirrors.
        XCTAssertEqual(DesktopListRule.list(from: builtInOnly, screen: phoneScreen, mirrors: builtInScreen),
                       DesktopList(ids: [1, 2, 3], current: 3))
        XCTAssertEqual(DesktopListRule.list(from: builtInOnly, screen: builtInScreen, mirrors: nil),
                       DesktopList(ids: [1, 2, 3], current: 3))
        // "Main" in any case is the shared list.
        XCTAssertEqual(DesktopListRule.list(from: [screen("main", [space(1), space(2)], current: space(2))], screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [1, 2], current: 2))
    }

    /// The list and a desktop switch choose the screen's entry with one rule, which also says
    /// whether the entry is the shared "Main" one: the mirrored screen's entry, else the
    /// phone's own, else a lone "Main", else none.
    func testOneRuleChoosesTheScreensEntryAndSaysWhetherItIsShared() throws {
        func identifier(_ entry: DesktopListRule.Entry?) -> String? { entry?.entry["Display Identifier"] as? String }
        let own = try XCTUnwrap(DesktopListRule.entry(in: twoScreens, screen: phoneScreen, mirrors: nil))
        XCTAssertEqual(identifier(own), phoneScreen)
        XCTAssertFalse(own.isShared)
        let mirrored = try XCTUnwrap(DesktopListRule.entry(in: twoScreens, screen: phoneScreen, mirrors: builtInScreen))
        XCTAssertEqual(identifier(mirrored), builtInScreen)
        XCTAssertFalse(mirrored.isShared)
        XCTAssertEqual(identifier(DesktopListRule.entry(in: twoScreens.reversed(), screen: phoneScreen.lowercased(), mirrors: nil)), phoneScreen)

        for name in ["Main", "main", "MAIN"] {
            let shared = [screen(name, [space(1), space(2), space(3)], current: space(3))]
            for mirrors in [nil, builtInScreen] {
                let entry = try XCTUnwrap(DesktopListRule.entry(in: shared, screen: phoneScreen, mirrors: mirrors), name)
                XCTAssertEqual(identifier(entry), name)
                XCTAssertTrue(entry.isShared, name)
            }
        }

        // None: the phone's screen is not described, among several or alone.
        XCTAssertNil(DesktopListRule.entry(in: twoScreens, screen: "SOME-OTHER-SCREEN", mirrors: nil))
        XCTAssertNil(DesktopListRule.entry(in: [twoScreens[0]], screen: phoneScreen, mirrors: nil))
        XCTAssertNil(DesktopListRule.entry(in: [], screen: phoneScreen, mirrors: nil))
        let mainAndAnother = [screen("Main", [space(31)], current: space(31)), twoScreens[0]]
        XCTAssertNil(DesktopListRule.entry(in: mainAndAnother, screen: phoneScreen, mirrors: nil))

        // The list is made from that entry, and from nothing else.
        for (screen, mirrors) in [(phoneScreen, nil), (phoneScreen, builtInScreen), (builtInScreen, nil), ("GONE", nil)] as [(String, String?)] {
            let chosen = DesktopListRule.entry(in: twoScreens, screen: screen, mirrors: mirrors)
            XCTAssertEqual(DesktopListRule.list(from: twoScreens, screen: screen, mirrors: mirrors),
                           chosen.flatMap { DesktopListRule.list(of: $0.entry) }, "\(screen) mirroring \(mirrors ?? "none")")
        }
    }

    /// The same case through the send rule: while macOS describes only the built-in screen
    /// nothing is sent, and the phone's list goes out once its screen is described.
    func testNothingIsSentUntilThePhoneScreenIsDescribed() {
        var rule = DesktopSendRule()
        let builtInOnly = [screen(builtInScreen, [space(1), space(2), space(3)], current: space(3))]
        for _ in 0..<3 {
            let answer: DesktopList? = rule.check(source(builtInOnly))
            XCTAssertNil(answer, "the built-in screen's desktops were sent to the phone")
        }
        XCTAssertNil(rule.lastSent)
        XCTAssertEqual(rule.check(source(twoScreens)), DesktopList(ids: [11, 12, 13, 14], current: 12))
        XCTAssertNil(rule.check(source(twoScreens)), "nothing changed")
        // Only the built-in screen again: nothing is sent, and the phone keeps its list.
        XCTAssertNil(rule.check(source(builtInOnly)))
        XCTAssertEqual(rule.lastSent, DesktopList(ids: [11, 12, 13, 14], current: 12))
    }

    /// E02-REQ-05 and -09: an app in full screen (a space of type 4) gets no entry, and while
    /// it is the current space no desktop is marked current. A space with no id is skipped.
    func testAFullScreenAppIsLeftOutAndIsNeverCurrent() {
        let spaces = [space(11), space(12), fullScreenApp(40), space(13)]
        let onADesktop = [screen(phoneScreen, spaces, current: space(13))]
        XCTAssertEqual(DesktopListRule.list(from: onADesktop, screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [11, 12, 13], current: 13))

        let onTheApp = [screen(phoneScreen, spaces, current: fullScreenApp(40))]
        let list = DesktopListRule.list(from: onTheApp, screen: phoneScreen, mirrors: nil)
        XCTAssertEqual(list, DesktopList(ids: [11, 12, 13], current: nil))
        XCTAssertNil(list?.currentNumber)

        // A space with no id, one with no type (a desktop), one with only "id64", and other
        // types that are not desktops.
        let odd: [[String: Any]] = [
            ["type": 0, "uuid": "NO-ID"], ["ManagedSpaceID": 31, "uuid": "NO-TYPE"], ["id64": 32, "type": 0],
            space(33, type: 2), space(34, type: 6), ["ManagedSpaceID": "thirty-five", "type": 0],
        ]
        XCTAssertEqual(DesktopListRule.list(from: [screen(phoneScreen, odd, current: ["id64": 32])], screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [31, 32], current: 32))
        // No current space at all, and a screen with nothing but an app in full screen.
        XCTAssertEqual(DesktopListRule.list(from: [screen(phoneScreen, [space(11)], current: nil)], screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [11], current: nil))
        XCTAssertEqual(DesktopListRule.list(from: [screen(phoneScreen, [fullScreenApp(40)], current: fullScreenApp(40))],
                                            screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [], current: nil))
    }

    /// macOS hands its answer over as Objective-C numbers and strings, not Swift ones.
    func testTheRuleReadsObjectiveCNumbersAndStrings() {
        func objcSpace(_ id: UInt64, type: Int) -> [String: Any] {
            ["ManagedSpaceID": NSNumber(value: id), "id64": NSNumber(value: id), "type": NSNumber(value: type),
             "uuid": NSString(string: "SPACE")]
        }
        let big: UInt64 = 1 << 40
        let entry = NSDictionary(dictionary: [
            "Display Identifier": NSString(string: phoneScreen),
            "Spaces": NSArray(array: [objcSpace(7, type: 0), objcSpace(8, type: 4), objcSpace(big, type: 0)]),
            "Current Space": NSDictionary(dictionary: objcSpace(big, type: 0)),
        ])
        let displays = NSArray(array: [entry]) as? [[String: Any]]
        XCTAssertEqual(DesktopListRule.list(from: displays ?? [], screen: phoneScreen, mirrors: nil),
                       DesktopList(ids: [7, big], current: big))
    }

    // MARK: - When to send

    /// E02-REQ-02: after the first list, a new one goes out for a desktop added, one moved, one
    /// removed and another made current, and nothing goes out while nothing changed.
    func testANewListIsSentForEachChangeAndNothingForNone() {
        var rule = DesktopSendRule()
        XCTAssertNil(rule.lastSent)
        func check(_ spaces: [Int], current: Int) -> DesktopList? {
            rule.check(source([screen(phoneScreen, spaces.map { space($0) }, current: space(current)),
                               screen(builtInScreen, [space(1), space(2)], current: space(1))]))
        }
        // The first check sends the list as it stands.
        XCTAssertEqual(check([11, 12, 13, 14], current: 12), DesktopList(ids: [11, 12, 13, 14], current: 12))
        XCTAssertNil(check([11, 12, 13, 14], current: 12), "nothing changed")
        XCTAssertNil(check([11, 12, 13, 14], current: 12), "nothing changed")
        // Added.
        XCTAssertEqual(check([11, 12, 13, 14, 15], current: 12), DesktopList(ids: [11, 12, 13, 14, 15], current: 12))
        XCTAssertNil(check([11, 12, 13, 14, 15], current: 12), "nothing changed")
        // Moved: the same desktops, the same one current, another order.
        XCTAssertEqual(check([12, 11, 13, 14, 15], current: 12), DesktopList(ids: [12, 11, 13, 14, 15], current: 12))
        XCTAssertNil(check([12, 11, 13, 14, 15], current: 12), "nothing changed")
        // Removed.
        XCTAssertEqual(check([12, 11, 13, 14], current: 12), DesktopList(ids: [12, 11, 13, 14], current: 12))
        XCTAssertNil(check([12, 11, 13, 14], current: 12), "nothing changed")
        // Another made current.
        XCTAssertEqual(check([12, 11, 13, 14], current: 14), DesktopList(ids: [12, 11, 13, 14], current: 14))
        XCTAssertNil(check([12, 11, 13, 14], current: 14), "nothing changed")
        XCTAssertEqual(rule.lastSent, DesktopList(ids: [12, 11, 13, 14], current: 14))

        // A change on the built-in screen alone is not a change for the phone.
        XCTAssertNil(rule.check(source([screen(phoneScreen, [space(12), space(11), space(13), space(14)], current: space(14)),
                                        screen(builtInScreen, [space(1), space(2), space(3)], current: space(3))])))
    }

    /// E02-REQ-02: checked every 0.5 s, each change reaches the phone within 1 s. The clock is
    /// the test's own: the rule has none, and the Mac app's timer calls it every `checkEvery`.
    func testEachChangeIsSentWithinOneSecondOnATestClock() {
        XCTAssertEqual(DesktopSendRule.checkEvery, 0.5)
        // What macOS describes from each moment on, in seconds on the test clock.
        let moments: [(at: TimeInterval, ids: [UInt64], current: UInt64)] = [
            (0.0, [11, 12, 13, 14], 12),
            (0.74, [11, 12, 13, 14, 15], 12),   // added
            (1.51, [12, 11, 13, 14, 15], 12),   // moved
            (2.5, [12, 11, 13, 14], 12),        // removed, exactly on a check
            (4.49, [12, 11, 13, 14], 14),       // another made current
        ]
        var rule = DesktopSendRule()
        var sent: [(at: TimeInterval, list: DesktopList)] = []
        var checks = 0
        var clock: TimeInterval = 0
        while clock <= 8 {
            let now = moments.last { $0.at <= clock }!
            let displays = [screen(phoneScreen, now.ids.map { space(Int($0)) }, current: space(Int(now.current)))]
            if let list = rule.check(source(displays)) { sent.append((clock, list)) }
            checks += 1
            clock += DesktopSendRule.checkEvery
        }
        XCTAssertEqual(checks, 17)
        XCTAssertEqual(sent.map(\.list), moments.map { DesktopList(ids: $0.ids, current: $0.current) },
                       "one list for each change, and none while nothing changed")
        for (moment, sending) in zip(moments, sent) {
            XCTAssertGreaterThanOrEqual(sending.at, moment.at)
            XCTAssertLessThanOrEqual(sending.at - moment.at, 1, "the change at \(moment.at) s was sent at \(sending.at) s")
        }
    }

    /// E02-REQ-02, error handling: while no list can be read, nothing is sent and the last list
    /// is kept, so the same list is not sent again once it can be read.
    func testNothingIsSentAndTheLastListIsKeptWhileNoListCanBeRead() {
        var rule = DesktopSendRule()
        let first = DesktopList(ids: [11, 12, 13, 14], current: 12)
        XCTAssertEqual(rule.check(source(twoScreens)), first)

        XCTAssertNil(rule.check(source(nil)), "macOS gave no description")
        XCTAssertEqual(rule.lastSent, first)
        XCTAssertNil(rule.check(source(twoScreens, screen: "GONE")), "the phone's screen is not described")
        XCTAssertEqual(rule.lastSent, first)
        XCTAssertNil(rule.check(source([])), "macOS described no screen")
        XCTAssertEqual(rule.lastSent, first)

        XCTAssertNil(rule.check(source(twoScreens)), "readable again and unchanged")
        // A rule that never read a list sends nothing and has sent nothing.
        var blind = DesktopSendRule()
        XCTAssertNil(blind.check(source(nil)))
        XCTAssertNil(blind.lastSent)
    }

    /// E02-REQ-03 through the send rule: the source says which display the phone mirrors.
    func testTheSendRuleFollowsMirroring() {
        var rule = DesktopSendRule()
        XCTAssertEqual(rule.check(source(twoScreens)), DesktopList(ids: [11, 12, 13, 14], current: 12))
        XCTAssertEqual(rule.check(source(twoScreens, mirrors: builtInScreen)), DesktopList(ids: [1, 2, 3], current: 3),
                       "mirroring turned on is a change")
        XCTAssertNil(rule.check(source(twoScreens, mirrors: builtInScreen)))
    }

    // MARK: - A missing private function

    func testTheTwoRequiredFunctions() {
        XCTAssertEqual(DesktopFunctions.required, ["CGSMainConnectionID", "CGSCopyManagedDisplaySpaces"])
        XCTAssertEqual(DesktopFunctions.missing(in: source(twoScreens)), [])
        XCTAssertEqual(DesktopFunctions.missing(in: source(twoScreens, missing: ["CGSMainConnectionID"])), ["CGSMainConnectionID"])
        XCTAssertEqual(DesktopFunctions.missing(in: source(twoScreens, missing: ["CGSCopyManagedDisplaySpaces"])),
                       ["CGSCopyManagedDisplaySpaces"])
        XCTAssertEqual(DesktopFunctions.missing(in: source(twoScreens, missing: Set(DesktopFunctions.required))),
                       DesktopFunctions.required)
    }

    /// E02-REQ-14: with either function missing nothing is sent, and macOS is never asked for
    /// its description, so the missing function is never called. The rule's only answers are a
    /// list to send or nothing, so the session is not touched. Once both are found, the list
    /// is sent.
    func testWithAFunctionMissingNothingIsSentAndNothingIsCalled() {
        for missing in [["CGSCopyManagedDisplaySpaces"], ["CGSMainConnectionID"], DesktopFunctions.required] {
            var rule = DesktopSendRule()
            var asked = 0
            let lacking = DesktopSource(hasFunction: { !missing.contains($0) },
                                        description: { asked += 1; return self.twoScreens },
                                        screen: { asked += 1; return (self.phoneScreen, nil) })
            for _ in 0..<5 {
                let answer: DesktopList? = rule.check(lacking)
                XCTAssertNil(answer, "\(missing) missing")
            }
            XCTAssertEqual(asked, 0, "macOS was asked with \(missing) missing")
            XCTAssertNil(rule.lastSent)

            // Both found later: the list goes out on the next check.
            XCTAssertEqual(rule.check(source(twoScreens)), DesktopList(ids: [11, 12, 13, 14], current: 12))
            // Missing again: nothing is sent, and the phone keeps what it has.
            XCTAssertNil(rule.check(lacking))
            XCTAssertEqual(asked, 0)
            XCTAssertEqual(rule.lastSent, DesktopList(ids: [11, 12, 13, 14], current: 12))
        }
    }
}
