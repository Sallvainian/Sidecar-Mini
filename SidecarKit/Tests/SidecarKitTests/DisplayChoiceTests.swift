import XCTest
@testable import SidecarKit

/// The Mac's decisions about what the phone's screen shows (a copy of the main display, an
/// extra screen, or every Mac screen at once), and when it takes the Displays sheet's pictures.
/// The Mac app's own code that asks macOS, draws every screen and calls these (`Host/`) needs
/// the real Mac and is untested.
final class DisplayChoiceTests: XCTestCase {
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

    private func store(saved: String? = nil, oldMirror: Any? = nil) -> TestStore {
        let store = TestStore()
        store.values[DisplayChoiceRule.key] = saved
        store.values[DisplayChoiceRule.oldMirrorKey] = oldMirror
        return store
    }

    /// A rule whose display is up, streaming and has had the saved choice applied, with macOS
    /// saying `isMirroring` of it and the Mac drawing every screen or not (`showsAll`).
    private func ruleWithADisplay(_ store: TestStore, isMirroring: Bool, showsAll: Bool = false) -> DisplayChoiceRule {
        var rule = DisplayChoiceRule(store: store)
        rule.appliedSavedChoice(isMirroring: isMirroring, showsAll: showsAll)
        return rule
    }

    // MARK: - Names

    /// E04-REQ-02, -17: the sheet's order, the names under the pictures and the identifiers.
    func testTheSheetsOrderNamesAndIdentifiers() {
        XCTAssertEqual(DisplayChoice.sheetOrder, [.all, .builtIn, .external])
        XCTAssertEqual(Set(DisplayChoice.sheetOrder), Set(DisplayChoice.allCases))
        XCTAssertEqual(DisplayChoice.sheetOrder.map(\.title), ["All Displays", "Built-in Display", "External Display"])
        XCTAssertEqual(DisplayChoice.sheetOrder.map(\.identifier), ["displays-all", "displays-builtin", "displays-external"])
        XCTAssertEqual(DisplayChoice.allCases.map(\.rawValue), ["all", "builtIn", "external"])
    }

    /// E04-REQ-02: on the iPhone Duo's 637-pt deck each choice has a picture room of 182 × 114
    /// pt, and the three fit side by side with room between them. A narrower deck gets smaller
    /// pictures that still fit.
    func testTheSheetsPictureRooms() {
        XCTAssertEqual(DisplaysSheetLayout.pictureSize(sheetWidth: 637), CGSize(width: 182, height: 114))
        XCTAssertEqual(DisplaysSheetLayout.outlineWidth, 3)
        for width: CGFloat in [637, 605, 466, 434, 375, 320, 100, 10] {
            let size = DisplaysSheetLayout.pictureSize(sheetWidth: width)
            XCTAssertGreaterThanOrEqual(size.width, 1, "\(width)")
            XCTAssertLessThanOrEqual(size.width, 182, "\(width)")
            if width >= 100 {
                XCTAssertLessThanOrEqual((size.width + DisplaysSheetLayout.leastGap) * 3, width - DisplaysSheetLayout.sideInset * 2 + 0.001,
                                         "three pictures do not fit a sheet \(width) pt wide")
            }
            // The height is a whole number of points, so the shape is close to 16 to 10 on any
            // deck a phone has.
            if width >= 320 { XCTAssertEqual(size.width / size.height, 1.6, accuracy: 0.05, "\(width)") }
        }
        // A choice's frame: its picture room at the top, in the middle of its width.
        let tile = CGRect(x: 226, y: 540, width: 201, height: 140)
        let room = DisplaysSheetLayout.pictureRoom(inTile: tile, sheetWidth: 637)
        XCTAssertEqual(room, CGRect(x: 235.5, y: 540, width: 182, height: 114))
    }

    // MARK: - A pick

    /// E04-REQ-07, -08, -09: Built-in Display asks macOS to mirror the main display, and
    /// External Display to mirror none. All Displays asks macOS to mirror none too: the
    /// phone's display stays an extra screen.
    func testWhatEachChoiceAsksOfMacOS() {
        XCTAssertEqual(DisplayChoiceRule.mirroring(for: .builtIn), true)
        XCTAssertEqual(DisplayChoiceRule.mirroring(for: .external), false)
        XCTAssertEqual(DisplayChoiceRule.mirroring(for: .all), false)
    }

