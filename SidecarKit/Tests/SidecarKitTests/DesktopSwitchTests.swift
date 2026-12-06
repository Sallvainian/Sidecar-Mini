import XCTest
@testable import SidecarKit

/// The Mac's decision when the phone asks for a desktop: which way, how many presses of
/// Control and an arrow key, when each is due, and when to press nothing at all.
///
/// The descriptions are written out by hand in the shape macOS uses for its answer to
/// `CGSCopyManagedDisplaySpaces`, as in `DesktopRulesTests`. They are not recordings. These
/// tests check the plan, not that a Mac moved: that the presses switch a real Mac's desktops,
/// and that an app in full screen counts as one press there, is untested.
final class DesktopSwitchTests: XCTestCase {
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

    /// A source in which every function is there and macOS describes `displays`.
    private func source(_ displays: [[String: Any]]?, screen: String? = nil, mirrors: String? = nil,
                        missing: Set<String> = []) -> DesktopSource {
        DesktopSource(hasFunction: { !missing.contains($0) },
                      description: { displays },
                      screen: { (screen ?? self.phoneScreen, mirrors) })
    }

    /// The phone's screen with desktops 101 to 109 (desktop N has id 100 + N), on desktop
    /// `current`.
    private func nineDesktops(current: Int) -> [[String: Any]] {
        [screen(phoneScreen, (1...9).map { space(100 + $0) }, current: space(100 + current))]
    }

    private func plan(_ id: UInt64, _ displays: [[String: Any]]?, screen: String? = nil, mirrors: String? = nil) -> DesktopSwitchPlan? {
        DesktopSwitchRule.plan(for: DesktopRequest(id: id), from: source(displays, screen: screen, mirrors: mirrors))
    }

    private func assertDue(_ plan: DesktopSwitchPlan, file: StaticString = #filePath, line: UInt = #line) {
        let due = plan.dueTimes
        XCTAssertEqual(due.count, plan.presses, "one time for each press", file: file, line: line)
        XCTAssertEqual(due.first, 0, "the first press is not due at once", file: file, line: line)
        for (earlier, later) in zip(due, due.dropFirst()) {
            XCTAssertGreaterThan(later, earlier, "a press is not due later than the one before: \(due)", file: file, line: line)
        }
        XCTAssertLessThanOrEqual(due.last ?? 0, 1, "the last press is due after 1 s: \(due)", file: file, line: line)
    }

    // MARK: - Direction, presses and timing

    /// E02-REQ-15: nine desktops. From desktop 6 to desktop 9 is 3 presses of Control-Right;
    /// from desktop 9 to desktop 1 is 8 of Control-Left. The first press is due at once, each
    /// later than the one before, the last within 1 s.
    func testNineDesktopsSixToNineThenNineToOne() throws {
        let right = try XCTUnwrap(plan(109, nineDesktops(current: 6)))
        XCTAssertEqual(right.direction, .right)
        XCTAssertEqual(right.presses, 3)
        XCTAssertEqual(right.keyCode, MacKey.rightArrow)
        XCTAssertEqual(right.keyCode, 0x7C)
        assertDue(right)
        for (found, expected) in zip(right.dueTimes, [0, 0.1, 0.2]) { XCTAssertEqual(found, expected, accuracy: 1e-9) }

        let left = try XCTUnwrap(plan(101, nineDesktops(current: 9)))
        XCTAssertEqual(left.direction, .left)
        XCTAssertEqual(left.presses, 8)
        XCTAssertEqual(left.keyCode, MacKey.leftArrow)
        XCTAssertEqual(left.keyCode, 0x7B)
        assertDue(left)
        XCTAssertEqual(left.dueTimes.last ?? -1, 0.7, accuracy: 1e-9, "8 presses, 0.1 s apart")

        // One place either way is one press, due at once.
        let next = try XCTUnwrap(plan(107, nineDesktops(current: 6)))
        XCTAssertEqual(next, DesktopSwitchPlan(direction: .right, presses: 1, bringsPointerOver: true))
        XCTAssertEqual(next.dueTimes, [0])
        XCTAssertEqual(plan(105, nineDesktops(current: 6)), DesktopSwitchPlan(direction: .left, presses: 1, bringsPointerOver: true))
    }

