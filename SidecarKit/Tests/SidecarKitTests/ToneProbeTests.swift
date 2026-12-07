import XCTest
@testable import SidecarKit

/// The simulator check's measurement of the phone app's sound. The simulator check cannot run
/// on this Mac, so what it measures with is tested here: on a tone, silence, noise and a beep
/// made in the test.
final class ToneProbeTests: XCTestCase {
    private let rate = 48_000.0

    /// `seconds` of a tone, as the stand-in Mac makes it: 1 kHz at half of full scale.
    private func tone(_ seconds: Double, frequency: Double = 1000, level: Double = 0.5, rate: Double? = nil) -> [Float] {
        let rate = rate ?? self.rate
        return (0..<Int((seconds * rate).rounded())).map { Float(level * sin(2 * .pi * frequency * Double($0) / rate)) }
    }

    private func silence(_ seconds: Double) -> [Float] {
        [Float](repeating: 0, count: Int((seconds * rate).rounded()))
    }

    /// Noise that is the same on every run: every pitch at once, at half of full scale.
    private func noise(_ seconds: Double) -> [Float] {
        var state: UInt64 = 0x2545_F491_4F6C_DD1D
        return (0..<Int((seconds * rate).rounded())).map { _ in
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return (Float(state >> 40) / Float(1 << 24) - 0.5)
        }
    }

    /// Feeds sound in pieces of 4096 moments, as the phone's player hands it over, and one last
    /// empty window so the last full window is closed.
    private func probe(_ samples: [Float], from start: Double, rate: Double? = nil, piece: Int = 4096) -> ToneProbe {
        let rate = rate ?? self.rate
        var probe = ToneProbe(sampleRate: rate)
        var position = 0
        while position < samples.count {
            let end = min(samples.count, position + piece)
            probe.add(Array(samples[position..<end]), at: start + Double(position) / rate)
            position = end
        }
        probe.add([0], at: start + Double(samples.count) / rate + ToneProbe.window)
        return probe
    }

    func testATenthOfASecondIsOneWindow() {
        XCTAssertEqual(ToneProbe.window, 0.1)
    }

    /// A second of the 1 kHz tone reads tone in every window, at 48 kHz and at 44.1 kHz, and
    /// the first window's number is its start time times ten.
    func testATonesWindowsAllReadTone() {
        let found = probe(tone(1), from: 500)
        XCTAssertEqual(found.firstWindow, 5000)
        XCTAssertEqual(String(found.tone.prefix(10)), "1111111111")
        XCTAssertEqual(found.onsets.count, 1)
        XCTAssertEqual(found.onsets[0], 500, accuracy: 0.001)

        let other = probe(tone(1, rate: 44_100), from: 500, rate: 44_100)
        XCTAssertEqual(String(other.tone.prefix(10)), "1111111111")
    }

    /// A quiet tone still reads tone, down to a fiftieth of full scale.
    func testAQuietToneStillReadsTone() {
        XCTAssertEqual(String(probe(tone(0.5, level: 0.02), from: 12).tone.prefix(5)), "11111")
    }

    /// Silence reads no tone and starts no sound.
    func testSilenceReadsNoTone() {
        let found = probe(silence(1), from: 500)
        XCTAssertEqual(String(found.tone.prefix(10)), "0000000000")
        XCTAssertTrue(found.onsets.isEmpty)
    }

    /// Noise as loud as the tone reads no tone: it is loud, but not at one pitch.
    func testNoiseReadsNoTone() {
        XCTAssertEqual(String(probe(noise(1), from: 500).tone.prefix(10)), "0000000000")
    }

    /// Another pitch reads no tone, however loud: 440 Hz, 900 Hz and 2 kHz.
    func testAnotherPitchReadsNoTone() {
        for frequency in [440.0, 900, 1100, 2000] {
            XCTAssertEqual(String(probe(tone(1, frequency: frequency), from: 500).tone.prefix(10)), "0000000000", "\(frequency) Hz")
        }
    }

