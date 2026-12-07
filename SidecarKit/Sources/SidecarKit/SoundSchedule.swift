import Foundation

/// The clock the phone times sound on: seconds since the device started, not counting sleep.
/// It never jumps, and it is the clock the phone's sound player counts in ("host time").
public enum SoundClock {
    public static var now: Double {
        Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000_000
    }
}

/// Decides when the phone plays each stretch of the Mac's sound, so the sound stays in step
/// with the picture: at most 90 ms before and at most 185 ms after the picture captured with it
/// (the limits of ITU-R BT.1359). It aims at 60 ms after. Sound that cannot be played inside
/// those limits is skipped, never played late; the picture is never held back for sound.
///
/// All times are seconds on the phone's clock (`SoundClock`), except capture times, which are
/// seconds on the Mac's. It holds no lock of its own: the phone's player uses it from one queue.
///
/// An output slower than about 150 ms, as some wireless headphones are, plays nothing: a sound
/// is already some 30 ms behind its picture when the player can start it (it is sent once its
/// last moment is captured), so with that output's delay added it could only be inside the
/// 185 ms if the picture waited for it.
public struct SoundSchedule {
    /// Sound may reach the output this long before its picture is shown.
    public static let earlyLimit = 0.090
    /// Sound may reach the output this long after its picture is shown.
    public static let lateLimit = 0.185
    /// How long after its picture the rule aims to have a sound reach the output.
    public static let aim = 0.060
    /// A picture older than this no longer says how long the Mac's messages take to arrive.
    public static let pictureAge = 1.0

    public enum Decision: Equatable {
        /// Do not play this sound. `dropsQueued`: first take out the sound already waiting in
        /// the player.
        case skip(dropsQueued: Bool)
        /// Play this sound, starting at `at`. `dropsQueued`: first take out the sound already
        /// waiting in the player. `followsQueue`: `at` is the moment the waiting sound ends, so
        /// the player adds this one to its end with no time of its own, which leaves no gap or
        /// overlap of a single moment between the two.
        case play(at: Double, dropsQueued: Bool, followsQueue: Bool)
    }

    /// A picture that arrived: when the Mac captured it, and how much later than that, on the
    /// phone's clock, it was here (`arrival − captureTime`).
    private struct Picture {
        var captureTime: Double
        var offset: Double
    }

    /// The pictures of the last seconds, oldest first, by capture time.
    private var pictures: [Picture] = []
    private var lastPictureArrival: Double?
    /// The offset a sound gave while no picture arrived, and when.
    private var soundOffset: (offset: Double, setAt: Double)?
    /// When the sound waiting in the player ends; nil when none waits.
    private var queuedUntil: Double?
    /// After waiting sound was taken out for being late, until play resumes (`resumes`).
    private var catchingUp = false
    /// While catching up: how late the sound before this one would have been, played at once.
    private var lateBefore: Double?

    /// How much capture time of pictures is kept, and at most how many.
    private static let history = 2.0
    private static let mostPictures = 1024

    public init() {}

    /// A picture arrived. `captureTime` 0 means the Mac gave it no time, and is ignored.
    public mutating func picture(captureTime: Double, arrival: Double) {
        guard captureTime > 0 else { return }
        // The Mac's capture times only go up; one that does not starts the history again.
        if let last = pictures.last, captureTime <= last.captureTime { pictures.removeAll() }
        pictures.append(Picture(captureTime: captureTime, offset: arrival - captureTime))
        let oldest = captureTime - Self.history
        if let keep = pictures.firstIndex(where: { $0.captureTime >= oldest }), keep > 0 {
            pictures.removeFirst(keep)
        }
        if pictures.count > Self.mostPictures { pictures.removeFirst(pictures.count - Self.mostPictures) }
        lastPictureArrival = arrival
        soundOffset = nil
    }

    /// The sound waiting in the player is gone without this rule having asked for that: the
    /// player stopped, or was started again.
    public mutating func queueWasDropped() {
        queuedUntil = nil
    }

