import AVFoundation

/// The one place that decides how the phone's audio session is set up. The app has a single
/// audio session and three users of it: the silence that keeps the connection alive in the
/// background (`BackgroundAudio`), the Mac's sound (`MacSoundPlayer`) and dictation's
/// microphone (`AppleRecogniser`). Each asks here before it starts, so none of them sets the
/// session up in a way that stops another.
///
/// While dictation listens the session records and plays, mixed with other apps' sound and
/// with the loudspeaker as its output, so the Mac's sound goes on from where it was. At every
/// other time it only plays, mixed with other apps' sound, as it did before dictation.
///
/// UNVERIFIED on a real iPhone: that the Mac's sound and the background connection carry on
/// while dictation listens and after it stops (device-checklist.md). The simulator check's
/// stand-in recogniser touches no audio.
enum PhoneAudio {
    private static let lock = NSLock()
    /// Whether dictation is listening through the microphone. Guarded by `lock`: the Mac's
    /// sound player asks on a queue of its own.
    private static var listening = false

    /// Sets the session up for what the app does now. A session already set up that way is
    /// left alone.
    static func setCategory() throws {
        let audio = AVAudioSession.sharedInstance()
        let records = lock.withLock { listening }
        let category: AVAudioSession.Category = records ? .playAndRecord : .playback
        // With Bluetooth headphones on, the Mac's sound stays in them while the phone's own
        // microphone listens (`.allowBluetoothA2DP`); without that option iOS would move it to
        // the loudspeaker. UNVERIFIED on a real iPhone.
        let options: AVAudioSession.CategoryOptions = records ? [.mixWithOthers, .defaultToSpeaker, .allowBluetoothA2DP]
            : .mixWithOthers
        guard audio.category != category || audio.categoryOptions != options else { return }
        try audio.setCategory(category, options: options)
    }

    /// Dictation is about to listen: the session records as well as plays from here on, and
    /// is switched on.
    static func beginListening() throws {
        lock.withLock { listening = true }
        do {
            try setCategory()
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            lock.withLock { listening = false }
            try? setCategory()
            throw error
        }
    }

    /// Dictation stopped listening: the session only plays again. `othersPlay`: the Mac's
    /// sound or the background silence is using the session, which then stays switched on.
    /// Switching it off would stop them too.
    static func endListening(othersPlay: Bool) {
        lock.withLock { listening = false }
        if !othersPlay {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        try? setCategory()
    }
}
