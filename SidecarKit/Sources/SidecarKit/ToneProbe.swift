import Foundation

/// Measures the sound a player hands to its output, for the simulator check: for each tenth of
/// a second whether a 1 kHz tone is in it, and each moment sound starts after quiet. The phone
/// app feeds it in simulator builds only (`Phone/MacSoundPlayer.swift`).
///
/// A tone is found with Goertzel's method, which measures how much of a stretch of sound is one
/// given pitch: a window counts as tone when it is loud enough and at least half of its energy
/// is at that pitch. Noise, silence and other pitches are not.
///
/// Times are seconds on any clock that only goes forward; windows are cut at whole tenths of
/// that clock, so two programs on one clock name the same windows.
public struct ToneProbe {
    /// The length of one window, in seconds.
    public static let window = 0.1
    /// A window quieter than this (root mean square, full scale is 1) holds no tone.
    public static let quietLevel = 0.01
    /// The share of a window's energy that must be at the tone's pitch.
    public static let toneShare = 0.5
    /// A moment at least this loud (full scale is 1) is sound, for `onsets`.
    public static let onsetLevel: Float = 0.05
    /// Sound starts "after quiet" when nothing was that loud for this long.
    public static let quietBeforeOnset = 0.1

    public enum Mark: Character {
        case tone = "1"
        case none = "0"
        /// Less than half of the window was measured: the player was not running.
        case noData = "-"
    }

    public let sampleRate: Double
    public let frequency: Double
    /// The number of the first window in `marks`: its start time times ten. Nil until a window
    /// is complete.
    public private(set) var firstWindow: Int?
    /// One mark for each complete window, oldest first. The window still being measured is not
    /// in it.
    public private(set) var marks: [Mark] = []
    /// Each moment sound started after quiet, oldest first.
    public private(set) var onsets: [Double] = []

    private struct Open {
        var index: Int
        var count = 0
        var energy = 0.0
        var s1 = 0.0
        var s2 = 0.0
    }

    private var open: Open?
    private let coefficient: Double
    private var lastLoud: Double?

    /// The most windows and onsets kept; older ones are forgotten.
    private static let mostMarks = 6000
    private static let mostOnsets = 500

    public init(sampleRate: Double, frequency: Double = 1000) {
        self.sampleRate = sampleRate
        self.frequency = frequency
        coefficient = 2 * cos(2 * Double.pi * frequency / sampleRate)
    }

    /// The marks as text, one character a window: 1 tone, 0 none, - no data.
    public var tone: String { String(marks.map(\.rawValue)) }

    /// Adds a stretch of sound whose first moment is at `time`. Stretches must come in order;
    /// time not covered by any stretch counts as not measured.
    public mutating func add(_ samples: UnsafeBufferPointer<Float>, at time: Double) {
        guard sampleRate > 0, time.isFinite else { return }
        var position = 0
        while position < samples.count {
            let moment = time + Double(position) / sampleRate
            // A millionth of a window of room: a time that is a whole tenth, such as 41.4, is
            // not always a whole number of tenths as the computer keeps it, and it belongs to
            // the window it starts.
            let index = Int((moment / Self.window + 0.000_001).rounded(.down))
            // As many moments as lie before the next window starts, and at least one.
            let left = (Double(index + 1) * Self.window - moment) * sampleRate
            let end = min(samples.count, position + max(1, Int(left.rounded(.up))))
            defer { position = end }
            if let current = open, index < current.index { continue }
            if open?.index != index {
                close(before: index)
                open = Open(index: index)
            }
            for at in position..<end {
                let sample = samples[at]
                let value = Double(sample)
                let s0 = value + coefficient * open!.s1 - open!.s2
                open!.s2 = open!.s1
                open!.s1 = s0
                open!.energy += value * value
                if abs(sample) >= Self.onsetLevel {
                    let loudAt = time + Double(at) / sampleRate
                    if lastLoud.map({ loudAt - $0 >= Self.quietBeforeOnset }) ?? true {
                        onsets.append(loudAt)
                        if onsets.count > Self.mostOnsets { onsets.removeFirst(onsets.count - Self.mostOnsets) }
                    }
                    lastLoud = loudAt
                }
            }
            open!.count += end - position
        }
    }

