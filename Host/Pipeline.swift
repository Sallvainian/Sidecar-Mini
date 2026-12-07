import CoreMedia
import OSLog
import SidecarKit

/// One streaming session's worth of machinery: virtual display → capture → encoder → client,
/// and beside the picture the Mac's sound: capture → client, while Share sound is on.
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
    /// Called on the main queue, once, when this Mac turns out unable to capture its sound. The
    /// picture goes on.
    var onSoundCaptureFailed: (() -> Void)?

    private var display: VirtualDisplay?
    private let capture = ScreenCapture()
    /// The encoder fed by capture; touched only on `capture.queue`.
    private var encoder: H264Encoder?
    /// Most recent frame, re-encoded as a keyframe when a client asks and the screen is idle
    /// (ScreenCaptureKit sends nothing while nothing changes). Touched only on `capture.queue`.
    private var lastFrame: CVPixelBuffer?

    // Touched from encoder callback threads.
    private let lock = NSLock()
    /// Which encoder's frames are sent, and whether they are being dropped until a keyframe.
    private var dropper = FrameDropper()
    private var stats = Stats()
    /// Whether each stretch of captured sound is sent: the Share sound switch, whether sound
    /// can be captured at all, and the client's backlog.
    private var soundRule: SoundSendRule
    /// Set by `stop()`, so a capture error that follows our own stop isn't reported as a failure.
    private var isStopped = false

    init(display: VirtualDisplay, client: MessageChannel, fps: Int, shareSound: Bool) {
        self.soundRule = SoundSendRule(shareSound: shareSound)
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
        capture.onSound = { [weak self] sampleBuffer in
            self?.send(sound: sampleBuffer)
        }
        capture.onSoundLost = { [weak self] in
            self?.soundCaptureDidFail()
        }
        try await capture.start(displayID: displayID, pixelWidth: pixelWidth, pixelHeight: pixelHeight, fps: fps)
        if !capture.capturesSound { soundCaptureDidFail() }
    }

    /// The Share sound switch. Off: the next stretch of sound and all after it are not sent.
    /// On: the next one is. Capture goes on either way, so neither takes a restart.
    func setShareSound(_ on: Bool) {
        lock.withLock { soundRule.shareSound = on }
    }

    /// Whether this Mac turned out unable to capture its sound; the picture goes on without.
    var soundCaptureFailed: Bool {
        lock.withLock { soundRule.captureFailed }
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
        let encoder = try H264Encoder(width: pixelWidth, height: pixelHeight, fps: fps, bitrate: DisplaySizing.bitrate(fps: fps))
        let id = ObjectIdentifier(encoder)
        lock.lock()
        dropper.activate(id)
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
        return dropper.isActive(id)
    }

    private func send(_ frame: VideoFrame, from id: ObjectIdentifier, encoder: H264Encoder?) {
        lock.lock()
        let decision = dropper.decide(from: id, isKeyframe: frame.isKeyframe, pendingBytes: client.pendingBytes)
        switch decision {
        case .ignore:
            lock.unlock()
            return
        case .drop(let requestKeyframe):
            if requestKeyframe { encoder?.requestKeyframe() }
            stats.dropped += 1
        case .send:
            stats.frames += 1
            stats.bytes += frame.data.count
        }
        lock.unlock()
        if decision == .send { client.send(.videoFrame(frame)) }
    }

    /// Sends a stretch of the Mac's sound, as it comes from capture, when the rule says so.
    /// Called on `capture.queue`. Whatever goes wrong here costs that sound and nothing else.
    private func send(sound sampleBuffer: CMSampleBuffer) {
        // A buffer that does not say what format it is in is left out, and nothing more.
        guard let format = sampleBuffer.formatDescription?.audioStreamBasicDescription else { return }
        // `SoundFrame` carries one format, and nothing here converts rates: sound that says it
        // is not 48 kHz decimal numbers is sound this Mac cannot capture for the phone.
        guard format.mFormatID == kAudioFormatLinearPCM,
              format.mFormatFlags & kAudioFormatFlagIsFloat != 0,
              format.mFormatFlags & kAudioFormatFlagIsBigEndian == 0,
              format.mBitsPerChannel == 32,
              format.mSampleRate == Double(SoundFrame.sampleRate),
              format.mChannelsPerFrame == 1 || format.mChannelsPerFrame == 2 else {
            soundCaptureDidFail()
            return
        }
        guard lock.withLock({ soundRule.sends(pendingBytes: client.pendingBytes) }) else { return }
        // The same clock and unit as `H264Encoder` gives a frame. Sound with no time cannot be
        // played in step with the picture, so it is not sent.
        let time = sampleBuffer.presentationTimeStamp
        guard time.isValid, time.seconds > 0, sampleBuffer.numSamples > 0 else { return }
        let isOneRun = format.mChannelsPerFrame == 1 || format.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0
        let pcm = try? sampleBuffer.withAudioBufferList { buffers, _ -> Data? in
            func samples(_ buffer: AudioBuffer) -> UnsafeBufferPointer<Float>? {
                guard let data = buffer.mData else { return nil }
                return UnsafeBufferPointer(start: data.assumingMemoryBound(to: Float.self),
                                           count: Int(buffer.mDataByteSize) / MemoryLayout<Float>.size)
            }
            if isOneRun {
                guard let first = buffers.first, let run = samples(first) else { return nil }
                // One channel goes to both ears.
                return format.mChannelsPerFrame == 1 ? SoundSamples.pcm(left: run, right: run) : SoundSamples.pcm(interleaved: run)
            }
            guard buffers.count >= 2, let left = samples(buffers[0]), let right = samples(buffers[1]) else { return nil }
            return SoundSamples.pcm(left: left, right: right)
        }
        guard let pcm, !pcm.isEmpty else { return }
        client.send(.sound(SoundFrame(captureTime: UInt64(time.seconds * 1_000_000_000), pcm: pcm)))
    }

    private func soundCaptureDidFail() {
        let isFirst = lock.withLock {
            defer { soundRule.captureDidFail() }
            return !soundRule.captureFailed
        }
        guard isFirst else { return }
        log.error("this Mac can't capture its sound; the picture goes on without")
        DispatchQueue.main.async { [weak self] in
            self?.onSoundCaptureFailed?()
        }
    }
}