    /// A press is the arrow key with Control, going down and then coming up, flagged as a real
    /// arrow key is: macOS sets the function flag on every arrow key press, with no Fn key
    /// held. No Shift, Option or Command.
    func testAPressIsControlAndAnArrowKey() {
        let carried: KeyModifiers = [.control, .function]
        XCTAssertEqual(DesktopSwitchPlan.modifiers, carried)
        XCTAssertTrue(DesktopSwitchPlan.modifiers.isDisjoint(with: [.shift, .option, .command]))
        let right = DesktopSwitchPlan(direction: .right, presses: 2, bringsPointerOver: false)
        XCTAssertEqual(right.key(isDown: true), KeyEvent(keyCode: MacKey.rightArrow, isDown: true, modifiers: carried))
        XCTAssertEqual(right.key(isDown: false), KeyEvent(keyCode: MacKey.rightArrow, isDown: false, modifiers: carried))
        let left = DesktopSwitchPlan(direction: .left, presses: 2, bringsPointerOver: false)
        XCTAssertEqual(left.key(isDown: true), KeyEvent(keyCode: MacKey.leftArrow, isDown: true, modifiers: carried))
        XCTAssertEqual(left.key(isDown: false), KeyEvent(keyCode: MacKey.leftArrow, isDown: false, modifiers: carried))
        XCTAssertFalse(right.key(isDown: true).isRepeat)
    }

    /// E02-REQ-15: with many presses the gaps shrink, so the last is still due within 1 s.
    /// Forty presses are needed from the first of 41 desktops to the last.
    func testFortyPressesAreStillDueWithinOneSecond() throws {
        let spaces = (1...41).map { space(200 + $0) }
        let forty = try XCTUnwrap(plan(241, [screen(phoneScreen, spaces, current: space(201))]))
        XCTAssertEqual(forty.direction, .right)
        XCTAssertEqual(forty.presses, 40)
        assertDue(forty)
        XCTAssertEqual(forty.dueTimes.last ?? -1, 0.9, accuracy: 1e-9)
        XCTAssertLessThan(forty.dueTimes[1], 0.1, "the gaps did not shrink")

        // Whatever the number of presses: at once, in order, the last by 0.9 s, and never
        // more than 0.1 s apart.
        XCTAssertEqual(DesktopSwitchPlan.pressGap, 0.1)
        XCTAssertEqual(DesktopSwitchPlan.lastPressBy, 0.9)
        for presses in 1...200 {
            let plan = DesktopSwitchPlan(direction: .left, presses: presses, bringsPointerOver: false)
            assertDue(plan)
            XCTAssertLessThanOrEqual(plan.dueTimes.last ?? 0, 0.9 + 1e-9, "\(presses) presses")
            for (earlier, later) in zip(plan.dueTimes, plan.dueTimes.dropFirst()) {
                XCTAssertLessThanOrEqual(later - earlier, 0.1 + 1e-9, "\(presses) presses")
            }
        }
        // Up to ten presses keep the full 0.1 s between them.
        let ten = DesktopSwitchPlan(direction: .right, presses: 10, bringsPointerOver: false)
        for (index, due) in ten.dueTimes.enumerated() { XCTAssertEqual(due, Double(index) * 0.1, accuracy: 1e-9) }
        XCTAssertEqual(DesktopSwitchPlan(direction: .right, presses: 0, bringsPointerOver: false).dueTimes, [])
    }

    // MARK: - Apps in full screen

    /// E02-REQ-15: while an app in full screen is current the plan starts from the app's place.
    /// Spaces in order: desktop 1, desktop 2, the app (current), desktop 3. Desktop 2 is one
    /// Control-Left away and desktop 3 one Control-Right.
    func testFromAFullScreenAppThePlanStartsAtTheAppsPlace() {
        let spaces = [space(11), space(12), fullScreenApp(40), space(13)]
        let onTheApp = [screen(phoneScreen, spaces, current: fullScreenApp(40))]
        XCTAssertEqual(plan(12, onTheApp), DesktopSwitchPlan(direction: .left, presses: 1, bringsPointerOver: true))
        XCTAssertEqual(plan(13, onTheApp), DesktopSwitchPlan(direction: .right, presses: 1, bringsPointerOver: true))
        XCTAssertEqual(plan(11, onTheApp), DesktopSwitchPlan(direction: .left, presses: 2, bringsPointerOver: true))
        // The list the phone has then marks no desktop current, and every tile asks.
        XCTAssertEqual(DesktopListRule.list(from: onTheApp, screen: phoneScreen, mirrors: nil), DesktopList(ids: [11, 12, 13]))
    }

