import XCTest
@testable import SidecarKit

final class USBMuxPacketTests: XCTestCase {
    /// A 16-byte header whose length field holds `length`, little-endian.
    private func header(length: UInt32) -> Data {
        var header = Data()
        for value in [length, 1, 8, 1] {
            withUnsafeBytes(of: value.littleEndian) { header.append(contentsOf: $0) }
        }
        return header
    }

    func testPacketStartsWithALittleEndianHeaderOfLengthVersionTypeAndTag() throws {
        let packet = try USBMuxPacket.packet(USBMuxPacket.request("Listen"), tag: 0x0102_0304)
        let total = UInt32(packet.count)
        XCTAssertEqual(Array(packet[0..<4]), [UInt8(total & 0xFF), UInt8(total >> 8 & 0xFF), UInt8(total >> 16 & 0xFF), UInt8(total >> 24)])
        XCTAssertEqual(Array(packet[4..<8]), [1, 0, 0, 0])
        XCTAssertEqual(Array(packet[8..<12]), [8, 0, 0, 0])
        XCTAssertEqual(Array(packet[12..<16]), [4, 3, 2, 1])
    }

    func testPacketTagDefaultsToOne() throws {
        let packet = try USBMuxPacket.packet(USBMuxPacket.request("Listen"))
        XCTAssertEqual(Array(packet[12..<16]), [1, 0, 0, 0])
    }

    func testPacketBodyIsThePlistAsXML() throws {
        let packet = try USBMuxPacket.packet(["MessageType": "Listen", "DeviceID": 7])
        let body = Data(packet.dropFirst(16))
        XCTAssertEqual(String(decoding: body.prefix(5), as: UTF8.self), "<?xml")
        let plist = try PropertyListSerialization.propertyList(from: body, format: nil) as? [String: Any]
        XCTAssertEqual(plist?["MessageType"] as? String, "Listen")
        XCTAssertEqual(plist?["DeviceID"] as? Int, 7)
        XCTAssertEqual(plist?.count, 2)
    }

    func testRequestNamesTheMessageAndThisProgram() {
        let request = USBMuxPacket.request("Listen")
        XCTAssertEqual(request["MessageType"] as? String, "Listen")
        XCTAssertEqual(request["ClientVersionString"] as? String, "SidecarMini")
        XCTAssertEqual(request["ProgName"] as? String, "SidecarMini")
        XCTAssertEqual(request.count, 3)
    }

    func testBodyLengthIsTheHeadersLengthLessTheHeader() {
        XCTAssertEqual(USBMuxPacket.bodyLength(header: header(length: 16)), 0)
        XCTAssertEqual(USBMuxPacket.bodyLength(header: header(length: 500)), 484)
    }

    func testBodyLengthReadsTheLengthLittleEndian() {
        XCTAssertEqual(USBMuxPacket.bodyLength(header: Data([0x34, 0x12, 0, 0] + [UInt8](repeating: 0, count: 12))), 0x1234 - 16)
    }

    func testBodyLengthRejectsALengthBelow16() {
        XCTAssertNil(USBMuxPacket.bodyLength(header: header(length: 15)))
        XCTAssertNil(USBMuxPacket.bodyLength(header: header(length: 0)))
    }

    func testBodyLengthRejectsALengthOf1MebibyteOrMore() {
        XCTAssertNil(USBMuxPacket.bodyLength(header: header(length: 1 << 20)))
        XCTAssertNil(USBMuxPacket.bodyLength(header: header(length: .max)))
        XCTAssertEqual(USBMuxPacket.bodyLength(header: header(length: (1 << 20) - 1)), (1 << 20) - 17)
    }

    func testBodyLengthMatchesWhatPacketWrote() throws {
        let packet = try USBMuxPacket.packet(USBMuxPacket.request("Listen"))
        XCTAssertEqual(USBMuxPacket.bodyLength(header: packet.prefix(16)), packet.count - 16)
    }

    /// usbmuxd reads the number's bytes as a big-endian port, so on a Mac (little-endian) the
    /// two bytes swap places: 0x1234 goes in as 0x3412.
    func testConnectRequestCarriesThePortInNetworkByteOrder() {
        XCTAssertEqual(USBMuxPacket.connectRequest(deviceID: 7, port: 0x1234)["PortNumber"] as? Int, 0x3412)
        XCTAssertEqual(USBMuxPacket.connectRequest(deviceID: 7, port: 52021)["PortNumber"] as? Int, 13771)
    }

    func testConnectRequestNamesTheDevice() {
        let request = USBMuxPacket.connectRequest(deviceID: 42, port: 52021)
        XCTAssertEqual(request["MessageType"] as? String, "Connect")
        XCTAssertEqual(request["DeviceID"] as? Int, 42)
        XCTAssertEqual(request["ClientVersionString"] as? String, "SidecarMini")
        XCTAssertEqual(request["ProgName"] as? String, "SidecarMini")
        XCTAssertEqual(request.count, 5)
    }
}
