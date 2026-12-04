import CoreMedia
import OSLog
import SidecarKit

/// One streaming session's worth of machinery: virtual display → capture → encoder → client.
final class Pipeline {
    struct Stats {
        var frames = 0
        var bytes = 0
        var dropped = 0
    }

    let displayID: CGDirectDisplayID
    let injector: InputInjector
    let client: MessageChannel
    private(set) var pixelWidth: Int
    private(set) var pixelHeight: Int
    private(set) var fps: Int
    /// Called on the main queue when capture ends by itself with an error — never for `stop()`.
    var onCaptureStopped: ((Error) -> Void)?

    private var display: VirtualDisplay?
    private let capture = ScreenCapture()
    /// The encoder fed by capture; touched only on `capture.queue`.
    private var encoder: H264Encoder?
    /// Most recent frame, re-encoded as a keyframe when a client asks and the screen is idle
    /// (ScreenCaptureKit sends nothing while nothing changes). Touched only on `capture.queue`.
    private var lastFrame: CVPixelBuffer?

    // Touched from encoder callback threads.
    private let lock = NSLock()
    private var activeEncoder: ObjectIdentifier?
    /// After dropping a frame, later frames can't be decoded until the next keyframe.
    private var droppingUntilKeyframe = false
    private var stats = Stats()
    /// Set by `stop()`, so a capture error that follows our own stop isn't reported as a failure.
    private var isStopped = false

    /// Unsent bytes above which we drop video rather than queue it (adds latency otherwise).
    private static let backlogLimit = 1_500_000

    static func bitrate(fps: Int) -> Int {
        fps > 60 ? 30_000_000 : 20_000_000
    }

    init(display: VirtualDisplay, client: MessageChannel, fps: Int) {
        self.display = display
        self.displayID = display.displayID
        self.pixelWidth = display.pixelWidth
        self.pixelHeight = display.pixelHeight
        self.fps = fps
        self.client = client
        self.injector = InputInjector(displayID: display.displayID)
        capture.onStop = { [weak self] error in
            // ScreenCaptureKit calls this on a queue of its own.
            guard let self else { return }
            DispatchQueue.main.async {
                guard !self.lock.withLock({ self.isStopped }) else { return }
                self.onCaptureStopped?(error)
            }
        }
    }

    func start() async throws {
        let encoder = try makeEncoder()
        capture.queue.sync { self.encoder = encoder }
        capture.onFrame = { [weak self] pixelBuffer, time in
            guard let self else { return }
            self.lastFrame = pixelBuffer
            self.encoder?.encode(pixelBuffer, at: time)
        }
        try await capture.start(displayID: displayID, pixelWidth: pixelWidth, pixelHeight: pixelHeight, fps: fps)
    }

    func canResize(toWidth width: Int, height: Int) -> Bool {
        display?.canResize(toWidth: width, height: height) ?? false
    }

    /// Switches size/frame rate in place: same display, same capture stream, new encoder.
    func resize(pixelWidth: Int, pixelHeight: Int, fps: Int) async -> Bool {
        let started = Date()
        guard let display,
              await display.resize(pixelWidth: pixelWidth, pixelHeight: pixelHeight, refreshRate: Double(fps)) else {
            return false
        }
        let displayDone = Date()
        defer {
            log.notice("resize timing: display \(Int(displayDone.timeIntervalSince(started) * 1000))ms, capture \(Int(Date().timeIntervalSince(displayDone) * 1000))ms")
        }
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.fps = fps
        do {
            let encoder = try makeEncoder()
            try await capture.update(displayID: displayID, pixelWidth: pixelWidth, pixelHeight: pixelHeight, fps: fps)
            capture.queue.sync {
                self.encoder = encoder
                self.lastFrame = nil
            }
            return true
        } catch {
            log.error("in-place resize failed: \(error, privacy: .public)")
            return false
        }
    }

    /// Stops capture and removes the virtual display from macOS.
    func stop() async {
        lock.withLock { isStopped = true }
        await capture.stop()
        capture.queue.sync { encoder = nil }
        display = nil
    }

    func sendKeyframe() {
        capture.queue.async { [weak self] in
            guard let self, let encoder = self.encoder else { return }
            encoder.requestKeyframe()
            if let frame = self.lastFrame {
                encoder.encode(frame, at: CMClockGetTime(CMClockGetHostTimeClock()))
            }
        }
    }

    /// Counters since the last call.
    func takeStats() -> Stats {
        lock.lock(); defer { lock.unlock() }
        let current = stats
        stats = Stats()
        return current
    }

    var refreshRate: Double { display?.currentRefreshRate ?? 0 }

    private func makeEncoder() throws -> H264Encoder {
        let encoder = try H264Encoder(width: pixelWidth, height: pixelHeight, fps: fps, bitrate: Self.bitrate(fps: fps))
        let id = ObjectIdentifier(encoder)
        lock.lock()
        activeEncoder = id
        droppingUntilKeyframe = false
        lock.unlock()
        encoder.onFormat = { [weak self] format in
            guard let self, self.isActive(id) else { return }
            self.client.send(.videoFormat(format))
        }
        encoder.onFrame = { [weak self, weak encoder] frame in
            self?.send(frame, from: id, encoder: encoder)
        }
        return encoder
    }

    private func isActive(_ id: ObjectIdentifier) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return activeEncoder == id
    }

    private func send(_ frame: VideoFrame, from id: ObjectIdentifier, encoder: H264Encoder?) {
        lock.lock()
        // Frames still draining from a replaced encoder belong to the old size; never send them.
        guard activeEncoder == id else { lock.unlock(); return }
        var drop = false
        if frame.isKeyframe {
            droppingUntilKeyframe = false
        } else if droppingUntilKeyframe || client.pendingBytes > Self.backlogLimit {
            drop = true
            if !droppingUntilKeyframe {
                droppingUntilKeyframe = true
                encoder?.requestKeyframe()
            }
        }
        if drop {
            stats.dropped += 1
        } else {
            stats.frames += 1
            stats.bytes += frame.data.count
        }
        lock.unlock()
        if !drop { client.send(.videoFrame(frame)) }
    }
}