    /// E02-REQ-15: an app in full screen between the current desktop and the one asked for
    /// counts as a press. Spaces in order: desktop 1 (current), the app, desktop 2.
    func testAFullScreenAppInBetweenCountsAsAPress() {
        let spaces = [space(11), fullScreenApp(40), space(12)]
        XCTAssertEqual(plan(12, [screen(phoneScreen, spaces, current: space(11))]),
                       DesktopSwitchPlan(direction: .right, presses: 2, bringsPointerOver: true))
        XCTAssertEqual(plan(11, [screen(phoneScreen, spaces, current: space(12))]),
                       DesktopSwitchPlan(direction: .left, presses: 2, bringsPointerOver: true))
        // Two apps in between, and one before the first desktop, which is not in between.
        let more = [fullScreenApp(41), space(11), fullScreenApp(40), fullScreenApp(42), space(12), space(13)]
        XCTAssertEqual(plan(13, [screen(phoneScreen, more, current: space(11))]),
                       DesktopSwitchPlan(direction: .right, presses: 4, bringsPointerOver: true))
        XCTAssertEqual(plan(11, [screen(phoneScreen, more, current: fullScreenApp(41))]),
                       DesktopSwitchPlan(direction: .right, presses: 1, bringsPointerOver: true))
    }

    // MARK: - Which screen

    /// E02-REQ-15: the plan counts in the entry the desktop list is made from. With the
    /// phone's screen and the built-in screen described, that is the phone screen's; while the
    /// phone mirrors the main display, the mirrored screen's. In both the pointer must be
    /// brought over. With one entry "Main" that all screens share, it counts there and the
    /// pointer stays where it is.
    func testThePlanCountsInThePhoneScreensEntry() {
        let twoScreens = [
            screen(builtInScreen, [space(1), space(2), space(3)], current: space(3)),
            screen(phoneScreen, [space(11), space(12), space(13), space(14)], current: space(12)),
        ]
        // The phone's own entry: desktop 12 is current there, whatever the built-in screen shows.
        XCTAssertEqual(plan(14, twoScreens), DesktopSwitchPlan(direction: .right, presses: 2, bringsPointerOver: true))
        XCTAssertEqual(plan(11, twoScreens), DesktopSwitchPlan(direction: .left, presses: 1, bringsPointerOver: true))
        XCTAssertEqual(plan(14, twoScreens.reversed(), screen: phoneScreen.lowercased()),
                       DesktopSwitchPlan(direction: .right, presses: 2, bringsPointerOver: true))

        // Mirroring the built-in screen: its entry, where desktop 3 is current.
        XCTAssertEqual(plan(1, twoScreens, mirrors: builtInScreen), DesktopSwitchPlan(direction: .left, presses: 2, bringsPointerOver: true))
        XCTAssertNil(plan(14, twoScreens, mirrors: builtInScreen), "a desktop of the phone's own entry while it mirrors another screen")

        // One shared entry: the pointer stays.
        let shared = [screen("Main", [space(1), space(2), space(3)], current: space(3))]
        XCTAssertEqual(plan(1, shared), DesktopSwitchPlan(direction: .left, presses: 2, bringsPointerOver: false))
        XCTAssertEqual(plan(2, shared, mirrors: builtInScreen), DesktopSwitchPlan(direction: .left, presses: 1, bringsPointerOver: false))
        XCTAssertEqual(plan(1, [screen("main", [space(1), space(2)], current: space(2))]),
                       DesktopSwitchPlan(direction: .left, presses: 1, bringsPointerOver: false))
    }

    /// The phone's screen is not described: no plan, as there is no list. Guessing would
    /// switch another screen's desktops.
    func testNoPlanWhenThePhoneScreenIsNotDescribed() {
        let builtInOnly = [screen(builtInScreen, [space(1), space(2), space(3)], current: space(3))]
        XCTAssertNil(plan(1, builtInOnly))
        XCTAssertNil(plan(1, builtInOnly, screen: "SOME-OTHER-SCREEN"))
        XCTAssertNil(DesktopSwitchRule.plan(for: DesktopRequest(id: 1),
                                            from: DesktopSource(hasFunction: { _ in true }, description: { builtInOnly },
                                                                screen: { (nil, nil) })),
                     "macOS gave the phone's display no identifier")
        XCTAssertNil(plan(1, []), "macOS described no screen")
        // "Main" beside another screen's entry is one screen among several.
        let mainAndAnother = [
            screen("Main", [space(31), space(32)], current: space(31)),
            screen(builtInScreen, [space(1), space(2), space(3)], current: space(3)),
        ]
        XCTAssertNil(plan(32, mainAndAnother))
    }

    // MARK: - Nothing to do, or not possible

