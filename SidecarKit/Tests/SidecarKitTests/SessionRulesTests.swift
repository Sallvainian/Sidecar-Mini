import XCTest
@testable import SidecarKit

final class SessionRulesTests: XCTestCase {
    func testTransportNamesAreTheOnesShownInTheStatusLine() {
        XCTAssertEqual(SessionRules.Transport.wifi.rawValue, "Wi-Fi")
        XCTAssertEqual(SessionRules.Transport.usb.rawValue, "USB")
    }

    func testWiFiIsRefusedWhileAUSBSessionIsLive() {
        XCTAssertTrue(SessionRules.refusesConnection(over: .wifi, clientTransport: .usb))
    }

    func testWiFiIsAcceptedWhenNothingIsConnected() {
        XCTAssertFalse(SessionRules.refusesConnection(over: .wifi, clientTransport: nil))
    }

    func testWiFiMayReplaceAWiFiSession() {
        XCTAssertFalse(SessionRules.refusesConnection(over: .wifi, clientTransport: .wifi))
    }

    func testUSBIsNeverRefused() {
        XCTAssertFalse(SessionRules.refusesConnection(over: .usb, clientTransport: nil))
        XCTAssertFalse(SessionRules.refusesConnection(over: .usb, clientTransport: .wifi))
        XCTAssertFalse(SessionRules.refusesConnection(over: .usb, clientTransport: .usb))
    }

    func testUSBIsWantedWhenNothingIsConnected() {
        XCTAssertTrue(SessionRules.wantsUSBConnection(clientTransport: nil, hasScreenRecording: true, captureDenied: false))
    }

    func testUSBIsWantedToReplaceAWiFiSession() {
        XCTAssertTrue(SessionRules.wantsUSBConnection(clientTransport: .wifi, hasScreenRecording: true, captureDenied: false))
    }

    func testUSBIsNotWantedDuringAUSBSession() {
        XCTAssertFalse(SessionRules.wantsUSBConnection(clientTransport: .usb, hasScreenRecording: true, captureDenied: false))
    }

    func testUSBIsNotWantedWithoutScreenRecording() {
        XCTAssertFalse(SessionRules.wantsUSBConnection(clientTransport: nil, hasScreenRecording: false, captureDenied: false))
        XCTAssertFalse(SessionRules.wantsUSBConnection(clientTransport: .wifi, hasScreenRecording: false, captureDenied: false))
    }

    func testUSBIsNotWantedAfterCaptureWasDenied() {
        XCTAssertFalse(SessionRules.wantsUSBConnection(clientTransport: nil, hasScreenRecording: true, captureDenied: true))
        XCTAssertFalse(SessionRules.wantsUSBConnection(clientTransport: .wifi, hasScreenRecording: true, captureDenied: true))
    }

    func testWaitingListHoldsFour() {
        XCTAssertEqual(SessionRules.maxPending, 4)
    }

    func testNothingIsEvictedWhileTheWaitingListHasRoom() {
        XCTAssertNil(SessionRules.pendingToEvict([]))
        XCTAssertNil(SessionRules.pendingToEvict([.wifi, .wifi, .wifi]))
    }

    func testAFullWaitingListEvictsItsOldestConnection() {
        XCTAssertEqual(SessionRules.pendingToEvict([.wifi, .wifi, .wifi, .wifi]), 0)
    }

    func testAFullWaitingListEvictsTheOldestWiFiNotUSB() {
        XCTAssertEqual(SessionRules.pendingToEvict([.usb, .usb, .wifi, .wifi]), 2)
    }

    func testAWaitingListFullOfUSBEvictsNothing() {
        XCTAssertNil(SessionRules.pendingToEvict([.usb, .usb, .usb, .usb]))
    }

    /// USB connections are never evicted, so the list can grow past four; it still evicts then.
    func testAnOverfullWaitingListStillEvictsTheOldestWiFi() {
        XCTAssertEqual(SessionRules.pendingToEvict([.usb, .usb, .usb, .usb, .wifi]), 4)
    }

    func testAPhoneOnTheSameVersionIsNotRefused() {
        XCTAssertNil(SessionRules.versionRefusal(phoneVersion: 3, deviceName: "Frank's iPhone", macVersion: 3))
    }

    func testAPhoneOnALowerVersionIsToldToUpdate() {
        XCTAssertEqual(SessionRules.versionRefusal(phoneVersion: 2, deviceName: "Frank's iPhone", macVersion: 3),
                       "Frank's iPhone needs a newer Sidecar Mini")
    }

    func testAPhoneOnAHigherVersionMeansTheMacNeedsUpdating() {
        XCTAssertEqual(SessionRules.versionRefusal(phoneVersion: 4, deviceName: "Frank's iPhone", macVersion: 3),
                       "This Mac needs a newer Sidecar Mini")
    }

    /// Left out, the Mac's side of the comparison is the version this build speaks.
    func testThisBuildsOwnScreenInfoIsNotRefused() {
        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1179, heightPixels: 2556, scale: 3, maxRefreshRate: 120)
        XCTAssertNil(SessionRules.versionRefusal(phoneVersion: screen.protocolVersion, deviceName: screen.deviceName))
    }

    /// The cable reconnects by itself, so it must not wipe the reason the last session ended.
    func testAUSBConnectionDoesNotReplaceAFailureOnTheStatusLine() {
        XCTAssertFalse(SessionRules.showsConnecting(over: .usb, failureShown: true))
    }

    func testAUSBConnectionShowsConnectingWhenNoFailureIsShown() {
        XCTAssertTrue(SessionRules.showsConnecting(over: .usb, failureShown: false))
    }

    func testAWiFiConnectionAlwaysShowsConnecting() {
        XCTAssertTrue(SessionRules.showsConnecting(over: .wifi, failureShown: true))
        XCTAssertTrue(SessionRules.showsConnecting(over: .wifi, failureShown: false))
    }

    func testVersionsEitherSideOfThisBuildsAreRefused() {
        XCTAssertEqual(SessionRules.versionRefusal(phoneVersion: Wire.protocolVersion - 1, deviceName: "Phone"),
                       "Phone needs a newer Sidecar Mini")
        XCTAssertEqual(SessionRules.versionRefusal(phoneVersion: Wire.protocolVersion + 1, deviceName: "Phone"),
                       "This Mac needs a newer Sidecar Mini")
    }
}
