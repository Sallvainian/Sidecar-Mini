import CoreMedia
import OSLog
import SidecarKit

/// One streaming session's worth of machinery: virtual display → capture → encoder → client,
/// and beside the picture the Mac's sound: capture → client, while Share sound is on.
///
/// While All Displays is the choice the one picture has two sources: the phone display's
/// frames go to `AllDisplaysPicture` with those of every other Mac screen, and the frames it
/// draws go to the encoder. The stream, its size and the sound stay as they are.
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
    /// The phone display's own most recent frame, whatever is being encoded: what All Displays
    /// starts from, and what is shown again when it stops. Touched only on `capture.queue`.
    private var displayFrame: CVPixelBuffer?
    /// All Displays: draws every Mac screen into the frames that are encoded; nil while the
    /// phone display's frames are encoded as they come. Touched only on `capture.queue`.
    private var allDisplaysPicture: AllDisplaysPicture?
    /// All Displays: the streams of the Mac's other screens.
    @MainActor private var otherScreens: OtherScreenStreams?
    /// The layout every Mac screen is being drawn by; nil while the Mac draws the phone's
    /// display alone. The input injector maps touches by the same layout.
    @MainActor private(set) var allDisplaysLayout: AllDisplaysLayout?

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
            self.displayFrame = pixelBuffer
            if let picture = self.allDisplaysPicture {
                // All Displays: the phone's display is one screen of the picture drawn there.
                picture.setFrame(pixelBuffer, for: self.displayID)
                return
            }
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
            // All Displays: the picture has a new size, so every screen has a new place in it.
            // The drawing changes size together with the encoder.
            let layout = currentLayout()
            capture.queue.sync {
                self.encoder = encoder
                self.lastFrame = nil
                self.displayFrame = nil
                self.allDisplaysPicture?.set(layout: layout, fps: fps)
            }
            await followAllDisplays(layout)
            return true
        } catch {
            log.error("in-place resize failed: \(error, privacy: .public)")
            return false
        }
    }

    /// Stops capture and removes the virtual display from macOS.
    func stop() async {
        lock.withLock { isStopped = true }
        await endAllDisplays(showingTheDisplayAgain: false)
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

    // MARK: - All Displays

    /// Whether every Mac screen is being drawn into the phone's picture.
    @MainActor var showsAllDisplays: Bool { allDisplaysLayout != nil }

    /// The part of the Mac the phone's picture stands for, in global screen points: what the
    /// Mac's pointer is placed in when its position is sent to the phone (code 19). While every
    /// Mac screen is drawn into the picture it is the area that picture shows, the black
    /// margins included. Otherwise it is the screen of the display the phone's display copies,
    /// or the phone's display itself when it copies none: the same choice
    /// `InputInjector.bringPointerToDisplay` makes. All of it is asked of macOS with public
    /// calls. UNVERIFIED on a real Mac: no test has a second display or a copy of one.
    @MainActor var pictureFrame: CGRect {
        if let allDisplaysLayout { return allDisplaysLayout.shownArea }
        let mirrored = CGDisplayMirrorsDisplay(displayID)
        return CGDisplayBounds(mirrored == kCGNullDirectDisplay ? displayID : mirrored)
    }

    /// Where every Mac screen sits in a picture of the phone's size, as macOS arranges the
    /// screens now.
    private func currentLayout() -> AllDisplaysLayout {
        AllDisplaysLayout(frames: AllDisplaysPicture.screenFrames(), pictureArea: CGSize(width: pixelWidth, height: pixelHeight))
    }

    /// Starts drawing every Mac screen into the phone's picture: a stream for each other
    /// screen, the phone display's latest frame to begin with, and a new encoder, so the phone
    /// gets the new picture as a fresh keyframe. Throws when macOS lists no screen or a stream
    /// does not start; the phone display's own picture then goes on untouched.
    /// UNVERIFIED on a real Mac.
    @MainActor
    func startAllDisplays() async throws {
        guard allDisplaysLayout == nil else { return }
        let layout = currentLayout()
        guard !layout.screens.isEmpty else { throw AllDisplaysError.noScreens }
        let picture = AllDisplaysPicture(layout: layout, fps: fps, queue: capture.queue)
        let streams = OtherScreenStreams(phoneDisplay: displayID, queue: capture.queue) { [weak picture] screen, frame in
            picture?.setFrame(frame, for: screen)
        }
        let encoder: H264Encoder
        do {
            try await streams.follow(layout, fps: fps)
            // Last, with nothing after it that can fail: from here the old encoder's frames
            // are no longer sent.
            encoder = try makeEncoder()
        } catch {
            await streams.stop()
            throw error
        }
        picture.onFrame = { [weak self] frame, time in
            guard let self else { return }
            self.lastFrame = frame
            self.encoder?.encode(frame, at: time)
        }
        capture.queue.sync {
            self.encoder = encoder
            self.lastFrame = nil
            self.allDisplaysPicture = picture
            // The phone's display may be showing nothing new: its latest frame is drawn at once.
            picture.setFrame(self.displayFrame, for: self.displayID)
            picture.start()
        }
        otherScreens = streams
        allDisplaysLayout = layout
        injector.setAllDisplaysLayout(layout)
        log.notice("drawing every screen: \(layout.screens.count) screens in \(self.pixelWidth)x\(self.pixelHeight)")
    }

    /// Whether the screens are no longer as they are drawn: one was added, removed, moved or
    /// resized, or one is still waiting for its stream.
    @MainActor var screensChanged: Bool {
        guard let allDisplaysLayout else { return false }
        return currentLayout() != allDisplaysLayout || otherScreens?.isWaiting == true
    }

    /// Draws by the screens as macOS arranges them now, when `screensChanged`. If a new
    /// screen's stream does not start, drawing every screen stops and the phone display's own
    /// picture is shown again.
    @MainActor
    func followScreens() async {
        guard screensChanged else { return }
        let layout = currentLayout()
        let fps = fps
        capture.queue.sync { self.allDisplaysPicture?.set(layout: layout, fps: fps) }
        await followAllDisplays(layout)
    }

    /// Makes the other screens' streams, and where touches land, fit a layout the picture is
    /// already drawn by. Nothing while the Mac draws the phone's display alone.
    @MainActor
    private func followAllDisplays(_ layout: AllDisplaysLayout) async {
        guard allDisplaysLayout != nil, let streams = otherScreens else { return }
        // The picture is drawn by this layout already, so touches land by it from now on, not
        // only once the streams fit it.
        injector.setAllDisplaysLayout(layout)
        do {
            guard !layout.screens.isEmpty else { throw AllDisplaysError.noScreens }
            try await streams.follow(layout, fps: fps)
        } catch {
            log.error("couldn't go on drawing every screen: \(error, privacy: .public)")
            await endAllDisplays(showingTheDisplayAgain: true)
            return
        }
        // Asked again every second while a screen waits for its stream: only a change is news.
        if layout != allDisplaysLayout {
            log.notice("drawing every screen anew: \(layout.screens.count) screens in \(self.pixelWidth)x\(self.pixelHeight)")
        }
        allDisplaysLayout = layout
    }

    /// Stops drawing every Mac screen: the phone display's own picture is encoded again, by a
    /// new encoder, starting with its latest frame. Nothing while it was not drawing them.
    @MainActor
    func stopAllDisplays() async {
        await endAllDisplays(showingTheDisplayAgain: true)
    }

    @MainActor
    private func endAllDisplays(showingTheDisplayAgain: Bool) async {
        guard allDisplaysLayout != nil else { return }
        allDisplaysLayout = nil
        injector.setAllDisplaysLayout(nil)
        let streams = otherScreens
        otherScreens = nil
        // When no new encoder can be made the one in use goes on.
        let encoder = showingTheDisplayAgain ? try? makeEncoder() : nil
        capture.queue.sync {
            self.allDisplaysPicture?.stop()
            self.allDisplaysPicture = nil
            guard showingTheDisplayAgain else { return }
            if let encoder { self.encoder = encoder }
            // The phone's display may be showing nothing new: its latest frame goes out at once.
            self.lastFrame = self.displayFrame
            if let frame = self.lastFrame, let encoder = self.encoder {
                encoder.requestKeyframe()
                encoder.encode(frame, at: CMClockGetTime(CMClockGetHostTimeClock()))
            }
        }
        await streams?.stop()
        log.notice("stopped drawing every screen")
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
