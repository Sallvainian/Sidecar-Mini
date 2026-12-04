import XCTest

/// Drives the phone app on a real iPhone while `DeviceCheck/run.py` watches the Mac's side.
///
/// Each method is one phase. `run.py` starts them one at a time and checks in between what the
/// Mac received, so these are not independent tests: the app is left running and the session
/// carries over from one phase to the next. Run them through `run.py`, not from Xcode.
final class DeviceCheckUITests: XCTestCase {
    private let app = XCUIApplication()

    /// The Mac's name as the phone's list shows it; `run.py` passes it in.
    private var macName: String { ProcessInfo.processInfo.environment["MAC_NAME"] ?? "" }
    /// On screen only while a picture is streaming, so it doubles as "the session is live".
    private var showControls: XCUIElement { app.buttons["Show controls"] }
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
        if showControls.waitForExistence(timeout: 3) { disconnect() }
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "the phone app did not show its list of Macs")
        let mac = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", macName)).firstMatch
        XCTAssertTrue(mac.waitForExistence(timeout: 20), "\(macName) is not in the list of Macs")
        mac.tap()
        let alert = app.alerts["Can't connect yet"]
        if alert.waitForExistence(timeout: 2) {
            let text = alert.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " ")
            XCTFail("the phone refused to connect: \(text)")
        }
        XCTAssertTrue(showControls.waitForExistence(timeout: 20), "no picture appeared after tapping the Mac")
        attachScreenshot("connected")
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

    /// Types "hi" and ⌘C on the on-screen keyboard, then moves the cursor with the trackpad.
    func test04_keyboardAndTrackpad() {
        requireSession()
        let before = setLaptopLayout("On")
        defer { setLaptopLayout(before) }

        let h = element("key-h")
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the keyboard did not appear with Laptop layout on")
        attachScreenshot("keyboard")
        h.tap()
        element("key-i").tap()
        element("key-⌘").tap()
        element("key-c").tap()
        sleep(1)

        element("key-Trackpad").tap()
        let pad = element("trackpad-pad")
        XCTAssertTrue(pad.waitForExistence(timeout: 5), "the Trackpad key did not show the trackpad")
        attachScreenshot("trackpad")
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        sleep(1)
        app.buttons["Keyboard"].tap()
        XCTAssertTrue(h.waitForExistence(timeout: 5), "the Keyboard button did not bring the keyboard back")
    }

    func test05_background() {
        requireSession()
        XCUIDevice.shared.press(.home)
        sleep(60)
        app.activate()
        XCTAssertTrue(showControls.waitForExistence(timeout: 10),
                      "the session did not survive a minute with the app off screen")
    }

    /// Only checks the session is still there; `run.py` uses it after doing something on the Mac.
    func test06_stillStreaming() {
        requireSession()
    }

    func test07_disconnect() {
        requireSession()
        disconnect()
        attachScreenshot("after-disconnect")
    }

    // MARK: - Helpers

    private func requireSession() {
        XCTAssertTrue(showControls.waitForExistence(timeout: 10), "no session is streaming")
    }

    private func disconnect() {
        showControls.tap()
        let button = app.buttons["Disconnect"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "the controls did not open")
        button.tap()
        XCTAssertTrue(macList.waitForExistence(timeout: 10), "Disconnect did not return to the list of Macs")
    }

    /// Chooses a Laptop layout setting and returns the one that was chosen before.
    @discardableResult
    private func setLaptopLayout(_ setting: String) -> String {
        showControls.tap()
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

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
