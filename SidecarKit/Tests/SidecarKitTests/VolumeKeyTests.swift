import XCTest
@testable import SidecarKit

/// E01-REQ-20: the numbers the Mac app posts for a volume key. A script posted the same numbers
/// on macOS 27.3 (2026-12-05), and pressed then released moved the output volume one step. These
/// tests check the numbers only; the Mac app changing the volume is untested.
final class VolumeKeyTests: XCTestCase {
    func testOnlyTheTwoVolumeKeyCodesAreVolumeKeys() {
        XCTAssertEqual(MacKey.volumeUp, 72)
        XCTAssertEqual(MacKey.volumeDown, 73)
        XCTAssertEqual(VolumeKey(keyCode: 72), .up)
        XCTAssertEqual(VolumeKey(keyCode: 73), .down)
        for code in [MacKey.z, MacKey.c, MacKey.v, MacKey.escape, MacKey.upArrow, MacKey.downArrow, 71, 74] {
            XCTAssertNil(VolumeKey(keyCode: code), "\(code)")
        }
        // The extra keys send exactly these two codes.
        XCTAssertEqual(VolumeKey(keyCode: ExtraKey.volumeUp.keyCode), .up)
        XCTAssertEqual(VolumeKey(keyCode: ExtraKey.volumeDown.keyCode), .down)
    }

    func testTheSystemEventNumbers() {
        XCTAssertEqual(VolumeKey.eventSubtype, 8)
        XCTAssertEqual(VolumeKey.up.systemKey, 0)
        XCTAssertEqual(VolumeKey.down.systemKey, 1)
        // data1 = key << 16 | state << 8, with state 0xA pressed and 0xB released.
        XCTAssertEqual(VolumeKey.up.data1(pressed: true), 0x00_0A00)
        XCTAssertEqual(VolumeKey.up.data1(pressed: false), 0x00_0B00)
        XCTAssertEqual(VolumeKey.down.data1(pressed: true), 0x01_0A00)
        XCTAssertEqual(VolumeKey.down.data1(pressed: false), 0x01_0B00)
        for key in [VolumeKey.up, .down] {
            XCTAssertEqual(key.modifierFlags(pressed: true), 0xA00)
            XCTAssertEqual(key.modifierFlags(pressed: false), 0xB00)
        }
    }
}
