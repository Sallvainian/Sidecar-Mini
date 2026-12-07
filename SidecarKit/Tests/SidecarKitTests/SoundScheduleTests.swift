import XCTest
@testable import SidecarKit

/// The phone's rule for when to play each stretch of the Mac's sound. These tests play the Mac,
/// the link and the phone's player with numbers; the real player (`Phone/MacSoundPlayer.swift`)
/// is covered by the simulator check, and the real iPhone's output is untested.
final class SoundScheduleTests: XCTestCase {
    /// The length of one stretch of sound, as the Mac sends it.
    private let stretch = 0.020
    /// How far the Mac's clock is ahead of the phone's: the two are unrelated.
    private let macAhead = 4000.0

    /// A stand-in for the phone's player: what the rule's decisions put in the output.
    private struct Player {
        struct Played {
            var captureTime: Double
            var start: Double
            var duration: Double
        }

        var schedule = SoundSchedule()
        /// Every sound that reached the output, in the order it did.
        var played: [Played] = []
        var skipped = 0
        var drops = 0
        var problems: [String] = []
        /// How many times its length a stretch of sound takes to play: over 1 for an output
        /// whose clock runs slower than the phone's.
        var playsSlowerBy = 1.0
        /// Whether the player tells the rule when its queue really ends, as the real one does.
        var saysWhereItsQueueEnds = false

        mutating func sound(captureTime: Double, duration: Double, now: Double, outputDelay: Double) -> SoundSchedule.Decision {
            let queueEnd = saysWhereItsQueueEnds ? played.last.map { $0.start + $0.duration } : nil
            let decision = schedule.sound(captureTime: captureTime, duration: duration, now: now, outputDelay: outputDelay,
                                          queueEnd: queueEnd)
            // Whether the rule knows where the queue ends: by the player's word, or by its own
            // count, which is right while the output keeps the phone's time.
            let ruleKnows = saysWhereItsQueueEnds || playsSlowerBy == 1
            func drop() {
                drops += 1
                // Sound that has not started is taken out, and the one playing is cut off: the
                // real player stops at once (`MacSoundPlayer.flush`).
                played.removeAll { $0.start > now }
                if let last = played.indices.last, played[last].start + played[last].duration > now {
                    played[last].duration = now - played[last].start
                }
            }
            switch decision {
            case .skip(let dropsQueued):
                if dropsQueued { drop() }
                skipped += 1
            case .play(let at, let dropsQueued, let followsQueue):
                if dropsQueued { drop() }
                if at < now - 1e-9 { problems.append("a sound was to start at \(at), before now, \(now)") }
                var start = at
                if let last = played.last {
                    let end = last.start + last.duration
                    if followsQueue {
                        if ruleKnows, abs(at - end) > 1e-9 { problems.append("a sound said to follow the queue starts \(at - end) s off its end") }
                        // The player adds it to the queue's real end, whatever the rule counted.
                        start = end
                    } else if !dropsQueued, at < end {
                        if ruleKnows, at < end - 1e-9 { problems.append("a sound starts \(end - at) s before the one before it ends") }
                        start = end
                    }
                } else if followsQueue {
                    problems.append("a sound follows a queue that is empty")
                }
                played.append(Played(captureTime: captureTime, start: start, duration: duration * playsSlowerBy))
            }
            return decision
        }
    }

    /// Checks that a decision is to play at a time, to within a millionth of a second: the
    /// rule adds and subtracts times, which is exact only to the computer's last digit.
    private func assertPlays(_ decision: SoundSchedule.Decision, at time: Double, dropsQueued: Bool, followsQueue: Bool,
                             file: StaticString = #filePath, line: UInt = #line) {
        guard case .play(let at, let drops, let follows) = decision else {
            return XCTFail("\(decision) is not to play", file: file, line: line)
        }
        XCTAssertEqual(at, time, accuracy: 1e-6, file: file, line: line)
        XCTAssertEqual(drops, dropsQueued, "dropsQueued", file: file, line: line)
        XCTAssertEqual(follows, followsQueue, "followsQueue", file: file, line: line)
    }

    private struct Run {
        var player = Player()
        /// When each picture arrived, by its capture time in whole milliseconds.
        var pictureArrival: [Int: Double] = [:]
        var sounds = 0
        var outputDelay: Double

        /// How long after its picture arrived a played sound reached the output.
        func late(_ played: Player.Played) -> Double? {
            pictureArrival[Int((played.captureTime * 1000).rounded())].map { played.start + outputDelay - $0 }
        }
    }