    /// A stretch of sound arrived: `duration` seconds captured from `captureTime` on.
    /// `now` is the earliest moment the player can start it. `outputDelay` is how long the
    /// phone's output takes from the player to the ear.
    ///
    /// `queueEnd` is when the sound waiting in the player really ends, if the player can tell.
    /// Without it the rule counts for itself, adding up the lengths of what it had played; the
    /// player's own word is better, because the output's clock and the phone's drift apart
    /// over an hour of sound, and an output that stalls plays its queue later than counted.
    public mutating func sound(captureTime: Double, duration: Double, now: Double, outputDelay: Double,
                               queueEnd: Double? = nil) -> Decision {
        if let queueEnd { queuedUntil = queueEnd }
        // When the picture captured with this sound's first moment is shown.
        let shown = captureTime + offset(forSoundAt: captureTime, duration: duration, now: now)
        // How long after its picture this sound reaches the output if it starts at `start`.
        func late(_ start: Double) -> Double { start + outputDelay - shown }
        let aimed = shown + Self.aim - outputDelay

        var dropsQueued = false
        if let end = queuedUntil, end > now {
            let appended = late(end)
            if appended > Self.lateLimit {
                // The waiting sound has fallen behind the picture: take it out and catch up.
                dropsQueued = true
                catchingUp = true
                lateBefore = nil
            } else if appended < -Self.earlyLimit {
                // The waiting sound ends too soon for this one: leave a gap before it.
                queuedUntil = aimed + duration
                return .play(at: aimed, dropsQueued: false, followsQueue: false)
            } else {
                queuedUntil = end + duration
                return .play(at: end, dropsQueued: false, followsQueue: true)
            }
        }
        queuedUntil = nil

        // Nothing waits. After falling behind, play resumes only once the sound is caught up
        // (`resumes`), not with the first sound that is just inside the limit.
        let lateNow = late(now)
        if catchingUp {
            let before = lateBefore
            lateBefore = lateNow
            guard Self.resumes(late: lateNow, lateBefore: before, duration: duration, outputDelay: outputDelay) else {
                return .skip(dropsQueued: dropsQueued)
            }
        } else {
            guard lateNow <= Self.lateLimit else { return .skip(dropsQueued: dropsQueued) }
        }
        catchingUp = false
        lateBefore = nil
        let start = max(now, aimed)
        queuedUntil = start + duration
        return .play(at: start, dropsQueued: dropsQueued, followsQueue: false)
    }

    /// After waiting sound was taken out, a sound this late or less, played at once, has room
    /// to spare, and play resumes with it: 40 ms more than the output's own delay, and never
    /// under the aim nor over the limit.
    public static func resumeLimit(outputDelay: Double) -> Double {
        min(lateLimit, max(aim, outputDelay + 0.040))
    }

    /// Whether play resumes, after waiting sound was taken out, with a sound that would be
    /// `late` behind its picture if played at once. `lateBefore` is the same for the sound
    /// before it, nil for the first sound after the drop.
    ///
    /// It never does over the limit, and always does with room to spare (`resumeLimit`). In
    /// between it does once the sound has stopped gaining on the picture. Sound whose pictures
    /// were shown on time and which itself arrives in a pile, as after a stall, gains on them:
    /// each stretch is less late than the one before it by about its own length. Once sound
    /// arrives as the Mac captures it, each is as late as the one before, and that is as
    /// caught up as this Mac's sound gets. How late that is depends on the Mac: a sound is
    /// already its own length and the player's head start behind when it can be played, plus
    /// however much later than the picture the Mac hands it over, which nobody has measured.
    /// Asking for room to spare alone would leave such a Mac's sound off after one stall for
    /// as long as the picture keeps moving, though it played before.
    private static func resumes(late: Double, lateBefore: Double?, duration: Double, outputDelay: Double) -> Bool {
        guard late <= lateLimit else { return false }
        if late <= resumeLimit(outputDelay: outputDelay) { return true }
        guard let lateBefore else { return false }
        return lateBefore - late < duration / 2
    }

    /// How much later than its capture time, on the phone's clock, the picture captured with a
    /// sound is shown.
    ///
    /// While pictures arrive it is read from the picture that was on the Mac's screen when the
    /// sound began: the newest one captured no later than the sound. Reading it from that
    /// picture, not from the newest of all, matters after the link stalls: the pictures that
    /// arrive first after a stall are late, the sound from before the stall belongs to pictures
    /// shown long ago and must be skipped, not played with the late ones.
    ///
    /// With no picture in the last second (a still screen sends none) there is nothing to be in
    /// step with, and the sound's own arrival says how long the Mac's messages take: a sound is
    /// sent when its last moment has been captured.
    private mutating func offset(forSoundAt captureTime: Double, duration: Double, now: Double) -> Double {
        if let arrival = lastPictureArrival, now - arrival <= Self.pictureAge, let oldest = pictures.first {
            return (pictures.last { $0.captureTime <= captureTime } ?? oldest).offset
        }
        if let soundOffset, now - soundOffset.setAt <= Self.pictureAge { return soundOffset.offset }
        let offset = now - (captureTime + duration)
        soundOffset = (offset, now)
        return offset
    }
}
