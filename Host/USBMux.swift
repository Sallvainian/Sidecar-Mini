import Foundation
import SidecarKit

/// Client for usbmuxd, the macOS daemon that brokers TCP connections to iPhones over USB.
/// Requests are binary-plist-framed: a 16-byte little-endian header (length, version 1,
/// type 8 = plist, tag) followed by an XML plist.
enum USBMux {
    struct Device: Hashable {
        let id: Int
        let serial: String
    }

    enum MuxError: Error {
        case socket(Int32)
        case protocolError
        case refused(Int)
    }

    static let socketPath = "/var/run/usbmuxd"

    static func openSocket() throws -> Int32 {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw MuxError.socket(errno) }
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutableBytes(of: &address.sun_path) { buffer in
            let path = Array(socketPath.utf8.prefix(buffer.count - 1)) + [0]
            buffer.copyBytes(from: path)
        }
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard result == 0 else {
            let error = errno
            close(fd)
            throw MuxError.socket(error)
        }
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        return fd
    }

    static func request(_ type: String) -> [String: Any] {
        ["MessageType": type, "ClientVersionString": "SidecarMini", "ProgName": "SidecarMini"]
    }

    static func send(_ fd: Int32, _ plist: [String: Any], tag: UInt32 = 1) throws {
        let body = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        var packet = Data()
        for value in [UInt32(16 + body.count), 1, 8, tag] {
            withUnsafeBytes(of: value.littleEndian) { packet.append(contentsOf: $0) }
        }
        packet.append(body)
        try writeAll(fd, packet)
    }

    static func receive(_ fd: Int32) throws -> [String: Any] {
        let header = try readExactly(fd, 16)
        let length = header.prefix(4).reversed().reduce(0) { $0 << 8 | Int($1) }
        guard length >= 16, length < 1 << 20 else { throw MuxError.protocolError }
        let body = try readExactly(fd, length - 16)
        guard let plist = try PropertyListSerialization.propertyList(from: body, format: nil) as? [String: Any] else {
            throw MuxError.protocolError
        }
        return plist
    }

    /// Opens a tunnel to `port` on the device. On success the returned socket is a raw byte
    /// pipe to whatever is listening on that port on the phone.
    static func connect(deviceID: Int, port: UInt16) throws -> Int32 {
        let fd = try openSocket()
        do {
            var message = request("Connect")
            message["DeviceID"] = deviceID
            message["PortNumber"] = Int(port.bigEndian)  // usbmuxd wants network byte order
            try send(fd, message)
            let reply = try receive(fd)
            let number = reply["Number"] as? Int ?? -1
            guard reply["MessageType"] as? String == "Result", number == 0 else { throw MuxError.refused(number) }
            return fd
        } catch {
            close(fd)
            throw error
        }
    }

    private static func writeAll(_ fd: Int32, _ data: Data) throws {
        try data.withUnsafeBytes { raw in
            var offset = 0
            while offset < raw.count {
                let written = write(fd, raw.baseAddress! + offset, raw.count - offset)
                if written < 0 && errno == EINTR { continue }
                guard written > 0 else { throw MuxError.socket(errno) }
                offset += written
            }
        }
    }

    private static func readExactly(_ fd: Int32, _ count: Int) throws -> Data {
        var data = Data(count: count)
        var offset = 0
        try data.withUnsafeMutableBytes { raw in
            while offset < count {
                let n = read(fd, raw.baseAddress! + offset, count - offset)
                if n < 0 && errno == EINTR { continue }
                guard n > 0 else { throw MuxError.socket(n == 0 ? ECONNRESET : errno) }
                offset += n
            }
        }
        return data
    }
}

/// Watches for iPhones plugged in by USB and, while `wantsConnection()` is true, keeps trying
/// to reach the Sidecar Mini app on them. The app only listens while it's open, so attempts
/// are refused until then.
final class USBDeviceWatcher {
    /// Called on the main queue with a ready-to-start channel.
    var onChannel: ((SocketChannel, USBMux.Device) -> Void)?
    var wantsConnection: () -> Bool = { true }

    private var devices: [Int: USBMux.Device] = [:]
    private var connected: Set<Int> = []
    private var attempting: Set<Int> = []
    private var timer: Timer?
    private let connectQueue = DispatchQueue(label: "sidecarmini.usbmux.connect")

    func start() {
        let thread = Thread { [weak self] in self?.listenLoop() }
        thread.name = "sidecarmini.usbmux.listen"
        thread.start()
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.tryConnect() }
    }

    /// Lets the watcher reconnect to this device after its channel closed.
    func channelClosed(deviceID: Int) {
        connected.remove(deviceID)
    }

    /// usbmuxd pushes Attached/Detached events for as long as the Listen socket stays open.
    private func listenLoop() {
        while true {
            do {
                let fd = try USBMux.openSocket()
                defer { close(fd) }
                try USBMux.send(fd, USBMux.request("Listen"))
                _ = try USBMux.receive(fd)
                while true {
                    let event = try USBMux.receive(fd)
                    guard let id = event["DeviceID"] as? Int else { continue }
                    switch event["MessageType"] as? String {
                    case "Attached":
                        let properties = event["Properties"] as? [String: Any] ?? [:]
                        guard properties["ConnectionType"] as? String == "USB" else { continue }
                        let device = USBMux.Device(id: id, serial: properties["SerialNumber"] as? String ?? "unknown")
                        DispatchQueue.main.async {
                            log.notice("USB device attached: \(device.serial, privacy: .public)")
                            self.devices[id] = device
                        }
                    case "Detached":
                        DispatchQueue.main.async {
                            self.devices[id] = nil
                            self.connected.remove(id)
                        }
                    default:
                        break
                    }
                }
            } catch {
                DispatchQueue.main.async { self.devices.removeAll() }
                Thread.sleep(forTimeInterval: 3)
            }
        }
    }

    private func tryConnect() {
        guard wantsConnection() else { return }
        for device in devices.values where !connected.contains(device.id) && !attempting.contains(device.id) {
            attempting.insert(device.id)
            connectQueue.async {
                let fd = try? USBMux.connect(deviceID: device.id, port: Wire.usbPort)
                DispatchQueue.main.async {
                    self.attempting.remove(device.id)
                    guard let fd else { return }
                    guard self.wantsConnection(), self.devices[device.id] != nil else {
                        close(fd)
                        return
                    }
                    self.connected.insert(device.id)
                    self.onChannel?(SocketChannel(fd: fd, description: "USB \(device.serial)", queue: .main), device)
                }
            }
        }
    }
}
