import XCTest
@testable import SidecarKit
#if canImport(ScreenCaptureKit)
import ScreenCaptureKit
#endif

/// The Mac's decisions about its sound: the Share sound setting, whether a stretch of sound is
/// sent, and what happens when the Mac cannot capture its sound. The Mac app's own code that
/// calls these (`Host/`) needs the real Mac and is untested.
final class SoundShareTests: XCTestCase {
    /// A settings store of the test's own, so no test reads or writes the Mac's settings.
    private final class TestStore: SettingsStore {
        var values: [String: Any] = [:]
        func object(forKey defaultName: String) -> Any? { values[defaultName] }
        func set(_ value: Any?, forKey defaultName: String) { values[defaultName] = value }
    }

    // MARK: - The setting

    /// E03-REQ-17: with nothing saved, Share sound is on.
    func testShareSoundIsOnInAnEmptyStore() {
        let store = TestStore()
        XCTAssertTrue(ShareSoundSetting(store: store).isOn)
        XCTAssertTrue(store.values.isEmpty, "reading the setting saved something")
    }

    /// E03-REQ-09: saved off, a fresh instance on the same store reads off; saved on again, on.
    func testShareSoundIsKeptForAFreshInstance() {
        let store = TestStore()
        ShareSoundSetting(store: store).isOn = false
        XCTAssertEqual(store.values[ShareSoundSetting.key] as? Bool, false)
        XCTAssertEqual(ShareSoundSetting.key, "shareSound")
        XCTAssertFalse(ShareSoundSetting(store: store).isOn)

        ShareSoundSetting(store: store).isOn = true
        XCTAssertTrue(ShareSoundSetting(store: store).isOn)
        XCTAssertEqual(store.values[ShareSoundSetting.key] as? Bool, true)
    }

    /// A value of the wrong kind under the key reads as on, as nothing saved does.
    func testASavedValueThatIsNoSwitchReadsAsOn() {
        let store = TestStore()
        store.values[ShareSoundSetting.key] = "off"
        XCTAssertTrue(ShareSoundSetting(store: store).isOn)
    }

    // MARK: - Whether the Mac sends a stretch of sound

    /// E03-REQ-07, -08: stretches of sound arrive from capture one after another. None is sent
    /// while the switch is off, and the next one after it is turned on is sent.
    func testNothingIsSentWhileTheSwitchIsOffAndTheNextBufferAfterOnIsSent() {
        var rule = SoundSendRule(shareSound: true)
        var sent: [Int] = []
        for buffer in 0..<12 {
            if buffer == 3 { rule.shareSound = false }
            if buffer == 8 { rule.shareSound = true }
            if rule.sends(pendingBytes: 0) { sent.append(buffer) }
        }
        XCTAssertEqual(sent, [0, 1, 2, 8, 9, 10, 11])
    }

    /// A Mac that starts with the switch off sends nothing until it is turned on.
    func testASwitchThatStartsOffSendsNothing() {
        var rule = SoundSendRule(shareSound: false)
        XCTAssertFalse(rule.sends(pendingBytes: 0))
        rule.shareSound = true
        XCTAssertTrue(rule.sends(pendingBytes: 0))
    }

    /// With more unsent bytes than the limit at which the picture's frames are dropped, sound
    /// is not sent; exactly at the limit it still is, as a frame is.
    func testSoundIsLeftOutWhileTheBacklogIsOverTheLimit() {
        let rule = SoundSendRule(shareSound: true)
        XCTAssertTrue(rule.sends(pendingBytes: FrameDropper.backlogLimit))
        XCTAssertFalse(rule.sends(pendingBytes: FrameDropper.backlogLimit + 1))
        XCTAssertTrue(rule.sends(pendingBytes: 0), "the backlog is read anew for each stretch of sound")
    }

    /// The backlog is read only when the answer depends on it: not with the switch off.
    func testTheBacklogIsNotReadWhileTheSwitchIsOff() {
        let rule = SoundSendRule(shareSound: false)
        var reads = 0
        func backlog() -> Int { reads += 1; return 0 }
        XCTAssertFalse(rule.sends(pendingBytes: backlog()))
        XCTAssertEqual(reads, 0)
    }

    // MARK: - When the Mac cannot capture its sound

