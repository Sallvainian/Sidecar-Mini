import Foundation
import Network
import SidecarKit

/// Plays the Mac for the phone app in the simulator. The real Mac app can't take part there:
/// the simulator has no USB and no iCloud Keychain, so it never gets the real Mac's key.
///
/// It makes a key of its own, which the test hands to the phone app when it launches it
/// (`launchEnvironment`), advertises itself on Bonjour like the Mac app, and records every
/// message the phone sends. It shows no picture: it sends one empty video frame,
/// which is enough for the phone app to treat the session as streaming. After that it sends
/// only what a test tells it to (`send`).
final class StandInMac {
    enum Event {
        case message(Message)
        case closed
    }

    let name: String
    let key: HostKey

    private let queue = DispatchQueue(label: "simulator-check.stand-in-mac")
    private let lock = NSLock()
    private var listener: NWListener?
    private var channel: FramedConnection?
    private var recorded: [Event] = []
    /// When set, the phone is turned away after it says hello, the way the Mac app turns away a
    /// phone on another format version.
    var refusesWithVersion: Int?

    init() {
        // A fresh name each time: Bonjour renames a service whose old registration still lingers.
        name = "Check Mac \(Int.random(in: 1000...9999))"
        key = HostKey(hostID: "simulator-check", hostName: name, secret: Trust.makeSecret())
    }

    /// How the phone app receives the key; see `PhoneModel.init`.
    var launchEnvironment: [String: String] {
        let json = (try? JSONEncoder().encode(key)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
        return ["SIDECAR_TEST_MAC_KEY": json]
    }

    var events: [Event] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    var messages: [Message] {
        events.compactMap { if case .message(let message) = $0 { return message } else { return nil } }
    }

    var sessionClosed: Bool {
        events.contains { if case .closed = $0 { return true } else { return false } }
    }

    /// The screen sizes the phone reported, oldest first: its hello, then each change.
    var screens: [ScreenInfo] {
        messages.compactMap {
            switch $0 {
            case .hello(let screen), .screenChanged(let screen): return screen
            default: return nil
            }
        }
    }

    func start() throws {
        let listener = try NWListener(using: Trust.serverParameters([key]))
        listener.service = NWListener.Service(name: name, type: Wire.serviceType, domain: nil,
                                              txtRecord: NWTXTRecord(["id": key.hostID]))
        listener.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
        listener.start(queue: queue)
        self.listener = listener
    }

    func stop() {
        queue.sync {
            channel?.cancel()
            listener?.cancel()
        }
    }

    func clear() {
        lock.lock()
        recorded.removeAll()
        lock.unlock()
    }

    /// Sends the connected phone a message, as the Mac app would: its desktop list, for one.
    /// With no phone connected nothing is sent.
    func send(_ message: Message) {
        queue.async { self.channel?.send(message) }
    }

    private func accept(_ connection: NWConnection) {
        let channel = FramedConnection(connection: connection, queue: queue)
        channel.onEvent = { [weak self, weak channel] event in
            guard let self, let channel else { return }
            switch event {
            case .ready:
                break
            case .message(let message):
                self.record(.message(message))
                if case .hello = message {
                    if let version = self.refusesWithVersion {
                        channel.finish(with: .refused(Refusal(hostName: self.name, protocolVersion: version)))
                    } else {
                        channel.send(.videoFrame(VideoFrame(captureTime: 0, isKeyframe: true, data: Data())))
                    }
                }
            case .closed:
                self.record(.closed)
            }
        }
        self.channel = channel
        channel.start()
    }

    private func record(_ event: Event) {
        lock.lock()
        recorded.append(event)
        lock.unlock()
    }
}
