import Network
import XCTest
@testable import SidecarKit

final class WireTests: XCTestCase {
    private func roundTrip(_ message: Message, file: StaticString = #filePath, line: UInt = #line) throws {
        let framed = message.framed()
        let length = framed.prefix(4).reduce(0) { $0 << 8 | Int($1) }
        XCTAssertEqual(length, framed.count - 4, file: file, line: line)
        let body = framed.dropFirst(4)
        let decoded = try Message.decode(type: body[body.startIndex], payload: Data(body.dropFirst()))
        XCTAssertEqual(decoded, message, file: file, line: line)
    }

    func testRoundTripsEveryMessage() throws {
        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1878, heightPixels: 2670, scale: 3, maxRefreshRate: 120)
        try roundTrip(.hello(screen))
        try roundTrip(.screenChanged(screen))
        try roundTrip(.videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))))
        try roundTrip(.videoFrame(VideoFrame(captureTime: .max - 7, isKeyframe: true, data: Data(repeating: 0xAB, count: 1000))))
        try roundTrip(.pointer(PointerEvent(phase: .drag, button: .right, x: 0.25, y: 0.75)))
        try roundTrip(.scroll(ScrollEvent(dx: -3.5, dy: 12)))
        try roundTrip(.keyframeRequest)
    }

    func testUnknownTypeIsIgnored() throws {
        XCTAssertNil(try Message.decode(type: 200, payload: Data([1, 2, 3])))
    }

    func testTruncatedPayloadThrows() {
        XCTAssertThrowsError(try Message.decode(type: MessageType.pointer.rawValue, payload: Data([1, 0, 0])))
        XCTAssertThrowsError(try Message.decode(type: MessageType.videoFormat.rawValue, payload: Data([0, 9, 1])))
    }
}

/// Real TLS handshakes over localhost with the same parameters the apps use.
final class PairingTLSTests: XCTestCase {
    private let queue = DispatchQueue(label: "tls-test")
    private var listener: NWListener!
    private var hostSide: [FramedConnection] = []

    private func startHost(_ keys: [HostKey], onMessage: @escaping (Message) -> Void) throws -> NWEndpoint {
        listener = try NWListener(using: Trust.serverParameters(keys), on: .any)
        listener.newConnectionHandler = { [unowned self] nw in
            let connection = FramedConnection(connection: nw, queue: queue)
            connection.onEvent = { if case .message(let m) = $0 { onMessage(m) } }
            hostSide.append(connection)
            connection.start()
        }
        let ready = expectation(description: "listening")
        listener.stateUpdateHandler = { if case .ready = $0 { ready.fulfill() } }
        listener.start(queue: queue)
        wait(for: [ready], timeout: 5)
        return .hostPort(host: "127.0.0.1", port: listener.port!)
    }

    /// Connects with `grant` and returns the error it closed with, or nil if a message got through.
    private func attempt(_ endpoint: NWEndpoint, _ key: HostKey, delivered: XCTestExpectation?) -> Error? {
        let client = FramedConnection(endpoint: endpoint, parameters: Trust.clientParameters(key), queue: queue)
        let done = expectation(description: "attempt \(key.hostID)")
        var failure: Error?
        client.onEvent = { [unowned client] event in
            switch event {
            case .ready:
                client.send(.keyframeRequest)
                if delivered != nil { done.fulfill() }
            case .closed(let error):
                failure = error
                if delivered == nil { done.fulfill() }
            case .message:
                break
            }
        }
        client.start()
        wait(for: [done] + (delivered.map { [$0] } ?? []), timeout: 5)
        client.cancel()
        return failure
    }

    func testOnlyPairedKeysConnect() throws {
        let a = HostKey(hostID: "mac-a", hostName: "Mac A", secret: Trust.makeSecret())
        let b = HostKey(hostID: "mac-b", hostName: "Mac B", secret: Trust.makeSecret())
        // A phone listening with two Macs' keys; the second Mac connects.
        let delivered = expectation(description: "listener received a message from Mac B")
        let endpoint = try startHost([a, b]) { if $0 == .keyframeRequest { delivered.fulfill() } }

        // The listener picks the key by the connecting side's identity (its host ID).
        XCTAssertNil(attempt(endpoint, b, delivered: delivered))

        // Right identity, wrong key: refused during the TLS handshake.
        var forged = b
        forged.secret = Trust.makeSecret()
        let forgedError = attempt(endpoint, forged, delivered: nil)
        guard case .tls? = forgedError as? NWError else { return XCTFail("expected a TLS failure, got \(String(describing: forgedError))") }

        // A Mac whose key never synced here: also refused.
        let stranger = HostKey(hostID: "stranger", hostName: "?", secret: Trust.makeSecret())
        guard case .tls? = attempt(endpoint, stranger, delivered: nil) as? NWError else { return XCTFail("stranger connected") }
    }

    func testHostWithNoPairingsRefusesEveryone() throws {
        let endpoint = try startHost([]) { _ in XCTFail("unpaired client delivered a message") }
        let anyone = HostKey(hostID: "nobody", hostName: "?", secret: Trust.makeSecret())
        guard case .tls? = attempt(endpoint, anyone, delivered: nil) as? NWError else { return XCTFail("expected TLS failure") }
    }
}