    /// E04-REQ-09, -14: the choice the two answers name. A display that mirrors is Built-in
    /// Display whatever the Mac draws; one that mirrors none is All Displays while the Mac
    /// draws every screen and External Display while it does not.
    func testTheChoiceTheTwoAnswersName() {
        XCTAssertEqual(DisplayChoiceRule.choice(isMirroring: true, showsAll: false), .builtIn)
        XCTAssertEqual(DisplayChoiceRule.choice(isMirroring: true, showsAll: true), .builtIn)
        XCTAssertEqual(DisplayChoiceRule.choice(isMirroring: false, showsAll: true), .all)
        XCTAssertEqual(DisplayChoiceRule.choice(isMirroring: false, showsAll: false), .external)
    }

    /// E04-REQ-05, -07, -08: the current choice is External Display, the pick is Built-in
    /// Display, and macOS then says the phone's display mirrors the main one: the current
    /// choice is the pick, and it is saved. And the reverse.
    func testAPickThatMacOSAppliedBecomesTheCurrentChoice() {
        let saved = store(saved: "external")
        var rule = ruleWithADisplay(saved, isMirroring: false)
        XCTAssertEqual(rule.current, .external)

        XCTAssertEqual(rule.picked(.builtIn, isMirroring: true), .builtIn)
        XCTAssertEqual(rule.current, .builtIn)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "builtIn")

