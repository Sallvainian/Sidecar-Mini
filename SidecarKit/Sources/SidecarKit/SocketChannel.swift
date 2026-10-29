import Foundation

/// A `MessageChannel` over an already-connected socket file descriptor, such as a usbmuxd
/// tunnel to the phone. Takes ownership of the descriptor and closes it when done.
public final class SocketChannel: MessageChannel {
    public var onEvent: ((ChannelEvent) -> Void)?
    public let remoteDescription: String

    private let fd: Int32
    private let queue: DispatchQueue
    private let writeQueue = DispatchQueue(label: "sidecarmini.socket.write", qos: .userInteractive)
    private let lock = NSLock()
    private var bytesInFlight = 0
    private var isClosed = false
    private var readSource: DispatchSourceRead?
    private var accumulator = FrameAccumulator()

    public init(fd: Int32, description: String, queue: DispatchQueue) {
        self.fd = fd
        self.remoteDescription = description
        self.queue = queue
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
    }

    public var pendingBytes: Int {
        lock.lock(); defer { lock.unlock() }
        return bytesInFlight
    }

    public func start() {
        let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
        source.setEventHandler { [weak self] in self?.readAvailable() }
        source.setCancelHandler { [fd] in Darwin.close(fd) }
        readSource = source
        source.resume()
        queue.async { self.onEvent?(.ready) }
    }

    public func send(_ message: Message) {
        let frame = message.framed()
        lock.lock()
        guard !isClosed else { lock.unlock(); return }
        bytesInFlight += frame.count
        lock.unlock()
        writeQueue.async { [self] in
            let ok = frame.withUnsafeBytes { raw -> Bool in
                var offset = 0
                while offset < raw.count {
                    let written = Darwin.write(fd, raw.baseAddress! + offset, raw.count - offset)
                    if written > 0 {
                        offset += written
                    } else if written < 0 && errno == EINTR {
                        continue
                    } else {
                        return false
                    }
                }
                return true
            }
            lock.lock()
            bytesInFlight -= frame.count
            lock.unlock()
            if !ok { close(POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)) }
        }
    }

    public func cancel() {
        close(nil)
    }

    private func readAvailable() {
        var chunk = [UInt8](repeating: 0, count: 256 * 1024)
        let count = Darwin.read(fd, &chunk, chunk.count)
        if count <= 0 {
            if count < 0 && (errno == EAGAIN || errno == EINTR) { return }
            close(count == 0 ? nil : POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO))
            return
        }
        do {
            for message in try accumulator.append(Data(chunk[0..<count])) {
                onEvent?(.message(message))
            }
        } catch {
            close(error)
        }
    }

    private func close(_ error: Error?) {
        lock.lock()
        let alreadyClosed = isClosed
        isClosed = true
        lock.unlock()
        guard !alreadyClosed else { return }
        // Wake any blocked write, then let the read source's cancel handler close the descriptor.
        shutdown(fd, SHUT_RDWR)
        readSource?.cancel()
        queue.async { self.onEvent?(.closed(error)) }
    }
}