    /// E03-REQ-10: capture did not start with sound. The rule says to go on with the picture
    /// alone, sends no sound from then on whatever the switch says, and the status line says
    /// that this Mac cannot capture its sound.
    func testAfterAFailedStartThePictureGoesOnAloneAndTheStatusSaysSo() {
        XCTAssertEqual(SoundCaptureRule.afterFailedStart(permissionRefused: false), .pictureAlone)

        var rule = SoundSendRule(shareSound: true)
        XCTAssertFalse(rule.captureFailed)
        rule.captureDidFail()
        XCTAssertTrue(rule.captureFailed)
        XCTAssertFalse(rule.sends(pendingBytes: 0))
        rule.shareSound = false
        rule.shareSound = true
        XCTAssertFalse(rule.sends(pendingBytes: 0), "turning the switch off and on sent sound that cannot be captured")

        let streaming = "Streaming to iPhone Duo over Wi-Fi"
        let status = SoundCaptureRule.status(streaming, soundCaptureFailed: true)
        XCTAssertEqual(status, "Streaming to iPhone Duo over Wi-Fi — this Mac can't capture its sound")
        XCTAssertTrue(status.hasPrefix(streaming), "the status no longer says the picture is streaming")
        XCTAssertTrue(status.contains("this Mac can't capture its sound"))
    }

    /// While sound is captured the status line is the streaming line and nothing more.
    func testTheStatusLineIsUnchangedWhileSoundIsCaptured() {
        let streaming = "Streaming to iPhone Duo over USB"
        XCTAssertEqual(SoundCaptureRule.status(streaming, soundCaptureFailed: false), streaming)
    }

    /// E03-REQ-10, permission refused: macOS refused Screen Recording. There is no second try
    /// without sound; the session fails as it did before the Mac shared its sound.
    func testARefusedPermissionIsNotTriedAgain() {
        XCTAssertEqual(SoundCaptureRule.afterFailedStart(permissionRefused: true), .fail)
    }

    /// E03-REQ-10, a capture that was running: macOS may report that it cannot capture sound
    /// by stopping the capture instead of refusing to start it. The picture goes on alone, and
    /// the status line is the one a failed start gives.
    func testAStopMacOSBlamesOnTheSoundGoesOnWithThePictureAlone() {
        let domain = SoundCaptureRule.captureErrorDomain
        XCTAssertEqual(SoundCaptureRule.afterStop(domain: domain, code: -3818, capturedSound: true), .pictureAlone)
        XCTAssertEqual(SoundCaptureRule.afterStop(domain: domain, code: -3819, capturedSound: true), .pictureAlone)
    }

    /// Any other stop ends the session, as before the Mac shared its sound: other codes of
    /// ScreenCaptureKit (the user stopped it, the display went away, the system stopped it, the
    /// microphone's code, which this app never asks for), the same numbers from another
    /// source, and a stop of a capture that had no sound, which cannot be started with less.
    func testAnyOtherStopEndsTheSession() {
        let domain = SoundCaptureRule.captureErrorDomain
        for code in [-3801, -3802, -3805, -3811, -3815, -3817, -3820, -3821, 0, 3818] {
            XCTAssertEqual(SoundCaptureRule.afterStop(domain: domain, code: code, capturedSound: true), .endSession, "code \(code)")
        }
        XCTAssertEqual(SoundCaptureRule.afterStop(domain: "NSCocoaErrorDomain", code: -3818, capturedSound: true), .endSession)
        XCTAssertEqual(SoundCaptureRule.afterStop(domain: "", code: -3819, capturedSound: true), .endSession)
        XCTAssertEqual(SoundCaptureRule.afterStop(domain: domain, code: -3818, capturedSound: false), .endSession)
        XCTAssertEqual(SoundCaptureRule.afterStop(domain: domain, code: -3819, capturedSound: false), .endSession)
    }

    #if canImport(ScreenCaptureKit)
    /// The domain and codes written out in SidecarKit are ScreenCaptureKit's own.
    func testTheSoundStopCodesAreScreenCaptureKitsOwn() {
        XCTAssertEqual(SoundCaptureRule.captureErrorDomain, SCStreamErrorDomain)
        XCTAssertEqual(SoundCaptureRule.soundStopCodes, [SCStreamError.Code.failedToStartAudioCapture.rawValue,
                                                         SCStreamError.Code.failedToStopAudioCapture.rawValue])
    }
    #endif

    // MARK: - Samples