        XCTAssertEqual(rule.picked(.external, isMirroring: false), .external)
        XCTAssertEqual(rule.current, .external)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "external")

        // A pick of the choice the Mac already has leaves it as it is.
        XCTAssertEqual(rule.picked(.external, isMirroring: false), .external)
        XCTAssertEqual(rule.current, .external)
    }

    /// E04-REQ-16: the current choice is External Display, the pick is Built-in Display, and
    /// macOS still says the phone's display mirrors none: the choice stays External Display.
    /// The phone is told it again, though it was told the same before. The rule asks for no
    /// second try: it has no way to.
    func testAPickThatMacOSDidNotApplyKeepsThePreviousChoice() {
        let saved = store(saved: "external")
        var rule = ruleWithADisplay(saved, isMirroring: false)
        var send = DisplayChoiceSendRule()
        XCTAssertEqual(send.check(rule.current), .external, "the phone is told the choice once its display is ready")

        XCTAssertEqual(rule.picked(.builtIn, isMirroring: false), .external)
        XCTAssertEqual(rule.current, .external)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "external")
        XCTAssertEqual(send.check(rule.current, afterPick: true), .external, "the previous choice is reported again after the pick")
        XCTAssertNil(send.check(rule.current), "and not a third time while nothing changes")

        // The reverse: Built-in Display is current, External Display is picked and not applied.
        XCTAssertEqual(rule.picked(.builtIn, isMirroring: true), .builtIn)
        XCTAssertEqual(rule.picked(.external, isMirroring: true), .builtIn)
        XCTAssertEqual(rule.current, .builtIn)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "builtIn")
    }

    /// E04-REQ-16: a pick that arrives while the phone has no display changes nothing and
    /// saves nothing, and the phone is told the choice the Mac has.
    func testAPickWithNoDisplayChangesNothing() {
        let saved = store(saved: "external")
        var rule = DisplayChoiceRule(store: saved)
        var send = DisplayChoiceSendRule()
        XCTAssertEqual(rule.picked(.builtIn, isMirroring: nil), .external)
        XCTAssertEqual(rule.current, .external)
        XCTAssertTrue(saved.writes.isEmpty, "a pick with no display was saved: \(saved.writes)")
        XCTAssertEqual(send.check(rule.current, afterPick: true), .external)
    }

    // MARK: - All Displays

    /// E04-REQ-09, -16: the current choice is External Display, or Built-in Display, and the
    /// pick is All Displays. The Mac app asks macOS to mirror nothing and starts drawing every
    /// screen; macOS says the display mirrors none and the Mac is drawing every screen. The
    /// choice is All Displays, it is saved, and what it asks of macOS is "mirror nothing", so
    /// the phone's screen stays an extra screen.
    func testAPickOfAllDisplaysThatTheMacAppliedBecomesTheChoice() {
        for (startsMirroring, previous) in [(false, DisplayChoice.external), (true, .builtIn)] {
            let saved = store(saved: previous.rawValue)
            var rule = ruleWithADisplay(saved, isMirroring: startsMirroring)
            XCTAssertEqual(rule.current, previous)
            XCTAssertEqual(DisplayChoiceRule.mirroring(for: .all), false, "mirroring is asked off")

            XCTAssertEqual(rule.picked(.all, isMirroring: false, showsAll: true), .all, "from \(previous)")
            XCTAssertEqual(rule.current, .all)
            XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "all")
            XCTAssertEqual(DisplayChoiceRule(store: saved).current, .all, "and so after a restart of the Mac app")
            // The look a second later finds the same, and changes and saves nothing.
            XCTAssertFalse(rule.found(isMirroring: false, showsAll: true, isStreaming: true))
            XCTAssertEqual(saved.writes.count, 1)

            // A pick of another choice from All Displays, applied.
            XCTAssertEqual(rule.picked(previous, isMirroring: startsMirroring, showsAll: false), previous)
            XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, previous.rawValue)
        }
    }

    /// E04-REQ-16: the pick is All Displays and the Mac could not draw every screen. The Mac
    /// app asked macOS to mirror nothing before it tried, so the rule says what it asks of
    /// macOS now: to mirror again after Built-in Display, nothing new after External Display.
    /// With macOS doing as asked the choice stays the previous one. Either way the previous
    /// choice is still the saved one, and it is reported to the phone again. The rule asks for
    /// no second try: it has no way to.
    func testAPickOfAllDisplaysThatTheMacCouldNotApplyKeepsThePreviousChoice() {
        XCTAssertTrue(DisplayChoiceRule.mirroringAfterAllDisplaysDidNotStart(previous: .builtIn))
        XCTAssertFalse(DisplayChoiceRule.mirroringAfterAllDisplaysDidNotStart(previous: .external))
        XCTAssertFalse(DisplayChoiceRule.mirroringAfterAllDisplaysDidNotStart(previous: .all))
        for previous in [DisplayChoice.external, .builtIn] {
            let saved = store(saved: previous.rawValue)
            var rule = ruleWithADisplay(saved, isMirroring: previous == .builtIn)
            // What macOS says once the Mac app has asked for what the rule says.
            let mirrorsAfterwards = DisplayChoiceRule.mirroringAfterAllDisplaysDidNotStart(previous: rule.current)
            var send = DisplayChoiceSendRule()
            XCTAssertEqual(send.check(rule.current), previous)

            XCTAssertEqual(rule.picked(.all, isMirroring: mirrorsAfterwards, showsAll: false), previous)
            XCTAssertEqual(rule.current, previous)
            XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, previous.rawValue)
            XCTAssertEqual(DisplayChoiceRule(store: saved).current, previous)
            XCTAssertEqual(send.check(rule.current, afterPick: true), previous, "the previous choice is reported again")
            XCTAssertNil(send.check(rule.current), "and not a third time while nothing changes")
        }
        // Mirroring could not be put back either: the choice is what is really so.
        let saved = store(saved: "builtIn")
        var rule = ruleWithADisplay(saved, isMirroring: true)
        XCTAssertEqual(rule.picked(.all, isMirroring: false, showsAll: false), .external)

        // With no display a pick of All Displays changes and saves nothing.
        let untouched = store(saved: "external")
        var noDisplay = DisplayChoiceRule(store: untouched)
        XCTAssertEqual(noDisplay.picked(.all, isMirroring: nil, showsAll: false), .external)
        XCTAssertTrue(untouched.writes.isEmpty, "a pick with no display was saved: \(untouched.writes)")
    }

    /// E04-REQ-14: the choice is All Displays and the phone's display is found mirroring the
    /// main one, as after a change in System Settings: the choice reads Built-in Display, and
    /// it is saved.
    func testMirroringFoundDuringAllDisplaysBecomesBuiltInDisplay() {
        let saved = store(saved: "all")
        var rule = ruleWithADisplay(saved, isMirroring: false, showsAll: true)
        XCTAssertEqual(rule.current, .all)
        // The Mac is still drawing every screen at that look; mirroring decides.
        XCTAssertTrue(rule.found(isMirroring: true, showsAll: true, isStreaming: true))
        XCTAssertEqual(rule.current, .builtIn)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "builtIn")
        // The Mac app then stops drawing every screen: nothing changes.
        XCTAssertFalse(rule.found(isMirroring: true, showsAll: false, isStreaming: true))
        XCTAssertEqual(saved.writes.count, 1)
    }

    /// E04-REQ-16: the choice is All Displays, the display mirrors none, and the Mac is found
    /// no longer drawing every screen: it stopped by itself. The choice reads External
    /// Display, which is true, and it is not saved: the saved choice stays All Displays, and
    /// the next display gets it.
    func testAllDisplaysThatStopsByItselfReadsExternalDisplayAndStaysSaved() {
        let saved = store(saved: "all")
        var rule = ruleWithADisplay(saved, isMirroring: false, showsAll: true)
        XCTAssertTrue(rule.found(isMirroring: false, showsAll: false, isStreaming: true))
        XCTAssertEqual(rule.current, .external)
        XCTAssertTrue(saved.writes.isEmpty, "All Displays stopping by itself was saved: \(saved.writes)")
        XCTAssertEqual(rule.saved, .all)
        XCTAssertFalse(rule.found(isMirroring: false, showsAll: false, isStreaming: true), "nothing changed")
        // A change of mirroring found afterwards is the user's and is saved, as ever.
        XCTAssertTrue(rule.found(isMirroring: true, showsAll: false, isStreaming: true))
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "builtIn")

        // The display goes: the choice is the saved one again, All Displays.
        let kept = store(saved: "all")
        var gone = ruleWithADisplay(kept, isMirroring: false, showsAll: true)
        XCTAssertTrue(gone.found(isMirroring: false, showsAll: false, isStreaming: true))
        XCTAssertTrue(gone.found(isMirroring: nil, showsAll: false, isStreaming: false))
        XCTAssertEqual(gone.current, .all)
        XCTAssertTrue(kept.writes.isEmpty)
    }

    /// E04-REQ-09, 15, 16: the Mac app starts drawing every screen for All Displays alone,
    /// picked or saved, and only once macOS says the phone's display mirrors none: while it
    /// still mirrors, or with no display, the drawing is not started.
    func testEveryScreenIsDrawnForAllDisplaysOnADisplayThatMirrorsNone() {
        XCTAssertTrue(DisplayChoiceRule.drawsEveryScreen(for: .all, isMirroring: false))
        XCTAssertFalse(DisplayChoiceRule.drawsEveryScreen(for: .all, isMirroring: true), "macOS still mirrors")
        XCTAssertFalse(DisplayChoiceRule.drawsEveryScreen(for: .all, isMirroring: nil), "no display")
        for choice in [DisplayChoice.builtIn, .external] {
            for mirrors in [false, true, nil] {
                XCTAssertFalse(DisplayChoiceRule.drawsEveryScreen(for: choice, isMirroring: mirrors), "\(choice) with mirroring \(String(describing: mirrors))")
            }
        }
    }

    /// E04-REQ-15: All Displays is the saved choice. A new rule, as after a restart of the Mac
    /// app, reads it, and on a new display on which drawing every screen started the choice is
    /// All Displays. When the drawing did not start, the choice is what macOS says, and the
    /// saved choice stays All Displays for the next display.
    func testASavedAllDisplaysIsAppliedToANewDisplay() {
        let saved = store(saved: "all")
        var rule = DisplayChoiceRule(store: saved)
        XCTAssertEqual(rule.current, .all, "with no display the choice is the saved one")
        XCTAssertEqual(rule.saved, .all)
        XCTAssertEqual(DisplayChoiceRule.mirroring(for: rule.saved), false)
        XCTAssertTrue(DisplayChoiceRule.drawsEveryScreen(for: rule.saved, isMirroring: false), "the saved All Displays starts the drawing")
        XCTAssertEqual(rule.appliedSavedChoice(isMirroring: false, showsAll: true), .all)
        XCTAssertTrue(rule.hasAppliedSavedChoice)
        XCTAssertTrue(saved.writes.isEmpty, "applying the saved choice saved it again")
        // A new connection: the display goes and another comes up.
        XCTAssertFalse(rule.found(isMirroring: nil, showsAll: false, isStreaming: false), "the choice was the saved one already")
        // Before the saved choice is applied the new display is a plain extra screen.
        XCTAssertTrue(rule.found(isMirroring: false, showsAll: false, isStreaming: false))
        XCTAssertEqual(rule.current, .external)
        XCTAssertEqual(rule.appliedSavedChoice(isMirroring: false, showsAll: true), .all)
        XCTAssertTrue(saved.writes.isEmpty)

        // Drawing every screen did not start on the new display.
        for mirrors in [false, true] {
            let kept = store(saved: "all")
            var failed = DisplayChoiceRule(store: kept)
            XCTAssertEqual(failed.appliedSavedChoice(isMirroring: mirrors, showsAll: false), mirrors ? .builtIn : .external)
            XCTAssertFalse(failed.found(isMirroring: mirrors, showsAll: false, isStreaming: true))
            XCTAssertTrue(kept.writes.isEmpty, "a saved All Displays that did not start was overwritten: \(kept.writes)")
            XCTAssertEqual(failed.saved, .all)
        }
    }

    // MARK: - A change from outside the app

    /// E04-REQ-14: the phone's display is found mirroring the main one, as after a change in
    /// System Settings: the choice reads Built-in Display. Found mirroring none: External
    /// Display. Each change is saved, since the display is streaming and had the saved choice
    /// applied, and a look that finds nothing new changes and saves nothing.
    func testAChangeFoundOnTheDisplayBecomesTheChoice() {
        XCTAssertEqual(DisplayChoiceRule.choice(isMirroring: true), .builtIn)
        XCTAssertEqual(DisplayChoiceRule.choice(isMirroring: false), .external)

        let saved = store(saved: "external")
        var rule = ruleWithADisplay(saved, isMirroring: false)
        XCTAssertFalse(rule.found(isMirroring: false, isStreaming: true), "nothing changed")
        XCTAssertTrue(saved.writes.isEmpty)

        XCTAssertTrue(rule.found(isMirroring: true, isStreaming: true))
        XCTAssertEqual(rule.current, .builtIn)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "builtIn")
        XCTAssertFalse(rule.found(isMirroring: true, isStreaming: true), "nothing changed")

        XCTAssertTrue(rule.found(isMirroring: false, isStreaming: true))
        XCTAssertEqual(rule.current, .external)
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "external")
        XCTAssertEqual(saved.writes.count, 2, "one save for each change")
    }

    /// E04-REQ-15: a display that has just come up is extended until the saved choice is
    /// applied to it, and a display that is taken down mirrors nothing. Neither overwrites a
    /// saved Built-in Display.
    func testANewDisplayAndATornDownOneDoNotOverwriteTheSavedChoice() {
        let saved = store(saved: "builtIn")
        var rule = DisplayChoiceRule(store: saved)
        XCTAssertEqual(rule.current, .builtIn, "with no display the choice is the saved one")
        XCTAssertFalse(rule.hasAppliedSavedChoice)

        // The new display is seen before the saved choice was applied to it, streaming or not.
        XCTAssertTrue(rule.found(isMirroring: false, isStreaming: false))
        XCTAssertEqual(rule.current, .external, "the choice is what macOS says")
        XCTAssertTrue(rule.found(isMirroring: true, isStreaming: true))
        XCTAssertTrue(rule.found(isMirroring: false, isStreaming: true))
        XCTAssertTrue(saved.writes.isEmpty, "a display that never had the saved choice applied overwrote it: \(saved.writes)")

        // The saved choice is applied, and macOS mirrors.
        XCTAssertEqual(rule.appliedSavedChoice(isMirroring: true), .builtIn)
        XCTAssertTrue(rule.hasAppliedSavedChoice)
        XCTAssertTrue(saved.writes.isEmpty, "applying the saved choice saved it again")

        // A change found before the display streams is not saved either.
        XCTAssertTrue(rule.found(isMirroring: false, isStreaming: false))
        XCTAssertTrue(saved.writes.isEmpty)
        XCTAssertTrue(rule.found(isMirroring: true, isStreaming: true))
        XCTAssertEqual(saved.writes.count, 1)

        // The display is taken down: no display mirrors nothing, and that is no change of mind.
        XCTAssertFalse(rule.found(isMirroring: nil, isStreaming: false), "the choice was the saved one already")
        XCTAssertEqual(rule.current, .builtIn)
        XCTAssertFalse(rule.hasAppliedSavedChoice, "the next display has not had the saved choice applied")
        XCTAssertEqual(saved.values[DisplayChoiceRule.key] as? String, "builtIn")
        XCTAssertEqual(saved.writes.count, 1)
        XCTAssertEqual(DisplayChoiceRule(store: saved).current, .builtIn, "and so after a restart of the Mac app")
    }

    /// E04-REQ-15: macOS does not apply the saved Built-in Display to a new display. The
    /// choice reads External Display, which is true, and the saved choice stays Built-in
    /// Display for the next display.
    func testASavedChoiceThatWasNotAppliedIsKeptForTheNextDisplay() {
        let saved = store(saved: "builtIn")
        var rule = DisplayChoiceRule(store: saved)
        XCTAssertEqual(rule.appliedSavedChoice(isMirroring: false), .external)
        XCTAssertEqual(rule.current, .external)
        XCTAssertFalse(rule.found(isMirroring: false, isStreaming: true))
        XCTAssertTrue(saved.writes.isEmpty)
        // The display goes: the choice is the saved one again.
        XCTAssertTrue(rule.found(isMirroring: nil, isStreaming: false))
        XCTAssertEqual(rule.current, .builtIn)
        XCTAssertEqual(rule.saved, .builtIn)
    }

    // MARK: - The Mac menu

    /// E04-REQ-13, -14: each choice and its "Use As" item, both ways. Built-in Display is
    /// "Mirror of Main Display" and External Display is "Extended Display", under their old
    /// names, and All Displays is "All Displays", listed after those two.
    func testEachChoiceAndItsMenuItemBothWays() {
        XCTAssertEqual(DisplayChoiceRule.MenuItem.allCases, [.extendedDisplay, .mirrorOfMainDisplay, .allDisplays])
        XCTAssertEqual(DisplayChoiceRule.MenuItem.allCases.map(\.title), ["Extended Display", "Mirror of Main Display", "All Displays"])
        XCTAssertEqual(DisplayChoiceRule.menuItem(for: .builtIn), .mirrorOfMainDisplay)
        XCTAssertEqual(DisplayChoiceRule.menuItem(for: .external), .extendedDisplay)
        XCTAssertEqual(DisplayChoiceRule.menuItem(for: .all), .allDisplays)
        XCTAssertEqual(DisplayChoiceRule.choice(for: .mirrorOfMainDisplay), .builtIn)
        XCTAssertEqual(DisplayChoiceRule.choice(for: .extendedDisplay), .external)
        XCTAssertEqual(DisplayChoiceRule.choice(for: .allDisplays), .all)
        for item in DisplayChoiceRule.MenuItem.allCases {
            XCTAssertEqual(DisplayChoiceRule.menuItem(for: DisplayChoiceRule.choice(for: item)), item)
        }
        for choice in DisplayChoice.allCases {
            XCTAssertEqual(DisplayChoiceRule.choice(for: DisplayChoiceRule.menuItem(for: choice)), choice)
        }
    }

    // MARK: - The saved choice

    /// E04-REQ-15: a saved All Displays, Built-in Display or External Display is the choice to
    /// apply, whatever the old Mirror switch says. With nothing saved, or text this build does
    /// not know, the old switch decides: Built-in Display when it is on, External Display when
    /// it is off or was never set. Reading saves nothing.
    func testTheSavedChoiceAndTheOldMirrorSwitch() {
        XCTAssertEqual(DisplayChoiceRule.key, "displayChoice")
        XCTAssertEqual(DisplayChoiceRule.oldMirrorKey, "mirror")
        let cases: [(saved: Any?, oldMirror: Any?, expected: DisplayChoice)] = [
            ("builtIn", nil, .builtIn), ("builtIn", false, .builtIn), ("builtIn", true, .builtIn),
            ("external", nil, .external), ("external", false, .external), ("external", true, .external),
            ("all", nil, .all), ("all", false, .all), ("all", true, .all),
            // Only the old switch, from a build before the Displays sheet.
            (nil, nil, .external), (nil, false, .external), (nil, true, .builtIn),
            // Text this build does not know counts as nothing saved.
            ("sideways", true, .builtIn), ("sideways", false, .external), ("", true, .builtIn), ("BuiltIn", nil, .external),
            ("All", true, .builtIn), ("allDisplays", false, .external),
            // So does a value that is no text.
            (1, true, .builtIn), (true, nil, .external),
            // An old switch that is no switch reads as off.
            (nil, "yes", .external),
        ]
        for (index, entry) in cases.enumerated() {
            let saved = TestStore()
            saved.values[DisplayChoiceRule.key] = entry.saved
            saved.values[DisplayChoiceRule.oldMirrorKey] = entry.oldMirror
            let name = "case \(index): saved \(String(describing: entry.saved)), old switch \(String(describing: entry.oldMirror))"
            XCTAssertEqual(DisplayChoiceRule.saved(in: saved), entry.expected, name)
            let rule = DisplayChoiceRule(store: saved)
            XCTAssertEqual(rule.saved, entry.expected, name)
            XCTAssertEqual(rule.current, entry.expected, "\(name): the choice before any display")
            XCTAssertTrue(saved.writes.isEmpty, "\(name): reading saved something")
        }
    }

    /// E04-REQ-15: a pick is kept for a fresh rule on the same store, as after a restart of the
    /// Mac app, under the new key. The old Mirror switch is never written.
    func testAPickIsKeptForAFreshRuleAndTheOldSwitchIsLeftAlone() {
        let saved = store(oldMirror: false)
        var rule = ruleWithADisplay(saved, isMirroring: false)
        rule.picked(.builtIn, isMirroring: true)
        XCTAssertEqual(DisplayChoiceRule(store: saved).current, .builtIn)
        rule.picked(.external, isMirroring: false)
        XCTAssertEqual(DisplayChoiceRule(store: saved).current, .external)
        XCTAssertEqual(saved.values[DisplayChoiceRule.oldMirrorKey] as? Bool, false)
        XCTAssertEqual(Set(saved.writes), [DisplayChoiceRule.key])
    }

    // MARK: - Telling the phone

    /// E04-REQ-14: the phone is told the choice once, then only when it differs from the last
    /// one it was told. A new phone gets a new rule and is told the choice as it stands.
    func testThePhoneIsToldTheChoiceWhenItDiffersFromTheLastOneSent() {
        var send = DisplayChoiceSendRule()
        XCTAssertNil(send.lastSent)
        XCTAssertEqual(send.check(.external), .external)
        XCTAssertNil(send.check(.external))
        XCTAssertNil(send.check(.external))
        XCTAssertEqual(send.check(.builtIn), .builtIn)
        XCTAssertNil(send.check(.builtIn))
        XCTAssertEqual(send.lastSent, .builtIn)
        XCTAssertEqual(send.check(.external), .external)

        var next = DisplayChoiceSendRule()
        XCTAssertEqual(next.check(.external), .external, "a new phone is told the choice as it stands")
    }

    // MARK: - Sheet pictures

    /// Runs the rule on a clock of the test's own, asked every `checkEvery` seconds as the Mac
    /// app's timer asks it, and at once at each request from the phone. A round takes
    /// `roundTakes` seconds. Returns when each round started and when its pictures were sent.
    private func run(requests: [(at: TimeInterval, on: Bool)], until end: TimeInterval,
                     roundTakes: TimeInterval) -> (starts: [TimeInterval], sent: [TimeInterval]) {
        var rule = DisplayPictureRule()
        var starts: [TimeInterval] = [], sent: [TimeInterval] = []
        var roundEnds: TimeInterval?
        var waiting = requests
        // Whole steps of 10 ms, so the clock adds up without rounding.
        let step = 0.01
        let ticksPerCheck = Int((DisplayPictureRule.checkEvery / step).rounded())
        for tick in 0...Int((end / step).rounded()) {
            let now = Double(tick) * step
            if let ends = roundEnds, now >= ends - step / 2 {
                roundEnds = nil
                if rule.roundEnded() { sent.append(now) }
            }
            var asked = false
            while let next = waiting.first, now >= next.at - step / 2 {
                waiting.removeFirst()
                rule.set(on: next.on)
                asked = true
            }
            if asked || tick % ticksPerCheck == 0, rule.startsRound(at: now) {
                starts.append(now)
                roundEnds = now + roundTakes
            }
        }
        return (starts, sent)
    }

    /// E04-REQ-03: the sheet opens at 0.37 s and closes at 9.13 s. Pictures are due at once on
    /// opening, then never more than 2 s apart, a round each second, and none once it closed.
    func testPicturesAreDueAtOnceThenAtMostTwoSecondsApartAndNeverOnceClosed() {
        XCTAssertEqual(DisplayPictureRule.interval, 1)
        XCTAssertLessThanOrEqual(DisplayPictureRule.checkEvery, 0.5)
        let opened = 0.37, closed = 9.13
        for roundTakes in [0.05, 0.3, 0.9, 1.4] {
            let name = "a round that takes \(roundTakes) s"
            let (starts, sent) = run(requests: [(opened, true), (closed, false)], until: 14, roundTakes: roundTakes)
            XCTAssertEqual(starts.first ?? -1, opened, accuracy: 0.001, "\(name): no round at once on opening")
            XCTAssertGreaterThanOrEqual(starts.count, 5, name)
            for (earlier, later) in zip(starts, starts.dropFirst()) {
                XCTAssertGreaterThanOrEqual(later - earlier, DisplayPictureRule.interval - 0.001, "\(name): two rounds less than a second apart")
                XCTAssertLessThanOrEqual(later - earlier, 2.001, "\(name): rounds at \(earlier) s and \(later) s are more than 2 s apart")
            }
            // Up to the close a round is never more than 2 s away, and none starts after it.
            XCTAssertGreaterThanOrEqual(starts.last ?? 0, closed - 2, "\(name): the pictures stopped before the sheet closed")
            XCTAssertTrue(starts.allSatisfy { $0 < closed }, "\(name): a round started after the sheet closed: \(starts)")
            // Pictures reach the phone at most 2 s apart too, and none once it said stop.
            for (earlier, later) in zip(sent, sent.dropFirst()) {
                XCTAssertLessThanOrEqual(later - earlier, 2.001, "\(name): pictures sent at \(earlier) s and \(later) s")
            }
            XCTAssertTrue(sent.allSatisfy { $0 < closed }, "\(name): pictures were sent after the sheet closed: \(sent)")
        }
    }

    /// E04-REQ-03: before the phone asks there are no pictures, however long the Mac waits; a
    /// sheet that opens again gets pictures at once, not a second after the last round.
    func testNoPicturesUntilAskedAndAtOnceWhenTheSheetOpensAgain() {
        XCTAssertTrue(run(requests: [], until: 10, roundTakes: 0.1).starts.isEmpty)
        var fresh = DisplayPictureRule()
        XCTAssertFalse(fresh.isOn, "a new phone starts with pictures off")
        XCTAssertFalse(fresh.startsRound(at: 0))
        XCTAssertFalse(fresh.startsRound(at: 100))

        let (starts, _) = run(requests: [(1.0, true), (1.6, false), (1.82, true), (5.0, false)], until: 8, roundTakes: 0.1)
        XCTAssertEqual(starts.first ?? -1, 1.0, accuracy: 0.001)
        XCTAssertEqual(starts.dropFirst().first ?? -1, 1.82, accuracy: 0.001, "no round at once when the sheet opened again")
        XCTAssertTrue(starts.allSatisfy { $0 < 5.0 })

        // A second "on" while pictures are on does not start a round early.
        var rule = DisplayPictureRule()
        rule.set(on: true)
        XCTAssertTrue(rule.startsRound(at: 10))
        XCTAssertTrue(rule.roundEnded())
        rule.set(on: true)
        XCTAssertFalse(rule.startsRound(at: 10.5))
        XCTAssertTrue(rule.startsRound(at: 11))
    }

    /// E04-REQ-03: each round holds a picture for every choice of the sheet, All Displays
    /// included. With the sheet opened at 0.37 s and closed at 9.13 s, on the test's own clock,
    /// every round that is due holds All Displays' picture, two rounds are never more than 2 s
    /// apart, and none is due once the sheet closed.
    func testEveryRoundHoldsAllDisplaysPictureAndNoneIsDueOnceClosed() {
        XCTAssertEqual(Set(DisplayPictureRule.roundPictures), Set(DisplayChoice.allCases))
        XCTAssertEqual(DisplayPictureRule.roundPictures.count, 3, "a picture is sent twice in one round")
        XCTAssertEqual(DisplayPictureRule.roundPictures.last, .all, "All Displays' picture is put together from the others")
        let opened = 0.37, closed = 9.13
        for roundTakes in [0.05, 0.6, 1.4] {
            let (starts, _) = run(requests: [(opened, true), (closed, false)], until: 14, roundTakes: roundTakes)
            // Every round sends `roundPictures`, All Displays' picture among them, so the
            // rounds' times are that picture's times.
            XCTAssertEqual(starts.first ?? -1, opened, accuracy: 0.001)
            for (earlier, later) in zip(starts, starts.dropFirst()) {
                XCTAssertLessThanOrEqual(later - earlier, 2.001,
                                         "All Displays' pictures of the rounds at \(earlier) s and \(later) s are more than 2 s apart")
            }
            XCTAssertGreaterThanOrEqual(starts.last ?? 0, closed - 2, "the pictures stopped before the sheet closed")
            XCTAssertTrue(starts.allSatisfy { $0 < closed }, "a round was due after the sheet closed: \(starts)")
        }
    }

    /// A sheet picture keeps its display's shape with its longer side at 480 pixels at most,
    /// and a display smaller than that is not enlarged.
    func testAPictureIsAtMost480PixelsOnItsLongerSide() {
        func size(_ width: Int, _ height: Int) -> [Int] {
            let size = DisplayPicture.size(forWidth: width, height: height)
            return [size.width, size.height]
        }
        XCTAssertEqual(size(1728, 1117), [480, 310])
        XCTAssertEqual(size(1920, 1080), [480, 270])
        XCTAssertEqual(size(605, 427), [480, 339])
        XCTAssertEqual(size(434, 646), [322, 480], "a display taller than wide")
        XCTAssertEqual(size(480, 300), [480, 300])
        XCTAssertEqual(size(320, 200), [320, 200], "a small display is not enlarged")
        XCTAssertEqual(size(5120, 10), [480, 1], "never less than one pixel")
        XCTAssertEqual(size(0, 0), [1, 1])
    }

    /// No round starts while the one before is still being taken, however late it is, and the
    /// pictures of a round that ends after the phone said stop are not wanted.
    func testNoRoundStartsWhileOneIsBeingTaken() {
        var rule = DisplayPictureRule()
        rule.set(on: true)
        XCTAssertTrue(rule.startsRound(at: 0))
        XCTAssertTrue(rule.isTakingRound)
        for now in [0.25, 1.0, 2.0, 30.0] {
            XCTAssertFalse(rule.startsRound(at: now), "a second round started at \(now) s while the first was being taken")
        }
        XCTAssertTrue(rule.roundEnded(), "the pictures are wanted while the sheet is open")
        XCTAssertFalse(rule.isTakingRound)
        XCTAssertTrue(rule.startsRound(at: 30.25), "the next round is due as soon as the late one is over")

        rule.set(on: false)
        XCTAssertFalse(rule.roundEnded(), "pictures of a round that ended after the phone said stop were wanted")
        XCTAssertFalse(rule.startsRound(at: 40))
    }
}