    /// The tone under noise a tenth as loud still reads tone; under noise as loud as itself the
    /// windows are no longer mostly tone.
    func testToneWithALittleNoiseStillReadsTone() {
        let clean = tone(1), rough = noise(1)
        let little = zip(clean, rough).map { $0 + $1 * 0.1 }
        XCTAssertEqual(String(probe(little, from: 500).tone.prefix(10)), "1111111111")
    }

    /// A beep: quiet, then 0.2 s of tone from 100.37 s, then quiet. The window the beep fills
    /// reads tone, the one it mostly fills too, the ones it barely touches do not, and the
    /// probe names the moment the beep started to within a millisecond.
    func testABeepIsFoundAndItsStartIsNamed() {
        let found = probe(silence(0.37) + tone(0.2) + silence(0.43), from: 100)
        XCTAssertEqual(found.firstWindow, 1000)
        // Windows from 100.0: the beep covers 0.03 s of the fourth, all of the fifth and 0.07 s
        // of the sixth.
        XCTAssertEqual(String(found.tone.prefix(10)), "0000110000")
        XCTAssertEqual(found.onsets.count, 1)
        XCTAssertEqual(found.onsets[0], 100.37, accuracy: 0.001)
    }

    /// Twenty beeps a second apart are twenty starts, each named to within a millisecond. A
    /// tone's own zero crossings start no sound.
    func testEachOfTwentyBeepsIsOneStart() {
        var samples: [Float] = []
        for _ in 0..<20 { samples += tone(0.2) + silence(0.8) }
        let found = probe(samples, from: 3000.25)
        XCTAssertEqual(found.onsets.count, 20)
        for (index, onset) in found.onsets.enumerated() {
            XCTAssertEqual(onset, 3000.25 + Double(index), accuracy: 0.001, "beep \(index + 1)")
        }
    }

    /// Sound that pauses for less than a tenth of a second has not started anew; after a tenth
    /// of a second of quiet it has.
    func testAShortPauseIsNotANewStart() {
        let short = probe(tone(0.2) + silence(0.06) + tone(0.2), from: 10)
        XCTAssertEqual(short.onsets.count, 1)
        let long = probe(tone(0.2) + silence(0.15) + tone(0.2), from: 10)
        XCTAssertEqual(long.onsets.count, 2)
        XCTAssertEqual(long.onsets[1], 10.35, accuracy: 0.001)
    }

    /// The pieces the sound comes in do not change the reading: one piece, pieces of 4096 and
    /// pieces of 441 give the same marks and starts.
    func testThePiecesTheSoundComesInDoNotMatter() {
        let samples = silence(0.37) + tone(0.52) + silence(0.31) + noise(0.3) + silence(0.2)
        let whole = probe(samples, from: 77.013, piece: samples.count)
        for piece in [4096, 441, 1] where piece != 1 || samples.count < 100_000 {
            let pieces = probe(samples, from: 77.013, piece: piece)
            XCTAssertEqual(pieces.tone, whole.tone, "pieces of \(piece)")
            XCTAssertEqual(pieces.firstWindow, whole.firstWindow, "pieces of \(piece)")
            XCTAssertEqual(pieces.onsets.count, whole.onsets.count, "pieces of \(piece)")
        }
    }

    /// Time the player handed nothing over for reads as not measured, and sound after it is a
    /// new start. A window measured for less than half reads as not measured too.
    func testTimeWithNoSoundHandedOverReadsAsNotMeasured() {
        var found = ToneProbe(sampleRate: rate)
        found.add(tone(0.3), at: 40)
        found.add(tone(0.3), at: 41)
        found.add([0], at: 41.4)
        XCTAssertEqual(found.firstWindow, 400)
        // 40.0 to 40.3 tone, 40.3 to 41.0 nothing, 41.0 to 41.3 tone, 41.3 to 41.4 one moment.
        XCTAssertEqual(found.tone, "111-------111-")
        XCTAssertEqual(found.onsets.count, 2)
        XCTAssertEqual(found.onsets[1], 41, accuracy: 0.001)
    }

