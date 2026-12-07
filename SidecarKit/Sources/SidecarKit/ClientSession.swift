import Foundation
import Network
import OSLog

private let log = Logger(subsystem: "com.frankcottone.sidecarmini", category: "client")

/// The receiving end: tells the host our screen size, shows its video, and sends input back.
/// Shared by the Mac test viewer and the iPhone app.
public final class ClientSession {
    public enum State: Equatable {
        case connecting
        case waitingForVideo
        case streaming
        /// The TLS handshake failed — this device doesn't have the Mac's key (iCloud Keychain
        /// hasn't synced it here yet).
        case authenticationFailed
        /// The host ended the session and said why (a different format version).
        case refused(Refusal)
        case closed(String?)
    }

    public enum Transport: String {
        case wifi = "Wi-Fi"
        case usb = "USB"
    }

    public let sink = VideoSink()
    public let transport: Transport
    /// Called on the main queue.
    public var onStateChange: ((State) -> Void)?
    /// The desktops of the screen this device shows, as the host last reported them; nil until
    /// it has. Set and read on the main queue.
    public private(set) var desktops: DesktopList?
    /// Called on the main queue with each desktop list the host sends, after `desktops` is set.
    public var onDesktops: ((DesktopList) -> Void)?
    /// What this device's screen shows on the host (a copy of its main display, an extra
    /// screen, or every screen at once), as the host last reported it; nil until it has. Set
    /// and read on the main queue.
    public private(set) var displayChoice: DisplayChoice?
    /// Called on the main queue with each choice the host reports, after `displayChoice` is set.
    public var onDisplayChoice: ((DisplayChoice) -> Void)?
    /// Where each of the host's screens is in the picture while this device shows all of them
    /// at once (All Displays), as the host last reported it; nil until it has. The host sends
    /// nothing when it stops showing them all, so this means something only while
    /// `displayChoice` is All Displays. Nothing is drawn from it: the picture already shows
    /// the screens. Set and read on the main queue.
    public private(set) var displayLayout: DisplayLayoutReport?
    /// Where the host's pointer is in the picture, as the host last reported it; nil until it
    /// has, and for good with a host from before this message. Below 0 or above 1 the pointer
    /// is off the picture (`PointerPosition.isInPicture`). The iPhone app keeps the pointer in
    /// sight by it while the picture is magnified. Set and read on the main queue.
    public private(set) var pointerPosition: PointerPosition?
    /// Called on the main queue with each position the host reports, after `pointerPosition`
    /// is set: up to 60 times a second while the pointer moves.
    public var onPointerPosition: ((PointerPosition) -> Void)?
    /// Called on the main queue with each picture the host sends for the Displays sheet. The
    /// host sends them only after `send(DisplayPicturesRequest(on: true))`.
    public var onDisplayPicture: ((DisplayPicture) -> Void)?
    /// Called on the main queue with each list of the host's apps: the answer to
    /// `sendAppListRequest()`. A host from before the launcher sends none.
    public var onAppList: ((AppList) -> Void)?
    /// Called on the main queue with each app icon the host sends after a list: each icon once
    /// a session, in no promised order.
    public var onAppIcon: ((AppIcon) -> Void)?
    /// Called on the main queue with the host's answer to each `send(AppOpenRequest)`.
    public var onAppOpenResult: ((AppOpenResult) -> Void)?
    /// Called on the main queue with the host's answer to `sendCopyRequest()`: the text the
    /// Mac copied, or why there is none. A host from before the More menu's Copy sends none.
    public var onClipboardText: ((ClipboardText) -> Void)?
    /// Called on the session's own queue, not the main queue, with each stretch of the host's
    /// sound as it arrives. This class plays nothing: the iPhone app sets this to play the
    /// sound, and the Mac test viewer leaves it unset, because the Mac already plays it. Set it
    /// before `start`.
    public var onSound: ((SoundFrame) -> Void)?
    /// Called on the session's own queue, not the main queue, with the capture time of each
    /// picture as it arrives, shown or skipped (`setPaused`): the iPhone app times the sound
    /// against the picture, in the background too. Set it before `start`.
    public var onPicture: ((UInt64) -> Void)?

    private let queue = DispatchQueue(label: "sidecarmini.client", qos: .userInteractive)
    private let connection: FramedConnection
    private var screen: ScreenInfo
    private var lastKeyframeRequest = Date.distantPast
    /// While the app is in the background the video can't be shown, so frames are skipped.
    private var paused = false
    private var state = State.connecting {
        didSet {
            guard state != oldValue else { return }
            let state = state
            log.notice("state \(String(describing: state), privacy: .public)")
            DispatchQueue.main.async { self.onStateChange?(state) }
        }
    }

    /// Outgoing Wi-Fi connection to a Mac, encrypted and authenticated with that Mac's key.
    public init(endpoint: NWEndpoint, key: HostKey, screen: ScreenInfo) {
        self.screen = screen
        transport = .wifi
        connection = FramedConnection(endpoint: endpoint, parameters: Trust.clientParameters(key), queue: queue)
    }

    /// A connection the Mac opened to us: through the USB cable, or over Wi-Fi from its menu.
    public init(incoming connection: NWConnection, transport: Transport, screen: ScreenInfo) {
        self.screen = screen
        self.transport = transport
        self.connection = FramedConnection(connection: connection, queue: queue)
    }

