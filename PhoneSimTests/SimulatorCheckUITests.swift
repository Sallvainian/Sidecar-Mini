import Network
import SidecarKit
import XCTest

/// The phone app's side of the hands-on checklist, run in the iPhone Duo simulator against a
/// stand-in Mac (`StandInMac`). GitHub runs it on every change; see `.github/workflows/tests.yml`.
///
/// What it can't check: anything on the Mac (the display appearing, clicks landing, the
/// picture), the USB cable, and the real hinge sensor. Those stay on the real devices
/// (`DeviceCheck/run.py` and `device-checklist.md`).
final class SimulatorCheckUITests: XCTestCase {
    private let app = XCUIApplication()
    private var mac: StandInMac!

    private var showControls: XCUIElement { app.buttons["Show controls"] }
    private var macList: XCUIElement { app.staticTexts["Macs on this Wi-Fi"] }

    override func setUpWithError() throws {
        #if !targetEnvironment(simulator)
        // The app only takes the stand-in Mac's key in the simulator, and on a real phone that key
        // would sync through iCloud Keychain to the real Mac.
        throw XCTSkip("Simulator only")
        #endif
        continueAfterFailure = false
        mac = StandInMac()
        try mac.start()
        app.launchEnvironment = mac.launchEnvironment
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
        showControls.tap()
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

        XCTAssertTrue(showControls.waitForExistence(timeout: 3), "the session ended")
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
        XCTAssertTrue(showControls.waitForExistence(timeout: 10), "the session did not survive")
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
    /// right key codes, and the trackpad moves its cursor.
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

        element("key-Trackpad").tap()
        let pad = element("trackpad-pad")
        XCTAssertTrue(pad.waitForExistence(timeout: 5), "the Trackpad key did not show the trackpad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitUntil(5) { self.trackpadMoves > 40 }, "the cursor moved \(trackpadMoves) points right")
        app.buttons["Keyboard"].tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard button did not bring the keys back")
    }

    // MARK: - Fold

    /// Checklist steps 5 and 6, the phone's half. Unfolded with the fold across the screen and
    /// Laptop layout on Auto, the screen splits into picture and keyboard between 50 and 140
    /// degrees and not outside. Folding most of the way moves to the outer screen and tells the
    /// Mac its size.
    ///
    /// Angles stay clear of the edges: in the simulator the phone reads a few degrees above the
    /// angle set, and below about 65 degrees it moves to the outer screen anyway. Folding fully
    /// shut takes the app off screen altogether (seen on GitHub's simulator, 2026-12-05), so the
    /// outer screen is reached at 40 degrees.
    func testFoldingSplitsTheScreenAndReportsEachSize() throws {
        try XCTSkipUnless(SimulatorHinge.isAvailable, "this simulator can't be folded from a test")
        unfoldWithTheFoldAcross()
        connect()
        let keyboard = element("key-h")

        // Each step first waits for the phone itself to report the angle, then checks the layout,
        // so a failure says which went wrong: the simulated hinge (private Apple interfaces) or
        // the app. On GitHub the layout check failed twice without saying (split at 150 in run
        // 47494352732, no split at 90 in run 47496936978) and passed in four other runs.
        for angle in [150.0, 180.0] {
            SimulatorHinge.sweep(from: 180, to: angle, seconds: 0.5)
            try requireAppAngle(angle)
            if !waitUntilGone(keyboard, 10) {
                attachScreenshot("split at \(Int(angle)) degrees")
                XCTFail("split at \(Int(angle)) degrees, with the phone reading \(try appAngle()) degrees")
            }
        }
        let fullHeight = try XCTUnwrap(mac.screens.last).heightPixels

        for angle in [120.0, 90.0] {
            SimulatorHinge.sweep(from: 180, to: angle, seconds: 0.5)
            try requireAppAngle(angle)
            if !keyboard.waitForExistence(timeout: 10) {
                attachScreenshot("no split at \(Int(angle)) degrees")
                XCTFail("no split at \(Int(angle)) degrees, with the phone reading \(try appAngle()) degrees")
                continue
            }
            let screen = try XCTUnwrap(mac.screens.last)
            XCTAssertLessThan(abs(Double(screen.heightPixels) - Double(fullHeight) / 2), Double(fullHeight) * 0.1,
                              "with the split the Mac was told \(screen.widthPixels)x\(screen.heightPixels), full is \(fullHeight) high")
            SimulatorHinge.sweep(from: angle, to: 180, seconds: 0.5)
            try requireAppAngle(180)
            XCTAssertTrue(waitUntilGone(keyboard, 10), "still split after opening flat")
        }

        let inner = try XCTUnwrap(mac.screens.last)
        SimulatorHinge.sweep(from: 180, to: 40, seconds: 1.5)
        XCTAssertTrue(waitUntil(10) { self.mac.screens.last != inner },
                      "folding to 40 degrees did not tell the Mac a new size")
        let outer = try XCTUnwrap(mac.screens.last)
        XCTAssertLessThan(outer.widthPixels * outer.heightPixels, inner.widthPixels * inner.heightPixels,
                          "the outer screen should be smaller than the inner one")
        SimulatorHinge.sweep(from: 40, to: 180, seconds: 1.5)
        XCTAssertTrue(waitUntil(10) { self.mac.screens.last?.widthPixels == inner.widthPixels },
                      "opening again did not report the inner screen's size")
    }

    // MARK: - Helpers

    private var pointers: [PointerEvent] {
        mac.messages.compactMap { if case .pointer(let p) = $0 { return p } else { return nil } }
    }

    private var keyDowns: [KeyEvent] {
        mac.messages.compactMap { if case .key(let k) = $0, k.isDown, !k.isRepeat { return k } else { return nil } }
    }

    private var trackpadMoves: Float {
        mac.messages.reduce(0) { total, message in
            if case .relativePointer(let move) = message, move.kind == .move { return total + move.dx }
            return total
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
        XCTAssertTrue(showControls.waitForExistence(timeout: 20), "no session after tapping \(mac.name)")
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

    /// The angle the phone app itself reports, from the line under its Laptop layout setting.
    private func appAngle() throws -> Double {
        showControls.tap()
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Laptop layout · hinge'")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 5), "no hinge reading in the controls")
        let label = line.label
        app.buttons["Hide"].tap()
        let digits = label.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }
        return try XCTUnwrap(digits.last.flatMap(Double.init), "no angle in \"\(label)\"")
    }

    private func chooseLaptopLayout(_ setting: String) {
        showControls.tap()
        app.segmentedControls.firstMatch.buttons[setting].tap()
        app.buttons["Hide"].tap()
    }

    /// Flat open with the fold running across the screen, the only way up the split happens.
    private func unfoldWithTheFoldAcross() {
        SimulatorHinge.sweep(from: 0, to: 180, seconds: 1.5)
        SimulatorHinge.orient("landscape-left")
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        app.activate()
    }

    private struct CheckStopped: Error {}

    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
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
