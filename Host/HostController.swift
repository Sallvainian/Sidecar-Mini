import AppKit
import Combine
import Network
import OSLog
import SidecarKit

let log = Logger(subsystem: "com.frankcottone.sidecarmini", category: "host")

/// Accepts one client at a time — over USB (preferred) or encrypted Wi-Fi — and keeps a
/// pipeline sized to that client's screen.
@MainActor
final class HostController: ObservableObject {
    enum Transport: String {
        case wifi = "Wi-Fi"
        case usb = "USB"
    }

    @Published private(set) var status = "Starting…"
    @Published private(set) var detail: String?
    @Published private(set) var isStreaming = false
    @Published private(set) var hasScreenRecording = CGPreflightScreenCaptureAccess()
    @Published private(set) var hasAccessibility = InputInjector.isTrusted(prompt: false)
    @Published private(set) var pairingCode: String

    let arranger = DisplayArranger()

    /// Keeps the encoder within what H.264 hardware handles comfortably.
    static let maxPixelSide = 3840

    private var listener: NWListener?
    private let usb = USBDeviceWatcher()
    private var client: MessageChannel?
    private var clientTransport: Transport?
    /// Which USB device each open USB channel leads to.
    private var usbDevices: [ObjectIdentifier: Int] = [:]
    private var pipeline: Pipeline?
    /// Bumped on every reconfigure so a slow, outdated setup can tell it lost the race.
    private var generation = 0
    /// Setups and teardowns run one after another: two virtual displays with the same
    /// serial can't exist at once, so a new one may only be created after the last is gone.
    private var setupTask: Task<Void, Never>?
    private var timers: [Timer] = []