    public mutating func add(_ samples: [Float], at time: Double) {
        samples.withUnsafeBufferPointer { add($0, at: time) }
    }

    /// Marks the open window, and every window between it and `index` as not measured.
    private mutating func close(before index: Int) {
        guard let done = open else { return }
        marks.append(Self.mark(done, sampleRate: sampleRate, coefficient: coefficient))
        let skipped = index - done.index - 1
        if skipped > 0 { marks.append(contentsOf: repeatElement(.noData, count: min(skipped, Self.mostMarks))) }
        if marks.count > Self.mostMarks { marks.removeFirst(marks.count - Self.mostMarks) }
        // The marks now end with the window before `index`.
        firstWindow = index - marks.count
    }

    private static func mark(_ window: Open, sampleRate: Double, coefficient: Double) -> Mark {
        let whole = sampleRate * Self.window
        guard Double(window.count) >= whole / 2, window.count > 0 else { return .noData }
        let count = Double(window.count)
        guard (window.energy / count).squareRoot() >= quietLevel else { return .none }
        // The energy at the tone's pitch, as a share of all the window's energy: 1 for a pure
        // tone that fills the window, and the filled share for one that fills part of it.
        let atPitch = window.s1 * window.s1 + window.s2 * window.s2 - coefficient * window.s1 * window.s2
        return 2 * atPitch / (count * window.energy) >= toneShare ? .tone : .none
    }
}

/// What the phone app's sound player reports to the simulator check, as one line of text on an
/// invisible view: `now=…;category=…;mix=…;delay=…;first=…;tone=…;frames=…;onsets=…;`.
///
/// The phone app writes the line and the test reads it; both are in the simulator, on the
/// Mac's one clock (`SoundClock`), so the test can compare these times with its own.
public struct SoundReading: Equatable {
    public struct Frame: Equatable {
        /// The capture time the Mac gave the picture, in seconds.
        public var captureTime: Double
        /// When it arrived at the phone app.
        public var arrival: Double

        public init(captureTime: Double, arrival: Double) {
            self.captureTime = captureTime
            self.arrival = arrival
        }
    }

    /// When the line was written.
    public var now: Double
    /// The phone's sound category, such as "playback": the one the silent switch does not mute.
    public var category: String
    /// Whether the phone mixes this app's sound with other apps'.
    public var mixes: Bool
    /// How long the phone says its output takes from the player to the ear, in seconds.
    public var outputDelay: Double
    /// The number of the first window in `tone`: its start time times ten.
    public var firstWindow: Int
    /// One character for each tenth of a second, as `ToneProbe.tone`.
    public var tone: String
    /// The pictures that arrived with a capture time, oldest first.
    public var frames: [Frame]
    /// Each moment sound started in the output after quiet: the moment the player rendered it
    /// plus `outputDelay`.
    public var onsets: [Double]

    public init(now: Double, category: String, mixes: Bool, outputDelay: Double, firstWindow: Int, tone: String,
                frames: [Frame], onsets: [Double]) {
        self.now = now
        self.category = category
        self.mixes = mixes
        self.outputDelay = outputDelay
        self.firstWindow = firstWindow
        self.tone = tone
        self.frames = frames
        self.onsets = onsets
    }

    /// The line. Times in `frames` and `onsets` are whole milliseconds; `delay` too.
    public var line: String {
        func ms(_ seconds: Double) -> String { String(Int64((seconds * 1000).rounded())) }
        let frames = frames.map { "\(ms($0.captureTime)):\(ms($0.arrival))" }.joined(separator: ",")
        let onsets = onsets.map(ms).joined(separator: ",")
        return "now=\(String(format: "%.3f", now));category=\(category);mix=\(mixes ? 1 : 0);delay=\(ms(outputDelay));"
            + "first=\(firstWindow);tone=\(tone);frames=\(frames);onsets=\(onsets);"
    }