    /// E02-REQ-17: no plan, so no key, when the desktop asked for is the current one, is
    /// unknown, is an app in full screen, or belongs to the built-in screen only; when there
    /// is no current space; and when macOS's description cannot be read.
    func testNoPlanWhenThereIsNothingToDoOrItIsNotPossible() {
        let spaces = [space(11), space(12), fullScreenApp(40), space(13)]
        let twoScreens = [
            screen(builtInScreen, [space(1), space(2), space(3)], current: space(3)),
            screen(phoneScreen, spaces, current: space(12)),
        ]
        XCTAssertNotNil(plan(13, twoScreens), "the description is one a plan can be made from")

        XCTAssertNil(plan(12, twoScreens), "the desktop asked for is the current one")
        XCTAssertNil(plan(99, twoScreens), "an id no screen has")
        XCTAssertNil(plan(0, twoScreens))
        XCTAssertNil(plan(.max, twoScreens))
        XCTAssertNil(plan(40, twoScreens), "an app in full screen is not a desktop")
        XCTAssertNil(plan(1, twoScreens), "a desktop of the built-in screen only")
        XCTAssertNil(plan(3, twoScreens), "the built-in screen's current desktop")

        // No "Current Space", one that is not a space, one with no id, and one that is not
        // among the screen's spaces: nowhere to count from.
        XCTAssertNil(plan(13, [screen(phoneScreen, spaces, current: nil)]))
        XCTAssertNil(plan(13, [["Display Identifier": phoneScreen, "Spaces": spaces, "Current Space": "desktop 12"]]))
        XCTAssertNil(plan(13, [screen(phoneScreen, spaces, current: ["type": 0, "uuid": "NO-ID"])]))
        XCTAssertNil(plan(13, [screen(phoneScreen, spaces, current: space(77))]))
        // An entry with no list of spaces, or one that is not a list.
        XCTAssertNil(plan(13, [["Display Identifier": phoneScreen, "Current Space": space(12)]]))
        XCTAssertNil(plan(13, [["Display Identifier": phoneScreen, "Spaces": "four", "Current Space": space(12)]]))
        // A space with no id is never the one asked for and still has its place.
        let withNoID: [[String: Any]] = [space(11), ["type": 0, "uuid": "NO-ID"], space(12)]
        XCTAssertEqual(plan(12, [screen(phoneScreen, withNoID, current: space(11))]),
                       DesktopSwitchPlan(direction: .right, presses: 2, bringsPointerOver: true))

        // The description cannot be read.
        XCTAssertNil(plan(13, nil))
    }

    /// E02-REQ-17: with a required private function missing there is no plan, and macOS is
    /// never asked for its description or its screens, so the missing function is never
    /// called. The rule's only answers are a plan or nothing, so the session is not touched.
    func testWithAFunctionMissingThereIsNoPlanAndNothingIsCalled() {
        let displays = nineDesktops(current: 6)
        for missing in [["CGSCopyManagedDisplaySpaces"], ["CGSMainConnectionID"], DesktopFunctions.required] {
            var asked = 0
            let lacking = DesktopSource(hasFunction: { !missing.contains($0) },
                                        description: { asked += 1; return displays },
                                        screen: { asked += 1; return (self.phoneScreen, nil) })
            for id: UInt64 in [109, 106, 101, 99] {
                XCTAssertNil(DesktopSwitchRule.plan(for: DesktopRequest(id: id), from: lacking), "\(missing) missing, desktop \(id)")
            }
            XCTAssertEqual(asked, 0, "macOS was asked with \(missing) missing")
        }
        XCTAssertNotNil(plan(109, displays), "with both functions found there is a plan")
    }

    /// Each request is planned afresh from what macOS says then: the same request gives
    /// another plan once another desktop is current, and none once its desktop is gone.
    func testEachRequestIsPlannedFromWhatMacOSSaysThen() {
        var displays = nineDesktops(current: 6)
        let live = DesktopSource(hasFunction: { _ in true }, description: { displays }, screen: { (self.phoneScreen, nil) })
        let request = DesktopRequest(id: 109)
        XCTAssertEqual(DesktopSwitchRule.plan(for: request, from: live), DesktopSwitchPlan(direction: .right, presses: 3, bringsPointerOver: true))
        displays = nineDesktops(current: 8)
        XCTAssertEqual(DesktopSwitchRule.plan(for: request, from: live), DesktopSwitchPlan(direction: .right, presses: 1, bringsPointerOver: true))
        displays = nineDesktops(current: 9)
        XCTAssertNil(DesktopSwitchRule.plan(for: request, from: live), "the Mac is there already")
        // The desktop was removed after the phone's last list: nothing is pressed.
        displays = [screen(phoneScreen, (1...8).map { space(100 + $0) }, current: space(106))]
        XCTAssertNil(DesktopSwitchRule.plan(for: request, from: live))
        // A desktop moved since the phone's last list is found by its id, at its new place.
        displays = [screen(phoneScreen, [space(109)] + (1...8).map { space(100 + $0) }, current: space(106))]
        XCTAssertEqual(DesktopSwitchRule.plan(for: request, from: live), DesktopSwitchPlan(direction: .left, presses: 6, bringsPointerOver: true))
    }

