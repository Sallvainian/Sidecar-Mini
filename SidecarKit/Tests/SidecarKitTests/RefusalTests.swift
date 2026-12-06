import Network
import XCTest
@testable import SidecarKit

/// The message a Mac sends just before it ends a session, and the sentence the phone makes of it.
final class RefusalMessageTests: XCTestCase {
    func testRefusedRoundTrips() throws {
        let message = Message.refused(Refusal(hostName: "Frank's Mac", protocolVersion: 3))
        let (type, payload) = message.encoded()
        XCTAssertEqual(try Message.decode(type: type.rawValue, payload: payload), message)
    }

    func testRefusedIsMessageCode10() {
        let framed = Message.refused(Refusal(hostName: "Mac")).framed()
        XCTAssertEqual(framed[4], 10)
    }

    /// Builds on different versions exchange this message, so a later build's extra fields
    /// must not stop an earlier one reading it.
    func testARefusalWithFieldsThisBuildDoesNotKnowStillDecodes() throws {
        let payload = Data(#"{"hostName":"Mac","protocolVersion":9,"addedLater":true}"#.utf8)
        XCTAssertEqual(try Message.decode(type: MessageType.refused.rawValue, payload: payload),
                       .refused(Refusal(hostName: "Mac", protocolVersion: 9)))
    }

    func testAnOlderClientIsToldToUpdateItself() {
        let refusal = Refusal(hostName: "Frank's Mac", protocolVersion: 3)
        XCTAssertEqual(refusal.message(thisDevice: "this iPhone", clientVersion: 2),
                       "Sidecar Mini on this iPhone is older than on Frank's Mac. Update it on this iPhone, then connect again.")
    }

    func testANewerClientIsToldTheHostNeedsUpdating() {
        let refusal = Refusal(hostName: "Frank's Mac", protocolVersion: 3)
        XCTAssertEqual(refusal.message(thisDevice: "this iPhone", clientVersion: 4),
                       "Sidecar Mini on Frank's Mac is older than on this iPhone. Update it on Frank's Mac, then connect again.")
    }

    func testARefusalOnTheSameVersionOnlySaysTheHostEndedIt() {
        let refusal = Refusal(hostName: "Frank's Mac", protocolVersion: 3)
        XCTAssertEqual(refusal.message(thisDevice: "this iPhone", clientVersion: 3), "Frank's Mac ended the connection.")
    }
}

/// Real connections over localhost, encrypted the way the apps' are.
final class RefusalDeliveryTests: XCTestCase {
    private let queue = DispatchQueue(label: "refusal-test")
    private let key = HostKey(hostID: "mac", hostName: "Mac", secret: Trust.makeSecret())
    private var listener: NWListener!
    private var hostSide: [FramedConnection] = []

    /// Starts a listener that hands every event of every connection to `onEvent`.
    private func startHost(onEvent: @escaping (FramedConnection, ChannelEvent) -> Void) throws -> NWEndpoint {
        listener = try NWListener(using: Trust.serverParameters([key]), on: .any)
        listener.newConnectionHandler = { [unowned self] nw in
            let connection = FramedConnection(connection: nw, queue: queue)
            connection.onEvent = { [unowned connection] in onEvent(connection, $0) }
            hostSide.append(connection)
            connection.start()
        }
        let ready = expectation(description: "listening")
        listener.stateUpdateHandler = { if case .ready = $0 { ready.fulfill() } }
        listener.start(queue: queue)
        wait(for: [ready], timeout: 5)
        return .hostPort(host: "127.0.0.1", port: listener.port!)
    }

    override func tearDown() {
        listener?.cancel()
        hostSide.removeAll()
    }

    func testFinishDeliversTheMessageBeforeTheConnectionCloses() throws {
        let refusal = Refusal(hostName: "Mac", protocolVersion: 2)
        let endpoint = try startHost { connection, event in
            if case .ready = event { connection.finish(with: .refused(refusal)) }
        }

        var seen: [String] = []  // touched only on `queue`
        let closed = expectation(description: "client closed")
        let client = FramedConnection(endpoint: endpoint, parameters: Trust.clientParameters(key), queue: queue)
        client.onEvent = { event in
            switch event {
            case .ready: seen.append("ready")
            case .message(.refused(let received)) where received == refusal: seen.append("refused")
            case .message: seen.append("other message")
            case .closed:
                seen.append("closed")
                closed.fulfill()
            }
        }
        client.start()
        wait(for: [closed], timeout: 5)
        XCTAssertEqual(queue.sync { seen }, ["ready", "refused", "closed"])
    }