    /// Runs the Mac for `seconds`: a picture every 20 ms and the 20 ms of sound captured from
    /// the same moment, over a link that takes 5 ms give or take 3 ms, keeps messages in order
    /// and, with `stallAt`, delivers nothing for 0.3 s and then everything at once.
    ///
    /// `handOver` is how long after a sound's last moment the Mac sends it, and `lead` how far
    /// ahead of the clock the player asks the rule (`MacSoundPlayer.lead`, 10 ms, in the app).
    private func run(seconds: Double, outputDelay: Double, jitter: Double = 0.003, stallAt: Double? = nil,
                     stall: Double = 0.3, playsSlowerBy: Double = 1, saysWhereItsQueueEnds: Bool = false,
                     handOver: Double = 0.001, lead: Double = 0) -> Run {
        struct Sent {
            var isPicture: Bool
            var captureTime: Double
            var sentAt: Double
        }
        var sent: [Sent] = []
        let count = Int((seconds / stretch).rounded())
        for index in 0..<count {
            // Capture times that are whole milliseconds, so a sound finds its picture by them.
            let capture = macAhead + 1000 + Double(index * 20) / 1000
            let phoneTime = capture - macAhead
            // The picture is sent once it is encoded; the sound once its last moment is captured.
            sent.append(Sent(isPicture: true, captureTime: capture, sentAt: phoneTime + 0.004))
            sent.append(Sent(isPicture: false, captureTime: capture, sentAt: phoneTime + stretch + handOver))
        }
        sent.sort { $0.sentAt < $1.sentAt }

        var result = Run(outputDelay: outputDelay)
        result.player.playsSlowerBy = playsSlowerBy
        result.player.saysWhereItsQueueEnds = saysWhereItsQueueEnds
        var random: UInt64 = 0x9E37_79B9_7F4A_7C15
        var lastArrival = 0.0
        for message in sent {
            random = random &* 6364136223846793005 &+ 1442695040888963407
            let wobble = (Double(random >> 40) / Double(1 << 24) * 2 - 1) * jitter
            var arrival = message.sentAt + 0.005 + wobble
            if let stallAt, arrival >= stallAt, arrival < stallAt + stall { arrival = stallAt + stall }
            arrival = max(arrival, lastArrival)
            lastArrival = arrival
            if message.isPicture {
                result.pictureArrival[Int((message.captureTime * 1000).rounded())] = arrival
                result.player.schedule.picture(captureTime: message.captureTime, arrival: arrival)
            } else {
                result.sounds += 1
                _ = result.player.sound(captureTime: message.captureTime, duration: stretch, now: arrival + lead, outputDelay: outputDelay)
            }
        }
        return result
    }

    // MARK: - In step with the picture

    func testTheLimitsAreTheTicketsOwn() {
        XCTAssertEqual(SoundSchedule.earlyLimit, 0.090)
        XCTAssertEqual(SoundSchedule.lateLimit, 0.185)
        XCTAssertEqual(SoundSchedule.aim, 0.060)
    }

    /// E03-REQ-04: pictures and sound with matching capture times, for 20 s, with the phone's
    /// output taking 0 to 200 ms in steps of 25 ms, the link's delay moving by 3 ms either way
    /// and one stall of 0.3 s. Every sound the rule plays reaches the output from 90 ms before
    /// to 185 ms after its picture arrived, and none is played over another. With an output
    /// delay up to 100 ms at least 95% of the sounds play.
    func testEverySoundPlayedIsInStepWithItsPictureThroughJitterAndAStall() throws {
        for step in 0...8 {
            let outputDelay = Double(step) * 0.025
            let result = run(seconds: 20, outputDelay: outputDelay, stallAt: 1007.5)
            XCTAssertEqual(result.sounds, 1000)
            XCTAssertEqual(result.player.problems, [], "output delay \(outputDelay)")
            for played in result.player.played {
                let late = try XCTUnwrap(result.late(played), "a sound has no picture")
                XCTAssertGreaterThanOrEqual(late, -SoundSchedule.earlyLimit - 1e-9, "output delay \(outputDelay), sound captured at \(played.captureTime)")
                XCTAssertLessThanOrEqual(late, SoundSchedule.lateLimit + 1e-9, "output delay \(outputDelay), sound captured at \(played.captureTime)")
            }
            XCTAssertEqual(result.player.played.count + result.player.skipped <= result.sounds, true)
            if outputDelay <= 0.100 + 1e-9 {
                XCTAssertGreaterThanOrEqual(result.player.played.count, 950, "output delay \(outputDelay): too few sounds played")
            }
        }
    }

