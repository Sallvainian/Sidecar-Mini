import AVFoundation
import OSLog

private let log = Logger(subsystem: "com.frankcottone.sidecarmini", category: "background")

/// iOS suspends a backgrounded app within seconds, which drops the Mac connection. Playing
/// silence (the "audio" background mode) keeps the app running so the session survives.
/// Mixes with other audio, so music or podcasts keep playing.
final class BackgroundAudio {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()

    init() {
        engine.attach(player)
        let format = engine.mainMixerNode.outputFormat(forBus: 0)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    /// Whether the silence is playing, so the phone's shared audio session must stay active.
    var isRunning: Bool { engine.isRunning }

    func start() {
        guard !engine.isRunning else { return }
        do {
            // Playback, mixed with other apps' sound; `PhoneAudio` decides it for the whole app.
            try PhoneAudio.setCategory()
            try AVAudioSession.sharedInstance().setActive(true)
            let format = engine.mainMixerNode.outputFormat(forBus: 0)
            // A freshly allocated buffer is all zeros: one second of silence, looped.
            guard let silence = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(format.sampleRate)) else { return }
            silence.frameLength = silence.frameCapacity
            try engine.start()
            player.scheduleBuffer(silence, at: nil, options: .loops)
            player.play()
            log.notice("keeping the connection alive in the background")
        } catch {
            log.error("background audio failed: \(error, privacy: .public)")
        }
    }

    /// `keepSessionActive`: the Mac's sound is playing (`MacSoundPlayer`). Letting go of the
    /// phone's shared audio session would stop that player too, so only the silence stops.
    func stop(keepSessionActive: Bool = false) {
        guard engine.isRunning else { return }
        player.stop()
        engine.stop()
        guard !keepSessionActive else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