    func testARefusedClientSessionKeepsTheReasonAfterTheHostCloses() throws {
        let refusal = Refusal(hostName: "Mac", protocolVersion: 2)
        let endpoint = try startHost { connection, event in
            if case .message(.hello) = event { connection.finish(with: .refused(refusal)) }
        }

        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1179, heightPixels: 2556, scale: 3, maxRefreshRate: 120)
        let session = ClientSession(endpoint: endpoint, key: key, screen: screen)
        var states: [ClientSession.State] = []  // onStateChange runs on the main queue, as this test does
        let refused = expectation(description: "session reports the refusal")
        let anythingAfter = expectation(description: "a state after the refusal")
        anythingAfter.isInverted = true
        session.onStateChange = { state in
            if case .refused = states.last { anythingAfter.fulfill() }
            states.append(state)
            if case .refused = state { refused.fulfill() }
        }
        session.start()
        wait(for: [refused], timeout: 5)
        // The host closes straight after the refusal. Nothing reports that close, so the only
        // way to see that it didn't replace the reason is to give it a moment to arrive.
        wait(for: [anythingAfter], timeout: 0.3)
        session.stop()
        XCTAssertEqual(states, [.waitingForVideo, .refused(refusal)])
    }

    /// The desktop list (code 11) over the same kind of connection: a host sends two lists in
    /// turn, and the session hands each on, in order and on the main queue, and keeps the last.
    func testAClientSessionHandsOnEachDesktopListTheHostSends() throws {
        let first = DesktopList(ids: [11, 12, 13, 14], current: 12)
        let second = DesktopList(ids: [11, 12, 13, 14, 15], current: 15)
        let endpoint = try startHost { connection, event in
            if case .message(.hello) = event {
                connection.send(.desktops(first))
                connection.send(.desktops(second))
            }
        }

        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1179, heightPixels: 2556, scale: 3, maxRefreshRate: 120)
        let session = ClientSession(endpoint: endpoint, key: key, screen: screen)
        XCTAssertNil(session.desktops)
        var received: [DesktopList] = []  // onDesktops runs on the main queue, as this test does
        var heldAtEachCall: [DesktopList?] = []
        let both = expectation(description: "both lists handed on")
        session.onDesktops = { [unowned session] list in
            XCTAssertTrue(Thread.isMainThread, "onDesktops was called off the main queue")
            received.append(list)
            heldAtEachCall.append(session.desktops)
            if received.count == 2 { both.fulfill() }
        }
        session.start()
        wait(for: [both], timeout: 5)
        XCTAssertEqual(received, [first, second])
        XCTAssertEqual(heldAtEachCall, [first, second], "the session did not hold each list when it handed it on")
        XCTAssertEqual(session.desktops, second)
        session.stop()
        XCTAssertEqual(session.desktops, second, "stopping the session lost its last list")
    }

    /// The desktop request (code 12) over the same kind of connection, the other way: what a
    /// session is asked to send reaches the host as that request, once for each call and in
    /// order, after the hello. Sending it changes nothing the session holds.
    func testADesktopRequestSentByAClientSessionReachesTheHost() throws {
        let list = DesktopList(ids: [11, 12, 13, 14], current: 12)
        var arrived: [Message] = []  // touched only on `queue`
        let both = expectation(description: "the host received two desktop requests")
        both.expectedFulfillmentCount = 2
        let endpoint = try startHost { connection, event in
            guard case .message(let message) = event else { return }
            arrived.append(message)
            if case .hello = message { connection.send(.desktops(list)) }
            if case .desktopRequest = message { both.fulfill() }
        }

        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1179, heightPixels: 2556, scale: 3, maxRefreshRate: 120)
        let session = ClientSession(endpoint: endpoint, key: key, screen: screen)
        // Asked for as the phone asks: when a tile of the list it holds is tapped.
        session.onDesktops = { [unowned session] held in
            session.send(DesktopRequest(id: held.ids[2]))
            session.send(DesktopRequest(id: held.ids[0]))
        }
        session.start()
        wait(for: [both], timeout: 5)
        let received = queue.sync { arrived }
        XCTAssertEqual(received.count, 3, "\(received)")
        guard case .hello? = received.first else { return XCTFail("the first message was not the hello: \(received)") }
        XCTAssertEqual(Array(received.dropFirst()), [.desktopRequest(DesktopRequest(id: 13)), .desktopRequest(DesktopRequest(id: 11))])
        XCTAssertEqual(session.desktops, list, "asking for a desktop changed the list the session holds")
        session.stop()
    }
}