    /// Reads a line back. Nil when a part is missing or is not what `line` writes.
    public init?(line: String) {
        var parts: [String: String] = [:]
        for part in line.split(separator: ";") {
            guard let equals = part.firstIndex(of: "=") else { return nil }
            parts[String(part[..<equals])] = String(part[part.index(after: equals)...])
        }
        func seconds(_ text: Substring) -> Double? { Int64(text).map { Double($0) / 1000 } }
        guard let now = parts["now"].flatMap(Double.init), let category = parts["category"],
              let mix = parts["mix"], mix == "0" || mix == "1",
              let delay = parts["delay"].flatMap({ seconds(Substring($0)) }),
              let first = parts["first"].flatMap(Int.init), let tone = parts["tone"],
              tone.allSatisfy({ ToneProbe.Mark(rawValue: $0) != nil }),
              let frameText = parts["frames"], let onsetText = parts["onsets"] else { return nil }
        var frames: [Frame] = []
        for pair in frameText.split(separator: ",") {
            let times = pair.split(separator: ":")
            guard times.count == 2, let capture = seconds(times[0]), let arrival = seconds(times[1]) else { return nil }
            frames.append(Frame(captureTime: capture, arrival: arrival))
        }
        var onsets: [Double] = []
        for text in onsetText.split(separator: ",") {
            guard let onset = seconds(text) else { return nil }
            onsets.append(onset)
        }
        self.init(now: now, category: category, mixes: mix == "1", outputDelay: delay, firstWindow: first, tone: tone,
                  frames: frames, onsets: onsets)
    }

    /// The marks of the windows that lie wholly between two times, oldest first. A window the
    /// line does not hold reads as not measured.
    public func marks(from start: Double, to end: Double) -> [ToneProbe.Mark] {
        let all = Array(tone)
        // A tenth of a millisecond of room, so a time that is a whole tenth names its own window.
        let from = Int(((start - 0.0001) / ToneProbe.window).rounded(.up))
        let to = Int(((end + 0.0001) / ToneProbe.window).rounded(.down))
        guard from < to else { return [] }
        return (from..<to).map { index in
            let place = index - firstWindow
            return all.indices.contains(place) ? ToneProbe.Mark(rawValue: all[place]) ?? .noData : .noData
        }
    }

    /// The windows that say whether a second of the Mac's sound was played: those from 0.4 s to
    /// 1.0 s after the Mac began that second at `start`. The first 0.4 s are left out because
    /// the sound takes a moment to arrive and is played up to 185 ms after its picture, so the
    /// start of a second still holds the end of the one before.
    public func marks(ofSecondFrom start: Double) -> [ToneProbe.Mark] {
        marks(from: start + 0.4, to: start + 1.0)
    }

    /// Whether the tone was played through a stretch of time: every window wholly inside it
    /// reads tone, but for one, and there are at least two windows.
    public func hasTone(from start: Double, to end: Double) -> Bool {
        let marks = marks(from: start, to: end)
        return marks.count >= 2 && marks.filter { $0 == .tone }.count >= marks.count - 1
    }

    /// Whether no window wholly inside a stretch of time reads tone.
    public func hasNoTone(from start: Double, to end: Double) -> Bool {
        !marks(from: start, to: end).contains(.tone)
    }

    /// Whether the tone was played in the second the Mac began at `start`.
    public func hasTone(inSecondFrom start: Double) -> Bool {
        hasTone(from: start + 0.4, to: start + 1.0)
    }

    /// Whether no tone was played in the second the Mac began at `start`.
    public func hasNoTone(inSecondFrom start: Double) -> Bool {
        hasNoTone(from: start + 0.4, to: start + 1.0)
    }

    /// When the picture with a capture time arrived, to the millisecond the line keeps.
    public func arrival(ofFrameCapturedAt captureTime: Double) -> Double? {
        frames.first { abs($0.captureTime - captureTime) < 0.0015 }?.arrival
    }

    /// How long after a picture arrived the sound that started nearest to it started in the
    /// output: negative when the sound was first. Nil when no sound started.
    public func onset(nearest arrival: Double) -> Double? {
        onsets.min { abs($0 - arrival) < abs($1 - arrival) }.map { $0 - arrival }
    }
}