    /// The Mac captures decimal numbers from -1 to 1 for each ear; the wire carries 16-bit
    /// whole numbers, least significant byte first, left then right.
    func testFloatSamplesBecomeLittleEndian16BitLeftThenRight() {
        let pcm = SoundSamples.pcm(left: [0, 1, -1, 0.5], right: [0.25, -0.5, 0, 1])
        let expected: [Int16] = [0, 8192, 32767, -16384, -32767, 0, 16384, 32767]
        XCTAssertEqual(pcm.count, 16)
        XCTAssertEqual(Array(pcm), expected.flatMap { [UInt8(truncatingIfNeeded: $0), UInt8(truncatingIfNeeded: $0 >> 8)] })
        // One run, left right left right, gives the same bytes.
        let interleaved: [Float] = [0, 0.25, 1, -0.5, -1, 0, 0.5, 1]
        XCTAssertEqual(interleaved.withUnsafeBufferPointer { SoundSamples.pcm(interleaved: $0) }, pcm)
    }

    /// Louder than full scale is cut off at full scale, and a number that is no number is silence.
    func testSamplesOutOfRangeAreCutOffAndNaNIsSilence() {
        let pcm = SoundSamples.pcm(left: [2, -3, .infinity, -.infinity, .nan], right: [.nan, 1.0001, -1.0001, 0, 0])
        let (left, right) = SoundSamples.floats(pcm)
        let full = Float(32767) / 32768
        XCTAssertEqual(left, [full, -full, full, -full, 0])
        XCTAssertEqual(right, [0, full, -full, 0, 0])
    }

    /// Back on the phone the numbers are the ones the Mac captured, to within one step of 16 bits.
    func testSamplesComeBackToWithinOneStep() {
        let left = (0..<960).map { Float(sin(Double($0) * 2 * .pi * 1000 / 48_000)) * 0.5 }
        let right = (0..<960).map { Float($0) / 960 * 2 - 1 }
        let pcm = SoundSamples.pcm(left: left, right: right)
        XCTAssertEqual(pcm.count, 960 * SoundFrame.bytesPerSample)
        let back = SoundSamples.floats(pcm)
        XCTAssertEqual(back.left.count, 960)
        XCTAssertEqual(back.right.count, 960)
        for index in 0..<960 {
            XCTAssertEqual(back.left[index], left[index], accuracy: 1.0 / 16384, "left \(index)")
            XCTAssertEqual(back.right[index], right[index], accuracy: 1.0 / 16384, "right \(index)")
        }
        // Through a message and back, the bytes are the same.
        let frame = SoundFrame(captureTime: 77, pcm: pcm)
        let (type, payload) = Message.sound(frame).encoded()
        XCTAssertEqual(try Message.decode(type: type.rawValue, payload: payload), .sound(frame))
    }

    /// Runs of different lengths, an odd number at the end and bytes that are no whole moment
    /// are cut to what is whole, and nothing is read or written past an end.
    func testUnevenInputIsCutToWholeMoments() {
        XCTAssertEqual(SoundSamples.pcm(left: [0.5, 0.5, 0.5], right: [0.5]).count, 4)
        XCTAssertEqual([Float](repeating: 0.5, count: 5).withUnsafeBufferPointer { SoundSamples.pcm(interleaved: $0) }.count, 8)
        XCTAssertEqual(SoundSamples.pcm(left: [], right: []).count, 0)

        let odd = SoundSamples.floats(Data([0x00, 0x40, 0x00, 0xC0, 0x01]))
        XCTAssertEqual(odd.left, [0.5])
        XCTAssertEqual(odd.right, [-0.5])
        XCTAssertTrue(SoundSamples.floats(Data([1, 2, 3])).left.isEmpty)

        // No more than the room given is written.
        var left = [Float](repeating: 9, count: 3), right = [Float](repeating: 9, count: 3)
        let pcm = SoundSamples.pcm(left: [0.5, 0.5, 0.5], right: [0.5, 0.5, 0.5])
        let wrote = left.withUnsafeMutableBufferPointer { l in
            right.withUnsafeMutableBufferPointer { r in
                SoundSamples.decode(pcm, left: l.baseAddress!, right: r.baseAddress!, capacity: 2)
            }
        }
        XCTAssertEqual(wrote, 2)
        XCTAssertEqual(left, [0.5, 0.5, 9])
        XCTAssertEqual(right, [0.5, 0.5, 9])
    }

    /// A slice of a larger piece of data, as a message's payload is, is read from its own start.
    func testASliceOfDataIsReadFromItsOwnStart() {
        let whole = Data([0xFF, 0xFF, 0xFF, 0x00, 0x40, 0x00, 0xC0])
        let (left, right) = SoundSamples.floats(whole.dropFirst(3))
        XCTAssertEqual(left, [0.5])
        XCTAssertEqual(right, [-0.5])
    }
}
