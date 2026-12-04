import Foundation

/// The message format of usbmuxd, the macOS daemon that brokers TCP connections to iPhones over
/// USB. Requests are binary-plist-framed: a 16-byte little-endian header (length, version 1,
/// type 8 = plist, tag) followed by an XML plist. The Mac app does the reading and writing.
public enum USBMuxPacket {
    public static func request(_ type: String) -> [String: Any] {
        ["MessageType": type, "ClientVersionString": "SidecarMini", "ProgName": "SidecarMini"]
    }

    /// The request that opens a tunnel to `port` on the device.
    public static func connectRequest(deviceID: Int, port: UInt16) -> [String: Any] {
        var message = request("Connect")
        message["DeviceID"] = deviceID
        message["PortNumber"] = Int(port.bigEndian)  // usbmuxd wants network byte order
        return message
    }

    /// The bytes to write for one message: the header, then `plist` as its body.
    public static func packet(_ plist: [String: Any], tag: UInt32 = 1) throws -> Data {
        let body = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        var packet = Data()
        for value in [UInt32(16 + body.count), 1, 8, tag] {
            withUnsafeBytes(of: value.littleEndian) { packet.append(contentsOf: $0) }
        }
        packet.append(body)
        return packet
    }

    /// How many bytes of body follow a received 16-byte `header`, or nil when the length it
    /// gives is impossible (less than the header itself) or too large to be a real message.
    public static func bodyLength(header: Data) -> Int? {
        let length = header.prefix(4).reversed().reduce(0) { $0 << 8 | Int($1) }
        guard length >= 16, length < 1 << 20 else { return nil }
        return length - 16
    }
}