    // MARK: - macOS's own shortcut, on or off

    /// One entry of macOS's keyboard-shortcut settings, written out by hand in its shape:
    /// `enabled`, and the keys when they are named (a character code, the key code, the
    /// modifier keys). 123 and 124 are the left and right arrow keys; 8650752 is Control with
    /// the function flag, which is how macOS writes Control with an arrow key.
    private func hotKey(enabled: Any? = 1, key: Int? = nil, modifiers: Int = 8_650_752) -> [String: Any] {
        var entry: [String: Any] = [:]
        if let enabled { entry["enabled"] = enabled }
        if let key { entry["value"] = ["parameters": [65535, key, modifiers], "type": "standard"] }
        return entry
    }

    /// With no settings, no entry, or an entry that is on, the shortcut counts as on: that is
    /// macOS's default, and what the settings file of macOS 27 holds (`{ enabled = 1; }`).
    func testTheShortcutCountsAsOnUnlessTheSettingsSayOtherwise() {
        for direction in [DesktopSwitchPlan.Direction.left, .right] {
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: nil), "no settings")
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: [:]), "no entry")
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": hotKey(), "81": hotKey()]), "on, no keys named")
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": hotKey(enabled: true), "81": hotKey(enabled: true)]), "on, written as true")
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": hotKey(enabled: nil), "81": hotKey(enabled: nil)]), "an entry that says neither")
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": hotKey(key: 123), "81": hotKey(key: 124)]), "on, with its own keys named")
            // Control alone, without the function flag, is still Control with the arrow key.
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": hotKey(key: 123, modifiers: 262_144), "81": hotKey(key: 124, modifiers: 262_144)]))
            // A shape this rule does not know never stops a switch.
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": "on", "81": 1]), "an entry that is no dictionary")
            XCTAssertTrue(DesktopShortcutRule.isOn(direction, in: ["79": ["value": ["parameters": [123]]], "81": ["value": "keys"]]), "keys in another shape")
        }
        XCTAssertEqual(DesktopShortcutRule.entry(for: .left), "79")
        XCTAssertEqual(DesktopShortcutRule.entry(for: .right), "81")
    }

    /// Unticked in System Settings: no press that way. Each direction has its own entry, so
    /// the other direction still switches.
    func testAShortcutTurnedOffIsNotPressed() {
        for off: Any in [0, false, NSNumber(value: 0), NSNumber(value: false)] {
            XCTAssertFalse(DesktopShortcutRule.isOn(.left, in: ["79": hotKey(enabled: off), "81": hotKey()]), "\(off)")
            XCTAssertTrue(DesktopShortcutRule.isOn(.right, in: ["79": hotKey(enabled: off), "81": hotKey()]), "\(off)")
            XCTAssertFalse(DesktopShortcutRule.isOn(.right, in: ["79": hotKey(), "81": hotKey(enabled: off, key: 124)]), "\(off)")
            XCTAssertTrue(DesktopShortcutRule.isOn(.left, in: ["79": hotKey(), "81": hotKey(enabled: off, key: 124)]), "\(off)")
        }
    }

    /// Set to other keys: Control with an arrow key would not be the shortcut any more.
    func testAShortcutSetToOtherKeysIsNotPressed() {
        // Another key: the right arrow for "left", the letter A (key 0) for "right".
        XCTAssertFalse(DesktopShortcutRule.isOn(.left, in: ["79": hotKey(key: 124)]))
        XCTAssertFalse(DesktopShortcutRule.isOn(.right, in: ["81": hotKey(key: 0)]))
        // Other modifier keys: Control with Shift, Option alone, Command with Control, none.
        for modifiers in [262_144 | 131_072, 524_288, 1_048_576 | 262_144, 0, 8_388_608] {
            XCTAssertFalse(DesktopShortcutRule.isOn(.left, in: ["79": hotKey(key: 123, modifiers: modifiers)]), "\(modifiers)")
            XCTAssertFalse(DesktopShortcutRule.isOn(.right, in: ["81": hotKey(key: 124, modifiers: modifiers)]), "\(modifiers)")
        }
    }
}
