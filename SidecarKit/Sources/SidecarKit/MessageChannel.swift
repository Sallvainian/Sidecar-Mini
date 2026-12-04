import Foundation

public enum ChannelEvent {
    case ready
    case message(Message)
    case closed(Error?)
}

/// Anything that carries framed `Message`s. Today that's always a Network.framework TLS
/// connection — over Wi-Fi, or through the USB cable via the host's tunnel.
public protocol MessageChannel: AnyObject {
    /// Called on the channel's callback queue.
    var onEvent: ((ChannelEvent) -> Void)? { get set }
    /// Bytes accepted by `send` but not yet written to the transport.
    var pendingBytes: Int { get }
    var remoteDescription: String { get }
    func start()
    func send(_ message: Message)
    /// Sends one last message and closes the channel once it has been written.
    func finish(with message: Message)
    func cancel()
}
