import Foundation

public enum ChannelEvent {
    case ready
    case message(Message)
    case closed(Error?)
}

/// Anything that carries framed `Message`s: a Network.framework connection (Wi-Fi, or the
/// phone's end of a USB tunnel) or a raw socket (the Mac's end of a USB tunnel).
public protocol MessageChannel: AnyObject {
    /// Called on the channel's callback queue.
    var onEvent: ((ChannelEvent) -> Void)? { get set }
    /// Bytes accepted by `send` but not yet written to the transport.
    var pendingBytes: Int { get }
    var remoteDescription: String { get }
    func start()
    func send(_ message: Message)
    func cancel()
}

/// Splits a byte stream into whole frames. Used by transports that hand us arbitrary chunks.
struct FrameAccumulator {
    private var buffer = Data()

    /// Appends bytes and returns every complete message now available.
    mutating func append(_ bytes: Data) throws -> [Message] {
        buffer.append(bytes)
        var messages: [Message] = []
        while buffer.count >= 4 {
            let start = buffer.startIndex
            let length = buffer[start..<start + 4].reduce(0) { $0 << 8 | Int($1) }
            guard length >= 1, length <= Wire.maxMessageSize else { throw WireError.badLength(length) }
            guard buffer.count >= 4 + length else { break }
            let body = buffer[start + 4..<start + 4 + length]
            if let message = try Message.decode(type: body[body.startIndex], payload: Data(body.dropFirst())) {
                messages.append(message)
            }
            buffer = Data(buffer[(start + 4 + length)...])
        }
        return messages
    }
}
