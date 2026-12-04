import Foundation
import Network

/// A TCP connection that sends and receives whole `Message`s.
/// All callbacks run on the queue passed to `init`.
public final class FramedConnection: MessageChannel {
    public typealias Event = ChannelEvent

    public var onEvent: ((ChannelEvent) -> Void)?

    private let connection: NWConnection
    private let queue: DispatchQueue
    private let lock = NSLock()
    private var bytesInFlight = 0
    private var isClosed = false

    public init(connection: NWConnection, queue: DispatchQueue) {
        self.connection = connection
        self.queue = queue
    }

    public convenience init(endpoint: NWEndpoint, parameters: NWParameters, queue: DispatchQueue) {
        self.init(connection: NWConnection(to: endpoint, using: parameters), queue: queue)
    }

    static func tcpOptions() -> NWProtocolTCP.Options {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 5
        tcp.connectionTimeout = 5
        return tcp
    }

    public var remoteDescription: String { "\(connection.endpoint)" }

    /// Bytes handed to the network stack that haven't been written yet. Senders use this
    /// to drop video frames instead of building up seconds of latency on a slow link.
    public var pendingBytes: Int {
        lock.lock(); defer { lock.unlock() }
        return bytesInFlight
    }

    public func start() {
        connection.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.onEvent?(.ready)
                self.receiveHeader()
            case .waiting(let error), .failed(let error):
                self.close(error)
            case .cancelled:
                self.close(nil)
            default:
                break
            }
        }
        connection.start(queue: queue)
    }

    public func send(_ message: Message) {
        let frame = message.framed()
        lock.lock()
        bytesInFlight += frame.count
        lock.unlock()
        connection.send(content: frame, completion: .contentProcessed { [weak self] error in
            guard let self else { return }
            self.lock.lock()
            self.bytesInFlight -= frame.count
            self.lock.unlock()
            if let error { self.close(error) }
        })
    }

    public func finish(with message: Message) {
        // Cancelling straight after `send` could close before the message is written.
        connection.send(content: message.framed(), completion: .contentProcessed { [connection] _ in
            connection.cancel()
        })
    }

    public func cancel() {
        connection.cancel()
    }

    private func receiveHeader() {
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            guard let data, data.count == 4, error == nil else {
                self.close(error ?? (isComplete ? nil : WireError.truncated))
                return
            }
            let length = data.reduce(0) { $0 << 8 | Int($1) }
            guard length >= 1, length <= Wire.maxMessageSize else {
                self.close(WireError.badLength(length))
                return
            }
            self.receiveBody(length: length)
        }
    }

    private func receiveBody(length: Int) {
        connection.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, _, error in
            guard let self else { return }
            guard let data, data.count == length, error == nil else {
                self.close(error ?? WireError.truncated)
                return
            }
            let type = data[data.startIndex]
            do {
                if let message = try Message.decode(type: type, payload: Data(data.dropFirst())) {
                    self.onEvent?(.message(message))
                }
            } catch {
                self.close(error)
                return
            }
            self.receiveHeader()
        }
    }

    private func close(_ error: Error?) {
        lock.lock()
        let alreadyClosed = isClosed
        isClosed = true
        lock.unlock()
        guard !alreadyClosed else { return }
        connection.cancel()
        queue.async { self.onEvent?(.closed(error)) }
    }
}
