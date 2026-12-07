import AVFoundation
import OSLog
import SidecarKit
import SwiftUI

private let log = Logger(subsystem: "com.frankcottone.sidecarmini", category: "sound")

/// Plays the Mac's sound for the session on screen. The Mac sends it in stretches of about
/// 20 ms (`SoundFrame`); `SoundSchedule` decides when each is played so it stays in step with
/// the picture, and this class does what the rule says with an `AVAudioEngine` player.
///
/// It starts with the first sound, not with the session: a Mac with Share sound off, or an
/// older Mac app, sends none, and then nothing here runs. If iOS stops the player (a phone
/// call, another output) the next sound starts it again. Whatever fails here costs the sound
/// and nothing else: the picture and the session go on.
///
/// The sound is played like the silence that keeps the app alive in the background
/// (`BackgroundAudio`): in the category the silent switch does not mute, mixed with other apps'
/// sound, and it goes on while the app is in the background.
///
/// Sounds and pictures arrive on each session's own queue; `follow` and `stop` are called on
/// the main queue. The work is done on a queue of this class's own, so that starting the player,
/// which can take a moment, never holds up a session's queue and with it the picture.
final class MacSoundPlayer: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    /// `SoundFrame`'s sound as the player takes it: 48 kHz, one run of decimal numbers an ear.
    private let format = AVAudioFormat(standardFormatWithSampleRate: Double(SoundFrame.sampleRate),
                                       channels: AVAudioChannelCount(SoundFrame.channels))
    private let queue = DispatchQueue(label: "sidecarmini.sound", qos: .userInteractive)

    /// Guards `current` and `running`, which the main queue and the sessions' queues read.
    private let lock = NSLock()
    /// The session on screen: sound and pictures from any other are ignored.
    private var current: ObjectIdentifier?
    private var running = false

    // Touched only on `queue`.
    private var schedule = SoundSchedule()
    /// Where the sound waiting in the player ends, counted in the player's own moments of
    /// sound since it last started. Nil when nothing waits or the player could not say where
    /// it was.
    private var queueEndSample: Double?
    private var outputDelay = 0.0
    private var outputDelayReadAt = -Double.infinity
    private var lastFailedStart = -Double.infinity

    /// A sound is never asked to start sooner than this from now: the player hands sound to
    /// the output a few milliseconds ahead, and a start time already past cannot be kept.
    private static let lead = 0.010
    /// A sound that has waited on `queue` longer than this since it arrived is not played:
    /// the player was busy starting, and the sound is old by now.
    private static let longestWait = 0.050

    init() {
        engine.attach(player)
        if let format { engine.connect(player, to: engine.mainMixerNode, format: format) }
    }

    /// Whether the player is running, so the phone's shared audio session must stay active.
    var isPlaying: Bool { lock.withLock { running } }

    /// Names the session on screen. Sound still waiting from the one before is dropped.
    func follow(_ session: ObjectIdentifier) {
        lock.withLock { current = session }
        queue.async { [self] in
            schedule = SoundSchedule()
            flush()
            #if targetEnvironment(simulator)
            measureLock.withLock { frames.removeAll() }
            #endif
        }
    }

    /// The session ended: stops the player and lets go of the phone's audio session.
    func stop() {
        lock.withLock {
            current = nil
            running = false
        }
        queue.async { [self] in
            schedule = SoundSchedule()
            queueEndSample = nil
            let wasRunning = engine.isRunning
            player.stop()
            engine.stop()
            lock.withLock { running = false }
            // Only what this player made active; without sound it has touched nothing.
            if wasRunning {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    /// A picture arrived, with the capture time the Mac gave it. Called on the session's queue.
    func picture(captureTime: UInt64, from session: ObjectIdentifier) {
        let arrival = SoundClock.now
        guard lock.withLock({ current == session }) else { return }
        queue.async { [self] in
            let seconds = Double(captureTime) / 1_000_000_000
            schedule.picture(captureTime: seconds, arrival: arrival)
            #if targetEnvironment(simulator)
            if Self.isMeasured, captureTime != 0 {
                measureLock.withLock {
                    frames.append(SoundReading.Frame(captureTime: seconds, arrival: arrival))
                    if frames.count > Self.mostFrames { frames.removeFirst(frames.count - Self.mostFrames) }
                }
            }
            #endif
        }
    }

    /// A stretch of the Mac's sound arrived. Called on the session's queue.
    func sound(_ frame: SoundFrame, from session: ObjectIdentifier) {
        let arrival = SoundClock.now
        guard lock.withLock({ current == session }) else { return }
        queue.async { [self] in play(frame, from: session, arrivedAt: arrival) }
    }

    // MARK: - On `queue`

    private func play(_ frame: SoundFrame, from session: ObjectIdentifier, arrivedAt arrival: Double) {
        let count = frame.sampleCount
        guard let format, count > 0, lock.withLock({ current == session }), ensureRunning(for: session) else { return }
        let now = SoundClock.now
        // Starting the player can take a few tenths of a second, and the sounds that arrived
        // meanwhile waited here. With no picture to time them against, the rule would take
        // the first of them as just arrived and play the whole stream that much late.
        guard now - arrival <= Self.longestWait else { return }
        if now - outputDelayReadAt >= 1 {
            outputDelay = AVAudioSession.sharedInstance().outputLatency
            outputDelayReadAt = now
            #if targetEnvironment(simulator)
            measureLock.withLock { measuredOutputDelay = outputDelay }
            #endif
        }
        let position = position()
        // When the waiting sound really ends, by the player's own count. One more than two
        // seconds from now is no queue's end: then the rule counts for itself.
        let queueEnd = queueEndSample.flatMap { end in position.map { $0.host + (end - $0.sample) / $0.rate } }
            .flatMap { abs($0 - now) < 2 ? $0 : nil }
        let decision = schedule.sound(captureTime: Double(frame.captureTime) / 1_000_000_000, duration: frame.duration,
                                      now: now + Self.lead, outputDelay: outputDelay, queueEnd: queueEnd)
        switch decision {
        case .skip(let dropsQueued):
            if dropsQueued { flush() }
        case .play(let at, let dropsQueued, let followsQueue):
            if dropsQueued { flush() }
            guard engine.isRunning,
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
                  let channels = buffer.floatChannelData else {
                schedule.queueWasDropped()
                return
            }
            buffer.frameLength = AVAudioFrameCount(SoundSamples.decode(frame.pcm, left: channels[0], right: channels[1],
                                                                       capacity: count))
            if followsQueue {
                // No time of its own: the player adds it to the end of what waits, to the moment.
                player.scheduleBuffer(buffer, at: nil)
                // Without a count of its own yet (the player could not say where it was when
                // the queue began), it starts from where the rule says the queue ends.
                queueEndSample = queueEndSample.map { $0 + Double(count) }
                    ?? position.map { $0.sample + (at - $0.host) * $0.rate + Double(count) }
            } else {
                player.scheduleBuffer(buffer, at: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: at)))
                // Where that start lies in the player's own count, to say later where the queue ends.
                queueEndSample = (dropsQueued ? self.position() : position).map {
                    $0.sample + (at - $0.host) * $0.rate + Double(count)
                }
            }
        }
    }

    /// Where the player is: a moment on the phone's clock, and the player's own count of
    /// moments of sound at it. Nil when the player cannot say.
    private func position() -> (host: Double, sample: Double, rate: Double)? {
        guard engine.isRunning, player.isPlaying,
              let rendered = player.lastRenderTime, rendered.isHostTimeValid, rendered.isSampleTimeValid,
              let played = player.playerTime(forNodeTime: rendered), played.isSampleTimeValid, played.sampleRate > 0 else {
            return nil
        }
        return (AVAudioTime.seconds(forHostTime: rendered.hostTime), Double(played.sampleTime), played.sampleRate)
    }

    /// Takes out the sound waiting in the player. The player goes on, ready for the next.
    private func flush() {
        queueEndSample = nil
        guard engine.isRunning else { return }
        player.stop()
        player.play()
    }

    /// Starts the player if it is not running: on the first sound, and again after iOS stopped
    /// it. A start that fails is tried again a second later, not with every sound.
    private func ensureRunning(for session: ObjectIdentifier) -> Bool {
        if engine.isRunning {
            if !player.isPlaying { player.play() }
            return true
        }
        let now = SoundClock.now
        guard now - lastFailedStart >= 1 else { return false }
        do {
            let audio = AVAudioSession.sharedInstance()
            // Playback, mixed with other apps' sound, or recording too while dictation
            // listens: `PhoneAudio` decides it for the whole app, so starting here never
            // takes the microphone from dictation.
            try PhoneAudio.setCategory()
            try audio.setActive(true)
            // What waited when iOS stopped the player is old by now.
            player.stop()
            schedule.queueWasDropped()
            queueEndSample = nil
            #if targetEnvironment(simulator)
            measureOutput()
            #endif
            try engine.start()
            player.play()
            outputDelayReadAt = -.infinity
            // The session may have ended while this started.
            let stillCurrent = lock.withLock {
                running = current == session
                return running
            }
            if !stillCurrent {
                player.stop()
                engine.stop()
                try? audio.setActive(false, options: .notifyOthersOnDeactivation)
                return false
            }
            log.notice("playing the Mac's sound")
            return true
        } catch {
            lastFailedStart = now
            lock.withLock { running = false }
            log.error("couldn't start the Mac's sound: \(error, privacy: .public)")
            return false
        }
    }

    // MARK: - The simulator check's measurement

    #if targetEnvironment(simulator)
    /// The simulator check (PhoneSimTests) launches the app with this set for its sound tests.
    /// Then the sound this player hands to the output is measured (`ToneProbe`) and published
    /// on an invisible view, `sound-reading`. Never compiled for a real phone.
    static let isMeasured = ProcessInfo.processInfo.environment["SIDECAR_TEST_SOUND"] != nil
    private static let mostFrames = 64
    private static let mostOnsets = 64
    /// Five minutes of tenths of a second.
    private static let mostWindows = 3000

    /// Guards the six properties below, which the output's own thread, `queue` and the main
    /// queue touch.
    private let measureLock = NSLock()
    private var probe: ToneProbe?
    private var frames: [SoundReading.Frame] = []
    private var measuredOutputDelay = 0.0
    private var isMeasuring = false
    /// How many moments of sound a second the output was last handed; 0 before the first.
    private var measuredRate = 0.0
    /// The same as the mixer gave it before the engine started.
    private var rateBeforeStart = 0.0

    /// Listens to what the player's mixer hands to the output. Called on `queue`, once.
    private func measureOutput() {
        guard Self.isMeasured, !measureLock.withLock({ isMeasuring }) else { return }
        let mixer = engine.mainMixerNode
        let format = mixer.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            log.error("the simulator has no sound output to measure")
            return
        }
        measureLock.withLock {
            isMeasuring = true
            rateBeforeStart = format.sampleRate
        }
        // The tap takes the mixer's sound as it comes, and the probe is told the rate of each
        // stretch it is handed. The mixer's format as read here, before the engine has
        // started, is not used for either: on GitHub's simulator every tenth of a second read
        // "no tone" while the tone's starts were found, about two seconds apart as sent (run
        // 47722540309), which is what a probe told another rate than its sound's reads.
        mixer.installTap(onBus: 0, bufferSize: 4096, format: nil) { [weak self] buffer, when in
            let rate = buffer.format.sampleRate
            guard let self, let channels = buffer.floatChannelData, buffer.frameLength > 0, rate > 0 else { return }
            let length = Double(buffer.frameLength) / rate
            // The moment the output is handed this sound, on the phone's clock. Without one
            // from the player: it has just been handed over.
            let now = SoundClock.now
            var time = now - length
            if when.isHostTimeValid {
                let stamped = AVAudioTime.seconds(forHostTime: when.hostTime)
                if abs(stamped - now) < 1 { time = stamped }
            }
            let samples = UnsafeBufferPointer(start: channels[0], count: Int(buffer.frameLength))
            self.measureLock.withLock {
                // A probe measures one rate: an output that changes its rate starts a new one.
                if self.probe?.sampleRate != rate { self.probe = ToneProbe(sampleRate: rate) }
                self.measuredRate = rate
                self.probe?.add(samples, at: time)
            }
        }
    }

    /// The line the simulator check reads (`SoundReading`), and after it, for whoever reads a
    /// failed run, the rate of the sound the output was handed and the rate the mixer gave
    /// before the engine started: `rate=48000;before=44100;`. `SoundReading` passes over a
    /// part it does not know.
    func reading() -> String {
        let audio = AVAudioSession.sharedInstance()
        let category = audio.category.rawValue.replacingOccurrences(of: "AVAudioSessionCategory", with: "").lowercased()
        let mixes = audio.categoryOptions.contains(.mixWithOthers)
        return measureLock.withLock {
            let marks = probe?.marks ?? []
            let kept = marks.suffix(Self.mostWindows)
            let first = (probe?.firstWindow ?? 0) + marks.count - kept.count
            return SoundReading(now: SoundClock.now, category: category, mixes: mixes, outputDelay: measuredOutputDelay,
                                firstWindow: first, tone: String(kept.map(\.rawValue)), frames: frames,
                                onsets: (probe?.onsets ?? []).suffix(Self.mostOnsets).map { $0 + measuredOutputDelay }).line
                + "rate=\(Int(measuredRate.rounded()));before=\(Int(rateBeforeStart.rounded()));"
        }
    }
    #endif
}

#if targetEnvironment(simulator)
/// An invisible view whose value the simulator check reads: what the Mac's sound player handed
/// to the output (`MacSoundPlayer.reading`), refreshed four times a second. Never compiled for a
/// real phone, and only on screen when the check asked for it (`MacSoundPlayer.isMeasured`).
struct SoundReadingView: UIViewRepresentable {
    let player: MacSoundPlayer

    final class Coordinator {
        var timer: Timer?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "sound-reading"
        view.accessibilityValue = player.reading()
        context.coordinator.timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak view, player] _ in
            MainActor.assumeIsolated {
                view?.accessibilityValue = player.reading()
            }
        }
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {}

    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) {
        coordinator.timer?.invalidate()
    }
}
#endif