    /// A stretch of sound from before the window being measured is left out; it cannot change
    /// windows already marked.
    func testSoundFromThePastIsLeftOut() {
        var found = ToneProbe(sampleRate: rate)
        found.add(silence(0.3), at: 40)
        found.add(tone(0.2), at: 39.9)
        found.add(silence(0.2), at: 40.3)
        found.add([0], at: 40.6)
        XCTAssertEqual(found.firstWindow, 400)
        XCTAssertEqual(String(found.tone.prefix(5)), "00000")
    }

    /// Hours of windows do not grow without end: the oldest are forgotten and the first
    /// window's number moves with them.
    func testOldWindowsAreForgotten() {
        var found = ToneProbe(sampleRate: 100, frequency: 10)
        // 700 s at 100 moments a second: 7000 windows of ten moments.
        found.add([Float](repeating: 0, count: 70_000), at: 1000)
        found.add([0], at: 1700.05)
        XCTAssertEqual(found.marks.count, 6000)
        let first = try? XCTUnwrap(found.firstWindow)
        XCTAssertEqual(first.map { $0 + found.marks.count }, 17_000, "the marks do not end at the window being measured")
    }

    // MARK: - The line the phone app publishes

    private func reading(first: Int = 1000, tone: String, frames: [SoundReading.Frame] = [], onsets: [Double] = []) -> SoundReading {
        SoundReading(now: 123.456, category: "playback", mixes: true, outputDelay: 0.013, firstWindow: first, tone: tone,
                     frames: frames, onsets: onsets)
    }

    /// The line the phone app writes reads back as the same reading, times to the millisecond.
    func testTheLineReadsBack() throws {
        let written = reading(tone: "01-10", frames: [.init(captureTime: 99.5, arrival: 99.512), .init(captureTime: 100.5, arrival: 100.509)],
                              onsets: [99.57, 100.571])
        XCTAssertEqual(written.line,
                       "now=123.456;category=playback;mix=1;delay=13;first=1000;tone=01-10;frames=99500:99512,100500:100509;onsets=99570,100571;")
        XCTAssertEqual(SoundReading(line: written.line), written)

        // Nothing measured yet.
        let empty = SoundReading(now: 5, category: "ambient", mixes: false, outputDelay: 0, firstWindow: 0, tone: "", frames: [], onsets: [])
        XCTAssertEqual(empty.line, "now=5.000;category=ambient;mix=0;delay=0;first=0;tone=;frames=;onsets=;")
        XCTAssertEqual(SoundReading(line: empty.line), empty)
    }

    /// A line with a part missing or spoilt is refused, not half read.
    func testASpoiltLineIsRefused() {
        let good = reading(tone: "01").line
        XCTAssertNotNil(SoundReading(line: good))
        for bad in ["", "none", good.replacingOccurrences(of: "tone=01", with: "tone=0x"),
                    good.replacingOccurrences(of: "mix=1", with: "mix=yes"),
                    good.replacingOccurrences(of: "first=1000;", with: ""),
                    good.replacingOccurrences(of: "frames=", with: "frames=12"),
                    good.replacingOccurrences(of: "onsets=", with: "onsets=soon")] {
            XCTAssertNil(SoundReading(line: bad), bad)
        }
    }

    /// The windows wholly between two times; a window the line does not hold reads as not
    /// measured.
    func testTheWindowsBetweenTwoTimes() {
        // Windows from 100.0 s: 100.0 none, 100.1 to 100.4 tone, 100.5 none.
        let read = reading(tone: "011110")
        XCTAssertEqual(read.marks(from: 100.1, to: 100.5), [.tone, .tone, .tone, .tone])
        XCTAssertEqual(read.marks(from: 100.05, to: 100.55), [.tone, .tone, .tone, .tone], "only whole windows count")
        XCTAssertEqual(read.marks(from: 100.0, to: 100.6), [.none, .tone, .tone, .tone, .tone, .none])
        XCTAssertEqual(read.marks(from: 99.8, to: 100.1), [.noData, .noData, .none])
        XCTAssertEqual(read.marks(from: 100.5, to: 100.8), [.none, .noData, .noData])
        XCTAssertEqual(read.marks(from: 100.31, to: 100.39), [])
    }

