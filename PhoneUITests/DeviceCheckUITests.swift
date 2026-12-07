import XCTest

/// Drives the phone app in the iPhone Duo simulator, connected to the real Mac app on the same
/// Mac, while `DeviceCheck/run.py` watches the Mac's side. `run.py` hands the phone app the
/// Mac app's key when it starts it, and starts `PhoneSimTests/fold-helper.py`, through which the
/// size phase folds the simulator and every phase has AXe take its screenshots (`FoldHelper`).
///
/// Each method is one phase. `run.py` starts them one at a time and checks in between what the
/// Mac received, so these are not independent tests: the app is left running and the session
/// carries over from one phase to the next. Run them through `run.py`, not from Xcode.
///
/// The phases that need the laptop deck turn Laptop layout "On" (`test04_showLayoutA`), and
/// `test04g_restoreLaptopLayout` puts the old choice back; the size phase also folds the
/// simulator to a laptop angle with AXe.
final class DeviceCheckUITests: XCTestCase {
    private let app = XCUIApplication()

    /// The Mac's name as the phone's list shows it; `run.py` passes it in.
    private var macName: String { ProcessInfo.processInfo.environment["MAC_NAME"] ?? "" }
    /// The floating … button on the picture, which opens the More panel. It shows only while
    /// no deck does.
    private var showControls: XCUIElement { element("picture-more") }
    /// The deck's More button, which replaces the floating … while the deck shows.
    private var deckMore: XCUIElement { element("deck-more") }
    private var macList: XCUIElement { app.staticTexts["Macs on this Wi-Fi"] }

    /// `run.py` starts the app before the first phase. An app that a test launches is closed
    /// again when that test ends, which would end the session between phases; one that is only
    /// brought to the front is left running.
    override func setUp() {
        continueAfterFailure = false
        if app.state == .notRunning { app.launch() } else { app.activate() }
    }

    // MARK: - Phases