    private static let pairingCodeKey = "pairingCode"

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.pairingCodeKey), Pairing.isPlausible(saved) {
            pairingCode = saved
        } else {
            pairingCode = Pairing.makeCode()
            UserDefaults.standard.set(pairingCode, forKey: Self.pairingCodeKey)
        }
        if !hasScreenRecording { CGRequestScreenCaptureAccess() }
        if !hasAccessibility { _ = InputInjector.isTrusted(prompt: true) }

        timers.append(Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshPermissions() }
        })
        timers.append(Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.logStats() }
        })

        startListening()
        usb.wantsConnection = { [weak self] in
            // USB takes over from Wi-Fi, but never interrupts an existing USB session.
            MainActor.assumeIsolated { self?.clientTransport != .usb }
        }
        usb.onChannel = { [weak self] channel, device in
            MainActor.assumeIsolated { self?.accept(channel, transport: .usb, usbDevice: device.id) }
        }
        usb.start()
    }

    func disconnect() {
        client?.cancel()
    }

    /// Invalidates the old code: phones paired with it must enter the new one.
    func resetPairingCode() {
        pairingCode = Pairing.makeCode()
        UserDefaults.standard.set(pairingCode, forKey: Self.pairingCodeKey)
        listener?.cancel()
        listener = nil
        startListening()
    }

    func openScreenRecordingSettings() {
        openSettings("Privacy_ScreenCapture")
    }

    func openAccessibilitySettings() {
        openSettings("Privacy_Accessibility")
    }

    // MARK: - Connections

    private func startListening() {
        do {
            let listener = try NWListener(using: Pairing.parameters(code: pairingCode),
                                          on: NWEndpoint.Port(rawValue: Wire.defaultPort)!)
            listener.service = NWListener.Service(name: Host.current().localizedName ?? "Mac", type: Wire.serviceType)
            listener.newConnectionHandler = { [weak self] connection in
                MainActor.assumeIsolated {
                    self?.accept(FramedConnection(connection: connection, queue: .main), transport: .wifi, usbDevice: nil)
                }
            }
            listener.stateUpdateHandler = { [weak self, weak listener] state in
                MainActor.assumeIsolated {
                    guard let self, listener === self.listener else { return }
                    self.listenerChanged(state)
                }
            }
            self.listener = listener
            listener.start(queue: .main)
        } catch {
            status = "Couldn't listen on port \(Wire.defaultPort)"
            log.error("listen failed: \(error, privacy: .public)")
        }
    }

    private func listenerChanged(_ state: NWListener.State) {
        switch state {
        case .ready:
            log.notice("listening on port \(Wire.defaultPort) (TLS-PSK)")
            if client == nil { status = "Waiting for a device" }
        case .failed(let error):
            status = "Network error"
            log.error("listener failed: \(error, privacy: .public)")
        default:
            break
        }
    }

    private func accept(_ channel: MessageChannel, transport: Transport, usbDevice: Int?) {
        if transport == .wifi, clientTransport == .usb {
            log.notice("refusing Wi-Fi connection from \(channel.remoteDescription, privacy: .public): USB session active")
            channel.cancel()
            return
        }
        log.notice("\(transport.rawValue, privacy: .public) connection from \(channel.remoteDescription, privacy: .public)")
        // One client at a time; a new one replaces the old.
        client?.cancel()
        channel.onEvent = { [weak self, weak channel] event in
            MainActor.assumeIsolated {
                guard let self, let channel else { return }
                self.handle(event, from: channel)
            }
        }
        client = channel
        clientTransport = transport
        if let usbDevice { usbDevices[ObjectIdentifier(channel)] = usbDevice }
        status = "Connecting over \(transport.rawValue)…"
        channel.start()
    }

    private func handle(_ event: ChannelEvent, from channel: MessageChannel) {
        if case .closed = event, let id = usbDevices.removeValue(forKey: ObjectIdentifier(channel)) {
            // Lets the watcher reconnect this phone once it wants a connection again.
            usb.channelClosed(deviceID: id)
        }
        guard channel === client else { return }
        switch event {
        case .ready:
            break
        case .message(.hello(let screen)), .message(.screenChanged(let screen)):
            log.notice("client screen \(screen.widthPixels)x\(screen.heightPixels) @\(screen.scale)x \(screen.maxRefreshRate)Hz \(screen.deviceName, privacy: .public)")
            configure(for: screen, client: channel)
        case .message(.pointer(let event)):
            pipeline?.injector.handle(event)
        case .message(.scroll(let event)):
            pipeline?.injector.handle(event)
        case .message(.key(let event)):
            pipeline?.injector.handle(event)
        case .message(.relativePointer(let event)):
            pipeline?.injector.handle(event)
        case .message(.keyframeRequest):
            pipeline?.sendKeyframe()
        case .message:
            break
        case .closed(let error):
            log.notice("client closed: \(String(describing: error), privacy: .public)")
            client = nil
            clientTransport = nil
            tearDown()
            status = "Waiting for a device"
        }
    }

    // MARK: - Pipeline

    private func configure(for screen: ScreenInfo, client: MessageChannel) {
        generation += 1
        let generation = generation
        let (width, height) = Self.pixelSize(for: screen)
        let fps = Self.frameRate(for: screen)

        let previousTask = setupTask
        setupTask = Task { @MainActor in
            await previousTask?.value
            guard generation == self.generation, client === self.client else { return }

            // Same client, display can take the new size: switch modes in place (rotation, fold).
            if let pipeline, pipeline.client === client, pipeline.canResize(toWidth: width, height: height) {
                let started = Date()
                if await pipeline.resize(pixelWidth: width, pixelHeight: height, fps: fps) {
                    log.notice("resized in place to \(width)x\(height) @\(fps) in \(Int(Date().timeIntervalSince(started) * 1000))ms")
                    if generation == self.generation { streaming(screen, width, height, fps) }
                    return
                }
                log.notice("in-place resize failed; recreating the display")
            }

            if let previous = pipeline {
                pipeline = nil
                isStreaming = false
                await previous.stop()
            }
            guard generation == self.generation, client === self.client else { return }

            status = "Setting up display for \(screen.deviceName)…"
            guard let display = VirtualDisplay(name: "Sidecar Mini – \(screen.deviceName)",
                                               pixelWidth: width, pixelHeight: height,
                                               refreshRate: Double(fps), maxPixelSide: Self.maxPixelSide) else {
                log.error("virtual display creation failed for \(width)x\(height)")
                fail("Couldn't create the virtual display")
                return
            }
            let hiDPI = await display.selectHiDPIMode()
            log.notice("virtual display \(display.displayID) \(width)x\(height) px hiDPI=\(hiDPI) refresh=\(display.currentRefreshRate)")

            let pipeline = Pipeline(display: display, client: client, fps: fps)
            do {
                try await pipeline.start()
            } catch {
                log.error("pipeline start failed: \(error, privacy: .public)")
                await pipeline.stop()
                fail("Couldn't start streaming: \(error.localizedDescription)")
                return
            }
            guard client === self.client else {
                await pipeline.stop()
                return
            }
            // Keep it even if a newer size arrived meanwhile: the next setup resizes it in place.
            self.pipeline = pipeline
            arranger.movableID = display.displayID
            if generation == self.generation { streaming(screen, width, height, fps) }
        }
    }

    private func streaming(_ screen: ScreenInfo, _ width: Int, _ height: Int, _ fps: Int) {
        isStreaming = true
        status = "Streaming to \(screen.deviceName) over \(clientTransport?.rawValue ?? "?")"
        detail = "\(width / 2)×\(height / 2) pt (\(width)×\(height) px) · \(fps) fps"
    }

    private func tearDown() {
        generation += 1
        isStreaming = false
        detail = nil
        arranger.movableID = nil
        let previousTask = setupTask
        setupTask = Task { @MainActor in
            await previousTask?.value
            if let previous = pipeline {
                pipeline = nil
                await previous.stop()
            }
        }
    }

    private func fail(_ message: String) {
        status = message
        client?.cancel()
    }

    private func logStats() {
        guard let pipeline else { return }
        let stats = pipeline.takeStats()
        log.notice("stats: \(Double(stats.frames) / 5, format: .fixed(precision: 1)) fps sent, \(Double(stats.bytes) * 8 / 5 / 1_000_000, format: .fixed(precision: 1)) Mbps, \(stats.dropped) dropped, display \(pipeline.refreshRate, format: .fixed(precision: 0)) Hz, \(pipeline.pixelWidth)x\(pipeline.pixelHeight) over \(self.clientTransport?.rawValue ?? "?", privacy: .public)")
    }

    /// The client's pixel size, capped and rounded to even numbers (H.264 and 2x HiDPI both need that).
    static func pixelSize(for screen: ScreenInfo) -> (Int, Int) {
        let width = Double(max(screen.widthPixels, 320))
        let height = Double(max(screen.heightPixels, 320))
        let scale = min(1, Double(maxPixelSide) / max(width, height))
        return (Int(width * scale) & ~1, Int(height * scale) & ~1)
    }

    /// Match the client's screen (120 Hz ProMotion phones get 120), within what we can encode.
    static func frameRate(for screen: ScreenInfo) -> Int {
        min(max(screen.maxRefreshRate, 30), 120)
    }

    // MARK: - Permissions

    private func refreshPermissions() {
        hasScreenRecording = CGPreflightScreenCaptureAccess()
        hasAccessibility = InputInjector.isTrusted(prompt: false)
    }

    private func openSettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
}