    /// With no stall and an output delay up to 30 ms every sound plays, one after another with
    /// no gap, and each reaches the output about 60 ms after its picture: the aim, give or take
    /// the link's jitter. (A slower output leaves no time to wait for the aim: a sound arrives
    /// some 20 ms after its picture, so it is played as it arrives.)
    func testOnASteadyLinkEverySoundPlaysAtTheAim() throws {
        for outputDelay in [0, 0.010, 0.030] {
            let result = run(seconds: 10, outputDelay: outputDelay)
            XCTAssertEqual(result.player.problems, [])
            XCTAssertEqual(result.player.played.count, result.sounds, "output delay \(outputDelay)")
            XCTAssertEqual(result.player.drops, 0)
            for (index, played) in result.player.played.enumerated() {
                XCTAssertEqual(try XCTUnwrap(result.late(played)), SoundSchedule.aim, accuracy: 0.0125, "output delay \(outputDelay)")
                if index > 0 {
                    let before = result.player.played[index - 1]
                    XCTAssertEqual(played.start, before.start + before.duration, accuracy: 1e-9, "a gap in the sound")
                }
            }
        }
    }

    /// The first sound of a session is played at the aim: 60 ms after its picture, less the
    /// output's own delay, and the next ones follow it exactly.
    func testTheFirstSoundIsPlayedAtTheAimAndTheNextFollowIt() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100.005)
        let first = schedule.sound(captureTime: 5000, duration: 0.02, now: 100.026, outputDelay: 0.010)
        assertPlays(first, at: 100.005 + 0.060 - 0.010, dropsQueued: false, followsQueue: false)
        schedule.picture(captureTime: 5000.02, arrival: 100.025)
        let second = schedule.sound(captureTime: 5000.02, duration: 0.02, now: 100.046, outputDelay: 0.010)
        guard case .play(let at, false, true) = second else { return XCTFail("\(second)") }
        XCTAssertEqual(at, 100.075, accuracy: 1e-9)
    }

    /// A sound that would reach the output more than 185 ms after its picture is skipped, never
    /// played late; one just inside the limit is played at once.
    func testASoundThatWouldBeTooLateIsSkipped() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        // 150 ms after its picture, on an output that takes 40 ms: 190 ms late.
        XCTAssertEqual(schedule.sound(captureTime: 5000, duration: 0.02, now: 100.150, outputDelay: 0.040), .skip(dropsQueued: false))
        // The same sound on an output that takes 30 ms would be 180 ms late: played, now.
        var other = SoundSchedule()
        other.picture(captureTime: 5000, arrival: 100)
        assertPlays(other.sound(captureTime: 5000, duration: 0.02, now: 100.150, outputDelay: 0.030), at: 100.150, dropsQueued: false, followsQueue: false)
    }

    /// An output slower than the late limit, as some wireless headphones are, plays nothing:
    /// its sound could only be in step if the picture waited for it.
    func testAnOutputSlowerThanTheLimitPlaysNothing() {
        let result = run(seconds: 5, outputDelay: 0.200, stallAt: 1002)
        XCTAssertEqual(result.player.played.count, 0)
        XCTAssertEqual(result.player.skipped, result.sounds)
    }

    /// A sound that the queue would play more than 90 ms before its picture is not added to the
    /// queue's end: it is played at the aim, after a gap.
    func testASoundThatWouldBeTooEarlyWaitsForItsPicture() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        assertPlays(schedule.sound(captureTime: 5000, duration: 0.02, now: 100.021, outputDelay: 0), at: 100.060, dropsQueued: false, followsQueue: false)
        // The next sound's picture took 0.2 s longer to arrive: the queue ends at 100.08, which
        // is 140 ms before that picture is shown.
        schedule.picture(captureTime: 5000.02, arrival: 100.220)
        let decision = schedule.sound(captureTime: 5000.02, duration: 0.02, now: 100.041, outputDelay: 0)
        guard case .play(let at, false, false) = decision else { return XCTFail("\(decision)") }
        XCTAssertEqual(at, 100.280, accuracy: 1e-9)
    }

    // MARK: - Catching up

    /// E03-REQ-05, E03-REQ-14: 300 ms of sound queued behind its picture. The link delivers
    /// nothing for a while and then fifteen pictures and their fifteen stretches of sound at
    /// once: the pictures are all shown at that moment, so the sound for them, played one after
    /// another, falls further behind with each stretch. The rule drops the queued sound instead
    /// of playing it late; the next sound played, and every one after it, is at most 185 ms
    /// behind its picture.
    func testSoundQueuedBehindItsPictureIsDroppedAndPlayCatchesUp() throws {
        for outputDelay in [0, 0.020, 0.080, 0.140] {
            var player = Player()
            var arrivals: [Int: Double] = [:]
            func late(_ played: Player.Played) -> Double {
                played.start + outputDelay - arrivals[Int((played.captureTime * 1000).rounded())]!
            }
            func capture(_ index: Int) -> Double { 5000 + Double(index * 20) / 1000 }

            // A second on a steady link: each picture 5 ms after its capture, its sound 21 ms
            // after that.
            for index in 0..<50 {
                arrivals[5_000_000 + index * 20] = 100 + Double(index) * 0.02 + 0.005
                player.schedule.picture(captureTime: capture(index), arrival: arrivals[5_000_000 + index * 20]!)
                _ = player.sound(captureTime: capture(index), duration: stretch, now: 100 + Double(index) * 0.02 + 0.026, outputDelay: outputDelay)
            }
            XCTAssertEqual(player.played.count, 50, "output delay \(outputDelay)")
            XCTAssertEqual(player.drops, 0)

            // Then nothing for 0.3 s, and fifteen pictures and their sound at 101.305.
            let burst = 101.305
            for index in 50..<65 {
                arrivals[5_000_000 + index * 20] = burst
                player.schedule.picture(captureTime: capture(index), arrival: burst)
            }
            var decisions: [SoundSchedule.Decision] = []
            for index in 50..<65 {
                decisions.append(player.sound(captureTime: capture(index), duration: stretch, now: burst, outputDelay: outputDelay))
            }
            XCTAssertGreaterThan(player.drops, 0, "output delay \(outputDelay): the queued sound was not dropped")
            XCTAssertTrue(decisions.contains { if case .play(_, true, false) = $0 { return true } else { return false } },
                          "output delay \(outputDelay): play did not start anew after the drop")

            // The link is steady again.
            for index in 65..<115 {
                arrivals[5_000_000 + index * 20] = 100 + Double(index) * 0.02 + 0.005
                player.schedule.picture(captureTime: capture(index), arrival: arrivals[5_000_000 + index * 20]!)
                _ = player.sound(captureTime: capture(index), duration: stretch, now: 100 + Double(index) * 0.02 + 0.026, outputDelay: outputDelay)
            }

            XCTAssertEqual(player.problems, [], "output delay \(outputDelay)")
            for played in player.played {
                XCTAssertLessThanOrEqual(late(played), SoundSchedule.lateLimit + 1e-9, "output delay \(outputDelay), sound captured at \(played.captureTime)")
                XCTAssertGreaterThanOrEqual(late(played), -SoundSchedule.earlyLimit - 1e-9, "output delay \(outputDelay), sound captured at \(played.captureTime)")
            }
            // The first sound to reach the output after the burst arrived is in step.
            let next = try XCTUnwrap(player.played.first { $0.start >= burst })
            XCTAssertLessThanOrEqual(late(next), SoundSchedule.lateLimit + 1e-9)
            // Not all 300 ms were played: that could only be done late.
            let fromBurst = player.played.filter { $0.captureTime >= capture(50) - 1e-9 && $0.captureTime < capture(65) - 1e-9 }
            XCTAssertLessThan(fromBurst.count, 15, "output delay \(outputDelay)")
            // Once the link is steady again every sound plays.
            let after = player.played.filter { $0.captureTime >= capture(66) - 1e-9 }
            XCTAssertEqual(after.count, 49, "output delay \(outputDelay): play did not resume")
        }
    }

    /// After a drop, a sound that still gains on its picture resumes play only with room to
    /// spare: played at once, it is at most 40 ms more than the output's delay behind (and
    /// never asked to be under the aim, nor allowed over the limit).
    func testAfterADropPlayResumesWithRoomToSpare() {
        XCTAssertEqual(SoundSchedule.resumeLimit(outputDelay: 0), 0.060, accuracy: 1e-12)
        XCTAssertEqual(SoundSchedule.resumeLimit(outputDelay: 0.010), 0.060, accuracy: 1e-12)
        XCTAssertEqual(SoundSchedule.resumeLimit(outputDelay: 0.050), 0.090, accuracy: 1e-12)
        XCTAssertEqual(SoundSchedule.resumeLimit(outputDelay: 0.120), 0.160, accuracy: 1e-12)
        XCTAssertEqual(SoundSchedule.resumeLimit(outputDelay: 0.170), 0.185, accuracy: 1e-12)

        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        assertPlays(schedule.sound(captureTime: 5000, duration: 0.5, now: 100.02, outputDelay: 0.010), at: 100.05, dropsQueued: false, followsQueue: false)
        // The next sound's picture was shown long before the queue's end, 100.55: the queue is
        // dropped. Played at once the sound would be 110 ms late: inside the limit, but with no
        // room to spare, so it is skipped.
        schedule.picture(captureTime: 5000.5, arrival: 100.1)
        XCTAssertEqual(schedule.sound(captureTime: 5000.5, duration: 0.02, now: 100.2, outputDelay: 0.010), .skip(dropsQueued: true))
        // The next one is skipped too, with nothing left to drop: 90 ms late, it has no room
        // to spare and still gains its whole length on the one before.
        schedule.picture(captureTime: 5000.52, arrival: 100.12)
        XCTAssertEqual(schedule.sound(captureTime: 5000.52, duration: 0.02, now: 100.2, outputDelay: 0.010), .skip(dropsQueued: false))
        // One that is 40 ms late, played at once, resumes play: at the aim.
        schedule.picture(captureTime: 5000.54, arrival: 100.17)
        assertPlays(schedule.sound(captureTime: 5000.54, duration: 0.02, now: 100.2, outputDelay: 0.010), at: 100.22, dropsQueued: false, followsQueue: false)
        // From here the ordinary limit holds again: 150 ms late at the queue's end is played.
        schedule.picture(captureTime: 5000.56, arrival: 100.1)
        let decision = schedule.sound(captureTime: 5000.56, duration: 0.02, now: 100.21, outputDelay: 0.010)
        guard case .play(let at, false, true) = decision else { return XCTFail("\(decision)") }
        XCTAssertEqual(at, 100.24, accuracy: 1e-9)
    }

    /// E03-REQ-05 and E03-REQ-01: sound that played before a stall plays again after it,
    /// however much later than the picture this Mac hands its sound over. The rule is asked as
    /// the phone's player asks it, 10 ms ahead of the clock, and the Mac sends each sound 1, 15,
    /// 40 or 80 ms after its last moment. With the sound's own 20 ms and the head start, and
    /// the picture sent 4 ms after its capture, a sound is 27 to 106 ms behind its picture
    /// before the output's delay is added. After 2 s, at eight moments 3 ms
    /// apart, the link delivers nothing for 0.3 s, then everything at once. Every sound
    /// captured from half a second after the stall on is played, and every sound played is in
    /// step.
    func testSoundThatPlayedBeforeAStallPlaysAgainAfterIt() throws {
        let lead = 0.010
        for outputDelay in [0, 0.020, 0.080] {
            for handOver in [0.001, 0.015, 0.040, 0.080] {
              for moment in 0..<8 {
                let stallAt = 1002 + Double(moment) * 0.003
                // How late a sound is, played at once, on a steady link: `run` sends the
                // picture 4 ms after its capture. One that is over the limit there is left
                // out, because the rule does not owe it that every sound plays: an output
                // delay of 80 ms with a hand-over of 80 ms, 186 ms.
                let steady = stretch + handOver + lead - 0.004 + outputDelay
                guard steady <= SoundSchedule.lateLimit else { continue }
                let name = "output delay \(outputDelay), handed over after \(handOver), stall at \(stallAt)"
                let result = run(seconds: 5, outputDelay: outputDelay, stallAt: stallAt, handOver: handOver, lead: lead)
                XCTAssertEqual(result.sounds, 250)
                XCTAssertEqual(result.player.problems, [], name)
                for played in result.player.played {
                    let late = try XCTUnwrap(result.late(played), "a sound has no picture")
                    XCTAssertGreaterThanOrEqual(late, -SoundSchedule.earlyLimit - 1e-9, "\(name), sound captured at \(played.captureTime)")
                    XCTAssertLessThanOrEqual(late, SoundSchedule.lateLimit + 1e-9, "\(name), sound captured at \(played.captureTime)")
                }
                // The Mac's capture times in `run` begin at 1000 s on the phone's clock.
                func playedBetween(_ from: Double, _ to: Double) -> Int {
                    result.player.played.filter { $0.captureTime - macAhead >= from - 1e-9 && $0.captureTime - macAhead < to - 1e-9 }.count
                }
                XCTAssertEqual(playedBetween(1000, 1001.5), 75, "\(name): not every sound played before the stall")
                XCTAssertEqual(playedBetween(1002.8, 1005), 110, "\(name): not every sound played after the stall")
              }
            }
        }
    }

    /// After a drop, a sound with no room to spare resumes play all the same once it is as
    /// late as the sound before it: the sound is then arriving as the Mac captures it, and
    /// waiting longer would gain nothing.
    func testAfterADropPlayResumesOnceTheSoundNoLongerGainsOnThePicture() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        assertPlays(schedule.sound(captureTime: 5000, duration: 0.5, now: 100.02, outputDelay: 0.010), at: 100.05, dropsQueued: false, followsQueue: false)
        // The queue is dropped, and the sound that found it late is skipped: 110 ms late played
        // at once, which is no room to spare, and there is no sound before it to compare with.
        schedule.picture(captureTime: 5000.5, arrival: 100.1)
        XCTAssertEqual(schedule.sound(captureTime: 5000.5, duration: 0.02, now: 100.2, outputDelay: 0.010), .skip(dropsQueued: true))
        // The next one, 20 ms on, is 110 ms late as well: play resumes with it, at once.
        schedule.picture(captureTime: 5000.52, arrival: 100.12)
        assertPlays(schedule.sound(captureTime: 5000.52, duration: 0.02, now: 100.22, outputDelay: 0.010), at: 100.22, dropsQueued: false, followsQueue: false)
        // And the one after follows it.
        schedule.picture(captureTime: 5000.54, arrival: 100.14)
        assertPlays(schedule.sound(captureTime: 5000.54, duration: 0.02, now: 100.23, outputDelay: 0.010), at: 100.24, dropsQueued: false, followsQueue: true)
    }

    /// What decides it, for the sound after the one that found the queue late and was skipped
    /// 110 ms behind: play resumes when this one is less late by under half its own 20 ms, or
    /// has room to spare, and never over the limit.
    func testWhenPlayResumesAfterADrop() {
        /// The rule's decisions for sounds that would be `lates` behind their pictures, played
        /// at once, the first of which finds a queue that has fallen behind.
        func decisions(_ lates: [Double]) -> [SoundSchedule.Decision] {
            var schedule = SoundSchedule()
            schedule.picture(captureTime: 5000, arrival: 100)
            _ = schedule.sound(captureTime: 5000, duration: 0.5, now: 100.02, outputDelay: 0.010)
            return lates.enumerated().map { index, late in
                let capture = 5000.5 + Double(index) * 0.02
                let now = 100.2 + Double(index) * 0.02
                schedule.picture(captureTime: capture, arrival: now + 0.010 - late)
                return schedule.sound(captureTime: capture, duration: 0.02, now: now, outputDelay: 0.010)
            }
        }
        func plays(_ decision: SoundSchedule.Decision?) -> Bool {
            if case .play = decision { return true }
            return false
        }
        XCTAssertEqual(decisions([0.110]), [.skip(dropsQueued: true)], "no room to spare, and no sound before it to compare with")
        XCTAssertTrue(plays(decisions([0.050]).last), "room to spare")
        XCTAssertTrue(plays(decisions([0.110, 0.110]).last), "as late as the one before")
        XCTAssertTrue(plays(decisions([0.110, 0.130]).last), "later than the one before")
        XCTAssertTrue(plays(decisions([0.110, 0.105]).last), "gaining a quarter of its length")
        XCTAssertFalse(plays(decisions([0.110, 0.095]).last), "still gaining three quarters of its length")
        XCTAssertFalse(plays(decisions([0.110, 0.090]).last), "still gaining its whole length")
        XCTAssertTrue(plays(decisions([0.110, 0.090, 0.090]).last), "no longer gaining")
        XCTAssertTrue(plays(decisions([0.110, 0.050]).last), "room to spare, though still gaining")
        XCTAssertTrue(plays(decisions([0.180, 0.180]).last), "inside the limit")
        XCTAssertFalse(plays(decisions([0.190, 0.190]).last), "over the limit, though no longer gaining")
        XCTAssertFalse(plays(decisions([0.190, 0.190, 0.190]).last), "over the limit")
    }

    // MARK: - Which picture a sound goes with

    /// A sound is timed against the picture captured with it, not the newest one. After a
    /// stall the first pictures to arrive are late; sound captured before the stall, whose
    /// pictures were shown long ago, is skipped and not played with the late pictures.
    func testASoundIsTimedAgainstThePictureCapturedWithIt() {
        var schedule = SoundSchedule()
        // Shown on time, at 100.005. Then the link stalls and the next picture is 0.3 s late.
        schedule.picture(captureTime: 5000, arrival: 100.005)
        schedule.picture(captureTime: 5000.02, arrival: 100.325)
        // The sound captured with the first picture arrives after the stall: 0.32 s late.
        XCTAssertEqual(schedule.sound(captureTime: 5000, duration: 0.02, now: 100.325, outputDelay: 0), .skip(dropsQueued: false))
        // The sound captured with the second is in step with it.
        assertPlays(schedule.sound(captureTime: 5000.02, duration: 0.02, now: 100.325, outputDelay: 0), at: 100.385, dropsQueued: false, followsQueue: false)
    }

    /// Sound captured between two pictures goes with the earlier one, the one on the Mac's
    /// screen at that moment; sound from before the oldest picture kept goes with the oldest.
    func testSoundBetweenTwoPicturesGoesWithTheEarlierOne() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        schedule.picture(captureTime: 5000.1, arrival: 100.2)
        assertPlays(schedule.sound(captureTime: 5000.05, duration: 0.02, now: 100.06, outputDelay: 0), at: 100.11, dropsQueued: false, followsQueue: false)
        var other = SoundSchedule()
        other.picture(captureTime: 5000, arrival: 100)
        assertPlays(other.sound(captureTime: 4999.99, duration: 0.02, now: 100.01, outputDelay: 0), at: 100.05, dropsQueued: false, followsQueue: false)
    }

    /// A picture with capture time 0 carries no time and changes nothing.
    func testAPictureWithNoCaptureTimeIsIgnored() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        schedule.picture(captureTime: 0, arrival: 100.01)
        assertPlays(schedule.sound(captureTime: 5000, duration: 0.02, now: 100.03, outputDelay: 0), at: 100.06, dropsQueued: false, followsQueue: false)
    }

    /// Capture times that go back, as after the Mac's capture starts again, start the picture
    /// history anew: the sound is not timed against pictures from before.
    func testCaptureTimesThatGoBackStartTheHistoryAnew() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 9000, arrival: 100)
        schedule.picture(captureTime: 5000, arrival: 100.5)
        assertPlays(schedule.sound(captureTime: 5000, duration: 0.02, now: 100.52, outputDelay: 0), at: 100.56, dropsQueued: false, followsQueue: false)
    }

    // MARK: - A still screen

    /// With no picture at all (a still screen sends none) the sound plays: its own arrival says
    /// how long the Mac's messages take, and every sound follows the one before.
    func testSoundPlaysWithNoPictures() {
        var player = Player()
        for index in 0..<200 {
            let capture = 5000 + Double(index) * stretch
            _ = player.sound(captureTime: capture, duration: stretch, now: 100 + Double(index) * stretch + 0.026, outputDelay: 0.010)
        }
        XCTAssertEqual(player.problems, [])
        XCTAssertEqual(player.played.count, 200)
        XCTAssertEqual(player.drops, 0)
        // The first: its end was captured as it arrived, so its start was shown 20 ms before.
        XCTAssertEqual(player.played[0].start, 100.026 - 0.020 + 0.060 - 0.010, accuracy: 1e-9)
        for index in 1..<200 {
            XCTAssertEqual(player.played[index].start, player.played[index - 1].start + stretch, accuracy: 1e-9)
        }
    }

    /// A picture older than a second no longer times the sound: after a second with a still
    /// screen, on a link that has become 0.4 s slower, the sound still plays, timed by its own
    /// arrival. A new picture times the sound again.
    func testAnOldPictureNoLongerTimesTheSound() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        // 1.5 s on: by the old picture this sound would be 0.42 s late and skipped.
        let decision = schedule.sound(captureTime: 5001.5, duration: 0.02, now: 101.92, outputDelay: 0)
        assertPlays(decision, at: 101.96, dropsQueued: false, followsQueue: false)
        // Within the second after the old picture, it does time the sound.
        var other = SoundSchedule()
        other.picture(captureTime: 5000, arrival: 100)
        XCTAssertEqual(other.sound(captureTime: 5000.5, duration: 0.02, now: 100.92, outputDelay: 0), .skip(dropsQueued: false))
        // A new picture takes over from the sound's own timing.
        schedule.picture(captureTime: 5001.6, arrival: 102.0)
        XCTAssertEqual(schedule.sound(captureTime: 5001.6, duration: 0.02, now: 102.3, outputDelay: 0), .skip(dropsQueued: false))
    }

    // MARK: - The player's own word on its queue

    /// When the player says where its queue ends, that wins over the rule's own count: the
    /// next sound follows the queue's real end, and the count goes on from there. A queue the
    /// player says has run out is not followed.
    func testThePlayersWordOnWhereItsQueueEndsWins() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        // Played at 100.06: by the rule's count the queue ends at 100.08.
        _ = schedule.sound(captureTime: 5000, duration: 0.02, now: 100.021, outputDelay: 0)
        // The output stalled for 30 ms, and the player says its queue ends at 100.11.
        schedule.picture(captureTime: 5000.02, arrival: 100.02)
        assertPlays(schedule.sound(captureTime: 5000.02, duration: 0.02, now: 100.041, outputDelay: 0, queueEnd: 100.11),
                    at: 100.11, dropsQueued: false, followsQueue: true)
        // With no word from the player the count goes on from what it last said.
        schedule.picture(captureTime: 5000.04, arrival: 100.04)
        assertPlays(schedule.sound(captureTime: 5000.04, duration: 0.02, now: 100.061, outputDelay: 0),
                    at: 100.13, dropsQueued: false, followsQueue: true)
        // The player says its queue ran out at 100.07, before now: the sound starts anew.
        schedule.picture(captureTime: 5000.06, arrival: 100.06)
        assertPlays(schedule.sound(captureTime: 5000.06, duration: 0.02, now: 100.081, outputDelay: 0, queueEnd: 100.07),
                    at: 100.12, dropsQueued: false, followsQueue: false)
    }

    /// An output whose clock runs a little slower than the phone's plays each stretch of sound
    /// a little longer than it is, so its queue falls behind the picture: here by 2 ms each
    /// second, for two minutes. Told by the player where the queue really ends, the rule keeps
    /// every sound it plays in step, dropping the queue when it has fallen too far behind.
    /// (Counting for itself it could not know: that is why the player says.)
    func testAnOutputThatRunsSlowIsKeptInStepByThePlayersWord() throws {
        let told = run(seconds: 120, outputDelay: 0.010, playsSlowerBy: 1.002, saysWhereItsQueueEnds: true)
        XCTAssertEqual(told.player.problems, [])
        for played in told.player.played {
            let late = try XCTUnwrap(told.late(played))
            XCTAssertGreaterThanOrEqual(late, -SoundSchedule.earlyLimit - 1e-9, "sound captured at \(played.captureTime)")
            XCTAssertLessThanOrEqual(late, SoundSchedule.lateLimit + 1e-9, "sound captured at \(played.captureTime)")
        }
        XCTAssertGreaterThan(told.player.drops, 0, "the queue never fell far enough behind to be dropped: the test's output is not slow enough")
        XCTAssertGreaterThanOrEqual(told.player.played.count, told.sounds * 95 / 100)

        // The same output with a player that says nothing: the rule's count runs ahead of the
        // real queue, and sound ends up played too late.
        let untold = run(seconds: 120, outputDelay: 0.010, playsSlowerBy: 1.002)
        XCTAssertTrue(untold.player.played.contains { (untold.late($0) ?? 0) > SoundSchedule.lateLimit },
                      "the test's slow output makes no difference, so the check above proves nothing")
    }

    // MARK: - The player's own stops

    /// When the player stopped by itself, the rule is told its queue is gone: the next sound
    /// starts anew instead of following sound that will never be played.
    func testAfterThePlayerStoppedTheNextSoundStartsAnew() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        _ = schedule.sound(captureTime: 5000, duration: 0.02, now: 100.021, outputDelay: 0)
        schedule.queueWasDropped()
        schedule.picture(captureTime: 5000.02, arrival: 100.02)
        assertPlays(schedule.sound(captureTime: 5000.02, duration: 0.02, now: 100.041, outputDelay: 0), at: 100.08, dropsQueued: false, followsQueue: false)
    }

    /// When the queue has run out, the next sound does not follow it: it starts anew.
    func testAfterTheQueueRanOutTheNextSoundStartsAnew() {
        var schedule = SoundSchedule()
        schedule.picture(captureTime: 5000, arrival: 100)
        _ = schedule.sound(captureTime: 5000, duration: 0.02, now: 100.021, outputDelay: 0)
        schedule.picture(captureTime: 5000.5, arrival: 100.5)
        assertPlays(schedule.sound(captureTime: 5000.5, duration: 0.02, now: 100.521, outputDelay: 0), at: 100.56, dropsQueued: false, followsQueue: false)
    }
}