    func test01_connectOverWiFi() {
        if waitForSession(3) { disconnect() }
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "the phone app did not show its list of Macs")
        let mac = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", macName)).firstMatch
        XCTAssertTrue(mac.waitForExistence(timeout: 20), "\(macName) is not in the list of Macs")
        mac.tap()
        let alert = app.alerts["Can't connect yet"]
        if alert.waitForExistence(timeout: 2) {
            let text = alert.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " ")
            XCTFail("the phone refused to connect: \(text)")
        }
        XCTAssertTrue(waitForSession(20), "no picture appeared after tapping the Mac")
        keepScreenshot("connected")
    }

    /// A tap and a drag at fixed places on the picture. `run.py` checks that the Mac got a click
    /// and a drag at the same places.
    ///
    /// Two-finger gestures are left to a person. XCTest has no two-finger drag, and its two-finger
    /// tap can only be aimed at an element as a whole, which fails here ("no element found at
    /// point") for the picture and for the window alike; taps at a coordinate do work.
    func test03_touch() {
        requireSession()
        let stream = element("stream")
        XCTAssertTrue(stream.waitForExistence(timeout: 5), "the picture is not on screen")
        stream.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.30)).tap()
        sleep(1)
        let from = stream.coordinate(withNormalizedOffset: CGVector(dx: 0.30, dy: 0.45))
        let to = stream.coordinate(withNormalizedOffset: CGVector(dx: 0.60, dy: 0.60))
        from.press(forDuration: 0.2, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
        sleep(1)
    }

    /// Turns Laptop layout on and checks layout A shows. Prints the Laptop layout choice from
    /// before, which `run.py` hands to the restore phase. Types nothing, so it is safe to run
    /// when the Mac cannot catch the phone's keys.
    func test04_showLayoutA() {
        requireSession()
        let before = setLaptopLayout("On")
        print("DEVICECHECK laptop-before=\(before)")

        XCTAssertTrue(element("key-h").waitForExistence(timeout: 5), "the keyboard did not appear with Laptop layout on")
        XCTAssertTrue(deckMore.exists, "layout A's button row did not appear with Laptop layout on")
        XCTAssertFalse(showControls.exists, "the floating … button stayed while the deck shows")
        keepScreenshot("layout-a")
    }

    /// Types "the quick brown fox" and ⌘C on layout A's keys.
    func test04a_typeOnLayoutA() {
        requireDeck()
        for character in "the quick brown fox" {
            element(character == " " ? "key-space" : "key-\(character)").tap()
        }
        element("key-⌘").tap()
        element("key-c").tap()
        sleep(1)
    }

    /// ⌘ then tab, a plain key after it, then esc held for a second. `run.py` checks that tab
    /// arrived with ⌘ alone, the next key without it, and esc about 14 times.
    func test04b_commandTabAndHeldEsc() {
        requireDeck()
        element("key-⌘").tap()
        element("key-⇥").tap()
        element("key-a").tap()
        sleep(1)
        element("key-esc").press(forDuration: 1.0)
        sleep(1)
    }

    /// The Keyboard button's big trackpad: a slide to the right, one tap on Click, and back.
    func test04c_bigTrackpadAndClick() {
        requireDeck()
        let keyboardButton = element("deck-keyboard")
        keyboardButton.tap()
        let click = app.buttons["Click"]
        XCTAssertTrue(click.waitForExistence(timeout: 5), "the Keyboard button did not show the big trackpad")
        XCTAssertTrue(app.buttons["Right-click"].exists, "the big trackpad has no Right-click button")
        XCTAssertTrue(keyboardButton.isSelected, "the Keyboard button does not report on")
        keepScreenshot("big-trackpad")
        let pad = element("trackpad-pad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        sleep(1)
        click.tap()
        sleep(1)
        keyboardButton.tap()
        XCTAssertTrue(element("key-h").waitForExistence(timeout: 5), "the Keyboard button did not bring the keys back")
        XCTAssertFalse(click.exists, "Click stayed with the keys showing")
    }

    /// More, then "Connection and screen": today's controls, with Laptop layout and Disconnect.
    func test04d_moreThenConnectionAndScreen() {
        requireDeck()
        deckMore.tap()
        XCTAssertTrue(app.staticTexts["Layout"].waitForExistence(timeout: 5), "More did not open its panel")
        XCTAssertTrue(app.buttons["layout-a"].isSelected, "layout A is not marked as the current layout")
        keepScreenshot("more-panel")
        scrollTheMorePanelToItsEnd().tap()
        XCTAssertTrue(app.buttons["Disconnect"].waitForExistence(timeout: 5), "the controls did not open")
        XCTAssertTrue(app.segmentedControls.firstMatch.buttons["On"].isSelected, "the controls do not show Laptop layout On")
        keepScreenshot("controls-from-more")
        app.buttons["Hide"].tap()
        XCTAssertTrue(waitForSession(5), "the controls did not close")
    }

    /// One tap on Emoji. `run.py` checks that control-command-space arrived and that the Mac's
    /// emoji picker opened.
    func test04e_emoji() {
        requireDeck()
        let emoji = element("deck-emoji")
        XCTAssertTrue(emoji.isEnabled, "Emoji is drawn off")
        emoji.tap()
        sleep(3)
    }

    /// Folds the simulator to a laptop angle with AXe, then measures layout A against
    /// EXPERIENCE.md, "Sizes on the iPhone Duo", within 1 pt, and keeps a screenshot as a record.
    /// If the phone keeps more than 16 pt free at the bottom, only the trackpad may be shorter, by
    /// the difference.
    func test04f_sizes() throws {
        requireDeck()
        try FoldHelper.setHinge(90)
        // Let any relayout and the 0.25 s slide finish before measuring.
        sleep(2)
        XCTAssertTrue(element("key-q").waitForExistence(timeout: 5), "the keys are hidden")
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThan(screen.height, screen.width, "the fold does not run across the screen (\(screen.size))")
        keepScreenshot("layout-a-sizes")
        var wrong: [String] = []
        func check(_ name: String, _ found: CGFloat, _ expected: CGFloat) {
            print(String(format: "DEVICECHECK size %@: %.1f (design %.1f)", name, found, expected))
            if abs(found - expected) > 1 { wrong.append(String(format: "%@ is %.1f, the design says %.1f", name, found, expected)) }
        }
        let window = app.windows.firstMatch.frame
        check("screen width", window.width, 669)
        check("screen height", window.height, 951)
        let fold = window.height / 2

        // The button row: 40 pt tall, 6 pt under the fold line, slots 40·40·40·50·50·217·40·40·40·40·40.
        let row = ["deck-apps", "deck-mic", "deck-keyboard", "key-esc", "key-⇥",
                   "deck-emoji", "deck-displays", "deck-zoom", "deck-extra", "deck-more"]
        let widths: [CGFloat] = [40, 40, 40, 50, 50, 40, 40, 40, 40, 40]
        var x: CGFloat = 16
        for (index, identifier) in row.enumerated() {
            if index == 5 { x += 217 }
            let frame = element(identifier).frame
            check("\(identifier) left edge", frame.minX, x)
            check("\(identifier) width", frame.width, widths[index])
            check("\(identifier) top", frame.minY, fold + 6)
            check("\(identifier) height", frame.height, 40)
            x += widths[index]
        }
        check("button row right edge", x, window.width - 16)
        check("desktop space", element("deck-emoji").frame.minX - element("key-⇥").frame.maxX, 217)

        // The keyboard: four rows of 38 with 6-pt gaps, 52 pt under the fold line.
        for (index, key) in ["key-q", "key-a", "key-z", "key-space"].enumerated() {
            let frame = element(key).frame
            check("keyboard row \(index + 1) top", frame.minY, fold + 52 + CGFloat(index) * 44)
            check("keyboard row \(index + 1) height", frame.height, 38)
        }
        let q = element("key-q").frame
        check("letter key width", q.width, 58)
        check("first key left edge", q.minX, 22)
        check("last key right edge", element("key-p").frame.maxX, window.width - 22)
        let up = element("key-↑").frame, down = element("key-↓").frame
        check("↑ and ↓ column", down.minX, up.minX)
        if up.maxY >= down.minY { wrong.append("↑ is not above ↓") }

        // The small trackpad: 625 wide, 8 pt under the keys, down to 16 pt from the bottom.
        let pad = element("trackpad-pad").frame
        check("trackpad left edge", pad.minX, 22)
        check("trackpad width", pad.width, 625)
        check("trackpad top", pad.minY, fold + 230)
        let kept = window.height - pad.maxY
        print(String(format: "DEVICECHECK bottom margin: %.1f (design 16.0)", kept))
        if kept > 17 {
            // More room kept at the bottom than the design assumed: only the trackpad gives way.
            print(String(format: "DEVICECHECK the phone keeps %.1f pt free at the bottom, so the trackpad is %.1f pt shorter", kept, kept - 16))
            check("trackpad height", pad.height, 229.5 - (kept - 16))
            if kept > 50 { wrong.append(String(format: "the trackpad stops %.1f pt above the bottom", kept)) }
        } else {
            check("trackpad height", pad.height, 229.5)
            check("trackpad bottom margin", kept, 16)
        }
        if app.buttons["Click"].exists { wrong.append("the small trackpad has a Click button") }
        XCTAssertTrue(wrong.isEmpty, wrong.joined(separator: "; "))
    }

    /// Puts Laptop layout back to what it was before `test04_showLayoutA`.
    func test04g_restoreLaptopLayout() {
        requireSession()
        let wanted = ProcessInfo.processInfo.environment["LAPTOP_LAYOUT"] ?? ""
        setLaptopLayout(["Auto", "On", "Off"].contains(wanted) ? wanted : "Auto")
    }

    func test05_background() {
        requireSession()
        XCUIDevice.shared.press(.home)
        sleep(60)
        app.activate()
        XCTAssertTrue(waitForSession(10), "the session did not survive a minute with the app off screen")
    }

    /// Only checks the session is still there; `run.py` uses it after doing something on the Mac.
    func test06_stillStreaming() {
        requireSession()
    }

    func test07_disconnect() {
        requireSession()
        disconnect()
        keepScreenshot("after-disconnect")
    }

    // MARK: - Helpers

    /// A picture is streaming when the floating … button (`picture-more`) shows, or, with the
    /// deck up, when the deck's More button shows and the controls panel (which covers a
    /// session that is not streaming) does not.
    private var isStreaming: Bool {
        showControls.exists || (deckMore.exists && !app.buttons["Disconnect"].exists)
    }

    private func waitForSession(_ seconds: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while !isStreaming, Date() < deadline { usleep(200_000) }
        return isStreaming
    }

    private func requireSession() {
        XCTAssertTrue(waitForSession(10), "no session is streaming")
    }

    private func requireDeck() {
        requireSession()
        XCTAssertTrue(deckMore.exists, "the laptop deck is not showing (Laptop layout should be On from the typing phase)")
    }

    /// Opens today's controls panel through the More panel's last row, "Connection and
    /// screen" (`more-connection`): the panel is opened with the deck's More button while the
    /// deck shows, where the row is reached by scrolling, and with the floating … button
    /// (`picture-more`) otherwise, where the panel floats over the picture and shows the row.
    private func openControls() {
        if deckMore.exists {
            deckMore.tap()
            scrollTheMorePanelToItsEnd().tap()
        } else {
            showControls.tap()
            let row = element("more-connection")
            XCTAssertTrue(row.waitForExistence(timeout: 5), "the floating … button did not open the More panel")
            row.tap()
        }
        XCTAssertTrue(app.buttons["Disconnect"].waitForExistence(timeout: 5), "the controls did not open")
    }

    /// Scrolls the deck's More panel, which must be open, to its end, and returns its last
    /// row, "Connection and screen", once the whole row shows: the panel opens at its top,
    /// where that row is below the deck's bottom edge. One finger is pushed up the panel's
    /// left edge, in the 20 pt the panel keeps free of controls, slowly and held at the end
    /// so the list does not run on. Up to three pushes.
    private func scrollTheMorePanelToItsEnd() -> XCUIElement {
        let panel = element("more-panel"), row = element("more-connection")
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "More did not open its panel")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the More panel has no Connection and screen row")
        // Let the panel's 0.25 s rise finish before a finger lands on it.
        usleep(500_000)
        // The panel ends where the screen's own room does, whatever its element reports; its
        // header is 48 pt high.
        var bottom: CGFloat { min(panel.frame.maxY, app.windows.firstMatch.frame.maxY) }
        var shows: Bool { row.frame.maxY <= bottom + 1 && row.frame.minY >= panel.frame.minY + 47 }
        for _ in 0..<3 where !shows {
            let corner = panel.coordinate(withNormalizedOffset: .zero)
            let from = corner.withOffset(CGVector(dx: 10, dy: bottom - panel.frame.minY - 24))
            from.press(forDuration: 0.1, thenDragTo: corner.withOffset(CGVector(dx: 10, dy: 60)),
                       withVelocity: .slow, thenHoldForDuration: 0.5)
            usleep(500_000)
        }
        XCTAssertTrue(shows, "the More panel did not scroll to its end: Connection and screen is at \(row.frame), the panel at \(panel.frame)")
        return row
    }

    private func disconnect() {
        openControls()
        app.buttons["Disconnect"].tap()
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "Disconnect did not return to the list of Macs")
    }

    /// Chooses a Laptop layout setting and returns the one that was chosen before.
    @discardableResult
    private func setLaptopLayout(_ setting: String) -> String {
        openControls()
        let choices = app.segmentedControls.firstMatch.buttons
        XCTAssertTrue(choices[setting].waitForExistence(timeout: 5), "the controls have no Laptop layout choice \(setting)")
        let before = choices.allElementsBoundByIndex.first { $0.isSelected }?.label ?? "Auto"
        choices[setting].tap()
        app.buttons["Hide"].tap()
        sleep(1)
        return before
    }

    /// Finds a view by its accessibility identifier, whatever kind of element it is.
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Has AXe save a picture of the simulator's screen on the Mac and prints where, for
    /// `run.py`. A picture the test takes itself comes out black in the iPhone Duo simulator.
    /// A missing picture is printed, not failed: the pictures are a record, not a check.
    private func keepScreenshot(_ name: String) {
        do {
            print("DEVICECHECK screenshot \(try FoldHelper.screenshot(name))")
        } catch {
            print("DEVICECHECK no screenshot \(name): \(error)")
        }
    }
}
