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

final class TransportTests: XCTestCase {
    func testAccumulatorSplitsAndJoinsChunks() throws {
        let messages: [Message] = [.keyframeRequest, .scroll(ScrollEvent(dx: 1, dy: 2)),
                                   .videoFrame(VideoFrame(captureTime: 9, isKeyframe: false, data: Data(repeating: 7, count: 5000)))]
        let stream = messages.reduce(Data()) { $0 + $1.framed() }
        var accumulator = FrameAccumulator()
        var received: [Message] = []
        // Feed in awkward chunk sizes that split headers and bodies.
        let sizes = [1, 2, 3, 700, 1, 4096]
        var index = stream.startIndex
        var step = 0
        while index < stream.endIndex {
            let end = min(index + sizes[step % sizes.count], stream.endIndex)
            received += try accumulator.append(stream[index..<end])
            index = end
            step += 1
        }
        XCTAssertEqual(received, messages)
    }

    func testSocketChannelRoundTrip() throws {
        var fds: [Int32] = [0, 0]
        XCTAssertEqual(socketpair(AF_UNIX, SOCK_STREAM, 0, &fds), 0)
        let queue = DispatchQueue(label: "test")
        let a = SocketChannel(fd: fds[0], description: "a", queue: queue)
        let b = SocketChannel(fd: fds[1], description: "b", queue: queue)
        let got = expectation(description: "message")
        let closed = expectation(description: "closed")
        b.onEvent = { event in
            switch event {
            case .message(let m): XCTAssertEqual(m, .pointer(PointerEvent(phase: .down, x: 0.5, y: 0.5))); got.fulfill()
            case .closed: closed.fulfill()
            case .ready: break
            }
        }
        a.start(); b.start()
        a.send(.pointer(PointerEvent(phase: .down, x: 0.5, y: 0.5)))
        wait(for: [got], timeout: 2)
        a.cancel()
        wait(for: [closed], timeout: 2)
    }

    func testPairingCodes() {
        let code = Pairing.makeCode()
        XCTAssertTrue(Pairing.isPlausible(code))
        XCTAssertEqual(Pairing.normalize(" k7qm-29xd "), "K7QM29XD")
        XCTAssertFalse(Pairing.isPlausible("K7QM-29X"))
    }
}