    public func start() {
        log.notice("starting \(self.transport.rawValue, privacy: .public) session with \(self.connection.remoteDescription, privacy: .public) as \(self.screen.widthPixels)x\(self.screen.heightPixels)")
        sink.onNeedsKeyframe = { [weak self] in self?.requestKeyframe() }
        connection.onEvent = { [weak self] event in self?.handle(event) }
        connection.start()
    }

    public func stop() {
        connection.cancel()
    }

    /// Call whenever the drawable area changes (rotation, fold/unfold, window resize).
    public func updateScreen(_ newScreen: ScreenInfo) {
        queue.async {
            guard newScreen != self.screen else { return }
            self.screen = newScreen
            if self.state != .connecting {
                self.connection.send(.screenChanged(newScreen))
            }
        }
    }

    /// Skip video while nothing is on screen; resuming picks up again at a fresh keyframe.
    public func setPaused(_ newValue: Bool) {
        queue.async {
            guard newValue != self.paused else { return }
            self.paused = newValue
            if !newValue { self.sink.restartAtKeyframe() }
        }
    }

    public func send(_ event: PointerEvent) {
        connection.send(.pointer(event))
    }

    public func send(_ event: ScrollEvent) {
        connection.send(.scroll(event))
    }

    public func send(_ event: KeyEvent) {
        connection.send(.key(event))
    }

    public func send(_ event: RelativePointerEvent) {
        connection.send(.relativePointer(event))
    }

    /// Asks the host to show one desktop on this device's screen. Nothing changes here until
    /// the host reports its desktops again (`onDesktops`).
    public func send(_ request: DesktopRequest) {
        connection.send(.desktopRequest(request))
    }

    /// Asks the host for one choice of what this device's screen shows. Nothing changes here
    /// until the host reports the choice it has (`onDisplayChoice`).
    public func send(_ request: DisplayChoiceRequest) {
        connection.send(.displayChoiceRequest(request))
    }

    /// Asks the host to start or stop sending the Displays sheet's pictures (`onDisplayPicture`).
    public func send(_ request: DisplayPicturesRequest) {
        connection.send(.displayPicturesRequest(request))
    }

    /// Asks the host for its apps, for the launcher sheet. The answer comes as `onAppList`,
    /// then `onAppIcon` for each icon not yet sent this session.
    public func sendAppListRequest() {
        connection.send(.appListRequest)
    }

    /// Asks the host to open one app, or bring it forward. The host answers each request
    /// (`onAppOpenResult`).
    public func send(_ request: AppOpenRequest) {
        connection.send(.appOpenRequest(request))
    }

    /// Asks the host to type a text where its text cursor is, as it is written. The host
    /// answers with nothing, and a host from before this message types nothing.
    public func send(_ text: DictatedText) {
        connection.send(.dictatedText(text))
    }

    /// Asks the host for the text selected on the Mac, for the More menu's Copy. The host
    /// copies it and answers once (`onClipboardText`); a host from before this message
    /// answers with nothing.
    public func sendCopyRequest() {
        connection.send(.copyRequest)
    }

    private func handle(_ event: ChannelEvent) {
        switch event {
        case .ready:
            state = .waitingForVideo
            connection.send(.hello(screen))
        case .message(.videoFormat(let format)):
            sink.setFormat(format)
        case .message(.videoFrame(let frame)):
            onPicture?(frame.captureTime)
            if !paused { sink.enqueue(frame) }
            if state == .waitingForVideo { state = .streaming }
        case .message(.sound(let frame)):
            onSound?(frame)
        case .message(.refused(let refusal)):
            state = .refused(refusal)
        case .message(.desktops(let list)):
            DispatchQueue.main.async {
                self.desktops = list
                self.onDesktops?(list)
            }
        case .message(.displayChoice(let report)):
            DispatchQueue.main.async {
                self.displayChoice = report.choice
                self.onDisplayChoice?(report.choice)
            }
        case .message(.displayPicture(let picture)):
            DispatchQueue.main.async {
                self.onDisplayPicture?(picture)
            }
        case .message(.displayLayout(let report)):
            DispatchQueue.main.async {
                self.displayLayout = report
            }
        case .message(.pointerPosition(let position)):
            DispatchQueue.main.async {
                self.pointerPosition = position
                self.onPointerPosition?(position)
            }
        case .message(.appList(let list)):
            DispatchQueue.main.async {
                self.onAppList?(list)
            }
        case .message(.appIcon(let icon)):
            DispatchQueue.main.async {
                self.onAppIcon?(icon)
            }
        case .message(.appOpenResult(let result)):
            DispatchQueue.main.async {
                self.onAppOpenResult?(result)
            }
        case .message(.clipboardText(let text)):
            DispatchQueue.main.async {
                self.onClipboardText?(text)
            }
        case .message:
            break
        case .closed(let error):
            // The host closes right after a refusal: keep its reason rather than "closed".
            if case .refused = state { break }
            if case .tls? = error as? NWError {
                state = .authenticationFailed
            } else if state != .authenticationFailed {
                state = .closed(error.map { "\($0)" })
            }
        }
    }

    private func requestKeyframe() {
        queue.async {
            // The host answers within a frame or two; don't flood it while we wait.
            guard Date().timeIntervalSince(self.lastKeyframeRequest) > 0.5 else { return }
            self.lastKeyframeRequest = Date()
            self.connection.send(.keyframeRequest)
        }
    }
}
