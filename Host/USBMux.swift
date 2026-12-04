import Foundation
import Network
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

    static func send(_ fd: Int32, _ plist: [String: Any], tag: UInt32 = 1) throws {
        try writeAll(fd, USBMuxPacket.packet(plist, tag: tag))
    }

    static func receive(_ fd: Int32) throws -> [String: Any] {
        let header = try readExactly(fd, 16)
        guard let bodyLength = USBMuxPacket.bodyLength(header: header) else { throw MuxError.protocolError }
        let body = try readExactly(fd, bodyLength)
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
            try send(fd, USBMuxPacket.connectRequest(deviceID: deviceID, port: port))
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
    /// Called on the main queue with a socket already tunnelled to the phone app's port.
    /// The receiver owns the descriptor.
    var onSocket: ((Int32, USBMux.Device) -> Void)?
    var wantsConnection: () -> Bool = { true }

    private var devices: [Int: USBMux.Device] = [:]
    private var connected: Set<Int> = []
    private var attempting: Set<Int> = []
    /// Devices to leave alone until a time, e.g. after the phone refused our key.
    private var notBefore: [Int: Date] = [:]
    /// Devices the user disconnected from the Mac's menu: left alone until plugged in again or
    /// until someone asks to connect (`releaseHolds`).
    private var held: Set<Int> = []
    private var timer: Timer?
    private let connectQueue = DispatchQueue(label: "sidecarmini.usbmux.connect")

    func start() {
        let thread = Thread { [weak self] in self?.listenLoop() }
        thread.name = "sidecarmini.usbmux.listen"
        thread.start()
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.tryConnect() }
    }

    /// Lets the watcher reconnect to this device after its connection closed, optionally after a pause.
    func channelClosed(deviceID: Int, retryAfter delay: TimeInterval = 0) {
        connected.remove(deviceID)
        notBefore[deviceID] = delay > 0 ? Date().addingTimeInterval(delay) : nil
    }

    /// The user chose Disconnect for this device: don't reconnect to it by ourselves.
    func hold(deviceID: Int) {
        held.insert(deviceID)
    }

    /// Someone asked to connect, so the cable may be used again.
    func releaseHolds() {
        held.removeAll()
    }

    /// usbmuxd pushes Attached/Detached events for as long as the Listen socket stays open.
    private func listenLoop() {
        while true {
            do {
                let fd = try USBMux.openSocket()
                defer { close(fd) }
                try USBMux.send(fd, USBMuxPacket.request("Listen"))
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
                            // Plugging in again is a fresh start: no hold, no pause left over.
                            self.held.remove(id)
                            self.notBefore[id] = nil
                        }
                    case "Detached":
                        DispatchQueue.main.async {
                            self.devices[id] = nil
                            self.connected.remove(id)
                            self.held.remove(id)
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
        let now = Date()
        for device in devices.values where !connected.contains(device.id) && !attempting.contains(device.id)
            && !held.contains(device.id)
            && (notBefore[device.id].map { now >= $0 } ?? true) {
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
                    self.onSocket?(fd, device)
                }
            }
        }
    }
}

/// Carries the normal encrypted connection through the cable. usbmuxd hands us a raw socket,
/// which Network.framework can't run TLS on, so this relays bytes between that socket and a
/// one-shot loopback port; the host then makes its usual TLS connection to that port. The relay
/// only ever sees ciphertext, and the phone checks the same key as on Wi-Fi.
final class USBTunnel {
    let port: NWEndpoint.Port
    private let fd: Int32
    private let listener: NWListener
    private let queue = DispatchQueue(label: "sidecarmini.usb.tunnel", qos: .userInteractive)
    private let writeQueue = DispatchQueue(label: "sidecarmini.usb.tunnel.write", qos: .userInteractive)
    private var local: NWConnection?
    private var readSource: DispatchSourceRead?
    private var isClosed = false

    /// Takes ownership of `fd`.
    static func open(fd: Int32) async throws -> USBTunnel {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        parameters.acceptLocalOnly = true
        let listener = try NWListener(using: parameters, on: .any)
        let port: NWEndpoint.Port = try await withCheckedThrowingContinuation { continuation in
            var resumed = false
            listener.stateUpdateHandler = { state in
                guard !resumed else { return }
                switch state {
                case .ready:
                    resumed = true
                    continuation.resume(returning: listener.port!)
                case .failed(let error):
                    resumed = true
                    continuation.resume(throwing: error)
                default:
                    break
                }
            }
            listener.newConnectionHandler = { $0.cancel() }  // replaced below once ready
            listener.start(queue: .main)
        }
        return USBTunnel(fd: fd, listener: listener, port: port)
    }

    private init(fd: Int32, listener: NWListener, port: NWEndpoint.Port) {
        self.fd = fd
        self.listener = listener
        self.port = port
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        listener.newConnectionHandler = { [weak self] connection in self?.adopt(connection) }
    }

    func close() {
        queue.async { self.shutDown() }
    }

    /// The first local connection (ours) gets the cable; the listener closes so nothing else can.
    private func adopt(_ connection: NWConnection) {
        listener.cancel()
        queue.async { [self] in
            guard local == nil, !isClosed else { connection.cancel(); return }
            local = connection
            connection.stateUpdateHandler = { [weak self] state in
                switch state {
                case .failed, .cancelled: self?.shutDown()
                default: break
                }
            }
            connection.start(queue: queue)
            pumpToCable(connection)
            pumpFromCable(connection)
        }
    }

    /// Host → phone: write each chunk fully before asking for the next, so a slow cable pushes
    /// back on the host (which then drops video instead of building latency).
    private func pumpToCable(_ connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 256 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            guard let data, !data.isEmpty, error == nil else {
                if isComplete || error != nil { self.shutDown() }
                return
            }
            self.writeQueue.async {
                let ok = data.withUnsafeBytes { raw -> Bool in
                    var offset = 0
                    while offset < raw.count {
                        let written = write(self.fd, raw.baseAddress! + offset, raw.count - offset)
                        if written < 0 && errno == EINTR { continue }
                        guard written > 0 else { return false }
                        offset += written
                    }
                    return true
                }
                self.queue.async { ok ? self.pumpToCable(connection) : self.shutDown() }
            }
        }
    }

    /// Phone → host.
    private func pumpFromCable(_ connection: NWConnection) {
        let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
        source.setEventHandler { [weak self] in
            guard let self else { return }
            var buffer = [UInt8](repeating: 0, count: 64 * 1024)
            let count = read(self.fd, &buffer, buffer.count)
            if count > 0 {
                connection.send(content: Data(buffer[0..<count]), completion: .idempotent)
            } else if count == 0 || (errno != EAGAIN && errno != EINTR) {
                self.shutDown()
            }
        }
        source.setCancelHandler { [fd] in Darwin.close(fd) }
        readSource = source
        source.resume()
    }

    private func shutDown() {
        guard !isClosed else { return }
        isClosed = true
        listener.cancel()
        local?.cancel()
        Darwin.shutdown(fd, SHUT_RDWR)
        if let readSource {
            readSource.cancel()  // its cancel handler closes the descriptor
        } else {
            Darwin.close(fd)
        }
    }
}
