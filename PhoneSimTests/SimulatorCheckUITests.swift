import ImageIO
import Network
import SidecarKit
import UIKit
import XCTest

/// The phone app's side of the hands-on checklist, run in the iPhone Duo simulator against a
/// stand-in Mac (`StandInMac`). GitHub runs it on every change; see `.github/workflows/tests.yml`.
///
/// What it can't check: anything on the Mac (the display appearing, clicks landing, the
/// picture), the USB cable, and the real hinge sensor. Those stay on the real devices
/// (`DeviceCheck/run.py` and `device-checklist.md`).
///
/// The fold tests and the tests that touch exact points need `PhoneSimTests/fold-helper.py`
/// running on the Mac: it moves the simulator's hinge, taps and swipes its screen and takes its
/// picture with AXe (see `FoldHelper`). Without it those tests fail. It also sets and reads the
/// simulator's clipboard for the More menu's Copy and Paste tests, which fail without it too.
final class SimulatorCheckUITests: XCTestCase {
    private let app = XCUIApplication()
    private var mac: StandInMac!

    /// The floating … button on the picture, which opens the More panel. It shows only while
    /// no deck does.
    private var showControls: XCUIElement { element(MoreMenu.Identifier.floatingButton) }
    /// The deck's More button, which replaces the floating … while the deck shows.
    private var deckMore: XCUIElement { element("deck-more") }
    private var macList: XCUIElement { app.staticTexts["Macs on this Wi-Fi"] }
    private var panelTitle: XCUIElement { app.staticTexts["Layout"] }
    /// The Displays sheet's title: there while the sheet is open.
    private var displaysTitle: XCUIElement { app.staticTexts["Displays"] }

    // MARK: - Another go when AXe failed, never when the app did

    /// On GitHub AXe now and then fails a fold or a touch whatever the app does. In run
    /// 47638381334 (2026-12-06) it blocked one swipe after 72 commands that worked, and that
    /// one failure failed the whole check. So the workflow has xcodebuild run a failed test
    /// again, up to three times in all (`-retry-tests-on-failure` in
    /// .github/workflows/tests.yml), and this class keeps that for the failures of AXe named
    /// below only: a test that failed for any other reason is remembered here, with the reason,
    /// and fails at once on its later goes, so a bug that shows only sometimes is not hidden.
    /// The goes share this memory because they run in one process
    /// (`-test-repetition-relaunch-enabled NO`).
    private static var notRunAgain: [String: String] = [:]

    /// What AXe's failure says in the six kinds seen on GitHub's runners that do not depend on
    /// what the test asked for: AXe could not read the screens after a fold (run 47631138953),
    /// AXe gave no answer in time (runs 47606314755 and 47607233848), AXe blocked input (run
    /// 47638381334), AXe stopped a tap after two of its events because its own reading of
    /// the simulator's screens was more than half a second old (run 47644867916, third
    /// attempt: 0.56 s), and AXe refused a tap, sending none of it, because listing the
    /// simulator's screens took it too long (run 47694607678, second attempt: "Display
    /// enumeration timed out" on a request that took 8 s, with no event sent; the 51 requests
    /// after it in that run all worked). AXe 2.2.0 has no setting for that half second, and
    /// says the same of a hinge reading that is too old or a reading it has not had yet. The
    /// last two kinds are told by the reason in AXe's receipt, which the helper adds to its
    /// answer whatever was asked: AXe's own message for the fourth, "Input stopped", covers
    /// other reasons too, and its message for the fifth, "The input was refused", may. The
    /// sixth is AXe failing every time it was asked for one picture (run 47706241523: after
    /// 11 s, 74 s and 28 s, each time with another message), which `FoldHelper.screenshot`
    /// marks with `FoldHelper.Failure.noPicture` once the helper has waited for AXe to read
    /// the screens again: the simulator had stopped answering, whatever the app showed.
    /// Every other failure of AXe or of the helper counts as the test's own, a point that AXe
    /// or the helper refuses for one: the test works its points out from where the app drew
    /// things. So does a turn AXe could not confirm, seen once, because nothing here shows that
    /// the app has no part in it. (One way round is left: when the helper asks for such a turn
    /// a second time and AXe has blocked input since, the answer is the blocked-input one.)
    private static let axeFailuresRunAgain = [
        "inconsistent screen layout", "AXe did not answer within", "Device input is quarantined",
        "Native observation feed is stale", "Display enumeration timed out", FoldHelper.Failure.noPicture,
    ]

    /// The tests AXe failed in, which get their other goes. At most three tests in one test
    /// process can pass that way; one that then fails for another reason gives its place back.
    /// One was the most seen in a run where AXe otherwise worked. A run in which AXe fails in
    /// more tests than that is one where AXe is not working (11 tests in run 47631138953), and
    /// that run should fail, and fail before the job's time limit.
    private static var axeFailedIn: Set<String> = []
    private static let mostTestsRunAgain = 3

    struct NotRunAgain: Error, CustomStringConvertible {
        let description: String
    }

    override func record(_ issue: XCTIssue) {
        // A warning, such as Xcode's note about a call on the main thread, fails nothing.
        guard issue.isFailure else { return super.record(issue) }
        // The helper's error, as thrown. Should it not come back as itself in this bundle, which
        // no run has shown either way, what XCTest wrote of the thrown error holds the same text.
        let thrown = (issue.associatedError as? FoldHelper.Failure)?.description
        let written = issue.type == .thrownError && issue.compactDescription.contains(FoldHelper.Failure.axeCouldNot)
            ? issue.compactDescription : nil
        let axeFailed = (thrown ?? written).map { said in Self.axeFailuresRunAgain.contains { said.contains($0) } } ?? false
        if Self.notRunAgain[name] == nil {
            if !axeFailed {
                Self.axeFailedIn.remove(name)
                Self.notRunAgain[name] = "it failed for a reason other than the six AXe failures that are run again"
            } else if Self.axeFailedIn.contains(name) || Self.axeFailedIn.count < Self.mostTestsRunAgain {
                Self.axeFailedIn.insert(name)
            } else {
                Self.notRunAgain[name] = "AXe had already failed in \(Self.mostTestsRunAgain) other tests"
            }
        }
        let next = Self.notRunAgain[name].map { "is not run again, because \($0)" } ?? "may run again, because AXe failed in it"
        let read = thrown != nil ? "the helper's error" : written != nil ? "the helper's error as XCTest wrote it" : "not the helper's error"
        print("SIMCHECK \(name) failed and \(next) (\(read)): \(issue.compactDescription)")
        super.record(issue)
    }

    override func setUpWithError() throws {
        #if !targetEnvironment(simulator)
        // The app only takes the stand-in Mac's key in the simulator, and on a real phone that key
        // would sync through iCloud Keychain to the real Mac.
        throw XCTSkip("Simulator only")
        #endif
        if let why = Self.notRunAgain[name] {
            throw NotRunAgain(description: "this test is not run again: \(why)")
        }
        continueAfterFailure = false
        mac = StandInMac()
        try mac.start()
        // Every test starts from a fresh install's settings: Laptop layout Auto, keys showing, layout A.
        app.launchEnvironment = mac.launchEnvironment.merging(["SIDECAR_TEST_RESET": "1"]) { $1 }
        // For the sound tests the app measures what its player hands to the output and
        // publishes it on an invisible view (`MacSoundPlayer`, `sound-reading`).
        if name.contains(" testSound") { app.launchEnvironment["SIDECAR_TEST_SOUND"] = "1" }
        // For the dictation tests a stand-in recogniser plays that test's script in place of
        // the microphone and Apple's recogniser, and the app publishes the language it asked
        // for on an invisible view (`DictationModel`, `dictation-reading`). In every other
        // test the stand-in plays an empty script: a tap on Microphone listens to nothing.
        if name.contains(" testDictation") {
            app.launchEnvironment[DictationScript.environmentKey] = Self.dictationScript(forTest: name).launchValue
            // One of them launches the app with French as the phone's language.
            if name.contains("InFrench") { app.launchArguments += ["-AppleLanguages", "(fr)"] }
        }
        app.launch()
    }

    override func tearDown() {
        mac?.stop()
        app.terminate()
    }

    // MARK: - Connecting and disconnecting

    /// Checklist step 2, the phone's half: tapping a Mac in the list connects and says hello.
    func testTappingAMacInTheListConnects() throws {
        connect()
        let hello = try XCTUnwrap(mac.screens.first, "the phone sent no hello")
        XCTAssertGreaterThan(hello.widthPixels, 0)
        XCTAssertGreaterThan(hello.heightPixels, 0)
        XCTAssertEqual(hello.protocolVersion, Wire.protocolVersion)
    }

    /// Checklist step 13a, the phone's half: Disconnect ends the session and turns USB off.
    func testDisconnectEndsTheSession() {
        connect()
        openControls()
        app.buttons["Disconnect"].tap()
        XCTAssertTrue(macList.waitForExistence(timeout: 5), "Disconnect did not return to the list of Macs")
        XCTAssertTrue(waitUntil(5) { self.mac.sessionClosed }, "the Mac never saw the session end")
        XCTAssertTrue(app.buttons["Connect over USB Again"].exists, "USB was not turned off after Disconnect")
    }

    /// The refused message (code 10): a Mac on another format version turns the phone away, and
    /// the phone says which device to update. Two builds from one commit can't show this.
    func testAMacOnANewerVersionSaysUpdateThisIPhone() {
        mac.refusesWithVersion = Wire.protocolVersion + 1
        tapMac()
        let alert = app.alerts["Can't connect yet"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "no message after the Mac refused")
        let text = alert.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " ")
        XCTAssertTrue(text.contains("Update it on this iPhone"), "the message was: \(text)")
    }

    /// Checklist step 16 for the phone's own listener (plan row P1-003, scenario 3): a device
    /// that connects without the key does not end the session.
    func testAConnectionWithoutTheKeyLeavesTheSessionRunning() throws {
        connect()
        let browser = NWBrowser(for: .bonjour(type: Wire.phoneServiceType, domain: nil), using: .tcp)
        var phone: NWEndpoint?
        browser.browseResultsChangedHandler = { results, _ in phone = results.first?.endpoint }
        browser.start(queue: .main)
        defer { browser.cancel() }
        XCTAssertTrue(waitUntil(10) { phone != nil }, "the phone app's own listener is not on Bonjour")

        let stranger = NWConnection(to: try XCTUnwrap(phone), using: .tcp)
        stranger.start(queue: .main)
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        stranger.cancel()

        XCTAssertTrue(waitForSession(3), "the session ended")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// Checklist step 17: a minute with the app off screen doesn't end the session.
    func testTheSessionSurvivesAMinuteInTheBackground() {
        connect()
        // Bringing Settings to the front sends the app to the background. XCUIDevice's Home press
        // does not on the Duo simulator: the app stayed in front (GitHub run 47488122104).
        XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate()
        let left = waitUntil(10) { self.app.state != .runningForeground }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Settings in front"
        shot.lifetime = .keepAlways
        add(shot)
        print("SIMCHECK app state with Settings in front: \(app.state.rawValue) (4 = in front, 3 = background, 2 = suspended)")
        XCTAssertTrue(left, "the app stayed in front after Settings was opened (state \(app.state.rawValue))")
        RunLoop.current.run(until: Date().addingTimeInterval(60))
        app.activate()
        XCTAssertTrue(waitForSession(10), "the session did not survive")
        XCTAssertFalse(mac.sessionClosed, "the Mac saw the session end")
    }

    // MARK: - Touch, keyboard and trackpad

    /// Checklist steps 7 and 8, the phone's half: a tap and a drag reach the Mac as a click and
    /// a drag at the places touched.
    func testTapAndDragSendTheTouchedPlaces() {
        connect()
        let stream = element("stream")
        XCTAssertTrue(stream.waitForExistence(timeout: 5))
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.30)).tap()
        let from = stream.coordinate(withNormalizedOffset: CGVector(dx: 0.30, dy: 0.45))
        let to = stream.coordinate(withNormalizedOffset: CGVector(dx: 0.60, dy: 0.60))
        from.press(forDuration: 0.2, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)

        XCTAssertTrue(waitUntil(5) { self.pointers.filter { $0.phase == .up }.count >= 2 },
                      "the Mac did not get a tap and a drag; it got \(pointers.map(\.phase))")
        let presses = pointers.filter { $0.phase == .down }
        let releases = pointers.filter { $0.phase == .up }
        XCTAssertTrue(near(presses[0], 0.25, 0.30), "the tap arrived at \(presses[0].x), \(presses[0].y)")
        XCTAssertTrue(near(presses[1], 0.30, 0.45, within: 0.05), "the drag started at \(presses[1].x), \(presses[1].y)")
        XCTAssertTrue(near(releases[1], 0.60, 0.60), "the drag ended at \(releases[1].x), \(releases[1].y)")
        XCTAssertGreaterThanOrEqual(pointers.filter { $0.phase == .drag }.count, 3, "too few drag moves")
    }

    /// Checklist steps 10 and 11, the phone's half: keys and command-C reach the Mac with the
    /// right key codes, and the big trackpad moves its cursor and clicks.
    func testKeyboardAndTrackpadSendKeysAndMoves() {
        connect()
        chooseLaptopLayout("On")
        let h = element("key-h")
        XCTAssertTrue(h.waitForExistence(timeout: 5), "no keyboard with Laptop layout on")
        h.tap()
        element("key-i").tap()
        element("key-⌘").tap()
        element("key-c").tap()
        XCTAssertTrue(waitUntil(5) { self.keyDowns.count >= 3 }, "the Mac got \(keyDowns.count) key presses")
        XCTAssertEqual(keyDowns.prefix(2).map(\.keyCode), [MacKey.h, MacKey.i])
        let copy = keyDowns.last { $0.keyCode == MacKey.c }
        XCTAssertEqual(copy?.modifiers.contains(.command), true, "c did not arrive with command held")

        element("deck-keyboard").tap()
        let click = app.buttons["Click"]
        XCTAssertTrue(click.waitForExistence(timeout: 5), "the Keyboard button did not show the big trackpad")
        let pad = element("trackpad-pad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the cursor moved \(trackpadMoves) points right")
        mac.clear()
        click.tap()
        XCTAssertTrue(waitUntil(5) { self.clicks(.up) == 1 }, "Click sent \(clicks(.down)) presses and \(clicks(.up)) releases")
        XCTAssertEqual(clicks(.down), 1)
        element("deck-keyboard").tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard button did not bring the keys back")
    }

    // MARK: - Layout A

    /// E01-REQ-01, -02, -03, -05, -16, -18, -35. With Laptop layout "On" and fresh settings,
    /// layout A shows: the button row, the keyboard and the small trackpad from top to bottom,
    /// and no floating … button. No button is left for a later change to wire: Displays, Apps
    /// and Microphone are drawn ready while the picture shows (what Apps opens is the
    /// `testLauncher…` tests', what Microphone starts the `testDictation…` tests'). A tap in
    /// the empty desktop space sends nothing and opens nothing. With "Off" the deck goes and
    /// the floating … comes back.
    func testLayoutAShowsWithLaptopLayoutOnAndGoesWithOff() throws {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertTrue(waitUntilGone(showControls, 5), "the floating … button stayed while the deck shows")
        attachScreenshot("layout A")

        // Labels and identifiers of EXPERIENCE.md, Accessibility Floor.
        for button in DeckButton.allCases {
            let found = element(button.identifier)
            XCTAssertTrue(found.exists, "no \(button.identifier)")
            XCTAssertEqual(found.label, button.label(), button.identifier)
            XCTAssertFalse(found.isSelected, "\(button.identifier) reports on")
        }
        try checkLayoutAFrames(keysHidden: false)

        // The small trackpad has no click buttons and no hint line.
        XCTAssertFalse(app.buttons["Click"].exists, "the small trackpad has a Click button")
        XCTAssertFalse(app.buttons["Right-click"].exists, "the small trackpad has a Right-click button")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Tap to click")).firstMatch.exists,
                       "the hint line is still there")

        // No button is drawn off while the picture shows. The empty desktop space: nothing
        // reaches the Mac, nothing opens.
        XCTAssertTrue(element(DeckButton.displays.identifier).isEnabled, "the Displays button is drawn off")
        XCTAssertTrue(element(DeckButton.apps.identifier).isEnabled, "the Apps button is drawn off while the picture shows")
        XCTAssertTrue(element(DeckButton.microphone.identifier).isEnabled, "the Microphone button is drawn off while the picture shows")
        XCTAssertEqual(DeckButton.microphone.behaviour, .actsOnLift)
        mac.clear()
        let tab = element("key-⇥").frame, emoji = element("deck-emoji").frame
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: (tab.maxX + emoji.minX) / 2, dy: tab.midY)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "a tap in the empty desktop space sent \(inputMessages)")
        XCTAssertFalse(panelTitle.exists, "a tap in the empty desktop space opened the More panel")
        XCTAssertFalse(displaysTitle.exists, "a tap in the empty desktop space opened the Displays sheet")
        XCTAssertTrue(element("key-h").exists, "a tap in the empty desktop space hid the keys")
        XCTAssertFalse(element(DeckButton.microphone.identifier).isSelected, "the Microphone button turned on by itself")

        chooseLaptopLayout("Off")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button with Laptop layout off")
        XCTAssertFalse(deckMore.exists, "the deck stayed with Laptop layout off")
        XCTAssertFalse(element("key-h").exists, "the keyboard stayed with Laptop layout off")
    }

    /// E01-REQ-04: four rows in each layer, no "Trackpad" key, and a bottom row that ends
    /// ← ↑ ↓ → with ↑ above ↓ in one column. The arrows send their own key codes.
    func testEveryLayerHasFourRowsThatEndWithTheArrows() {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(element("key-q").waitForExistence(timeout: 5), "no keyboard with Laptop layout on")
        let layers: [(name: String, rows: [String], switchWith: String?)] = [
            ("letters", ["key-q", "key-a", "key-z", "key-space"], "key-123"),
            ("123", ["key-1", "key--", "key-.", "key-space"], "key-#+="),
            ("#+=", ["key-[", "key-_", "key-.", "key-space"], nil),
        ]
        for layer in layers {
            let tops = layer.rows.map { element($0).frame.minY }
            XCTAssertTrue(layer.rows.allSatisfy { element($0).exists }, "\(layer.name): a row is missing")
            XCTAssertEqual(tops, tops.sorted(), "\(layer.name): rows out of order")
            XCTAssertEqual(Set(tops.map { ($0 * 10).rounded() }).count, 4, "\(layer.name) does not have four rows: \(tops)")
            // Nothing sits above the first row or below the bottom row.
            let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'key-' AND NOT (identifier IN {'key-esc', 'key-⇥'})"))
            let frames = all.allElementsBoundByIndex.map(\.frame)
            XCTAssertEqual(frames.map(\.minY).min() ?? 0, tops[0], accuracy: 0.5, "\(layer.name): a key above the first row")
            XCTAssertEqual(frames.map(\.maxY).max() ?? 0, element("key-space").frame.maxY, accuracy: 0.5,
                           "\(layer.name): a key below the bottom row")
            XCTAssertFalse(element("key-Trackpad").exists, "\(layer.name) still has a Trackpad key")

            let left = element("key-←").frame, up = element("key-↑").frame
            let down = element("key-↓").frame, right = element("key-→").frame
            let space = element("key-space").frame
            XCTAssertLessThan(left.maxX, up.minX, "\(layer.name): ← is not left of ↑")
            XCTAssertLessThan(up.maxX, right.minX, "\(layer.name): → is not right of ↑")
            XCTAssertEqual(up.minX, down.minX, accuracy: 0.5, "\(layer.name): ↑ and ↓ are not in one column")
            XCTAssertEqual(up.width, down.width, accuracy: 0.5)
            XCTAssertLessThan(up.maxY, down.minY, "\(layer.name): ↑ is not above ↓")
            XCTAssertEqual(up.minY, space.minY, accuracy: 0.5, "\(layer.name): ↑ does not start at the row's top")
            XCTAssertEqual(down.maxY, space.maxY, accuracy: 0.5, "\(layer.name): ↓ does not end at the row's bottom")
            XCTAssertEqual(right.maxX, frames.map(\.maxX).max() ?? 0, accuracy: 0.5, "\(layer.name): → is not the row's last key")
            XCTAssertGreaterThan(left.minX, space.maxX, "\(layer.name): the arrows are not at the row's end")
            if let key = layer.switchWith { element(key).tap() }
        }

        mac.clear()
        for arrow in ["key-←", "key-↑", "key-↓", "key-→"] { element(arrow).tap() }
        XCTAssertTrue(waitUntil(5) { self.keyDowns.count >= 4 }, "the Mac got \(keyDowns.count) arrow presses")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.leftArrow, MacKey.upArrow, MacKey.downArrow, MacKey.rightArrow])
    }

    /// E01-REQ-12, -13, -14, -15. tab goes down with a latched ⌘ and uses the latch up; esc
    /// repeats while held; Emoji sends control-command-space and keeps a latch; sliding off
    /// Keyboard, Emoji or More before lifting does nothing.
    func testEscTabEmojiAndSlidingOff() {
        connect()
        chooseLaptopLayout("On")
        let a = element("key-a")
        XCTAssertTrue(a.waitForExistence(timeout: 5), "no keyboard with Laptop layout on")

        mac.clear()
        element("key-⌘").tap()
        element("key-⇥").tap()
        a.tap()
        XCTAssertTrue(waitUntil(5) { self.keyDowns.count >= 2 }, "the Mac got \(keyDowns.count) key presses")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.tab, MacKey.a])
        XCTAssertEqual(keyDowns[0].modifiers, .command, "tab did not go down with ⌘ alone")
        XCTAssertEqual(keyDowns[1].modifiers, [], "⌘ was still latched after tab")
        XCTAssertTrue(keys.contains { $0.keyCode == MacKey.tab && !$0.isDown }, "tab never came up")

        // Held for a second: one press, then repeats from 0.45 s on at 25 a second (about 14).
        mac.clear()
        element("key-esc").press(forDuration: 1.0)
        XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.escape && !$0.isDown } }, "esc never came up")
        let escapes = keys.filter { $0.keyCode == MacKey.escape && $0.isDown }
        XCTAssertEqual(escapes.first?.isRepeat, false, "the first esc was marked as a repeat")
        let repeats = escapes.dropFirst()
        XCTAssertTrue(repeats.allSatisfy(\.isRepeat), "a later esc was not marked as a repeat")
        XCTAssertTrue((5...30).contains(repeats.count), "esc repeated \(repeats.count) times in a second; about 14 expected")
        mac.clear()
        element("key-esc").tap()
        XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "a tap on esc sent \(keys.count) messages")
        XCTAssertEqual(keys.filter(\.isRepeat).count, 0, "a short tap on esc repeated")

        // Emoji: space with control and command only; a latched ⌥ is kept for the next key.
        mac.clear()
        element("key-⌥").tap()
        let emoji = element("deck-emoji")
        if DeckButton.emojiIsWired {
            XCTAssertTrue(emoji.isEnabled, "Emoji is drawn off")
            emoji.tap()
            XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "Emoji sent \(keys.count) messages")
            XCTAssertEqual(keys.map(\.keyCode), [MacKey.space, MacKey.space])
            XCTAssertEqual(keys.map(\.isDown), [true, false])
            XCTAssertEqual(keys.map(\.modifiers), [[.control, .command], [.control, .command]])
        } else {
            // The fallback: the Mac's picker did not open from the phone, so Emoji ships off.
            XCTAssertFalse(emoji.isEnabled, "Emoji is not drawn off")
            emoji.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            XCTAssertTrue(keys.isEmpty, "Emoji is off but sent \(keys)")
        }
        mac.clear()
        a.tap()
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty }, "a never arrived")
        XCTAssertEqual(keyDowns.first?.modifiers, .option, "Emoji used up or dropped the latched ⌥")

        // Sliding off before lifting cancels.
        mac.clear()
        let away = element("key-g").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        for identifier in ["deck-keyboard", "deck-emoji", "deck-more"] {
            element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.2, thenDragTo: away, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "sliding off a button sent \(inputMessages)")
        XCTAssertTrue(a.exists, "sliding off the Keyboard button hid the keys")
        XCTAssertFalse(panelTitle.exists, "sliding off the More button opened the panel")
        XCTAssertFalse(element("deck-keyboard").isSelected)
        XCTAssertFalse(deckMore.isSelected)
    }

    /// E01-REQ-10, -11, -17, -29. The Keyboard button swaps the keys and small trackpad for the
    /// big trackpad with Click and Right-click and turns blue; the choice and layout A are still
    /// there after the app restarts; a second tap brings the keys back.
    func testTheKeyboardButtonSwapsAndTheChoiceSurvivesARestart() throws {
        connect()
        chooseLaptopLayout("On")
        let h = element("key-h"), keyboardButton = element("deck-keyboard")
        XCTAssertTrue(h.waitForExistence(timeout: 5), "no keyboard with Laptop layout on")
        XCTAssertEqual(keyboardButton.label, "Hide keyboard")

        keyboardButton.tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "no Click button after hiding the keys")
        XCTAssertTrue(app.buttons["Right-click"].exists, "no Right-click button after hiding the keys")
        XCTAssertFalse(h.exists, "the keys stayed")
        XCTAssertTrue(keyboardButton.isSelected, "the Keyboard button does not report on")
        XCTAssertEqual(keyboardButton.label, "Show keyboard")
        try checkLayoutAFrames(keysHidden: true)
        attachScreenshot("big trackpad")

        // Restart without the reset: what was saved is read back.
        app.terminate()
        mac.clear()
        app.launchEnvironment = mac.launchEnvironment
        app.launch()
        connect()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the keys came back after a restart")
        XCTAssertFalse(h.exists, "the keys came back after a restart")
        XCTAssertTrue(element("deck-keyboard").isSelected, "the Keyboard button is not on after a restart")
        XCTAssertTrue(deckMore.exists, "layout A's row is gone after a restart")

        element("deck-keyboard").tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard button did not bring the keys back")
        XCTAssertFalse(app.buttons["Click"].exists, "Click stayed with the keys showing")
        XCTAssertFalse(element("deck-keyboard").isSelected, "the Keyboard button still reports on")
        XCTAssertTrue(element("trackpad-pad").exists, "no small trackpad under the keys")
        try checkLayoutAFrames(keysHidden: false)
    }

    /// E01-REQ-26, -27, -30, -31. More raises the panel over the deck with the picture still in
    /// view: three pictures, A marked, all three selectable. Done, a swipe down and a tap on the
    /// picture close it, and that tap sends no click. "Connection and screen" opens today's controls.
    /// The switch and that row are below the deck's bottom edge when the panel opens, so they
    /// are looked at, and the row tapped, with the panel scrolled to its end.
    func testTheMorePanel() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen, the posture this test measures; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        let stream = element("stream")

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel")
        attachScreenshot("More panel")
        XCTAssertTrue(deckMore.isSelected, "the More button does not report on")
        XCTAssertTrue(stream.exists, "the picture is gone while the panel is open")
        XCTAssertLessThanOrEqual(stream.frame.maxY, panelTitle.frame.minY, "the panel covers the picture")
        for choice in DeckLayoutChoice.allCases {
            let picture = app.buttons[choice.identifier]
            XCTAssertTrue(picture.exists, "no picture \(choice.identifier)")
            XCTAssertEqual(picture.label, choice.title)
            XCTAssertEqual(picture.isSelected, choice == .a, "\(choice.identifier) marked wrongly")
            XCTAssertEqual(picture.isEnabled, choice.isAvailable, "\(choice.identifier) on or off wrongly")
        }
        let pictures = DeckLayoutChoice.allCases.map { app.buttons[$0.identifier].frame }
        XCTAssertLessThan(pictures[0].maxX, pictures[1].minX + 1)
        XCTAssertLessThan(pictures[1].maxX, pictures[2].minX + 1)

        // C is selectable: its picture is not drawn off. What a tap on it does is
        // `testLayoutCIsChosenInTheMorePanelAndSurvivesARestart`.
        XCTAssertTrue(app.buttons["layout-c"].isEnabled, "the C picture is drawn off")
        XCTAssertFalse(app.buttons["layout-c"].isSelected, "the C picture is marked on fresh settings")

        // E01-REQ-32: the three-finger swipe's switch, off on fresh settings, below the pictures
        // and above "Connection and screen", the panel's last row. The panel scrolls, so both
        // are looked at with the panel scrolled to its end, where the last row is inside the deck.
        let deckBottom = element("trackpad-pad").frame.maxY
        let lastRow = scrollTheMorePanelToItsEnd().frame
        let swipe = app.switches["swipe-setting"].firstMatch
        XCTAssertTrue(swipe.exists, "no swipe switch in the More panel")
        XCTAssertEqual(swipe.label, "Three-finger swipe for Undo and Redo")
        XCTAssertEqual(swipe.value as? String, "0", "the swipe switch is not off on fresh settings")
        let picturesNow = DeckLayoutChoice.allCases.map { app.buttons[$0.identifier].frame }
        XCTAssertGreaterThanOrEqual(swipe.frame.minY, (picturesNow.map(\.maxY).max() ?? 0) - 1, "the swipe switch is not below the pictures")
        XCTAssertLessThanOrEqual(swipe.frame.maxY, lastRow.minY + 1, "the swipe switch is not above Connection and screen")
        XCTAssertLessThanOrEqual(lastRow.maxY, deckBottom + 1, "the panel's last row is cut off below the deck with the panel scrolled to its end")

        // A tap on the picture closes the panel and the Mac gets no click.
        mac.clear()
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on the picture did not close the panel")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "the tap that closed the panel reached the Mac: \(inputMessages)")
        XCTAssertFalse(deckMore.isSelected, "the More button still reports on")
        XCTAssertTrue(element("key-h").exists, "the deck did not come back")

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel a second time")
        // Opened again, the panel is at its top: the first tile is directly under the header.
        XCTAssertEqual(element(MoreItem.apps.identifier).frame.minY,
                       element(MoreMenu.Identifier.panel).frame.minY + MorePanelLayout.headerHeight, accuracy: 1,
                       "the panel did not open at its top the second time")
        element(MoreMenu.Identifier.done).tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "Done did not close the panel")

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel a third time")
        let title = panelTitle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        title.press(forDuration: 0.05, thenDragTo: title.withOffset(CGVector(dx: 0, dy: 200)))
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a swipe down did not close the panel")

        // Tapping A keeps layout A and closes the panel.
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5))
        app.buttons["layout-a"].tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on A did not close the panel")
        XCTAssertTrue(element("key-h").exists, "layout A's keys are gone after choosing A")

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5))
        let row = scrollTheMorePanelToItsEnd()
        XCTAssertEqual(row.label, MoreMenu.connectionTitle)
        row.tap()
        XCTAssertTrue(app.buttons["Disconnect"].waitForExistence(timeout: 5), "Connection and screen did not open the controls")
        XCTAssertFalse(panelTitle.exists, "the More panel stayed open behind the controls")
        XCTAssertTrue(app.segmentedControls.firstMatch.buttons["Auto"].exists, "the controls have no Laptop layout choice")
        XCTAssertTrue(app.sliders.firstMatch.exists, "the controls have no edge margin")
        app.buttons["Hide"].tap()
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5))
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - Extra keys and Zoom

    /// E01-REQ-16, -17, -18, -19, -22, -35. The six extra keys are hidden on a fresh start. A tap
    /// on Extra keys shows them in the desktops' room, in order, and turns the button on; a
    /// second tap hides them.
    func testExtraKeysOpenInTheDesktopSpaceAndClose() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen, the posture this test measures; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        chooseLaptopLayout("On")
        let extra = element("deck-extra")
        XCTAssertTrue(extra.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertTrue(extra.isEnabled, "Extra keys is drawn off")
        XCTAssertFalse(extra.isSelected, "Extra keys reports on at launch")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) shows at launch")
        }

        mac.clear()
        extra.tap()
        XCTAssertTrue(element("extra-undo").waitForExistence(timeout: 5), "Extra keys did not show its keys")
        XCTAssertTrue(extra.isSelected, "Extra keys does not report on while its keys show")
        try keepScreenshot("extra-keys")

        // Six places in the room between tab and Emoji, where `DeckLayoutA.frames` puts them.
        let deck = deckOnScreen()
        let expected = DeckLayoutA.frames(deck: deck.size, keyboardHidden: false, extraKeysOpen: true)
        let tab = element("key-⇥").frame, emoji = element("deck-emoji").frame
        var left = tab.maxX
        for key in ExtraKey.allCases {
            let found = element(key.identifier)
            XCTAssertTrue(found.exists, "no \(key.identifier)")
            XCTAssertEqual(found.label, key.label, key.identifier)
            XCTAssertTrue(found.isEnabled, "\(key.identifier) is drawn off")
            let place = try XCTUnwrap(expected.extraKeys[key]).offsetBy(dx: deck.origin.x, dy: deck.origin.y)
            let frame = found.frame
            let worst = max(abs(frame.minX - place.minX), abs(frame.minY - place.minY),
                            abs(frame.width - place.width), abs(frame.height - place.height))
            XCTAssertLessThanOrEqual(worst, 1, "\(key.identifier) is at \(frame), the design says \(place)")
            XCTAssertGreaterThanOrEqual(frame.minX, left - 1, "\(key.identifier) is out of order")
            left = frame.maxX
        }
        XCTAssertLessThanOrEqual(left, emoji.minX + 1, "the six keys run past the desktops' room")
        // The buttons around them did not move, and opening sent the Mac nothing.
        for button in DeckButton.allCases {
            let place = try XCTUnwrap(expected.slots[button]).offsetBy(dx: deck.origin.x, dy: deck.origin.y)
            XCTAssertEqual(element(button.identifier).frame.minX, place.minX, accuracy: 1, "\(button.identifier) moved")
        }
        XCTAssertTrue(inputMessages.isEmpty, "opening Extra keys sent \(inputMessages)")

        extra.tap()
        XCTAssertTrue(waitUntilGone(element("extra-undo"), 5), "a second tap on Extra keys did not hide its keys")
        XCTAssertFalse(extra.isSelected, "Extra keys still reports on")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) stayed")
        }
    }

    /// E01-REQ-14, -20. With ⌘ latched, each of the six keys reaches the Mac with its own
    /// modifiers and nothing else, and ⌘ is still latched for the next letter. Held for a
    /// second, Undo repeats and Copy arrives once.
    func testEachExtraKeySendsItsOwnShortcutAndKeepsALatch() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen, the posture this test measures; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        chooseLaptopLayout("On")
        openExtraKeys()

        mac.clear()
        element("key-⌘").tap()
        for key in ExtraKey.allCases { element(key.identifier).tap() }
        XCTAssertTrue(waitUntil(5) { self.keys.filter { !$0.isDown }.count >= 6 }, "the Mac got \(keys.count) key messages")
        // Undo ⌘Z, Redo ⇧⌘Z, Copy ⌘C, Paste ⌘V, volume down 73 and volume up 72 with no modifier.
        let codes: [UInt16] = [MacKey.z, MacKey.z, MacKey.c, MacKey.v, 73, 72]
        let own: [KeyModifiers] = [.command, [.shift, .command], .command, .command, [], []]
        XCTAssertEqual(keyDowns.map(\.keyCode), codes)
        XCTAssertEqual(keyDowns.map(\.modifiers), own, "an extra key went down with something other than its own modifiers")
        let ups = keys.filter { !$0.isDown }
        XCTAssertEqual(ups.map(\.keyCode), codes)
        XCTAssertEqual(ups.map(\.modifiers), own, "an extra key came up with something other than its own modifiers")
        XCTAssertEqual(keys.count, 12, "a short tap on each key sent more than one press and one release")
        // The latch was neither sent nor used up: the next letter carries it, the one after does not.
        mac.clear()
        element("key-a").tap()
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty }, "a never arrived")
        XCTAssertEqual(keyDowns.first?.modifiers, .command, "the extra keys used up or dropped the latched ⌘")
        mac.clear()
        element("key-a").tap()
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty }, "the second a never arrived")
        XCTAssertEqual(keyDowns.first?.modifiers, [], "⌘ was still latched after a letter used it")

        // Held for a second: Undo is one press, then repeats from 0.45 s on at 25 a second.
        mac.clear()
        element("extra-undo").press(forDuration: 1.0)
        XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.z && !$0.isDown } }, "Undo never came up")
        let undos = keys.filter(\.isDown)
        XCTAssertTrue(undos.allSatisfy { $0.keyCode == MacKey.z && $0.modifiers == .command }, "a held Undo sent \(undos)")
        XCTAssertEqual(undos.first?.isRepeat, false, "the first Undo was marked as a repeat")
        XCTAssertTrue(undos.dropFirst().allSatisfy(\.isRepeat), "a later Undo was not marked as a repeat")
        XCTAssertTrue((5...30).contains(undos.count - 1), "Undo repeated \(undos.count - 1) times in a second; about 14 expected")

        // Copy does not repeat, so a long press cannot copy or paste 25 times a second.
        mac.clear()
        element("extra-copy").press(forDuration: 1.0)
        XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.c && !$0.isDown } }, "Copy never came up")
        XCTAssertEqual(keys.map(\.keyCode), [MacKey.c, MacKey.c], "a held Copy sent \(keys)")
        XCTAssertEqual(keys.map(\.isDown), [true, false])
        XCTAssertEqual(keys.map(\.modifiers), [.command, .command])
        XCTAssertEqual(keys.filter(\.isRepeat).count, 0, "a held Copy repeated")
    }

    /// E01-REQ-19, -21, -22. The six keys stay through a typed letter, the trackpad, hiding and
    /// showing the keyboard, and the deck going away and coming back. After the app restarts
    /// they are hidden again.
    func testExtraKeysStayOpenUntilTheAppRestarts() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen, the posture this test measures; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        chooseLaptopLayout("On")
        openExtraKeys()
        let undo = element("extra-undo"), extra = element("deck-extra")
        let h = element("key-h")

        mac.clear()
        h.tap()
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty }, "h never arrived")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.h], "with the extra keys open, h sent \(keyDowns)")
        XCTAssertTrue(undo.exists, "typing a letter hid the extra keys")
        let pad = element("trackpad-pad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(undo.exists, "using the trackpad hid the extra keys")

        element("deck-keyboard").tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard button did not show the big trackpad")
        XCTAssertTrue(undo.exists, "hiding the keyboard hid the extra keys")
        XCTAssertTrue(extra.isSelected, "Extra keys stopped reporting on with the keyboard hidden")
        element("deck-keyboard").tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard button did not bring the keys back")
        XCTAssertTrue(undo.exists, "showing the keyboard hid the extra keys")

        // The deck goes away and comes back.
        chooseLaptopLayout("Off")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button with Laptop layout off")
        XCTAssertFalse(undo.exists, "the extra keys stayed without the deck")
        chooseLaptopLayout("On")
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "the extra keys were closed when the deck came back")
        XCTAssertTrue(extra.isSelected, "Extra keys does not report on after the deck came back")

        // Restart without the reset, so Laptop layout is still "On": the deck shows, the keys do not.
        app.terminate()
        mac.clear()
        app.launchEnvironment = mac.launchEnvironment
        app.launch()
        connect()
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck after a restart")
        XCTAssertFalse(undo.exists, "the extra keys were still open after a restart")
        XCTAssertFalse(element("deck-extra").isSelected, "Extra keys reports on after a restart")
    }

    /// E01-REQ-16, -17, -23, -24, -25, E05-REQ-04. Zoom opens a pair over Emoji and Displays:
    /// at 1x zoom out is drawn off and zoom in is not. A tap on zoom in and one on zoom out
    /// step the picture in and back out: the pair stays open, the Mac gets nothing and neither
    /// do the buttons under the pair. A second tap on Zoom closes it; a touch on a key, the
    /// trackpad or the picture closes it and still does its job; Extra keys opening and the
    /// keyboard hiding close it.
    func testTheZoomPairOpensAndClosesOnATouchOutside() throws {
        connect()
        chooseLaptopLayout("On")
        let zoom = element("deck-zoom"), zoomOut = element("deck-zoom-out"), zoomIn = element("deck-zoom-in")
        XCTAssertTrue(zoom.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertTrue(zoom.isEnabled, "Zoom is drawn off")
        XCTAssertFalse(zoom.isSelected, "Zoom reports on at launch")
        XCTAssertFalse(zoomIn.exists, "the Zoom pair shows at launch")

        mac.clear()
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair")
        XCTAssertTrue(zoomOut.exists, "no zoom out")
        XCTAssertTrue(zoom.isSelected, "Zoom does not report on while its pair is open")
        XCTAssertEqual(zoomOut.label, "Zoom out")
        XCTAssertEqual(zoomIn.label, "Zoom in")
        XCTAssertFalse(zoomOut.isEnabled, "zoom out is not drawn off at 1x")
        XCTAssertTrue(zoomIn.isEnabled, "zoom in is drawn off at 1x")
        try keepScreenshot("zoom-pair")

        // An 88 × 38-pt capsule, its right edge on Zoom's left edge, over Emoji and Displays.
        let deck = deckOnScreen()
        let pair = DeckLayoutA.frames(deck: deck.size, keyboardHidden: false).zoomPair
        let capsule = zoomOut.frame.union(zoomIn.frame)
        let place = pair.capsule.offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        let worst = max(abs(capsule.minX - place.minX), abs(capsule.minY - place.minY),
                        abs(capsule.width - place.width), abs(capsule.height - place.height))
        XCTAssertLessThanOrEqual(worst, 1, "the Zoom pair is at \(capsule), the design says \(place)")
        XCTAssertEqual(capsule.width, 88, accuracy: 1)
        XCTAssertEqual(capsule.height, 38, accuracy: 1)
        XCTAssertEqual(capsule.maxX, zoom.frame.minX, accuracy: 1, "the pair is not directly left of Zoom")
        XCTAssertLessThan(zoomOut.frame.midX, zoomIn.frame.midX, "zoom out is not left of zoom in")
        for covered in ["deck-emoji", "deck-displays"] {
            let frame = element(covered).frame
            XCTAssertTrue(capsule.minX <= frame.minX + 1 && frame.maxX <= capsule.maxX + 1, "the pair does not cover \(covered)")
        }

        // A tap on zoom in and one on zoom out, one step in and back out to 1x: the pair
        // stays, the Mac gets nothing, and Emoji under zoom out sends no control-command-space.
        for half in [zoomIn, zoomOut] {
            half.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(zoomIn.exists, "a tap on zoom in closed the pair")
        XCTAssertTrue(zoom.isSelected, "Zoom stopped reporting on after a tap on its pair")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on the Zoom pair sent \(inputMessages)")
        XCTAssertFalse(displaysTitle.exists, "a tap on the Zoom pair opened the Displays sheet under it")

        // Sliding off Zoom before lifting does nothing: the pair stays open.
        zoom.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.2, thenDragTo: zoomOut.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(zoomIn.exists, "sliding off Zoom closed the pair")
        XCTAssertTrue(inputMessages.isEmpty, "sliding off Zoom sent \(inputMessages)")

        // A key closes the pair and still types.
        element("key-h").tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a tap on key h did not close the pair")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on")
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty }, "the tap that closed the pair did not type h")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.h])

        // A second tap on Zoom closes it.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair a second time")
        zoom.tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a second tap on Zoom did not close the pair")

        // The trackpad closes it and still moves the cursor.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5))
        mac.clear()
        let pad = element("trackpad-pad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a touch on the trackpad did not close the pair")
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the touch that closed the pair moved the cursor \(trackpadMoves) points")

        // The Mac picture closes it and still clicks.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5))
        mac.clear()
        element("stream").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a touch on the picture did not close the pair")
        XCTAssertTrue(waitUntil(5) { self.pointers.contains { $0.phase == .up } }, "the touch that closed the pair did not click the Mac")

        // Extra keys opening closes it; the extra keys stay when Zoom opens again.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5))
        element("deck-extra").tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "Extra keys opening did not close the pair")
        XCTAssertTrue(element("extra-undo").waitForExistence(timeout: 5), "the tap that closed the pair did not open Extra keys")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on")
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open with the extra keys showing")
        XCTAssertTrue(element("extra-undo").exists, "Zoom opening hid the extra keys")
        try keepScreenshot("zoom-pair-and-extra-keys")

        // Hiding the keyboard closes it.
        element("deck-keyboard").tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard button did not show the big trackpad")
        XCTAssertFalse(zoomIn.exists, "hiding the keyboard left the pair open")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on with the keyboard hidden")
        XCTAssertTrue(element("extra-undo").exists, "hiding the keyboard hid the extra keys")
    }

    // MARK: - Layout B

    /// E01-REQ-06, -10, -17, -18. Bent like a laptop and switched to layout B in the More panel,
    /// the deck has no button row: the keyboard, 198 pt tall with rows of 45, above the trackpad
    /// with a column of five 44 × 40 keys on each side, each part where EXPERIENCE.md puts it.
    /// The Keyboard key swaps the keys for the big trackpad with Click and Right-click between
    /// the columns, the columns stay where they were, and the key turns system blue.
    ///
    /// The hinge is moved and the pictures are taken by AXe through `FoldHelper`; with no helper
    /// running this test fails.
    func testLayoutBHasTheDesignSizesAtTheLaptopAngle() throws {
        try FoldHelper.ask("ping")
        // Later tests start with the phone open flat, whatever happens here.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(deckMore.waitForExistence(timeout: 10), "no deck at 90 degrees")
        chooseDeckLayout(.b)
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutB }, "the deck did not switch to layout B")
        let h = element("key-h"), keyboardKey = element("deck-keyboard")
        XCTAssertTrue(h.waitForExistence(timeout: 5), "layout B shows no keys")

        // Let the panel's 0.25 s slide finish, then measure layout B against the design. AXe
        // takes the pictures: one taken from inside the test comes out black on this simulator.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let before = try FoldHelper.screenshot("layout-b")
        try checkLayoutBFrames(keysHidden: false, onTheDuoInnerScreen: true)
        XCTAssertFalse(keyboardKey.isSelected, "the Keyboard key reports on with the keys showing")
        XCTAssertEqual(keyboardKey.label, "Hide keyboard")
        let columns = columnFrames()
        let screen = app.windows.firstMatch.frame.size
        let blueBefore = try shareOfSystemBlue(inPicture: before, at: columns[.keyboard] ?? .zero, screen: screen)
        XCTAssertLessThanOrEqual(blueBefore, 0.2, "the Keyboard key reads blue with the keys showing")

        keyboardKey.tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard key did not show the big trackpad")
        XCTAssertTrue(app.buttons["Right-click"].exists, "no Right-click button after hiding the keys")
        XCTAssertFalse(h.exists, "the keys stayed")
        XCTAssertTrue(keyboardKey.isSelected, "the Keyboard key does not report on")
        XCTAssertEqual(keyboardKey.label, "Show keyboard")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let after = try FoldHelper.screenshot("layout-b-big-trackpad")
        try checkLayoutBFrames(keysHidden: true, onTheDuoInnerScreen: true)
        // Every column button is exactly where it was.
        for (button, was) in columns {
            let now = element(button.identifier).frame
            let moved = max(abs(now.minX - was.minX), abs(now.minY - was.minY),
                            abs(now.width - was.width), abs(now.height - was.height))
            XCTAssertLessThanOrEqual(moved, 0.5, "\(button.identifier) moved from \(was) to \(now) when the keys hid")
        }
        let blueAfter = try shareOfSystemBlue(inPicture: after, at: columns[.keyboard] ?? .zero, screen: screen)
        XCTAssertGreaterThanOrEqual(blueAfter, 0.8, "the Keyboard key does not read system blue (#0A84FF) with the keys hidden")

        keyboardKey.tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard key did not bring the keys back")
        XCTAssertFalse(app.buttons["Click"].exists, "Click stayed with the keys showing")
        XCTAssertFalse(keyboardKey.isSelected, "the Keyboard key still reports on")
        try checkLayoutBFrames(keysHidden: false, onTheDuoInnerScreen: true)
    }

    /// E01-REQ-06 (touch areas), -18 (empty space). AXe taps the screen at exact points: in the
    /// gap 5 pt above esc's key and in the gap below it, which both count as esc, and in the
    /// middle of the empty desktop space on the trackpad, which is one click.
    ///
    /// With no helper running this test fails.
    func testLayoutBTouchAreasAndEmptyDesktopSpaceTakeExactTaps() throws {
        try FoldHelper.ask("ping")
        // The fold across the screen, so AXe's points and the app's are the same way up.
        try unfoldWithTheFoldAcross()
        connect()
        showLayoutB()

        // First a tap whose result is known. If AXe measures the screen another way than the
        // test does, this fails here and says so, not later as a wrong touch area.
        let h = element("key-h").frame
        mac.clear()
        try FoldHelper.tap(CGPoint(x: h.midX, y: h.midY))
        let turned = (try? FoldHelper.orientation()) ?? "unknown"
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty },
                      "AXe tapped the middle of key h (\(h.midX), \(h.midY)) and no key arrived; the Mac got \(inputMessages). AXe's points are not the test's (AXe says the screen is turned \(turned))")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.h],
                       "AXe tapped the middle of key h and another key arrived: AXe's points are not the test's (turned \(turned))")

        // esc's key and the gaps that belong to it.
        let esc = element("key-esc").frame, tab = element("key-⇥").frame
        let gapBelow = tab.minY - esc.maxY
        let gapAbove = esc.minY - element("key-123").frame.maxY
        XCTAssertGreaterThanOrEqual(gapAbove, 7, "no 8-pt gap between the keys and esc")
        XCTAssertGreaterThanOrEqual(gapBelow, 4, "too little room between esc and tab to tap in")
        // 5 pt below on the design's 11.9-pt gap; on a shorter deck the gap is narrower, and the
        // tap stays inside esc's half of it.
        let below = min(5, gapBelow / 2 - 1)
        for (place, y) in [("5 pt above", esc.minY - 5), ("\(below) pt below", esc.maxY + below)] {
            mac.clear()
            try FoldHelper.tap(CGPoint(x: esc.midX, y: y))
            XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.escape && !$0.isDown } },
                          "a tap \(place) esc's key did not reach the Mac as esc; it got \(inputMessages)")
            XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.escape], "a tap \(place) esc's key")
            XCTAssertTrue(inputMessages.allSatisfy {
                if case .key(let key) = $0 { return key.keyCode == MacKey.escape }
                return false
            }, "a tap \(place) esc's key also sent \(inputMessages)")
        }

        // The empty desktop space: 8 pt inside the trackpad's top, left and right edges, 26 pt
        // tall. Nothing is drawn there yet, so a tap in its middle is a trackpad tap: one click.
        let pad = element("trackpad-pad").frame
        let deck = deckBOnScreen(keysHidden: false)
        let room = try XCTUnwrap(DeckLayoutB.frames(deck: deck.size, keyboardHidden: false).desktops)
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        XCTAssertEqual(room.minX, pad.minX + 8, accuracy: 1, "the desktop space's left edge")
        XCTAssertEqual(room.minY, pad.minY + 8, accuracy: 1, "the desktop space's top")
        XCTAssertEqual(room.width, pad.width - 16, accuracy: 1, "the desktop space's width")
        mac.clear()
        try FoldHelper.tap(CGPoint(x: room.midX, y: room.midY))
        XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 },
                      "a tap in the middle of the empty desktop space did not click; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertEqual(clicks(.down), 1, "the tap in the desktop space sent more than one press")
        XCTAssertEqual(clicks(.up), 1, "the tap in the desktop space sent more than one release")
        XCTAssertTrue(keys.isEmpty, "the tap in the desktop space sent keys: \(keys)")
    }

    /// E01-REQ-27, -28, -29. In the More panel B and C are selectable. A tap on B closes the
    /// panel and puts the deck in layout B; the panel then marks B. B is still there after the
    /// app restarts, and a tap on A brings layout A back.
    func testLayoutBIsChosenInTheMorePanelAndSurvivesARestart() throws {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertFalse(deckIsLayoutB, "fresh settings do not start in layout A")
        let a = app.buttons["layout-a"], b = app.buttons["layout-b"], c = app.buttons["layout-c"]

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel")
        XCTAssertTrue(b.isEnabled, "the B picture is drawn off")
        XCTAssertFalse(b.isSelected, "the B picture is marked before it was chosen")
        // C is selectable too, and not marked: A is.
        XCTAssertTrue(c.isEnabled, "the C picture is drawn off")
        XCTAssertTrue(a.isSelected, "the A picture is not marked on fresh settings")
        XCTAssertFalse(c.isSelected, "the C picture is marked")

        // B: the panel closes and the deck is in layout B.
        b.tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on B did not close the panel")
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutB }, "the deck did not switch to layout B")
        XCTAssertTrue(element("key-h").exists, "layout B shows no keys")
        XCTAssertFalse(deckMore.isSelected, "the More key still reports on")
        try keepScreenshot("layout-b-chosen")

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel in layout B")
        XCTAssertTrue(deckMore.isSelected, "the More key does not report on while its panel is open")
        XCTAssertTrue(b.isSelected, "the B picture is not marked while layout B shows")
        XCTAssertFalse(a.isSelected, "the A picture is still marked")
        XCTAssertFalse(c.isSelected, "the C picture is marked")
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "Done did not close the panel")
        XCTAssertTrue(deckIsLayoutB, "Done changed the layout")

        // Restart without the reset: what was saved is read back.
        app.terminate()
        mac.clear()
        app.launchEnvironment = mac.launchEnvironment
        app.launch()
        connect()
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck after a restart")
        XCTAssertTrue(deckIsLayoutB, "layout B was not kept when the app restarted")
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel after a restart")
        XCTAssertTrue(b.isSelected, "the B picture is not marked after a restart")

        // A: back to layout A, panel closed.
        a.tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on A did not close the panel")
        XCTAssertTrue(waitUntil(5) { !self.deckIsLayoutB }, "the deck did not go back to layout A")
        XCTAssertTrue(element("key-h").exists, "layout A's keys are gone after choosing A")
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel in layout A")
        XCTAssertTrue(a.isSelected, "the A picture is not marked after choosing A")
        XCTAssertFalse(b.isSelected, "the B picture is still marked")
    }

    /// E01-REQ-12, -13, -16, -35 in layout B. The ten buttons carry the same identifiers and
    /// VoiceOver labels as in A. tab goes down with a latched ⌘ and uses the latch up; esc
    /// repeats while held; Emoji sends control-command-space; Microphone is drawn ready, a
    /// tap on it turns it on and sends the Mac nothing, and with nothing heard it turns off by
    /// itself. Displays opens its sheet here as in layout A.
    func testLayoutBEscTabEmojiMicrophoneAndDisplays() {
        connect()
        showLayoutB()
        let a = element("key-a")
        XCTAssertTrue(a.waitForExistence(timeout: 5), "layout B shows no keys")

        // Labels and identifiers of EXPERIENCE.md, Accessibility Floor.
        for button in DeckButton.allCases {
            let found = element(button.identifier)
            XCTAssertTrue(found.exists, "no \(button.identifier)")
            XCTAssertEqual(found.label, button.label(), button.identifier)
            XCTAssertFalse(found.isSelected, "\(button.identifier) reports on")
        }

        mac.clear()
        element("key-⌘").tap()
        element("key-⇥").tap()
        a.tap()
        XCTAssertTrue(waitUntil(5) { self.keyDowns.count >= 2 }, "the Mac got \(keyDowns.count) key presses")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.tab, MacKey.a])
        XCTAssertEqual(keyDowns[0].modifiers, .command, "tab did not go down with ⌘ alone")
        XCTAssertEqual(keyDowns[1].modifiers, [], "⌘ was still latched after tab")
        XCTAssertTrue(keys.contains { $0.keyCode == MacKey.tab && !$0.isDown }, "tab never came up")

        // Held for a second: one press, then repeats from 0.45 s on at 25 a second (about 14).
        mac.clear()
        element("key-esc").press(forDuration: 1.0)
        XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.escape && !$0.isDown } }, "esc never came up")
        let escapes = keys.filter { $0.keyCode == MacKey.escape && $0.isDown }
        XCTAssertEqual(escapes.first?.isRepeat, false, "the first esc was marked as a repeat")
        let repeats = escapes.dropFirst()
        XCTAssertTrue(repeats.allSatisfy(\.isRepeat), "a later esc was not marked as a repeat")
        XCTAssertTrue((5...30).contains(repeats.count), "esc repeated \(repeats.count) times in a second; about 14 expected")
        mac.clear()
        element("key-esc").tap()
        XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "a tap on esc sent \(keys.count) messages")
        XCTAssertEqual(keys.map(\.keyCode), [MacKey.escape, MacKey.escape])
        XCTAssertEqual(keys.filter(\.isRepeat).count, 0, "a short tap on esc repeated")

        // Emoji: space with control and command only, when the finger lifts.
        mac.clear()
        let emoji = element("deck-emoji")
        if DeckButton.emojiIsWired {
            XCTAssertTrue(emoji.isEnabled, "Emoji is drawn off")
            emoji.tap()
            XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "Emoji sent \(keys.count) messages")
            XCTAssertEqual(keys.map(\.keyCode), [MacKey.space, MacKey.space])
            XCTAssertEqual(keys.map(\.isDown), [true, false])
            XCTAssertEqual(keys.map(\.modifiers), [[.control, .command], [.control, .command]])
        } else {
            // The fallback: the Mac's picker did not open from the phone, so Emoji ships off.
            XCTAssertFalse(emoji.isEnabled, "Emoji is not drawn off")
            emoji.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            XCTAssertTrue(keys.isEmpty, "Emoji is off but sent \(keys)")
        }

        // Microphone is wired here as in layout A: drawn ready, and a tap on it sends the Mac
        // no key, click or move and opens nothing. In this test the stand-in recogniser hears
        // nothing, so the button is on for 3 s and then off again; that it turned on is not
        // required here, because a slow simulator can show it only after those 3 s (the
        // `testDictation…` tests prove the listening).
        mac.clear()
        let microphone = element(DeckButton.microphone.identifier)
        XCTAssertEqual(DeckButton.microphone.behaviour, .actsOnLift)
        XCTAssertTrue(microphone.isEnabled, "the Microphone button is drawn off while the picture shows")
        microphone.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "a tap on Microphone sent \(inputMessages)")
        XCTAssertTrue(mac.messages.allSatisfy { if case .dictatedText = $0 { return false } else { return true } },
                      "a tap on Microphone with nothing heard sent text: \(mac.messages)")
        XCTAssertFalse(panelTitle.exists, "a tap on Microphone opened the More panel")
        XCTAssertTrue(a.exists, "a tap on Microphone hid the keys")
        XCTAssertTrue(waitUntil(10) { !microphone.isSelected }, "Microphone stayed on with nothing heard")
        checkDisplaysOpensItsSheetAndDoneClosesIt("layout B")
        XCTAssertTrue(a.exists, "layout B's keys are gone after the Displays sheet closed")
    }

    /// E01-REQ-17, -19, -20, -21, -35 in layout B. A tap on Extra keys shows the six keys at the
    /// top of the trackpad, 44 × 36 pt each, in the desktops' place, and turns the key on. Undo
    /// sends command-Z. Switched to layout A they sit in the row; back in B, on the trackpad.
    /// A second tap hides them and the desktop space is trackpad again.
    func testLayoutBExtraKeysShowOnTheTrackpadAndFollowTheLayout() throws {
        connect()
        showLayoutB()
        let extra = element("deck-extra"), undo = element("extra-undo")
        XCTAssertTrue(extra.isEnabled, "Extra keys is drawn off")
        XCTAssertFalse(extra.isSelected, "Extra keys reports on at launch")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) shows at launch")
        }

        mac.clear()
        extra.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "Extra keys did not show its keys")
        XCTAssertTrue(extra.isSelected, "Extra keys does not report on while its keys show")
        try keepScreenshot("layout-b-extra-keys")
        try checkLayoutBExtraKeys()
        XCTAssertTrue(inputMessages.isEmpty, "opening Extra keys sent \(inputMessages)")

        // Undo sends command-Z, down and up, and nothing reaches the trackpad under it.
        undo.tap()
        XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "Undo sent \(keys.count) key messages")
        XCTAssertEqual(keys.map(\.keyCode), [MacKey.z, MacKey.z])
        XCTAssertEqual(keys.map(\.isDown), [true, false])
        XCTAssertEqual(keys.map(\.modifiers), [.command, .command], "Undo went with something other than ⌘")
        XCTAssertEqual(inputMessages.count, 2, "the tap on Undo also reached the trackpad: \(inputMessages)")

        // In layout A the six keys sit in the row, where `DeckLayoutA.frames` puts them.
        chooseDeckLayout(.a)
        XCTAssertTrue(waitUntil(5) { !self.deckIsLayoutB }, "the deck did not switch to layout A")
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "the change to layout A closed the extra keys")
        XCTAssertTrue(extra.isSelected, "Extra keys stopped reporting on in layout A")
        let deckA = deckOnScreen()
        let inRow = DeckLayoutA.frames(deck: deckA.size, keyboardHidden: false, extraKeysOpen: true)
        for key in ExtraKey.allCases {
            let place = try XCTUnwrap(inRow.extraKeys[key]).offsetBy(dx: deckA.origin.x, dy: deckA.origin.y)
            let frame = element(key.identifier).frame
            let worst = max(abs(frame.minX - place.minX), abs(frame.minY - place.minY),
                            abs(frame.width - place.width), abs(frame.height - place.height))
            XCTAssertLessThanOrEqual(worst, 1, "in layout A \(key.identifier) is at \(frame), the design says \(place)")
        }
        XCTAssertLessThan(undo.frame.maxY, element("key-q").frame.minY, "in layout A the extra keys are not in the row above the keys")

        // Back in layout B they are on the trackpad again.
        chooseDeckLayout(.b)
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutB }, "the deck did not switch back to layout B")
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "the change to layout B closed the extra keys")
        XCTAssertTrue(extra.isSelected, "Extra keys stopped reporting on back in layout B")
        try checkLayoutBExtraKeys()

        // A second tap hides them; their place is the empty desktop space again, where a tap
        // is a trackpad tap.
        extra.tap()
        XCTAssertTrue(waitUntilGone(undo, 5), "a second tap on Extra keys did not hide its keys")
        XCTAssertFalse(extra.isSelected, "Extra keys still reports on")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) stayed")
        }
        mac.clear()
        let pad = element("trackpad-pad")
        // 21 pt down: the middle of the 26-pt space that starts 8 pt below the trackpad's top.
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0)).withOffset(CGVector(dx: 0, dy: 21)).tap()
        XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 }, "a tap in the desktop space did not click after the extra keys closed")
        XCTAssertTrue(keys.isEmpty, "a tap where Copy was still sent \(keys)")
    }

    /// E01-REQ-16, -17, -23, -24, -25, -35, E05-REQ-02, -03, -04 in layout B. Zoom opens an
    /// 88 × 38-pt pair directly left of the magnifier, over the trackpad's right edge, with
    /// zoom out drawn off at 1x and zoom in not. A tap on zoom in steps the picture in, so
    /// zoom out is no longer off; a tap on zoom out steps it back, and zoom out is off again.
    /// Neither tap reaches the Mac or the trackpad under the pair. A finger sliding on the
    /// trackpad closes the pair and still moves the pointer. The pair is in the same place
    /// with the keys hidden, and a change of layout leaves it closed.
    func testLayoutBZoomPairOpensOverTheTrackpadAndCloses() throws {
        connect()
        showLayoutB()
        let zoom = element("deck-zoom"), zoomOut = element("deck-zoom-out"), zoomIn = element("deck-zoom-in")
        let pad = element("trackpad-pad")
        XCTAssertTrue(zoom.isEnabled, "Zoom is drawn off")
        XCTAssertFalse(zoom.isSelected, "Zoom reports on at launch")
        XCTAssertFalse(zoomIn.exists, "the Zoom pair shows at launch")

        mac.clear()
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair")
        XCTAssertTrue(zoomOut.exists, "no zoom out")
        XCTAssertTrue(zoom.isSelected, "Zoom does not report on while its pair is open")
        XCTAssertEqual(zoomOut.label, "Zoom out")
        XCTAssertEqual(zoomIn.label, "Zoom in")
        XCTAssertFalse(zoomOut.isEnabled, "zoom out is not drawn off at 1x")
        XCTAssertTrue(zoomIn.isEnabled, "zoom in is drawn off at 1x")
        try keepScreenshot("layout-b-zoom-pair")
        let capsule = try checkLayoutBZoomPair(keysHidden: false)

        // A tap on zoom in steps the picture in, and zoom out is no longer off; a tap on zoom
        // out steps it back to 1x, and zoom out is off again. The pair stays, and neither the
        // Mac nor the trackpad under it gets anything.
        zoomIn.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { zoomOut.isEnabled }, "zoom out stayed off after a tap on zoom in")
        zoomOut.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { !zoomOut.isEnabled }, "zoom out is not off after a tap on it took the picture back to 1x")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(zoomIn.exists, "a tap on zoom in closed the pair")
        XCTAssertTrue(zoom.isSelected, "Zoom stopped reporting on after a tap on its pair")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on the Zoom pair sent \(inputMessages)")

        // One finger sliding on the trackpad's left half closes the pair and still moves the pointer.
        mac.clear()
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.6))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.6)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a touch on the trackpad did not close the pair")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on")
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the touch that closed the pair moved the pointer \(trackpadMoves) points")

        // A second tap on Zoom closes it.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair a second time")
        zoom.tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a second tap on Zoom did not close the pair")

        // Hiding the keys closes it; opened again, it is where it was.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5))
        element("deck-keyboard").tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard key did not show the big trackpad")
        XCTAssertFalse(zoomIn.exists, "hiding the keys left the pair open")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on with the keys hidden")
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair with the keys hidden")
        let capsuleHidden = try checkLayoutBZoomPair(keysHidden: true)
        let moved = max(abs(capsuleHidden.minX - capsule.minX), abs(capsuleHidden.minY - capsule.minY))
        XCTAssertLessThanOrEqual(moved, 0.5, "with the keys hidden the pair is at \(capsuleHidden), with them showing at \(capsule)")
        element("deck-keyboard").tap()
        XCTAssertTrue(element("key-h").waitForExistence(timeout: 5), "the Keyboard key did not bring the keys back")
        XCTAssertFalse(zoomIn.exists, "showing the keys left the pair open")

        // After a change of layout the pair is closed, in A and back in B.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5))
        chooseDeckLayout(.a)
        XCTAssertTrue(waitUntil(5) { !self.deckIsLayoutB }, "the deck did not switch to layout A")
        XCTAssertFalse(zoomIn.exists, "the pair is open after the change to layout A")
        XCTAssertFalse(zoom.isSelected, "Zoom reports on after the change to layout A")
        chooseDeckLayout(.b)
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutB }, "the deck did not switch back to layout B")
        XCTAssertFalse(zoomIn.exists, "the pair is open after the change back to layout B")
        XCTAssertFalse(zoom.isSelected, "Zoom reports on after the change back to layout B")
    }

    // MARK: - Layout C

    /// E01-REQ-07, -10, -16, -17, -18. Bent like a laptop and switched to layout C in the More
    /// panel, the deck has no button row and nothing beside the trackpad: the keyboard, 202 pt
    /// tall with rows of 46, above a trackpad 625 pt wide with five icons along each side, each
    /// with a 44 × 44 touch area 12 pt in from the trackpad's edge, each part where
    /// EXPERIENCE.md puts it. An icon is a plain picture with no box. No icon is left for a
    /// later change to wire: Microphone is drawn ready, like the rest. The Keyboard icon swaps
    /// the keys for the big trackpad with its icons and Click and Right-click below, and turns
    /// system blue.
    ///
    /// The hinge is moved and the pictures are taken by AXe through `FoldHelper`; with no helper
    /// running this test fails.
    func testLayoutCHasTheDesignSizesAtTheLaptopAngle() throws {
        try FoldHelper.ask("ping")
        // Later tests start with the phone open flat, whatever happens here.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(deckMore.waitForExistence(timeout: 10), "no deck at 90 degrees")
        chooseDeckLayout(.c)
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutC }, "the deck did not switch to layout C")
        let h = element("key-h"), keyboardIcon = element("deck-keyboard"), zoom = element("deck-zoom")
        XCTAssertTrue(h.waitForExistence(timeout: 5), "layout C shows no keys")

        // Let the panel's 0.25 s slide finish, then measure layout C against the design. AXe
        // takes the pictures: one taken from inside the test comes out black on this simulator.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let before = try FoldHelper.screenshot("layout-c")
        try checkLayoutCFrames(keysHidden: false, onTheDuoInnerScreen: true)
        XCTAssertFalse(keyboardIcon.isSelected, "the Keyboard icon reports on with the keys showing")
        XCTAssertEqual(keyboardIcon.label, "Hide keyboard")
        // A plain icon: in the picture, the magnifier's touch area is bare trackpad except for
        // the picture in its middle. Before the tap nothing in the Keyboard icon reads blue.
        let screen = app.windows.firstMatch.frame.size
        let turn = try checkIconIsPlain(inPicture: before, touchArea: zoom.frame, screen: screen, name: "deck-zoom")
        // The keyboard symbol is wider than it is tall, so it would spill out of its 23-pt
        // picture if the symbols were not scaled to fit. At rest it is white, like the magnifier.
        _ = try checkIconIsPlain(inPicture: before, touchArea: keyboardIcon.frame, screen: screen, name: "deck-keyboard")
        let blueBefore = try bluePixels(inPicture: before, in: middle(of: keyboardIcon.frame, side: 23), screen: screen, turn: turn)
        XCTAssertEqual(blueBefore, 0, "the Keyboard icon reads blue with the keys showing")

        // No icon is drawn off while the picture shows: Microphone is wired like the rest
        // (what a tap on it starts is the `testDictation…` tests').
        mac.clear()
        XCTAssertEqual(DeckButton.microphone.behaviour, .actsOnLift)
        XCTAssertTrue(element(DeckButton.microphone.identifier).isEnabled, "the Microphone icon is drawn off while the picture shows")
        XCTAssertFalse(element(DeckButton.microphone.identifier).isSelected, "the Microphone icon reports on by itself")
        // The Displays icon lies on the trackpad: a tap on it opens the sheet and is no click.
        checkDisplaysOpensItsSheetAndDoneClosesIt("layout C")
        XCTAssertTrue(inputMessages.isEmpty, "opening and closing the Displays sheet in layout C sent \(inputMessages)")
        XCTAssertTrue(h.exists, "layout C's keys are gone after the Displays sheet closed")

        keyboardIcon.tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard icon did not show the big trackpad")
        XCTAssertTrue(app.buttons["Right-click"].exists, "no Right-click button after hiding the keys")
        XCTAssertFalse(h.exists, "the keys stayed")
        XCTAssertTrue(keyboardIcon.isSelected, "the Keyboard icon does not report on")
        XCTAssertEqual(keyboardIcon.label, "Show keyboard")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let after = try FoldHelper.screenshot("layout-c-big-trackpad")
        try checkLayoutCFrames(keysHidden: true, onTheDuoInnerScreen: true)
        // The magnifier is still a plain icon at its new place, and the Keyboard icon's picture
        // now reads system blue.
        let turnAfter = try checkIconIsPlain(inPicture: after, touchArea: zoom.frame, screen: screen, name: "deck-zoom, keys hidden")
        let blueAfter = try bluePixels(inPicture: after, in: middle(of: keyboardIcon.frame, side: 23), screen: screen, turn: turnAfter)
        XCTAssertGreaterThanOrEqual(blueAfter, 30,
                                    "the Keyboard icon's middle 23 × 23 pt does not read system blue (#0A84FF) with the keys hidden: \(blueAfter) blue pixels")

        keyboardIcon.tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard icon did not bring the keys back")
        XCTAssertFalse(app.buttons["Click"].exists, "Click stayed with the keys showing")
        XCTAssertFalse(keyboardIcon.isSelected, "the Keyboard icon still reports on")
        XCTAssertEqual(keyboardIcon.label, "Hide keyboard")
        try checkLayoutCFrames(keysHidden: false, onTheDuoInnerScreen: true)
    }

    /// E01-REQ-08, -09, -16, -18. AXe touches the screen at exact points. A tap 2 pt inside
    /// esc's touch area is esc; 2 pt outside it is a trackpad click. A finger that starts on the
    /// trackpad and slides across esc only moves the pointer. A finger that starts on
    /// Microphone and slides into the trackpad sends nothing at all and starts no listening,
    /// and a tap on Microphone is no click either. A tap in the empty desktop space is one
    /// click, and two fingers between the icons one right-click. A finger that slides off More
    /// before lifting does not open the panel.
    ///
    /// With no helper running this test fails.
    func testLayoutCIconsTakeOnlyTheTouchesThatStartOnThem() throws {
        try FoldHelper.ask("ping")
        // The fold across the screen, so AXe's points and the app's are the same way up.
        try unfoldWithTheFoldAcross()
        connect()
        showLayoutC()
        try requireAXePointsMatchTheTests()

        let esc = element("key-esc").frame, pad = element("trackpad-pad").frame
        XCTAssertEqual(esc.width, 44, accuracy: 1, "esc's touch area")
        XCTAssertEqual(esc.height, 44, accuracy: 1, "esc's touch area")
        XCTAssertGreaterThanOrEqual(esc.minX - pad.minX, 11, "no trackpad left of esc to tap on")

        // 2 pt inside esc's touch area, at its left and right edges: esc, and nothing else.
        for (place, x) in [("2 pt inside its right edge", esc.maxX - 2), ("2 pt inside its left edge", esc.minX + 2)] {
            mac.clear()
            try FoldHelper.tap(CGPoint(x: x, y: esc.midY))
            XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.escape && !$0.isDown } },
                          "a tap on esc's touch area, \(place), did not reach the Mac as esc; it got \(inputMessages)")
            XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.escape], "a tap on esc's touch area, \(place)")
            XCTAssertTrue(inputMessages.allSatisfy {
                if case .key(let key) = $0 { return key.keyCode == MacKey.escape }
                return false
            }, "a tap on esc's touch area, \(place), also sent \(inputMessages)")
        }
        // 2 pt outside it, on the trackpad: one click and no esc.
        for (place, x) in [("2 pt right of it", esc.maxX + 2), ("2 pt left of it", esc.minX - 2)] {
            mac.clear()
            try FoldHelper.tap(CGPoint(x: x, y: esc.midY))
            XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 },
                          "a tap \(place) esc's touch area did not click; the Mac got \(inputMessages)")
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            XCTAssertEqual(clicks(.down), 1, "a tap \(place) esc's touch area sent more than one press")
            XCTAssertEqual(clicks(.up), 1, "a tap \(place) esc's touch area sent more than one release")
            XCTAssertTrue(keys.isEmpty, "a tap \(place) esc's touch area sent keys: \(keys)")
        }

        // A finger that starts on the trackpad 10 pt right of the left icons and slides left
        // across esc: pointer moves only.
        mac.clear()
        try FoldHelper.swipe(from: CGPoint(x: esc.maxX + 10, y: esc.midY), to: CGPoint(x: esc.minX - 6, y: esc.midY))
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves < -20 },
                      "a slide across esc moved the pointer \(trackpadMoves) points; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(keys.isEmpty, "a slide that started on the trackpad pressed a key on its way: \(keys)")
        XCTAssertTrue(onlyPointerMoves, "a slide across esc sent more than pointer moves: \(inputMessages)")

        // Microphone is an icon like the others: the touch that starts on it is its own. A
        // finger that starts on it and slides 100 pt into the trackpad sends nothing, no click
        // and no pointer move, and starts no listening, because it slid off before lifting.
        // A tap on it is no click or pointer move either. In this test the stand-in recogniser
        // hears nothing, so that tap turns the icon on for 3 s; that it turned on is the
        // `testDictation…` tests' to prove, because AXe can take longer than that to answer.
        let microphoneIcon = element(DeckButton.microphone.identifier)
        let microphone = microphoneIcon.frame
        mac.clear()
        // The slide starts 2 pt inside the icon's right edge, so the finger is off the icon
        // with AXe's first move. A finger still on the icon after half a second holds it,
        // which opens the dictation history over the deck, and from the icon's middle AXe
        // takes about a quarter of a second to leave it when the machine keeps time (DW-35).
        try FoldHelper.swipe(from: CGPoint(x: microphone.maxX - 2, y: microphone.midY),
                             to: CGPoint(x: microphone.maxX + 98, y: microphone.midY))
        XCTAssertFalse(microphoneIcon.isSelected, "a finger that slid off Microphone turned it on")
        XCTAssertFalse(historySheet.exists, "a finger that slid off Microphone opened the dictation history")
        try FoldHelper.tap(CGPoint(x: microphone.midX, y: microphone.midY))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "a touch that started on Microphone sent \(inputMessages)")
        XCTAssertFalse(panelTitle.exists, "a touch on Microphone opened the More panel")
        XCTAssertFalse(historySheet.exists, "a tap on Microphone opened the dictation history")
        XCTAssertTrue(waitUntil(10) { !microphoneIcon.isSelected }, "Microphone stayed on with nothing heard")

        // The empty desktop space, 8 pt below the trackpad's top between the two columns of
        // icons. Nothing is drawn there yet, so a tap in its middle is a trackpad tap: one click.
        let deck = deckCOnScreen(keysHidden: false)
        let room = try XCTUnwrap(DeckLayoutC.frames(deck: deck.size, keyboardHidden: false).desktops)
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        XCTAssertEqual(room.minY, pad.minY + 8, accuracy: 1, "the desktop space's top")
        XCTAssertEqual(room.minX, esc.maxX, accuracy: 1, "the desktop space's left edge")
        XCTAssertEqual(room.width, pad.width - 112, accuracy: 1, "the desktop space's width")
        mac.clear()
        try FoldHelper.tap(CGPoint(x: room.midX, y: room.midY))
        XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 },
                      "a tap in the middle of the empty desktop space did not click; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertEqual(clicks(.down), 1, "the tap in the desktop space sent more than one press")
        XCTAssertEqual(clicks(.up), 1, "the tap in the desktop space sent more than one release")
        XCTAssertTrue(keys.isEmpty, "the tap in the desktop space sent keys: \(keys)")

        // Two fingers in the trackpad's middle, between the icon columns: one right-click.
        mac.clear()
        try FoldHelper.twoFingerTap(CGPoint(x: pad.midX - 25, y: pad.midY), CGPoint(x: pad.midX + 25, y: pad.midY))
        XCTAssertTrue(waitUntil(5) { self.rightClicks(.up) >= 1 },
                      "a two-finger tap on the trackpad did not right-click; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertEqual(rightClicks(.down), 1, "the two-finger tap sent more than one right press")
        XCTAssertEqual(rightClicks(.up), 1, "the two-finger tap sent more than one right release")
        XCTAssertEqual(clicks(.down), 0, "the two-finger tap also sent a left click")
        XCTAssertTrue(keys.isEmpty, "the two-finger tap sent keys: \(keys)")

        // A finger that starts on More and slides 40 pt right before lifting: no panel, and the
        // trackpad it crossed got nothing. A tap at the same point does open the panel.
        let more = element("deck-more").frame
        mac.clear()
        try FoldHelper.swipe(from: CGPoint(x: more.midX, y: more.midY), to: CGPoint(x: more.midX + 40, y: more.midY))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(panelTitle.exists, "sliding off More opened the panel")
        XCTAssertFalse(deckMore.isSelected, "More reports on after a finger slid off it")
        XCTAssertTrue(inputMessages.isEmpty, "the slide that started on More sent \(inputMessages)")
        try FoldHelper.tap(CGPoint(x: more.midX, y: more.midY))
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "a tap in the middle of More did not open the panel")
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "Done did not close the panel")
    }

    /// E01-REQ-27, -28, -29. In the More panel C is selectable. A tap on it closes the panel and
    /// puts the deck in layout C; the panel then marks C with the outline and tick. C is still
    /// there after the app restarts, and a tap on A brings layout A back.
    func testLayoutCIsChosenInTheMorePanelAndSurvivesARestart() throws {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertFalse(deckIsLayoutC, "fresh settings do not start in layout A")
        let a = app.buttons["layout-a"], b = app.buttons["layout-b"], c = app.buttons["layout-c"]

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel")
        XCTAssertTrue(c.isEnabled, "the C picture is drawn off")
        XCTAssertEqual(c.label, DeckLayoutChoice.c.title)
        XCTAssertFalse(c.isSelected, "the C picture is marked before it was chosen")
        XCTAssertTrue(a.isSelected, "the A picture is not marked on fresh settings")

        // C: the panel closes and the deck is in layout C.
        c.tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on C did not close the panel")
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutC }, "the deck did not switch to layout C")
        XCTAssertTrue(element("key-h").exists, "layout C shows no keys")
        XCTAssertFalse(deckMore.isSelected, "the More icon still reports on")
        try keepScreenshot("layout-c-chosen")

        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel in layout C")
        XCTAssertTrue(deckMore.isSelected, "the More icon does not report on while its panel is open")
        XCTAssertTrue(c.isSelected, "the C picture is not marked while layout C shows")
        XCTAssertFalse(a.isSelected, "the A picture is still marked")
        XCTAssertFalse(b.isSelected, "the B picture is marked")
        try keepScreenshot("layout-c-marked")
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "Done did not close the panel")
        XCTAssertTrue(deckIsLayoutC, "Done changed the layout")

        // Restart without the reset: what was saved is read back.
        app.terminate()
        mac.clear()
        app.launchEnvironment = mac.launchEnvironment
        app.launch()
        connect()
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck after a restart")
        XCTAssertTrue(deckIsLayoutC, "layout C was not kept when the app restarted")
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel after a restart")
        XCTAssertTrue(c.isSelected, "the C picture is not marked after a restart")

        // B from C, then A: each switch closes the panel and draws that layout.
        b.tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on B did not close the panel")
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutB && !self.deckIsLayoutC }, "the deck did not switch from C to layout B")
        chooseDeckLayout(.a)
        XCTAssertTrue(waitUntil(5) { !self.deckIsLayoutB && !self.deckIsLayoutC }, "the deck did not go back to layout A")
        XCTAssertTrue(element("key-h").exists, "layout A's keys are gone after choosing A")
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel in layout A")
        XCTAssertTrue(a.isSelected, "the A picture is not marked after choosing A")
        XCTAssertFalse(c.isSelected, "the C picture is still marked")
    }

    /// E01-REQ-09, -17, -19, -23, -24, -35 in layout C. A tap on Extra keys shows the six keys
    /// at the top of the trackpad, 44 × 36 pt each, in the desktops' place, and turns the icon
    /// on; each sends its own shortcut. A finger that starts in the trackpad's middle and slides
    /// up across them only moves the pointer. A second tap hides them. Zoom opens an 88 × 38-pt
    /// pair directly left of the magnifier icon, over the trackpad, with zoom out drawn off at
    /// 1x and zoom in not (E05-REQ-02, -03, -04): a tap on zoom in steps the picture in, so
    /// zoom out is no longer off, and a tap on zoom out steps it back, with nothing for the Mac
    /// or the trackpad under the pair. A finger sliding on the trackpad closes the pair and
    /// still moves the pointer; with the keys hidden the pair follows the icon to its new place.
    ///
    /// The slide across the six keys is AXe's; with no helper running this test fails.
    func testLayoutCExtraKeysAndZoomPairShowOnTheTrackpad() throws {
        try FoldHelper.ask("ping")
        try unfoldWithTheFoldAcross()
        connect()
        showLayoutC()
        try requireAXePointsMatchTheTests()
        let extra = element("deck-extra"), undo = element("extra-undo")
        let pad = element("trackpad-pad")
        XCTAssertTrue(extra.isEnabled, "Extra keys is drawn off")
        XCTAssertFalse(extra.isSelected, "Extra keys reports on at launch")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) shows at launch")
        }

        mac.clear()
        extra.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "Extra keys did not show its keys")
        XCTAssertTrue(extra.isSelected, "Extra keys does not report on while its keys show")
        try keepScreenshot("layout-c-extra-keys")
        try checkLayoutCExtraKeys()
        XCTAssertTrue(inputMessages.isEmpty, "opening Extra keys sent \(inputMessages)")

        // Each of the six sends its own shortcut, down and up, and nothing reaches the trackpad
        // under it: Undo ⌘Z, Redo ⇧⌘Z, Copy ⌘C, Paste ⌘V, volume down 73 and volume up 72.
        for key in ExtraKey.allCases { element(key.identifier).tap() }
        XCTAssertTrue(waitUntil(5) { self.keys.filter { !$0.isDown }.count >= 6 }, "the Mac got \(keys.count) key messages")
        let codes: [UInt16] = [MacKey.z, MacKey.z, MacKey.c, MacKey.v, 73, 72]
        let own: [KeyModifiers] = [.command, [.shift, .command], .command, .command, [], []]
        XCTAssertEqual(keyDowns.map(\.keyCode), codes)
        XCTAssertEqual(keyDowns.map(\.modifiers), own, "an extra key went down with something other than its own modifiers")
        XCTAssertEqual(inputMessages.count, 12, "the taps on the six keys also reached the trackpad: \(inputMessages)")

        // A finger that starts in the trackpad's middle and slides up across the six keys, over
        // Copy, to the trackpad's top: pointer moves only, no shortcut.
        let copy = element("extra-copy").frame
        XCTAssertLessThan(copy.maxY, pad.frame.midY - 20, "the trackpad's middle is not clear of the six keys")
        mac.clear()
        try FoldHelper.swipe(from: CGPoint(x: copy.midX, y: pad.frame.midY), to: CGPoint(x: copy.midX, y: pad.frame.minY + 2))
        XCTAssertTrue(waitUntil(5) { self.trackpadMovesDown < -20 },
                      "a slide up across the six keys moved the pointer \(trackpadMovesDown) points; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(keys.isEmpty, "a slide that started on the trackpad pressed an extra key on its way: \(keys)")
        XCTAssertTrue(onlyPointerMoves, "a slide across the six keys sent more than pointer moves: \(inputMessages)")
        XCTAssertTrue(undo.exists, "a slide on the trackpad hid the extra keys")

        // A second tap hides them; their place is the empty desktop space again, where a tap
        // is a trackpad tap.
        extra.tap()
        XCTAssertTrue(waitUntilGone(undo, 5), "a second tap on Extra keys did not hide its keys")
        XCTAssertFalse(extra.isSelected, "Extra keys still reports on")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) stayed")
        }
        mac.clear()
        // 21 pt down: the middle of the 26-pt space that starts 8 pt below the trackpad's top.
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0)).withOffset(CGVector(dx: 0, dy: 21)).tap()
        XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 }, "a tap in the desktop space did not click after the extra keys closed")
        XCTAssertTrue(keys.isEmpty, "a tap where Copy was still sent \(keys)")

        // The Zoom pair.
        let zoom = element("deck-zoom"), zoomOut = element("deck-zoom-out"), zoomIn = element("deck-zoom-in")
        XCTAssertTrue(zoom.isEnabled, "Zoom is drawn off")
        XCTAssertFalse(zoom.isSelected, "Zoom reports on at launch")
        XCTAssertFalse(zoomIn.exists, "the Zoom pair shows at launch")
        mac.clear()
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair")
        XCTAssertTrue(zoomOut.exists, "no zoom out")
        XCTAssertTrue(zoom.isSelected, "Zoom does not report on while its pair is open")
        XCTAssertEqual(zoomOut.label, "Zoom out")
        XCTAssertEqual(zoomIn.label, "Zoom in")
        XCTAssertFalse(zoomOut.isEnabled, "zoom out is not drawn off at 1x")
        XCTAssertTrue(zoomIn.isEnabled, "zoom in is drawn off at 1x")
        try keepScreenshot("layout-c-zoom-pair")
        try checkLayoutCZoomPair(keysHidden: false)

        // A tap on zoom in steps the picture in, and zoom out is no longer off; a tap on zoom
        // out steps it back to 1x, and zoom out is off again. The pair stays, and neither the
        // Mac nor the trackpad under it gets anything.
        zoomIn.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { zoomOut.isEnabled }, "zoom out stayed off after a tap on zoom in")
        zoomOut.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { !zoomOut.isEnabled }, "zoom out is not off after a tap on it took the picture back to 1x")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(zoomIn.exists, "a tap on zoom in closed the pair")
        XCTAssertTrue(zoom.isSelected, "Zoom stopped reporting on after a tap on its pair")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on the Zoom pair sent \(inputMessages)")

        // One finger sliding on the trackpad's middle closes the pair and still moves the pointer.
        mac.clear()
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.6))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.6)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a touch on the trackpad did not close the pair")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on")
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the touch that closed the pair moved the pointer \(trackpadMoves) points")

        // A second tap on Zoom closes it.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair a second time")
        zoom.tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a second tap on Zoom did not close the pair")

        // Hiding the keys closes it. Opened again, it is left of the magnifier's new place on
        // the big trackpad.
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5))
        element("deck-keyboard").tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard icon did not show the big trackpad")
        XCTAssertFalse(zoomIn.exists, "hiding the keys left the pair open")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on with the keys hidden")
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair with the keys hidden")
        try checkLayoutCZoomPair(keysHidden: true)
        element("deck-keyboard").tap()
        XCTAssertTrue(element("key-h").waitForExistence(timeout: 5), "the Keyboard icon did not bring the keys back")
        XCTAssertFalse(zoomIn.exists, "showing the keys left the pair open")
    }

    /// E01-REQ-08, -35 in layout C. The ten icons carry the same identifiers and VoiceOver
    /// labels as in A, and each one's element is its 44 × 44 touch area. tab goes down with a
    /// latched ⌘ and uses the latch up; esc goes down at the touch and repeats while held; Emoji
    /// sends control-command-space when the finger lifts.
    func testLayoutCIconsCarryTheSameNamesAndEscTabEmojiWork() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen, the posture this test measures; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        showLayoutC()
        let a = element("key-a")
        XCTAssertTrue(a.waitForExistence(timeout: 5), "layout C shows no keys")

        // Labels and identifiers of EXPERIENCE.md, Accessibility Floor.
        for button in DeckButton.allCases {
            let found = element(button.identifier)
            XCTAssertTrue(found.exists, "no \(button.identifier)")
            XCTAssertEqual(found.label, button.label(), button.identifier)
            XCTAssertFalse(found.isSelected, "\(button.identifier) reports on")
            XCTAssertEqual(found.isEnabled, button.behaviour != .off, "\(button.identifier) drawn on or off wrongly")
            XCTAssertEqual(found.frame.width, 44, accuracy: 1, "\(button.identifier)'s element is not its touch area")
            XCTAssertEqual(found.frame.height, 44, accuracy: 1, "\(button.identifier)'s element is not its touch area")
        }

        mac.clear()
        element("key-⌘").tap()
        element("key-⇥").tap()
        a.tap()
        XCTAssertTrue(waitUntil(5) { self.keyDowns.count >= 2 }, "the Mac got \(keyDowns.count) key presses")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.tab, MacKey.a])
        XCTAssertEqual(keyDowns[0].modifiers, .command, "tab did not go down with ⌘ alone")
        XCTAssertEqual(keyDowns[1].modifiers, [], "⌘ was still latched after tab")
        XCTAssertTrue(keys.contains { $0.keyCode == MacKey.tab && !$0.isDown }, "tab never came up")

        // Held for a second: one press, then repeats from 0.45 s on at 25 a second (about 14).
        mac.clear()
        element("key-esc").press(forDuration: 1.0)
        XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.escape && !$0.isDown } }, "esc never came up")
        let escapes = keys.filter { $0.keyCode == MacKey.escape && $0.isDown }
        XCTAssertEqual(escapes.first?.isRepeat, false, "the first esc was marked as a repeat")
        let repeats = escapes.dropFirst()
        XCTAssertTrue(repeats.allSatisfy(\.isRepeat), "a later esc was not marked as a repeat")
        XCTAssertTrue((5...30).contains(repeats.count), "esc repeated \(repeats.count) times in a second; about 14 expected")
        XCTAssertTrue(inputMessages.allSatisfy {
            if case .key = $0 { return true }
            return false
        }, "a held esc also reached the trackpad under it: \(inputMessages)")
        mac.clear()
        element("key-esc").tap()
        XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "a tap on esc sent \(keys.count) messages")
        XCTAssertEqual(keys.map(\.keyCode), [MacKey.escape, MacKey.escape])
        XCTAssertEqual(keys.filter(\.isRepeat).count, 0, "a short tap on esc repeated")

        // Emoji: space with control and command only, when the finger lifts, and no click from
        // the trackpad under the icon.
        mac.clear()
        let emoji = element("deck-emoji")
        if DeckButton.emojiIsWired {
            emoji.tap()
            XCTAssertTrue(waitUntil(5) { self.keys.count >= 2 }, "Emoji sent \(keys.count) messages")
            XCTAssertEqual(keys.map(\.keyCode), [MacKey.space, MacKey.space])
            XCTAssertEqual(keys.map(\.isDown), [true, false])
            XCTAssertEqual(keys.map(\.modifiers), [[.control, .command], [.control, .command]])
            XCTAssertEqual(inputMessages.count, 2, "the tap on Emoji also reached the trackpad: \(inputMessages)")
        } else {
            // The fallback: the Mac's picker did not open from the phone, so Emoji ships off.
            emoji.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            XCTAssertTrue(inputMessages.isEmpty, "Emoji is off but sent \(inputMessages)")
        }

        // Sliding off Keyboard, Emoji or More before lifting does nothing. The finger slides
        // onto the keyboard, and neither a key nor the trackpad gets it.
        mac.clear()
        let away = element("key-g").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        for identifier in ["deck-keyboard", "deck-emoji", "deck-more"] {
            element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.2, thenDragTo: away, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "sliding off an icon sent \(inputMessages)")
        XCTAssertTrue(a.exists, "sliding off the Keyboard icon hid the keys")
        XCTAssertFalse(panelTitle.exists, "sliding off the More icon opened the panel")
        XCTAssertFalse(element("deck-keyboard").isSelected)
        XCTAssertFalse(deckMore.isSelected)
    }

    // MARK: - Desktop strip

    /// E02-REQ-01, -02, -06, -07, -08, -09, -10, -18, -19. Until the Mac reports its desktops
    /// the room between tab and Emoji is empty. For four desktops with the second current the
    /// row shows `desktop-1` to `desktop-4` left to right in a tray in that room: three grey
    /// tiles at full strength, each a button with no number, and a pill with a system-blue
    /// tile and "Desktop 2". Nothing else moves. The strip follows each list the Mac sends:
    /// five desktops, the current one at another place, four again, another current, none
    /// current, and one alone.
    ///
    /// The colours are read from a picture AXe takes; with no helper running this test fails.
    func testTheDesktopStripShowsTheMacsDesktopsInLayoutAsRow() throws {
        try showTheDeckUprightForTheStrip()
        let screen = app.windows.firstMatch.frame.size
        let slot = desktopSlotOnScreen()
        XCTAssertEqual(slot.width, 217, accuracy: 1, "the desktop space is not the design's 217 pt")

        // Before the Mac reports its desktops: nothing in the space.
        var shown = try XCTUnwrap(stripOnScreen(), "the screen could not be read, so the desktop space is not known to be empty")
        XCTAssertNil(shown.tray, "a tray shows before the Mac reported its desktops")
        XCTAssertTrue(shown.desktops.isEmpty, "tiles show before the Mac reported its desktops: \(shown.desktops)")
        let buttonsBefore = columnFrames()
        let keyBefore = element("key-q").frame, padBefore = element("trackpad-pad").frame

        // Four desktops, the second current.
        mac.clear()
        let four = DesktopList(ids: [11, 12, 13, 14], current: 12)
        shown = showDesktops(four)
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2, current", "Desktop 3", "Desktop 4"])
        XCTAssertFalse(element("desktop-5").exists, "a fifth tile for four desktops")
        var tray = try XCTUnwrap(shown.tray, "no tray (\(DesktopStrip.trayIdentifier)) around the tiles")
        let words2 = pillWordsWidth(2, size: DesktopStrip.labelSizeInRow)
        let expected = try XCTUnwrap(DesktopStrip.frames(list: four, room: slot, labelWidth: words2))
        assertFrame(tray, expected.tray, "the tray")
        XCTAssertEqual(tray.height, 32, accuracy: 1, "the tray's height")
        XCTAssertEqual(tray.midX, slot.midX, accuracy: 1, "the tray is not centred in the desktop space")
        XCTAssertEqual(tray.midY, slot.midY, accuracy: 1, "the tray is not centred in the row's height")
        XCTAssertTrue(slot.insetBy(dx: -1, dy: -1).contains(tray), "the tray \(tray) is not inside the desktop space \(slot)")
        for (desktop, place) in zip(shown.desktops, expected.items) {
            assertFrame(desktop.frame, place.offsetBy(dx: tray.minX, dy: tray.minY), "desktop-\(desktop.number)", within: 1.5)
            XCTAssertTrue(slot.insetBy(dx: -1, dy: -1).contains(desktop.frame), "desktop-\(desktop.number) is outside the desktop space")
        }
        // Left to right, 6 pt apart, the first 6 pt inside the tray.
        XCTAssertEqual(shown.desktops[0].frame.minX - tray.minX, 6, accuracy: 1, "the first tile's place in the tray")
        for (left, right) in zip(shown.desktops, shown.desktops.dropFirst()) {
            XCTAssertEqual(right.frame.minX - left.frame.maxX, 6, accuracy: 1,
                           "desktop-\(right.number) is not 6 pt right of desktop-\(left.number)")
        }
        // A grey tile is 26 × 18 and a button that is not off; the pill is 26 tall and as wide
        // as its tile and words.
        let pill = shown.desktops[1].frame
        for desktop in shown.desktops where desktop.number != 2 {
            assertFrame(CGRect(origin: .zero, size: desktop.frame.size), CGRect(x: 0, y: 0, width: 26, height: 18),
                        "the size of desktop-\(desktop.number)")
            XCTAssertTrue(desktop.isEnabled, "desktop-\(desktop.number) is drawn off")
        }
        XCTAssertEqual(pill.height, 26, accuracy: 1, "the pill's height")
        XCTAssertEqual(pill.width, 4 + 26 + 6 + words2 + 9, accuracy: 1.5, "the pill is not as wide as its tile and the words \"Desktop 2\"")

        // Colours, from AXe's picture. The current desktop's tile reads system blue under one
        // quarter turn of the picture; the other readings use that turn.
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let picture = try FoldHelper.screenshot("desktop-strip-four")
        let blueTile = CGRect(x: pill.minX + 4, y: pill.midY - 9, width: 26, height: 18)
        let turn = try turnOfPicture(picture, whereBlueIs: blueTile, screen: screen)
        try checkGreyTiles(shown.desktops.filter { $0.number != 2 }.map(\.frame), inPicture: picture, screen: screen, turn: turn)
        // The pill: white at 20 % over the tray, and white words where "Desktop 2" belongs.
        let read = try Picture(path: picture)
        let trayGrey = Self.deckGrey + Double(DesktopStrip.trayStrength) * (255 - Self.deckGrey)
        let pillGrey = trayGrey + Double(DesktopStrip.pillStrength) * (255 - trayGrey)
        let pillEnd = try XCTUnwrap(colour(in: read, at: CGPoint(x: pill.maxX - 4.5, y: pill.midY), screen: screen, turn: turn))
        XCTAssertEqual(pillEnd, pillGrey, accuracy: 14, "the pill does not read white at 20 % over the tray")
        let words = CGRect(x: blueTile.maxX + 6, y: pill.minY + 4, width: words2, height: pill.height - 8)
        let whitest = pixels(of: read, in: words, screen: screen, turn: turn)
            .map { min($0.colour.red, $0.colour.green, $0.colour.blue) }.max() ?? 0
        XCTAssertGreaterThanOrEqual(whitest, 200, "no white words in the pill: the whitest pixel where \"Desktop 2\" belongs reads \(whitest)")

        // Nothing else moved when the list arrived.
        for (button, was) in buttonsBefore {
            assertFrame(element(button.identifier).frame, was, "\(button.identifier), after the desktops arrived", within: 0.5)
        }
        assertFrame(element("key-q").frame, keyBefore, "key q, after the desktops arrived", within: 0.5)
        assertFrame(element("trackpad-pad").frame, padBefore, "the trackpad, after the desktops arrived", within: 0.5)

        // A tap on a grey tile asks the Mac for that desktop, and a tap on the pill for nothing
        // (`testTappingATileAsksTheMacForThatDesktop` has the whole of it). Neither sends a
        // key, a click or a move, and neither changes what the strip shows: this Mac did not
        // switch.
        element("desktop-3").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        element("desktop-2").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { !self.desktopRequests.isEmpty }, "a tap on desktop-3 asked the Mac for nothing")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13)], "the taps on desktop-3 and then on the pill")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on the strip sent \(inputMessages)")
        XCTAssertEqual(stripOnScreen()?.desktops.map(\.label), ["Desktop 1", "Desktop 2, current", "Desktop 3", "Desktop 4"])

        // E02-REQ-02: five desktops; the current one moved to the third place; four; another current.
        shown = showDesktops(DesktopList(ids: [11, 12, 13, 14, 15], current: 12))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2, current", "Desktop 3", "Desktop 4", "Desktop 5"])
        shown = showDesktops(DesktopList(ids: [11, 13, 12, 14, 15], current: 12))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3, current", "Desktop 4", "Desktop 5"])
        XCTAssertGreaterThan(shown.desktops[2].frame.width, 60, "the pill did not move to the third place")
        XCTAssertEqual(shown.desktops[1].frame.width, 26, accuracy: 1, "the second place is still a pill")
        shown = showDesktops(DesktopList(ids: [11, 13, 12, 14], current: 12))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3, current", "Desktop 4"])
        shown = showDesktops(DesktopList(ids: [11, 13, 12, 14], current: 14))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3", "Desktop 4, current"])
        XCTAssertGreaterThan(shown.desktops[3].frame.width, 60, "the pill did not move to the fourth place")

        // E02-REQ-09: no current desktop, as while an app in full screen is in front. Every
        // tile is 26 pt wide and grey, and nothing in the tray reads blue.
        shown = showDesktops(DesktopList(ids: [11, 13, 12, 14]))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3", "Desktop 4"])
        tray = try XCTUnwrap(shown.tray, "no tray with no current desktop")
        for desktop in shown.desktops {
            XCTAssertEqual(desktop.frame.width, 26, accuracy: 1, "desktop-\(desktop.number) with no current desktop")
            XCTAssertTrue(desktop.isEnabled, "desktop-\(desktop.number) is drawn off")
        }
        // 6 pt, four tiles of 26 pt with 6 pt between them, 6 pt.
        XCTAssertEqual(tray.width, 134, accuracy: 1, "the tray around four grey tiles")
        XCTAssertEqual(tray.midX, slot.midX, accuracy: 1, "the tray is not centred in the desktop space")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let greyPicture = try FoldHelper.screenshot("desktop-strip-none-current")
        try checkGreyTiles(shown.desktops.map(\.frame), inPicture: greyPicture, screen: screen, turn: turn)
        XCTAssertEqual(try bluePixels(inPicture: greyPicture, in: tray, screen: screen, turn: turn), 0,
                       "something in the tray reads blue with no current desktop")

        // E02-REQ-10: one desktop, and it is current: the pill alone.
        shown = showDesktops(DesktopList(ids: [21], current: 21))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1, current"])
        XCTAssertFalse(element("desktop-2").exists, "a second tile for one desktop")
        tray = try XCTUnwrap(shown.tray, "no tray around one desktop")
        let alone = shown.desktops[0].frame
        let words1 = pillWordsWidth(1, size: DesktopStrip.labelSizeInRow)
        XCTAssertEqual(alone.width, 4 + 26 + 6 + words1 + 9, accuracy: 1.5, "desktop-1 is not a pill around \"Desktop 1\"")
        XCTAssertEqual(alone.height, 26, accuracy: 1, "the pill's height")
        XCTAssertEqual(tray.width, alone.width + 12, accuracy: 1, "the tray around the pill alone")
        XCTAssertEqual(tray.midX, slot.midX, accuracy: 1, "the tray is not centred in the desktop space")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let alonePicture = try FoldHelper.screenshot("desktop-strip-one")
        _ = try turnOfPicture(alonePicture, whereBlueIs: CGRect(x: alone.minX + 4, y: alone.midY - 9, width: 26, height: 18), screen: screen)

        XCTAssertTrue(inputMessages.isEmpty, "showing the Mac's desktops sent it \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")

        // A new session starts with the desktop space empty again: the last session's list is
        // gone, and nothing shows until the Mac of the new session reports its desktops.
        openControls()
        app.buttons["Disconnect"].tap()
        XCTAssertTrue(macList.waitForExistence(timeout: 5), "Disconnect did not return to the list of Macs")
        XCTAssertTrue(waitUntil(5) { self.mac.sessionClosed }, "the Mac never saw the session end")
        mac.clear()
        connect()
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck in the second session")
        XCTAssertFalse(mac.screens.isEmpty, "the phone sent the stand-in Mac no hello for the second session")
        // Time for a list kept from the first session to be drawn, if one were kept.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(element("key-q").exists, "the deck's keys do not show in the second session")
        let fresh = try XCTUnwrap(stripOnScreen(), "the screen could not be read, so the desktop space is not known to be empty")
        XCTAssertNil(fresh.tray, "a tray shows in a new session before its Mac reported its desktops")
        XCTAssertTrue(fresh.desktops.isEmpty, "tiles show in a new session before its Mac reported its desktops: \(fresh.desktops)")
        shown = showDesktops(DesktopList(ids: [31, 32, 33], current: 33))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3, current"])
        tray = try XCTUnwrap(shown.tray, "no tray in the second session")
        XCTAssertTrue(desktopSlotOnScreen().insetBy(dx: -1, dy: -1).contains(tray), "the second session's tray is not in the desktop space")
        XCTAssertFalse(mac.sessionClosed, "the second session ended")
    }

    /// E02-REQ-11, -12, -13. Sixteen desktops do not fit layout A's row: the tray takes the
    /// whole room and the tiles scroll. With the fourteenth current, and then the third, the
    /// strip scrolls by itself so the pill lies inside the tray, clear of the faded edge. An
    /// edge past which tiles are hidden fades: a tile's pixel near that edge is darker than the
    /// same pixel of a tile in the middle. A finger that starts on the strip and slides
    /// sideways scrolls it and sends the Mac nothing, and the strip then stays where the
    /// finger left it.
    ///
    /// The slide is AXe's and the fade is read from AXe's picture; with no helper running this
    /// test fails.
    func testTheDesktopStripScrollsFadesAndKeepsTheCurrentDesktopInView() throws {
        try showTheDeckUprightForTheStrip()
        try requireAXePointsMatchTheTests()
        let screen = app.windows.firstMatch.frame.size
        let slot = desktopSlotOnScreen()
        let ids = (1...16).map { UInt64(100 + $0) }

        // Sixteen desktops, the fourteenth current.
        let fourteenth = DesktopList(ids: ids, current: 114)
        var shown = showDesktops(fourteenth)
        XCTAssertEqual(shown.desktops.count, 16)
        XCTAssertEqual(shown.desktops[13].label, "Desktop 14, current")
        let tray = try XCTUnwrap(shown.tray, "no tray around sixteen desktops")
        assertFrame(tray, CGRect(x: slot.minX, y: slot.midY - 16, width: slot.width, height: 32), "the tray, with more tiles than fit")
        XCTAssertGreaterThan(shown.desktops[15].frame.maxX - shown.desktops[0].frame.minX, tray.width,
                             "sixteen desktops are not wider than the tray")
        XCTAssertLessThan(shown.desktops[0].frame.maxX, tray.minX, "desktop-1 is not hidden past the tray's left edge")

        // E02-REQ-12: the pill inside the tray, clear of both fades, where the scroll rule puts it.
        let frames14 = try XCTUnwrap(DesktopStrip.frames(list: fourteenth, room: slot,
                                                         labelWidth: pillWordsWidth(14, size: DesktopStrip.labelSizeInRow)))
        let offset14 = DesktopStrip.offset(showing: frames14.items[13], from: 0, viewport: frames14.tray.width, content: frames14.contentWidth)
        let pill14 = shown.desktops[13].frame
        XCTAssertTrue(tray.insetBy(dx: -0.5, dy: -0.5).contains(pill14), "desktop-14 at \(pill14) is not inside the strip \(tray)")
        XCTAssertGreaterThanOrEqual(pill14.minX, tray.minX + 26 - 1.5, "the current desktop is in the left edge's fade")
        XCTAssertLessThanOrEqual(pill14.maxX, tray.maxX - 26 + 1.5, "the current desktop is in the right edge's fade")
        XCTAssertEqual(pill14.minX, tray.minX + frames14.items[13].minX - offset14, accuracy: 1.5,
                       "the strip is not scrolled to where the rule puts the fourteenth desktop")

        // E02-REQ-11: tiles are hidden past both edges here, so both fade.
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let picture = try FoldHelper.screenshot("desktop-strip-sixteen")
        let turn = try turnOfPicture(picture, whereBlueIs: CGRect(x: pill14.minX + 4, y: pill14.midY - 9, width: 26, height: 18), screen: screen)
        XCTAssertGreaterThan(shown.desktops[15].frame.maxX, tray.maxX, "desktop-16 is not hidden past the tray's right edge")
        for leftEdge in [true, false] {
            try checkAnEdgeFades(leftEdge: leftEdge, inPicture: picture, tray: tray, desktops: shown.desktops, screen: screen, turn: turn)
        }

        // E02-REQ-12: the third becomes current, and the strip scrolls back to it.
        let third = DesktopList(ids: ids, current: 103)
        shown = showDesktops(third)
        XCTAssertEqual(shown.desktops[2].label, "Desktop 3, current")
        XCTAssertEqual(shown.desktops[13].label, "Desktop 14")
        let frames3 = try XCTUnwrap(DesktopStrip.frames(list: third, room: slot,
                                                        labelWidth: pillWordsWidth(3, size: DesktopStrip.labelSizeInRow)))
        let offset3 = DesktopStrip.offset(showing: frames3.items[2], from: offset14, viewport: frames3.tray.width, content: frames3.contentWidth)
        let pill3 = shown.desktops[2].frame
        XCTAssertTrue(tray.insetBy(dx: -0.5, dy: -0.5).contains(pill3), "desktop-3 at \(pill3) is not inside the strip \(tray)")
        XCTAssertGreaterThanOrEqual(pill3.minX, tray.minX + 26 - 1.5, "the current desktop is in the left edge's fade")
        XCTAssertLessThanOrEqual(pill3.maxX, tray.maxX - 26 + 1.5, "the current desktop is in the right edge's fade")
        XCTAssertEqual(pill3.minX, tray.minX + frames3.items[2].minX - offset3, accuracy: 1.5,
                       "the strip is not scrolled to where the rule puts the third desktop")
        XCTAssertEqual(shown.desktops[13].frame.width, 26, accuracy: 1, "desktop-14 is still a pill")
        XCTAssertGreaterThan(shown.desktops[13].frame.minX, tray.maxX, "desktop-14 is not hidden past the tray's right edge")

        // E02-REQ-11, -13: a finger that starts on the strip slides 140 pt left. Other tiles
        // lie inside the tray afterwards, and the Mac gets no pointer, scroll, click or key.
        let insideBefore = desktopsInside(tray, of: shown)
        let firstBefore = shown.desktops[0].frame.minX
        mac.clear()
        try FoldHelper.swipe(from: CGPoint(x: tray.midX + 70, y: tray.midY), to: CGPoint(x: tray.midX - 70, y: tray.midY))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        shown = settledStrip()
        let slid = firstBefore - shown.desktops[0].frame.minX
        XCTAssertGreaterThanOrEqual(slid, 40, "a 140-pt slide on the strip moved its tiles \(slid) pt")
        XCTAssertNotEqual(desktopsInside(tray, of: shown), insideBefore, "the same tiles lie inside the strip after the slide")
        XCTAssertTrue(inputMessages.isEmpty, "a slide that started on the strip sent the Mac \(inputMessages)")
        XCTAssertEqual(shown.desktops[2].label, "Desktop 3, current", "the slide changed the current desktop")

        // A new list with the same desktop current leaves the strip where the finger left it.
        let firstAfterSlide = shown.desktops[0].frame.minX
        shown = showDesktops(DesktopList(ids: ids + [117], current: 103))
        XCTAssertEqual(shown.desktops.count, 17)
        XCTAssertEqual(shown.desktops[0].frame.minX, firstAfterSlide, accuracy: 1,
                       "a list that kept the current desktop moved the strip from where the finger left it")

        // A shorter list to the scrolled strip: the first four desktops, the third still
        // current, fit the tray, so the strip comes back and every tile lies inside it.
        XCTAssertLessThan(shown.desktops[0].frame.minX, tray.minX, "the strip is not scrolled, so the shorter list shows nothing")
        shown = showDesktops(DesktopList(ids: Array(ids.prefix(4)), current: 103))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3, current", "Desktop 4"])
        let shortTray = try XCTUnwrap(shown.tray, "no tray around four desktops")
        XCTAssertLessThanOrEqual(shortTray.width, tray.width, "four desktops do not fit the desktop space")
        for desktop in shown.desktops {
            XCTAssertTrue(shortTray.insetBy(dx: -1, dy: -1).contains(desktop.frame),
                          "after a shorter list desktop-\(desktop.number) at \(desktop.frame) is not inside the tray \(shortTray)")
        }
        XCTAssertEqual(shown.desktops[0].frame.minX - shortTray.minX, 6, accuracy: 1, "the first tile's place in the tray after a shorter list")
        XCTAssertTrue(inputMessages.isEmpty, "the strip sent the Mac \(inputMessages)")
    }

    /// E02-REQ-06, -13. While the six extra keys have the row's room, the tiles lie at the top
    /// of the trackpad, 8 pt below its top edge and centred, with the words in the larger size.
    /// A finger that starts on them and slides sends the Mac nothing, and a tap on a grey tile
    /// asks the Mac for that desktop and is no click (E02-REQ-15). A finger that starts on the
    /// trackpad below or beside them still moves the pointer, also when it slides over them,
    /// and a tap beside them is still a click. With the extra keys closed the tiles are back in
    /// the row.
    ///
    /// The touches are AXe's; with no helper running this test fails.
    func testWithExtraKeysOpenTheDesktopStripIsAtTheTopOfTheTrackpad() throws {
        try showTheDeckUprightForTheStrip()
        try requireAXePointsMatchTheTests()
        let four = DesktopList(ids: [11, 12, 13, 14], current: 12)
        let labels = ["Desktop 1", "Desktop 2, current", "Desktop 3", "Desktop 4"]
        var shown = showDesktops(four)
        let slot = desktopSlotOnScreen()
        XCTAssertTrue(slot.insetBy(dx: -1, dy: -1).contains(try XCTUnwrap(shown.tray, "no tray in the row")),
                      "with the extra keys closed the tray is not in the row")

        openExtraKeys()
        let pad = element("trackpad-pad").frame
        XCTAssertTrue(waitUntil(5) { (self.stripOnScreen()?.tray?.minY ?? 0) >= pad.minY - 1 },
                      "the tiles did not move to the trackpad when the extra keys opened")
        shown = settledStrip()
        XCTAssertEqual(shown.desktops.map(\.label), labels)
        let tray = try XCTUnwrap(shown.tray, "no tray on the trackpad")
        XCTAssertEqual(tray.minY, pad.minY + 8, accuracy: 1, "the tray is not 8 pt below the trackpad's top edge")
        XCTAssertEqual(tray.height, 32, accuracy: 1, "the tray's height")
        XCTAssertEqual(tray.midX, pad.midX, accuracy: 1, "the tray is not centred on the trackpad")
        // Where `DesktopStrip.frames` puts it in the room `DeckLayoutA.frames` gives.
        let deck = deckOnScreen()
        let room = DeckLayoutA.frames(deck: deck.size, keyboardHidden: false, extraKeysOpen: true).desktops
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        XCTAssertEqual(room.width, pad.width - 16, accuracy: 1, "the desktops' room on the trackpad")
        let words = pillWordsWidth(2, size: DesktopStrip.labelSizeOnTrackpad)
        let expected = try XCTUnwrap(DesktopStrip.frames(list: four, room: room, labelWidth: words))
        assertFrame(tray, expected.tray, "the tray on the trackpad")
        for (desktop, place) in zip(shown.desktops, expected.items) {
            assertFrame(desktop.frame, place.offsetBy(dx: tray.minX, dy: tray.minY), "desktop-\(desktop.number) on the trackpad", within: 1.5)
            XCTAssertTrue(tray.insetBy(dx: -1, dy: -1).contains(desktop.frame), "desktop-\(desktop.number) is outside the tray")
        }
        XCTAssertEqual(shown.desktops[1].frame.width, 4 + 26 + 6 + words + 9, accuracy: 1.5, "the pill around the larger words")
        // The six extra keys have the row, and the buttons around them did not move.
        let undo = element("extra-undo").frame
        XCTAssertTrue(undo.minX >= slot.minX - 1 && undo.maxX <= slot.maxX + 1 && undo.maxY <= pad.minY + 1,
                      "the extra keys are not in the row's desktop space: undo is at \(undo)")
        try keepScreenshot("desktop-strip-on-trackpad")

        // E02-REQ-13: a finger that starts on the strip, on its tray or in the 8 pt above it,
        // and slides: the Mac gets nothing, no desktop request either.
        mac.clear()
        try FoldHelper.swipe(from: CGPoint(x: tray.midX + 50, y: tray.midY), to: CGPoint(x: tray.midX - 50, y: tray.midY))
        try FoldHelper.swipe(from: CGPoint(x: tray.midX - 50, y: pad.minY + 4), to: CGPoint(x: tray.midX + 50, y: pad.minY + 4))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "a slide that started on the strip sent the Mac \(inputMessages)")
        XCTAssertTrue(desktopRequests.isEmpty, "a slide that started on the strip asked the Mac for \(desktopRequests)")
        // E02-REQ-15: a tap on the third tile, here on the trackpad, asks the Mac for the third
        // desktop once and is no click.
        try tapTheThirdTileOnTheTrackpad(shown, "layout A with the extra keys open")

        // E02-REQ-13 on the trackpad, where a slide would otherwise move the pointer: 24
        // desktops do not fit the room, so the tray takes all of it and the tiles scroll. A
        // finger that starts on the tray and slides 140 pt left moves the tiles, and the Mac
        // gets nothing.
        var many = showDesktops(DesktopList(ids: (1...24).map { UInt64(10 + $0) }, current: 12))
        XCTAssertEqual(many.desktops.count, 24)
        let wideTray = try XCTUnwrap(many.tray, "no tray around 24 desktops")
        assertFrame(wideTray, CGRect(x: room.minX, y: room.minY, width: room.width, height: 32), "the tray, with more tiles than fit the trackpad")
        XCTAssertGreaterThan(many.desktops[23].frame.maxX, wideTray.maxX, "24 desktops do not run past the tray's right edge")
        let insideBefore = desktopsInside(wideTray, of: many)
        let firstBefore = many.desktops[0].frame.minX
        mac.clear()
        try FoldHelper.swipe(from: CGPoint(x: wideTray.midX + 70, y: wideTray.midY), to: CGPoint(x: wideTray.midX - 70, y: wideTray.midY))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        many = settledStrip()
        let slid = firstBefore - many.desktops[0].frame.minX
        XCTAssertGreaterThanOrEqual(slid, 40, "a 140-pt slide on the strip on the trackpad moved its tiles \(slid) pt")
        XCTAssertNotEqual(desktopsInside(wideTray, of: many), insideBefore, "the same tiles lie inside the strip after the slide")
        XCTAssertTrue(inputMessages.isEmpty, "a slide that started on the strip on the trackpad sent the Mac \(inputMessages)")
        // The four desktops again, where they were, for the touches beside and below them.
        let again = showDesktops(four)
        XCTAssertEqual(again.desktops.map(\.label), labels)
        assertFrame(try XCTUnwrap(again.tray, "no tray around four desktops"), tray, "the tray, back to four desktops")
        for (now, before) in zip(again.desktops, shown.desktops) {
            assertFrame(now.frame, before.frame, "desktop-\(now.number), back to four desktops", within: 0.5)
        }

        // A finger that starts on the trackpad below the tiles still moves the pointer.
        mac.clear()
        let below = tray.maxY + 40
        XCTAssertLessThan(below, pad.maxY - 20, "no trackpad below the tiles to slide on")
        try FoldHelper.swipe(from: CGPoint(x: pad.midX - 60, y: below), to: CGPoint(x: pad.midX + 60, y: below))
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 20 },
                      "a slide below the tiles moved the pointer \(trackpadMoves) points; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(onlyPointerMoves, "a slide below the tiles sent more than pointer moves: \(inputMessages)")

        // One that starts on the trackpad beside the tray, in the desktops' room, stays a
        // trackpad touch while it slides over the tiles.
        let beside = CGPoint(x: (pad.minX + tray.minX) / 2, y: tray.midY)
        XCTAssertGreaterThan(tray.minX - pad.minX, 60, "no trackpad beside the tray to touch")
        mac.clear()
        try FoldHelper.swipe(from: beside, to: CGPoint(x: tray.midX, y: tray.midY))
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 20 },
                      "a slide from beside the tiles moved the pointer \(trackpadMoves) points; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(onlyPointerMoves, "a slide from beside the tiles sent more than pointer moves: \(inputMessages)")
        // And a tap there is one click.
        mac.clear()
        try FoldHelper.tap(beside)
        XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 }, "a tap beside the tiles did not click; the Mac got \(inputMessages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertEqual(clicks(.down), 1, "the tap beside the tiles sent more than one press")
        XCTAssertTrue(keys.isEmpty, "the tap beside the tiles sent keys: \(keys)")

        // Extra keys closed: the tiles are back in the row.
        element("deck-extra").tap()
        XCTAssertTrue(waitUntilGone(element("extra-undo"), 5), "a second tap on Extra keys did not hide its keys")
        XCTAssertTrue(waitUntil(5) { self.stripOnScreen()?.tray.map { slot.insetBy(dx: -1, dy: -1).contains($0) } ?? false },
                      "the tiles did not go back to the row when the extra keys closed")
        XCTAssertEqual(stripOnScreen()?.desktops.map(\.label), labels)
    }

    /// E02-REQ-06 in layouts B and C, which keep the desktops' room at the top of the trackpad:
    /// the tray lies in that room, 8 pt below the trackpad's top and centred, with every tile
    /// inside it. A tap on the third tile asks the Mac for the third desktop and is no click
    /// (E02-REQ-15), and a tap in the room beside the tray is still one trackpad click. While
    /// the six extra keys show in the room the tiles are gone, and they come back when the keys
    /// close. A list that arrives in layout C is drawn there. Back in layout A, the row made
    /// after the list arrived shows it.
    ///
    /// The taps are AXe's; with no helper running this test fails.
    func testLayoutsBAndCShowTheDesktopStripAtTheTopOfTheTrackpad() throws {
        try showTheDeckUprightForTheStrip()
        try requireAXePointsMatchTheTests()
        let four = DesktopList(ids: [11, 12, 13, 14], current: 12)
        let labels = ["Desktop 1", "Desktop 2, current", "Desktop 3", "Desktop 4"]
        showDesktops(four)
        let words = pillWordsWidth(2, size: DesktopStrip.labelSizeOnTrackpad)

        for layout in [DeckLayoutChoice.b, .c] {
            let name = "layout \(layout.rawValue.uppercased())"
            chooseDeckLayout(layout)
            XCTAssertTrue(waitUntil(5) { layout == .b ? self.deckIsLayoutB && !self.deckIsLayoutC : self.deckIsLayoutC },
                          "the deck did not switch to \(name)")
            XCTAssertTrue(waitUntil(5) { self.stripOnScreen()?.desktops.count == 4 }, "\(name) does not show the Mac's four desktops")
            let shown = settledStrip()
            XCTAssertEqual(shown.desktops.map(\.label), labels, name)
            let tray = try XCTUnwrap(shown.tray, "\(name) shows no tray")

            // The room the layout keeps, read from the deck on screen.
            let pad = element("trackpad-pad").frame
            let deck = layout == .b ? deckBOnScreen(keysHidden: false) : deckCOnScreen(keysHidden: false)
            let frames = layout == .b ? DeckLayoutB.frames(deck: deck.size, keyboardHidden: false)
                : DeckLayoutC.frames(deck: deck.size, keyboardHidden: false)
            let room = try XCTUnwrap(frames.desktops).offsetBy(dx: deck.origin.x, dy: deck.origin.y)
            XCTAssertEqual(tray.minY, pad.minY + 8, accuracy: 1, "\(name): the tray is not 8 pt below the trackpad's top edge")
            XCTAssertEqual(tray.minY, room.minY, accuracy: 1, "\(name): the tray's top is not the room's top")
            XCTAssertEqual(tray.height, 32, accuracy: 1, "\(name): the tray's height")
            XCTAssertEqual(tray.midX, room.midX, accuracy: 1, "\(name): the tray is not centred in the desktops' room")
            XCTAssertGreaterThanOrEqual(tray.minX, room.minX - 1, "\(name): the tray starts left of the desktops' room")
            XCTAssertLessThanOrEqual(tray.maxX, room.maxX + 1, "\(name): the tray ends right of the desktops' room")
            let expected = try XCTUnwrap(DesktopStrip.frames(list: four, room: room, labelWidth: words))
            assertFrame(tray, expected.tray, "\(name): the tray")
            for (desktop, place) in zip(shown.desktops, expected.items) {
                assertFrame(desktop.frame, place.offsetBy(dx: tray.minX, dy: tray.minY), "\(name): desktop-\(desktop.number)", within: 1.5)
                XCTAssertTrue(tray.insetBy(dx: -1, dy: -1).contains(desktop.frame), "\(name): desktop-\(desktop.number) is outside the tray")
            }
            for (left, right) in zip(shown.desktops, shown.desktops.dropFirst()) {
                XCTAssertEqual(right.frame.minX - left.frame.maxX, 6, accuracy: 1,
                               "\(name): desktop-\(right.number) is not 6 pt right of desktop-\(left.number)")
            }

            // A tap on the third tile asks for the third desktop and is no click. A tap in the
            // room beside the tray is one click, and asks for no desktop.
            try tapTheThirdTileOnTheTrackpad(shown, name)
            XCTAssertGreaterThan(tray.minX - room.minX, 40, "\(name): no room beside the tray to tap in")
            try FoldHelper.tap(CGPoint(x: (room.minX + tray.minX) / 2, y: room.midY))
            XCTAssertTrue(waitUntil(5) { self.clicks(.up) >= 1 },
                          "\(name): a tap in the desktops' room beside the tray did not click; the Mac got \(inputMessages)")
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            XCTAssertEqual(clicks(.down), 1, "\(name): the tap beside the tray sent more than one press")
            XCTAssertTrue(keys.isEmpty, "\(name): the tap beside the tray sent keys: \(keys)")
            XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13)], "\(name): the tap beside the tray asked the Mac for a desktop")

            // The six extra keys take the room: the tiles are gone, and back when the keys close.
            element("deck-extra").tap()
            XCTAssertTrue(element("extra-undo").waitForExistence(timeout: 5), "\(name): Extra keys did not show its keys")
            XCTAssertTrue(waitUntil(5) { self.stripOnScreen()?.isEmpty == true }, "\(name): the tiles stayed while the six extra keys show")
            if layout == .b { try checkLayoutBExtraKeys() } else { try checkLayoutCExtraKeys() }
            element("deck-extra").tap()
            XCTAssertTrue(waitUntilGone(element("extra-undo"), 5), "\(name): a second tap on Extra keys did not hide its keys")
            XCTAssertTrue(waitUntil(5) { self.stripOnScreen()?.desktops.count == 4 }, "\(name): the tiles did not come back when the extra keys closed")
            let back = try XCTUnwrap(settledStrip().tray, "\(name): no tray after the extra keys closed")
            assertFrame(back, tray, "\(name): the tray, back after the extra keys closed")
        }

        // A list that arrives while layout C shows is drawn on its trackpad.
        let five = showDesktops(DesktopList(ids: [11, 12, 13, 14, 15], current: 15))
        XCTAssertEqual(five.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3", "Desktop 4", "Desktop 5, current"])
        let pad = element("trackpad-pad").frame
        XCTAssertTrue(pad.insetBy(dx: -1, dy: -1).contains(try XCTUnwrap(five.tray, "no tray for five desktops")),
                      "the tray for five desktops is not on the trackpad")

        // With the keys hidden the trackpad is big and has Click and Right-click under it: the
        // tray is 8 pt below the big trackpad's top, in the room layout C keeps there, and a
        // list that arrives is drawn.
        element("deck-keyboard").tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard icon did not show the big trackpad")
        XCTAssertTrue(waitUntilGone(element("key-h"), 5), "the keys still show")
        let bigPad = element("trackpad-pad").frame
        XCTAssertGreaterThan(bigPad.height, pad.height, "the trackpad did not grow when the keys were hidden")
        let bigDeck = deckCOnScreen(keysHidden: true)
        let bigRoom = try XCTUnwrap(DeckLayoutC.frames(deck: bigDeck.size, keyboardHidden: true).desktops)
            .offsetBy(dx: bigDeck.origin.x, dy: bigDeck.origin.y)
        // First the list the trackpad already had, then one that arrives while the keys are hidden.
        let kept = settledStrip()
        XCTAssertEqual(kept.desktops.map(\.label), five.desktops.map(\.label), "the tiles on the big trackpad")
        let arrived = showDesktops(DesktopList(ids: [11, 12, 13], current: 11))
        XCTAssertEqual(arrived.desktops.map(\.label), ["Desktop 1, current", "Desktop 2", "Desktop 3"])
        for (big, what) in [(kept, "five desktops"), (arrived, "a list that arrived there")] {
            let bigTray = try XCTUnwrap(big.tray, "no tray on the big trackpad for \(what)")
            XCTAssertEqual(bigTray.minY, bigPad.minY + 8, accuracy: 1, "\(what): the tray is not 8 pt below the big trackpad's top edge")
            XCTAssertEqual(bigTray.minY, bigRoom.minY, accuracy: 1, "\(what): the tray's top is not the room's top on the big trackpad")
            XCTAssertEqual(bigTray.height, 32, accuracy: 1, "\(what): the tray's height on the big trackpad")
            XCTAssertEqual(bigTray.midX, bigRoom.midX, accuracy: 1, "\(what): the tray is not centred in the desktops' room on the big trackpad")
            for desktop in big.desktops {
                XCTAssertTrue(bigTray.insetBy(dx: -1, dy: -1).contains(desktop.frame),
                              "\(what): desktop-\(desktop.number) is outside the tray on the big trackpad")
            }
        }
        // The keys back: hiding them is a setting that outlives a restart.
        element("deck-keyboard").tap()
        XCTAssertTrue(element("key-h").waitForExistence(timeout: 5), "the Keyboard icon did not bring the keys back")
        XCTAssertTrue(waitUntil(5) { self.stripOnScreen()?.desktops.count == 3 }, "the tiles did not stay when the keys came back")

        // Back to layout A: its row is made anew while the phone already has the list, as when
        // the Mac's list arrives before the deck shows. The tiles are in the row's space.
        chooseDeckLayout(.a)
        XCTAssertTrue(waitUntil(5) { !self.deckIsLayoutB && !self.deckIsLayoutC }, "the deck did not go back to layout A")
        let slot = desktopSlotOnScreen()
        XCTAssertTrue(waitUntil(5) { self.stripOnScreen()?.tray.map { slot.insetBy(dx: -1, dy: -1).contains($0) } ?? false },
                      "layout A's row, made after the list arrived, does not show the tray in its desktop space")
        XCTAssertEqual(settledStrip().desktops.map(\.label), ["Desktop 1, current", "Desktop 2", "Desktop 3"],
                       "layout A's row, made after the list arrived")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E02-REQ-15, -16, -17, -19. With four desktops (ids 11 to 14) and the second current, a
    /// tap on `desktop-3` sends the Mac one desktop request, for id 13, and nothing else: no
    /// key, pointer, click or scroll. The tap changes nothing on the phone. This Mac ignores
    /// the request and keeps reporting the second desktop, so the strip keeps marking the
    /// second: a switch that fails leaves it telling the truth. A tap on the current
    /// desktop's pill asks for nothing. When the Mac then reports the third desktop current,
    /// the pill is on `desktop-3`, inside the tray, and a tap on another grey tile asks again.
    ///
    /// The stand-in Mac only records the request: that the real Mac goes to the desktop is
    /// untested here. The deck is brought up with AXe; with no helper running this test fails.
    func testTappingATileAsksTheMacForThatDesktop() throws {
        try showTheDeckUprightForTheStrip()
        let four = DesktopList(ids: [11, 12, 13, 14], current: 12)
        let labels = ["Desktop 1", "Desktop 2, current", "Desktop 3", "Desktop 4"]
        func tap(_ number: Int) {
            element(DesktopStrip.identifier(number: number)).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        let before = showDesktops(four)
        XCTAssertEqual(before.desktops.map(\.label), labels)
        // Each grey tile is a button that is not off; the pill is not a button.
        for desktop in before.desktops where desktop.number != 2 {
            XCTAssertTrue(desktop.isEnabled, "desktop-\(desktop.number) is drawn off")
            XCTAssertEqual(element("desktop-\(desktop.number)").elementType, .button, "desktop-\(desktop.number) is not a button")
        }
        XCTAssertNotEqual(element("desktop-2").elementType, .button, "the current desktop's pill is a button")

        // E02-REQ-15, -19: a tap on desktop-3 is one request for id 13, and no other input.
        mac.clear()
        tap(3)
        XCTAssertTrue(waitUntil(5) { !self.desktopRequests.isEmpty },
                      "a tap on desktop-3 sent the Mac no desktop request; it got \(mac.messages)")
        XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13)], "the tap on desktop-3")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on desktop-3 also sent \(inputMessages)")

        // E02-REQ-17: the Mac ignores the request. For a second and a half nothing more is
        // sent and the strip stays exactly as it was: the phone does not move the pill itself.
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13)], "the request was sent again, or another one")
        XCTAssertTrue(inputMessages.isEmpty, "after the tap on desktop-3 the phone sent \(inputMessages)")
        XCTAssertEqual(settledStrip(), before, "the tap changed what the strip shows before the Mac reported anything")
        // The Mac reports the second desktop current again: still the second.
        var shown = showDesktops(four)
        XCTAssertEqual(shown.desktops.map(\.label), labels)
        XCTAssertEqual(element("desktop-2").label, "Desktop 2, current")
        XCTAssertEqual(element("desktop-3").label, "Desktop 3")
        XCTAssertEqual(shown, before, "the strip moved though the Mac reported the same desktops")

        // E02-REQ-16, -19: a tap on the current desktop's pill asks for nothing.
        tap(2)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13)], "a tap on the current desktop's pill sent a desktop request")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on the current desktop's pill sent \(inputMessages)")
        XCTAssertEqual(stripOnScreen()?.desktops.map(\.label), labels)

        // E02-REQ-15: the Mac reports the third desktop current. The pill is on desktop-3 and
        // lies inside the tray.
        shown = showDesktops(DesktopList(ids: [11, 12, 13, 14], current: 13))
        XCTAssertEqual(shown.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3, current", "Desktop 4"])
        XCTAssertEqual(element("desktop-3").label, "Desktop 3, current")
        let tray = try XCTUnwrap(shown.tray, "no tray around the tiles")
        let pill = shown.desktops[2].frame
        XCTAssertGreaterThan(pill.width, 60, "desktop-3 is not a pill")
        XCTAssertTrue(tray.insetBy(dx: -0.5, dy: -0.5).contains(pill), "desktop-3 at \(pill) is not inside the strip \(tray)")
        XCTAssertEqual(shown.desktops[1].frame.width, 26, accuracy: 1, "desktop-2 is still a pill")
        XCTAssertTrue(shown.desktops[1].isEnabled, "desktop-2, grey again, is drawn off")

        // Another grey tile asks again, by its own id; the tile that is now the pill does not.
        tap(1)
        XCTAssertTrue(waitUntil(5) { self.desktopRequests.count >= 2 },
                      "a tap on desktop-1 sent the Mac no desktop request; it got \(mac.messages)")
        tap(3)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13), DesktopRequest(id: 11)],
                       "the taps on desktop-1 and then on the pill at desktop-3")
        XCTAssertTrue(inputMessages.isEmpty, "the taps on the strip sent \(inputMessages)")
        XCTAssertEqual(stripOnScreen()?.desktops.map(\.label), ["Desktop 1", "Desktop 2", "Desktop 3, current", "Desktop 4"])
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - Displays sheet

    // The stand-in Mac only records what the phone asks for and sends what a test tells it
    // to. That the real Mac changes what the phone's screen shows, draws every screen into
    // one picture, takes the sheet's pictures and reports its choice is untested here.

    /// E04-REQ-01, -02, -03, -04, -05, -06, -17, -18, with a Mac that reports no choice. A
    /// tap on the Displays button raises the sheet over the deck and asks the Mac once to
    /// start its pictures; the button reports on. The sheet shows `displays-all`,
    /// `displays-builtin` and `displays-external` left to right, each named for VoiceOver and
    /// none drawn off, and none of them marked. Once the Mac has sent a picture for each of
    /// the three, each choice shows its own picture with its name under it and none has a
    /// blue outline. A tap on All Displays sends the Mac that pick once, leaves the sheet open
    /// and marks nothing, as the Mac reports nothing. A touch on the Mac picture still reaches
    /// the Mac and the sheet stays. Done closes the sheet, and so does a swipe down: each asks
    /// the Mac once to stop its pictures, and neither sends a pick.
    ///
    /// The deck is brought up with AXe and the colours are read from a picture AXe takes;
    /// with no helper running this test fails.
    func testTheDisplaysButtonOpensTheSheetWithItsThreeChoices() throws {
        try showTheDeckUprightForTheStrip()
        let screen = app.windows.firstMatch.frame.size
        let deck = deckOnScreen()
        let displays = element(DeckButton.displays.identifier)
        let stream = element("stream")
        XCTAssertEqual(DisplayChoice.sheetOrder.map(\.identifier), ["displays-all", "displays-builtin", "displays-external"])
        XCTAssertEqual(DisplayChoice.sheetOrder.map(\.title), ["All Displays", "Built-in Display", "External Display"])
        XCTAssertTrue(displays.isEnabled, "the Displays button is drawn off")
        XCTAssertFalse(displays.isSelected, "the Displays button reports on with no sheet")
        XCTAssertFalse(displaysTitle.exists, "the Displays sheet shows before its button was tapped")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(displayPictureRequests.isEmpty, "the phone asked about sheet pictures with no sheet: \(displayPictureRequests)")

        // E04-REQ-01, -03, -17: the sheet opens, the button reports on, and the Mac is asked
        // once to start its pictures.
        mac.clear()
        openTheDisplaysSheet()
        attachScreenshot("Displays sheet")
        XCTAssertTrue(waitUntil(5) { !self.displayPictureRequests.isEmpty },
                      "opening the Displays sheet did not ask the Mac for its pictures; it got \(mac.messages)")
        XCTAssertTrue(displays.isSelected, "the Displays button does not report on with its sheet open")
        XCTAssertTrue(stream.exists, "the picture is gone while the Displays sheet is open")
        XCTAssertLessThanOrEqual(stream.frame.maxY, displaysTitle.frame.minY, "the Displays sheet covers the picture")
        XCTAssertFalse(panelTitle.exists, "the Displays button opened the More panel")

        // E04-REQ-02, -04, -17: three choices in order, none drawn off, none marked, all
        // inside the deck.
        let tiles = checkTheDisplayChoices(outlined: nil, "with no choice reported")
        let order = DisplayChoice.sheetOrder.compactMap { tiles[$0] }
        XCTAssertEqual(order.count, 3, "the sheet does not show all three choices")
        for (left, right) in zip(order, order.dropFirst()) {
            XCTAssertLessThan(left.maxX, right.minX + 1, "the choices are not side by side in order: \(order)")
        }
        let deckArea = CGRect(origin: deck.origin, size: deck.size).insetBy(dx: -1, dy: -1)
        for (choice, tile) in tiles {
            XCTAssertTrue(deckArea.contains(tile), "\(choice.identifier) at \(tile) is not inside the deck \(deckArea)")
        }
        XCTAssertTrue(deckArea.contains(displaysTitle.frame), "the sheet's title is not inside the deck")

        // E04-REQ-02, -03: the Mac sends its three pictures. Each choice shows its own picture
        // at full strength with its name under it, and nothing is outlined.
        sendPlainDisplayPictures()
        try checkTheSheetInAPicture("displays-sheet-none-reported", tiles: tiles, sheetWidth: deck.size.width,
                                    screen: screen, outlined: nil)

        // E04-REQ-02, -05, -18: a tap on All Displays sends the Mac that pick, once, and
        // nothing else. The sheet stays open, and the phone marks nothing by itself.
        app.buttons[DisplayChoice.all.identifier].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { !self.displayPicks.isEmpty },
                      "a tap on All Displays sent the Mac no pick; it got \(mac.messages)")
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(displayPicks, [.all], "the tap on All Displays")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on All Displays reached the deck under the sheet: \(inputMessages)")
        XCTAssertTrue(displaysTitle.exists, "a tap on All Displays closed the sheet")
        checkTheDisplayChoices(outlined: nil, "after a tap on All Displays, with nothing reported by the Mac")

        // A touch on the Mac picture goes to the Mac as always, and the sheet stays.
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { !self.pointers.isEmpty }, "a tap on the picture did not reach the Mac while the sheet was open")
        XCTAssertTrue(displaysTitle.exists, "a tap on the picture closed the Displays sheet")

        // E04-REQ-03, -06: Done closes it, asks the Mac once to stop, and sends no pick.
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(displaysTitle, 5), "Done did not close the Displays sheet")
        XCTAssertTrue(waitUntil(5) { self.displayPictureRequests.count >= 2 },
                      "closing the Displays sheet did not ask the Mac to stop its pictures; it got \(mac.messages)")
        XCTAssertFalse(displays.isSelected, "the Displays button still reports on")
        XCTAssertTrue(element("key-h").exists, "the deck did not come back")
        for choice in DisplayChoice.sheetOrder {
            XCTAssertFalse(app.buttons[choice.identifier].exists, "\(choice.identifier) stayed after the sheet closed")
        }

        // E04-REQ-06: opened again, a swipe down closes it the same way.
        openTheDisplaysSheet()
        XCTAssertTrue(waitUntil(5) { self.displayPictureRequests.count >= 3 }, "opening the sheet again did not ask for its pictures")
        checkTheDisplayChoices(outlined: nil, "opened a second time")
        let title = displaysTitle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        title.press(forDuration: 0.05, thenDragTo: title.withOffset(CGVector(dx: 0, dy: 200)))
        XCTAssertTrue(waitUntilGone(displaysTitle, 5), "a swipe down did not close the Displays sheet")
        XCTAssertTrue(waitUntil(5) { self.displayPictureRequests.count >= 4 },
                      "the swipe down closed the sheet, but the Mac was not asked to stop its pictures")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(displayPictureRequests, [true, false, true, false], "one request for each opening and each closing")
        XCTAssertEqual(displayPicks, [.all], "opening and closing the sheet sent the Mac a pick, or the one tap on All Displays is gone")
        XCTAssertFalse(displays.isSelected, "the Displays button still reports on after the swipe down")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E04-REQ-04, -05, -14, -16, -17, -18, with a Mac that reports Built-in Display when the
    /// phone connects. The sheet opens with Built-in Display outlined in system blue and
    /// reported selected. When the Mac reports External Display the outline is on External
    /// Display within two seconds. A tap on Built-in Display sends the Mac that pick once,
    /// leaves the sheet open and moves nothing: the Mac reports External Display again, as
    /// it does when a pick was not applied, and External Display stays outlined. A tap on
    /// External Display sends that pick once. When the Mac then reports Built-in Display the
    /// outline goes there. A tap on All Displays sends that pick once; the Mac reports
    /// Built-in Display again, as it does when it could not draw every screen, and Built-in
    /// Display stays outlined. When the Mac reports All Displays, All Displays is outlined
    /// within two seconds, named "All Displays" and reported selected.
    ///
    /// The deck is brought up with AXe and the colours are read from a picture AXe takes;
    /// with no helper running this test fails.
    func testTheDisplaysSheetAsksTheMacAndOutlinesOnlyWhatItReports() throws {
        mac.reportsDisplayChoice = .builtIn
        try showTheDeckUprightForTheStrip()
        let screen = app.windows.firstMatch.frame.size
        let deck = deckOnScreen()

        // E04-REQ-14: reported before the sheet opened, Built-in Display is outlined on opening.
        mac.clear()
        openTheDisplaysSheet()
        let tiles = checkTheDisplayChoices(outlined: .builtIn, "on opening, with Built-in Display reported at the connection")
        sendPlainDisplayPictures()
        try checkTheSheetInAPicture("displays-sheet-built-in", tiles: tiles, sheetWidth: deck.size.width,
                                    screen: screen, outlined: .builtIn)

        // E04-REQ-04, -14, -17: the Mac reports External Display; the outline is there within 2 s.
        let external = app.buttons[DisplayChoice.external.identifier], builtIn = app.buttons[DisplayChoice.builtIn.identifier]
        mac.send(.displayChoice(DisplayChoiceReport(choice: .external)))
        XCTAssertTrue(waitUntil(2) { external.isSelected }, "External Display was not marked within 2 s of the Mac reporting it")
        checkTheDisplayChoices(outlined: .external, "after the Mac reported External Display")
        try checkTheSheetInAPicture("displays-sheet-external", tiles: tiles, sheetWidth: deck.size.width,
                                    screen: screen, outlined: .external)
        XCTAssertTrue(displayPicks.isEmpty, "the phone sent a pick nobody made: \(displayPicks)")

        // E04-REQ-05: a tap on Built-in Display is one pick, no other input, and the sheet
        // stays open. The phone marks nothing by itself: External Display stays outlined.
        builtIn.tap()
        XCTAssertTrue(waitUntil(5) { !self.displayPicks.isEmpty },
                      "a tap on Built-in Display sent the Mac no pick; it got \(mac.messages)")
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(displayPicks, [.builtIn], "the tap on Built-in Display")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on Built-in Display also sent \(inputMessages)")
        XCTAssertTrue(displaysTitle.exists, "the tap on Built-in Display closed the sheet")
        checkTheDisplayChoices(outlined: .external, "after a tap on Built-in Display, before the Mac reported anything")

        // E04-REQ-16: the pick was not applied, so the Mac reports External Display again.
        // External Display stays outlined.
        mac.send(.displayChoice(DisplayChoiceReport(choice: .external)))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        checkTheDisplayChoices(outlined: .external, "after the Mac reported External Display again")
        XCTAssertEqual(displayPicks, [.builtIn], "the pick was sent again, or another one")

        // E04-REQ-05, -18: a tap on External Display is one pick for it, and the sheet stays open.
        external.tap()
        XCTAssertTrue(waitUntil(5) { self.displayPicks.count >= 2 },
                      "a tap on External Display sent the Mac no pick; it got \(mac.messages)")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(displayPicks, [.builtIn, .external], "the taps on Built-in Display and then External Display")
        XCTAssertTrue(inputMessages.isEmpty, "the taps on the sheet also sent \(inputMessages)")
        XCTAssertTrue(displaysTitle.exists, "the tap on External Display closed the sheet")

        // The Mac reports Built-in Display: the outline goes there within 2 s.
        mac.send(.displayChoice(DisplayChoiceReport(choice: .builtIn)))
        XCTAssertTrue(waitUntil(2) { builtIn.isSelected }, "Built-in Display was not marked within 2 s of the Mac reporting it")
        checkTheDisplayChoices(outlined: .builtIn, "after the Mac reported Built-in Display")
        try checkTheSheetInAPicture("displays-sheet-built-in-again", tiles: tiles, sheetWidth: deck.size.width,
                                    screen: screen, outlined: .builtIn)

        // E04-REQ-05, -18: a tap on All Displays is one pick for it, no other input, and the
        // sheet stays open. The phone marks nothing by itself: Built-in Display stays outlined.
        let all = app.buttons[DisplayChoice.all.identifier]
        all.tap()
        XCTAssertTrue(waitUntil(5) { self.displayPicks.count >= 3 },
                      "a tap on All Displays sent the Mac no pick; it got \(mac.messages)")
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(displayPicks, [.builtIn, .external, .all], "the tap on All Displays")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on All Displays also sent \(inputMessages)")
        XCTAssertTrue(displaysTitle.exists, "the tap on All Displays closed the sheet")
        checkTheDisplayChoices(outlined: .builtIn, "after a tap on All Displays, before the Mac reported anything")

        // E04-REQ-16: the Mac could not draw every screen, so it reports the choice before,
        // Built-in Display, again. Built-in Display stays outlined, and All Displays is not.
        mac.send(.displayChoice(DisplayChoiceReport(choice: .builtIn)))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        checkTheDisplayChoices(outlined: .builtIn, "after the Mac reported Built-in Display again")
        try checkTheSheetInAPicture("displays-sheet-all-not-applied", tiles: tiles, sheetWidth: deck.size.width,
                                    screen: screen, outlined: .builtIn)
        XCTAssertEqual(displayPicks, [.builtIn, .external, .all], "the pick was sent again, or another one")

        // E04-REQ-04, -14, -17, -18: the Mac reports All Displays; the outline is there within
        // 2 s, and the choice is named "All Displays" and reports itself selected.
        mac.send(.displayChoice(DisplayChoiceReport(choice: .all)))
        XCTAssertTrue(waitUntil(2) { all.isSelected }, "All Displays was not marked within 2 s of the Mac reporting it")
        XCTAssertEqual(all.label, "All Displays", "the VoiceOver name of the marked choice")
        XCTAssertEqual(all.identifier, "displays-all")
        checkTheDisplayChoices(outlined: .all, "after the Mac reported All Displays")
        try checkTheSheetInAPicture("displays-sheet-all", tiles: tiles, sheetWidth: deck.size.width,
                                    screen: screen, outlined: .all)

        // Closed and opened again, the sheet still marks what the Mac last reported.
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(displaysTitle, 5), "Done did not close the Displays sheet")
        openTheDisplaysSheet()
        checkTheDisplayChoices(outlined: .all, "opened again")
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(displaysTitle, 5), "Done did not close the Displays sheet the second time")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(displayPicks, [.builtIn, .external, .all], "closing the sheet sent the Mac a pick")
        XCTAssertEqual(displayPictureRequests, [true, false, true, false], "one request for each opening and each closing")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E04-REQ-10, -11, -12, -17, with a Mac that reports All Displays when the phone
    /// connects, as the Mac app does while it draws every Mac screen into the one picture. The
    /// phone app has nothing new to do, and this shows it does nothing else: when the Mac
    /// sends where each screen is in the picture (code 18), and then again with a screen
    /// more, the session goes on; a tap on the picture reaches the Mac as a touch at the same
    /// point of the picture, which the Mac app then sends to the screen under it; the sheet
    /// marks All Displays; and a swipe on the trackpad reaches the Mac as pointer moves and no
    /// touch, as with any other choice.
    ///
    /// It needs no AXe: it starts as `testTapAndDragSendTheTouchedPlaces` and
    /// `testKeyboardAndTrackpadSendKeysAndMoves` do, and reads no colour.
    func testWithAllDisplaysReportedATapIsATouchAndTheTrackpadMovesThePointer() throws {
        mac.reportsDisplayChoice = .all
        connect()
        let stream = element("stream")
        XCTAssertTrue(stream.waitForExistence(timeout: 5))

        // E04-REQ-12: the Mac sends its screen layout, and a new one when a screen was added.
        // The phone app keeps it and draws nothing from it; the session goes on.
        let two = StandInMac.screenLayout(withMonitor: false), three = StandInMac.screenLayout(withMonitor: true)
        XCTAssertEqual(two.screens.count, 2)
        XCTAssertEqual(three.screens.count, 3)
        mac.send(.displayLayout(two))
        mac.send(.displayLayout(three))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertFalse(mac.sessionClosed, "the session ended when the Mac sent its screen layout")
        XCTAssertTrue(isStreaming, "the picture is gone after the Mac sent its screen layout")
        XCTAssertTrue(stream.exists, "the picture is gone after the Mac sent its screen layout")

        // E04-REQ-10: a tap on the picture at a fixed point is a touch at that point of the
        // picture: one press and one release, and no pointer move from a trackpad.
        mac.clear()
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.30)).tap()
        XCTAssertTrue(waitUntil(5) { self.pointers.contains { $0.phase == .up } },
                      "the Mac did not get the tap on the picture; it got \(mac.messages)")
        let presses = pointers.filter { $0.phase == .down }, releases = pointers.filter { $0.phase == .up }
        XCTAssertEqual(presses.count, 1, "the tap arrived as \(pointers.map(\.phase))")
        XCTAssertEqual(releases.count, 1, "the tap arrived as \(pointers.map(\.phase))")
        if let press = presses.first {
            XCTAssertTrue(near(press, 0.25, 0.30), "the tap arrived at \(press.x), \(press.y), not at 0.25, 0.30 of the picture")
        }
        if let release = releases.first {
            XCTAssertTrue(near(release, 0.25, 0.30), "the tap was released at \(release.x), \(release.y), not at 0.25, 0.30 of the picture")
        }
        XCTAssertTrue(inputMessages.allSatisfy { if case .pointer = $0 { return true } else { return false } },
                      "the tap on the picture also sent \(inputMessages)")

        // E04-REQ-04, -17: the sheet marks All Displays, the choice reported at the connection.
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        openTheDisplaysSheet()
        checkTheDisplayChoices(outlined: .all, "on opening, with All Displays reported at the connection")
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(displaysTitle, 5), "Done did not close the Displays sheet")

        // E04-REQ-11: a swipe on the big trackpad moves the Mac's pointer, and sends no touch.
        element("deck-keyboard").tap()
        XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard button did not show the big trackpad")
        mac.clear()
        let pad = element("trackpad-pad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the cursor moved \(trackpadMoves) points right")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(pointers.isEmpty, "the swipe on the trackpad sent the Mac touches: \(pointers.map(\.phase))")
        XCTAssertTrue(onlyPointerMoves, "the swipe on the trackpad sent more than pointer moves: \(inputMessages)")
        XCTAssertTrue(displayPicks.isEmpty, "the phone sent a pick nobody made: \(displayPicks)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - Zoom

    // The stand-in Mac sends no picture, so none of these looks at the magnified picture
    // itself. What they read is where a tap on the picture arrives at the Mac, which only
    // the zoom level and the part in view decide, and which of the two zoom buttons is "off".
    // The two tests of following the pointer also read the part in view from the app itself,
    // which publishes it, in simulator builds only, as the picture's accessibility value
    // (`ZoomReading`).

    /// E05-REQ-01 to -08, -17, -18, with Laptop layout "On" (layout A). At 1x zoom out is off
    /// and zoom in is not. Four taps on zoom in and four on zoom out go through 1.5x, 2x, 3x
    /// and 4x and back: the pair stays open, zoom in is off only at 4x and zoom out only at 1x,
    /// and the Mac is sent nothing at all, so no new screen size either. Then up again, with
    /// a tap 2 pt inside the picture's top-left corner after each step: it arrives 0.167,
    /// 0.25, 0.333 and 0.375 of the way across and down the picture. A tap on the "off" zoom
    /// in at 4x changes nothing. Down again the corner tap arrives at 0.333, 0.25, 0.167 and 0.
    ///
    /// It needs no AXe: the taps are the test's own.
    func testZoomStepsThroughFiveLevelsAndEachCornerTapLands() throws {
        connect()
        chooseLaptopLayout("On")
        let zoom = element("deck-zoom"), zoomOut = element("deck-zoom-out"), zoomIn = element("deck-zoom-in")
        XCTAssertTrue(zoom.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        // The deck took half the screen, so the phone tells the Mac the picture's new size.
        // That is let through first: from here on every message is one of this test's.
        _ = waitUntil(3) { self.mac.screens.count >= 2 }
        RunLoop.current.run(until: Date().addingTimeInterval(1))

        // E05-REQ-04, -17: at 1x zoom out is off and zoom in is not, under their own names.
        openTheZoomPair()
        XCTAssertEqual(zoomOut.label, "Zoom out")
        XCTAssertEqual(zoomIn.label, "Zoom in")
        var picture = PictureZoom()
        checkTheZoomButtons(at: picture, "at 1x")

        // E05-REQ-01 to -06: up through the four steps and down again. The pair stays open,
        // each button is off only at its end, and the Mac gets nothing.
        mac.clear()
        let steps: [ZoomButton] = [.zoomIn, .zoomIn, .zoomIn, .zoomIn, .zoomOut, .zoomOut, .zoomOut, .zoomOut]
        var levels: [CGFloat] = []
        for button in steps {
            element(button.identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            picture.step(button)
            levels.append(picture.level)
            XCTAssertTrue(zoomIn.exists, "a tap on \(button.label) closed the pair")
            XCTAssertTrue(zoom.isSelected, "Zoom stopped reporting on after a tap on \(button.label)")
            checkTheZoomButtons(at: picture, "at \(picture.level)x, after a tap on \(button.label)")
        }
        XCTAssertEqual(levels, [1.5, 2, 3, 4, 3, 2, 1.5, 1])
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(mac.messages.isEmpty, "eight zoom steps sent the Mac \(mac.messages)")

        // E05-REQ-08: up again, with a tap in the picture's corner after each step. A tap on
        // the picture closes the pair, so each step opens it again first.
        checkACornerTap(lands: 0, at: picture, "at 1x")
        let up: [CGFloat] = [0.167, 0.25, 0.333, 0.375]
        for share in up {
            tapZoom(.zoomIn)
            picture.step(.zoomIn)
            checkTheZoomButtons(at: picture, "at \(picture.level)x on the way up")
            checkACornerTap(lands: share, at: picture, "at \(picture.level)x on the way up")
        }

        // E05-REQ-05: at 4x zoom in is off. A tap on it leaves the pair open, sends nothing
        // and changes nothing: the corner tap still arrives where it does at 4x.
        XCTAssertEqual(picture.level, 4)
        openTheZoomPair()
        XCTAssertFalse(zoomIn.isEnabled, "zoom in is not drawn off at 4x")
        let sent = mac.messages.count
        zoomIn.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(zoomIn.exists, "a tap on the off zoom in closed the pair")
        XCTAssertEqual(mac.messages.count, sent, "a tap on the off zoom in sent the Mac \(mac.messages.dropFirst(sent))")
        checkTheZoomButtons(at: picture, "after a tap on the off zoom in at 4x")
        checkACornerTap(lands: 0.375, at: picture, "after a tap on the off zoom in at 4x")

        // E05-REQ-03: down again, to the whole picture.
        let down: [CGFloat] = [0.333, 0.25, 0.167, 0]
        for share in down {
            tapZoom(.zoomOut)
            picture.step(.zoomOut)
            checkTheZoomButtons(at: picture, "at \(picture.level)x on the way down")
            checkACornerTap(lands: share, at: picture, "at \(picture.level)x on the way down")
        }
        XCTAssertEqual(picture, PictureZoom())

        // E05-REQ-06: through all of it the Mac was told no screen size, and got nothing but
        // the taps on the picture.
        XCTAssertTrue(mac.screens.isEmpty, "the phone told the Mac a screen size while zooming: \(mac.screens)")
        XCTAssertTrue(mac.messages.allSatisfy { if case .pointer = $0 { return true } else { return false } },
                      "zooming and tapping the picture sent the Mac more than the taps: \(mac.messages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E05-REQ-09, with Laptop layout "On". The same slow 120-pt stroke on the trackpad moves
    /// the Mac's pointer as far at 4x as at 1x, within 10%. The stroke is slow, 40 pt a
    /// second, so the trackpad's acceleration adds little either time.
    ///
    /// It needs no AXe: the strokes are the test's own.
    func testZoomLeavesTheTrackpadsSpeedAsItWas() throws {
        connect()
        chooseLaptopLayout("On")
        let zoom = element("deck-zoom"), zoomIn = element("deck-zoom-in")
        XCTAssertTrue(zoom.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        let pad = element("trackpad-pad")
        XCTAssertGreaterThan(pad.frame.width, 160, "the trackpad has no room for a 120-pt stroke")

        /// One stroke, 120 pt to the right through the trackpad's middle. Returns how far the
        /// Mac was told to move its pointer.
        func stroke(_ when: String) -> Float {
            mac.clear()
            let middle = pad.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            middle.withOffset(CGVector(dx: -60, dy: 0))
                .press(forDuration: 0.05, thenDragTo: middle.withOffset(CGVector(dx: 60, dy: 0)),
                       withVelocity: XCUIGestureVelocity(40), thenHoldForDuration: 0.1)
            XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the stroke \(when) moved the pointer \(trackpadMoves) points")
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            XCTAssertTrue(onlyPointerMoves, "the stroke \(when) sent more than pointer moves: \(inputMessages)")
            return trackpadMoves
        }

        let at1x = stroke("at 1x")

        // Four steps in: 4x, where zoom in is off. Zoom closes its pair again, so the second
        // stroke starts as the first did.
        let picture = stepIn(4)
        checkTheZoomButtons(at: picture, "after four taps on zoom in")
        zoom.tap()
        XCTAssertTrue(waitUntilGone(zoomIn, 5), "a second tap on Zoom did not close the pair")

        let at4x = stroke("at 4x")
        // Still 4x after the stroke.
        checkTheZoomButtons(at: picture, "after the stroke at 4x")

        let apart = abs(at4x - at1x) / max(at1x, at4x)
        XCTAssertLessThanOrEqual(apart, 0.10, "the same stroke moved the pointer \(at1x) points at 1x and \(at4x) at 4x")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E05-REQ-08, at 2x on the open screen with Laptop layout "On". A tap on the middle of
    /// the picture arrives at the picture's middle, and a tap in its top-left corner a quarter
    /// of the way across and down. A drag from the middle to the corner arrives as a press at
    /// the middle, three or more drag points between the two and a release a quarter of the way
    /// in. Two fingers tapping 30 pt in from the corner arrive as one right-click at the point
    /// of the picture between them.
    ///
    /// The two-finger tap is AXe's; with no helper running this test fails.
    func testZoomedAt2xATapADragAndTwoFingersLandUnderTheFinger() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(element("deck-zoom").waitForExistence(timeout: 5), "no deck with Laptop layout on")
        try requireAXePointsMatchTheTests()

        let picture = stepIn(2)
        XCTAssertEqual(picture.level, 2)
        checkTheZoomButtons(at: picture, "at 2x")
        let stream = element("stream")
        let frame = stream.frame
        let view = CGRect(origin: .zero, size: frame.size)

        // One finger on the picture's middle: the middle of the picture.
        mac.clear()
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(5) { self.pointers.contains { $0.phase == .up } },
                      "the Mac did not get the tap on the picture's middle; it got \(mac.messages)")
        let middlePresses = pointers.filter { $0.phase == .down }
        XCTAssertEqual(middlePresses.count, 1, "the tap on the middle arrived as \(pointers.map(\.phase))")
        if let press = middlePresses.first {
            XCTAssertTrue(near(press, 0.5, 0.5, within: 0.015), "at 2x the tap on the middle arrived at \(press.x), \(press.y), not at 0.5, 0.5")
        }

        // One finger in the corner: a quarter of the way across and down.
        checkACornerTap(lands: 0.25, at: picture, "at 2x")

        // A drag from the middle to the corner: each point is the one under the finger.
        let corner = CGPoint(x: Self.cornerInset, y: Self.cornerInset)
        let end = picture.picturePoint(under: corner, view: view, picture: view)
        mac.clear()
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.2,
                   thenDragTo: stream.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: corner.x, dy: corner.y)),
                   withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(waitUntil(5) { self.pointers.contains { $0.phase == .up } },
                      "the Mac did not get the drag; it got \(pointers.map(\.phase))")
        let presses = pointers.filter { $0.phase == .down }, releases = pointers.filter { $0.phase == .up }
        let drags = pointers.filter { $0.phase == .drag }
        XCTAssertEqual(presses.count, 1, "the drag arrived as \(pointers.map(\.phase))")
        XCTAssertEqual(releases.count, 1, "the drag arrived as \(pointers.map(\.phase))")
        if let press = presses.first {
            XCTAssertTrue(near(press, 0.5, 0.5), "at 2x the drag started at \(press.x), \(press.y), not at 0.5, 0.5")
        }
        if let release = releases.first {
            XCTAssertTrue(near(release, Float(end.x), Float(end.y), within: 0.02),
                          "at 2x the drag ended at \(release.x), \(release.y), not at \(end.x), \(end.y)")
        }
        XCTAssertGreaterThanOrEqual(drags.count, 3, "too few drag points: \(drags.count)")
        // On the way, every point lies between the middle and the corner, as the finger did.
        for drag in drags {
            XCTAssertTrue(drag.x >= 0.23 && drag.x <= 0.53 && drag.y >= 0.23 && drag.y <= 0.53,
                          "at 2x a drag point arrived at \(drag.x), \(drag.y), outside the stretch from 0.25 to 0.5 the finger crossed")
        }

        // Two fingers, 40 pt apart, their midpoint 30 pt in from the corner: one right-click
        // at the point of the picture between them.
        let between = CGPoint(x: 30, y: 30)
        let under = picture.picturePoint(under: between, view: view, picture: view)
        mac.clear()
        try FoldHelper.twoFingerTap(CGPoint(x: frame.minX + between.x - 20, y: frame.minY + between.y),
                                    CGPoint(x: frame.minX + between.x + 20, y: frame.minY + between.y))
        XCTAssertTrue(waitUntil(5) { self.pointers.contains { $0.phase == .up } },
                      "a two-finger tap on the picture sent the Mac no click; it got \(mac.messages)")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let rightPresses = pointers.filter { $0.phase == .down && $0.button == .right }
        let rightReleases = pointers.filter { $0.phase == .up && $0.button == .right }
        XCTAssertEqual(rightPresses.count, 1, "the two-finger tap arrived as \(pointers.map { "\($0.phase) \($0.button)" })")
        XCTAssertEqual(rightReleases.count, 1, "the two-finger tap arrived as \(pointers.map { "\($0.phase) \($0.button)" })")
        XCTAssertFalse(pointers.contains { $0.phase == .down && $0.button == .left }, "the two-finger tap also sent a left click")
        for event in rightPresses + rightReleases {
            XCTAssertTrue(near(event, Float(under.x), Float(under.y), within: 0.02),
                          "at 2x the two-finger tap arrived at \(event.x), \(event.y), not at \(under.x), \(under.y) between the fingers")
        }
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E05-REQ-10, -11, -12, bent like a laptop with Laptop layout on Auto. Three times the
    /// picture is taken to 3x, where a tap in its corner arrives a third of the way in, and
    /// three things bring it back to 1x, where the same tap arrives at the corner itself: the
    /// deck going away when the phone is opened flat (and bent again, zoom out is off); the
    /// Mac reporting another display choice; and Disconnect and connecting again.
    ///
    /// Connecting again comes last because it is the one step whose check needs no deck: the
    /// tap in the corner works without one, and no test has yet shown that a screen made while
    /// the phone is already bent is told the hinge's angle at once.
    ///
    /// The hinge is moved by AXe through `FoldHelper`; with no helper running this test fails.
    func testZoomReturnsTo1xWhenTheDeckGoesOnReconnectAndOnANewDisplayChoice() throws {
        mac.reportsDisplayChoice = .external
        try FoldHelper.ask("ping")
        // Later tests start with the phone open flat, whatever happens here.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        let zoom = element("deck-zoom"), zoomOut = element("deck-zoom-out")
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(zoom.waitForExistence(timeout: 10), "no deck at 90 degrees")
        // Let the deck's 0.25 s slide finish before the picture's corner is read.
        RunLoop.current.run(until: Date().addingTimeInterval(1))

        // E05-REQ-10: the deck goes away.
        checkACornerTap(lands: 0.333, at: stepIn(3), "at 3x, before the phone is opened flat")
        try FoldHelper.setHinge(180)
        try requireAppAngle(180)
        XCTAssertTrue(waitUntilGone(zoom, 10), "the deck stayed after opening flat")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button after opening flat")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        checkACornerTap(lands: 0, at: PictureZoom(), "after the deck went away")
        // Bent again, the picture is still at 1x: zoom out is off.
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(zoom.waitForExistence(timeout: 10), "no deck at 90 degrees the second time")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        checkTheZoomButtons(at: PictureZoom(), "with the deck back after it went away at 3x")

        // E05-REQ-12: the Mac reports another display choice. The pair is open, so zoom out
        // is seen turning off.
        checkACornerTap(lands: 0.333, at: stepIn(3), "at 3x, before the Mac reports Built-in Display")
        openTheZoomPair()
        XCTAssertTrue(zoomOut.isEnabled, "zoom out is drawn off at 3x")
        mac.send(.displayChoice(DisplayChoiceReport(choice: .builtIn)))
        XCTAssertTrue(waitUntil(5) { !zoomOut.isEnabled }, "zoom out did not turn off when the Mac reported another display choice")
        checkTheZoomButtons(at: PictureZoom(), "after the Mac reported Built-in Display")
        checkACornerTap(lands: 0, at: PictureZoom(), "after the Mac reported Built-in Display")
        XCTAssertTrue(displayPicks.isEmpty, "the phone sent a pick nobody made: \(displayPicks)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")

        // E05-REQ-11: Disconnect, and connect again.
        checkACornerTap(lands: 0.333, at: stepIn(3), "at 3x, before Disconnect")
        openControls()
        app.buttons["Disconnect"].tap()
        XCTAssertTrue(macList.waitForExistence(timeout: 5), "Disconnect did not return to the list of Macs")
        XCTAssertTrue(waitUntil(5) { self.mac.sessionClosed }, "the Mac never saw the session end")
        mac.clear()
        connect()
        // The deck is given time to come back, and the layout to settle, before the corner is
        // read. The tap itself needs no deck.
        let deckIsBack = zoom.waitForExistence(timeout: 5)
        print("SIMCHECK after connecting again at 90 degrees the deck is \(deckIsBack ? "back" : "not back")")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        checkACornerTap(lands: 0, at: PictureZoom(), "after connecting again")
        if deckIsBack { checkTheZoomButtons(at: PictureZoom(), "after connecting again") }
        XCTAssertFalse(mac.sessionClosed, "the new session ended")
    }

    /// E05-REQ-13, -15, -16, -18, with Laptop layout "On" (layout A). The stand-in Mac reports
    /// where its pointer is in the picture (message code 19), as the Mac app does, and the
    /// app's own reading says which part of the picture shows.
    ///
    /// Before any position the reading has no pointer, and three taps on zoom in show the
    /// middle third, as before there was any following. Then each position the Mac reports is
    /// in the reading within a second, and the part that shows is the one `PictureZoom.follow`
    /// works out: it moves when the pointer is outside it and only then. Nine positions step
    /// from the picture's top-left corner to its bottom-right; after each the pointer is in
    /// the part that shows, which is inside the picture. Three positions inside that part
    /// leave it still, and so do four that are off the picture. Last, a tap in the picture's
    /// corner still arrives at the point under the finger.
    ///
    /// It needs no AXe: the taps are the test's own.
    func testZoomFollowsThePointerTheMacReports() throws {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(element("deck-zoom").waitForExistence(timeout: 5), "no deck with Laptop layout on")
        // The deck took half the screen, so the phone tells the Mac the picture's new size.
        // That is let through first: from here on every message is one of this test's.
        _ = waitUntil(3) { self.mac.screens.count >= 2 }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        mac.clear()

        // Before the Mac reported any position: no pointer, the whole picture.
        let atFirst = try zoomReading()
        XCTAssertNil(atFirst.pointer, "the app reports a pointer position the Mac never sent: \(atFirst.line)")
        checkTheView(atFirst, is: PictureZoom(), "at 1x, before any position")

        // E05-REQ-14: with no position, three steps in keep the middle: 0.3333 to 0.6667.
        var picture = stepIn(3)
        let centred = try waitForTheView(of: picture, "at 3x, before any position")
        XCTAssertNil(centred.pointer, "the app reports a pointer position the Mac never sent: \(centred.line)")
        XCTAssertEqual(centred.view.minX, 0.3333, accuracy: 0.0001, "the view's left edge at 3x, before any position")
        XCTAssertEqual(centred.view.maxX, 0.6667, accuracy: 0.0001, "the view's right edge at 3x, before any position")
        XCTAssertEqual(centred.view.minY, 0.3333, accuracy: 0.0001, "the view's top edge at 3x, before any position")
        XCTAssertEqual(centred.view.maxY, 0.6667, accuracy: 0.0001, "the view's bottom edge at 3x, before any position")
        checkACornerTap(lands: 0.333, at: picture, "at 3x, before any position")

        // E05-REQ-13, -15: a pointer left of and above the part that shows, then one right of
        // and below it. Each is reported within a second, and the view moves after it.
        try reportPointer(0.25, 0.25, following: &picture, "at 3x, the first position")
        XCTAssertEqual(picture.visible.minX, 0.2083, accuracy: 0.0001, "the test's own view after a pointer at 0.25, 0.25")
        try reportPointer(0.75, 0.75, following: &picture, "at 3x, the second position")
        XCTAssertEqual(picture.visible.maxX, 0.7917, accuracy: 0.0001, "the test's own view after a pointer at 0.75, 0.75")

        // E05-REQ-18: nine positions from the top-left corner to the bottom-right.
        for index in 0...8 {
            let share = Float(index) * 0.125
            try reportPointer(share, share, following: &picture, "at 3x, on the way from corner to corner")
        }
        XCTAssertEqual(picture.visible.minX, 0.6667, accuracy: 0.0001, "the test's own view with the pointer in the bottom-right corner")

        // E05-REQ-15: positions inside the part that shows leave it where it is.
        let settled = picture
        for (x, y): (Float, Float) in [(0.7, 0.7), (0.8, 0.95), (1, 1)] {
            try reportPointer(x, y, following: &picture, "at 3x, a pointer inside the view")
            XCTAssertEqual(picture, settled, "the test's own view moved for a pointer at \(x), \(y), inside it")
        }

        // E05-REQ-16: positions off the picture are reported, and the view stays where it is.
        for (x, y): (Float, Float) in [(-0.1, 0.5), (1.1, 0.5), (0.5, -0.2), (0.5, 1.3)] {
            try reportPointer(x, y, following: &picture, "at 3x, a pointer off the picture")
            XCTAssertEqual(picture, settled, "the test's own view moved for a pointer at \(x), \(y), off the picture")
        }

        // E05-REQ-08: touches still land under the finger, in the view that followed.
        checkACornerTap(lands: 0.667, at: picture, "at 3x, after following the pointer to the bottom-right corner")
        // A position told the Mac nothing: it got the two taps on the picture and no more.
        XCTAssertTrue(mac.screens.isEmpty, "the phone told the Mac a screen size while following: \(mac.screens)")
        XCTAssertTrue(mac.messages.allSatisfy { if case .pointer = $0 { return true } else { return false } },
                      "following the pointer sent the Mac more than the taps on the picture: \(mac.messages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E05-REQ-14, -16, -18, with Laptop layout "On" (layout A). With the stand-in Mac's
    /// pointer reported at the picture's right edge, half-way down, three taps on zoom in and
    /// three on zoom out each leave the pointer in the part that shows, which is the one
    /// `PictureZoom.step` works out: 0.6667 to 1 across at 3x. Then, with the pointer reported
    /// off the picture, a tap on zoom in keeps the middle: 0.1667 to 0.8333 both ways. The
    /// Mac is sent nothing by any of it.
    ///
    /// It needs no AXe: the taps are the test's own.
    func testZoomStepsKeepTheReportedPointerInView() throws {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(element("deck-zoom").waitForExistence(timeout: 5), "no deck with Laptop layout on")
        _ = waitUntil(3) { self.mac.screens.count >= 2 }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        mac.clear()

        // At 1x the whole picture shows, wherever the pointer is.
        var picture = PictureZoom()
        let atTheEdge = PointerPosition(x: 1, y: 0.5)
        try reportPointer(atTheEdge.x, atTheEdge.y, following: &picture, "at 1x")
        XCTAssertEqual(picture, PictureZoom())

        // E05-REQ-14: each step in shows the pointer.
        let lefts: [CGFloat] = [0.3333, 0.5, 0.6667]
        for left in lefts {
            tapZoom(.zoomIn)
            picture.step(.zoomIn, pointer: atTheEdge)
            let reading = try waitForTheView(of: picture, "at \(picture.level)x on the way in, with the pointer at the right edge")
            checkThePointer(of: reading, isAt: atTheEdge, "at \(picture.level)x on the way in")
            XCTAssertEqual(reading.view.minX, left, accuracy: 0.0001, "the view's left edge at \(picture.level)x")
            XCTAssertEqual(reading.view.maxX, 1, accuracy: 0.0001, "the view's right edge at \(picture.level)x")
            XCTAssertEqual(reading.view.midY, 0.5, accuracy: 0.0001, "the view's middle, down, at \(picture.level)x")
        }
        XCTAssertEqual(picture.level, 3)

        // And each step out, back to the whole picture.
        for _ in 0..<3 {
            tapZoom(.zoomOut)
            picture.step(.zoomOut, pointer: atTheEdge)
            let reading = try waitForTheView(of: picture, "at \(picture.level)x on the way out, with the pointer at the right edge")
            checkThePointer(of: reading, isAt: atTheEdge, "at \(picture.level)x on the way out")
        }
        XCTAssertEqual(picture, PictureZoom())
        checkTheZoomButtons(at: picture, "after three steps in and three out")

        // E05-REQ-16: with the pointer off the picture, a step keeps the middle.
        let away = PointerPosition(x: 1.2, y: 0.5)
        try reportPointer(away.x, away.y, following: &picture, "at 1x, a pointer off the picture")
        tapZoom(.zoomIn)
        picture.step(.zoomIn, pointer: away)
        let reading = try waitForTheView(of: picture, "at 1.5x, with the pointer off the picture")
        for edge in [reading.view.minX, reading.view.minY] {
            XCTAssertEqual(edge, 0.1667, accuracy: 0.0001, "the view's left or top edge at 1.5x, with the pointer off the picture")
        }
        for edge in [reading.view.maxX, reading.view.maxY] {
            XCTAssertEqual(edge, 0.8333, accuracy: 0.0001, "the view's right or bottom edge at 1.5x, with the pointer off the picture")
        }

        // E05-REQ-06: the steps and the positions sent the Mac nothing.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(mac.messages.isEmpty, "zoom steps with a pointer reported sent the Mac \(mac.messages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - Launcher

    // The stand-in Mac answers the launcher's messages only as a test sets it to
    // (`StandInMac.launcher`): a set list of twenty apps, at once, late or not until the test
    // says, icons when the test says, and "opened" or "could not open" for each app asked
    // for. That the real Mac finds its apps, draws their icons, opens one and puts its window
    // on the phone's screen is untested here. The four tests of Edit mode change My Apps,
    // which the app keeps in its settings: each test starts with those cleared (`setUp`), and
    // the one that restarts the app leaves the clearing out for the restart.

    /// The names of the stand-in Mac's twenty apps as All Apps shows them: A to Z, upper and
    /// lower case counting as the same, with the two apps named "Tool" side by side.
    private static let twentyNamesAToZ = [
        "App Store", "Books", "Broken App", "Calculator", "Calendar", "Finder", "iTerm", "Mail", "Maps", "Messages",
        "Music", "Notes", "Photos", "Preview", "Safari", "TextEdit", "Tool", "Tool", "Weather", "Xcode",
    ]
    /// The identifiers that go with them: the second "Tool" ends in `-2`.
    private static let twentyIdentifiersAToZ = [
        "allapp-App Store", "allapp-Books", "allapp-Broken App", "allapp-Calculator", "allapp-Calendar", "allapp-Finder",
        "allapp-iTerm", "allapp-Mail", "allapp-Maps", "allapp-Messages", "allapp-Music", "allapp-Notes", "allapp-Photos",
        "allapp-Preview", "allapp-Safari", "allapp-TextEdit", "allapp-Tool", "allapp-Tool-2", "allapp-Weather", "allapp-Xcode",
    ]
    /// The starting apps of My Apps that are among the twenty, in My Apps' order: seven of the
    /// eight, as the twenty hold no Google Chrome.
    private static let sevenStartingNames = ["Finder", "Safari", "Mail", "Messages", "Notes", "Calendar", "Photos"]
    /// How many app cells the sheet holds for the twenty apps: seven in My Apps, twenty in All Apps.
    private static let cellsForTwentyApps = 27
    /// My Apps after the edits two of the tests make: Notes removed, Books added, Photos
    /// dragged to the first place.
    private static let myAppsAfterTheEdits = ["Photos", "Finder", "Safari", "Mail", "Messages", "Calendar", "Books"]

    /// E06-REQ-01. While the Mac has sent no picture the session is not streaming: the Apps
    /// button reports itself not enabled, and a tap on it opens nothing and asks the Mac for
    /// nothing. With the first picture Apps is enabled. With the Zoom pair open, a tap on Apps
    /// raises the launcher sheet, asks the Mac once for its apps and reports Apps selected, and
    /// the pair is gone. With the More panel open, which covers the deck, a tap at Apps' place
    /// opens nothing.
    ///
    /// It needs no AXe.
    func testLauncherAppsIsOffUntilTheFirstPictureThenOpensTheSheet() throws {
        mac.holdsFirstPicture = true
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        tapMac()
        let waiting = app.staticTexts["Waiting for the Mac…"]
        XCTAssertTrue(waiting.waitForExistence(timeout: 20), "the phone is not waiting for the Mac's first picture")
        // While the session is not streaming the controls are on screen, in its middle. Laptop
        // layout "On" brings the deck up beside them: Apps is at the deck's left end.
        app.segmentedControls.firstMatch.buttons["On"].tap()
        let apps = element(DeckButton.apps.identifier), sheet = launcherSheet
        XCTAssertTrue(apps.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertEqual(apps.label, "Apps")
        XCTAssertFalse(apps.isEnabled, "the Apps button is not drawn off while the Mac's picture is not showing")
        apps.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(sheet.exists, "a tap on Apps opened the launcher sheet while the Mac's picture was not showing")
        XCTAssertTrue(mac.appListRequestTimes.isEmpty, "a tap on Apps asked the Mac for its apps while Apps was off")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on Apps while it was off sent \(inputMessages)")
        XCTAssertFalse(apps.isSelected, "the Apps button reports on while it is off")
        XCTAssertTrue(waiting.exists, "the phone stopped waiting for the Mac's first picture before it was sent")

        // The first picture: the session is streaming and Apps is no longer off.
        mac.sendFirstPicture()
        XCTAssertTrue(waitForSession(10), "no session after the Mac's first picture")
        XCTAssertTrue(waitUntil(5) { apps.isEnabled }, "the Apps button stayed off with the Mac's picture showing")
        XCTAssertFalse(sheet.exists, "the launcher sheet opened by itself")
        XCTAssertTrue(mac.appListRequestTimes.isEmpty, "the phone asked the Mac for its apps with no sheet open")

        // With the Zoom pair open, a tap on Apps opens the sheet and the pair is gone.
        let zoom = element("deck-zoom"), zoomIn = element(ZoomButton.zoomIn.identifier)
        zoom.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair")
        mac.clear()
        apps.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 5), "a tap on Apps did not open the launcher sheet")
        XCTAssertTrue(waitUntil(5) { !zoomIn.exists }, "the Zoom pair stayed open when the launcher sheet opened")
        XCTAssertFalse(zoom.isSelected, "Zoom still reports on with the launcher sheet open")
        XCTAssertTrue(apps.isSelected, "the Apps button does not report on with its sheet open")
        XCTAssertTrue(waitUntil(5) { self.mac.appListRequestTimes.count == 1 },
                      "opening the launcher sheet did not ask the Mac for its apps; it got \(mac.messages)")
        XCTAssertTrue(element("stream").exists, "the picture is gone while the launcher sheet is open")
        XCTAssertFalse(panelTitle.exists, "the Apps button opened the More panel")
        XCTAssertFalse(displaysTitle.exists, "the Apps button opened the Displays sheet")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "one opening asked the Mac for its apps more than once")
        XCTAssertTrue(inputMessages.isEmpty, "opening the launcher sheet sent \(inputMessages)")
        closeTheLauncher()
        XCTAssertFalse(apps.isSelected, "the Apps button still reports on with its sheet closed")
        XCTAssertTrue(element("key-h").exists, "the deck did not come back")

        // The More panel covers the whole deck: a tap at Apps' place reaches the panel, and
        // no launcher sheet opens.
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel")
        apps.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(sheet.exists, "a tap at Apps' place opened the launcher sheet with the More panel open")
        XCTAssertTrue(panelTitle.exists, "a tap at Apps' place closed the More panel")
        XCTAssertFalse(apps.isSelected, "the Apps button reports on with the More panel open")
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "a tap at Apps' place asked the Mac for its apps with the More panel open")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-02, -03, -04, -06, -15, -22, -23. The stand-in Mac sends its name and twenty
    /// apps, out of A-to-Z order and without Google Chrome. The sheet shows `launcher-title`
    /// reading "Apps on" and that name, `launcher-edit` enabled and not selected, `launcher-done` and
    /// `launcher-search` with the placeholder "Search apps"; My Apps above All Apps; in My
    /// Apps the seven starting apps the Mac has, in the starting order, with no place kept for
    /// Google Chrome; and in All Apps all twenty, A to Z whatever the case of their first
    /// letter, seven to a row. Each app's label is its name and its identifier `myapp-<name>`
    /// or `allapp-<name>`; the second app named "Tool" is `allapp-Tool-2`. Opening asked the
    /// Mac for its apps once, and none of the sheet's messages shows.
    ///
    /// It needs no AXe; the picture it keeps is AXe's, when the helper is running.
    func testLauncherShowsTheHeaderAndBothSectionsInOrder() throws {
        let twenty = StandInMac.twentyApps
        XCTAssertEqual(twenty.count, 20)
        XCTAssertFalse(twenty.contains { $0.name == "Google Chrome" })
        XCTAssertNotEqual(twenty.map(\.name), Self.twentyNamesAToZ, "the stand-in Mac's list is in A-to-Z order already")
        XCTAssertEqual(AppLauncher.cells(of: .allApps, in: twenty).map(\.identifier), Self.twentyIdentifiersAToZ)
        mac.launcher = .init(apps: twenty, hostName: mac.name)
        showTheDeckForTheLauncher()
        mac.clear()
        openTheLauncher()
        let sheet = launcherSheet, stream = element("stream")
        XCTAssertTrue(waitUntil(5) { !self.mac.appListRequestTimes.isEmpty },
                      "opening the launcher sheet did not ask the Mac for its apps; it got \(mac.messages)")
        let shown = waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps")
        try keepScreenshot("launcher-sheet")

        // E06-REQ-02: the header.
        let title = element("launcher-title"), edit = element("launcher-edit"), done = element("launcher-done")
        let search = element("launcher-search")
        XCTAssertTrue(title.exists, "no launcher-title")
        XCTAssertEqual(title.label, "Apps on \(mac.name)", "the title")
        XCTAssertTrue(edit.exists, "no launcher-edit")
        XCTAssertEqual(edit.label, "Edit")
        XCTAssertTrue(edit.isEnabled, "Edit is drawn off with the list showing")
        XCTAssertFalse(edit.isSelected, "Edit reports on outside Edit mode")
        XCTAssertTrue(done.exists, "no launcher-done")
        XCTAssertEqual(done.label, "Done")
        XCTAssertTrue(done.isEnabled, "Done is drawn off")
        XCTAssertTrue(search.exists, "no launcher-search")
        XCTAssertEqual(search.placeholderValue, "Search apps", "the search field's placeholder")
        XCTAssertTrue(search.isEnabled, "the search field is off with the list showing")
        XCTAssertTrue(element(DeckButton.apps.identifier).isSelected, "the Apps button does not report on with its sheet open")
        XCTAssertTrue(stream.exists, "the picture is gone while the launcher sheet is open")
        XCTAssertLessThanOrEqual(stream.frame.maxY, sheet.frame.minY + 1, "the launcher sheet covers the picture")

        // E06-REQ-22, -23, -15: My Apps holds the seven starting apps the Mac has, in order.
        let mine = inReadingOrder(shown.filter { $0.identifier.hasPrefix("myapp-") })
        XCTAssertEqual(mine.map(\.identifier), Self.sevenStartingNames.map { "myapp-\($0)" }, "My Apps")
        XCTAssertEqual(mine.map(\.label), Self.sevenStartingNames, "the labels in My Apps")
        XCTAssertFalse(element("myapp-Google Chrome").exists, "My Apps shows Google Chrome, which the Mac does not have")
        XCTAssertEqual(Set(mine.map { $0.frame.minY.rounded() }).count, 1, "the seven apps of My Apps are not in one row: \(mine.map(\.frame))")
        for (left, right) in zip(mine, mine.dropFirst()) {
            XCTAssertEqual(right.frame.minX, left.frame.maxX, accuracy: 1, "a gap in My Apps between \(left.label) and \(right.label)")
        }

        // E06-REQ-06, -15: All Apps holds all twenty, A to Z, seven to a row.
        let all = inReadingOrder(shown.filter { $0.identifier.hasPrefix("allapp-") })
        XCTAssertEqual(all.map(\.identifier), Self.twentyIdentifiersAToZ, "All Apps")
        XCTAssertEqual(all.map(\.label), Self.twentyNamesAToZ, "the labels in All Apps")
        XCTAssertEqual(Set(all.prefix(7).map { $0.frame.minY.rounded() }).count, 1, "the first seven of All Apps are not in one row")
        if all.count == 20 {
            XCTAssertGreaterThan(all[7].frame.minY, all[6].frame.minY + 1, "the eighth app of All Apps is not in a second row")
            XCTAssertEqual(all[7].frame.minX, all[0].frame.minX, accuracy: 1, "the second row of All Apps does not start under the first")
        }

        // E06-REQ-03: My Apps above All Apps, each with its title.
        let myTitle = element("launcher-my-apps"), allTitle = element("launcher-all-apps")
        XCTAssertTrue(myTitle.exists, "no launcher-my-apps")
        XCTAssertTrue(allTitle.exists, "no launcher-all-apps")
        XCTAssertEqual(myTitle.label, "My Apps")
        XCTAssertEqual(allTitle.label, "All Apps")
        let myTop = myTitle.frame.minY, allTop = allTitle.frame.minY
        XCTAssertLessThan(myTop, allTop, "My Apps is not above All Apps")
        XCTAssertTrue(mine.allSatisfy { $0.frame.minY >= myTop && $0.frame.maxY <= allTop + 1 },
                      "My Apps' apps are not between its title and All Apps' title")
        XCTAssertTrue(all.allSatisfy { $0.frame.minY >= allTop }, "All Apps' apps are not below its title")

        // None of the sheet's messages shows, and nothing but the one request went to the Mac.
        for message in ["launcher-loading", "launcher-no-answer", "launcher-retry", "launcher-mac-empty", "launcher-no-match",
                        "launcher-my-apps-empty", "launcher-search-clear", "launcher-couldnt-open"] {
            XCTAssertFalse(element(message).exists, "\(message) shows with the list in the sheet")
        }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "one opening asked the Mac for its apps more than once")
        XCTAssertTrue(appOpenRequests.isEmpty, "the phone asked the Mac to open an app nobody tapped: \(appOpenRequests)")
        XCTAssertTrue(inputMessages.isEmpty, "opening the launcher sheet sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-03, -11. Upright on the open iPhone Duo with Laptop layout "On", the sheet is
    /// exactly over the deck, 637 pt wide from the fold line down, with each part where
    /// EXPERIENCE.md, "Layout and Sizes", puts it, within 1 pt: Edit 64 × 36 at 16, 16; Done
    /// 72 × 36, 16 from the right, each read as the 44-pt-high area that takes its touches,
    /// which is what its element reports; the search field 605 × 36 at 16, 64; the list from 112; an
    /// app's cell 86.4 × 96, seven to a row. Done closes the sheet, a swipe down from the
    /// grabber closes it, and a tap by AXe on the Mac picture closes it and sends the Mac
    /// nothing.
    ///
    /// The simulator keeps 34 pt free at the bottom for the home bar where the design assumes
    /// 16, so the deck and the sheet are shorter by the difference, as `checkLayoutAFrames`
    /// allows. An icon's 52 × 52 is not read here: an icon is no element of its own.
    ///
    /// AXe unfolds the phone, taps the picture at an exact point and takes the picture; with
    /// no helper running this test fails. That AXe's points are the test's is shown first, by
    /// a tap on key h.
    func testLauncherHasTheDesignSizesAndClosesThreeWays() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        try showTheDeckUprightForTheStrip()
        try requireAXePointsMatchTheTests()
        let apps = element(DeckButton.apps.identifier), stream = element("stream")
        let sheet = launcherSheet
        let deck = deckOnScreen()

        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps")
        // Let the sheet's 0.25 s rise finish before it is measured.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let shown = waitForApps(Self.cellsForTwentyApps, "once the sheet has risen")
        try keepScreenshot("launcher-sheet-sizes")

        // The sheet: over the deck, the picture in view above it.
        let window = app.windows.firstMatch.frame
        assertFrame(window, CGRect(x: 0, y: 0, width: 669, height: 951), "the screen")
        let frame = sheet.frame
        let kept = window.height - frame.maxY
        print("SIMCHECK the phone keeps \(kept) pt free under the launcher sheet; the design assumes 16")
        XCTAssertGreaterThanOrEqual(kept, 15, "the launcher sheet comes closer than 16 pt to the bottom")
        XCTAssertLessThanOrEqual(kept, 35, "more room under the launcher sheet than a home bar needs")
        let shorter = max(0, kept - 16)
        assertFrame(frame, CGRect(x: 16, y: 475.5, width: 637, height: 459.5 - shorter), "the launcher sheet on the iPhone Duo")
        assertFrame(frame, CGRect(origin: deck.origin, size: deck.size), "the launcher sheet, which should be exactly over the deck")
        XCTAssertLessThanOrEqual(stream.frame.maxY, frame.minY + 1, "the launcher sheet covers the picture")
        func inSheet(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: frame.minX, dy: frame.minY) }

        // The header and the search field.
        // Edit and Done report the area that takes their touches: the 36-pt pill at 16 down
        // and the 4 pt over and under it.
        assertFrame(element("launcher-edit").frame, inSheet(CGRect(x: 16, y: 12, width: 64, height: 44)), "Edit")
        assertFrame(element("launcher-done").frame, inSheet(CGRect(x: 637 - 16 - 72, y: 12, width: 72, height: 44)), "Done")
        assertFrame(element("launcher-search").frame, inSheet(CGRect(x: 16, y: 64, width: 605, height: 36)), "the search field")
        let title = element("launcher-title").frame
        XCTAssertEqual(title.midX, frame.midX, accuracy: 1, "the title is not in the middle of the sheet")
        XCTAssertLessThanOrEqual(title.width, 438, "the title is wider than 437 pt")
        XCTAssertGreaterThanOrEqual(title.minY, frame.minY + 15, "the title is not on Edit's line")
        XCTAssertLessThanOrEqual(title.maxY, frame.minY + 53, "the title is not on Edit's line")

        // The list from 112 down: My Apps' title, 28 pt, then its apps, seven cells of
        // 86.4 × 96 in a row from 16 pt in; 8 pt; All Apps' title, 28 pt, then its apps.
        XCTAssertGreaterThanOrEqual(element("launcher-my-apps").frame.minY, frame.minY + 111, "My Apps' title starts above the list's top, 112")
        let mine = inReadingOrder(shown.filter { $0.identifier.hasPrefix("myapp-") })
        let all = inReadingOrder(shown.filter { $0.identifier.hasPrefix("allapp-") })
        XCTAssertEqual(mine.count, 7, "My Apps")
        XCTAssertEqual(all.count, 20, "All Apps")
        let myGridTop: CGFloat = 112 + 28
        let allGridTop = myGridTop + 96 + 8 + 28
        for (index, cell) in mine.enumerated() {
            let place = CGRect(x: 16 + CGFloat(index) * 605 / 7, y: myGridTop, width: 605 / 7, height: 96)
            assertFrame(cell.frame, inSheet(place), "\(cell.identifier), cell \(index + 1) of My Apps")
        }
        XCTAssertEqual(605.0 / 7, 86.4, accuracy: 0.05, "a cell's width")
        for (index, cell) in all.prefix(7).enumerated() {
            let place = CGRect(x: 16 + CGFloat(index) * 605 / 7, y: allGridTop, width: 605 / 7, height: 96)
            assertFrame(cell.frame, inSheet(place), "\(cell.identifier), cell \(index + 1) of All Apps")
        }
        if all.count > 7 {
            // The eighth starts the second row. Its row runs below the sheet's bottom edge,
            // so only where it starts is read.
            XCTAssertEqual(all[7].frame.minX, frame.minX + 16, accuracy: 1, "the eighth app of All Apps does not start the second row")
            XCTAssertEqual(all[7].frame.minY, frame.minY + allGridTop + 96, accuracy: 1, "the second row of All Apps is not 96 pt below the first")
        }

        // E06-REQ-11: Done closes the sheet.
        closeTheLauncher()
        XCTAssertFalse(apps.isSelected, "the Apps button still reports on after Done")
        XCTAssertTrue(element("key-h").exists, "the deck did not come back after Done")

        // A swipe down that starts on the grabber closes it.
        openTheLauncher()
        let grabber = sheet.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 8))
        grabber.press(forDuration: 0.05, thenDragTo: grabber.withOffset(CGVector(dx: 0, dy: 200)))
        XCTAssertTrue(waitUntilGone(sheet, 5), "a swipe down from the grabber did not close the launcher sheet")
        XCTAssertFalse(apps.isSelected, "the Apps button still reports on after the swipe down")

        // A tap by AXe on the Mac picture, at its middle, closes it, and the Mac gets no
        // click. AXe taps a place on the screen, whatever is there: a tap that went to the
        // picture under the sheet's tap catcher would reach the Mac as a click.
        openTheLauncher()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        mac.clear()
        let picture = stream.frame
        XCTAssertLessThan(picture.midY, sheet.frame.minY, "the middle of the picture is under the launcher sheet")
        try FoldHelper.tap(CGPoint(x: picture.midX, y: picture.midY))
        XCTAssertTrue(waitUntilGone(sheet, 5), "a tap on the picture did not close the launcher sheet")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "the tap that closed the launcher sheet reached the Mac: \(inputMessages)")
        XCTAssertTrue(appOpenRequests.isEmpty, "closing the launcher sheet asked the Mac to open an app: \(appOpenRequests)")
        XCTAssertFalse(apps.isSelected, "the Apps button still reports on after the tap on the picture")
        XCTAssertTrue(element("key-h").exists, "the deck did not come back after the tap on the picture")
        XCTAssertEqual(mac.appListRequestTimes.count, 3, "not one request for the Mac's apps for each of the three openings")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-02, -13. With a key that carries no name and a list that carries none, the
    /// phone knows no name for the Mac: the title reads "Apps on Mac". That list is empty, so
    /// the sheet shows `launcher-mac-empty` and no Try Again, also once the 5 s of the
    /// no-answer rule are over: an empty list is an answer. When the Mac then sends a list
    /// with a name, the title reads "Apps on" and that name, and an empty list that carries
    /// the name puts it in its line.
    ///
    /// The app takes the stand-in Mac's key when it launches, so this test stops the stand-in
    /// that `setUp` started and launches the app again with one whose key has an empty name.
    /// It needs no AXe; the picture it keeps is AXe's, when the helper is running.
    func testLauncherSaysAppsOnMacWithNoNameAndSaysWhenTheMacHasNoApps() throws {
        app.terminate()
        mac.stop()
        mac = StandInMac(keyHasName: false)
        XCTAssertEqual(mac.key.hostName, "")
        try mac.start()
        mac.launcher = .init(apps: [], hostName: nil)
        app.launchEnvironment = mac.launchEnvironment.merging(["SIDECAR_TEST_RESET": "1"]) { $1 }
        app.launch()
        showTheDeckForTheLauncher()
        let title = element("launcher-title"), empty = element("launcher-mac-empty")
        let retry = element("launcher-retry"), noAnswer = element("launcher-no-answer")

        // No name anywhere, and no apps.
        openTheLauncher()
        XCTAssertTrue(empty.waitForExistence(timeout: 5), "no line for a Mac that sent an empty list")
        XCTAssertEqual(title.label, "Apps on Mac", "the title with no name known for the Mac")
        XCTAssertEqual(empty.label, "The Mac has no apps in its Applications folders.")
        XCTAssertFalse(retry.exists, "Try Again shows for an empty list")
        XCTAssertFalse(noAnswer.exists, "the no-answer line shows for a Mac that answered")
        XCTAssertFalse(element("launcher-loading").exists, "Loading apps… shows for a Mac that answered")
        XCTAssertFalse(element("launcher-my-apps").exists, "My Apps shows for an empty list")
        XCTAssertFalse(element("launcher-all-apps").exists, "All Apps shows for an empty list")
        XCTAssertEqual(appsInTheLauncher()?.count, 0, "apps show for an empty list")
        XCTAssertFalse(element("launcher-search").isEnabled, "the search field is not off with no list to search")
        XCTAssertFalse(element("launcher-edit").isEnabled, "Edit is not drawn off")
        XCTAssertTrue(element("launcher-done").isEnabled, "Done is drawn off")
        try keepScreenshot("launcher-mac-empty")
        // An empty list is an answer: the 5 s pass and nothing changes.
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "one opening asked the Mac for its apps \(mac.appListRequestTimes.count) times")
        if let asked = mac.appListRequestTimes.first { wait(until: asked.addingTimeInterval(6.5)) }
        XCTAssertTrue(empty.exists, "the empty-list line went by itself")
        XCTAssertFalse(noAnswer.exists, "the no-answer line took the empty-list line's place")
        XCTAssertFalse(retry.exists, "Try Again shows for an empty list after 5 s")
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "the phone asked again by itself")
        closeTheLauncher()

        // A list with a name: the title takes it.
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: "Studio Mac")
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps and its name")
        XCTAssertTrue(waitUntil(5) { title.label == "Apps on Studio Mac" }, "the title reads \"\(title.label)\" after a list named Studio Mac")
        XCTAssertFalse(empty.exists, "the empty-list line shows with twenty apps")
        closeTheLauncher()

        // An empty list that carries the name: the line names the Mac.
        mac.launcher = .init(apps: [], hostName: "Studio Mac")
        openTheLauncher()
        XCTAssertTrue(empty.waitForExistence(timeout: 5), "no line for a Mac that sent an empty list the second time")
        XCTAssertEqual(empty.label, "Studio Mac has no apps in its Applications folders.")
        XCTAssertEqual(title.label, "Apps on Studio Mac")
        XCTAssertFalse(retry.exists, "Try Again shows for an empty list")
        XCTAssertEqual(mac.appListRequestTimes.count, 3, "not one request for the Mac's apps for each of the three openings")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-04. With a Mac that answers at once, `launcher-loading` is not seen in the first
    /// second after the sheet opens, and the list is there. With a Mac that has not answered,
    /// `launcher-loading` reads "Loading apps…", the search field and Edit are off and no app
    /// shows; when the answer comes, 2 s after the request, the list takes its place.
    ///
    /// The late answer is sent by the test, 2 s after the stand-in Mac got the request, or as
    /// soon as the test has seen "Loading apps…" if that took longer: a stand-in that answered
    /// by itself after 2 s would leave the test 1.7 s to catch the line in.
    ///
    /// It needs no AXe.
    func testLauncherShowsLoadingOnlyWhileTheMacHasNotAnswered() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        showTheDeckForTheLauncher()
        let loading = element("launcher-loading"), calculator = element("allapp-Calculator")
        let search = element("launcher-search")

        // At once: no "Loading apps…" in the first second.
        openTheLauncher()
        let firstSecond = Date().addingTimeInterval(1)
        repeat {
            XCTAssertFalse(loading.exists, "Loading apps… shows with a Mac that answers at once")
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        } while Date() < firstSecond
        XCTAssertTrue(calculator.exists, "no list from a Mac that answers at once")
        XCTAssertTrue(search.isEnabled, "the search field is off with the list showing")
        closeTheLauncher()

        // Not yet: "Loading apps…", and then the list.
        mac.launcher?.delay = nil
        openTheLauncher()
        XCTAssertTrue(waitUntil(5) { self.mac.appListRequestTimes.count == 2 },
                      "opening the launcher sheet again did not ask the Mac for its apps")
        let asked = mac.appListRequestTimes[1]
        XCTAssertTrue(waitUntil(3) { loading.exists },
                      "no Loading apps… \(Date().timeIntervalSince(asked)) s after the request, with no answer from the Mac")
        XCTAssertEqual(loading.label, "Loading apps…")
        XCTAssertFalse(calculator.exists, "apps show before the Mac sent any")
        XCTAssertFalse(search.isEnabled, "the search field is not off while the Mac has not answered")
        XCTAssertFalse(element("launcher-edit").isEnabled, "Edit is not off while the Mac has not answered")
        XCTAssertFalse(element("launcher-no-answer").exists, "the no-answer line shows before 5 s are over")
        wait(until: asked.addingTimeInterval(2))
        print("SIMCHECK the stand-in Mac answers \(Date().timeIntervalSince(asked)) s after the request")
        mac.sendAppList()
        XCTAssertTrue(waitUntil(5) { calculator.exists }, "the list did not take the place of Loading apps…")
        XCTAssertFalse(loading.exists, "Loading apps… stayed with the list showing")
        XCTAssertTrue(search.isEnabled, "the search field stayed off with the list showing")
        waitForApps(Self.cellsForTwentyApps, "after the late answer")
        XCTAssertEqual(mac.appListRequestTimes.count, 2, "not one request for the Mac's apps for each of the two openings")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-05, -08, -15, -24. The names come before the icons: with no icon sent, every
    /// one of the twenty `allapp-` cells is there, each showing its grey square, and a tap on
    /// Calculator sends the Mac one open request naming Calculator and closes the sheet. Opened
    /// again, the Mac sends its icons 2 s after the names, and every cell then shows its icon.
    /// Opened a third time, the icons are there at once, with none sent again: they are kept
    /// for the session.
    ///
    /// Whether a cell shows its icon or the grey square the app says itself: simulator builds
    /// write it into the cell's accessibility value (`AppLauncher.iconReading`). How an icon
    /// looks is in the picture this test keeps, which is AXe's, when the helper is running.
    /// It needs no AXe.
    func testLauncherListsEveryAppBeforeItsIconAndATapAsksTheMacToOpenIt() throws {
        let twenty = StandInMac.twentyApps
        mac.launcher = .init(apps: twenty, hostName: mac.name, opens: true)
        showTheDeckForTheLauncher()
        let sheet = launcherSheet
        let grey = AppLauncher.iconReading(hasIcon: false), icon = AppLauncher.iconReading(hasIcon: true)

        // Names only: every app is there, with its grey square.
        mac.clear()
        openTheLauncher()
        var shown = waitForApps(Self.cellsForTwentyApps, "before any icon was sent")
        XCTAssertEqual(mac.iconsSent, 0)
        XCTAssertEqual(Set(shown.map(\.identifier).filter { $0.hasPrefix("allapp-") }), Set(Self.twentyIdentifiersAToZ),
                       "not every app of the Mac is in All Apps before its icon arrived")
        XCTAssertTrue(shown.allSatisfy { $0.reading == grey },
                      "apps show something else than the grey square before any icon was sent: \(shown.filter { $0.reading != grey })")

        // A tap on an app whose icon has not arrived: one open request, and the sheet closes.
        tapApp("allapp-Calculator")
        XCTAssertTrue(waitUntilGone(sheet, 5), "a tap on an app did not close the launcher sheet")
        XCTAssertTrue(waitUntil(5) { !self.appOpenRequests.isEmpty }, "a tap on Calculator sent the Mac no open request; it got \(mac.messages)")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(appOpenRequests, ["/System/Applications/Calculator.app"], "the tap on Calculator")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on Calculator also sent \(inputMessages)")
        XCTAssertFalse(element(DeckButton.apps.identifier).isSelected, "the Apps button still reports on")
        XCTAssertFalse(element("launcher-couldnt-open").exists, "a note shows though the Mac answered that the app opened")

        // Opened again: the names, and 2 s after them the icons.
        openTheLauncher()
        XCTAssertTrue(waitUntil(5) { self.mac.appListRequestTimes.count == 2 }, "opening the launcher sheet again did not ask the Mac for its apps")
        shown = waitForApps(Self.cellsForTwentyApps, "opened again, before any icon was sent")
        XCTAssertTrue(shown.allSatisfy { $0.reading == grey }, "apps show an icon the Mac never sent: \(shown.filter { $0.reading != grey })")
        wait(until: mac.appListRequestTimes[1].addingTimeInterval(2))
        mac.sendIcons()
        let arrived = waitUntil(10) {
            shown = self.appsInTheLauncher() ?? []
            return shown.count == Self.cellsForTwentyApps && shown.allSatisfy { $0.reading == icon }
        }
        XCTAssertTrue(arrived, "these apps do not show the icon the Mac sent: \(shown.filter { $0.reading != icon }.map(\.identifier))")
        XCTAssertEqual(mac.iconsSent, twenty.count)
        try keepScreenshot("launcher-icons")
        closeTheLauncher()

        // Opened a third time: the icons of this session are there with the names.
        openTheLauncher()
        shown = waitForApps(Self.cellsForTwentyApps, "opened a third time")
        XCTAssertTrue(shown.allSatisfy { $0.reading == icon },
                      "these apps lost the icon the Mac sent earlier this session: \(shown.filter { $0.reading != icon }.map(\.identifier))")
        XCTAssertEqual(mac.iconsSent, twenty.count, "the stand-in Mac sent icons a second time")
        XCTAssertEqual(appOpenRequests, ["/System/Applications/Calculator.app"], "opening the sheet asked the Mac to open an app")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-07. A tap on the search field gives it the keyboard and raises the sheet's top
    /// to 60 pt from the top of the screen. "calc" leaves only Calculator: All Apps shows it
    /// alone and My Apps, which has no match, is gone with its title. The clear button brings
    /// every app back and the sheet stays raised. "zzz" matches nothing: no app and no section
    /// shows, and `launcher-no-match` reads "No apps match “zzz”." The clear button brings
    /// every app back again. Closed and opened again, the sheet is back at the deck's size
    /// with the field empty.
    ///
    /// The sheet's height follows the field having the keyboard, which the app knows from
    /// the field itself: whether the simulator draws its own keyboard makes no difference.
    /// It needs no AXe; the pictures it keeps are AXe's, when the helper is running.
    func testLauncherSearchNarrowsBothSectionsWithTheSheetRaised() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        showTheDeckForTheLauncher()
        let sheet = launcherSheet, search = element("launcher-search"), clear = element("launcher-search-clear")
        let noMatch = element("launcher-no-match")
        let myTitle = element("launcher-my-apps"), allTitle = element("launcher-all-apps")
        mac.clear()
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "before searching")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let restTop = sheet.frame.minY
        XCTAssertGreaterThan(restTop, 61, "the sheet is at the top of the screen before the search field was tapped")
        XCTAssertFalse(clear.exists, "the clear button shows with the field empty")

        // The field takes the keyboard: the sheet's top goes to 60 pt.
        search.tap()
        XCTAssertTrue(waitUntil(5) { abs(sheet.frame.minY - 60) <= 1 },
                      "with the search field in use the sheet's top is \(sheet.frame.minY) pt from the top of the screen, not 60")

        // "calc": Calculator alone, and My Apps hides.
        search.typeText("calc")
        let shown = waitForApps(1, "searching for calc")
        XCTAssertEqual(shown.map(\.identifier), ["allapp-Calculator"], "searching for calc")
        XCTAssertEqual(shown.map(\.label), ["Calculator"])
        XCTAssertFalse(myTitle.exists, "My Apps keeps its title with no app that matches calc")
        XCTAssertTrue(allTitle.exists, "All Apps lost its title with one app that matches calc")
        XCTAssertFalse(noMatch.exists, "the no-match line shows with one app that matches")
        XCTAssertTrue(clear.exists, "no clear button with text in the field")
        XCTAssertEqual(sheet.frame.minY, 60, accuracy: 1, "the sheet's top while searching")
        try keepScreenshot("launcher-search-calc")

        // The clear button: every app is back, and the sheet stays raised.
        clear.tap()
        waitForApps(Self.cellsForTwentyApps, "after the clear button")
        XCTAssertTrue(myTitle.exists, "My Apps did not come back after the clear button")
        XCTAssertFalse(clear.exists, "the clear button stayed with the field empty")
        XCTAssertEqual(sheet.frame.minY, 60, accuracy: 1, "the sheet's top after the clear button, with the keyboard still the field's")

        // "zzz": nothing matches.
        search.typeText("zzz")
        XCTAssertTrue(noMatch.waitForExistence(timeout: 5), "no line saying that no app matches zzz")
        XCTAssertEqual(noMatch.label, "No apps match \u{201C}zzz\u{201D}.")
        waitForApps(0, "searching for zzz")
        XCTAssertFalse(myTitle.exists, "My Apps keeps its title with no app that matches zzz")
        XCTAssertFalse(allTitle.exists, "All Apps keeps its title with no app that matches zzz")
        try keepScreenshot("launcher-search-no-match")

        clear.tap()
        waitForApps(Self.cellsForTwentyApps, "after the clear button the second time")
        XCTAssertFalse(noMatch.exists, "the no-match line stayed with every app back")
        XCTAssertTrue(appOpenRequests.isEmpty, "searching asked the Mac to open an app: \(appOpenRequests)")
        XCTAssertTrue(inputMessages.isEmpty, "typing in the search field reached the Mac: \(inputMessages)")

        // Closed while searching and opened again: the deck's size, and an empty field.
        closeTheLauncher()
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "opened again after searching")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertEqual(sheet.frame.minY, restTop, accuracy: 1, "the sheet did not open at the deck's size after a search")
        XCTAssertFalse(clear.exists, "the search field kept its text over a closing")
        XCTAssertEqual(mac.appListRequestTimes.count, 2, "not one request for the Mac's apps for each of the two openings")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-13. The stand-in Mac gets the request and sends nothing, as a Mac from before
    /// the launcher does. Up to 4.5 s after the request `launcher-no-answer` is not there; by
    /// 6.5 s it is, reading the Mac's name (from its key) and "sent no apps.", with the hint
    /// under it and `launcher-retry`. The phone does not ask again by itself. Try Again sends
    /// a second request, which the stand-in answers, and the list takes the message's place.
    /// Opened again with a stand-in that answers 7 s after the request, the message shows and
    /// the late list then takes its place, with no further request.
    ///
    /// Times are counted from the moment the stand-in Mac got the request. It needs no AXe;
    /// the picture it keeps is AXe's, when the helper is running.
    func testLauncherSaysTheMacSentNoAppsAfterFiveSecondsAndTryAgainAsksAgain() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name, delay: nil)
        showTheDeckForTheLauncher()
        let noAnswer = element("launcher-no-answer"), retry = element("launcher-retry")

        // Silence: nothing at 4.5 s, the message by 6.5 s.
        openTheLauncher()
        XCTAssertTrue(waitUntil(5) { self.mac.appListRequestTimes.count == 1 }, "opening the launcher sheet did not ask the Mac for its apps")
        let asked = mac.appListRequestTimes[0]
        // A look counts only if it was over before the 5 s were: a slow one that began
        // before them may have seen the screen after them.
        var looks = 0
        while Date() < asked.addingTimeInterval(4.5) {
            let there = noAnswer.exists
            let seconds = Date().timeIntervalSince(asked)
            if seconds < 4.9 {
                XCTAssertFalse(there, "the no-answer line shows \(seconds) s after the request, before the 5 s are over")
                looks += 1
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        XCTAssertGreaterThan(looks, 0, "the test never looked at the sheet before the 5 s were over, so it cannot tell when the line came")
        XCTAssertTrue(waitUntil(max(0.1, asked.addingTimeInterval(6.5).timeIntervalSinceNow)) { noAnswer.exists },
                      "no line saying the Mac sent no apps 6.5 s after the request")
        XCTAssertEqual(noAnswer.label, "\(mac.name) sent no apps.")
        XCTAssertTrue(app.staticTexts["Its Sidecar Mini may need an update."].exists, "no hint under the no-answer line")
        XCTAssertTrue(retry.exists, "no Try Again with the no-answer line")
        XCTAssertEqual(retry.label, "Try Again")
        XCTAssertFalse(element("launcher-loading").exists, "Loading apps… stayed with the no-answer line")
        XCTAssertFalse(element("launcher-mac-empty").exists, "the empty-list line shows for a Mac that did not answer")
        XCTAssertEqual(appsInTheLauncher()?.count, 0, "apps show though the Mac sent none")
        XCTAssertFalse(element("launcher-search").isEnabled, "the search field is not off with no list to search")
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "the phone asked again by itself")
        try keepScreenshot("launcher-no-answer")

        // Try Again: a second request, and its answer fills the list.
        mac.launcher?.delay = 0
        retry.tap()
        XCTAssertTrue(waitUntil(5) { self.mac.appListRequestTimes.count == 2 }, "Try Again did not ask the Mac again")
        waitForApps(Self.cellsForTwentyApps, "after Try Again")
        XCTAssertFalse(noAnswer.exists, "the no-answer line stayed with the list showing")
        XCTAssertFalse(retry.exists, "Try Again stayed with the list showing")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(mac.appListRequestTimes.count, 2, "Try Again asked the Mac more than once")
        closeTheLauncher()

        // An answer 7 s after the request: the message, then the list in its place.
        mac.launcher?.delay = 7
        openTheLauncher()
        XCTAssertTrue(waitUntil(5) { self.mac.appListRequestTimes.count == 3 }, "opening the launcher sheet again did not ask the Mac for its apps")
        let late = mac.appListRequestTimes[2]
        XCTAssertTrue(waitUntil(max(0.1, late.addingTimeInterval(6.5).timeIntervalSinceNow)) { noAnswer.exists },
                      "no line saying the Mac sent no apps 6.5 s after the request, with the answer still 0.5 s away")
        let calculator = element("allapp-Calculator")
        XCTAssertTrue(waitUntil(max(0.1, late.addingTimeInterval(11).timeIntervalSinceNow)) { calculator.exists },
                      "the list that came 7 s after the request did not show")
        XCTAssertFalse(noAnswer.exists, "the no-answer line stayed when the late list arrived")
        XCTAssertFalse(retry.exists, "Try Again stayed when the late list arrived")
        waitForApps(Self.cellsForTwentyApps, "after the late list")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(mac.appListRequestTimes.count, 3, "the late list came with a request nobody made")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-14. The sheet closes when the deck goes away and when the connection ends:
    /// when AXe opens the bent phone flat with Laptop layout on "Auto"; when Laptop layout is
    /// set to "Off"; and when the stand-in Mac drops the connection, which returns the phone
    /// to its list of Macs.
    ///
    /// With the sheet open no finger reaches the Laptop layout setting: the sheet covers the
    /// deck's More button and the picture above it only closes the sheet. So for "Off" the
    /// controls are opened first and stay open, in the middle of the screen, while Apps at
    /// the deck's left end opens the sheet beside them.
    ///
    /// The hinge is moved by AXe through `FoldHelper`; with no helper running this test fails.
    func testLauncherClosesWhenTheDeckGoesAndWhenTheConnectionEnds() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        try FoldHelper.ask("ping")
        // Later tests start with the phone open flat, whatever happens here.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        let apps = element(DeckButton.apps.identifier), sheet = launcherSheet
        let layout = app.segmentedControls.firstMatch

        // Laptop layout "Auto", bent like a laptop, then opened flat.
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(apps.waitForExistence(timeout: 10), "no deck at 90 degrees")
        // Let the deck's 0.25 s slide finish.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "at 90 degrees")
        try FoldHelper.setHinge(180)
        try requireAppAngle(180)
        XCTAssertTrue(waitUntil(10) { !sheet.exists }, "the launcher sheet stayed after the phone was opened flat")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button after opening flat")
        XCTAssertFalse(apps.exists, "the deck stayed after opening flat")

        // Laptop layout "On" brings the deck back with the sheet still closed; then "Off".
        openControls()
        layout.buttons["On"].tap()
        XCTAssertTrue(apps.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertFalse(sheet.exists, "the launcher sheet came back with the deck")
        XCTAssertFalse(apps.isSelected, "the Apps button reports on with its sheet closed")
        apps.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 5), "the Apps button did not open the launcher sheet beside the controls")
        layout.buttons["Off"].tap()
        XCTAssertTrue(waitUntil(5) { !sheet.exists }, "the launcher sheet stayed with Laptop layout off")
        XCTAssertFalse(apps.exists, "the deck stayed with Laptop layout off")

        // The connection ends: the stand-in Mac goes, with the sheet open.
        layout.buttons["On"].tap()
        app.buttons["Hide"].tap()
        XCTAssertTrue(apps.waitForExistence(timeout: 5), "no deck with Laptop layout on again")
        XCTAssertFalse(sheet.exists, "the launcher sheet came back with the deck the second time")
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "before the Mac went")
        XCTAssertFalse(mac.sessionClosed, "the session ended before the stand-in Mac dropped it")
        mac.dropConnection()
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "the phone did not return to its list of Macs when the Mac went")
        XCTAssertFalse(sheet.exists, "the launcher sheet stayed after the connection ended")
        XCTAssertFalse(element("launcher-couldnt-open").exists, "a note shows after the connection ended")
        XCTAssertEqual(mac.appListRequestTimes.count, 3, "not one request for the Mac's apps for each of the three openings")
        XCTAssertTrue(appOpenRequests.isEmpty, "the sheet closing asked the Mac to open an app: \(appOpenRequests)")
    }

    /// E06-REQ-25. The stand-in Mac answers "could not open" for Broken App: the sheet has
    /// closed, and `launcher-couldnt-open` reads "Couldn't open Broken App" in a capsule over
    /// the bottom of the Mac picture. It is there 3 s after the answer and gone by 5.5 s. Asked
    /// again, a tap on the note hides it at once, and the Mac gets no click from that tap.
    /// With a stand-in that answers "opened", no note shows in the 5 s after the answer.
    ///
    /// Times are counted from the moment the stand-in Mac sent its answer. It needs no AXe.
    func testLauncherSaysCouldntOpenForFourSecondsAndNothingWhenTheAppOpened() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name, opens: false)
        showTheDeckForTheLauncher()
        let sheet = launcherSheet, note = element("launcher-couldnt-open")
        let broken = "/Applications/Broken App.app", calculator = "/System/Applications/Calculator.app"

        // "Could not open": the note, for 4 s.
        mac.clear()
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "before the first tap")
        tapApp("allapp-Broken App")
        XCTAssertTrue(waitUntil(5) { self.mac.openResultTimes.count == 1 }, "the Mac was not asked to open Broken App; it got \(mac.messages)")
        let answered = mac.openResultTimes[0]
        XCTAssertTrue(note.waitForExistence(timeout: 2), "no note after the Mac answered that it could not open the app")
        XCTAssertEqual(note.label, "Couldn't open Broken App")
        let place = note.frame
        wait(until: answered.addingTimeInterval(3))
        XCTAssertTrue(note.exists, "the note went before it had shown for 3 s (looked \(Date().timeIntervalSince(answered)) s after the answer)")
        wait(until: answered.addingTimeInterval(5.5))
        XCTAssertFalse(note.exists, "the note is still there 5.5 s after the Mac's answer")
        // Where it was: a 40-pt capsule, 48 with the 4 pt of touch area around it, in the
        // middle of the screen's width, its bottom 12 pt above the fold line, where the
        // picture's room ends.
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(place.height, 48, accuracy: 1, "the note's height with its touch area")
        XCTAssertEqual(place.midX, window.midX, accuracy: 1, "the note is not in the middle of the screen's width")
        XCTAssertEqual(window.midY - place.maxY, 8, accuracy: 1, "the note's capsule does not end 12 pt above the fold line")
        XCTAssertFalse(sheet.exists, "the launcher sheet stayed open after the tap on an app")
        XCTAssertTrue(element("key-h").exists, "the deck changed when the Mac could not open the app")
        XCTAssertEqual(appOpenRequests, [broken], "the tap on Broken App")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on Broken App also sent \(inputMessages)")

        // Asked again: a tap on the note hides it at once. To tell the tap from the 4 s
        // running out, the tap has to land within 3 s of the Mac's answer; a go in which the
        // simulator was slower than that proves nothing and is made again, up to three times.
        var answers = 1
        var hiddenByTheTap = false
        while !hiddenByTheTap, answers < 4 {
            openTheLauncher()
            waitForApps(Self.cellsForTwentyApps, "before a tap on the note")
            mac.clear()
            tapApp("allapp-Broken App")
            answers += 1
            XCTAssertTrue(waitUntil(5) { self.mac.openResultTimes.count == answers }, "the Mac was not asked to open Broken App again; it got \(mac.messages)")
            let again = mac.openResultTimes[answers - 1]
            XCTAssertTrue(note.waitForExistence(timeout: 2), "no note after the Mac answered again that it could not open the app")
            let middle = note.frame
            screenPoint(CGPoint(x: middle.midX, y: middle.midY)).tap()
            let tapped = Date().timeIntervalSince(again)
            if tapped < 3 {
                let gone = waitUntil(max(0.1, 3.4 - tapped)) { !note.exists }
                XCTAssertTrue(gone, "a tap on the note \(tapped) s after the Mac's answer did not hide it: it was still there \(Date().timeIntervalSince(again)) s after the answer")
                hiddenByTheTap = true
            } else {
                print("SIMCHECK the tap on the note landed \(tapped) s after the Mac's answer, too late to tell it from the 4 s: again")
                wait(until: again.addingTimeInterval(5.5))
            }
        }
        XCTAssertTrue(hiddenByTheTap, "in three goes no tap on the note landed within 3 s of the Mac's answer, so the test cannot tell the tap from the 4 s running out")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertEqual(appOpenRequests, [broken], "the last tap on Broken App")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on the note reached the Mac: \(inputMessages)")

        // "Opened": no note at all.
        mac.launcher?.opens = true
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "before the tap on Calculator")
        mac.clear()
        tapApp("allapp-Calculator")
        XCTAssertTrue(waitUntil(5) { self.mac.openResultTimes.count == answers + 1 }, "the Mac was not asked to open Calculator; it got \(mac.messages)")
        let opened = mac.openResultTimes[answers]
        XCTAssertTrue(waitUntil(5) { !sheet.exists }, "the launcher sheet stayed open after the tap on Calculator")
        while Date() < opened.addingTimeInterval(5) {
            XCTAssertFalse(note.exists, "a note shows though the Mac answered that the app opened")
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        }
        XCTAssertEqual(appOpenRequests, [calculator], "the tap on Calculator")
        XCTAssertTrue(inputMessages.isEmpty, "the tap on Calculator also sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-02, -03, -15, -17. With the list showing, `launcher-edit` is enabled and not
    /// selected and no app has a badge. A tap on it starts Edit mode: it reports selected,
    /// each of the seven apps of My Apps has `myapp-remove-<name>`, a button labelled "Remove
    /// <name> from My Apps", each of the thirteen apps of All Apps that are not in My Apps has
    /// `allapp-add-<name>`, a button labelled "Add <name> to My Apps" (the second "Tool" has
    /// `allapp-add-Tool-2`), and each of the other seven has `allapp-added-<name>`, labelled
    /// "<name> is in My Apps" and no button. Every app's own label is still its name. The two
    /// kinds of button take touches 44 × 44 around the badge, where the design puts it.
    ///
    /// In Edit mode a tap on an app opens nothing: AXe taps the middle of Safari's icon in My
    /// Apps, a point this test first shows to lie outside every badge on the screen, and a tap
    /// lands on the middle of Calculator's cell in All Apps. The stand-in Mac gets no open
    /// request, the sheet stays, and My Apps is the same seven. A tap on the tick
    /// `allapp-added-Safari` changes nothing either.
    ///
    /// AXe unfolds the phone and taps the icon at an exact point; with no helper running this
    /// test fails. That AXe's points are the test's is shown first, by a tap on key h.
    func testLauncherEditShowsABadgeOnEveryAppAndATapOnAnAppOpensNothing() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name, opens: true)
        try showTheDeckUprightForTheStrip()
        try requireAXePointsMatchTheTests()
        let sheet = launcherSheet, edit = element("launcher-edit")
        openTheLauncher()
        let before = waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps")
        // Let the sheet's 0.25 s rise finish before anything is measured or touched.
        RunLoop.current.run(until: Date().addingTimeInterval(1))

        // E06-REQ-02: outside Edit mode Edit is enabled and not selected, and no badge shows.
        XCTAssertTrue(edit.isEnabled, "Edit is drawn off with the list showing")
        XCTAssertFalse(edit.isSelected, "Edit reports on before it was tapped")
        XCTAssertEqual(badgesInTheLauncher()?.map(\.identifier), [], "badges show outside Edit mode")

        // E06-REQ-02, -17, -15: a tap on Edit, and every app has its badge.
        startEditing()
        let badges = waitForBadges(Self.cellsForTwentyApps, "in Edit mode")
        XCTAssertEqual(edit.label, "Edit")
        var expected: [String: String] = [:]
        var buttons: Set<String> = []
        for name in Self.sevenStartingNames {
            expected["myapp-remove-\(name)"] = "Remove \(name) from My Apps"
            buttons.insert("myapp-remove-\(name)")
        }
        for (identifier, name) in zip(Self.twentyIdentifiersAToZ, Self.twentyNamesAToZ) {
            // The app's name as its cell's identifier has it: "Tool-2" for the second "Tool".
            let counted = String(identifier.dropFirst("allapp-".count))
            if Self.sevenStartingNames.contains(name) {
                expected["allapp-added-\(counted)"] = "\(name) is in My Apps"
            } else {
                expected["allapp-add-\(counted)"] = "Add \(name) to My Apps"
                buttons.insert("allapp-add-\(counted)")
            }
        }
        XCTAssertEqual(expected.count, 27)
        XCTAssertEqual(buttons.count, 20, "seven minus badges and thirteen plus badges")
        XCTAssertEqual(Dictionary(badges.map { ($0.identifier, $0.label) }, uniquingKeysWith: { first, _ in first }), expected,
                       "the badges and their labels in Edit mode")
        XCTAssertEqual(Set(badges.filter(\.isButton).map(\.identifier)), buttons,
                       "the minus and plus badges are buttons, and the ticks are not")
        XCTAssertTrue(element("allapp-add-Tool").exists && element("allapp-add-Tool-2").exists, "each of the two apps named Tool has its own plus")
        // Each app's own cell is as it was: its identifier, and its label the name alone.
        let during = waitForApps(Self.cellsForTwentyApps, "in Edit mode")
        XCTAssertEqual(inReadingOrder(during).map(\.identifier), inReadingOrder(before).map(\.identifier), "the apps changed when Edit mode began")
        XCTAssertEqual(inReadingOrder(during).map(\.label), inReadingOrder(before).map(\.label), "an app's label is not its name in Edit mode")
        XCTAssertTrue(sheet.exists, "the launcher sheet closed when Edit mode began")
        try keepScreenshot("launcher-edit")

        // A minus and a plus take touches 44 × 44 around the badge, which is on the icon's
        // top-left corner.
        let safari = element("myapp-Safari").frame, minus = element("myapp-remove-Safari").frame
        assertFrame(minus, LauncherSheetLayout.badgeTouchFrame(cellWidth: safari.width).offsetBy(dx: safari.minX, dy: safari.minY),
                    "the touch area of Safari's minus badge")
        let books = element("allapp-Books").frame, plus = element("allapp-add-Books").frame
        assertFrame(plus, LauncherSheetLayout.badgeTouchFrame(cellWidth: books.width).offsetBy(dx: books.minX, dy: books.minY),
                    "the touch area of Books' plus badge")

        // E06-REQ-03: AXe taps the middle of Safari's icon in My Apps. The point is outside
        // every badge on the screen, Safari's own minus first of all.
        let icon = CGPoint(x: safari.midX, y: safari.minY + LauncherSheetLayout.iconTop + LauncherSheetLayout.iconSide / 2)
        XCTAssertFalse(minus.contains(icon), "the middle of Safari's icon \(icon) is inside its minus badge \(minus): the tap would prove nothing")
        let around = badges.filter { $0.frame.contains(icon) }
        XCTAssertEqual(around.map(\.identifier), [], "the middle of Safari's icon \(icon) is inside a badge")
        XCTAssertTrue(safari.contains(icon), "the point \(icon) is not on Safari's cell \(safari)")
        mac.clear()
        try FoldHelper.tap(icon)
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertTrue(appOpenRequests.isEmpty, "a tap on Safari's icon in Edit mode asked the Mac to open \(appOpenRequests)")
        XCTAssertTrue(sheet.exists, "a tap on Safari's icon in Edit mode closed the launcher sheet")
        XCTAssertTrue(edit.isSelected, "a tap on Safari's icon ended Edit mode")
        XCTAssertEqual(myAppsInTheLauncher(), Self.sevenStartingNames, "a tap on Safari's icon in Edit mode changed My Apps")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on Safari's icon in Edit mode sent the Mac \(inputMessages)")

        // The same for an app in All Apps: a tap on the middle of its cell, below its badge.
        let calculator = element("allapp-Calculator").frame
        XCTAssertFalse(element("allapp-add-Calculator").frame.contains(CGPoint(x: calculator.midX, y: calculator.midY)),
                       "the middle of Calculator's cell is inside its plus badge")
        screenPoint(CGPoint(x: calculator.midX, y: calculator.midY)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertTrue(appOpenRequests.isEmpty, "a tap on Calculator in Edit mode asked the Mac to open \(appOpenRequests)")
        XCTAssertTrue(sheet.exists, "a tap on Calculator in Edit mode closed the launcher sheet")
        XCTAssertFalse(element("myapp-Calculator").exists, "a tap on Calculator's cell, away from its plus, added it to My Apps")

        // E06-REQ-17: the tick is no button. A tap on it changes nothing.
        let tick = showInTheLauncher("allapp-added-Safari")
        screenPoint(CGPoint(x: tick.midX, y: tick.midY)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(myAppsInTheLauncher(), Self.sevenStartingNames, "a tap on Safari's tick changed My Apps")
        XCTAssertTrue(element("allapp-added-Safari").exists, "Safari's tick went when it was tapped")
        XCTAssertFalse(element("allapp-add-Safari").exists, "a tap on Safari's tick turned it into a plus")
        XCTAssertEqual(badgesInTheLauncher()?.count, Self.cellsForTwentyApps, "the badges changed")
        XCTAssertTrue(appOpenRequests.isEmpty, "a tap on the tick asked the Mac to open \(appOpenRequests)")
        XCTAssertTrue(inputMessages.isEmpty, "the taps in Edit mode sent the Mac \(inputMessages)")
        XCTAssertTrue(sheet.exists, "the launcher sheet closed")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-07, -18, -19, -20. In Edit mode a tap on `myapp-remove-Notes` takes Notes out
    /// of My Apps and `allapp-add-Notes` takes the place of `allapp-added-Notes`; a tap on
    /// `allapp-add-Books` puts Books last in My Apps and `allapp-added-Books` takes the place
    /// of `allapp-add-Books`. `myapp-Photos`, pressed at a point of its icon that lies inside
    /// the frame of its minus, `myapp-remove-Photos`, and dragged to the first cell of My
    /// Apps, is first, with the other apps in the order they had, and is still in My Apps:
    /// that touch moved the app and did not tap the minus. `myapp-Mail`, dragged until the
    /// finger lifts over a cell of All Apps, is back in its old place. A finger that begins on
    /// the middle of Mail's cell and drags 120 pt straight up leaves `launcher-all-apps` where
    /// it was, within 1 pt, and My Apps as it was: the list did not scroll. The test first
    /// shows that the same drag begun on an app of All Apps does move `launcher-all-apps`, and
    /// scrolls the list back. With "calc" in the search field the sheet shows only
    /// Calculator, with its plus. With "a" in the field a drag from `myapp-Safari` to another
    /// cell of My Apps moves nothing, and the order is the same once the field is cleared. No
    /// drag and no tap asks the Mac to open an app.
    ///
    /// The drags are the test runner's own, from one point of the screen to another, with a
    /// press before the finger moves: half a second, and a tenth of a second for the two
    /// drags straight up. It needs no AXe; the picture it keeps is AXe's, when the helper is
    /// running.
    func testLauncherEditRemovesAddsAndDragsAppsInMyApps() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name, opens: true)
        showTheDeckForTheLauncher()
        let sheet = launcherSheet, search = element("launcher-search"), clear = element("launcher-search-clear")
        mac.clear()
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        startEditing()
        waitForBadges(Self.cellsForTwentyApps, "in Edit mode")
        waitForMyApps(Self.sevenStartingNames, "before any edit")

        // E06-REQ-18: the minus on Notes.
        XCTAssertTrue(element("allapp-added-Notes").exists, "no tick on Notes in All Apps while it is in My Apps")
        element("myapp-remove-Notes").tap()
        waitForMyApps(["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos"], "after the minus on Notes")
        XCTAssertFalse(element("myapp-Notes").exists, "Notes stayed in My Apps")
        XCTAssertTrue(waitUntil(5) { self.element("allapp-add-Notes").exists }, "no plus on Notes in All Apps after it left My Apps")
        XCTAssertFalse(element("allapp-added-Notes").exists, "Notes kept its tick after it left My Apps")
        XCTAssertFalse(element("myapp-remove-Notes").exists, "Notes' minus stayed")
        XCTAssertTrue(element("allapp-Notes").exists, "Notes left All Apps too")

        // E06-REQ-19: the plus on Books.
        XCTAssertFalse(element("myapp-Books").exists, "Books is in My Apps before it was added")
        element("allapp-add-Books").tap()
        waitForMyApps(["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos", "Books"], "after the plus on Books")
        XCTAssertTrue(waitUntil(5) { self.element("allapp-added-Books").exists }, "no tick on Books in All Apps after it joined My Apps")
        XCTAssertFalse(element("allapp-add-Books").exists, "Books kept its plus after it joined My Apps")
        XCTAssertTrue(element("myapp-remove-Books").exists, "no minus on Books in My Apps")
        waitForBadges(Self.cellsForTwentyApps, "with Books in Notes' stead in My Apps")
        // Let the 0.2 s of the change finish before the cells are measured for the drags.
        RunLoop.current.run(until: Date().addingTimeInterval(1))

        // E06-REQ-20: Photos, pressed on the part of its icon that its minus takes touches
        // on and dragged to the first cell, is first, and is still in My Apps: the touch
        // moved the app and did not tap the minus.
        var cells = myAppCellsInTheLauncher()
        XCTAssertEqual(cells.map(\.label), ["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos", "Books"], "My Apps before the drag")
        guard cells.count == 7 else { return }
        let photos = cells[5].frame, photosMinus = element("myapp-remove-Photos").frame
        let photosIcon = CGRect(x: photos.midX - LauncherSheetLayout.iconSide / 2, y: photos.minY + LauncherSheetLayout.iconTop,
                                width: LauncherSheetLayout.iconSide, height: LauncherSheetLayout.iconSide)
        let underTheMinus = photosIcon.intersection(photosMinus)
        XCTAssertGreaterThan(min(underTheMinus.width, underTheMinus.height), 16,
                             "Photos' minus \(photosMinus) covers too little of its icon \(photosIcon) for a drag to begin there")
        let onTheIconUnderTheMinus = centre(underTheMinus)
        XCTAssertTrue(photosMinus.contains(onTheIconUnderTheMinus), "the point \(onTheIconUnderTheMinus) is not inside Photos' minus \(photosMinus)")
        XCTAssertTrue(photosIcon.contains(onTheIconUnderTheMinus), "the point \(onTheIconUnderTheMinus) is not on Photos' icon \(photosIcon)")
        drag(from: onTheIconUnderTheMinus, to: centre(cells[0].frame))
        waitForMyApps(Self.myAppsAfterTheEdits, "after Photos was dragged to the first cell from under its minus")
        XCTAssertTrue(element("myapp-Photos").exists, "the drag that began under Photos' minus took Photos out of My Apps")
        XCTAssertTrue(element("myapp-remove-Photos").exists, "Photos lost its minus")
        XCTAssertTrue(element("allapp-added-Photos").exists, "Photos lost its tick in All Apps: the drag that began under its minus removed it")
        XCTAssertFalse(element("allapp-add-Photos").exists, "Photos has a plus in All Apps: the drag that began under its minus removed it")
        XCTAssertTrue(sheet.exists, "the drag closed the launcher sheet")
        XCTAssertTrue(element("launcher-edit").isSelected, "the drag ended Edit mode")
        try keepScreenshot("launcher-edit-reordered")

        // E06-REQ-20: Mail, let go over a cell of All Apps, is back in its old place.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        cells = myAppCellsInTheLauncher()
        XCTAssertEqual(cells.map(\.label), Self.myAppsAfterTheEdits, "My Apps before the drag out of it")
        guard cells.count == 7 else { return }
        let appStore = element("allapp-App Store").frame
        XCTAssertGreaterThan(appStore.minY, cells[3].frame.maxY, "All Apps' first cell is not below My Apps")
        // 20 pt down in that cell, which the sheet shows whichever way up the phone is.
        drag(from: centre(cells[3].frame), to: CGPoint(x: appStore.midX, y: appStore.minY + 20))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(myAppsInTheLauncher(), Self.myAppsAfterTheEdits, "Mail, let go over All Apps, is not back in its old place")
        XCTAssertFalse(element("myapp-App Store").exists, "a drag onto App Store put it into My Apps")
        waitForBadges(Self.cellsForTwentyApps, "after the two drags")

        // E06-REQ-20: a drag that begins on an app of My Apps does not scroll the list. First
        // the same drag, 120 pt straight up, begun on an app of All Apps: that one does
        // scroll the list, and All Apps' title goes up with it. Without this the check that
        // follows would pass on a list that cannot scroll at all.
        let allAppsTitle = element("launcher-all-apps")
        let titleAtRest = allAppsTitle.frame
        // 20 pt down in All Apps' first app, which the sheet shows whichever way up the
        // phone is, and right of the middle, clear of its plus.
        let firstOfAllApps = element("allapp-App Store").frame
        let onAllApps = CGPoint(x: firstOfAllApps.midX + 16, y: firstOfAllApps.minY + 20)
        XCTAssertLessThan(onAllApps.y, sheet.frame.maxY - 4, "the sheet does not show the top of All Apps' first app")
        XCTAssertFalse(element("allapp-add-App Store").frame.contains(onAllApps), "the point \(onAllApps) is on App Store's plus")
        drag(from: onAllApps, to: CGPoint(x: onAllApps.x, y: onAllApps.y - 120), pressFor: 0.1)
        XCTAssertTrue(waitUntil(5) { allAppsTitle.frame.minY < titleAtRest.minY - 40 },
                      "a drag 120 pt straight up that began on an app of All Apps did not scroll the list: All Apps' title went from \(titleAtRest.minY) to \(allAppsTitle.frame.minY). The same drag on an app of My Apps would prove nothing")
        XCTAssertEqual(myAppsInTheLauncher(), Self.myAppsAfterTheEdits, "scrolling the list changed My Apps")
        scrollTheLauncherBack(to: titleAtRest)

        // Now the same drag from the middle of Mail's cell in My Apps: the list stays where
        // it is, and Mail, let go over the sheet's header, is back in its place.
        cells = myAppCellsInTheLauncher()
        XCTAssertEqual(cells.map(\.label), Self.myAppsAfterTheEdits, "My Apps before the drag straight up")
        guard cells.count == 7 else { return }
        let onMail = centre(cells[3].frame)
        drag(from: onMail, to: CGPoint(x: onMail.x, y: onMail.y - 120), pressFor: 0.1)
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(allAppsTitle.frame.minY, titleAtRest.minY, accuracy: 1,
                       "a drag 120 pt straight up that began on Mail in My Apps scrolled the list: All Apps' title went from \(titleAtRest.minY) to \(allAppsTitle.frame.minY)")
        XCTAssertEqual(allAppsTitle.frame.minX, titleAtRest.minX, accuracy: 1, "All Apps' title moved sideways")
        XCTAssertEqual(myAppsInTheLauncher(), Self.myAppsAfterTheEdits, "a drag straight up from Mail, let go outside My Apps, changed My Apps")
        XCTAssertTrue(sheet.exists, "the drag straight up closed the launcher sheet")
        XCTAssertTrue(element("launcher-edit").isSelected, "the drag straight up ended Edit mode")
        waitForBadges(Self.cellsForTwentyApps, "after the drags straight up")

        // E06-REQ-07: "calc" in Edit mode leaves Calculator alone, with its plus.
        search.tap()
        search.typeText("calc")
        let found = waitForApps(1, "searching for calc in Edit mode")
        XCTAssertEqual(found.map(\.identifier), ["allapp-Calculator"], "searching for calc in Edit mode")
        let foundBadges = waitForBadges(1, "searching for calc in Edit mode")
        XCTAssertEqual(foundBadges.map(\.identifier), ["allapp-add-Calculator"], "the badge of the one app that matches calc")
        XCTAssertEqual(foundBadges.map(\.label), ["Add Calculator to My Apps"])
        XCTAssertFalse(element("launcher-my-apps").exists, "My Apps keeps its title with no app that matches calc")
        XCTAssertFalse(element("launcher-my-apps-empty").exists, "the hint for an empty My Apps shows while searching")
        XCTAssertTrue(element("launcher-edit").isSelected, "typing in the search field ended Edit mode")
        try keepScreenshot("launcher-edit-search")
        clear.tap()
        waitForApps(Self.cellsForTwentyApps, "after the clear button")

        // E06-REQ-20: with "a" in the field, a drag in My Apps moves nothing.
        search.tap()
        search.typeText("a")
        let withA = ["Safari", "Mail", "Messages", "Calendar"]
        waitForMyApps(withA, "searching for a")
        // Let the sheet's rise to the top of the screen finish before the cells are measured.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        cells = myAppCellsInTheLauncher()
        XCTAssertEqual(cells.map(\.label), withA, "My Apps while searching for a")
        guard cells.count == 4 else { return }
        XCTAssertTrue(cells.allSatisfy { self.element("myapp-remove-\($0.label)").exists }, "the apps of My Apps lost their minus while searching")
        drag(from: centre(cells[0].frame), to: centre(cells[3].frame))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        XCTAssertEqual(myAppsInTheLauncher(), withA, "a drag moved an app in My Apps while the search field held text")
        XCTAssertTrue(clear.waitForExistence(timeout: 5), "no clear button with text in the field")
        clear.tap()
        waitForApps(Self.cellsForTwentyApps, "after the clear button the second time")
        XCTAssertEqual(myAppsInTheLauncher(), Self.myAppsAfterTheEdits, "the drag while searching changed My Apps' order")

        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(sheet.exists, "the launcher sheet closed")
        XCTAssertTrue(appOpenRequests.isEmpty, "editing My Apps asked the Mac to open \(appOpenRequests)")
        XCTAssertTrue(inputMessages.isEmpty, "editing My Apps sent the Mac \(inputMessages)")
        XCTAssertEqual(mac.appListRequestTimes.count, 1, "editing My Apps asked the Mac for its apps again")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-03, -11, -21. A tap on `launcher-done` in Edit mode ends Edit mode: the badges
    /// go, `launcher-edit` reports not selected and the sheet stays open. A tap on
    /// `launcher-edit` in Edit mode does the same. Outside Edit mode `launcher-done` closes
    /// the sheet. A swipe down from the grabber in Edit mode closes the sheet too, and the
    /// next opening shows no badge and My Apps as it was edited: without Notes, which the
    /// test removed before the swipe. With every app of My Apps removed,
    /// `launcher-my-apps-empty` reads "Tap + on an app below to add it here.", My Apps keeps
    /// its title and every app of All Apps has a plus; when Done ends Edit mode it reads "Tap
    /// Edit to add apps here."
    ///
    /// It needs no AXe; the pictures it keeps are AXe's, when the helper is running.
    func testLauncherDoneAndEditEndEditModeAndAnEmptyMyAppsSaysHowToFillIt() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        showTheDeckForTheLauncher()
        let sheet = launcherSheet, edit = element("launcher-edit"), done = element("launcher-done")
        let apps = element(DeckButton.apps.identifier)
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps")
        RunLoop.current.run(until: Date().addingTimeInterval(1))

        // E06-REQ-21: Done in Edit mode ends Edit mode, and the sheet stays.
        startEditing()
        waitForBadges(Self.cellsForTwentyApps, "in Edit mode")
        done.tap()
        waitForBadges(0, "after Done in Edit mode")
        XCTAssertFalse(edit.isSelected, "Edit still reports on after Done")
        XCTAssertTrue(edit.isEnabled, "Edit is drawn off after Done")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(sheet.exists, "Done in Edit mode closed the launcher sheet")
        XCTAssertTrue(apps.isSelected, "the Apps button does not report on with its sheet still open")
        waitForApps(Self.cellsForTwentyApps, "after Done in Edit mode")

        // E06-REQ-21: so does a tap on Edit itself.
        startEditing()
        waitForBadges(Self.cellsForTwentyApps, "in Edit mode the second time")
        edit.tap()
        waitForBadges(0, "after a tap on Edit in Edit mode")
        XCTAssertFalse(edit.isSelected, "Edit still reports on after it was tapped in Edit mode")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(sheet.exists, "a tap on Edit in Edit mode closed the launcher sheet")

        // E06-REQ-11: outside Edit mode Done closes the sheet.
        closeTheLauncher()
        XCTAssertFalse(apps.isSelected, "the Apps button still reports on after Done")

        // E06-REQ-11: a swipe down from the grabber in Edit mode closes the sheet, and the
        // next opening is outside Edit mode with the edit kept.
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "opened again")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(edit.isSelected, "the sheet opened in Edit mode")
        startEditing()
        element("myapp-remove-Notes").tap()
        let withoutNotes = ["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos"]
        waitForMyApps(withoutNotes, "after the minus on Notes")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        let grabber = sheet.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 8))
        grabber.press(forDuration: 0.05, thenDragTo: grabber.withOffset(CGVector(dx: 0, dy: 200)))
        XCTAssertTrue(waitUntilGone(sheet, 5), "a swipe down from the grabber did not close the launcher sheet in Edit mode")
        XCTAssertFalse(apps.isSelected, "the Apps button still reports on after the swipe down")
        openTheLauncher()
        waitForApps(26, "opened after the swipe down, with Notes out of My Apps")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(edit.isSelected, "the sheet opened in Edit mode after it was closed in Edit mode")
        XCTAssertEqual(badgesInTheLauncher()?.map(\.identifier), [], "badges show on the opening after the sheet was closed in Edit mode")
        XCTAssertEqual(myAppsInTheLauncher(), withoutNotes, "the edit made before the swipe down was not kept")
        XCTAssertFalse(element("launcher-my-apps-empty").exists, "the hint for an empty My Apps shows with six apps in it")

        // E06-REQ-03: every app of My Apps removed.
        startEditing()
        for (index, name) in withoutNotes.enumerated() {
            let minus = element("myapp-remove-\(name)")
            XCTAssertTrue(minus.waitForExistence(timeout: 5), "no minus on \(name)")
            minus.tap()
            waitForMyApps(Array(withoutNotes.dropFirst(index + 1)), "after the minus on \(name)")
            // Let the others close up before the next one is tapped.
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        }
        let hint = element("launcher-my-apps-empty")
        XCTAssertTrue(hint.waitForExistence(timeout: 5), "no hint in My Apps with every app removed")
        XCTAssertEqual(hint.label, "Tap + on an app below to add it here.", "the hint in Edit mode")
        XCTAssertTrue(element("launcher-my-apps").exists, "My Apps lost its title with no app in it")
        XCTAssertTrue(element("launcher-all-apps").exists, "All Apps lost its title")
        let plusses = waitForBadges(20, "with My Apps empty")
        XCTAssertTrue(plusses.allSatisfy { $0.identifier.hasPrefix("allapp-add-") }, "not every app of All Apps has a plus with My Apps empty: \(plusses)")
        waitForApps(20, "with My Apps empty")
        try keepScreenshot("launcher-edit-empty")

        done.tap()
        XCTAssertTrue(waitUntil(5) { hint.exists && hint.label == "Tap Edit to add apps here." },
                      "the hint outside Edit mode reads \"\(hint.exists ? hint.label : "nothing")\"")
        XCTAssertFalse(edit.isSelected, "Edit still reports on after Done")
        XCTAssertTrue(element("launcher-my-apps").exists, "My Apps lost its title with no app in it, outside Edit mode")
        waitForBadges(0, "after Done with My Apps empty")
        XCTAssertTrue(sheet.exists, "Done in Edit mode closed the launcher sheet")
        try keepScreenshot("launcher-my-apps-empty")
        XCTAssertTrue(appOpenRequests.isEmpty, "editing My Apps asked the Mac to open \(appOpenRequests)")
        XCTAssertEqual(mac.appListRequestTimes.count, 3, "not one request for the Mac's apps for each of the three openings")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E06-REQ-12, -16. The test removes Notes, adds Books, drags Photos to the first cell and
    /// taps Done, which ends Edit mode and leaves the sheet open. It then terminates the app
    /// with the sheet still open and launches it again without the reset: My Apps reads
    /// Photos, Finder, Safari, Mail, Messages, Calendar, Books, from the `myapp-` cells left
    /// to right, outside Edit mode. Before it clears the stand-in Mac's record for the new
    /// session, it waits until the stand-in has seen the old one end. When the stand-in
    /// Mac's next list leaves out Books, `myapp-Books` is absent and the other six are in
    /// their order; when a later list holds Books again, `myapp-Books` is last again.
    ///
    /// It needs no AXe.
    func testLauncherMyAppsIsKeptOverARestartAndHidesAnAppTheMacDoesNotList() throws {
        mac.launcher = .init(apps: StandInMac.twentyApps, hostName: mac.name)
        showTheDeckForTheLauncher()
        let sheet = launcherSheet, edit = element("launcher-edit")
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "with the Mac's twenty apps")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        waitForMyApps(Self.sevenStartingNames, "on a phone whose My Apps was never changed")

        // The three edits, and Done.
        startEditing()
        element("myapp-remove-Notes").tap()
        waitForMyApps(["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos"], "after the minus on Notes")
        element("allapp-add-Books").tap()
        waitForMyApps(["Finder", "Safari", "Mail", "Messages", "Calendar", "Photos", "Books"], "after the plus on Books")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let cells = myAppCellsInTheLauncher()
        XCTAssertEqual(cells.count, 7, "My Apps before the drag: \(cells)")
        guard cells.count == 7 else { return }
        drag(from: centre(cells[5].frame), to: centre(cells[0].frame))
        waitForMyApps(Self.myAppsAfterTheEdits, "after Photos was dragged to the first cell")
        element("launcher-done").tap()
        waitForBadges(0, "after Done")
        XCTAssertFalse(edit.isSelected, "Edit still reports on after Done")
        XCTAssertTrue(sheet.exists, "Done in Edit mode closed the launcher sheet")
        XCTAssertEqual(myAppsInTheLauncher(), Self.myAppsAfterTheEdits, "My Apps after Done")

        // Restart without the reset, with the sheet still open: what was saved is read back.
        // The stand-in Mac's record is cleared only once it has seen the old session end:
        // cleared sooner, it would record that end afterwards, and this test's last line
        // would take it for the new session ending.
        app.terminate()
        XCTAssertTrue(waitUntil(15) { self.mac.sessionClosed }, "the stand-in Mac did not see the session end when the app was terminated")
        mac.clear()
        app.launchEnvironment = mac.launchEnvironment
        app.launch()
        showTheDeckForTheLauncher()
        XCTAssertFalse(sheet.exists, "the launcher sheet is open after a restart")
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "after the restart")
        waitForMyApps(Self.myAppsAfterTheEdits, "after the restart")
        XCTAssertFalse(element("myapp-Notes").exists, "Notes is back in My Apps after the restart")
        XCTAssertFalse(edit.isSelected, "the sheet opened in Edit mode after the restart")
        XCTAssertEqual(badgesInTheLauncher()?.map(\.identifier), [], "badges show after the restart")
        try keepScreenshot("launcher-my-apps-after-restart")
        closeTheLauncher()

        // The Mac's next list leaves out Books: hidden, with the other six in order.
        mac.launcher?.apps = StandInMac.twentyApps.filter { $0.name != "Books" }
        openTheLauncher()
        waitForApps(6 + 19, "with a list that leaves out Books")
        XCTAssertFalse(element("myapp-Books").exists, "My Apps shows Books, which the Mac no longer lists")
        XCTAssertFalse(element("allapp-Books").exists, "All Apps shows Books, which the Mac no longer lists")
        XCTAssertEqual(myAppsInTheLauncher(), Array(Self.myAppsAfterTheEdits.dropLast()), "My Apps with Books gone from the Mac")
        closeTheLauncher()

        // A later list holds Books again: it is last again.
        mac.launcher?.apps = StandInMac.twentyApps
        openTheLauncher()
        waitForApps(Self.cellsForTwentyApps, "with Books in the list again")
        XCTAssertEqual(myAppsInTheLauncher(), Self.myAppsAfterTheEdits, "My Apps with Books back on the Mac")
        XCTAssertTrue(appOpenRequests.isEmpty, "the phone asked the Mac to open an app nobody tapped: \(appOpenRequests)")
        XCTAssertEqual(mac.appListRequestTimes.count, 4, "not one request for the Mac's apps for each of the four openings")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - Dictation

    // The check cannot speak into the simulator, so a stand-in recogniser in the app plays a
    // script in place of the microphone and Apple's recogniser (`ScriptedRecogniser`,
    // `DictationScript`): each tap on Microphone that starts listening plays the script's next
    // session, and past the last one a session that hears nothing. `setUp` hands each test its
    // script (`dictationScript(forTest:)`). The stand-in Mac records the text messages (code
    // 25) like every other message and types nothing. So these tests prove the phone's side:
    // the button, the bubble, what is sent and when listening stops. The real microphone,
    // Apple's recogniser and the Mac typing are untested here.
    //
    // No step waits for something that shows only for a moment: a slow simulator would miss
    // it. Where listening has to be seen to have begun, the test reads the language line the
    // app publishes when it begins (`dictation-reading`), which stays.

    /// The words the stand-in recogniser hears one after another, 0.6 s apart for 30 s, in the
    /// tests that stop listening in the middle of a phrase: no pause is long enough to end it.
    private static let wordsThatKeepComing = (1...50).map { "w\($0)" }

    /// The first `count` of those words as the recogniser reads them: "w1 w2 w3".
    private static func firstWords(_ count: Int) -> String {
        wordsThatKeepComing.prefix(count).joined(separator: " ")
    }

    /// The script the stand-in recogniser plays in each dictation test.
    private static func dictationScript(forTest name: String) -> DictationScript {
        typealias Session = DictationScript.Session
        let keepComing = wordsThatKeepComing.indices.map { DictationScript.Step.hears(firstWords($0 + 1), after: 0.6) }
        if name.contains("ShowsTheWordsAndStopsAfterThreeSecondsOfSilence") {
            // "hello world", which the recogniser goes on revising by a blank at its end for
            // 8 s, 0.4 s apart: the phrase is not over, and the bubble reads the same all that
            // time. Then nothing more. The second session hears nothing at all.
            return DictationScript(sessions: [Session(steps: DictationScript.helloWorldRevised), Session(onPhone: false)])
        }
        if name.contains("SendsEachPhraseExactly") {
            return DictationScript(sessions: [
                Session(steps: [.finishes("Hello there.", after: 0.5), .hears("how are you", after: 0.5)]),
                Session(steps: [.finishes("Ça va? Ünïcödé, 東京.", after: 0.5)]),
                Session(steps: [.finishes("one\ntwo", after: 0.5)]),
            ])
        }
        if name.contains("ASecondTapSendsTheRest") || name.contains("IsOffUntilTheFirstPicture") {
            return DictationScript(sessions: [Session(steps: keepComing)])
        }
        if name.contains("StopsWhenTheRecogniserFails") {
            // What the script holds after each failure is played only if the app went on
            // listening: then it would reach the Mac.
            return DictationScript(sessions: [
                Session(steps: [.hears("half a", after: 0.4), .fails(after: 0.3), .hears("half a sentence", after: 0.3)]),
                Session(onPhone: false, steps: [.fails(after: 0.5), .hears("too late", after: 0.3)]),
            ])
        }
        if name.contains("SaysWhichPermissionIsOff") {
            return DictationScript(sessions: [
                Session(permission: .microphoneDenied), Session(permission: .speechDenied), Session(onPhone: false),
            ])
        }
        if name.contains("InFrench") {
            return DictationScript(sessions: [Session(onPhone: true), Session(onPhone: false)])
        }
        // The history tests: each session's one note is finished half a second after the tap,
        // and nothing more is heard, so the session ends by itself 3 s later. The first test
        // has a fourth session, whose words keep coming: Microphone is held in the middle of it.
        if name.contains("HistoryOpensOnALongPressAndATapOnAnEntry") {
            return DictationScript(sessions: historyNotes.map { Session(steps: [.finishes($0, after: 0.5)]) }
                                   + [Session(steps: keepComing)])
        }
        if name.contains("HistoryDeletesOneEntry") {
            return DictationScript(sessions: historyNotes.map { Session(steps: [.finishes($0, after: 0.5)]) })
        }
        if name.contains("HistoryOpensOnALongPressInLayoutsBAndC") {
            return DictationScript(sessions: [historyNoteInB, historyNoteInC].map { Session(steps: [.finishes($0, after: 0.5)]) })
        }
        return DictationScript()
    }

    /// E07-REQ-01, -02, -03, -13, -14, -18, -19, -20, -28, in layout A. Microphone carries the
    /// label "Dictate" and does not report selected. A tap starts listening: the stand-in
    /// recogniser hears "hello world", the button reports selected, still labelled "Dictate",
    /// and `dictation-bubble` reads "hello world". When no new words come the stand-in Mac
    /// receives "hello world" once, as text and with no key, and after 3 s the button stops
    /// reporting selected and the bubble is gone. A second tap listens again; with nothing
    /// heard it stops by itself, no sooner than 3 s after the tap, and sends nothing.
    ///
    /// It needs no AXe.
    func testDictationMicrophoneListensShowsTheWordsAndStopsAfterThreeSecondsOfSilence() throws {
        showTheDeckForDictation()
        let microphone = microphone, bubble = dictationBubble
        XCTAssertEqual(microphone.label, "Dictate")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on before any tap")
        XCTAssertFalse(bubble.exists, "the words bubble shows before any tap")
        XCTAssertEqual(dictationReading, "", "the app says it has listened before any tap")
        mac.clear()

        microphone.tap()
        XCTAssertTrue(waitUntil(8) { bubble.exists && bubble.label == "hello world" },
                      "the words bubble does not read \"hello world\": \(bubble.exists ? bubble.label : "no bubble")")
        XCTAssertTrue(microphone.isSelected, "Microphone does not report on while the phone listens")
        XCTAssertEqual(microphone.label, "Dictate", "Microphone's label while listening")
        XCTAssertTrue(element("stream").exists, "the picture is gone while the phone listens")
        XCTAssertTrue(element("key-h").exists, "the keys are gone while the phone listens")

        // No new words: the phrase goes to the Mac, and 3 s after the last of them listening stops.
        XCTAssertTrue(waitUntil(20) { !self.dictatedTexts.isEmpty }, "the Mac never received the phrase; it got \(mac.messages)")
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop after 3 s without new words")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after listening stopped")
        XCTAssertEqual(microphone.label, "Dictate", "Microphone's label after listening")
        assertDictated(["hello world"], "after the first session")
        XCTAssertTrue(inputMessages.isEmpty, "dictation also sent \(inputMessages)")

        // Nothing heard from the start: listening stops by itself 3 s after it began.
        let tapped = Date()
        microphone.tap()
        XCTAssertTrue(waitUntil(8) { self.dictationReading.hasSuffix(", server") },
                      "a second tap on Microphone did not start listening; the app's reading is \"\(dictationReading)\"")
        _ = waitUntil(1) { microphone.isSelected }
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop with nothing heard")
        let listened = Date().timeIntervalSince(tapped)
        XCTAssertGreaterThanOrEqual(listened, 3, "listening with nothing heard stopped \(listened) s after the tap, before 3 s of silence")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after the silence")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        assertDictated(["hello world"], "after a session with nothing heard")
        XCTAssertTrue(inputMessages.isEmpty, "a session with nothing heard sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-03, -04, -05, -06, with the taps in layout B. The stand-in recogniser finishes
    /// "Hello there." and then hears "how are you": the stand-in Mac receives "Hello there."
    /// and then " how are you", with the joining space, as text and with no key. In a second
    /// session it finishes "Ça va? Ünïcödé, 東京." and in a third "one", a line break, "two":
    /// the Mac receives each exactly, letter for letter, the line break inside the text.
    ///
    /// AXe opens the phone, to reach More; the taps are the test runner's.
    func testDictationSendsEachPhraseExactlyWithTheJoiningSpaceInLayoutB() throws {
        try unfoldToReachMore()
        connect()
        showLayoutB()
        let microphone = microphone
        XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "Microphone is drawn off in layout B while the picture shows")
        XCTAssertEqual(microphone.label, "Dictate")
        mac.clear()

        microphone.tap()
        XCTAssertTrue(waitUntil(20) { self.dictatedTexts.count >= 2 },
                      "the Mac did not receive two phrases; it got \(dictatedTexts)")
        assertDictated(["Hello there.", " how are you"], "the two phrases of the first session")
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop after the first session's words")
        XCTAssertTrue(keys.isEmpty, "the phrases also arrived as keys: \(keys)")

        // A new session starts with no space in front, whatever the one before it sent.
        mac.clear()
        microphone.tap()
        XCTAssertTrue(waitUntil(20) { !self.dictatedTexts.isEmpty }, "the Mac did not receive the second session's phrase")
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop after the second session's words")
        assertDictated(["Ça va? Ünïcödé, 東京."], "the second session")

        mac.clear()
        microphone.tap()
        XCTAssertTrue(waitUntil(20) { !self.dictatedTexts.isEmpty }, "the Mac did not receive the third session's phrase")
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop after the third session's words")
        assertDictated(["one\ntwo"], "the third session")
        XCTAssertTrue(inputMessages.isEmpty, "dictation also sent \(inputMessages)")
        XCTAssertTrue(deckIsLayoutB, "the deck left layout B")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-02, -16, -17, -20, with the taps in layout C. While the stand-in recogniser's
    /// words are still arriving, 0.6 s apart, a second tap on Microphone stops listening: the
    /// stand-in Mac receives the words heard and not yet sent once, whole words from the
    /// first on, the icon stops reporting selected, the bubble is gone, and nothing more
    /// arrives although the script has words left.
    ///
    /// AXe opens the phone, to reach More. The icons take the taps XCUITest sends, as in the
    /// other layout C tests.
    func testDictationASecondTapSendsTheRestOnceAndHidesTheBubbleInLayoutC() throws {
        try unfoldToReachMore()
        connect()
        showLayoutC()
        let microphone = microphone, bubble = dictationBubble
        XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "Microphone is drawn off in layout C while the picture shows")
        XCTAssertEqual(microphone.label, "Dictate")
        mac.clear()

        microphone.tap()
        XCTAssertTrue(waitUntil(10) { bubble.exists && bubble.label.contains("w") },
                      "the words bubble shows no words: \(bubble.exists ? bubble.label : "no bubble")")
        XCTAssertTrue(microphone.isSelected, "Microphone does not report on while the phone listens")
        XCTAssertTrue(dictatedTexts.isEmpty, "words were sent while the phrase was still being heard: \(dictatedTexts)")

        microphone.tap()
        XCTAssertTrue(waitUntil(10) { !microphone.isSelected }, "a second tap on Microphone did not stop listening")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after the second tap")
        XCTAssertTrue(waitUntil(5) { !self.dictatedTexts.isEmpty }, "the words not yet sent never reached the Mac")
        // The script has words left for many seconds: none of them arrives.
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        let sent = dictatedTexts
        XCTAssertEqual(sent.count, 1, "the rest was not sent once: \(sent)")
        XCTAssertTrue((1...Self.wordsThatKeepComing.count).contains { Self.firstWords($0) == sent.first },
                      "the rest is not the words heard, from the first on: \(sent)")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on again")
        XCTAssertFalse(bubble.exists, "the words bubble came back")
        XCTAssertTrue(inputMessages.isEmpty, "dictation also sent \(inputMessages)")
        XCTAssertTrue(deckIsLayoutC, "the deck left layout C")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-13, -17. The stand-in recogniser fails after hearing "half a": listening stops
    /// and the stand-in Mac receives "half a". It fails again in a session with nothing heard:
    /// listening stops and the Mac receives no text. Each script goes on after the failure
    /// with words that would reach the Mac if the app had gone on listening; none does.
    ///
    /// It needs no AXe.
    func testDictationStopsWhenTheRecogniserFailsAndSendsWhatWasHeard() throws {
        showTheDeckForDictation()
        let microphone = microphone, bubble = dictationBubble
        mac.clear()

        microphone.tap()
        XCTAssertTrue(waitUntil(15) { !self.dictatedTexts.isEmpty }, "the words heard before the failure never reached the Mac")
        XCTAssertTrue(waitUntil(10) { !microphone.isSelected }, "listening did not stop when the recogniser failed")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after the failure")
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        assertDictated(["half a"], "after a failure with words heard")
        XCTAssertFalse(app.alerts.firstMatch.exists, "the failure raised an alert")
        XCTAssertFalse(dictationMessage.exists, "the failure showed a message")

        // Nothing heard, then a failure.
        mac.clear()
        microphone.tap()
        XCTAssertTrue(waitUntil(8) { self.dictationReading.hasSuffix(", server") },
                      "a tap on Microphone did not start the second session; the app's reading is \"\(dictationReading)\"")
        _ = waitUntil(1) { microphone.isSelected }
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop when the recogniser failed with nothing heard")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after the second failure")
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        assertDictated([], "after a failure with nothing heard")
        XCTAssertFalse(app.alerts.firstMatch.exists, "the failure raised an alert")
        XCTAssertTrue(inputMessages.isEmpty, "dictation also sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-12. With the microphone denied, a tap on Microphone shows `dictation-message`
    /// reading that microphone access is off and where to turn it on; the button does not
    /// report selected and no bubble shows. A tap on the message hides it. With speech
    /// recognition denied the next tap shows the message for that. The tap after it hides the
    /// message and, both now granted, listens. Nothing is sent to the Mac throughout.
    ///
    /// It needs no AXe.
    func testDictationSaysWhichPermissionIsOffAndHowToTurnItOn() throws {
        showTheDeckForDictation()
        let microphone = microphone, bubble = dictationBubble, message = dictationMessage
        mac.clear()

        microphone.tap()
        XCTAssertTrue(message.waitForExistence(timeout: 5), "no message with the microphone denied")
        XCTAssertEqual(message.label, "Microphone access is off. Turn it on in Settings → Privacy & Security → Microphone → Sidecar Mini.")
        XCTAssertEqual(message.label, DictationPermission.microphoneOff)
        XCTAssertFalse(microphone.isSelected, "Microphone reports on with the microphone denied")
        XCTAssertFalse(bubble.exists, "the words bubble shows with the microphone denied")
        XCTAssertEqual(dictationReading, "", "the app listened with the microphone denied")
        // Over the picture, its bottom 12 pt above the fold line, in the middle of the width.
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(window.midY - message.frame.maxY, 12, accuracy: 1, "the message does not end 12 pt above the fold line")
        XCTAssertEqual(message.frame.midX, window.midX, accuracy: 1, "the message is not in the middle of the screen's width")
        message.tap()
        XCTAssertTrue(waitUntil(5) { !message.exists }, "a tap on the message did not hide it")

        microphone.tap()
        XCTAssertTrue(message.waitForExistence(timeout: 5), "no message with speech recognition denied")
        XCTAssertEqual(message.label,
                       "Speech recognition is off. Turn it on in Settings → Privacy & Security → Speech Recognition → Sidecar Mini.")
        XCTAssertEqual(message.label, DictationPermission.speechOff)
        XCTAssertFalse(microphone.isSelected, "Microphone reports on with speech recognition denied")
        XCTAssertFalse(bubble.exists, "the words bubble shows with speech recognition denied")
        XCTAssertEqual(dictationReading, "", "the app listened with speech recognition denied")

        // The next tap on Microphone hides the message; both are granted now, so it listens.
        microphone.tap()
        XCTAssertTrue(waitUntil(5) { !message.exists }, "the next tap on Microphone did not hide the message")
        XCTAssertTrue(waitUntil(8) { self.dictationReading.hasSuffix(", server") },
                      "with both granted the tap did not start listening; the app's reading is \"\(dictationReading)\"")
        _ = waitUntil(1) { microphone.isSelected }
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop with nothing heard")
        XCTAssertFalse(message.exists, "the message came back")
        assertDictated([], "with a permission denied")
        XCTAssertTrue(inputMessages.isEmpty, "the denied taps sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-25, -26, -27. The app is launched with French as the phone's language. The
    /// stand-in recogniser knows French of France and of Canada and says French can be
    /// recognised on the phone: `dictation-reading` reads "fr-FR, on phone". In the next
    /// session it says it cannot: the reading is "fr-FR, server".
    ///
    /// It needs no AXe.
    func testDictationInFrenchAsksForFrenchOnThePhoneThenOnTheServer() throws {
        showTheDeckForDictation()
        let microphone = microphone
        XCTAssertTrue(element(Dictation.Identifier.reading).exists, "the app publishes no dictation reading")
        XCTAssertEqual(dictationReading, "", "the app says it has listened before any tap")
        XCTAssertEqual(microphone.label, "Dictate")

        microphone.tap()
        XCTAssertTrue(waitUntil(8) { self.dictationReading == "fr-FR, on phone" },
                      "the first session's reading is \"\(dictationReading)\", not \"fr-FR, on phone\"")
        _ = waitUntil(1) { microphone.isSelected }
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop with nothing heard")

        microphone.tap()
        XCTAssertTrue(waitUntil(8) { self.dictationReading == "fr-FR, server" },
                      "the second session's reading is \"\(dictationReading)\", not \"fr-FR, server\"")
        _ = waitUntil(1) { microphone.isSelected }
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop with nothing heard")
        XCTAssertFalse(dictationMessage.exists, "a permission message shows")
        assertDictated([], "with nothing heard")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-01, -17 and the deck's button rules. While the Mac has sent no picture the
    /// session is not streaming: Microphone reports itself not enabled, and a tap on it starts
    /// nothing. With the first picture it is enabled. A finger that slides off it before
    /// lifting starts nothing. A tap starts listening; when the deck goes away while words are
    /// still arriving, listening stops and the stand-in Mac receives the words not yet sent
    /// once. Back with the deck, Microphone does not report selected.
    ///
    /// AXe opens the phone, to reach More; the touches are the test runner's.
    func testDictationMicrophoneIsOffUntilTheFirstPictureAndStopsWhenTheDeckGoes() throws {
        try unfoldToReachMore()
        mac.holdsFirstPicture = true
        tapMac()
        let waiting = app.staticTexts["Waiting for the Mac…"]
        XCTAssertTrue(waiting.waitForExistence(timeout: 20), "the phone is not waiting for the Mac's first picture")
        // While the session is not streaming the controls are on screen, in its middle. Laptop
        // layout "On" brings the deck up beside them.
        app.segmentedControls.firstMatch.buttons["On"].tap()
        let microphone = microphone, bubble = dictationBubble
        XCTAssertTrue(microphone.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertEqual(microphone.label, "Dictate")
        XCTAssertFalse(microphone.isEnabled, "the Microphone button is not drawn off while the Mac's picture is not showing")
        microphone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(dictationReading, "", "a tap on Microphone started listening while the Mac's picture was not showing")
        XCTAssertFalse(microphone.isSelected, "the Microphone button reports on while it is off")
        XCTAssertFalse(bubble.exists, "the words bubble shows while Microphone is off")
        XCTAssertFalse(dictationMessage.exists, "a permission message shows while Microphone is off")
        XCTAssertTrue(inputMessages.isEmpty, "a tap on Microphone while it was off sent \(inputMessages)")
        XCTAssertTrue(waiting.exists, "the phone stopped waiting for the Mac's first picture before it was sent")

        // The first picture: the session is streaming and Microphone is no longer off.
        mac.sendFirstPicture()
        XCTAssertTrue(waitForSession(10), "no session after the Mac's first picture")
        XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "the Microphone button stayed off with the Mac's picture showing")
        XCTAssertEqual(dictationReading, "", "the app listened by itself")

        // Sliding off before lifting starts nothing.
        mac.clear()
        let away = element("key-g").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        microphone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.2, thenDragTo: away, withVelocity: .slow, thenHoldForDuration: 0.2)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(dictationReading, "", "sliding off Microphone started listening")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after a finger slid off it")
        XCTAssertTrue(inputMessages.isEmpty, "sliding off Microphone sent \(inputMessages)")

        // A tap listens; the words keep arriving while the deck goes away.
        microphone.tap()
        XCTAssertTrue(waitUntil(10) { bubble.exists && bubble.label.contains("w") },
                      "the words bubble shows no words: \(bubble.exists ? bubble.label : "no bubble")")
        XCTAssertTrue(microphone.isSelected, "Microphone does not report on while the phone listens")
        XCTAssertNotEqual(dictationReading, "", "the app does not say it listened")
        XCTAssertTrue(dictatedTexts.isEmpty, "words were sent while the phrase was still being heard: \(dictatedTexts)")
        chooseLaptopLayout("Off")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button with Laptop layout off")
        XCTAssertTrue(waitUntil(5) { !self.dictatedTexts.isEmpty }, "the words not yet sent never reached the Mac when the deck went away")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after the deck went away")
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        let sent = dictatedTexts
        XCTAssertEqual(sent.count, 1, "the rest was not sent once when the deck went away: \(sent)")
        XCTAssertTrue((1...Self.wordsThatKeepComing.count).contains { Self.firstWords($0) == sent.first },
                      "the rest is not the words heard, from the first on: \(sent)")

        chooseLaptopLayout("On")
        XCTAssertTrue(microphone.waitForExistence(timeout: 5), "no deck with Laptop layout on again")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after the deck came back")
        XCTAssertFalse(bubble.exists, "the words bubble came back with the deck")
        XCTAssertEqual(dictatedTexts.count, 1, "more text arrived after listening stopped: \(dictatedTexts)")
        XCTAssertTrue(inputMessages.isEmpty, "dictation also sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // The dictation history. A long press on Microphone opens it; the test runner holds the
    // button for a second, twice the hold time. The stand-in recogniser plays one note for
    // each tap on Microphone, and the session ends by itself 3 s after it, which is when its
    // text joins the history. The stand-in Mac only records the text a resend sends it.

    /// The notes of the two history tests in layout A, one for each listening session, in the
    /// order they are dictated.
    private static let historyNotes = ["first note", "second note", "third note"]
    /// The same notes as the history lists them: newest first.
    private static let historyNewestFirst = ["third note", "second note", "first note"]
    /// The notes of the history test in layouts B and C: the one dictated in B before any
    /// hold, and the one a short tap dictates in C after the holds.
    private static let historyNoteInB = "only note"
    private static let historyNoteInC = "tapped note"

    /// E07-REQ-07, -11, -21, INV-1, in layout A. While the Mac's picture is not showing,
    /// Microphone is "off" and holding it for 1 s opens nothing. With the picture, before any
    /// session, holding `deck-mic` for
    /// 1 s opens `dictation-history` with `dictation-history-empty` and Clear All not enabled;
    /// Microphone does not report selected, no bubble shows, the app has not listened, and
    /// Done closes the sheet. After the sessions "first note", "second note" and "third
    /// note", a hold opens the history listing `dictation-history-entry-0`, `-1`, `-2`
    /// labelled "third note", "second note", "first note", with the stand-in Mac sent
    /// nothing. A tap on "first note" closes the history, and the Mac receives exactly one
    /// text "first note" and no key. Opened again, the history lists the same three in the
    /// same order: a resend changes nothing. A hold while the phone listens, with words still
    /// arriving, stops listening and opens the history: the Mac receives the words not yet
    /// sent once, and they are the first entry.
    ///
    /// It needs no AXe; the picture it keeps is AXe's, when the helper is running.
    func testDictationHistoryOpensOnALongPressAndATapOnAnEntryResendsIt() throws {
        // Microphone is "off" until the Mac's first picture: a hold opens nothing then.
        mac.holdsFirstPicture = true
        tapMac()
        let waiting = app.staticTexts["Waiting for the Mac…"]
        XCTAssertTrue(waiting.waitForExistence(timeout: 20), "the phone is not waiting for the Mac's first picture")
        app.segmentedControls.firstMatch.buttons["On"].tap()
        let microphone = microphone, bubble = dictationBubble, sheet = historySheet
        let clearAll = element(DictationHistory.Identifier.clear), empty = element(DictationHistory.Identifier.empty)
        XCTAssertTrue(microphone.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        XCTAssertFalse(microphone.isEnabled, "the Microphone button is not drawn off while the Mac's picture is not showing")
        microphone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(sheet.exists, "holding Microphone opened the dictation history while the Mac's picture was not showing")
        XCTAssertEqual(dictationReading, "", "holding Microphone started listening while the Mac's picture was not showing")
        XCTAssertFalse(microphone.isSelected, "the Microphone button reports on while it is off")
        XCTAssertTrue(inputMessages.isEmpty, "a hold on Microphone while it was off sent \(inputMessages)")
        mac.sendFirstPicture()
        XCTAssertTrue(waitForSession(10), "no session after the Mac's first picture")
        XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "the Microphone button stayed off with the Mac's picture showing")
        XCTAssertFalse(sheet.exists, "the dictation history is open before any hold")
        mac.clear()

        // Before any session: the hold opens an empty history and nothing listens.
        openTheHistory("before any session")
        XCTAssertTrue(empty.exists, "an empty history does not show \(DictationHistory.Identifier.empty)")
        XCTAssertEqual(empty.label, "No dictations yet")
        XCTAssertEqual(historyEntries, [], "the history lists entries before any session")
        XCTAssertTrue(app.staticTexts["Dictation History"].exists, "the sheet has no title \"Dictation History\"")
        XCTAssertTrue(clearAll.exists, "the sheet has no Clear All")
        XCTAssertFalse(clearAll.isEnabled, "Clear All is not drawn off while the history is empty")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after a hold")
        XCTAssertFalse(bubble.exists, "the words bubble shows after a hold")
        XCTAssertEqual(dictationReading, "", "a hold on Microphone started listening")
        XCTAssertTrue(element("stream").exists, "the picture is gone while the history is open")
        closeTheHistory()
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after Done")
        XCTAssertEqual(dictationReading, "", "the app listened after the history closed")
        assertDictated([], "after a hold with an empty history")
        XCTAssertTrue(inputMessages.isEmpty, "a hold on Microphone sent \(inputMessages)")

        // Three sessions, each one note.
        for note in Self.historyNotes { dictate(note) }
        assertDictated(Self.historyNotes, "after the three sessions")
        XCTAssertFalse(sheet.exists, "the dictation history opened by itself")
        mac.clear()

        openTheHistory("after three sessions")
        XCTAssertEqual(historyEntries, Self.historyNewestFirst, "the history after the three sessions")
        XCTAssertFalse(empty.exists, "the empty line shows beside the entries")
        XCTAssertTrue(clearAll.isEnabled, "Clear All is drawn off with entries in the history")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after a hold")
        XCTAssertFalse(bubble.exists, "the words bubble shows after a hold")
        XCTAssertTrue(element("stream").exists, "the picture is gone while the history is open")
        try keepScreenshot("dictation-history-three-entries")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        assertDictated([], "after the hold that opened the history")

        // A tap on the oldest entry sends it once and closes the history.
        let first = element(DictationHistory.Identifier.entry(2))
        XCTAssertEqual(first.label, "first note")
        first.tap()
        XCTAssertTrue(waitUntilGone(sheet, 5), "a tap on an entry did not close the dictation history")
        XCTAssertTrue(waitUntil(10) { !self.dictatedTexts.isEmpty }, "the Mac never received the entry that was tapped")
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        assertDictated(["first note"], "after a tap on the entry \"first note\"")
        XCTAssertTrue(inputMessages.isEmpty, "the resend also sent \(inputMessages)")
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after a resend")
        XCTAssertFalse(bubble.exists, "the words bubble shows after a resend")

        // The resend changed nothing in the history.
        openTheHistory("after the resend")
        XCTAssertEqual(historyEntries, Self.historyNewestFirst, "the history after a resend")
        closeTheHistory()
        assertDictated(["first note"], "after the history was opened and closed again")

        // A hold while the phone listens, the words still arriving: listening stops first, so
        // the words not yet sent reach the Mac once and are the first entry of the history.
        mac.clear()
        microphone.tap()
        XCTAssertTrue(waitUntil(10) { bubble.exists && bubble.label.contains("w") },
                      "the words bubble shows no words: \(bubble.exists ? bubble.label : "no bubble")")
        XCTAssertTrue(microphone.isSelected, "Microphone does not report on while the phone listens")
        openTheHistory("while the phone listens")
        XCTAssertTrue(waitUntil(5) { !microphone.isSelected }, "Microphone still reports on after a hold while the phone listened")
        XCTAssertTrue(waitUntil(5) { !bubble.exists }, "the words bubble stayed after a hold while the phone listened")
        XCTAssertTrue(waitUntil(5) { !self.dictatedTexts.isEmpty }, "the words not yet sent never reached the Mac when Microphone was held")
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        let rest = dictatedTexts
        XCTAssertEqual(rest.count, 1, "the rest was not sent once when Microphone was held: \(rest)")
        XCTAssertTrue((1...Self.wordsThatKeepComing.count).contains { Self.firstWords($0) == rest.first },
                      "the rest is not the words heard, from the first on: \(rest)")
        XCTAssertEqual(historyEntries, rest + Self.historyNewestFirst, "the history after a hold while the phone listened")
        XCTAssertTrue(inputMessages.isEmpty, "a hold while the phone listened also sent \(inputMessages)")
        closeTheHistory()
        XCTAssertFalse(microphone.isSelected, "Microphone reports on after the history closed")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-10, -22, -23, -24, in layout A. With "third note", "second note" and "first
    /// note" in the history, a swipe to the left on "second note" deletes it: the history
    /// lists "third note", "first note". Clear All asks "Clear all dictations?"; Cancel keeps
    /// both. After the app is terminated and launched without the reset, the history lists
    /// the same two in the same order. Clear All, confirmed, leaves
    /// `dictation-history-empty`, no entry and Clear All not enabled, with the sheet still
    /// open; after another restart the history is still empty. Nothing is sent to the
    /// stand-in Mac by any of it.
    ///
    /// AXe opens the phone, to reach More, and takes the picture the test keeps. The swipe is
    /// the test runner's.
    func testDictationHistoryDeletesOneEntryAsksBeforeClearAllAndIsKeptOverARestart() throws {
        try unfoldToReachMore()
        showTheDeckForDictation()
        let sheet = historySheet
        let clearAll = element(DictationHistory.Identifier.clear), empty = element(DictationHistory.Identifier.empty)
        let question = app.alerts["Clear all dictations?"]
        let afterTheSwipe = ["third note", "first note"]
        mac.clear()
        for note in Self.historyNotes { dictate(note) }
        mac.clear()
        openTheHistory("after three sessions")
        XCTAssertEqual(historyEntries, Self.historyNewestFirst, "the history after the three sessions")

        // A swipe to the left on the middle entry. A swipe all the way deletes it at once; a
        // shorter one uncovers Delete, which then deletes it.
        let second = element(DictationHistory.Identifier.entry(1))
        XCTAssertEqual(second.label, "second note")
        second.swipeLeft()
        if !waitUntil(3, { self.historyEntries == afterTheSwipe }) {
            let delete = app.buttons["Delete"]
            XCTAssertTrue(delete.waitForExistence(timeout: 3), "a swipe to the left on an entry neither deleted it nor uncovered Delete")
            delete.tap()
        }
        XCTAssertTrue(waitUntil(5) { self.historyEntries == afterTheSwipe },
                      "the history reads \(historyEntries) after \"second note\" was swiped away, not \(afterTheSwipe)")
        XCTAssertTrue(sheet.exists, "deleting an entry closed the dictation history")
        XCTAssertTrue(clearAll.isEnabled, "Clear All is drawn off with two entries left")

        // Clear All asks first, and Cancel keeps every entry.
        clearAll.tap()
        XCTAssertTrue(question.waitForExistence(timeout: 5), "Clear All did not ask \"Clear all dictations?\"")
        XCTAssertEqual(historyEntries, afterTheSwipe, "the history changed before the question was answered")
        XCTAssertTrue(question.buttons["Clear All"].exists, "the question has no Clear All")
        question.buttons["Cancel"].tap()
        XCTAssertTrue(waitUntilGone(question, 5), "Cancel did not close the question")
        XCTAssertEqual(historyEntries, afterTheSwipe, "the history after Cancel")
        XCTAssertTrue(sheet.exists, "Cancel closed the dictation history")

        // Nothing reached the Mac from the hold, the swipe, Clear All or Cancel.
        assertDictated([], "after the swipe, Clear All and Cancel")
        XCTAssertTrue(inputMessages.isEmpty, "the swipe, Clear All and Cancel sent \(inputMessages)")

        // Restart without the reset, with the sheet still open: what was saved is read back.
        // The stand-in Mac's record is cleared only once it has seen the old session end.
        app.terminate()
        XCTAssertTrue(waitUntil(15) { self.mac.sessionClosed }, "the stand-in Mac did not see the session end when the app was terminated")
        mac.clear()
        app.launchEnvironment = mac.launchEnvironment
        app.launch()
        showTheDeckForDictation()
        XCTAssertFalse(sheet.exists, "the dictation history is open after a restart")
        openTheHistory("after a restart")
        XCTAssertEqual(historyEntries, afterTheSwipe, "the history after a restart")
        XCTAssertFalse(empty.exists, "the empty line shows after a restart")
        try keepScreenshot("dictation-history-after-restart")

        // Clear All, confirmed: empty, with the sheet still open.
        clearAll.tap()
        XCTAssertTrue(question.waitForExistence(timeout: 5), "Clear All did not ask \"Clear all dictations?\" after the restart")
        question.buttons["Clear All"].tap()
        XCTAssertTrue(waitUntilGone(question, 5), "Clear All did not close the question")
        XCTAssertTrue(waitUntil(5) { empty.exists }, "the history does not show \(DictationHistory.Identifier.empty) after Clear All")
        XCTAssertEqual(historyEntries, [], "the history after Clear All")
        XCTAssertFalse(clearAll.isEnabled, "Clear All is not drawn off after it emptied the history")
        XCTAssertTrue(sheet.exists, "Clear All closed the dictation history")
        closeTheHistory()
        assertDictated([], "after the restart and the confirmed Clear All")
        XCTAssertTrue(inputMessages.isEmpty, "the confirmed Clear All sent \(inputMessages)")

        // Still empty after another restart.
        app.terminate()
        XCTAssertTrue(waitUntil(15) { self.mac.sessionClosed }, "the stand-in Mac did not see the session end when the app was terminated again")
        mac.clear()
        app.launch()
        showTheDeckForDictation()
        openTheHistory("after the second restart")
        XCTAssertTrue(empty.exists, "the history is not empty after Clear All and a restart")
        XCTAssertEqual(historyEntries, [], "the history after Clear All and a restart")
        XCTAssertFalse(clearAll.isEnabled, "Clear All is not drawn off after Clear All and a restart")
        assertDictated([], "after deleting, clearing and two restarts")
        XCTAssertTrue(inputMessages.isEmpty, "the history sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E07-REQ-21, with the holds in layouts B and C. After one session, "only note", holding
    /// `deck-mic` for 1 s in layout B opens `dictation-history` with that entry: Microphone
    /// does not report selected, no bubble shows, and the stand-in Mac receives nothing. The
    /// same in layout C, where the button is an icon on the trackpad: no click and no pointer
    /// move either. A short tap on the icon afterwards still listens: the Mac receives
    /// "tapped note", which is then first in the history.
    ///
    /// AXe opens the phone, to reach More. The icons take the touches XCUITest sends, as in the
    /// other layout C tests.
    func testDictationHistoryOpensOnALongPressInLayoutsBAndC() throws {
        try unfoldToReachMore()
        connect()
        showLayoutB()
        let microphone = microphone, bubble = dictationBubble, sheet = historySheet
        XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "Microphone is drawn off in layout B while the picture shows")
        mac.clear()
        dictate(Self.historyNoteInB)
        let reading = dictationReading
        XCTAssertNotEqual(reading, "", "the app does not say it listened")
        mac.clear()

        for layout in ["B", "C"] {
            if layout == "C" {
                showLayoutC()
                XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "Microphone is drawn off in layout C while the picture shows")
                mac.clear()
            }
            openTheHistory("in layout \(layout)")
            XCTAssertEqual(historyEntries, [Self.historyNoteInB], "the history in layout \(layout)")
            XCTAssertFalse(microphone.isSelected, "layout \(layout): Microphone reports on after a hold")
            XCTAssertFalse(bubble.exists, "layout \(layout): the words bubble shows after a hold")
            XCTAssertTrue(element("stream").exists, "layout \(layout): the picture is gone while the history is open")
            closeTheHistory()
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            XCTAssertFalse(microphone.isSelected, "layout \(layout): Microphone reports on after the history closed")
            assertDictated([], "after a hold on Microphone in layout \(layout)")
            XCTAssertTrue(inputMessages.isEmpty, "layout \(layout): a hold on Microphone sent \(inputMessages)")
        }
        XCTAssertTrue(deckIsLayoutC, "the deck left layout C")

        // A short tap still listens: the script's second session.
        dictate(Self.historyNoteInC)
        assertDictated([Self.historyNoteInC], "after a short tap on Microphone in layout C")
        XCTAssertTrue(inputMessages.isEmpty, "dictation also sent \(inputMessages)")
        openTheHistory("after the tap's session")
        XCTAssertEqual(historyEntries, [Self.historyNoteInC, Self.historyNoteInB], "the history after the tap's session")
        closeTheHistory()
        XCTAssertFalse(sheet.exists, "the dictation history came back")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - More menu

    // The More menu's tests (E08-REQ-23). The stand-in Mac plays the real Mac: it answers a
    // Copy request with whatever the test wrote, presses no key and has no clipboard, and only
    // records the text that Paste and Type send, typing it nowhere. The simulator's clipboard
    // is set and read on the Mac by `PhoneSimTests/fold-helper.py` with `xcrun simctl pbcopy`
    // and `pbpaste`, so the tests that name the clipboard fail without the helper, as the
    // tests that fold or turn the phone do. Autocorrect is not tested. A text over 1 MB is not
    // tried here, for Paste or for Type: those two cases rest on SidecarKit's tests of
    // `PasteRule` and `TypeBoxRule` (`TextTransferTests`). All of these tests are compiled
    // and have never run.

    /// The ten tiles' identifiers in the requirement's order (E08-REQ-01).
    private static let moreTilesInOrder = ["more-apps", "more-dictate", "more-type", "more-copy", "more-paste",
                                           "more-history", "more-send", "more-display", "more-quality", "more-siri"]
    /// The seven items this build does not wire: their tiles are "off".
    private static let moreItemsNotBuilt: [MoreItem] = [.apps, .dictate, .history, .display, .send, .quality, .siri]
    /// The three items this build wires.
    private static let moreItemsBuilt: [MoreItem] = [.type, .copy, .paste]

    /// E08-REQ-01, -02. With Laptop layout "On", a tap on `deck-more` raises `more-panel` over
    /// the deck: the header "More" with Done, then the ten tiles `more-apps` to `more-siri`,
    /// five to a row in two rows in the requirement's order (read from their frames), each a
    /// button labelled with its name. The panel opens at its top: all ten tiles lie wholly
    /// inside it with no scrolling, and the three that are built report hittable. Scrolled to
    /// its end it shows `layout-a`, then the swipe switch, then `more-connection`, the last
    /// row, with the header where it was. The floating … does not show beside the deck.
    ///
    /// What "off" tiles report as hittable has not been seen on the simulator, so for those
    /// seven only the frames are compared. The phone is turned by AXe through `FoldHelper`;
    /// with no helper running this test fails. Compiled, never run.
    func testMorePanelShowsTheHeaderAndTheTenTilesInOrderAndScrollsToItsLastRow() throws {
        try showTheDeckUprightForTheStrip()
        let panel = morePanel, done = element(MoreMenu.Identifier.done)
        XCTAssertFalse(panel.exists, "the More panel is open before More was tapped")
        XCTAssertFalse(showControls.exists, "the floating … button shows beside the deck")
        XCTAssertEqual(MoreItem.allCases.map(\.identifier), Self.moreTilesInOrder, "the ten items' identifiers or their order")

        deckMore.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "More did not open the panel")
        // Let the panel's 0.25 s rise finish before it is measured.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        try keepScreenshot("more-panel")
        XCTAssertTrue(deckMore.isSelected, "the More button does not report on")
        XCTAssertTrue(element("stream").exists, "the picture is gone while the panel is open")
        XCTAssertLessThanOrEqual(element("stream").frame.maxY, panel.frame.minY + 1, "the panel covers the picture")

        // The header.
        let title = morePanelTitle
        XCTAssertTrue(title.exists, "the panel's header does not read More")
        XCTAssertTrue(done.exists, "no Done in the panel's header")
        XCTAssertEqual(done.label, "Done")
        XCTAssertFalse(element(MoreMenu.Identifier.offline).exists, "the panel says it is not connected while the picture shows")
        let headerEnd = panel.frame.minY + MorePanelLayout.headerHeight
        XCTAssertLessThanOrEqual(title.frame.maxY, headerEnd + 1, "More is not in the header")
        XCTAssertLessThanOrEqual(done.frame.maxY, headerEnd + 1, "Done is not in the header")
        let titleAtTheTop = title.frame, doneAtTheTop = done.frame

        // The ten tiles: two rows of five, in order, each inside the panel.
        XCTAssertEqual(moreTileRows(), [Array(Self.moreTilesInOrder.prefix(5)), Array(Self.moreTilesInOrder.suffix(5))],
                       "the tiles as they lie on the screen, row by row from the left")
        let room = CGRect(x: panel.frame.minX, y: headerEnd, width: panel.frame.width,
                          height: min(panel.frame.maxY, app.windows.firstMatch.frame.maxY) - headerEnd)
        for item in MoreItem.allCases {
            let tile = moreTile(item)
            XCTAssertEqual(tile.elementType, .button, "\(item.identifier) is no button")
            XCTAssertEqual(tile.label, item.title, "\(item.identifier)'s label")
            XCTAssertTrue(room.insetBy(dx: -1, dy: -1).contains(tile.frame),
                          "\(item.identifier) at \(tile.frame) is not wholly inside the panel's room \(room) with no scrolling")
        }
        for item in Self.moreItemsBuilt {
            XCTAssertTrue(moreTile(item).isEnabled, "\(item.identifier) is drawn off while the picture shows")
            XCTAssertTrue(moreTile(item).isHittable, "\(item.identifier) cannot be tapped with no scrolling")
        }
        // "Layout" and the top of the pictures show under the tiles.
        XCTAssertTrue(panelTitle.exists, "no Layout title under the tiles")
        XCTAssertGreaterThanOrEqual(panelTitle.frame.minY, moreTile(.siri).frame.maxY - 1, "Layout is not below the tiles")

        // Scrolled to its end: the layout pictures, the swipe switch, and Connection and
        // screen last. The header has not moved.
        let row = scrollTheMorePanelToItsEnd()
        let layoutA = app.buttons["layout-a"], swipe = app.switches["swipe-setting"].firstMatch
        XCTAssertTrue(layoutA.exists, "no layout-a in the deck's More panel")
        XCTAssertTrue(swipe.exists, "no swipe switch in the deck's More panel")
        XCTAssertEqual(swipe.label, "Three-finger swipe for Undo and Redo")
        XCTAssertEqual(row.label, "Connection and screen")
        XCTAssertGreaterThanOrEqual(layoutA.frame.minY, moreTile(.siri).frame.maxY - 1, "layout-a is not below the tiles")
        XCTAssertLessThanOrEqual(layoutA.frame.maxY, swipe.frame.minY + 1, "the swipe switch is not below the layout pictures")
        XCTAssertLessThanOrEqual(swipe.frame.maxY, row.frame.minY + 1, "Connection and screen is not below the swipe switch")
        XCTAssertTrue(row.isHittable, "Connection and screen cannot be tapped with the panel scrolled to its end")
        assertFrame(title.frame, titleAtTheTop, "More, which should stay where it was while the panel scrolls")
        assertFrame(done.frame, doneAtTheTop, "Done, which should stay where it was while the panel scrolls")
        try keepScreenshot("more-panel-end")

        done.tap()
        XCTAssertTrue(waitUntilGone(panel, 5), "Done did not close the scrolled panel")
        XCTAssertFalse(deckMore.isSelected, "the More button still reports on")
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "opening and scrolling the panel asked the Mac to copy")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-01, sizes. On the unfolded phone held upright the panel is exactly over the
    /// deck, 637 pt wide, and its parts have the sizes of EXPERIENCE.md, "Layout of the
    /// panel", within 1 pt: the 48-pt header with Done's 44-pt touch height 20 pt from the
    /// right edge; the tiles 113 × 70 with 8-pt gaps, 20 pt in from the sides, 148 pt in all;
    /// 16 pt; "Layout", 26 pt; the pictures, 182 pt wide in thirds, 283 pt; 12 pt; the swipe
    /// switch's row, 58 pt; 8 pt; Connection and screen, 597 × 44; and 16 pt under it. The
    /// tiles, "Layout" and the pictures' top are measured with the panel at its top; the
    /// switch, the last row and the space under it with the panel scrolled to its end, where
    /// they show, each from the pictures' top. How far the panel scrolled gives the height of
    /// all of it, 659 pt.
    ///
    /// The phone may keep more than 16 pt free at the bottom for the home bar (the simulator
    /// keeps 34): then the panel is shorter by the difference and scrolls that much further.
    /// The phone is turned by AXe through `FoldHelper`; with no helper running this test
    /// fails. Compiled, never run.
    func testMorePanelHasTheDesignSizes() throws {
        try showTheDeckUprightForTheStrip()
        let deck = deckOnScreen()
        openTheMorePanel()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        try keepScreenshot("more-panel-sizes")

        let window = app.windows.firstMatch.frame
        assertFrame(window, CGRect(x: 0, y: 0, width: 669, height: 951), "the screen")
        let frame = morePanel.frame
        let kept = window.height - frame.maxY
        print("SIMCHECK the phone keeps \(kept) pt free under the More panel; the design assumes 16")
        XCTAssertGreaterThanOrEqual(kept, 15, "the More panel comes closer than 16 pt to the bottom")
        XCTAssertLessThanOrEqual(kept, 35, "more room under the More panel than a home bar needs")
        let shorter = max(0, kept - 16)
        assertFrame(frame, CGRect(x: 16, y: 475.5, width: 637, height: 459.5 - shorter), "the More panel on the iPhone Duo")
        assertFrame(frame, CGRect(origin: deck.origin, size: deck.size), "the More panel, which should be exactly over the deck")
        func inPanel(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: frame.minX, dy: frame.minY) }

        // The header, 48 pt: More 20 pt in from the left, Done 44 pt high in its middle and
        // 20 pt in from the right.
        let title = morePanelTitle.frame, done = element(MoreMenu.Identifier.done).frame
        XCTAssertEqual(title.minX, frame.minX + 20, accuracy: 1, "More is not 20 pt in from the panel's left edge")
        XCTAssertGreaterThanOrEqual(title.minY, frame.minY - 1, "More starts above the panel")
        XCTAssertLessThanOrEqual(title.maxY, frame.minY + 49, "More ends below the 48-pt header")
        XCTAssertEqual(done.maxX, frame.maxX - 20, accuracy: 1, "Done is not 20 pt in from the panel's right edge")
        XCTAssertEqual(done.height, 44, accuracy: 1, "Done's touch height")
        XCTAssertEqual(done.midY, frame.minY + 24, accuracy: 1, "Done is not in the middle of the 48-pt header")

        // The tiles, from 48 down: 113 × 70, 8 pt apart, 20 pt in; two rows, 148 pt.
        for (index, item) in MoreItem.allCases.enumerated() {
            let place = CGRect(x: 20 + CGFloat(index % 5) * 121, y: 48 + CGFloat(index / 5) * 78, width: 113, height: 70)
            assertFrame(moreTile(item).frame, inPanel(place), "\(item.identifier), tile \(index + 1)")
            assertFrame(MorePanelLayout.tileFrame(item, panelWidth: 637), place.offsetBy(dx: 0, dy: -48),
                        "MorePanelLayout's place for \(item.identifier)", within: 0.01)
        }
        XCTAssertEqual(MorePanelLayout.gridHeight(panelWidth: 637), 148, accuracy: 0.01, "the tiles' height in all")

        // 16 pt; "Layout", 26 pt; the three pictures, 182 pt wide, each in the middle of a
        // third of the 597 pt between the side insets.
        let layout = panelTitle.frame
        XCTAssertEqual(layout.minX, frame.minX + 20, accuracy: 1, "Layout is not 20 pt in from the panel's left edge")
        XCTAssertGreaterThanOrEqual(layout.minY, frame.minY + 48 + 148 + 16 - 1, "Layout starts less than 16 pt under the tiles")
        let picturesTop = frame.minY + 48 + 148 + 16 + 26
        XCTAssertLessThanOrEqual(layout.maxY, picturesTop + 1, "Layout is not inside its 26-pt line: it runs into the pictures")
        for (index, choice) in DeckLayoutChoice.allCases.enumerated() {
            let picture = app.buttons[choice.identifier].frame
            XCTAssertEqual(picture.minY, picturesTop, accuracy: 1, "\(choice.identifier) does not start 26 pt under Layout's top")
            // The picture is 182 pt wide; its button may report the third it stands in, 199 pt.
            XCTAssertGreaterThanOrEqual(picture.width, 181, "\(choice.identifier) is narrower than its 182-pt picture")
            XCTAssertLessThanOrEqual(picture.width, 200, "\(choice.identifier) is wider than its third of the panel")
            XCTAssertEqual(picture.midX, frame.minX + 20 + 199 * (CGFloat(index) + 0.5), accuracy: 1, "\(choice.identifier) is not in the middle of its third")
            XCTAssertGreaterThanOrEqual(picture.height, 259, "\(choice.identifier) is shorter than its 259-pt picture")
            XCTAssertLessThanOrEqual(picture.height, 284, "\(choice.identifier) with its name is taller than the 283 pt it has")
        }

        // Scrolled to its end: from the pictures' top, 283 pt of pictures, 12 pt, the 58-pt
        // row with the switch in its middle, 8 pt, the 44-pt last row, and 16 pt under it.
        let row = scrollTheMorePanelToItsEnd().frame
        let swipe = app.switches["swipe-setting"].firstMatch.frame
        let picturesAtTheEnd = app.buttons["layout-a"].frame.minY
        XCTAssertEqual(swipe.midY, picturesAtTheEnd + 283 + 12 + 29, accuracy: 1, "the swipe switch is not in the middle of a 58-pt row 12 pt under the pictures")
        XCTAssertGreaterThanOrEqual(swipe.minX, frame.minX + 20 - 1, "the swipe switch starts outside the row's 20-pt inset")
        XCTAssertLessThanOrEqual(swipe.maxX, frame.maxX - 20 + 1, "the swipe switch ends outside the row's 20-pt inset")
        assertFrame(row, CGRect(x: frame.minX + 20, y: picturesAtTheEnd + 283 + 12 + 58 + 8, width: 597, height: 44),
                    "Connection and screen, 8 pt under the 58-pt switch row")
        XCTAssertEqual(frame.maxY - row.maxY, 16, accuracy: 1, "the space under Connection and screen with the panel scrolled to its end")
        // All of it is 659 pt: the panel scrolled by what does not fit.
        XCTAssertEqual(picturesTop - picturesAtTheEnd, 659 - frame.height, accuracy: 1,
                       "the panel scrolled \(picturesTop - picturesAtTheEnd) pt to its end; 659 pt of panel in \(frame.height) pt scroll by \(659 - frame.height)")
        XCTAssertEqual(MorePanelLayout.headerHeight + MorePanelLayout.deckContentHeight(panelWidth: 637), 659, accuracy: 0.01)
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-01, the swipe down. With the panel at its top, a finger pulled 120 pt down
    /// from the tiles closes it, and one pulled 20 pt does not. With the panel scrolled to
    /// its end, the same 120 pt below the header scroll it and leave it open; a swipe down
    /// that starts on the header then closes it.
    ///
    /// Each finger starts in the 20 pt the panel keeps free at its left edge, or on the
    /// header beside "More", so it lifts on no control. The phone is turned by AXe through
    /// `FoldHelper`; with no helper running this test fails. Compiled, never run.
    func testMorePanelClosesOnASwipeDownOnlyAtItsTopOrFromItsHeader() throws {
        try showTheDeckUprightForTheStrip()
        let panel = morePanel, layoutA = app.buttons["layout-a"]

        openTheMorePanel()
        let frame = panel.frame
        let start = CGPoint(x: frame.minX + MorePanelLayout.sideInset / 2, y: frame.minY + MorePanelLayout.headerHeight + 40)
        let picturesAtTheTop = layoutA.frame.minY

        // At its top, 20 pt down: too short, the panel stays.
        drag(from: start, to: CGPoint(x: start.x, y: start.y + 20), pressFor: 0.1)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(panel.exists, "a swipe of 20 pt closed the panel; it takes 40")
        XCTAssertEqual(layoutA.frame.minY, picturesAtTheTop, accuracy: 1, "the panel did not come back to its top after a short pull")

        // At its top, 120 pt down: closed.
        drag(from: start, to: CGPoint(x: start.x, y: start.y + 120), pressFor: 0.1)
        XCTAssertTrue(waitUntil(5) { !panel.exists }, "a swipe down with the panel at its top did not close it")
        XCTAssertFalse(deckMore.isSelected, "the More button still reports on")

        // Scrolled to its end, the same swipe scrolls and closes nothing.
        openTheMorePanel()
        XCTAssertEqual(layoutA.frame.minY, picturesAtTheTop, accuracy: 1, "the panel did not open at its top the second time")
        scrollTheMorePanelToItsEnd()
        let picturesAtTheEnd = layoutA.frame.minY
        drag(from: start, to: CGPoint(x: start.x, y: start.y + 120), pressFor: 0.1)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(panel.exists, "a swipe down below the header closed the scrolled panel; it should scroll it")
        XCTAssertGreaterThan(layoutA.frame.minY, picturesAtTheEnd + 60, "a swipe down of 120 pt below the header did not scroll the panel")
        XCTAssertLessThan(layoutA.frame.minY, picturesAtTheTop - 20,
                          "the panel is back at its top, so the swipe on the header that follows would prove nothing")

        // Still scrolled: a swipe down that starts on the header closes it.
        let title = morePanelTitle.frame
        let onHeader = CGPoint(x: title.maxX + 60, y: frame.minY + MorePanelLayout.headerHeight / 2)
        drag(from: onHeader, to: CGPoint(x: onHeader.x, y: onHeader.y + 120), pressFor: 0.1)
        XCTAssertTrue(waitUntil(5) { !panel.exists }, "a swipe down that starts on the header did not close the scrolled panel")
        XCTAssertTrue(element("key-h").exists, "the deck did not come back")
        XCTAssertTrue(inputMessages.isEmpty, "the swipes on the More panel reached the Mac: \(inputMessages)")
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "the swipes on the More panel asked the Mac to copy")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-07. The seven items this build does not wire, `more-apps`, `more-dictate`,
    /// `more-history`, `more-display`, `more-send`, `more-quality` and `more-siri`, each
    /// report not enabled while the picture shows, and a tap on each does nothing: the panel
    /// stays, no sheet, page, bubble or Type box appears, and the stand-in Mac records no
    /// message at all. Type, Copy and Paste report enabled.
    ///
    /// Laptop layout "On" shows the deck whichever way up the simulator is. It needs no AXe.
    /// Compiled, never run.
    func testMoreTilesThatAreNotBuiltAreOffAndSendNothing() {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        openTheMorePanel()
        for item in Self.moreItemsBuilt {
            XCTAssertTrue(waitUntil(5) { self.moreTile(item).isEnabled }, "\(item.identifier) is drawn off while the picture shows")
        }

        mac.clear()
        for item in Self.moreItemsNotBuilt {
            let tile = moreTile(item)
            XCTAssertTrue(tile.exists, "no tile \(item.identifier)")
            XCTAssertFalse(tile.isEnabled, "\(item.identifier) reports enabled, though this build does not wire it")
            screenPoint(centre(tile.frame)).tap()
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            XCTAssertTrue(morePanel.exists, "a tap on \(item.identifier), which is off, closed the panel")
            XCTAssertFalse(launcherSheet.exists, "a tap on \(item.identifier) opened the launcher sheet")
            XCTAssertFalse(displaysTitle.exists, "a tap on \(item.identifier) opened the Displays sheet")
            XCTAssertFalse(historySheet.exists, "a tap on \(item.identifier) opened the dictation history")
            XCTAssertFalse(dictationBubble.exists, "a tap on \(item.identifier) started dictation")
            XCTAssertFalse(element("send-page").exists, "a tap on \(item.identifier) opened a Send page")
            XCTAssertFalse(element("quality-page").exists, "a tap on \(item.identifier) opened a Quality page")
            XCTAssertFalse(typeBox.exists, "a tap on \(item.identifier) opened the Type box")
            XCTAssertFalse(moreStatus.exists, "a tap on \(item.identifier) showed a status bubble")
        }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(mac.messages.isEmpty, "the taps on the seven off tiles sent the Mac \(mac.messages)")
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "a tap on an off tile asked the Mac to copy")

        element(MoreMenu.Identifier.done).tap()
        XCTAssertTrue(waitUntilGone(morePanel, 5), "Done did not close the panel")
        XCTAssertFalse(microphone.isSelected, "Microphone reports listening after the taps on the off tiles")
        XCTAssertFalse(element(DeckButton.apps.identifier).isSelected, "Apps reports on after the taps on the off tiles")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-07, offline. With the deck's panel open, the stand-in Mac drops the
    /// connection. The phone returns to its list of Macs and the panel is still there,
    /// floating over the list: `more-offline` reads "Not connected to the Mac", all ten tiles
    /// report not enabled, and a tap on Copy does nothing. Done closes it. Connected again
    /// from the list, the panel has no such line and Type, Copy and Paste are enabled.
    ///
    /// It needs no AXe. Compiled, never run.
    func testMorePanelStaysOpenWithEveryTileOffWhenTheMacGoes() {
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        let panel = morePanel, offline = element(MoreMenu.Identifier.offline)
        openTheMorePanel()
        XCTAssertFalse(offline.exists, "the panel says it is not connected while the picture shows")
        for item in Self.moreItemsBuilt {
            XCTAssertTrue(waitUntil(5) { self.moreTile(item).isEnabled }, "\(item.identifier) is drawn off while the picture shows")
        }

        XCTAssertFalse(mac.sessionClosed, "the session ended before the stand-in Mac dropped it")
        mac.dropConnection()
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "the phone did not return to its list of Macs when the Mac went")
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "the More panel closed when the connection ended")
        XCTAssertTrue(offline.waitForExistence(timeout: 5), "no line that says the phone is not connected")
        XCTAssertEqual(offline.label, "Not connected to the Mac")
        attachScreenshot("More panel with the Mac gone")
        for item in MoreItem.allCases {
            XCTAssertTrue(moreTile(item).exists, "no tile \(item.identifier) with the Mac gone")
            XCTAssertFalse(moreTile(item).isEnabled, "\(item.identifier) reports enabled with the Mac gone")
        }
        XCTAssertFalse(app.buttons["layout-a"].exists, "the panel over the list of Macs shows the layout pictures")
        XCTAssertTrue(waitUntil(15) { self.mac.sessionClosed }, "the stand-in Mac did not see the session end")
        mac.clear()
        moreTile(.copy).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(panel.exists, "a tap on Copy, which is off, closed the panel")
        XCTAssertFalse(moreStatus.exists, "a tap on Copy showed a bubble with the Mac gone")

        element(MoreMenu.Identifier.done).tap()
        XCTAssertTrue(waitUntilGone(panel, 5), "Done did not close the panel over the list of Macs")

        // Connected again: the deck's panel, with its tiles on.
        connect()
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck after connecting again")
        XCTAssertFalse(panel.exists, "the More panel came back with the new session")
        openTheMorePanel()
        XCTAssertFalse(offline.exists, "the panel still says it is not connected with the picture showing again")
        for item in Self.moreItemsBuilt {
            XCTAssertTrue(waitUntil(5) { self.moreTile(item).isEnabled }, "\(item.identifier) stayed off with the picture showing again")
        }
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "the tap on Copy with the Mac gone was sent once connected again")
        XCTAssertFalse(mac.sessionClosed, "the second session ended")
    }

    /// E08-REQ-26. Open flat with Laptop layout "Auto" no deck shows, and the floating …,
    /// `picture-more`, is labelled "More". A tap on it opens `more-panel` floating over the
    /// picture, 16 pt from the screen's sides and bottom: the ten tiles, five to a row, and
    /// `more-connection`, with no `layout-a` and no swipe switch. A finger that slides off a
    /// tile before lifting does nothing, and a tap on the picture beside the panel closes it
    /// with no click for the Mac. Folded shut, on the cover screen held upright, the same
    /// button opens the panel with four tiles to a row in three rows, each 80 pt high, and
    /// `more-connection` opens today's controls.
    ///
    /// The hinge is moved and the phone turned by AXe through `FoldHelper`; with no helper
    /// running this test fails. Compiled, never run.
    func testMoreFloatingButtonOpensThePanelOpenFlatAndOnTheCoverScreen() throws {
        try FoldHelper.ask("ping")
        // Later tests start with the phone open flat, whatever happens here.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        try FoldHelper.setHinge(180)
        try requireAppAngle(180)
        let panel = morePanel, row = element(MoreMenu.Identifier.connection), stream = element("stream")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button with the phone open flat")
        XCTAssertFalse(deckMore.exists, "a deck with the phone open flat")
        XCTAssertEqual(showControls.label, "More", "the floating … button's label")
        XCTAssertEqual(showControls.elementType, .button)

        // Open flat: 637 pt wide, five tiles to a row.
        showControls.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "the floating … button did not open the More panel")
        XCTAssertFalse(app.buttons["Disconnect"].exists, "the floating … button opened the controls")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        try keepScreenshot("more-panel-flat")
        var window = app.windows.firstMatch.frame
        assertFrame(window, CGRect(x: 0, y: 0, width: 669, height: 951), "the screen, open flat")
        var frame = panel.frame
        assertFrame(frame, CGRect(x: 16, y: 951 - 16 - 272, width: 637, height: 272), "the More panel floating on the inner screen")
        XCTAssertEqual(moreTileRows(), [Array(Self.moreTilesInOrder.prefix(5)), Array(Self.moreTilesInOrder.suffix(5))],
                       "the tiles of the floating panel on the inner screen")
        for item in MoreItem.allCases {
            let place = MorePanelLayout.tileFrame(item, panelWidth: 637).offsetBy(dx: frame.minX, dy: frame.minY + 48)
            assertFrame(moreTile(item).frame, place, "\(item.identifier) in the floating panel")
            XCTAssertEqual(moreTile(item).label, item.title)
        }
        XCTAssertTrue(morePanelTitle.exists, "the floating panel's header does not read More")
        XCTAssertTrue(row.exists, "no Connection and screen in the floating panel")
        assertFrame(row.frame, CGRect(x: frame.minX + 20, y: frame.minY + 48 + 148 + 16, width: 597, height: 44),
                    "Connection and screen, 16 pt under the tiles")
        XCTAssertFalse(app.buttons["layout-a"].exists, "the floating panel shows the layout pictures")
        XCTAssertFalse(panelTitle.exists, "the floating panel shows the Layout title")
        XCTAssertFalse(app.switches["swipe-setting"].firstMatch.exists, "the floating panel shows the swipe switch")
        XCTAssertFalse(element(MoreMenu.Identifier.offline).exists, "the panel says it is not connected while the picture shows")

        // A finger that slides off Copy and lifts on the picture: nothing.
        mac.clear()
        moreTile(.copy).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.2, thenDragTo: stream.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)),
                   withVelocity: .slow, thenHoldForDuration: 0.2)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "a finger that slid off Copy asked the Mac to copy")
        XCTAssertFalse(moreStatus.exists, "a finger that slid off Copy showed a bubble")
        XCTAssertTrue(panel.exists, "a finger that slid off Copy closed the panel")
        XCTAssertTrue(inputMessages.isEmpty, "the slide that started on Copy sent \(inputMessages)")

        // A tap on the picture beside the panel closes it, and the Mac gets no click.
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(waitUntil(5) { !panel.exists }, "a tap on the picture did not close the floating panel")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(inputMessages.isEmpty, "the tap that closed the floating panel reached the Mac: \(inputMessages)")
        XCTAssertTrue(showControls.exists, "the floating … button went with the panel")

        // Folded shut: the cover screen, held upright.
        try foldShutWithTheCoverScreenUpright()
        XCTAssertTrue(showControls.waitForExistence(timeout: 10), "no floating … button with the phone folded shut")
        XCTAssertFalse(panel.exists, "the More panel is open on the cover screen before the button was tapped")
        XCTAssertEqual(showControls.label, "More", "the floating … button's label on the cover screen")
        showControls.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "the floating … button did not open the More panel on the cover screen")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        try keepScreenshot("more-panel-cover")
        window = app.windows.firstMatch.frame
        frame = panel.frame
        print("SIMCHECK the cover screen is \(window.width) x \(window.height) pt; the design says 466 wide")
        let width = window.width - 32
        XCTAssertLessThan(width, MorePanelLayout.fiveColumnsFromWidth, "the cover screen is wide enough for five tiles to a row: this is not the cover screen held upright")
        assertFrame(frame, CGRect(x: 16, y: window.height - 16 - MorePanelLayout.floatingHeight(panelWidth: width),
                                  width: width, height: MorePanelLayout.floatingHeight(panelWidth: width)),
                    "the More panel floating on the cover screen")
        XCTAssertEqual(moreTileRows(), [Array(Self.moreTilesInOrder[0..<4]), Array(Self.moreTilesInOrder[4..<8]), Array(Self.moreTilesInOrder[8..<10])],
                       "the tiles on the cover screen: four to a row in three rows")
        for item in MoreItem.allCases {
            let place = MorePanelLayout.tileFrame(item, panelWidth: width).offsetBy(dx: frame.minX, dy: frame.minY + 48)
            assertFrame(moreTile(item).frame, place, "\(item.identifier) on the cover screen")
            XCTAssertEqual(moreTile(item).frame.height, 80, accuracy: 1, "\(item.identifier)'s height on the cover screen")
        }
        XCTAssertFalse(app.buttons["layout-a"].exists, "the panel on the cover screen shows the layout pictures")
        XCTAssertFalse(app.switches["swipe-setting"].firstMatch.exists, "the panel on the cover screen shows the swipe switch")
        XCTAssertTrue(row.exists, "no Connection and screen on the cover screen")
        XCTAssertGreaterThanOrEqual(row.frame.minY, moreTile(.siri).frame.maxY - 1, "Connection and screen is not below the tiles")

        // Connection and screen opens today's controls.
        row.tap()
        XCTAssertTrue(app.buttons["Disconnect"].waitForExistence(timeout: 5), "Connection and screen did not open the controls")
        XCTAssertFalse(panel.exists, "the More panel stayed open behind the controls")
        XCTAssertTrue(app.segmentedControls.firstMatch.buttons["Auto"].exists, "the controls have no Laptop layout choice")
        app.buttons["Hide"].tap()
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button after Hide")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-26, the fold and three fingers. Bent like a laptop with Laptop layout "Auto",
    /// the deck's More panel is open; opened flat, the panel is gone with the deck, and a
    /// three-finger tap on the picture shows today's controls, not the panel. Open flat, the
    /// floating panel is open; bent again, it is gone and the deck's More button reports off.
    /// Bent, the deck's panel is opened once more; folded shut, it is gone on the cover
    /// screen too.
    ///
    /// The hinge is moved by AXe through `FoldHelper`; with no helper running this test
    /// fails. Compiled, never run.
    func testMoreDeckPanelClosesOnAFoldAndThreeFingersOpenTheControls() throws {
        try FoldHelper.ask("ping")
        // Later tests start with the phone open flat, whatever happens here.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        let panel = morePanel, keyboard = element("key-h"), stream = element("stream")

        // Bent like a laptop: the deck's panel. Opened flat: gone.
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(deckMore.waitForExistence(timeout: 10), "no deck at 90 degrees")
        // Let the deck's 0.25 s slide finish.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        openTheMorePanel()
        XCTAssertTrue(panelTitle.exists, "the panel over the deck has no Layout section")
        try FoldHelper.setHinge(180)
        try requireAppAngle(180)
        XCTAssertTrue(waitUntil(10) { !panel.exists }, "the More panel stayed after the phone was opened flat")
        XCTAssertTrue(waitUntilGone(keyboard, 10), "still split after opening flat")
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button after opening flat")

        // Three fingers on the picture: today's controls, and no More panel.
        mac.clear()
        stream.tap(withNumberOfTaps: 1, numberOfTouches: 3)
        XCTAssertTrue(app.buttons["Disconnect"].waitForExistence(timeout: 5), "a three-finger tap on the picture did not show the controls")
        XCTAssertFalse(panel.exists, "a three-finger tap on the picture opened the More panel")
        XCTAssertTrue(app.segmentedControls.firstMatch.buttons["Auto"].exists, "the controls have no Laptop layout choice")
        app.buttons["Hide"].tap()
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button after Hide")

        // Open flat, the floating panel; bent again, it goes as the deck comes.
        showControls.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "the floating … button did not open the More panel")
        XCTAssertFalse(panelTitle.exists, "the floating panel shows the Layout section")
        try FoldHelper.setHinge(90)
        try requireAppAngle(90)
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10), "no split at 90 degrees the second time")
        XCTAssertTrue(waitUntil(10) { !panel.exists }, "the floating More panel stayed when the deck came")
        XCTAssertFalse(deckMore.isSelected, "the More button reports on with its panel closed")

        // Bent, the deck's panel again; folded shut, it is gone on the cover screen.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        openTheMorePanel()
        // Nil when the stand-in Mac's record was cleared after the last size it was told.
        let inner = mac.screens.last
        try FoldHelper.setHinge("closed")
        XCTAssertTrue(waitUntil(15) { self.mac.screens.last != inner }, "folding shut did not tell the Mac a new size")
        if !showControls.waitForExistence(timeout: 10) {
            attachScreenshot("folded shut")
            XCTFail("no floating … button with the phone folded shut")
        }
        XCTAssertFalse(panel.exists, "the More panel stayed after the phone was folded shut")
        XCTAssertFalse(deckMore.exists, "a deck with the phone folded shut")
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "folding with the panel open asked the Mac to copy")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-09. The stand-in Mac answers a Copy request with "Bring the quarterly
    /// numbers", one second after the request. A tap on `more-copy` closes the panel and
    /// sends the Mac one Copy request; `more-status` reads "Copying…" and, once the Mac has
    /// answered, "Copied “Bring the quarterly numbers”", and the simulator's clipboard holds
    /// that text in place of what it held. The bubble is a 36-pt capsule in the middle of
    /// the screen's width, its bottom 12 pt above the picture's lower edge, at most 420 pt
    /// wide.
    ///
    /// "Copying…" counts only when the look at the bubble was over before the stand-in Mac
    /// answered; a go in which the simulator was slower than that proves nothing and is made
    /// again, up to three times. The clipboard is set and read by `fold-helper.py`; with no
    /// helper running this test fails. Compiled, never run.
    func testMoreCopyPutsTheMacsTextOnThePhonesClipboard() throws {
        try FoldHelper.ask("ping")
        let text = "Bring the quarterly numbers", copied = "Copied “Bring the quarterly numbers”"
        connect()
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button: this test starts with no deck")
        XCTAssertFalse(moreStatus.exists, "a status bubble shows before Copy was tapped")
        mac.copyAnswer = .text(text, after: 1)

        var sawCopying = false
        var goes = 0
        while !sawCopying, goes < 3 {
            goes += 1
            try FoldHelper.setClipboard("before the copy")
            mac.clear()
            let request = tapCopy()
            let copying = statusReads("Copying…")
            let looked = Date()
            XCTAssertTrue(waitUntil(5) { self.mac.copyReplyTimes.count == request + 1 }, "the stand-in Mac did not answer the Copy request")
            let replied = mac.copyReplyTimes[request]
            if looked < replied {
                XCTAssertTrue(copying, "the bubble did not read Copying… \(looked.timeIntervalSince(mac.copyRequestTimes[request])) s after the request, before the Mac answered")
                sawCopying = true
            } else {
                print("SIMCHECK the look at the bubble was over \(looked.timeIntervalSince(replied)) s after the Mac's answer, too late to see Copying…: again")
            }
            XCTAssertTrue(waitUntil(2.3) { self.statusReads(copied) },
                          "\(Date().timeIntervalSince(replied)) s after the Mac's answer the bubble reads \(statusNow), not \(copied)")
            if goes == 1 {
                // Where it is: over the bottom of the picture.
                let place = moreStatus.frame, window = app.windows.firstMatch.frame, picture = element("stream").frame
                XCTAssertEqual(place.height, 36, accuracy: 1, "the bubble's height")
                XCTAssertEqual(place.midX, window.midX, accuracy: 1, "the bubble is not in the middle of the screen's width")
                XCTAssertEqual(picture.maxY - place.maxY, 12, accuracy: 1, "the bubble's bottom is not 12 pt above the picture's lower edge")
                XCTAssertLessThanOrEqual(place.width, 421, "the bubble is wider than 420 pt")
                attachScreenshot("Copied")
            }
            XCTAssertFalse(morePanel.exists, "the More panel stayed open after the tap on Copy")
            try assertClipboard(text, "after the Mac's answer")
            XCTAssertEqual(mac.copyRequestTimes.count, request + 1, "one tap on Copy sent more than one Copy request")
            XCTAssertTrue(inputMessages.isEmpty, "the tap on Copy also sent \(inputMessages)")
            XCTAssertTrue(dictatedTexts.isEmpty, "the tap on Copy sent the Mac text: \(dictatedTexts)")
            // The bubble goes before the next go.
            XCTAssertTrue(waitUntil(5) { !self.moreStatus.exists }, "the bubble is still there 5 s later")
        }
        XCTAssertTrue(sawCopying, "in three goes no look at the bubble was over before the stand-in Mac answered, 1 s after the request, so the test cannot say it read Copying…")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-10, -11. The simulator's clipboard holds "marker". The stand-in Mac answers
    /// with no text and, in turn, "nothing selected", "secret" and "too large": the bubble
    /// reads "Nothing copied: select text on the Mac first", "Nothing copied: passwords stay
    /// on the Mac" and "Nothing copied: more than 1 MB of text", and the clipboard still
    /// holds "marker" after each. Then the stand-in answers nothing: the bubble still reads
    /// "Copying…" 2.5 s after the request and "Nothing copied: the Mac didn't answer" at 4 s,
    /// the clipboard still holds "marker", and a text the stand-in sends after that is not
    /// taken. With the deck showing, the bubble's bottom is 12 pt above the fold line.
    ///
    /// "Copying…" at 2.5 s counts only when that look was over within 2.9 s of the request;
    /// a slower go proves nothing and is made again, up to three times. The clipboard is set
    /// and read by `fold-helper.py`; with no helper running this test fails. Compiled, never
    /// run.
    func testMoreCopySaysWhyNothingWasCopiedAndKeepsThePhonesClipboard() throws {
        try FoldHelper.ask("ping")
        try FoldHelper.setClipboard("marker")
        try assertClipboard("marker", "as the test set it")
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")

        let answers: [(reason: ClipboardText.Reason, message: String)] = [
            (.nothingSelected, "Nothing copied: select text on the Mac first"),
            (.secret, "Nothing copied: passwords stay on the Mac"),
            (.tooLarge, "Nothing copied: more than 1 MB of text"),
        ]
        for (index, answer) in answers.enumerated() {
            mac.copyAnswer = .reason(answer.reason)
            mac.clear()
            let request = tapCopy()
            XCTAssertTrue(waitUntil(5) { self.mac.copyReplyTimes.count == request + 1 }, "the stand-in Mac did not answer the Copy request")
            let replied = mac.copyReplyTimes[request]
            XCTAssertTrue(waitUntil(2.3) { self.statusReads(answer.message) },
                          "\(Date().timeIntervalSince(replied)) s after the Mac answered \(answer.reason.rawValue) the bubble reads \(statusNow), not \(answer.message)")
            if index == 0 {
                // With the deck: over the bottom of the picture, above the fold line.
                let place = moreStatus.frame, window = app.windows.firstMatch.frame
                XCTAssertEqual(place.height, 36, accuracy: 1, "the bubble's height")
                XCTAssertEqual(place.midX, window.midX, accuracy: 1, "the bubble is not in the middle of the screen's width")
                XCTAssertEqual(window.midY - place.maxY, 12, accuracy: 1, "the bubble's bottom is not 12 pt above the fold line")
                attachScreenshot("Nothing copied")
            }
            XCTAssertFalse(morePanel.exists, "the More panel stayed open after the tap on Copy")
            try assertClipboard("marker", "after the Mac answered \(answer.reason.rawValue)")
            XCTAssertTrue(inputMessages.isEmpty, "the tap on Copy also sent \(inputMessages)")
            XCTAssertTrue(waitUntil(5) { !self.moreStatus.exists }, "the bubble is still there 5 s later")
        }

        // No answer: "Copying…" for 3 s, then the Mac didn't answer.
        mac.copyAnswer = nil
        let noAnswer = "Nothing copied: the Mac didn't answer"
        var stillCopying = false
        var goes = 0
        while !stillCopying, goes < 3 {
            goes += 1
            let request = tapCopy()
            let asked = mac.copyRequestTimes[request]
            wait(until: asked.addingTimeInterval(2.5))
            let copying = statusReads("Copying…")
            let looked = Date().timeIntervalSince(asked)
            if looked < 2.9 {
                XCTAssertTrue(copying, "\(looked) s after the request, with no answer from the Mac, the bubble does not read Copying…")
                stillCopying = true
            } else {
                print("SIMCHECK the look at the bubble 2.5 s after the request was over at \(looked) s, too late to tell Copying… from its end at 3 s: again")
            }
            wait(until: asked.addingTimeInterval(4))
            XCTAssertTrue(statusReads(noAnswer),
                          "\(Date().timeIntervalSince(asked)) s after the request, with no answer from the Mac, the bubble reads \(statusNow), not \(noAnswer)")
            XCTAssertEqual(mac.copyReplyTimes.count, answers.count, "the stand-in Mac answered a Copy request it was set to leave unanswered")
            try assertClipboard("marker", "after the Mac did not answer")

            // An answer that comes now is too late: nothing waits for it.
            mac.send(.clipboardText(ClipboardText(text: "too late")))
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            XCTAssertFalse(statusReads("Copied “too late”"), "the bubble took a text that came after the 3 s were over")
            try assertClipboard("marker", "after a text that came too late")
            XCTAssertTrue(waitUntil(5) { !self.moreStatus.exists }, "the bubble is still there 5 s later")
        }
        XCTAssertTrue(stillCopying, "in three goes no look at the bubble 2.5 s after the request was over within 2.9 s, so the test cannot tell Copying… from its end at 3 s")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-12. The simulator's clipboard holds "line one", a line break and "line two 🙂".
    /// A tap on `more-paste` closes the panel; the stand-in Mac records one text message
    /// (code 25) that is that text, letter for letter, and no key; `more-status` reads
    /// "Pasted on the Mac".
    ///
    /// iOS may first ask "Allow Paste", because the text came from outside the app. While it
    /// asks, the app stands still inside its read of the clipboard, so the test looks only at
    /// the system's own screen and at what the stand-in Mac has recorded, and taps "Allow
    /// Paste" when the question shows. Whether the simulator asks at all for text set with
    /// `simctl pbcopy` has not been seen; the test prints which it was. The clipboard is set
    /// by `fold-helper.py`; with no helper running this test fails. Compiled, never run.
    func testMorePasteSendsThePhonesClipboardTextToTheMacOnce() throws {
        try FoldHelper.ask("ping")
        let text = "line one\nline two 🙂"
        try FoldHelper.setClipboard(text)
        try assertClipboard(text, "as the test set it")
        connect()
        openTheMorePanel()
        mac.clear()
        moreTile(.paste).tap()
        let asked = answerThePasteQuestion(allow: true, within: 10) { !self.dictatedTexts.isEmpty }
        print("SIMCHECK iOS \(asked ? "asked Allow Paste, and the test allowed it" : "did not ask Allow Paste")")
        XCTAssertTrue(waitUntil(5) { !self.dictatedTexts.isEmpty }, "Paste sent the Mac no text; it got \(mac.messages)")
        XCTAssertTrue(waitUntil(2.3) { self.statusReads("Pasted on the Mac") }, "after Paste the bubble reads \(statusNow), not Pasted on the Mac")
        XCTAssertFalse(morePanel.exists, "the More panel stayed open after the tap on Paste")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        assertDictated([text], "after Paste")
        XCTAssertTrue(inputMessages.isEmpty, "Paste also sent \(inputMessages)")
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "Paste asked the Mac to copy")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-13, the empty clipboard. The test empties the simulator's clipboard itself. A
    /// tap on `more-paste` sends the Mac nothing, iOS asks nothing, because the app asks
    /// whether there is text before it reads any, and `more-status` reads "Nothing to paste:
    /// the iPhone's clipboard is empty".
    ///
    /// Should iOS ask all the same, the test answers "Don't Allow", so the app goes on, and
    /// fails. It needs no helper. A text over 1 MB is not tried: that case rests on
    /// SidecarKit's test of `PasteRule`. Compiled, never run.
    func testMorePasteWithAnEmptyClipboardSendsNothingAndAsksNothing() {
        UIPasteboard.general.items = []
        connect()
        openTheMorePanel()
        mac.clear()
        moreTile(.paste).tap()
        // A short look at the system's screen first: were iOS asking, the app would stand
        // still and the look at its bubble would not come back.
        let asked = answerThePasteQuestion(allow: false, within: 0.4) { false }
        XCTAssertFalse(asked, "iOS asked Allow Paste with an empty clipboard: the app read the clipboard before asking whether it holds text")
        let message = "Nothing to paste: the iPhone's clipboard is empty"
        XCTAssertTrue(waitUntil(1.5) { self.statusReads(message) }, "after Paste with an empty clipboard the bubble reads \(statusNow), not \(message)")
        XCTAssertFalse(morePanel.exists, "the More panel stayed open after the tap on Paste")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(answerThePasteQuestion(allow: false, within: 0.5) { false }, "iOS asked Allow Paste with an empty clipboard")
        XCTAssertTrue(dictatedTexts.isEmpty, "Paste with an empty clipboard sent the Mac \(dictatedTexts)")
        XCTAssertTrue(mac.messages.isEmpty, "Paste with an empty clipboard sent the Mac \(mac.messages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-13, refused. The simulator's clipboard holds text, and the test answers iOS's
    /// "Allow Paste" question with "Don't Allow Paste": the stand-in Mac records no text and
    /// `more-status` reads "Nothing pasted: paste wasn't allowed".
    ///
    /// This runs only if the simulator asks. Whether it does for text set with `simctl
    /// pbcopy` has not been seen; if no question shows, the test is skipped, saying so, and
    /// the refused case rests on SidecarKit's test of `PasteRule`. The clipboard is set by
    /// `fold-helper.py`; with no helper running this test fails. Compiled, never run.
    func testMorePasteRefusedOnIOSsQuestionSendsNothing() throws {
        try FoldHelper.ask("ping")
        try FoldHelper.setClipboard("text the test refuses to paste")
        connect()
        openTheMorePanel()
        mac.clear()
        moreTile(.paste).tap()
        let asked = answerThePasteQuestion(allow: false, within: 8) { !self.dictatedTexts.isEmpty }
        if !asked {
            let what = dictatedTexts.isEmpty ? "and the app pasted nothing in 8 s" : "and the app pasted the text unasked"
            throw XCTSkip("The simulator did not ask \"Allow Paste\" for text set with simctl pbcopy, \(what), so there was no question to refuse. The refused case rests on SidecarKit's test of PasteRule (TextTransferTests).")
        }
        let message = "Nothing pasted: paste wasn't allowed"
        XCTAssertTrue(waitUntil(2.3) { self.statusReads(message) }, "after Don't Allow the bubble reads \(statusNow), not \(message)")
        XCTAssertFalse(morePanel.exists, "the More panel stayed open after the tap on Paste")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(dictatedTexts.isEmpty, "the refused Paste sent the Mac \(dictatedTexts)")
        XCTAssertTrue(inputMessages.isEmpty, "the refused Paste sent \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-08, -24. With the deck showing, a tap on `more-type` closes the panel and
    /// opens `type-box`, 16 pt from the screen's sides, directly on top of the iPhone
    /// keyboard, with Cancel, "Type for the Mac" and Done, and Done not enabled while the
    /// field is empty. The test types "Hello Mac", Return and "second line 🙂" without
    /// tapping the field first, which only works when the cursor is already in it. For 3 s
    /// the stand-in Mac records no text and no key. A tap on `type-done` sends it one text
    /// message (code 25) with the field's text, line break included, and closes the box, and
    /// no bubble shows. Opened again, the field is empty.
    ///
    /// The text compared is what the field held when Done was tapped, since autocorrect is
    /// not tested; if the simulator's keyboard left out the emoji, the test prints that. If
    /// the simulator draws no keyboard of its own, as with a hardware keyboard connected,
    /// the test notes it in an attachment and skips the box's place over the keyboard; the
    /// typing still proves the field had the keyboard. A text over 1 MB is not tried: that
    /// case rests on SidecarKit's test of `TypeBoxRule`. The phone is turned by AXe through
    /// `FoldHelper`; with no helper running this test fails. Compiled, never run.
    func testMoreTypeSendsNothingUntilDoneAndThenTheFieldsWholeTextOnce() throws {
        try showTheDeckUprightForTheStrip()
        let box = typeBox, field = typeField
        let done = element(MoreMenu.Identifier.typeDone), cancel = element(MoreMenu.Identifier.typeCancel)

        openTheMorePanel()
        mac.clear()
        moreTile(.type).tap()
        XCTAssertTrue(box.waitForExistence(timeout: 5), "a tap on Type did not open the Type box")
        XCTAssertTrue(waitUntil(5) { !self.morePanel.exists }, "the More panel stayed open after the tap on Type")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the Type box has no text field")
        // Let the box and the keyboard finish rising.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        try keepScreenshot("type-box")
        XCTAssertEqual(cancel.label, "Cancel")
        XCTAssertEqual(done.label, "Done")
        XCTAssertTrue(typeBoxTitle.exists, "the Type box's header does not read Type for the Mac")
        XCTAssertFalse(done.isEnabled, "Done is on with the field empty")
        XCTAssertFalse(typeBoxSays(TypeBoxRule.offlineReason), "the Type box says it is not connected while the picture shows")
        XCTAssertFalse(typeBoxSays(TypeBoxRule.tooLargeReason), "the Type box says the text is too large with the field empty")

        let window = app.windows.firstMatch.frame, place = box.frame
        XCTAssertEqual(place.minX, 16, accuracy: 1, "the Type box is not 16 pt from the screen's left side")
        XCTAssertEqual(window.width - place.maxX, 16, accuracy: 1, "the Type box is not 16 pt from the screen's right side")
        let keyboard = app.keyboards.firstMatch
        if keyboard.waitForExistence(timeout: 5) {
            XCTAssertLessThanOrEqual(place.maxY, keyboard.frame.minY + 1, "the Type box is under the iPhone keyboard")
            XCTAssertGreaterThanOrEqual(place.maxY, keyboard.frame.minY - 12, "the Type box is not directly on top of the iPhone keyboard")
        } else {
            let note = XCTAttachment(string: "The simulator drew no keyboard of its own, so where the Type box sits over it was not checked. That the field has the keyboard is shown by the typing that follows, which needs it.")
            note.name = "no software keyboard"
            note.lifetime = .keepAlways
            add(note)
            print("SIMCHECK the simulator drew no software keyboard for the Type box")
        }

        // Typed with no tap on the field first: the cursor is in it already.
        field.typeText("Hello Mac\nsecond line 🙂")
        let typed = field.value as? String ?? ""
        print("SIMCHECK the Type box's field holds \(typed.debugDescription)")
        XCTAssertTrue(typed.contains("Hello"), "the field does not hold what was typed: \(typed.debugDescription)")
        XCTAssertTrue(typed.contains("\n"), "Return did not start a new line in the field: \(typed.debugDescription)")
        if !typed.contains("🙂") { print("SIMCHECK the simulator's keyboard did not type the emoji; the text sent is compared with the field's all the same") }
        XCTAssertTrue(waitUntil(3) { done.isEnabled }, "Done is off with text in the field and the picture showing")

        // Nothing goes to the Mac while the text is in the box.
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        XCTAssertTrue(dictatedTexts.isEmpty, "text reached the Mac before Done: \(dictatedTexts)")
        XCTAssertTrue(inputMessages.isEmpty, "typing in the Type box sent the Mac \(inputMessages)")
        XCTAssertTrue(mac.copyRequestTimes.isEmpty, "typing in the Type box asked the Mac to copy")
        XCTAssertTrue(box.exists, "the Type box closed by itself")

        // Done: the field's whole text, once.
        let text = field.value as? String ?? ""
        done.tap()
        XCTAssertTrue(waitUntil(5) { !self.dictatedTexts.isEmpty }, "Done sent the Mac no text; it got \(mac.messages)")
        XCTAssertTrue(waitUntil(5) { !box.exists }, "the Type box stayed open after Done")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        assertDictated([text], "after Done")
        XCTAssertTrue(inputMessages.isEmpty, "Done also sent \(inputMessages)")
        XCTAssertFalse(moreStatus.exists, "a status bubble shows after Done")
        XCTAssertTrue(deckMore.exists, "the deck is gone after Done")

        // The text was the box's until it was sent: opened again, the field is empty.
        mac.clear()
        openTheMorePanel()
        moreTile(.type).tap()
        XCTAssertTrue(box.waitForExistence(timeout: 5), "a second tap on Type did not open the Type box")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the Type box has no text field the second time")
        XCTAssertEqual(field.value as? String ?? "", "", "the field still holds the text that Done sent")
        XCTAssertFalse(done.isEnabled, "Done is on with the field empty")
        cancel.tap()
        XCTAssertTrue(waitUntil(5) { !box.exists }, "Cancel did not close the Type box")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(dictatedTexts.isEmpty, "Cancel with an empty field sent the Mac \(dictatedTexts)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E08-REQ-24: Done "off", Cancel and a connection that ends. Open flat, the Type box
    /// opens over the picture with Done not enabled and no line under the empty field. With
    /// text in the field Done is enabled. The stand-in Mac drops the connection: the phone
    /// shows its list of Macs with the box still open over it, the text still in the field,
    /// Done not enabled, and the line "Not connected to the Mac. Your text stays here until
    /// it reconnects." A tap on this Mac in the list, above the box, connects again: Done is
    /// enabled and the line is gone. Cancel closes the box and sends nothing; opened again
    /// it holds the text. A swipe down on its header closes it the same way. Opened a third
    /// time, Done sends the Mac that text once.
    ///
    /// The phone is held upright, so that the list's entry for this Mac is clear of the box
    /// and the keyboard; AXe turns it through `FoldHelper`, and with no helper running this
    /// test fails. Compiled, never run.
    func testMoreTypeBoxKeepsItsTextWhenTheMacGoesAndOnCancel() throws {
        try FoldHelper.ask("ping")
        try unfoldWithTheFoldAcross()
        connect()
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button: this test starts with no deck")
        let box = typeBox, field = typeField
        let done = element(MoreMenu.Identifier.typeDone), cancel = element(MoreMenu.Identifier.typeCancel)

        openTheMorePanel()
        mac.clear()
        moreTile(.type).tap()
        XCTAssertTrue(box.waitForExistence(timeout: 5), "a tap on Type did not open the Type box")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the Type box has no text field")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(element("stream").exists, "the picture is gone while the Type box is open")
        XCTAssertFalse(done.isEnabled, "Done is on with the field empty")
        XCTAssertFalse(typeBoxSays(TypeBoxRule.offlineReason), "the Type box gives a reason with the field empty")
        field.typeText("draft for the Mac")
        let draft = field.value as? String ?? ""
        XCTAssertFalse(draft.isEmpty, "the field holds nothing after typing")
        XCTAssertTrue(waitUntil(3) { done.isEnabled }, "Done is off with text in the field and the picture showing")

        // The Mac goes: the box and its text stay, Done is off and the line says why.
        XCTAssertFalse(mac.sessionClosed, "the session ended before the stand-in Mac dropped it")
        mac.dropConnection()
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "the phone did not return to its list of Macs when the Mac went")
        XCTAssertTrue(box.exists, "the Type box closed when the connection ended")
        XCTAssertEqual(field.value as? String ?? "", draft, "the field lost its text when the connection ended")
        XCTAssertTrue(waitUntil(5) { !done.isEnabled }, "Done is on with the Mac gone")
        XCTAssertTrue(waitUntil(5) { self.typeBoxSays("Not connected to the Mac. Your text stays here until it reconnects.") },
                      "no line under the field that says the phone is not connected")
        attachScreenshot("Type box with the Mac gone")
        done.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(box.exists, "a tap on Done, which is off, closed the Type box")
        XCTAssertTrue(dictatedTexts.isEmpty, "text reached the Mac with the Mac gone: \(dictatedTexts)")

        // Connected again from the list, with the box open.
        XCTAssertTrue(waitUntil(15) { self.mac.sessionClosed }, "the stand-in Mac did not see the session end")
        mac.clear()
        let entry = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", mac.name)).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 20), "\(mac.name) is not in the phone's list")
        XCTAssertLessThanOrEqual(entry.frame.maxY, box.frame.minY, "the Type box covers \(mac.name) in the list, so the test cannot tap it")
        connect()
        XCTAssertTrue(box.exists, "the Type box closed when the phone connected again")
        XCTAssertEqual(field.value as? String ?? "", draft, "the field lost its text when the phone connected again")
        XCTAssertTrue(waitUntil(10) { done.isEnabled }, "Done is still off with the Mac's picture showing again")
        XCTAssertFalse(typeBoxSays(TypeBoxRule.offlineReason), "the Type box still says it is not connected")
        XCTAssertTrue(dictatedTexts.isEmpty, "connecting again sent the Mac the text: \(dictatedTexts)")

        // Cancel sends nothing and keeps the text.
        cancel.tap()
        XCTAssertTrue(waitUntil(5) { !box.exists }, "Cancel did not close the Type box")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(dictatedTexts.isEmpty, "Cancel sent the Mac \(dictatedTexts)")
        openTheMorePanel()
        moreTile(.type).tap()
        XCTAssertTrue(box.waitForExistence(timeout: 5), "a tap on Type did not open the Type box after Cancel")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the Type box has no text field after Cancel")
        XCTAssertEqual(field.value as? String ?? "", draft, "the box opened after Cancel does not hold the text")
        XCTAssertTrue(waitUntil(3) { done.isEnabled }, "Done is off with the kept text in the field")

        // A swipe down on the header is Cancel.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let header = centre(typeBoxTitle.frame)
        drag(from: header, to: CGPoint(x: header.x, y: header.y + 120), pressFor: 0.1)
        XCTAssertTrue(waitUntil(5) { !box.exists }, "a swipe down on the Type box's header did not close it")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(dictatedTexts.isEmpty, "the swipe down sent the Mac \(dictatedTexts)")
        XCTAssertTrue(inputMessages.isEmpty, "the swipe down on the Type box reached the Mac: \(inputMessages)")

        // Opened a third time, Done sends the kept text once.
        openTheMorePanel()
        moreTile(.type).tap()
        XCTAssertTrue(box.waitForExistence(timeout: 5), "a tap on Type did not open the Type box after the swipe")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the Type box has no text field after the swipe")
        XCTAssertEqual(field.value as? String ?? "", draft, "the box opened after the swipe does not hold the text")
        done.tap()
        XCTAssertTrue(waitUntil(5) { !self.dictatedTexts.isEmpty }, "Done sent the Mac no text; it got \(mac.messages)")
        XCTAssertTrue(waitUntil(5) { !box.exists }, "the Type box stayed open after Done")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        assertDictated([draft], "after Done")
        XCTAssertFalse(mac.sessionClosed, "the second session ended")
    }

    /// E08-REQ-09, the bubble. Two taps on Copy, the second while the first one's "Copied"
    /// still shows: the bubble then reads the second text only, is still there 2 s after
    /// the second answer and gone 3.5 s after it. A third Copy, and a tap on the bubble:
    /// it goes at once, and the Mac gets no click from that tap.
    ///
    /// The stand-in Mac answers each Copy at once with the text the test set. The first part
    /// counts only when the second tap landed between 0.5 s and 2.3 s after the first answer,
    /// so that the first message's 2.5 s would have ended before the look at 2 s, and when
    /// that look was over within 2.4 s; the tap on the bubble counts only when it landed
    /// within 1.6 s of the answer. A go in which the simulator was slower than that proves
    /// nothing and is made again, up to three times. It needs no helper. Compiled, never run.
    func testMoreStatusBubbleIsReplacedByANewMessageAndGoesAfterItsTimeOrOnATap() {
        connect()
        XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button: this test starts with no deck")
        let first = "Copied “first copy”", second = "Copied “second copy”", third = "Copied “third copy”"

        var replaced = false
        var goes = 0
        while !replaced, goes < 3 {
            goes += 1
            mac.copyAnswer = .text("first copy")
            let one = tapCopy()
            XCTAssertTrue(waitUntil(5) { self.mac.copyReplyTimes.count == one + 1 }, "the stand-in Mac did not answer the first Copy request")
            let firstReply = mac.copyReplyTimes[one]
            XCTAssertTrue(waitUntil(2.3) { self.statusReads(first) }, "after the first answer the bubble reads \(statusNow), not \(first)")
            mac.copyAnswer = .text("second copy")
            let two = tapCopy()
            XCTAssertTrue(waitUntil(5) { self.mac.copyReplyTimes.count == two + 1 }, "the stand-in Mac did not answer the second Copy request")
            let secondReply = mac.copyReplyTimes[two]
            let apart = secondReply.timeIntervalSince(firstReply)
            XCTAssertTrue(waitUntil(1.5) { self.statusReads(second) }, "after the second answer the bubble reads \(statusNow), not \(second)")
            XCTAssertEqual(app.descendants(matching: .any).matching(identifier: MoreMenu.Identifier.status).count, 1, "more than one status bubble shows")
            XCTAssertFalse(statusReads(first), "the first message still shows beside the second")
            wait(until: secondReply.addingTimeInterval(2))
            let there = statusReads(second)
            let looked = Date().timeIntervalSince(secondReply)
            wait(until: secondReply.addingTimeInterval(3.5))
            XCTAssertFalse(moreStatus.exists, "the bubble is still there \(Date().timeIntervalSince(secondReply)) s after the second answer")
            if apart >= 0.5, apart < 2.3, looked < 2.4 {
                XCTAssertTrue(there, "the second message was gone \(looked) s after its answer, \(apart) s after the first: the first message's 2.5 s ended it")
                replaced = true
            } else {
                print("SIMCHECK the second answer came \(apart) s after the first and the look 2 s after it was over at \(looked) s: this go cannot tell whose 2.5 s ran, again")
            }
        }
        XCTAssertTrue(replaced, "in three goes the simulator was too slow to tell the second message's 2.5 s from the first's")

        var hiddenByTheTap = false
        goes = 0
        while !hiddenByTheTap, goes < 3 {
            goes += 1
            mac.copyAnswer = .text("third copy")
            mac.clear()
            let request = tapCopy()
            XCTAssertTrue(waitUntil(5) { self.mac.copyReplyTimes.count == request + 1 }, "the stand-in Mac did not answer the Copy request")
            let replied = mac.copyReplyTimes[request]
            XCTAssertTrue(waitUntil(2.3) { self.statusReads(third) }, "after the third answer the bubble reads \(statusNow), not \(third)")
            screenPoint(centre(moreStatus.frame)).tap()
            let tapped = Date().timeIntervalSince(replied)
            if tapped < 1.6 {
                let gone = waitUntil(max(0.1, 2.2 - tapped)) { !self.moreStatus.exists }
                XCTAssertTrue(gone, "a tap on the bubble \(tapped) s after the Mac's answer did not hide it: it was still there \(Date().timeIntervalSince(replied)) s after the answer")
                hiddenByTheTap = true
            } else {
                print("SIMCHECK the tap on the bubble landed \(tapped) s after the Mac's answer, too late to tell it from the 2.5 s: again")
                wait(until: replied.addingTimeInterval(3.5))
            }
        }
        XCTAssertTrue(hiddenByTheTap, "in three goes no tap on the bubble landed within 1.6 s of the Mac's answer, so the test cannot tell the tap from the 2.5 s running out")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        XCTAssertTrue(inputMessages.isEmpty, "the tap on the bubble reached the Mac: \(inputMessages)")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    // MARK: - Fold

    /// Checklist steps 5 and 6, the phone's half, and E01-REQ-01, -02, -05, -30. Unfolded with
    /// the fold across the screen and Laptop layout on Auto, layout A's deck shows between 50 and
    /// 140 degrees and not outside, and the floating … button shows exactly when the deck does
    /// not. At the laptop angle each part of layout A has the size EXPERIENCE.md gives. Folding
    /// moves to the outer screen and tells the Mac its size.
    ///
    /// The hinge is moved by AXe through `FoldHelper`; with no helper running this test fails.
    /// Angles stay clear of the edges of the range: the phone reads a few degrees off the angle
    /// set, and below about 65 degrees it moves to the outer screen anyway.
    func testFoldingSplitsTheScreenAndReportsEachSize() throws {
        try FoldHelper.ask("ping")
        try unfoldWithTheFoldAcross()
        connect()
        let keyboard = element("key-h")

        // Each step first waits for the phone itself to report the angle, then checks the layout,
        // so a failure says which went wrong: the simulated hinge or the app.
        for angle in [150.0, 180.0] {
            try FoldHelper.setHinge(angle)
            try requireAppAngle(angle)
            if !waitUntilGone(keyboard, 10) {
                attachScreenshot("split at \(Int(angle)) degrees")
                XCTFail("split at \(Int(angle)) degrees, with the phone reading \(try appAngle()) degrees")
            }
            XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button at \(Int(angle)) degrees")
            XCTAssertFalse(deckMore.exists, "a deck at \(Int(angle)) degrees")
        }
        let fullHeight = try XCTUnwrap(mac.screens.last).heightPixels

        for angle in [120.0, 90.0] {
            try FoldHelper.setHinge(angle)
            try requireAppAngle(angle)
            if !keyboard.waitForExistence(timeout: 10) {
                attachScreenshot("no split at \(Int(angle)) degrees")
                XCTFail("no split at \(Int(angle)) degrees, with the phone reading \(try appAngle()) degrees")
                continue
            }
            XCTAssertTrue(waitUntilGone(showControls, 5), "the floating … button stayed at \(Int(angle)) degrees")
            XCTAssertTrue(deckMore.exists, "no More button on the deck at \(Int(angle)) degrees")
            let screen = try XCTUnwrap(mac.screens.last)
            XCTAssertLessThan(abs(Double(screen.heightPixels) - Double(fullHeight) / 2), Double(fullHeight) * 0.1,
                              "with the split the Mac was told \(screen.widthPixels)x\(screen.heightPixels), full is \(fullHeight) high")
            if angle == 90 {
                // Let the 0.25 s slide finish, then measure layout A against the design.
                // The pictures are the record of how the deck looked; AXe takes them, because a
                // picture taken from inside the test comes out black on this simulator.
                RunLoop.current.run(until: Date().addingTimeInterval(1))
                try FoldHelper.screenshot("layout-a")
                try checkLayoutAFrames(keysHidden: false, onTheDuoInnerScreen: true)
                element("deck-keyboard").tap()
                XCTAssertTrue(app.buttons["Click"].waitForExistence(timeout: 5), "the Keyboard button did not show the big trackpad")
                try FoldHelper.screenshot("big-trackpad")
                try checkLayoutAFrames(keysHidden: true, onTheDuoInnerScreen: true)
                element("deck-keyboard").tap()
                XCTAssertTrue(keyboard.waitForExistence(timeout: 5), "the Keyboard button did not bring the keys back")
                // The More panel closes when the deck goes away.
                deckMore.tap()
                XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel")
                RunLoop.current.run(until: Date().addingTimeInterval(1))
                try FoldHelper.screenshot("more-panel")
            } else {
                // The Displays sheet closes when the deck goes away, too.
                element(DeckButton.displays.identifier).tap()
                XCTAssertTrue(displaysTitle.waitForExistence(timeout: 5), "Displays did not open the sheet")
                XCTAssertTrue(waitUntil(5) { self.displayPictureRequests == [true] },
                              "opening the Displays sheet did not ask the Mac for its pictures once: \(displayPictureRequests)")
            }
            try FoldHelper.setHinge(180)
            try requireAppAngle(180)
            XCTAssertTrue(waitUntilGone(keyboard, 10), "still split after opening flat")
            XCTAssertTrue(showControls.waitForExistence(timeout: 5), "no floating … button after opening flat")
            XCTAssertFalse(panelTitle.exists, "the More panel stayed after the deck went away")
            XCTAssertFalse(displaysTitle.exists, "the Displays sheet stayed after the deck went away")
            // E04-REQ-03: closed by the deck going away, the sheet still asks the Mac to stop.
            XCTAssertTrue(waitUntil(5) { self.displayPictureRequests == [true, false] },
                          "the Displays sheet closed with the deck, but the Mac was not asked to stop its pictures: \(displayPictureRequests)")
        }
        // Bent again, the panel and the sheet are still closed.
        try FoldHelper.setHinge(90)
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10), "no split at 90 degrees the second time")
        XCTAssertFalse(panelTitle.exists, "the More panel came back with the deck")
        XCTAssertFalse(deckMore.isSelected, "the More button reports on with its panel closed")
        XCTAssertFalse(displaysTitle.exists, "the Displays sheet came back with the deck")
        XCTAssertFalse(element(DeckButton.displays.identifier).isSelected, "the Displays button reports on with its sheet closed")
        XCTAssertEqual(displayPictureRequests, [true, false], "the deck coming back asked the Mac about sheet pictures")
        XCTAssertTrue(displayPicks.isEmpty, "the Displays sheet closing with the deck sent the Mac a pick: \(displayPicks)")
        try FoldHelper.setHinge(180)
        XCTAssertTrue(waitUntilGone(keyboard, 10), "still split after opening flat")

        let inner = try XCTUnwrap(mac.screens.last)
        try FoldHelper.setHinge("closed")
        XCTAssertTrue(waitUntil(15) { self.mac.screens.last != inner },
                      "folding shut did not tell the Mac a new size")
        let outer = try XCTUnwrap(mac.screens.last)
        XCTAssertLessThan(outer.widthPixels * outer.heightPixels, inner.widthPixels * inner.heightPixels,
                          "the outer screen should be smaller than the inner one")
        if !showControls.waitForExistence(timeout: 10) {
            attachScreenshot("folded shut")
            XCTFail("no floating … button with the phone folded shut")
        }
        XCTAssertFalse(deckMore.exists, "a deck with the phone folded shut")
        try FoldHelper.setHinge("open")
        XCTAssertTrue(waitUntil(15) { self.mac.screens.last?.widthPixels == inner.widthPixels },
                      "opening again did not report the inner screen's size")
        XCTAssertTrue(showControls.waitForExistence(timeout: 10), "no floating … button after opening again")
        XCTAssertFalse(deckMore.exists, "a deck with the phone open flat")
    }

    // MARK: - Sound

    // The stand-in Mac sends sound as the Mac app does, over the simulator's network, and the
    // phone app measures what its own player hands to the output (`ToneProbe`): each tenth of
    // a second whether the stand-in's 1 kHz tone is in it, and each moment sound starts after
    // quiet. The test, the stand-in Mac and the app run on one Mac and so on one clock.
    //
    // What these cannot check: that the sound leaves the phone's speaker, the real Mac's
    // capture, USB, and the real iPhone's output delay. Those are checklist steps 27 onward.

    /// E03-REQ-01, -03, -16, -18: the stand-in Mac sends the tone for a second and silence for
    /// a second, twenty times. The app plays the tone in at least 18 of the 20 "on" seconds and
    /// in no "off" second, in the sound category the silent switch does not mute (playback),
    /// mixed with other apps' sound.
    func testSoundAToneFromTheMacIsPlayedSecondBySecond() throws {
        connect()
        let start = mac.startSound(.toneOnOff)

        // While the tone plays: the category, and mixing with other apps.
        waitForClock(start + 5.5)
        let early = try soundReading(through: start + 5)
        XCTAssertTrue(early.hasTone(inSecondFrom: start + 2) || early.hasTone(inSecondFrom: start + 4),
                      "no tone in the first seconds: \(seconds(early, from: start, count: 5))")
        XCTAssertEqual(early.category, "playback", "the sound is not in the category the silent switch leaves alone")
        XCTAssertTrue(early.mixes, "the sound does not mix with other apps' sound")

        waitForClock(start + 40.5)
        let reading = try soundReading(through: start + 40.2)
        mac.stopSound()
        let heard = (0..<20).filter { reading.hasTone(inSecondFrom: start + Double($0 * 2)) }
        let leaked = (0..<20).filter { !reading.hasNoTone(inSecondFrom: start + Double($0 * 2 + 1)) }
        print("SIMCHECK sound: the tone in \(heard.count) of 20 on seconds, and in \(leaked.count) of 20 off seconds")
        XCTAssertGreaterThanOrEqual(heard.count, 18, "the tone was played in too few of the 20 on seconds: \(seconds(reading, from: start, count: 40))")
        XCTAssertTrue(leaked.isEmpty, "the tone was played in off seconds: \(seconds(reading, from: start, count: 40))")
        XCTAssertEqual(reading.category, "playback")
        XCTAssertTrue(reading.mixes)
        XCTAssertTrue(isStreaming, "the picture stopped while the sound played")
        XCTAssertFalse(mac.sessionClosed, "the session ended while the sound played")
    }

    /// E03-REQ-04: the stand-in Mac sends twenty beeps a second apart, each with a picture
    /// frame of the same capture time. Each beep starts in the app's output from 90 ms before
    /// to 185 ms after its frame arrived.
    func testSoundEachBeepStartsWithItsPicture() throws {
        connect()
        // Two seconds of silence first, so the player is running when the first beep comes.
        let start = mac.startSound(.beeps(from: 2, through: 21))
        waitForClock(start + 23.5)
        let reading = try soundReading(through: start + 23)
        mac.stopSound()
        let beeps = mac.beepTimes
        XCTAssertEqual(beeps.count, 20, "the stand-in Mac did not send its twenty beeps")

        var problems: [String] = []
        var found: [String] = []
        for (index, beep) in beeps.enumerated() {
            guard let arrival = reading.arrival(ofFrameCapturedAt: beep) else {
                problems.append("beep \(index + 1): its picture frame did not arrive")
                continue
            }
            guard let apart = reading.onset(nearest: arrival) else {
                problems.append("beep \(index + 1): no sound started")
                continue
            }
            let milliseconds = Int((apart * 1000).rounded())
            found.append(String(milliseconds))
            if apart < -SoundSchedule.earlyLimit || apart > SoundSchedule.lateLimit {
                problems.append("beep \(index + 1): started \(milliseconds) ms after its picture arrived")
            }
        }
        print("SIMCHECK sound: each beep started this long after its picture arrived, in ms: \(found.joined(separator: " ")); "
              + "the output's delay is \(Int((reading.outputDelay * 1000).rounded())) ms")
        XCTAssertEqual(problems, [], "a beep must start from 90 ms before to 185 ms after its picture arrived")
        XCTAssertFalse(mac.sessionClosed, "the session ended while the sound played")
    }

    /// E03-REQ-07, -08: while the tone plays the stand-in Mac stops sending sound, as the Mac
    /// app does when Share sound is turned off. From a second after that the app plays no tone.
    /// Five seconds after the stop the stand-in Mac sends the tone again, as when Share sound
    /// is turned back on, and the app plays it within a second.
    func testSoundStopsWhenTheMacStopsSendingAndComesBackWhenItSendsAgain() throws {
        connect()
        let start = mac.startSound(.tone)
        waitForClock(start + 4.3)
        let playing = try soundReading(through: start + 4)
        XCTAssertTrue(playing.hasTone(from: start + 2, to: start + 4), "the tone did not play: \(seconds(playing, from: start, count: 4))")

        let stopped = mac.stopSound()
        waitForClock(stopped + 5)
        let restarted = mac.startSound(.tone)
        // The player, which got no more sound, measured only until what it had was played.
        waitForClock(restarted + 3.3)
        let reading = try soundReading(through: restarted + 3)
        mac.stopSound()
        XCTAssertTrue(reading.hasNoTone(from: stopped + 1, to: restarted),
                      "the tone still played a second after the Mac stopped sending: \(seconds(reading, from: stopped, count: 5))")
        XCTAssertTrue(reading.marks(from: restarted, to: restarted + 1).contains(.tone),
                      "the tone was not back within a second: \(seconds(reading, from: restarted, count: 3))")
        XCTAssertTrue(reading.hasTone(from: restarted + 1, to: restarted + 3),
                      "the tone did not stay once the Mac sent it again: \(seconds(reading, from: restarted, count: 3))")
        XCTAssertTrue(isStreaming, "the picture stopped")
        XCTAssertFalse(mac.sessionClosed, "the session ended")
    }

    /// E03-REQ-01, -12, -13, -15: the tone pattern runs for 10 s, then the app spends 60 s in
    /// the background and returns, and the pattern runs 10 s more. The session is still
    /// connected, and the app played the tone in at least 90% of the "on" seconds before,
    /// during and after: of all of them together, of those in the background, and in all but
    /// one at most of those before and of those after.
    func testSoundPlaysOnThroughAMinuteInTheBackground() throws {
        connect()
        let start = mac.startSound(.toneOnOff)
        waitForClock(start + 10)

        // As in the background test above: Settings in front sends the app to the background.
        XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate()
        let left = waitUntil(10) { self.app.state != .runningForeground }
        let leftAt = SoundClock.now
        XCTAssertTrue(left, "the app stayed in front after Settings was opened (state \(app.state.rawValue))")
        waitForClock(leftAt + 60)
        app.activate()
        XCTAssertTrue(waitForSession(10), "the session did not survive")
        let backAt = SoundClock.now

        // Whole seconds of the pattern, so the last one judged is complete.
        let last = Int((backAt + 10 - start).rounded(.up))
        waitForClock(start + Double(last) + 1.5)
        let reading = try soundReading(through: start + Double(last) + 1)
        mac.stopSound()

        // Each "on" second, by where the tenths that judge it lie.
        var heard = ["before": 0, "during": 0, "after": 0]
        var all = ["before": 0, "during": 0, "after": 0]
        for second in stride(from: 0, to: last, by: 2) {
            let began = start + Double(second)
            let part = began + 1 <= leftAt ? "before" : began + 1 <= backAt ? "during" : "after"
            all[part, default: 0] += 1
            if reading.hasTone(inSecondFrom: began) { heard[part, default: 0] += 1 }
        }
        let heardInAll = heard.values.reduce(0, +)
        let onSeconds = all.values.reduce(0, +)
        print("SIMCHECK sound: the tone in \(heardInAll) of \(onSeconds) on seconds: before \(heard["before"]!) of \(all["before"]!), "
              + "in the background \(heard["during"]!) of \(all["during"]!), after \(heard["after"]!) of \(all["after"]!)")
        XCTAssertGreaterThanOrEqual(all["during"]!, 25, "the app was not in the background for a minute of the pattern")
        XCTAssertGreaterThanOrEqual(Double(heardInAll), 0.9 * Double(onSeconds),
                                    "the tone was played in too few on seconds (\(heard) of \(all)): \(seconds(reading, from: start, count: last))")
        XCTAssertGreaterThanOrEqual(Double(heard["during"]!), 0.9 * Double(all["during"]!),
                                    "the tone was played in too few on seconds in the background (\(heard["during"]!) of \(all["during"]!)): "
                                    + seconds(reading, from: start, count: last))
        // Before and after are about five on seconds each, where 90% would allow no miss at all.
        for part in ["before", "after"] {
            XCTAssertGreaterThan(all[part]!, 0, "no on second \(part) the minute in the background was judged")
            XCTAssertGreaterThanOrEqual(heard[part]!, all[part]! - 1,
                                        "the tone was played in too few on seconds \(part) the minute in the background "
                                        + "(\(heard[part]!) of \(all[part]!)): \(seconds(reading, from: start, count: last))")
        }
        XCTAssertEqual(reading.category, "playback")
        XCTAssertTrue(reading.mixes)
        XCTAssertFalse(mac.sessionClosed, "the Mac saw the session end")
    }

    // MARK: - Helpers

    private var pointers: [PointerEvent] {
        mac.messages.compactMap { if case .pointer(let p) = $0 { return p } else { return nil } }
    }

    private var keyDowns: [KeyEvent] {
        mac.messages.compactMap { if case .key(let k) = $0, k.isDown, !k.isRepeat { return k } else { return nil } }
    }

    /// Every key message: presses, repeats and releases.
    private var keys: [KeyEvent] {
        mac.messages.compactMap { if case .key(let k) = $0 { return k } else { return nil } }
    }

    /// Everything a touch can send the Mac: keys, clicks, moves and scrolls.
    private var inputMessages: [Message] {
        mac.messages.filter {
            switch $0 {
            case .key, .pointer, .relativePointer, .scroll: return true
            default: return false
            }
        }
    }

    /// The desktops the phone asked the Mac for, oldest first.
    private var desktopRequests: [DesktopRequest] {
        mac.messages.compactMap { if case .desktopRequest(let request) = $0 { return request } else { return nil } }
    }

    /// The choices the phone asked the Mac for from its Displays sheet, oldest first.
    private var displayPicks: [DisplayChoice] {
        mac.messages.compactMap { if case .displayChoiceRequest(let request) = $0 { return request.choice } else { return nil } }
    }

    /// The phone's requests to start (true) and to stop (false) the Displays sheet's pictures,
    /// oldest first.
    private var displayPictureRequests: [Bool] {
        mac.messages.compactMap { if case .displayPicturesRequest(let request) = $0 { return request.on } else { return nil } }
    }

    private func clicks(_ kind: RelativePointerKind) -> Int {
        mac.messages.filter {
            if case .relativePointer(let event) = $0 { return event.kind == kind && event.button == .left }
            return false
        }.count
    }

    private var trackpadMoves: Float {
        mac.messages.reduce(0) { total, message in
            if case .relativePointer(let move) = message, move.kind == .move { return total + move.dx }
            return total
        }
    }

    /// How far the trackpad moved the pointer down; a slide up the trackpad gives a negative number.
    private var trackpadMovesDown: Float {
        mac.messages.reduce(0) { total, message in
            if case .relativePointer(let move) = message, move.kind == .move { return total + move.dy }
            return total
        }
    }

    private func rightClicks(_ kind: RelativePointerKind) -> Int {
        mac.messages.filter {
            if case .relativePointer(let event) = $0 { return event.kind == kind && event.button == .right }
            return false
        }.count
    }

    /// Whether everything the touches sent the Mac is a pointer move from the trackpad: no key,
    /// no click, no scroll.
    private var onlyPointerMoves: Bool {
        inputMessages.allSatisfy {
            if case .relativePointer(let event) = $0 { return event.kind == .move }
            return false
        }
    }

    private func tapMac() {
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "the phone app did not show its list of Macs")
        let entry = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", mac.name)).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 20), "\(mac.name) never appeared in the phone's list")
        entry.tap()
    }

    private func connect() {
        tapMac()
        XCTAssertTrue(waitForSession(20), "no session after tapping \(mac.name)")
    }

    /// A picture is streaming when the floating … button (`picture-more`) shows, or, with the
    /// deck up, when the deck's More button shows and the controls panel (which covers a
    /// session that is not streaming) does not.
    private var isStreaming: Bool {
        showControls.exists || (deckMore.exists && !app.buttons["Disconnect"].exists)
    }

    private func waitForSession(_ seconds: TimeInterval) -> Bool {
        waitUntil(seconds) { self.isStreaming }
    }

    /// Opens today's controls panel through the More panel's last row, "Connection and
    /// screen" (`more-connection`): the panel is opened with the deck's More button while the
    /// deck shows, where the row is reached by scrolling, and with the floating … button
    /// (`picture-more`) otherwise, where the panel floats over the picture and shows the row.
    private func openControls(file: StaticString = #filePath, line: UInt = #line) {
        if deckMore.exists {
            deckMore.tap()
            scrollTheMorePanelToItsEnd(file: file, line: line).tap()
        } else {
            showControls.tap()
            let row = element(MoreMenu.Identifier.connection)
            XCTAssertTrue(row.waitForExistence(timeout: 5), "the floating … button did not open the More panel", file: file, line: line)
            row.tap()
        }
        XCTAssertTrue(app.buttons["Disconnect"].waitForExistence(timeout: 5), "the controls did not open", file: file, line: line)
    }

    /// Scrolls the deck's More panel, which must be open, to its end, and returns its last
    /// row, "Connection and screen", once the whole row shows. Every tap on that row or on
    /// the three-finger swipe's switch goes through here: the panel opens at its top, where
    /// both are below the deck's bottom edge.
    ///
    /// One finger is pushed up the panel's left edge, in the 20 pt the panel keeps free of
    /// controls, slowly and held at the end so the list does not run on; at its end the list
    /// goes no further. Up to three pushes.
    @discardableResult
    private func scrollTheMorePanelToItsEnd(file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let panel = element(MoreMenu.Identifier.panel), row = element(MoreMenu.Identifier.connection)
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "the More panel is not open", file: file, line: line)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the More panel has no Connection and screen row", file: file, line: line)
        // Let the panel's 0.25 s rise finish before a finger lands on it.
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        // The panel ends where the screen's own room does, whatever its element reports.
        var bottom: CGFloat { min(panel.frame.maxY, app.windows.firstMatch.frame.maxY) }
        var shows: Bool { row.frame.maxY <= bottom + 1 && row.frame.minY >= panel.frame.minY + MorePanelLayout.headerHeight - 1 }
        for _ in 0..<3 where !shows {
            let frame = panel.frame
            let x = frame.minX + MorePanelLayout.sideInset / 2
            drag(from: CGPoint(x: x, y: bottom - 24), to: CGPoint(x: x, y: frame.minY + MorePanelLayout.headerHeight + 12), pressFor: 0.1)
            _ = waitUntil(2) { shows }
        }
        XCTAssertTrue(shows, "the More panel did not scroll to its end: Connection and screen is at \(row.frame), the panel at \(panel.frame)", file: file, line: line)
        return row
    }

    /// Compares layout A's parts on screen with `DeckLayoutA.frames`, within 1 pt. The deck's
    /// own place is read from the screen: its left and right edges from the first and last
    /// buttons, its top 6 pt above the row, its bottom from the trackpad or the click buttons.
    /// `onTheDuoInnerScreen` also requires the deck itself to be where EXPERIENCE.md puts it on
    /// the iPhone Duo held like a laptop: 637 pt wide, 16 pt from the sides, from the fold line
    /// down to 16 pt above the bottom (459.5 pt). The phone may keep more than 16 pt free at the
    /// bottom for the home bar (the simulator keeps 34); then only the trackpad is shorter, by
    /// the difference, which is the design's own rule.
    private func checkLayoutAFrames(keysHidden: Bool, onTheDuoInnerScreen: Bool = false) throws {
        func frame(_ identifier: String) -> CGRect { element(identifier).frame }
        func check(_ found: CGRect, _ expected: CGRect, _ name: String) {
            let worst = max(abs(found.minX - expected.minX), abs(found.minY - expected.minY),
                            abs(found.width - expected.width), abs(found.height - expected.height))
            XCTAssertLessThanOrEqual(worst, 1, "\(name) is at \(found), the design says \(expected)")
        }
        let apps = frame("deck-apps"), more = frame("deck-more"), pad = frame("trackpad-pad")
        let bottom = keysHidden ? app.buttons["Click"].frame.maxY : pad.maxY
        let origin = CGPoint(x: apps.minX, y: apps.minY - DeckLayoutA.topGap)
        let deck = CGSize(width: more.maxX - apps.minX, height: bottom - origin.y)
        print("SIMCHECK deck at \(origin), size \(deck), keys hidden \(keysHidden)")
        // How much shorter than the design's 459.5 pt the deck is, because the phone keeps more
        // than 16 pt free at the bottom.
        var shorter: CGFloat = 0
        if onTheDuoInnerScreen {
            let window = app.windows.firstMatch.frame
            check(window, CGRect(x: 0, y: 0, width: 669, height: 951), "the screen")
            let kept = window.height - (origin.y + deck.height)
            print("SIMCHECK the phone keeps \(kept) pt free under the deck; the design assumes 16")
            XCTAssertGreaterThanOrEqual(kept, 15, "the deck comes closer than 16 pt to the bottom")
            XCTAssertLessThanOrEqual(kept, 35, "more room under the deck than a home bar needs")
            shorter = max(0, kept - 16)
            check(CGRect(origin: origin, size: deck), CGRect(x: 16, y: 475.5, width: 637, height: 459.5 - shorter),
                  "the deck on the iPhone Duo")
        }
        let expected = DeckLayoutA.frames(deck: deck, keyboardHidden: keysHidden)
        func onScreen(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: origin.x, dy: origin.y) }

        for button in DeckButton.allCases {
            check(frame(button.identifier), onScreen(try XCTUnwrap(expected.slots[button])), button.identifier)
        }
        // The room for the desktops, between tab and Emoji.
        let tab = frame("key-⇥"), emoji = frame("deck-emoji")
        check(CGRect(x: tab.maxX, y: tab.minY, width: emoji.minX - tab.maxX, height: tab.height),
              onScreen(expected.desktopSlot), "the desktop space")
        if onTheDuoInnerScreen {
            XCTAssertEqual(DeckLayoutA.buttonsBeforeDesktops.map { frame($0.identifier).width }, [40, 40, 40, 50, 50])
            XCTAssertEqual(emoji.minX - tab.maxX, 217, accuracy: 1, "the desktop space")
            XCTAssertEqual(DeckLayoutA.buttonsAfterDesktops.map { frame($0.identifier).width }, [40, 40, 40, 40, 40])
            XCTAssertEqual(apps.height, 40, accuracy: 1, "the button row's height")
        }

        check(pad, onScreen(expected.trackpad), "the trackpad")
        if keysHidden {
            let clicks = try XCTUnwrap(expected.clickButtons)
            check(app.buttons["Click"].frame, onScreen(clicks.left), "Click")
            check(app.buttons["Right-click"].frame, onScreen(clicks.right), "Right-click")
            XCTAssertEqual(app.buttons["Click"].frame.height, 48, accuracy: 1, "Click's height")
            XCTAssertEqual(app.buttons["Click"].frame.minY - pad.maxY, 6, accuracy: 1, "the gap above Click")
            if onTheDuoInnerScreen {
                check(pad, CGRect(x: 22, y: 475.5 + 52, width: 625, height: 353.5 - shorter), "the big trackpad")
            }
            return
        }
        let keyboard = onScreen(try XCTUnwrap(expected.keyboard))
        for (index, key) in ["key-q", "key-a", "key-z", "key-space"].enumerated() {
            let row = DeckLayoutA.keyboardRow(index)
            let found = frame(key)
            XCTAssertEqual(found.minY, keyboard.minY + row.y, accuracy: 1, "the top of keyboard row \(index + 1)")
            XCTAssertEqual(found.height, row.height, accuracy: 1, "the height of keyboard row \(index + 1)")
        }
        // A letter key: a tenth of the keyboard's width, less the 6-pt gap.
        let q = frame("key-q"), p = frame("key-p")
        XCTAssertEqual(q.width, keyboard.width / 10 - 6, accuracy: 1, "a letter key's width")
        XCTAssertEqual(q.minX, keyboard.minX + 6, accuracy: 1, "the first key's left edge")
        XCTAssertEqual(p.maxX, keyboard.maxX - 6, accuracy: 1, "the last key's right edge")
        XCTAssertEqual(frame("key-→").maxX, p.maxX, accuracy: 1, "the bottom row's right edge")
        XCTAssertGreaterThanOrEqual(pad.minY - frame("key-space").maxY, 7, "the gap between the keys and the trackpad")
        if onTheDuoInnerScreen {
            XCTAssertEqual(q.width, 58, accuracy: 1, "a letter key's width")
            XCTAssertEqual(q.height, 38, accuracy: 1, "a letter key's height")
            check(keyboard, CGRect(x: 16, y: 475.5 + 52, width: 637, height: 170), "the keyboard")
            check(pad, CGRect(x: 22, y: 475.5 + 230, width: 625, height: 229.5 - shorter), "the small trackpad")
        }
    }

    // MARK: Layout B

    /// Picks a layout in the More panel and waits for the panel to close.
    private func chooseDeckLayout(_ choice: DeckLayoutChoice) {
        deckMore.tap()
        XCTAssertTrue(panelTitle.waitForExistence(timeout: 5), "More did not open the panel")
        app.buttons[choice.identifier].tap()
        XCTAssertTrue(waitUntilGone(panelTitle, 5), "a tap on \(choice.identifier) did not close the panel")
    }

    /// Laptop layout "On", then layout B from the More panel.
    private func showLayoutB() {
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        chooseDeckLayout(.b)
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutB }, "the deck did not switch to layout B")
    }

    /// In layout B esc and Apps are in one column, at the deck's left edge. In layout A they are
    /// in one row, with Microphone and Keyboard between them.
    private var deckIsLayoutB: Bool {
        let esc = element("key-esc"), apps = element("deck-apps")
        guard esc.exists, apps.exists else { return false }
        return abs(esc.frame.minX - apps.frame.minX) < 1 && esc.frame.maxY <= apps.frame.minY + 1
    }

    /// Where layout B's deck is on screen: its left and right edges from esc and More, its top
    /// 6 pt above the keys (or above the big trackpad), its bottom from the trackpad or the
    /// click buttons.
    private func deckBOnScreen(keysHidden: Bool) -> (origin: CGPoint, size: CGSize) {
        let esc = element("key-esc").frame, more = element("deck-more").frame, pad = element("trackpad-pad").frame
        let top = (keysHidden ? pad.minY : element("key-q").frame.minY) - DeckLayoutB.topGap
        let bottom = keysHidden ? app.buttons["Click"].frame.maxY : pad.maxY
        return (CGPoint(x: esc.minX, y: top), CGSize(width: more.maxX - esc.minX, height: bottom - top))
    }

    /// Each of the ten buttons' frames on screen.
    private func columnFrames() -> [DeckButton: CGRect] {
        Dictionary(uniqueKeysWithValues: DeckButton.allCases.map { ($0, element($0.identifier).frame) })
    }

    /// Compares layout B's parts on screen with `DeckLayoutB.frames`, within 1 pt, for the deck
    /// read from the screen (`deckBOnScreen`). The extra keys must be closed.
    /// `onTheDuoInnerScreen` also requires the deck itself to be where EXPERIENCE.md puts it on
    /// the iPhone Duo held like a laptop, and each part to have the design's own number. The
    /// phone may keep more than 16 pt free at the bottom for the home bar (the simulator keeps
    /// 34); then only the trackpad is shorter, by the difference, and the buttons beside it sit
    /// closer together.
    private func checkLayoutBFrames(keysHidden: Bool, onTheDuoInnerScreen: Bool = false) throws {
        func frame(_ identifier: String) -> CGRect { element(identifier).frame }
        func check(_ found: CGRect, _ expected: CGRect, _ name: String) {
            let worst = max(abs(found.minX - expected.minX), abs(found.minY - expected.minY),
                            abs(found.width - expected.width), abs(found.height - expected.height))
            XCTAssertLessThanOrEqual(worst, 1, "\(name) is at \(found), the design says \(expected)")
        }
        let pad = frame("trackpad-pad")
        let (origin, deck) = deckBOnScreen(keysHidden: keysHidden)
        print("SIMCHECK layout B deck at \(origin), size \(deck), keys hidden \(keysHidden)")
        var shorter: CGFloat = 0
        if onTheDuoInnerScreen {
            let window = app.windows.firstMatch.frame
            check(window, CGRect(x: 0, y: 0, width: 669, height: 951), "the screen")
            let kept = window.height - (origin.y + deck.height)
            print("SIMCHECK the phone keeps \(kept) pt free under the deck; the design assumes 16")
            XCTAssertGreaterThanOrEqual(kept, 15, "the deck comes closer than 16 pt to the bottom")
            XCTAssertLessThanOrEqual(kept, 35, "more room under the deck than a home bar needs")
            shorter = max(0, kept - 16)
            check(CGRect(origin: origin, size: deck), CGRect(x: 16, y: 475.5, width: 637, height: 459.5 - shorter),
                  "the deck on the iPhone Duo")
        }
        let expected = DeckLayoutB.frames(deck: deck, keyboardHidden: keysHidden)
        func onScreen(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: origin.x, dy: origin.y) }

        // The two columns, in the design's order from top to bottom.
        for button in DeckButton.allCases {
            check(frame(button.identifier), onScreen(try XCTUnwrap(expected.buttons[button])), button.identifier)
        }
        let left = ["key-esc", "key-⇥", "deck-apps", "deck-mic", "deck-keyboard"].map(frame)
        let right = ["deck-emoji", "deck-displays", "deck-zoom", "deck-extra", "deck-more"].map(frame)
        XCTAssertEqual(DeckLayoutB.leftColumn.map(\.identifier), ["key-esc", "key-⇥", "deck-apps", "deck-mic", "deck-keyboard"])
        XCTAssertEqual(DeckLayoutB.rightColumn.map(\.identifier), ["deck-emoji", "deck-displays", "deck-zoom", "deck-extra", "deck-more"])
        for (name, column) in [("left", left), ("right", right)] {
            for (above, below) in zip(column, column.dropFirst()) {
                XCTAssertLessThanOrEqual(above.maxY, below.minY + 0.5, "the \(name) column is out of order or overlaps: \(column)")
            }
            XCTAssertTrue(column.allSatisfy { abs($0.width - 44) <= 1 }, "a button of the \(name) column is not 44 pt wide: \(column)")
        }
        XCTAssertTrue(left.allSatisfy { abs($0.minX - origin.x) <= 1 }, "the left column is not at the deck's left edge")
        XCTAssertTrue(right.allSatisfy { abs($0.maxX - (origin.x + deck.width)) <= 1 }, "the right column is not at the deck's right edge")

        // The trackpad between them, 6 pt from each, and the desktops' empty room at its top.
        check(pad, onScreen(expected.trackpad), "the trackpad")
        XCTAssertEqual(pad.minX - left[0].maxX, 6, accuracy: 1, "the gap between the left column and the trackpad")
        XCTAssertEqual(right[0].minX - pad.maxX, 6, accuracy: 1, "the gap between the trackpad and the right column")
        check(onScreen(try XCTUnwrap(expected.desktops)),
              CGRect(x: pad.minX + 8, y: pad.minY + 8, width: pad.width - 16, height: min(26, max(0, pad.height - 8))),
              "the desktop space")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) shows in the desktop space")
        }
        XCTAssertFalse(element("deck-zoom-in").exists, "the Zoom pair is open")
        if onTheDuoInnerScreen {
            // Five 44 × 40 keys from 212 pt down to the deck's bottom, 11.875 pt apart on the
            // design's deck and closer on a shorter one.
            for column in [left, right] {
                XCTAssertTrue(column.allSatisfy { abs($0.height - 40) <= 1 }, "a column button is not 40 pt tall: \(column)")
                XCTAssertEqual(column[0].minY, 475.5 + 212, accuracy: 1, "the first button's top")
                XCTAssertEqual(column[4].maxY, 475.5 + 459.5 - shorter, accuracy: 1, "the last button's bottom")
                for (above, below) in zip(column, column.dropFirst()) {
                    XCTAssertEqual(below.minY - above.maxY, 11.875 - shorter / 4, accuracy: 1, "the gap between two buttons")
                }
            }
            XCTAssertEqual(left[0].minX, 16, accuracy: 1, "the left column's left edge")
            XCTAssertEqual(right[0].minX, 16 + 593, accuracy: 1, "the right column's left edge")
            XCTAssertEqual(pad.width, 537, accuracy: 1, "the trackpad's width")
            XCTAssertEqual(pad.width - 16, 521, accuracy: 1, "the desktop space's width")
        }

        if keysHidden {
            XCTAssertFalse(element("key-q").exists, "the keys show with the keyboard hidden")
            let clicks = try XCTUnwrap(expected.clickButtons)
            check(app.buttons["Click"].frame, onScreen(clicks.left), "Click")
            check(app.buttons["Right-click"].frame, onScreen(clicks.right), "Right-click")
            XCTAssertEqual(app.buttons["Click"].frame.height, 48, accuracy: 1, "Click's height")
            XCTAssertEqual(app.buttons["Click"].frame.minY - pad.maxY, 6, accuracy: 1, "the gap above Click")
            // Click and Right-click lie between the columns.
            XCTAssertGreaterThanOrEqual(app.buttons["Click"].frame.minX, left[0].maxX + 5, "Click is not right of the left column")
            XCTAssertLessThanOrEqual(app.buttons["Right-click"].frame.maxX, right[0].minX - 5, "Right-click is not left of the right column")
            if onTheDuoInnerScreen {
                check(pad, CGRect(x: 66, y: 475.5 + 6, width: 537, height: 399.5 - shorter), "the big trackpad")
            }
            return
        }
        XCTAssertFalse(app.buttons["Click"].exists, "the small trackpad has a Click button")
        let keyboard = onScreen(try XCTUnwrap(expected.keyboard))
        for (index, key) in ["key-q", "key-a", "key-z", "key-space"].enumerated() {
            let row = DeckLayoutA.keyboardRow(index, height: DeckLayoutB.keyboardHeight)
            let found = frame(key)
            XCTAssertEqual(found.minY, keyboard.minY + row.y, accuracy: 1, "the top of keyboard row \(index + 1)")
            XCTAssertEqual(found.height, row.height, accuracy: 1, "the height of keyboard row \(index + 1)")
            XCTAssertEqual(found.height, 45, accuracy: 1, "the height of keyboard row \(index + 1)")
        }
        let q = frame("key-q"), p = frame("key-p"), space = frame("key-space")
        XCTAssertEqual(q.width, keyboard.width / 10 - 6, accuracy: 1, "a letter key's width")
        XCTAssertEqual(q.minX, keyboard.minX + 6, accuracy: 1, "the first key's left edge")
        XCTAssertEqual(p.maxX, keyboard.maxX - 6, accuracy: 1, "the last key's right edge")
        XCTAssertEqual(frame("key-→").maxX, p.maxX, accuracy: 1, "the bottom row's right edge")
        XCTAssertEqual(space.maxY, keyboard.maxY, accuracy: 1, "the keyboard's height")
        // No button row: the keys start 6 pt below the deck's top, and every button is below them.
        for button in DeckButton.allCases {
            XCTAssertGreaterThanOrEqual(frame(button.identifier).minY, space.maxY + 7,
                                        "\(button.identifier) is not below the keyboard")
        }
        XCTAssertGreaterThanOrEqual(pad.minY - space.maxY, 7, "the gap between the keys and the trackpad")
        if onTheDuoInnerScreen {
            XCTAssertEqual(q.width, 58, accuracy: 1, "a letter key's width")
            XCTAssertEqual(q.height, 45, accuracy: 1, "a letter key's height")
            check(keyboard, CGRect(x: 16, y: 475.5 + 6, width: 637, height: 198), "the keyboard")
            check(pad, CGRect(x: 66, y: 475.5 + 212, width: 537, height: 247.5 - shorter), "the small trackpad")
        }
    }

    /// With the keys showing and the extra keys open in layout B: six keys, 44 × 36 pt, 8 pt
    /// below the trackpad's top, centred, in order, in the desktops' place, each where
    /// `DeckLayoutB.frames` puts it within 1 pt, with its VoiceOver label.
    private func checkLayoutBExtraKeys() throws {
        let deck = deckBOnScreen(keysHidden: false)
        let expected = DeckLayoutB.frames(deck: deck.size, keyboardHidden: false, extraKeysOpen: true)
        let room = try XCTUnwrap(DeckLayoutB.frames(deck: deck.size, keyboardHidden: false).desktops)
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        let pad = element("trackpad-pad").frame
        var frames: [CGRect] = []
        for key in ExtraKey.allCases {
            let found = element(key.identifier)
            XCTAssertTrue(found.exists, "no \(key.identifier)")
            XCTAssertEqual(found.label, key.label, key.identifier)
            XCTAssertTrue(found.isEnabled, "\(key.identifier) is drawn off")
            let place = try XCTUnwrap(expected.extraKeys[key]).offsetBy(dx: deck.origin.x, dy: deck.origin.y)
            let frame = found.frame
            let worst = max(abs(frame.minX - place.minX), abs(frame.minY - place.minY),
                            abs(frame.width - place.width), abs(frame.height - place.height))
            XCTAssertLessThanOrEqual(worst, 1, "\(key.identifier) is at \(frame), the design says \(place)")
            XCTAssertEqual(frame.width, 44, accuracy: 1, "\(key.identifier)'s width")
            XCTAssertEqual(frame.height, 36, accuracy: 1, "\(key.identifier)'s height")
            XCTAssertEqual(frame.minY, pad.minY + 8, accuracy: 1, "\(key.identifier) is not 8 pt below the trackpad's top")
            XCTAssertGreaterThanOrEqual(frame.minX, (frames.last?.maxX ?? room.minX) - 1, "\(key.identifier) is out of order or outside the desktop space")
            frames.append(frame)
        }
        let first = try XCTUnwrap(frames.first), last = try XCTUnwrap(frames.last)
        XCTAssertLessThanOrEqual(last.maxX, room.maxX + 1, "the six keys run past the desktop space")
        XCTAssertEqual(first.minX - pad.minX, pad.maxX - last.maxX, accuracy: 1, "the six keys are not centred on the trackpad")
        for (before, after) in zip(frames, frames.dropFirst()) {
            XCTAssertEqual(after.minX - before.minX, 50, accuracy: 1, "the six keys are not 50 pt apart")
        }
    }

    /// The open Zoom pair in layout B: an 88 × 38-pt capsule where `DeckLayoutB.frames` puts it,
    /// its right edge 4 pt left of the Zoom key, centred on that key, over the trackpad's right
    /// edge, zoom out on the left. Returns the capsule's frame on screen.
    private func checkLayoutBZoomPair(keysHidden: Bool) throws -> CGRect {
        let deck = deckBOnScreen(keysHidden: keysHidden)
        let place = DeckLayoutB.frames(deck: deck.size, keyboardHidden: keysHidden).zoomPair.capsule
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        let zoom = element("deck-zoom").frame, pad = element("trackpad-pad").frame
        let zoomOut = element("deck-zoom-out").frame, zoomIn = element("deck-zoom-in").frame
        let capsule = zoomOut.union(zoomIn)
        let worst = max(abs(capsule.minX - place.minX), abs(capsule.minY - place.minY),
                        abs(capsule.width - place.width), abs(capsule.height - place.height))
        XCTAssertLessThanOrEqual(worst, 1, "the Zoom pair is at \(capsule), the design says \(place)")
        XCTAssertEqual(capsule.width, 88, accuracy: 1)
        XCTAssertEqual(capsule.height, 38, accuracy: 1)
        XCTAssertEqual(zoom.minX - capsule.maxX, 4, accuracy: 1, "the pair is not directly left of the Zoom key")
        XCTAssertEqual(capsule.midY, zoom.midY, accuracy: 1, "the pair is not level with the Zoom key")
        XCTAssertLessThan(zoomOut.midX, zoomIn.midX, "zoom out is not left of zoom in")
        XCTAssertLessThan(capsule.minX, pad.maxX, "the pair does not lie over the trackpad")
        XCTAssertGreaterThanOrEqual(capsule.maxX, pad.maxX - 1, "the pair does not reach the trackpad's right edge")
        XCTAssertGreaterThanOrEqual(capsule.minY, pad.minY - 1, "the pair starts above the trackpad")
        return capsule
    }

    /// How much of a place on screen reads system blue (#0A84FF) in a picture AXe saved: the
    /// share of a grid of points inside `frame`, in the strips above and below the icon in its
    /// middle, from 0 to 1. `frame` and `screen` are in the app's points.
    ///
    /// AXe's picture may be turned against the app, so the place is looked up under each
    /// quarter turn and the bluest reading is returned: a blue key reads blue under the right
    /// turn, and a key that is not blue reads blue under none.
    private func shareOfSystemBlue(inPicture path: String, at frame: CGRect, screen: CGSize) throws -> Double {
        let picture = try Picture(path: path)
        XCTAssertGreaterThan(frame.width, 20, "no place to sample")
        XCTAssertGreaterThan(frame.height, 20, "no place to sample")
        var points: [CGPoint] = []
        for row in [0.125, 0.175, 0.225, 0.775, 0.825, 0.875] {
            for column in stride(from: 0.15, through: 0.85, by: 0.0875) {
                points.append(CGPoint(x: frame.minX + frame.width * column, y: frame.minY + frame.height * row))
            }
        }
        var shares: [Double] = []
        for turn in 0..<4 {
            var blue = 0
            for point in points {
                // Where the point is, as a share of the screen, then as a share of the picture.
                let x = point.x / screen.width, y = point.y / screen.height
                let (u, v): (CGFloat, CGFloat) = switch turn {
                case 0: (x, y)
                case 1: (1 - y, x)
                case 2: (1 - x, 1 - y)
                default: (y, 1 - x)
                }
                // #0A84FF is red 10, green 132, blue 255. A picture saved in the screen's wider
                // colour range reads the same blue with more red (about 52), so red gets more
                // room. The key's grey (56 or 148 on all three) is far outside on blue.
                if let colour = picture.colour(atShare: CGPoint(x: u, y: v)),
                   colour.red <= 75, abs(colour.green - 0x84) <= 35, colour.blue >= 215 {
                    blue += 1
                }
            }
            shares.append(Double(blue) / Double(points.count))
        }
        print("SIMCHECK blue at \(frame) in \(path) (\(picture.width)x\(picture.height) pixels), by quarter turn: \(shares)")
        return shares.max() ?? 0
    }

    // MARK: Layout C

    /// Laptop layout "On", then layout C from the More panel.
    private func showLayoutC() {
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        chooseDeckLayout(.c)
        XCTAssertTrue(waitUntil(5) { self.deckIsLayoutC }, "the deck did not switch to layout C")
    }

    /// In layout C esc and Apps are in one column on the trackpad itself. In layout B they are
    /// in one column beside the trackpad, and in layout A in one row above the keys.
    private var deckIsLayoutC: Bool {
        let esc = element("key-esc"), apps = element("deck-apps"), pad = element("trackpad-pad")
        guard esc.exists, apps.exists, pad.exists else { return false }
        return pad.frame.insetBy(dx: -1, dy: -1).contains(esc.frame)
            && abs(esc.frame.minX - apps.frame.minX) < 1 && esc.frame.maxY <= apps.frame.minY + 1
    }

    /// Where layout C's deck is on screen: its left and right edges 6 pt outside the trackpad's,
    /// its top 6 pt above the keys (or above the big trackpad), its bottom from the trackpad or
    /// the click buttons.
    private func deckCOnScreen(keysHidden: Bool) -> (origin: CGPoint, size: CGSize) {
        let pad = element("trackpad-pad").frame
        let side = DeckLayoutA.trackpadInset
        let top = (keysHidden ? pad.minY : element("key-q").frame.minY) - DeckLayoutC.topGap
        let bottom = keysHidden ? app.buttons["Click"].frame.maxY : pad.maxY
        return (CGPoint(x: pad.minX - side, y: top), CGSize(width: pad.width + side * 2, height: bottom - top))
    }

    /// A square of `side` points in the middle of `frame`.
    private func middle(of frame: CGRect, side: CGFloat) -> CGRect {
        CGRect(x: frame.midX - side / 2, y: frame.midY - side / 2, width: side, height: side)
    }

    /// A tap by AXe whose result is known: the middle of key h. If AXe measures the screen
    /// another way than the test does, the test fails here and says so, not later as a wrong
    /// touch. The keys must be showing.
    private func requireAXePointsMatchTheTests() throws {
        let h = element("key-h").frame
        mac.clear()
        try FoldHelper.tap(CGPoint(x: h.midX, y: h.midY))
        let turned = (try? FoldHelper.orientation()) ?? "unknown"
        XCTAssertTrue(waitUntil(5) { !self.keyDowns.isEmpty },
                      "AXe tapped the middle of key h (\(h.midX), \(h.midY)) and no key arrived; the Mac got \(inputMessages). AXe's points are not the test's (AXe says the screen is turned \(turned))")
        XCTAssertEqual(keyDowns.map(\.keyCode), [MacKey.h],
                       "AXe tapped the middle of key h and another key arrived: AXe's points are not the test's (turned \(turned))")
        // Wait for h to come up, so its release is not counted with the next touch.
        XCTAssertTrue(waitUntil(5) { self.keys.contains { $0.keyCode == MacKey.h && !$0.isDown } }, "h never came up")
    }

    /// Compares layout C's parts on screen with `DeckLayoutC.frames`, within 1 pt, for the deck
    /// read from the screen (`deckCOnScreen`). An icon's element is its touch area. The extra
    /// keys and the Zoom pair must be closed. `onTheDuoInnerScreen` also requires the deck
    /// itself to be where EXPERIENCE.md puts it on the iPhone Duo held like a laptop, and each
    /// part to have the design's own number. The phone may keep more than 16 pt free at the
    /// bottom for the home bar (the simulator keeps 34); then only the trackpad is shorter, by
    /// the difference, and the icons on it sit closer together.
    private func checkLayoutCFrames(keysHidden: Bool, onTheDuoInnerScreen: Bool = false) throws {
        func frame(_ identifier: String) -> CGRect { element(identifier).frame }
        func check(_ found: CGRect, _ expected: CGRect, _ name: String) {
            let worst = max(abs(found.minX - expected.minX), abs(found.minY - expected.minY),
                            abs(found.width - expected.width), abs(found.height - expected.height))
            XCTAssertLessThanOrEqual(worst, 1, "\(name) is at \(found), the design says \(expected)")
        }
        let pad = frame("trackpad-pad")
        let (origin, deck) = deckCOnScreen(keysHidden: keysHidden)
        print("SIMCHECK layout C deck at \(origin), size \(deck), keys hidden \(keysHidden)")
        var shorter: CGFloat = 0
        if onTheDuoInnerScreen {
            let window = app.windows.firstMatch.frame
            check(window, CGRect(x: 0, y: 0, width: 669, height: 951), "the screen")
            let kept = window.height - (origin.y + deck.height)
            print("SIMCHECK the phone keeps \(kept) pt free under the deck; the design assumes 16")
            XCTAssertGreaterThanOrEqual(kept, 15, "the deck comes closer than 16 pt to the bottom")
            XCTAssertLessThanOrEqual(kept, 35, "more room under the deck than a home bar needs")
            shorter = max(0, kept - 16)
            check(CGRect(origin: origin, size: deck), CGRect(x: 16, y: 475.5, width: 637, height: 459.5 - shorter),
                  "the deck on the iPhone Duo")
        }
        let expected = DeckLayoutC.frames(deck: deck, keyboardHidden: keysHidden)
        func onScreen(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: origin.x, dy: origin.y) }

        // The ten icons, in the design's order from top to bottom. Each element is its icon's
        // touch area.
        for button in DeckButton.allCases {
            check(frame(button.identifier), onScreen(try XCTUnwrap(expected.touchAreas[button])), button.identifier)
        }
        let left = ["key-esc", "key-⇥", "deck-apps", "deck-mic", "deck-keyboard"].map(frame)
        let right = ["deck-emoji", "deck-displays", "deck-zoom", "deck-extra", "deck-more"].map(frame)
        XCTAssertEqual(DeckLayoutC.leftIcons.map(\.identifier), ["key-esc", "key-⇥", "deck-apps", "deck-mic", "deck-keyboard"])
        XCTAssertEqual(DeckLayoutC.rightIcons.map(\.identifier), ["deck-emoji", "deck-displays", "deck-zoom", "deck-extra", "deck-more"])
        for (name, column) in [("left", left), ("right", right)] {
            for (above, below) in zip(column, column.dropFirst()) {
                XCTAssertLessThanOrEqual(above.maxY, below.minY + 0.5, "the \(name) icons are out of order or overlap: \(column)")
                // Evenly spaced: every step from one icon to the next is the first step.
                XCTAssertEqual(below.minY - above.minY, column[1].minY - column[0].minY, accuracy: 1,
                               "the \(name) icons are not evenly spaced: \(column)")
            }
            XCTAssertTrue(column.allSatisfy { abs($0.width - 44) <= 1 && abs($0.height - 44) <= 1 },
                          "a touch area of the \(name) icons is not 44 × 44: \(column)")
            XCTAssertTrue(column.allSatisfy { pad.insetBy(dx: -1, dy: -1).contains($0) }, "a \(name) icon is not on the trackpad: \(column)")
        }
        // The touch areas are 12 pt in from the trackpad's left and right edges.
        XCTAssertTrue(left.allSatisfy { abs($0.minX - pad.minX - 12) <= 1 }, "the left icons are not 12 pt in from the trackpad's edge: \(left)")
        XCTAssertTrue(right.allSatisfy { abs(pad.maxX - $0.maxX - 12) <= 1 }, "the right icons are not 12 pt in from the trackpad's edge: \(right)")

        // The trackpad, as wide as the deck less 6 pt on each side, with nothing beside it, and
        // the desktops' empty room at its top between the two columns of icons.
        check(pad, onScreen(expected.trackpad), "the trackpad")
        let room = onScreen(try XCTUnwrap(expected.desktops))
        check(room, CGRect(x: pad.minX + 56, y: pad.minY + 8, width: pad.width - 112, height: min(26, max(0, pad.height - 8))),
              "the desktop space")
        XCTAssertEqual(room.minX, left[0].maxX, accuracy: 1, "the desktop space does not start where the left icons end")
        XCTAssertEqual(room.maxX, right[0].minX, accuracy: 1, "the desktop space does not end where the right icons start")
        for key in ExtraKey.allCases {
            XCTAssertFalse(element(key.identifier).exists, "\(key.identifier) shows in the desktop space")
        }
        XCTAssertFalse(element("deck-zoom-in").exists, "the Zoom pair is open")
        if onTheDuoInnerScreen {
            // The design's own numbers. The trackpad starts 216 pt down with the keys showing
            // and 6 pt down without, and is 243.5 or 399.5 pt tall on the design's deck. Less
            // 8 pt free at its top and bottom, its height is split into five bands with a
            // 44-pt touch area in the middle of each; on a trackpad under 236 pt the free
            // strips shrink first.
            let padTop = 475.5 + (keysHidden ? 6 : 216)
            let padHeight = (keysHidden ? 399.5 : 243.5) - shorter
            let strip = min(8, max(0, (padHeight - 220) / 2))
            let band = (padHeight - strip * 2) / 5
            for (x, column) in [(CGFloat(34), left), (CGFloat(591), right)] {
                for (index, area) in column.enumerated() {
                    check(area, CGRect(x: x, y: padTop + strip + band * CGFloat(index) + (band - 44) / 2, width: 44, height: 44),
                          "icon \(index + 1) of the column at x \(x)")
                }
            }
            XCTAssertEqual(pad.width, 625, accuracy: 1, "the trackpad's width")
            XCTAssertEqual(room.width, 513, accuracy: 1, "the desktop space's width")
        }

        if keysHidden {
            XCTAssertFalse(element("key-q").exists, "the keys show with the keyboard hidden")
            let clicks = try XCTUnwrap(expected.clickButtons)
            let click = app.buttons["Click"].frame, rightClick = app.buttons["Right-click"].frame
            check(click, onScreen(clicks.left), "Click")
            check(rightClick, onScreen(clicks.right), "Right-click")
            XCTAssertEqual(click.height, 48, accuracy: 1, "Click's height")
            XCTAssertEqual(click.minY - pad.maxY, 6, accuracy: 1, "the gap above Click")
            // Click and Right-click lie under the trackpad, from its left edge to its right.
            XCTAssertEqual(click.minX, pad.minX, accuracy: 1, "Click does not start at the trackpad's left edge")
            XCTAssertEqual(rightClick.maxX, pad.maxX, accuracy: 1, "Right-click does not end at the trackpad's right edge")
            // Every icon is on the big trackpad, above Click and Right-click.
            for button in DeckButton.allCases {
                XCTAssertLessThanOrEqual(frame(button.identifier).maxY, pad.maxY + 1, "\(button.identifier) is not on the big trackpad")
            }
            if onTheDuoInnerScreen {
                check(pad, CGRect(x: 22, y: 475.5 + 6, width: 625, height: 399.5 - shorter), "the big trackpad")
                check(click, CGRect(x: 22, y: 475.5 + 411.5 - shorter, width: 309.5, height: 48), "Click")
                check(rightClick, CGRect(x: 16 + 321.5, y: 475.5 + 411.5 - shorter, width: 309.5, height: 48), "Right-click")
            }
            return
        }
        XCTAssertFalse(app.buttons["Click"].exists, "the small trackpad has a Click button")
        let keyboard = onScreen(try XCTUnwrap(expected.keyboard))
        for (index, key) in ["key-q", "key-a", "key-z", "key-space"].enumerated() {
            let row = DeckLayoutA.keyboardRow(index, height: DeckLayoutC.keyboardHeight)
            let found = frame(key)
            XCTAssertEqual(found.minY, keyboard.minY + row.y, accuracy: 1, "the top of keyboard row \(index + 1)")
            XCTAssertEqual(found.height, row.height, accuracy: 1, "the height of keyboard row \(index + 1)")
            XCTAssertEqual(found.height, 46, accuracy: 1, "the height of keyboard row \(index + 1)")
        }
        let q = frame("key-q"), p = frame("key-p"), space = frame("key-space")
        XCTAssertEqual(q.width, keyboard.width / 10 - 6, accuracy: 1, "a letter key's width")
        XCTAssertEqual(q.minX, keyboard.minX + 6, accuracy: 1, "the first key's left edge")
        XCTAssertEqual(p.maxX, keyboard.maxX - 6, accuracy: 1, "the last key's right edge")
        XCTAssertEqual(frame("key-→").maxX, p.maxX, accuracy: 1, "the bottom row's right edge")
        XCTAssertEqual(space.maxY, keyboard.maxY, accuracy: 1, "the keyboard's height")
        // No button row: the keys start 6 pt below the deck's top, and every icon is below them.
        for button in DeckButton.allCases {
            XCTAssertGreaterThanOrEqual(frame(button.identifier).minY, space.maxY + 7,
                                        "\(button.identifier) is not below the keyboard")
        }
        XCTAssertGreaterThanOrEqual(pad.minY - space.maxY, 7, "the gap between the keys and the trackpad")
        if onTheDuoInnerScreen {
            XCTAssertEqual(q.width, 58, accuracy: 1, "a letter key's width")
            XCTAssertEqual(q.height, 46, accuracy: 1, "a letter key's height")
            check(keyboard, CGRect(x: 16, y: 475.5 + 6, width: 637, height: 202), "the keyboard")
            check(pad, CGRect(x: 22, y: 475.5 + 216, width: 625, height: 243.5 - shorter), "the small trackpad")
        }
    }

    /// With the keys showing and the extra keys open in layout C: six keys, 44 × 36 pt, 8 pt
    /// below the trackpad's top, centred, in order, in the desktops' place between the two
    /// columns of icons, each where `DeckLayoutC.frames` puts it within 1 pt, with its
    /// VoiceOver label.
    private func checkLayoutCExtraKeys() throws {
        let deck = deckCOnScreen(keysHidden: false)
        let expected = DeckLayoutC.frames(deck: deck.size, keyboardHidden: false, extraKeysOpen: true)
        let room = try XCTUnwrap(DeckLayoutC.frames(deck: deck.size, keyboardHidden: false).desktops)
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        let pad = element("trackpad-pad").frame
        var frames: [CGRect] = []
        for key in ExtraKey.allCases {
            let found = element(key.identifier)
            XCTAssertTrue(found.exists, "no \(key.identifier)")
            XCTAssertEqual(found.label, key.label, key.identifier)
            XCTAssertTrue(found.isEnabled, "\(key.identifier) is drawn off")
            let place = try XCTUnwrap(expected.extraKeys[key]).offsetBy(dx: deck.origin.x, dy: deck.origin.y)
            let frame = found.frame
            let worst = max(abs(frame.minX - place.minX), abs(frame.minY - place.minY),
                            abs(frame.width - place.width), abs(frame.height - place.height))
            XCTAssertLessThanOrEqual(worst, 1, "\(key.identifier) is at \(frame), the design says \(place)")
            XCTAssertEqual(frame.width, 44, accuracy: 1, "\(key.identifier)'s width")
            XCTAssertEqual(frame.height, 36, accuracy: 1, "\(key.identifier)'s height")
            XCTAssertEqual(frame.minY, pad.minY + 8, accuracy: 1, "\(key.identifier) is not 8 pt below the trackpad's top")
            XCTAssertGreaterThanOrEqual(frame.minX, (frames.last?.maxX ?? room.minX) - 1, "\(key.identifier) is out of order or outside the desktop space")
            frames.append(frame)
        }
        let first = try XCTUnwrap(frames.first), last = try XCTUnwrap(frames.last)
        XCTAssertLessThanOrEqual(last.maxX, room.maxX + 1, "the six keys run past the desktop space")
        XCTAssertEqual(first.minX - pad.minX, pad.maxX - last.maxX, accuracy: 1, "the six keys are not centred on the trackpad")
        for (before, after) in zip(frames, frames.dropFirst()) {
            XCTAssertEqual(after.minX - before.minX, 50, accuracy: 1, "the six keys are not 50 pt apart")
        }
        // Between the two columns of icons, which did not move.
        XCTAssertGreaterThanOrEqual(first.minX, element("key-esc").frame.maxX - 1, "the six keys reach the left icons")
        XCTAssertLessThanOrEqual(last.maxX, element("deck-emoji").frame.minX + 1, "the six keys reach the right icons")
        for button in DeckButton.allCases {
            let place = try XCTUnwrap(expected.touchAreas[button]).offsetBy(dx: deck.origin.x, dy: deck.origin.y)
            let frame = element(button.identifier).frame
            XCTAssertLessThanOrEqual(max(abs(frame.minX - place.minX), abs(frame.minY - place.minY)), 1,
                                     "\(button.identifier) moved when the extra keys opened")
        }
    }

    /// The open Zoom pair in layout C: an 88 × 38-pt capsule where `DeckLayoutC.frames` puts it,
    /// its right edge 2 pt left of the magnifier icon's touch area, centred on it, over the
    /// trackpad, zoom out on the left. Returns the capsule's frame on screen.
    @discardableResult
    private func checkLayoutCZoomPair(keysHidden: Bool) throws -> CGRect {
        let deck = deckCOnScreen(keysHidden: keysHidden)
        let place = DeckLayoutC.frames(deck: deck.size, keyboardHidden: keysHidden).zoomPair.capsule
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
        let zoom = element("deck-zoom").frame, pad = element("trackpad-pad").frame
        let zoomOut = element("deck-zoom-out").frame, zoomIn = element("deck-zoom-in").frame
        let capsule = zoomOut.union(zoomIn)
        let worst = max(abs(capsule.minX - place.minX), abs(capsule.minY - place.minY),
                        abs(capsule.width - place.width), abs(capsule.height - place.height))
        XCTAssertLessThanOrEqual(worst, 1, "the Zoom pair is at \(capsule), the design says \(place)")
        XCTAssertEqual(capsule.width, 88, accuracy: 1)
        XCTAssertEqual(capsule.height, 38, accuracy: 1)
        XCTAssertEqual(zoom.minX - capsule.maxX, 2, accuracy: 1, "the pair is not directly left of the magnifier's touch area")
        XCTAssertEqual(capsule.midY, zoom.midY, accuracy: 1, "the pair is not level with the magnifier")
        XCTAssertLessThan(zoomOut.midX, zoomIn.midX, "zoom out is not left of zoom in")
        XCTAssertTrue(pad.insetBy(dx: -1, dy: -1).contains(capsule), "the pair does not lie over the trackpad: \(capsule) on \(pad)")
        return capsule
    }

    /// Every pixel of a place on screen in a picture AXe saved, with the point it is at. `rect`
    /// and `screen` are in the app's points; the iPhone Duo draws 3 pixels to a point. `turn`
    /// is how many quarter turns AXe's picture is turned against the app.
    private func pixels(of picture: Picture, in rect: CGRect, screen: CGSize, turn: Int)
        -> [(point: CGPoint, colour: (red: Int, green: Int, blue: Int))] {
        var found: [(point: CGPoint, colour: (red: Int, green: Int, blue: Int))] = []
        let step: CGFloat = 1.0 / 3
        var y = rect.minY + step / 2
        while y < rect.maxY {
            var x = rect.minX + step / 2
            while x < rect.maxX {
                // Where the point is, as a share of the screen, then as a share of the picture.
                let across = x / screen.width, down = y / screen.height
                let (u, v): (CGFloat, CGFloat) = switch turn {
                case 0: (across, down)
                case 1: (1 - down, across)
                case 2: (1 - across, 1 - down)
                default: (down, 1 - across)
                }
                if let colour = picture.colour(atShare: CGPoint(x: u, y: v)) {
                    found.append((CGPoint(x: x, y: y), colour))
                }
                x += step
            }
            y += step
        }
        return found
    }

    /// E01-REQ-07: an icon of layout C is a plain picture with no box. In a picture AXe saved,
    /// the icon's 44 × 44 touch area must hold nothing brighter than the trackpad (#333333)
    /// outside its middle 27 × 27 pt, and something brighter inside it: the 23-pt picture, with
    /// 2 pt to spare on each side.
    ///
    /// AXe's picture may be turned against the app, so the place is looked up under each quarter
    /// turn. Only the right turn finds bare trackpad around a picture; that turn is returned,
    /// for the other readings of the same picture. If no turn fits, the test fails.
    private func checkIconIsPlain(inPicture path: String, touchArea: CGRect, screen: CGSize, name: String) throws -> Int {
        let picture = try Picture(path: path)
        XCTAssertEqual(touchArea.width, 44, accuracy: 1, "\(name)'s touch area")
        XCTAssertEqual(touchArea.height, 44, accuracy: 1, "\(name)'s touch area")
        let inside = middle(of: touchArea, side: 27)
        // The trackpad is 51 on red, green and blue. A pixel is "the trackpad" within 14 of
        // that, and "brighter" from 40 above it on all three (an icon at rest is about 163).
        let trackpad = 51, slack = 14, brighter = 40
        var readings: [String] = []
        var fits: [Int] = []
        for turn in 0..<4 {
            var aroundDarkest = 255, aroundBrightest = 0, aroundCount = 0, insideBrightest = 0
            for (point, colour) in pixels(of: picture, in: touchArea, screen: screen, turn: turn) {
                let low = min(colour.red, colour.green, colour.blue), high = max(colour.red, colour.green, colour.blue)
                if inside.contains(point) {
                    insideBrightest = max(insideBrightest, low)
                } else {
                    aroundDarkest = min(aroundDarkest, low)
                    aroundBrightest = max(aroundBrightest, high)
                    aroundCount += 1
                }
            }
            readings.append("turn \(turn): around the middle \(aroundDarkest) to \(aroundBrightest) over \(aroundCount) pixels, brightest in the middle \(insideBrightest)")
            if aroundCount > 0, aroundDarkest >= trackpad - slack, aroundBrightest <= trackpad + slack,
               insideBrightest >= trackpad + brighter {
                fits.append(turn)
            }
        }
        print("SIMCHECK plain icon \(name) at \(touchArea) in \(path) (\(picture.width)x\(picture.height) pixels): \(readings)")
        return try XCTUnwrap(fits.first,
                             "\(name) is not a plain picture on bare trackpad: outside the middle 27 × 27 pt of its touch area the picture should read the trackpad's \(trackpad) and inside it something brighter. Read: \(readings)")
    }

    /// How many pixels of a place on screen read system blue (#0A84FF) in a picture AXe saved,
    /// under the quarter turn `checkIconIsPlain` found for that picture.
    private func bluePixels(inPicture path: String, in rect: CGRect, screen: CGSize, turn: Int) throws -> Int {
        let picture = try Picture(path: path)
        // #0A84FF is red 10, green 132, blue 255. A picture saved in the screen's wider colour
        // range reads the same blue with more red (about 52), and the edge of a thin line is
        // mixed with the trackpad under it, so each gets room. No grey passes: blue must be
        // far above red.
        let blue = pixels(of: picture, in: rect, screen: screen, turn: turn).filter {
            $0.colour.blue >= 180 && $0.colour.red <= 90 && abs($0.colour.green - 0x84) <= 45
                && $0.colour.blue - $0.colour.red >= 110
        }.count
        print("SIMCHECK \(blue) blue pixels at \(rect) in \(path), quarter turn \(turn)")
        return blue
    }

    // MARK: Desktop strip

    /// One desktop the strip shows, as the screen reports it.
    private struct ShownDesktop: Equatable {
        let number: Int
        let label: String
        let frame: CGRect
        let isEnabled: Bool
    }

    /// The desktop strip as the screen reports it: its tray, nil when there is none, and its
    /// tiles in the order of their numbers. Tiles scrolled out of the tray are in it too, with
    /// frames outside the tray's.
    private struct StripOnScreen: Equatable {
        var tray: CGRect?
        var desktops: [ShownDesktop] = []
        var isEmpty: Bool { tray == nil && desktops.isEmpty }
    }

    /// The deck's grey, #1A1A1A, which lies under layout A's row.
    private static let deckGrey = 26.0

    /// The start of each desktop-strip test, as `testExtraKeysOpenInTheDesktopSpaceAndClose`
    /// starts: upright on the open screen with Laptop layout "On", so the deck is 637 pt wide
    /// and shows layout A.
    private func showTheDeckUprightForTheStrip() throws {
        try FoldHelper.ask("ping")
        // Upright on the open screen, the posture these tests measure; later tests start open flat.
        addTeardownBlock { _ = try? FoldHelper.setHinge("open") }
        try unfoldWithTheFoldAcross()
        connect()
        chooseLaptopLayout("On")
        XCTAssertTrue(deckMore.waitForExistence(timeout: 5), "no deck with Laptop layout on")
    }

    /// Layout A's room for the desktops, between tab and Emoji, where it is on screen.
    private func desktopSlotOnScreen() -> CGRect {
        let deck = deckOnScreen()
        return DeckLayoutA.frames(deck: deck.size, keyboardHidden: false).desktopSlot
            .offsetBy(dx: deck.origin.x, dy: deck.origin.y)
    }

    /// Reads the strip from one snapshot of the screen, so the tray and every tile are from
    /// the same moment. Nil when the screen could not be read: that is not an empty strip, and
    /// no check may take it for one.
    private func stripOnScreen() -> StripOnScreen? {
        var found = StripOnScreen()
        guard let root = try? app.snapshot() else { return nil }
        var waiting: [XCUIElementSnapshot] = [root]
        let prefix = "desktop-"
        while let next = waiting.popLast() {
            if next.identifier == DesktopStrip.trayIdentifier {
                found.tray = next.frame
            } else if next.identifier.hasPrefix(prefix), let number = Int(next.identifier.dropFirst(prefix.count)) {
                found.desktops.append(ShownDesktop(number: number, label: next.label, frame: next.frame, isEnabled: next.isEnabled))
            }
            waiting.append(contentsOf: next.children)
        }
        found.desktops.sort { $0.number < $1.number }
        return found
    }

    /// Reads the strip until two readings a moment apart agree, so a strip that is still
    /// sliding to its place has arrived. Gives up after 5 s with the last reading. A reading
    /// that failed is passed over; if every one failed, the test fails.
    private func settledStrip(file: StaticString = #filePath, line: UInt = #line) -> StripOnScreen {
        var last = stripOnScreen()
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
            guard let now = stripOnScreen() else { continue }
            if now == last { return now }
            last = now
        }
        guard let last else {
            XCTFail("the screen could not be read in 5 s, so what the strip shows is not known", file: file, line: line)
            return StripOnScreen()
        }
        return last
    }

    /// Has the stand-in Mac send a desktop list, waits until the strip shows one tile for each
    /// desktop with the right labels and has stopped moving, and returns what it shows. Fails
    /// the test if the strip does not get there in 10 s.
    @discardableResult
    private func showDesktops(_ list: DesktopList, file: StaticString = #filePath, line: UInt = #line) -> StripOnScreen {
        mac.send(.desktops(list))
        let labels = list.ids.indices.map { DesktopStrip.label(number: $0 + 1, isCurrent: $0 + 1 == list.currentNumber) }
        var shown = stripOnScreen()
        let deadline = Date().addingTimeInterval(10)
        while shown?.desktops.map(\.label) != labels, Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
            shown = stripOnScreen()
        }
        XCTAssertNotNil(shown, "the screen could not be read, so what the strip shows is not known", file: file, line: line)
        XCTAssertEqual(shown?.desktops.map(\.label), labels, "the strip does not show the list the Mac sent", file: file, line: line)
        XCTAssertEqual(shown?.desktops.map(\.number), list.ids.indices.map { $0 + 1 },
                       "the tiles are not desktop-1 to desktop-\(list.ids.count)", file: file, line: line)
        return settledStrip(file: file, line: line)
    }

    /// E02-REQ-15 where the strip lies on the trackpad: AXe taps the middle of the third tile
    /// of `shown` (ids 11 to 14, the second current). The stand-in Mac must record one desktop
    /// request, for id 13, and no click or other input: on the trackpad a tap would otherwise
    /// be a click. Clears what the Mac recorded first.
    private func tapTheThirdTileOnTheTrackpad(_ shown: StripOnScreen, _ name: String,
                                              file: StaticString = #filePath, line: UInt = #line) throws {
        let tile = try XCTUnwrap(shown.desktops.first { $0.number == 3 }, "\(name): no desktop-3 to tap", file: file, line: line)
        XCTAssertTrue(tile.isEnabled, "\(name): desktop-3 is drawn off", file: file, line: line)
        mac.clear()
        try FoldHelper.tap(CGPoint(x: tile.frame.midX, y: tile.frame.midY))
        XCTAssertTrue(waitUntil(5) { !self.desktopRequests.isEmpty },
                      "\(name): a tap on desktop-3 sent the Mac no desktop request; it got \(mac.messages)", file: file, line: line)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(desktopRequests, [DesktopRequest(id: 13)], "\(name): the tap on desktop-3", file: file, line: line)
        XCTAssertEqual(clicks(.down) + clicks(.up), 0, "\(name): the tap on desktop-3 clicked", file: file, line: line)
        XCTAssertTrue(inputMessages.isEmpty, "\(name): the tap on desktop-3 also sent \(inputMessages)", file: file, line: line)
    }

    /// The numbers of the desktops that lie at least partly inside the tray.
    private func desktopsInside(_ tray: CGRect, of shown: StripOnScreen) -> [Int] {
        shown.desktops.filter { $0.frame.intersects(tray) }.map(\.number)
    }

    /// How wide the pill's words "Desktop N" are at a label size, in whole points: measured
    /// here the way the app measures them.
    private func pillWordsWidth(_ number: Int, size: CGFloat) -> CGFloat {
        let words = DesktopStrip.pillText(number: number) as NSString
        return words.size(withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: .semibold)]).width.rounded(.up)
    }

    private func assertFrame(_ found: CGRect, _ expected: CGRect, _ name: String, within slack: CGFloat = 1,
                             file: StaticString = #filePath, line: UInt = #line) {
        let worst = max(abs(found.minX - expected.minX), abs(found.minY - expected.minY),
                        abs(found.width - expected.width), abs(found.height - expected.height))
        XCTAssertLessThanOrEqual(worst, slack, "\(name) is at \(found), expected at \(expected)", file: file, line: line)
    }

    /// How bright a place is in a picture AXe saved: the mean of red, green and blue over the
    /// pixels within half a point of `point`, from 0 to 255. Nil outside the picture.
    private func colour(in picture: Picture, at point: CGPoint, screen: CGSize, turn: Int) -> Double? {
        let around = pixels(of: picture, in: CGRect(x: point.x - 0.5, y: point.y - 0.5, width: 1, height: 1), screen: screen, turn: turn)
        guard !around.isEmpty else { return nil }
        let sum = around.reduce(0) { $0 + $1.colour.red + $1.colour.green + $1.colour.blue }
        return Double(sum) / Double(around.count * 3)
    }

    /// E02-REQ-07: the current desktop's tile reads system blue. AXe's picture may be turned
    /// against the app, and the tile is the only system blue in the strip, so its body (below
    /// the white bar, inside the rounded corners) is looked up under each quarter turn. The
    /// turn under which it reads blue is returned, for the other readings of the same picture.
    /// If it reads blue under none, the test fails.
    private func turnOfPicture(_ path: String, whereBlueIs tile: CGRect, screen: CGSize) throws -> Int {
        let body = CGRect(x: tile.minX + 3, y: tile.minY + 5, width: tile.width - 6, height: tile.height - 7)
        let counts = try (0..<4).map { try bluePixels(inPicture: path, in: body, screen: screen, turn: $0) }
        let best = counts.max() ?? 0
        let all = Int(body.width * 3) * Int(body.height * 3)
        XCTAssertGreaterThanOrEqual(best, all * 6 / 10,
                                    "the current desktop's tile at \(tile) does not read system blue (#0A84FF) under any quarter turn of \(path): \(counts) blue pixels of about \(all)")
        return counts.firstIndex(of: best) ?? 0
    }

    /// E02-REQ-08: each grey tile reads DESIGN.md's tile grey (#4A4B52) at full strength at its
    /// centre, brighter than the tray around it (white at 6 % over the deck's #1A1A1A), and
    /// nothing in its body below the bar is brighter than that: no number, no name and no blue.
    private func checkGreyTiles(_ tiles: [CGRect], inPicture path: String, screen: CGSize, turn: Int) throws {
        let picture = try Picture(path: path)
        let grey = DesktopStrip.tileColour
        let expected = [grey.red, grey.green, grey.blue].map { Double($0) }
        XCTAssertFalse(tiles.isEmpty, "no grey tile to read")
        for tile in tiles {
            let centre = pixels(of: picture, in: CGRect(x: tile.midX - 0.5, y: tile.midY - 0.5, width: 1, height: 1), screen: screen, turn: turn)
            let read = try XCTUnwrap(centre.first, "the tile at \(tile) is outside the picture \(path)").colour
            let worst = max(abs(Double(read.red) - expected[0]), abs(Double(read.green) - expected[1]), abs(Double(read.blue) - expected[2]))
            XCTAssertLessThanOrEqual(worst, 10,
                                     "the centre of the tile at \(tile) reads \(read); the design's tile grey #4A4B52 is \(expected.map { Int($0) })")
            // Brighter than the bare tray beside it, 3 pt past its right edge.
            let beside = try XCTUnwrap(colour(in: picture, at: CGPoint(x: tile.maxX + 3, y: tile.midY), screen: screen, turn: turn))
            XCTAssertGreaterThanOrEqual(Double(read.red + read.green + read.blue) / 3, beside + 5,
                                        "the tile at \(tile) is no brighter than the tray beside it (\(beside))")
            // Its body: below the 3-pt bar, inside the 1-pt edge.
            let body = CGRect(x: tile.minX + 1, y: tile.minY + 5, width: tile.width - 2, height: tile.height - 6)
            let brightest = pixels(of: picture, in: body, screen: screen, turn: turn)
                .map { max($0.colour.red, $0.colour.green, $0.colour.blue) }.max() ?? 0
            XCTAssertLessThanOrEqual(Double(brightest), (expected.max() ?? 0) + 30,
                                     "something brighter than the tile itself is drawn on the grey tile at \(tile): a pixel reads \(brightest)")
        }
    }

    /// E02-REQ-11: an edge of the tray past which tiles are hidden fades over 26 pt. A point of
    /// a grey tile's body between 2 and 15 pt from that edge must be darker than the same
    /// point of a grey tile that lies in the tray's clear middle.
    private func checkAnEdgeFades(leftEdge: Bool, inPicture path: String, tray: CGRect, desktops: [ShownDesktop],
                                  screen: CGSize, turn: Int) throws {
        let picture = try Picture(path: path)
        let edge = leftEdge ? "left" : "right"
        let greys = desktops.filter { !$0.label.hasSuffix("current") }.map(\.frame)
        let fade = DesktopStrip.fadeWidth
        let clear = try XCTUnwrap(greys.first { $0.minX >= tray.minX + fade && $0.maxX <= tray.maxX - fade },
                                  "no grey tile in the tray's clear middle to compare with")
        // The point of a tile's body, 3 pt inside the tile, that is nearest the edge.
        let near = leftEdge ? tray.minX + 2 : tray.maxX - 15, far = leftEdge ? tray.minX + 15 : tray.maxX - 2
        var sample: (x: CGFloat, tile: CGRect)?
        for tile in greys {
            let low = max(tile.minX + 3, near), high = min(tile.maxX - 3, far)
            if low <= high { sample = (leftEdge ? low : high, tile) }
        }
        let found = try XCTUnwrap(sample, "no grey tile reaches into the 26 pt at the tray's \(edge) edge: \(greys) in \(tray)")
        let down = found.tile.height / 2 + 2
        let faded = try XCTUnwrap(colour(in: picture, at: CGPoint(x: found.x, y: found.tile.minY + down), screen: screen, turn: turn))
        let same = try XCTUnwrap(colour(in: picture, at: CGPoint(x: clear.minX + (found.x - found.tile.minX), y: clear.minY + down),
                                        screen: screen, turn: turn))
        print("SIMCHECK fade at the \(edge) edge of \(tray): \(faded) at x \(found.x), \(same) for the same point of the tile at \(clear)")
        XCTAssertLessThanOrEqual(faded, same - 5,
                                 "the tray's \(edge) edge does not fade: a tile's pixel \(abs(found.x - (leftEdge ? tray.minX : tray.maxX))) pt from the edge reads \(faded), the same pixel of a tile mid-strip \(same)")
    }

    // MARK: Displays sheet

    /// The plain colours of the three pictures the stand-in Mac sends for the sheet: red for
    /// Built-in Display, green for External Display and yellow for All Displays. None is
    /// blue, the colour the outline is read by.
    private static let builtInPictureColour = UIColor(red: 0.92, green: 0.08, blue: 0.08, alpha: 1)
    private static let externalPictureColour = UIColor(red: 0.08, green: 0.80, blue: 0.08, alpha: 1)
    private static let allPictureColour = UIColor(red: 0.95, green: 0.85, blue: 0.05, alpha: 1)

    /// One of the stand-in Mac's three plain colours, as a picture AXe took is read for it.
    private enum PlainColour {
        case red, green, yellow
    }

    /// Taps the deck's Displays button and waits for the sheet.
    private func openTheDisplaysSheet(file: StaticString = #filePath, line: UInt = #line) {
        element(DeckButton.displays.identifier).tap()
        XCTAssertTrue(displaysTitle.waitForExistence(timeout: 5), "the Displays button did not open the sheet", file: file, line: line)
    }

    /// In layouts B and C: the Displays button is not drawn off, a tap on it opens the sheet
    /// with its three choices and turns the button on, and Done closes it.
    private func checkDisplaysOpensItsSheetAndDoneClosesIt(_ layout: String, file: StaticString = #filePath, line: UInt = #line) {
        let displays = element(DeckButton.displays.identifier)
        XCTAssertTrue(displays.isEnabled, "\(layout): the Displays button is drawn off", file: file, line: line)
        displays.tap()
        XCTAssertTrue(displaysTitle.waitForExistence(timeout: 5), "\(layout): the Displays button did not open the sheet", file: file, line: line)
        XCTAssertTrue(displays.isSelected, "\(layout): the Displays button does not report on with its sheet open", file: file, line: line)
        for choice in DisplayChoice.sheetOrder {
            XCTAssertTrue(app.buttons[choice.identifier].exists, "\(layout): no \(choice.identifier) in the sheet", file: file, line: line)
        }
        app.buttons["Done"].tap()
        XCTAssertTrue(waitUntilGone(displaysTitle, 5), "\(layout): Done did not close the Displays sheet", file: file, line: line)
        XCTAssertFalse(displays.isSelected, "\(layout): the Displays button still reports on", file: file, line: line)
    }

    /// E04-REQ-02, -04, -17: the sheet's three choices as the screen reports them. Each is a
    /// button with its identifier and its name as the VoiceOver label; none is drawn off; only
    /// `outlined` reports itself selected. Returns where each is.
    @discardableResult
    private func checkTheDisplayChoices(outlined: DisplayChoice?, _ when: String,
                                        file: StaticString = #filePath, line: UInt = #line) -> [DisplayChoice: CGRect] {
        var frames: [DisplayChoice: CGRect] = [:]
        for choice in DisplayChoice.sheetOrder {
            let found = app.buttons[choice.identifier]
            guard found.exists else {
                XCTFail("\(when): no \(choice.identifier) in the Displays sheet", file: file, line: line)
                continue
            }
            XCTAssertEqual(found.label, choice.title, "\(when): the VoiceOver name of \(choice.identifier)", file: file, line: line)
            XCTAssertTrue(found.isEnabled, "\(when): \(choice.identifier) is drawn off", file: file, line: line)
            XCTAssertEqual(found.isSelected, choice == outlined,
                           "\(when): \(choice.identifier) \(choice == outlined ? "does not report" : "reports") itself selected",
                           file: file, line: line)
            frames[choice] = found.frame
        }
        return frames
    }

    /// Has the stand-in Mac send the sheet's three pictures as the Mac app does, in its
    /// order (`DisplayPictureRule.roundPictures`): Built-in Display's, plain red, External
    /// Display's, plain green, and All Displays', plain yellow.
    private func sendPlainDisplayPictures() {
        for which in DisplayPictureRule.roundPictures {
            let colour: UIColor = switch which {
            case .builtIn: Self.builtInPictureColour
            case .external: Self.externalPictureColour
            case .all: Self.allPictureColour
            }
            mac.send(.displayPicture(DisplayPicture(which: which, jpeg: StandInMac.plainPicture(colour))))
        }
    }

    /// Whether every pixel read from a place is one of the stand-in Mac's three plain colours
    /// at full strength. Red and green: its own colour reads 150 or more and at least 80
    /// above the other two. Yellow: red and green both read 150 or more and at least 80
    /// above blue. So no place reads as two of them, and a picture drawn faint reads as none.
    /// A picture saved in the screen's wider colour range reads each colour less pure, so
    /// each gets room.
    private func reads(_ found: [(point: CGPoint, colour: (red: Int, green: Int, blue: Int))], _ colour: PlainColour) -> Bool {
        guard !found.isEmpty else { return false }
        return found.allSatisfy {
            let (red, green, blue) = ($0.colour.red, $0.colour.green, $0.colour.blue)
            switch colour {
            case .red: return red >= 150 && red - max(green, blue) >= 80
            case .green: return green >= 150 && green - max(red, blue) >= 80
            case .yellow: return min(red, green) >= 150 && min(red, green) - blue >= 80
            }
        }
    }

    /// E04-REQ-02, -03, -04: reads the open sheet from a picture AXe takes, after the stand-in
    /// Mac sent its three plain pictures (`sendPlainDisplayPictures`). `tiles` is where each
    /// choice is on screen (`checkTheDisplayChoices`); each choice's picture is looked for
    /// where `DisplaysSheetLayout` puts it, which is what the app lays the sheet out from.
    ///
    /// - Built-in Display's picture reads red at its middle and External Display's green. AXe's
    ///   picture may be turned against the app, so the two are looked up under each quarter
    ///   turn; the turn under which both fit is used for the other readings. The pictures
    ///   travel from the stand-in Mac, so the look is repeated twice, 2 s apart, before the
    ///   test fails.
    /// - All Displays' picture reads yellow at its middle, at full strength: its own picture
    ///   from the Mac, not the other two.
    /// - The 3-pt edge of `outlined`'s picture reads system blue (#0A84FF) along its top and
    ///   its left side; no other choice's does.
    /// - Under each picture something lighter than the sheet is drawn: its name, All
    ///   Displays' as strong as the other two.
    private func checkTheSheetInAPicture(_ name: String, tiles: [DisplayChoice: CGRect], sheetWidth: CGFloat, screen: CGSize,
                                         outlined: DisplayChoice?, file: StaticString = #filePath, line: UInt = #line) throws {
        let rooms = tiles.mapValues { DisplaysSheetLayout.pictureRoom(inTile: $0, sheetWidth: sheetWidth) }
        let builtIn = try XCTUnwrap(rooms[.builtIn], "no Built-in Display in the sheet", file: file, line: line)
        let external = try XCTUnwrap(rooms[.external], "no External Display in the sheet", file: file, line: line)
        let all = try XCTUnwrap(rooms[.all], "no All Displays in the sheet", file: file, line: line)

        var path = "", turn: Int?
        var readings: [String] = []
        for attempt in 1...3 where turn == nil {
            // The slide and the outline's move are over after 0.25 s.
            RunLoop.current.run(until: Date().addingTimeInterval(attempt == 1 ? 0.7 : 2))
            path = try FoldHelper.screenshot(attempt == 1 ? name : "\(name)-look-\(attempt)")
            let picture = try Picture(path: path)
            readings = []
            for candidate in 0..<4 {
                let left = pixels(of: picture, in: middle(of: builtIn, side: 12), screen: screen, turn: candidate)
                let right = pixels(of: picture, in: middle(of: external, side: 12), screen: screen, turn: candidate)
                readings.append("turn \(candidate): \(left.first.map { "\($0.colour)" } ?? "outside the picture") and "
                    + (right.first.map { "\($0.colour)" } ?? "outside the picture"))
                if turn == nil, reads(left, .red), reads(right, .green) { turn = candidate }
            }
        }
        print("SIMCHECK Displays sheet \(name) in \(path), rooms \(rooms): \(readings)")
        let found = try XCTUnwrap(turn, "the sheet does not show the Mac's pictures: the middle of Built-in Display's picture at \(builtIn) should read red and External Display's at \(external) green under one quarter turn of \(path). Read, Built-in then External: \(readings)",
                                  file: file, line: line)
        let picture = try Picture(path: path)

        // All Displays: its own picture from the Mac, yellow, at full strength like the others.
        let allPixels = pixels(of: picture, in: middle(of: all, side: 12), screen: screen, turn: found)
        XCTAssertTrue(reads(allPixels, .yellow),
                      "All Displays does not show the Mac's picture for it, yellow, at full strength: the middle of \(all) reads \(allPixels.first.map { "\($0.colour)" } ?? "nothing") in \(path)",
                      file: file, line: line)

        for choice in DisplayChoice.sheetOrder {
            let room = try XCTUnwrap(rooms[choice], file: file, line: line), tile = try XCTUnwrap(tiles[choice], file: file, line: line)
            // The outline is the outer 3 pt of the picture. A line 1 pt wide down the middle of
            // it is read, along the top and the left side, clear of the rounded corners.
            let top = CGRect(x: room.minX + 16, y: room.minY + 1.1, width: room.width - 32, height: 1)
            let side = CGRect(x: room.minX + 1, y: room.minY + 16, width: 1, height: room.height - 32)
            let blue = try bluePixels(inPicture: path, in: top, screen: screen, turn: found)
                + bluePixels(inPicture: path, in: side, screen: screen, turn: found)
            let read = pixels(of: picture, in: top, screen: screen, turn: found).count
                + pixels(of: picture, in: side, screen: screen, turn: found).count
            XCTAssertGreaterThan(read, 0, "the edge of \(choice.identifier) is outside the picture \(path)", file: file, line: line)
            if choice == outlined {
                XCTAssertGreaterThanOrEqual(blue, read * 6 / 10,
                                            "\(choice.identifier) is not outlined in system blue (#0A84FF): \(blue) of \(read) pixels on its edge at \(room) read blue in \(path)",
                                            file: file, line: line)
            } else {
                XCTAssertLessThanOrEqual(blue, read / 50,
                                         "\(choice.identifier) has a blue outline, and the Mac did not report it: \(blue) of \(read) pixels on its edge at \(room) read blue in \(path)",
                                         file: file, line: line)
            }

            // The name: below the picture, inside the choice's own frame. White at 60 % reads
            // about 167 on the sheet's 35, and the outlined choice's, at full strength, more.
            XCTAssertGreaterThanOrEqual(tile.maxY, room.maxY + 16, "\(choice.identifier) has no room for a name under its picture: \(tile)",
                                        file: file, line: line)
            let nameArea = CGRect(x: room.minX, y: room.maxY + 4, width: room.width, height: max(1, tile.maxY - room.maxY - 4))
            let lightest = pixels(of: picture, in: nameArea, screen: screen, turn: found)
                .map { min($0.colour.red, $0.colour.green, $0.colour.blue) }.max() ?? 0
            XCTAssertGreaterThanOrEqual(lightest, 130,
                                        "no name under the picture of \(choice.identifier), or a faint one: the lightest pixel in \(nameArea) reads \(lightest) in \(path)",
                                        file: file, line: line)
        }
    }

    /// Waits up to 10 s for the phone app to report `angle` (within 6 degrees) and fails the test
    /// with what it read instead, naming the simulated hinge as the cause. A failure, not a skip:
    /// a skip would hide a fold the app really missed.
    private func requireAppAngle(_ angle: Double) throws {
        var read = try appAngle()
        let deadline = Date().addingTimeInterval(10)
        while abs(read - angle) > 6, Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            read = try appAngle()
        }
        if abs(read - angle) > 6 {
            attachScreenshot("hinge set to \(Int(angle)), phone read \(Int(read))")
            XCTFail("the simulated hinge never delivered \(Int(angle)) degrees: the phone kept reading \(Int(read))")
            throw CheckStopped()
        }
    }

    /// The angle the phone app itself reports. Simulator builds publish it on an invisible view
    /// (`HingeReader` in Phone/HingeMonitor.swift), so reading it takes no tap.
    private func appAngle() throws -> Double {
        let reading = element("hinge-reading")
        XCTAssertTrue(reading.waitForExistence(timeout: 5), "the app publishes no hinge reading")
        let value = reading.value as? String ?? "none"
        return try XCTUnwrap(Double(value), "the phone reports no hinge angle (\(value))")
    }

    private func chooseLaptopLayout(_ setting: String) {
        openControls()
        app.segmentedControls.firstMatch.buttons[setting].tap()
        app.buttons["Hide"].tap()
    }

    /// Taps Extra keys and waits for its six keys.
    private func openExtraKeys() {
        let extra = element("deck-extra")
        XCTAssertTrue(extra.waitForExistence(timeout: 5), "no deck with Laptop layout on")
        extra.tap()
        XCTAssertTrue(element("extra-volume-up").waitForExistence(timeout: 5), "Extra keys did not show its keys")
    }

    /// Where the deck is on screen with the keys showing, read the way `checkLayoutAFrames`
    /// reads it: from the first and last buttons, 6 pt above the row, down to the trackpad.
    private func deckOnScreen() -> (origin: CGPoint, size: CGSize) {
        let apps = element("deck-apps").frame, more = element("deck-more").frame
        let origin = CGPoint(x: apps.minX, y: apps.minY - DeckLayoutA.topGap)
        return (origin, CGSize(width: more.maxX - apps.minX, height: element("trackpad-pad").frame.maxY - origin.y))
    }

    /// Keeps a picture of the screen with the results. AXe takes it through the fold helper,
    /// because a picture the test takes itself comes out black on the iPhone Duo simulator. The
    /// pictures are a record, not a check: with no helper running there is none.
    ///
    /// One failure is not passed over: AXe failing every time the helper asked it for the
    /// picture. The simulator has then stopped answering AXe, and a test that went on has failed
    /// on its next step with the app unchanged (run 47706241523: "a second tap on Extra keys did
    /// not hide its keys", after two minutes without a picture and reads of the screen that took
    /// up to 20 s). So this go ends there, as a failure of AXe that is run again.
    private func keepScreenshot(_ name: String) throws {
        attachScreenshot(name)
        do {
            print("SIMCHECK screenshot \(try FoldHelper.screenshot(name))")
        } catch let failure as FoldHelper.Failure where failure.description.contains(FoldHelper.Failure.noPicture) {
            throw failure
        } catch {
            print("SIMCHECK no screenshot \(name): \(error)")
        }
    }

    /// Flat open with the fold running across the screen (the app taller than wide), the only
    /// way up the split happens. AXe opens the hinge and turns the phone a quarter at a time;
    /// the orientation is read back from AXe after each turn.
    private func unfoldWithTheFoldAcross() throws {
        try FoldHelper.setHinge("open")
        app.activate()
        var seen = [try FoldHelper.orientation()]
        for _ in 0..<4 {
            let window = app.windows.firstMatch.frame
            if window.height > window.width { break }
            try FoldHelper.rotate("left")
            let now = try FoldHelper.orientation()
            XCTAssertNotEqual(now, seen.last, "AXe turned the phone but reports the same orientation")
            seen.append(now)
            RunLoop.current.run(until: Date().addingTimeInterval(2))
            app.activate()
        }
        print("SIMCHECK orientations while unfolding: \(seen)")
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(window.height, window.width, "the fold does not run across the screen in any orientation (\(seen))")
    }

    private struct CheckStopped: Error {}

    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    // MARK: Launcher

    private var launcherSheet: XCUIElement { element("launcher-sheet") }

    /// The ids of the apps the phone asked the Mac to open, oldest first.
    private var appOpenRequests: [String] {
        mac.messages.compactMap { if case .appOpenRequest(let request) = $0 { return request.id } else { return nil } }
    }

    /// One app in the launcher sheet, as the screen reports it. `reading` is what simulator
    /// builds say its cell shows: "icon" or "no icon" (`AppLauncher.iconReading`).
    private struct ShownApp: Equatable, CustomStringConvertible {
        var identifier: String
        var label: String
        var frame: CGRect
        var reading: String

        var description: String { "\(identifier) (\(reading))" }
    }

    /// The start of the launcher tests that measure no sizes: connected, with Laptop layout
    /// "On", so the deck shows whichever way up the simulator is, and with Apps not "off",
    /// because the stand-in Mac has sent its first picture.
    private func showTheDeckForTheLauncher(file: StaticString = #filePath, line: UInt = #line) {
        connect()
        chooseLaptopLayout("On")
        let apps = element(DeckButton.apps.identifier)
        XCTAssertTrue(apps.waitForExistence(timeout: 5), "no deck with Laptop layout on", file: file, line: line)
        XCTAssertTrue(waitUntil(5) { apps.isEnabled }, "the Apps button is drawn off while the picture shows", file: file, line: line)
    }

    /// Taps the deck's Apps button and waits for the sheet.
    private func openTheLauncher(file: StaticString = #filePath, line: UInt = #line) {
        element(DeckButton.apps.identifier).tap()
        XCTAssertTrue(launcherSheet.waitForExistence(timeout: 5), "the Apps button did not open the launcher sheet", file: file, line: line)
    }

    /// Taps the sheet's Done and waits for the sheet to go.
    private func closeTheLauncher(file: StaticString = #filePath, line: UInt = #line) {
        element("launcher-done").tap()
        XCTAssertTrue(waitUntilGone(launcherSheet, 5), "Done did not close the launcher sheet", file: file, line: line)
    }

    /// A badge on an app's icon in the sheet's Edit mode, as the screen reports it: a minus,
    /// a plus or a tick.
    private struct ShownBadge: Equatable, CustomStringConvertible {
        var identifier: String
        var label: String
        var frame: CGRect
        /// Whether the screen reports it as a button. The tick is none.
        var isButton: Bool

        var description: String { "\(identifier) \"\(label)\"\(isButton ? "" : ", no button")" }
    }

    /// What the identifier of each kind of badge begins with: the minus in My Apps, the plus
    /// and the tick in All Apps. An app's own identifier begins `myapp-` or `allapp-` too, so
    /// the badges are told apart by these before anything is counted as an app.
    private static let badgePrefixes = ["myapp-remove-", "allapp-add-", "allapp-added-"]

    /// Every app and every badge the launcher sheet holds, in both sections, read from one
    /// snapshot of the screen so all are from the same moment; the ones scrolled out of sight
    /// are among them. Nil when the screen could not be read: that is not an empty sheet.
    private func partsOfTheLauncher() -> (apps: [ShownApp], badges: [ShownBadge])? {
        guard let root = try? app.snapshot() else { return nil }
        var apps: [ShownApp] = []
        var badges: [ShownBadge] = []
        var waiting: [XCUIElementSnapshot] = [root]
        while let next = waiting.popLast() {
            if Self.badgePrefixes.contains(where: { next.identifier.hasPrefix($0) }) {
                badges.append(ShownBadge(identifier: next.identifier, label: next.label, frame: next.frame,
                                         isButton: next.elementType == .button))
            } else if next.identifier.hasPrefix("myapp-") || next.identifier.hasPrefix("allapp-") {
                apps.append(ShownApp(identifier: next.identifier, label: next.label, frame: next.frame,
                                     reading: next.value as? String ?? ""))
                // An app's cell holds no other app. Should the screen report a badge as a
                // part of its app's cell, it is still found.
                waiting.append(contentsOf: next.children.filter { part in Self.badgePrefixes.contains { part.identifier.hasPrefix($0) } })
            } else {
                waiting.append(contentsOf: next.children)
            }
        }
        return (apps, badges)
    }

    /// Every app the launcher sheet holds, without the badges of Edit mode.
    private func appsInTheLauncher() -> [ShownApp]? {
        partsOfTheLauncher()?.apps
    }

    /// Every badge the launcher sheet holds: none outside Edit mode.
    private func badgesInTheLauncher() -> [ShownBadge]? {
        partsOfTheLauncher()?.badges
    }

    /// Waits up to 10 s for the launcher sheet to hold exactly `count` badges and returns
    /// them. Fails the test if it never does.
    @discardableResult
    private func waitForBadges(_ count: Int, _ when: String, file: StaticString = #filePath, line: UInt = #line) -> [ShownBadge] {
        var shown: [ShownBadge]?
        let there = waitUntil(10) {
            shown = self.badgesInTheLauncher()
            return shown?.count == count
        }
        let found = shown.map { "\($0.count) badges" } ?? "nothing the test could read"
        XCTAssertTrue(there, "the launcher sheet holds \(found) \(when), not \(count): \(shown?.map(\.identifier).sorted() ?? [])",
                      file: file, line: line)
        return shown ?? []
    }

    /// Taps the sheet's Edit and waits until it reports itself selected, which it does in
    /// Edit mode.
    private func startEditing(file: StaticString = #filePath, line: UInt = #line) {
        let edit = element("launcher-edit")
        XCTAssertTrue(edit.isEnabled, "Edit is drawn off with the list showing", file: file, line: line)
        edit.tap()
        XCTAssertTrue(waitUntil(5) { edit.isSelected }, "a tap on Edit did not start Edit mode: Edit does not report selected", file: file, line: line)
    }

    /// The cells of My Apps as the sheet shows them, left to right, row after row. Empty also
    /// when the screen could not be read.
    private func myAppCellsInTheLauncher() -> [ShownApp] {
        inReadingOrder((appsInTheLauncher() ?? []).filter { $0.identifier.hasPrefix("myapp-") })
    }

    /// The names of My Apps' apps, read from its cells left to right, row after row. Nil when
    /// the screen could not be read.
    private func myAppsInTheLauncher() -> [String]? {
        appsInTheLauncher().map { apps in inReadingOrder(apps.filter { $0.identifier.hasPrefix("myapp-") }).map(\.label) }
    }

    /// Waits up to 10 s for My Apps to hold exactly these apps in this order. Fails the test
    /// if it never does.
    private func waitForMyApps(_ names: [String], _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        var shown: [String]?
        let there = waitUntil(10) {
            shown = self.myAppsInTheLauncher()
            return shown == names
        }
        let found = shown.map { "\($0)" } ?? "nothing the test could read"
        XCTAssertTrue(there, "My Apps reads \(found) \(when), not \(names)", file: file, line: line)
    }

    /// The middle of a part of the screen.
    private func centre(_ frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.midY)
    }

    /// A point of the screen, to touch. It is built from the Mac picture's element and not
    /// from the application: on the iPhone Duo simulator the runner sends a touch built from
    /// the application element to another display than the one the app's window is on, and
    /// it reaches nothing (GitHub run 47801524075: the five such touches were sent to
    /// display 0, the 36 built from an element in the window to display 3).
    private func screenPoint(_ point: CGPoint) -> XCUICoordinate {
        let picture = element("stream")
        let corner = picture.frame.origin
        return picture.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: point.x - corner.x, dy: point.y - corner.y))
    }

    /// One finger pressed on the screen at `from` for half a second, or for `press` seconds,
    /// dragged slowly to `to` and held there for half a second before it lifts. Both are
    /// points of the screen. The press before the move is what the launcher's design names
    /// for picking an app up; an app is picked up without it too. The hold at the end keeps
    /// a list that the drag scrolled from running on.
    private func drag(from: CGPoint, to: CGPoint, pressFor press: TimeInterval = 0.5) {
        screenPoint(from).press(forDuration: press, thenDragTo: screenPoint(to), withVelocity: .slow, thenHoldForDuration: 0.5)
    }

    /// Pushes the launcher sheet's list back down until All Apps' title is at `rest`, where
    /// it is with the list at its top: a slow drag down that begins 20 pt into All Apps'
    /// first app, clear of its badge, as far as the title is away and 30 pt more, since the
    /// list only starts to move after a few points; at its top the list goes no further. Up
    /// to three drags, the drag's end being kept on the screen. Fails the test if the title
    /// is not back.
    private func scrollTheLauncherBack(to rest: CGRect, file: StaticString = #filePath, line: UInt = #line) {
        let title = element("launcher-all-apps")
        for _ in 0..<3 {
            let away = rest.minY - title.frame.minY
            if away <= 1 { break }
            let first = element("allapp-App Store").frame
            let from = CGPoint(x: first.midX + 16, y: first.minY + 20)
            XCTAssertGreaterThan(from.y, element("launcher-search").frame.maxY + 12,
                                 "All Apps' first app is scrolled out of the list's room: no drag can begin on it", file: file, line: line)
            let lowest = app.windows.firstMatch.frame.maxY - 8
            drag(from: from, to: CGPoint(x: from.x, y: min(from.y + away + 30, lowest)), pressFor: 0.1)
            _ = waitUntil(3) { abs(title.frame.minY - rest.minY) <= 1 }
        }
        XCTAssertTrue(waitUntil(5) { abs(title.frame.minY - rest.minY) <= 1 },
                      "the list did not scroll back to its top: All Apps' title is at \(title.frame.minY), not \(rest.minY)", file: file, line: line)
    }

    /// Makes sure the launcher sheet shows the whole of one of its parts, an app, a badge or
    /// a tick, and returns where it then is on the screen. A part below the sheet's bottom
    /// edge is brought up as `tapApp` does it: the list is pushed up, slowly and with the
    /// finger held at the end so it does not run on, just far enough.
    @discardableResult
    private func showInTheLauncher(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        let part = element(identifier)
        XCTAssertTrue(part.waitForExistence(timeout: 5), "no \(identifier) in the launcher sheet", file: file, line: line)
        let sheet = launcherSheet.frame, place = part.frame
        if place.maxY > sheet.maxY - 4 {
            let from = screenPoint(CGPoint(x: sheet.midX, y: sheet.maxY - 12))
            // 24 pt more than the part is hidden by: the list only starts to move after a few points.
            from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -(place.maxY - sheet.maxY + 24))),
                       withVelocity: .slow, thenHoldForDuration: 0.3)
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        }
        let shown = part.frame
        XCTAssertLessThanOrEqual(shown.maxY, launcherSheet.frame.maxY, "\(identifier) is still below the launcher sheet's bottom edge", file: file, line: line)
        return shown
    }

    /// Waits up to 10 s for the launcher sheet to hold exactly `count` apps, both sections
    /// together, and returns them. Fails the test if it never does.
    @discardableResult
    private func waitForApps(_ count: Int, _ when: String, file: StaticString = #filePath, line: UInt = #line) -> [ShownApp] {
        var shown: [ShownApp]?
        let there = waitUntil(10) {
            shown = self.appsInTheLauncher()
            return shown?.count == count
        }
        let found = shown.map { "\($0.count) apps" } ?? "nothing the test could read"
        XCTAssertTrue(there, "the launcher sheet holds \(found) \(when), not \(count): \(shown?.map(\.identifier).sorted() ?? [])",
                      file: file, line: line)
        return shown ?? []
    }

    /// Apps in the order they are read on screen: row after row, left to right in each row.
    private func inReadingOrder(_ apps: [ShownApp]) -> [ShownApp] {
        apps.sorted {
            abs($0.frame.minY - $1.frame.minY) > 1 ? $0.frame.minY < $1.frame.minY : $0.frame.minX < $1.frame.minX
        }
    }

    /// One tap on an app in the launcher sheet. On a simulator lying on its side the sheet is
    /// short and the app may be below its bottom edge: then the list is first pushed up, slowly
    /// and with the finger held at the end so it does not run on, just far enough to show it.
    private func tapApp(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let cell = element(identifier)
        XCTAssertTrue(cell.waitForExistence(timeout: 5), "no \(identifier) in the launcher sheet", file: file, line: line)
        let sheet = launcherSheet.frame, place = cell.frame
        if place.maxY > sheet.maxY {
            let from = screenPoint(CGPoint(x: sheet.midX, y: sheet.maxY - 12))
            // 20 pt more than the app is hidden by: the list only starts to move after a few points.
            from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -(place.maxY - sheet.maxY + 20))),
                       withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        cell.tap()
    }

    /// Lets time pass until `time`.
    private func wait(until time: Date) {
        while Date() < time {
            RunLoop.current.run(until: min(time, Date().addingTimeInterval(0.2)))
        }
    }

    // MARK: More menu

    /// The More panel: there while it is open, over the deck or floating over the picture.
    private var morePanel: XCUIElement { element(MoreMenu.Identifier.panel) }
    /// The status bubble: there while a Copy or Paste message shows. Its label is the message.
    private var moreStatus: XCUIElement { element(MoreMenu.Identifier.status) }
    private var typeBox: XCUIElement { element(MoreMenu.Identifier.typeBox) }
    /// The Type box's text field.
    private var typeField: XCUIElement { element(MoreMenu.Identifier.typeField) }

    /// One item's tile in the More panel.
    private func moreTile(_ item: MoreItem) -> XCUIElement { element(item.identifier) }

    /// "More" in the panel's header. The deck's More button and the floating … carry the
    /// same label, so it is looked for inside the panel.
    private var morePanelTitle: XCUIElement {
        morePanel.descendants(matching: .any).matching(NSPredicate(format: "label == %@", MoreMenu.title)).firstMatch
    }

    /// "Type for the Mac" in the Type box's header. The field carries the same label for
    /// VoiceOver, so the field is left out.
    private var typeBoxTitle: XCUIElement {
        typeBox.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND identifier != %@", MoreMenu.typeTitle, MoreMenu.Identifier.typeField)).firstMatch
    }

    /// Whether the Type box shows a line that reads `line`, as under its field.
    private func typeBoxSays(_ line: String) -> Bool {
        typeBox.descendants(matching: .any).matching(NSPredicate(format: "label == %@", line)).firstMatch.exists
    }

    /// Opens the More panel, with the deck's More button while the deck shows and with the
    /// floating … otherwise, and lets its 0.25 s rise finish.
    private func openTheMorePanel(file: StaticString = #filePath, line: UInt = #line) {
        if deckMore.exists {
            deckMore.tap()
        } else {
            XCTAssertTrue(showControls.waitForExistence(timeout: 5), "neither the deck's More button nor the floating … shows", file: file, line: line)
            showControls.tap()
        }
        XCTAssertTrue(morePanel.waitForExistence(timeout: 5), "the More panel did not open", file: file, line: line)
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
    }

    /// The More panel's tiles as they lie on the screen, by identifier: the rows from the
    /// top, each from the left. Two tiles are in one row when their tops are within 1 pt.
    private func moreTileRows() -> [[String]] {
        let shown = MoreItem.allCases.map { (identifier: $0.identifier, frame: moreTile($0).frame) }
            .sorted { $0.frame.minY < $1.frame.minY }
        var rows: [[(identifier: String, frame: CGRect)]] = []
        for tile in shown {
            if let last = rows.last?.last, abs(last.frame.minY - tile.frame.minY) <= 1 {
                rows[rows.count - 1].append(tile)
            } else {
                rows.append([tile])
            }
        }
        return rows.map { row in row.sorted { $0.frame.minX < $1.frame.minX }.map(\.identifier) }
    }

    /// Opens the More panel and taps Copy. Returns which of this test's Copy requests that
    /// was, 0 for the first, once the stand-in Mac has it: its place in `copyRequestTimes`
    /// and, when the stand-in answers every request, in `copyReplyTimes`.
    private func tapCopy(file: StaticString = #filePath, line: UInt = #line) -> Int {
        let before = mac.copyRequestTimes.count
        openTheMorePanel(file: file, line: line)
        moreTile(.copy).tap()
        XCTAssertTrue(waitUntil(5) { self.mac.copyRequestTimes.count > before },
                      "a tap on Copy sent the Mac no Copy request; it got \(mac.messages)", file: file, line: line)
        XCTAssertEqual(mac.copyRequestTimes.count, before + 1, "one tap on Copy sent more than one Copy request", file: file, line: line)
        return before
    }

    /// Whether the status bubble shows and reads exactly `text`. One question to the app, so
    /// a bubble that goes between two looks fails nothing.
    private func statusReads(_ text: String) -> Bool {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label == %@", MoreMenu.Identifier.status, text)).firstMatch.exists
    }

    /// What the status bubble reads now, for a failure's message.
    private var statusNow: String {
        let bubble = moreStatus
        return bubble.exists ? "\"\(bubble.label)\"" : "nothing (no bubble)"
    }

    /// The simulator's clipboard holds `text`. The helper reads it with `xcrun simctl
    /// pbpaste`, which runs on the Mac and raises no "Allow Paste" question on the phone. A
    /// line break after the text is passed over: whether simctl ends what it prints with one
    /// of its own has not been seen.
    private func assertClipboard(_ text: String, _ when: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let found = try FoldHelper.clipboard()
        XCTAssertTrue(found == text || found == text + "\n",
                      "\(when): the simulator's clipboard holds \(found.debugDescription), not \(text.debugDescription)", file: file, line: line)
    }

    /// Answers iOS's "Allow Paste" question, if it shows within `seconds`, with "Allow
    /// Paste" or with "Don't Allow Paste", and returns whether it showed. It stops looking,
    /// and returns false, as soon as `over` says the paste is over without a question.
    ///
    /// The question is the system's, not the app's, and while it shows the app stands still
    /// inside its read of the clipboard: so this looks only at the system's own screen
    /// (SpringBoard) and never at the app. The two buttons are told apart by how their names
    /// begin, since iOS writes "Don’t" with a curly apostrophe.
    private func answerThePasteQuestion(allow: Bool, within seconds: TimeInterval, unless over: () -> Bool) -> Bool {
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let wanted = allow ? NSPredicate(format: "label BEGINSWITH[c] 'Allow'")
                           : NSPredicate(format: "label BEGINSWITH[c] 'Don' AND label CONTAINS[c] 'Allow'")
        let button = system.buttons.matching(wanted).firstMatch
        let deadline = Date().addingTimeInterval(seconds)
        repeat {
            if over() { return false }
            if button.exists {
                button.tap()
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        } while Date() < deadline
        return false
    }

    /// Folds the phone shut and turns it until the cover screen is taller than wide, the way
    /// up its 466 pt are its width. AXe folds and turns; the test waits for the phone app to
    /// tell the Mac the cover screen's size first, which is how it knows the app has moved
    /// there.
    private func foldShutWithTheCoverScreenUpright() throws {
        // Nil when the test has cleared the stand-in Mac's record since the last size.
        let inner = mac.screens.last
        try FoldHelper.setHinge("closed")
        XCTAssertTrue(waitUntil(15) { self.mac.screens.last != inner }, "folding shut did not tell the Mac a new size")
        app.activate()
        var seen = [try FoldHelper.orientation()]
        for _ in 0..<4 {
            let window = app.windows.firstMatch.frame
            if window.height > window.width { break }
            try FoldHelper.rotate("left")
            seen.append(try FoldHelper.orientation())
            RunLoop.current.run(until: Date().addingTimeInterval(2))
            app.activate()
        }
        print("SIMCHECK orientations while turning the cover screen upright: \(seen)")
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(window.height, window.width, "the cover screen is not taller than wide in any orientation (\(seen))")
    }

    // MARK: Dictation

    /// The deck's Microphone button.
    private var microphone: XCUIElement { element(DeckButton.microphone.identifier) }
    /// The bubble over the picture that shows the words heard: there while the app listens.
    private var dictationBubble: XCUIElement { element(Dictation.Identifier.bubble) }
    /// The message that a permission is off, in the bubble's place.
    private var dictationMessage: XCUIElement { element(Dictation.Identifier.message) }

    /// The language of the app's last listening session and where it was recognised, as the
    /// app publishes it on an invisible view in the dictation tests ("en-US, on phone"); empty
    /// until it has listened once.
    private var dictationReading: String {
        element(Dictation.Identifier.reading).value as? String ?? ""
    }

    /// The texts the phone asked the Mac to type (message code 25), oldest first.
    private var dictatedTexts: [String] {
        mac.messages.compactMap { if case .dictatedText(let dictated) = $0 { return dictated.text } else { return nil } }
    }

    /// The Mac received exactly these texts, letter for letter: two texts that only read the
    /// same, such as "é" written as one letter and as "e" with an accent after it, differ.
    private func assertDictated(_ expected: [String], _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        let sent = dictatedTexts
        XCTAssertEqual(sent.map { Array($0.utf8) }, expected.map { Array($0.utf8) },
                       "\(when): the Mac received \(sent), not \(expected)", file: file, line: line)
    }

    /// The start of the dictation tests that tap the deck's More button, for layout B or C or
    /// for the controls: the phone open flat with the fold across, as `testTheMorePanel` and
    /// the tests that measure layouts B and C start. The check begins on the phone's cover
    /// screen, and there More took no tap in GitHub run 47821250610: the deck was 366 pt
    /// wide and its ten buttons take 420 pt, so More lay outside the deck (it reported 396
    /// to 436 pt across, the deck's row 16 to 382). The phone stays open for the tests that
    /// follow. AXe opens it, so the helper must be running.
    private func unfoldToReachMore() throws {
        try FoldHelper.ask("ping")
        try unfoldWithTheFoldAcross()
    }

    /// The start of the dictation tests in layout A: connected, with Laptop layout "On", and
    /// with Microphone not "off", because the stand-in Mac has sent its first picture.
    private func showTheDeckForDictation(file: StaticString = #filePath, line: UInt = #line) {
        connect()
        chooseLaptopLayout("On")
        let microphone = microphone
        XCTAssertTrue(microphone.waitForExistence(timeout: 5), "no deck with Laptop layout on", file: file, line: line)
        XCTAssertTrue(waitUntil(5) { microphone.isEnabled }, "the Microphone button is drawn off while the picture shows", file: file, line: line)
    }

    /// The dictation history's sheet: there while the history is open.
    private var historySheet: XCUIElement { element(DictationHistory.Identifier.sheet) }

    /// The texts of the history's entries as the open sheet lists them, first to last: the
    /// labels of `dictation-history-entry-0`, `-1` and so on, up to the first that is not there.
    private var historyEntries: [String] {
        var texts: [String] = []
        while texts.count <= DictationHistory.limit {
            let entry = element(DictationHistory.Identifier.entry(texts.count))
            guard entry.exists else { break }
            texts.append(entry.label)
        }
        return texts
    }

    /// Holds Microphone for a second, twice the hold time, and waits for the history's sheet.
    private func openTheHistory(_ when: String, file: StaticString = #filePath, line: UInt = #line) {
        microphone.press(forDuration: 1)
        XCTAssertTrue(historySheet.waitForExistence(timeout: 5), "holding Microphone for 1 s did not open the dictation history \(when)",
                      file: file, line: line)
    }

    /// Taps the history's Done and waits for the sheet to go.
    private func closeTheHistory(file: StaticString = #filePath, line: UInt = #line) {
        element(DictationHistory.Identifier.done).tap()
        XCTAssertTrue(waitUntilGone(historySheet, 5), "Done did not close the dictation history", file: file, line: line)
    }

    /// One listening session of a history test's script: a tap on Microphone, the stand-in
    /// Mac receiving `note`, and listening stopping by itself 3 s after it, which is when the
    /// session's text joins the history.
    private func dictate(_ note: String, file: StaticString = #filePath, line: UInt = #line) {
        let microphone = microphone
        let before = dictatedTexts.count
        microphone.tap()
        XCTAssertTrue(waitUntil(20) { self.dictatedTexts.count > before }, "the Mac did not receive \"\(note)\"; it got \(dictatedTexts)",
                      file: file, line: line)
        XCTAssertEqual(dictatedTexts.last, note, "the session's note", file: file, line: line)
        XCTAssertTrue(waitUntil(15) { !microphone.isSelected }, "listening did not stop after \"\(note)\"", file: file, line: line)
    }

    // MARK: Zoom

    /// How far inside the picture's top-left corner a "corner tap" lands, in points each way.
    /// A touch on the very edge can miss the view.
    private static let cornerInset: CGFloat = 2

    /// Opens the Zoom pair, unless it is open.
    private func openTheZoomPair(file: StaticString = #filePath, line: UInt = #line) {
        let zoomIn = element(ZoomButton.zoomIn.identifier)
        if zoomIn.exists { return }
        element("deck-zoom").tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 5), "Zoom did not open its pair", file: file, line: line)
    }

    /// One tap in the middle of zoom out or zoom in. The pair is opened first when a touch
    /// somewhere else has closed it.
    private func tapZoom(_ button: ZoomButton, file: StaticString = #filePath, line: UInt = #line) {
        openTheZoomPair(file: file, line: line)
        element(button.identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Steps the picture in from 1x with `count` taps on zoom in. Returns the zoom the app
    /// should then have, worked out by the same `PictureZoom` the app uses.
    private func stepIn(_ count: Int, file: StaticString = #filePath, line: UInt = #line) -> PictureZoom {
        var picture = PictureZoom()
        for _ in 0..<count {
            tapZoom(.zoomIn, file: file, line: line)
            picture.step(.zoomIn)
        }
        return picture
    }

    /// Checks that each half of the Zoom pair reads "off" exactly when `picture` says it is:
    /// zoom out at 1x, zoom in at 4x. Opens the pair when it is closed.
    private func checkTheZoomButtons(at picture: PictureZoom, _ when: String,
                                     file: StaticString = #filePath, line: UInt = #line) {
        openTheZoomPair(file: file, line: line)
        for button in ZoomButton.allCases {
            let found = element(button.identifier), off = picture.isOff(button)
            XCTAssertTrue(waitUntil(5) { found.isEnabled == !off },
                          "\(button.label) is \(off ? "not drawn off" : "drawn off") \(when)", file: file, line: line)
        }
    }

    /// Taps the picture 2 pt inside its top-left corner and checks where the Mac got the
    /// click: at the point of the picture under the finger for `picture`, which is worked out
    /// by `PictureZoom.picturePoint` and must itself be within 0.01 of `share`, the story's
    /// number for that level, both across and down. The stand-in Mac sends no picture, so the
    /// picture fills the stream view. Messages the Mac got before the tap are left alone.
    private func checkACornerTap(lands share: CGFloat, at picture: PictureZoom, _ when: String,
                                 file: StaticString = #filePath, line: UInt = #line) {
        let stream = element("stream")
        XCTAssertTrue(stream.waitForExistence(timeout: 5), "no picture to tap \(when)", file: file, line: line)
        let view = CGRect(origin: .zero, size: stream.frame.size)
        let finger = CGPoint(x: Self.cornerInset, y: Self.cornerInset)
        let expected = picture.picturePoint(under: finger, view: view, picture: view)
        XCTAssertEqual(expected.x, share, accuracy: 0.01, "the corner tap's own place across, \(when)", file: file, line: line)
        XCTAssertEqual(expected.y, share, accuracy: 0.01, "the corner tap's own place down, \(when)", file: file, line: line)

        let before = pointers.count
        stream.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: finger.x, dy: finger.y)).tap()
        XCTAssertTrue(waitUntil(5) { self.pointers.dropFirst(before).contains { $0.phase == .up } },
                      "the Mac did not get the tap in the picture's corner \(when); it got \(mac.messages)", file: file, line: line)
        let events = pointers.dropFirst(before)
        let presses = events.filter { $0.phase == .down }, releases = events.filter { $0.phase == .up }
        XCTAssertEqual(presses.count, 1, "the corner tap \(when) arrived as \(events.map(\.phase))", file: file, line: line)
        XCTAssertEqual(releases.count, 1, "the corner tap \(when) arrived as \(events.map(\.phase))", file: file, line: line)
        for event in presses + releases {
            XCTAssertEqual(event.button, .left, "the corner tap \(when) arrived as a \(event.button) click", file: file, line: line)
            XCTAssertTrue(near(event, Float(expected.x), Float(expected.y), within: 0.015),
                          "\(when) the corner tap arrived at \(event.x), \(event.y) of the picture, not at \(expected.x), \(expected.y)",
                          file: file, line: line)
        }
    }

    /// The line the picture publishes now, read without failing the test: nil while there is
    /// no picture or its value is no reading.
    private func zoomReadingNow() -> ZoomReading? {
        let stream = element("stream")
        guard stream.exists else { return nil }
        return ZoomReading(line: stream.value as? String ?? "")
    }

    /// The phone app's own account of the zoom: the last pointer position the Mac reported and
    /// the part of the picture that shows. Simulator builds publish it as the picture's
    /// accessibility value (`StreamUIView` in Phone/StreamView.swift), so reading it takes no
    /// tap. Fails when the picture publishes none.
    private func zoomReading(file: StaticString = #filePath, line: UInt = #line) throws -> ZoomReading {
        let stream = element("stream")
        XCTAssertTrue(stream.waitForExistence(timeout: 5), "no picture to read the zoom from", file: file, line: line)
        let text = stream.value as? String ?? ""
        return try XCTUnwrap(ZoomReading(line: text), "the picture publishes no zoom reading the test can read: \(text.prefix(200))",
                             file: file, line: line)
    }

    /// Checks that a reading's view is the one `picture` shows, within 0.0001, and lies
    /// inside the picture.
    private func checkTheView(_ reading: ZoomReading, is picture: PictureZoom, _ when: String,
                              file: StaticString = #filePath, line: UInt = #line) {
        let found = reading.view, expected = picture.visible
        let apart = max(abs(found.minX - expected.minX), abs(found.minY - expected.minY),
                        abs(found.maxX - expected.maxX), abs(found.maxY - expected.maxY))
        XCTAssertLessThanOrEqual(apart, 0.0001, "\(when) the app shows \(reading.line), not the part \(ZoomReading(pointer: nil, view: expected).line)",
                                 file: file, line: line)
        XCTAssertTrue(found.minX >= -0.00001 && found.minY >= -0.00001 && found.maxX <= 1.00001 && found.maxY <= 1.00001,
                      "\(when) the part that shows reaches outside the picture: \(reading.line)", file: file, line: line)
    }

    /// Checks that a reading's pointer is `position`, within 0.001, and, when that is in the
    /// picture, that it is inside the reading's view, edges included.
    private func checkThePointer(of reading: ZoomReading, isAt position: PointerPosition, _ when: String,
                                 file: StaticString = #filePath, line: UInt = #line) {
        guard let found = reading.pointer else {
            return XCTFail("\(when) the app reports no pointer position: \(reading.line)", file: file, line: line)
        }
        XCTAssertEqual(found.x, position.x, accuracy: 0.001, "\(when) the pointer's place across: \(reading.line)", file: file, line: line)
        XCTAssertEqual(found.y, position.y, accuracy: 0.001, "\(when) the pointer's place down: \(reading.line)", file: file, line: line)
        guard let place = position.place else { return }
        let view = reading.view.insetBy(dx: -0.0001, dy: -0.0001)
        XCTAssertTrue(place.x >= view.minX && place.x <= view.maxX && place.y >= view.minY && place.y <= view.maxY,
                      "\(when) the pointer at \(position.x), \(position.y) is outside the part that shows: \(reading.line)",
                      file: file, line: line)
    }

    /// Waits up to 5 s for the app to show the part of the picture `picture` shows, as after a
    /// tap on zoom out or zoom in, then checks it. Returns the reading.
    private func waitForTheView(of picture: PictureZoom, _ when: String,
                                file: StaticString = #filePath, line: UInt = #line) throws -> ZoomReading {
        let expected = picture.visible
        _ = waitUntil(5) {
            guard let view = self.zoomReadingNow()?.view else { return false }
            return max(abs(view.minX - expected.minX), abs(view.minY - expected.minY),
                       abs(view.maxX - expected.maxX), abs(view.maxY - expected.maxY)) <= 0.0001
        }
        let reading = try zoomReading(file: file, line: line)
        checkTheView(reading, is: picture, when, file: file, line: line)
        return reading
    }

    /// The stand-in Mac reports its pointer at a place in the picture, as the Mac app does
    /// (message code 19). The app must report that position, within 0.001, within a second.
    /// `picture`, the test's own copy of the zoom, follows the same position by the same
    /// `PictureZoom.follow` the app uses, and the part the app shows must then be that copy's:
    /// moved when the pointer was outside it, and still otherwise. A pointer that is in the
    /// picture must be inside the part that shows.
    private func reportPointer(_ x: Float, _ y: Float, following picture: inout PictureZoom, _ when: String,
                               file: StaticString = #filePath, line: UInt = #line) throws {
        let position = PointerPosition(x: x, y: y)
        let said = "\(when), with the Mac's pointer reported at \(x), \(y),"
        mac.send(.pointerPosition(position))
        picture.follow(position)
        let reported = waitUntil(1) {
            guard let found = self.zoomReadingNow()?.pointer else { return false }
            return abs(found.x - x) <= 0.001 && abs(found.y - y) <= 0.001
        }
        let reading = try zoomReading(file: file, line: line)
        XCTAssertTrue(reported, "\(said) the app did not report that position within a second: \(reading.line)", file: file, line: line)
        checkThePointer(of: reading, isAt: position, said, file: file, line: line)
        checkTheView(reading, is: picture, said, file: file, line: line)
    }

    // MARK: Sound

    /// Lets time pass until the clock that the test, the stand-in Mac and the phone app share
    /// (`SoundClock`) reads `time`.
    private func waitForClock(_ time: Double) {
        while SoundClock.now < time {
            RunLoop.current.run(until: Date().addingTimeInterval(min(0.2, max(0.01, time - SoundClock.now))))
        }
    }

    /// What the phone app's player handed to the output, as the app publishes it
    /// (`SoundReading`), once it has measured up to `time`. Fails with a plain message when the
    /// app publishes nothing, when its clock is not the test's, and when its player handed the
    /// output nothing up to that time.
    private func soundReading(through time: Double, file: StaticString = #filePath, line: UInt = #line) throws -> SoundReading {
        let view = element("sound-reading")
        XCTAssertTrue(view.waitForExistence(timeout: 10), "the app shows no sound reading", file: file, line: line)
        var text = ""
        var latest: SoundReading?
        let measured = waitUntil(10) {
            text = view.value as? String ?? ""
            latest = SoundReading(line: text)
            guard let latest else { return false }
            return Double(latest.firstWindow + latest.tone.count) * ToneProbe.window >= time
        }
        let attachment = XCTAttachment(string: text)
        attachment.name = "sound reading"
        attachment.lifetime = .keepAlways
        add(attachment)
        let reading = try XCTUnwrap(latest, "the app's sound reading is not a line the test can read: \(text.prefix(300))",
                                    file: file, line: line)
        let apart = abs(reading.now - SoundClock.now)
        XCTAssertLessThanOrEqual(apart, 2, "the app's clock and the test's are \(apart) s apart, so the test cannot tell when the app played what",
                                 file: file, line: line)
        let until = Double(reading.firstWindow + reading.tone.count) * ToneProbe.window
        XCTAssertTrue(measured, "the app's player handed the output no sound up to \(time): it measured \(reading.tone.count) tenths of a second, "
                      + "up to \(until). Its output's delay reads \(Int((reading.outputDelay * 1000).rounded())) ms; the player did not start, or it stopped.",
                      file: file, line: line)
        return reading
    }

    /// The marks of each second from `start`, for a failure message: one group of ten
    /// characters a second, 1 for a tenth with the tone, 0 without, - not measured.
    private func seconds(_ reading: SoundReading, from start: Double, count: Int) -> String {
        (0..<count).map { second in
            String(reading.marks(from: start + Double(second), to: start + Double(second) + 1).map(\.rawValue))
        }.joined(separator: " ")
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func near(_ event: PointerEvent, _ x: Float, _ y: Float, within tolerance: Float = 0.03) -> Bool {
        abs(event.x - x) <= tolerance && abs(event.y - y) <= tolerance
    }

    private func waitUntil(_ seconds: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while !condition(), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return condition()
    }

    private func waitUntilGone(_ element: XCUIElement, _ seconds: TimeInterval) -> Bool {
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        return XCTWaiter.wait(for: [gone], timeout: seconds) == .completed
    }
}

/// A picture AXe saved on the Mac, read into plain sRGB pixels so a colour can be compared with
/// the design's. The simulator shares the Mac's files, so the test reads the file where AXe
/// wrote it.
private struct Picture {
    let width: Int
    let height: Int
    /// Red, green, blue, alpha for each pixel, rows from the top.
    private let pixels: [UInt8]

    init(path: String) throws {
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil), image.width > 0, image.height > 0 else {
            throw FoldHelper.Failure(description: "the test could not read the picture AXe saved at \(path)")
        }
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: width * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else {
            throw FoldHelper.Failure(description: "the test could not draw the picture AXe saved at \(path)")
        }
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    /// The colour at a place given as a share of the picture's width and height, from its top
    /// left corner; nil outside the picture.
    func colour(atShare point: CGPoint) -> (red: Int, green: Int, blue: Int)? {
        guard point.x >= 0, point.x < 1, point.y >= 0, point.y < 1 else { return nil }
        let index = (Int(point.y * CGFloat(height)) * width + Int(point.x * CGFloat(width))) * 4
        return (Int(pixels[index]), Int(pixels[index + 1]), Int(pixels[index + 2]))
    }
}