    /// A second of the Mac's sound is judged from the windows 0.4 s to 1.0 s after it began:
    /// tone in all of them but one at most is "the tone was played"; tone in none is "no tone".
    func testASecondIsJudgedFromItsLastSixTenths() {
        // The Mac began a second of tone at 100.02 and a second of silence at 101.02; the phone
        // played it a little late, so the tone runs from 100.1 to 101.1.
        let read = reading(tone: "0" + String(repeating: "1", count: 10) + String(repeating: "0", count: 10))
        XCTAssertEqual(read.marks(ofSecondFrom: 100.02).count, 5)
        XCTAssertTrue(read.hasTone(inSecondFrom: 100.02))
        XCTAssertFalse(read.hasNoTone(inSecondFrom: 100.02))
        XCTAssertTrue(read.hasNoTone(inSecondFrom: 101.02))
        XCTAssertFalse(read.hasTone(inSecondFrom: 101.02))

        // One window lost is still the tone; two are not, and neither is "no tone".
        let oneLost = reading(tone: "0111110111" + "1")
        XCTAssertTrue(oneLost.hasTone(inSecondFrom: 100.0))
        let twoLost = reading(tone: "0111100111" + "1")
        XCTAssertFalse(twoLost.hasTone(inSecondFrom: 100.0))
        XCTAssertFalse(twoLost.hasNoTone(inSecondFrom: 100.0))

        // A second the line does not hold is neither: nothing measured is no tone found, and
        // nothing found is not "the tone was played".
        XCTAssertFalse(read.hasTone(inSecondFrom: 300))
        XCTAssertTrue(read.hasNoTone(inSecondFrom: 300))
        // One whole second of tone that went unmeasured does not count as played.
        XCTAssertFalse(reading(tone: "----------").hasTone(inSecondFrom: 100.0))
    }

    /// A beep's picture is found by its capture time, and the start of sound nearest its
    /// arrival says how far apart the two were.
    func testABeepsStartIsComparedWithItsPicturesArrival() throws {
        let read = reading(tone: "", frames: [.init(captureTime: 200.5, arrival: 200.509), .init(captureTime: 201.5, arrival: 201.52)],
                           onsets: [200.571, 201.49])
        XCTAssertEqual(read.arrival(ofFrameCapturedAt: 200.5), 200.509)
        XCTAssertEqual(read.arrival(ofFrameCapturedAt: 201.5004), 201.52, "to the millisecond the line keeps")
        XCTAssertNil(read.arrival(ofFrameCapturedAt: 202.5))
        XCTAssertEqual(try XCTUnwrap(read.onset(nearest: 200.509)), 0.062, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(read.onset(nearest: 201.52)), -0.030, accuracy: 1e-9, "sound before its picture is negative")
        XCTAssertNil(reading(tone: "").onset(nearest: 200.5))
    }

    /// What the probe measures goes through the line unchanged: a made second of tone, then
    /// silence, is read back from the line as a second with the tone and a second without.
    func testTheProbesMarksGoThroughTheLine() throws {
        let found = probe(tone(1) + silence(1), from: 800.06)
        let line = SoundReading(now: 803, category: "playback", mixes: true, outputDelay: 0.01,
                                firstWindow: try XCTUnwrap(found.firstWindow), tone: found.tone, frames: [],
                                onsets: found.onsets.map { $0 + 0.01 }).line
        let read = try XCTUnwrap(SoundReading(line: line))
        XCTAssertTrue(read.hasTone(inSecondFrom: 800))
        XCTAssertTrue(read.hasNoTone(inSecondFrom: 801))
        XCTAssertEqual(read.onsets.count, 1)
        XCTAssertEqual(read.onsets[0], 800.07, accuracy: 0.0011)
    }
}
