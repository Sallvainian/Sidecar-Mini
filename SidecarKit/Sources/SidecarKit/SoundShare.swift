import Foundation

/// Where a setting is kept between launches. `UserDefaults` is one; the tests use their own, so
/// no test reads or writes the Mac's settings.
public protocol SettingsStore: AnyObject {
    func object(forKey defaultName: String) -> Any?
    func set(_ value: Any?, forKey defaultName: String)
}

extension UserDefaults: SettingsStore {}

/// The Mac's Share sound switch: whether the Mac sends its sound to the phone. On until the
/// user first turns it off, and kept from then on.
public struct ShareSoundSetting {
    public static let key = "shareSound"

    private let store: SettingsStore

    public init(store: SettingsStore) {
        self.store = store
    }

    public var isOn: Bool {
        // Nothing saved yet reads as on.
        get { store.object(forKey: Self.key) as? Bool ?? true }
        nonmutating set { store.set(newValue, forKey: Self.key) }
    }
}

/// Decides whether the Mac sends the phone a stretch of sound it has just captured. It holds no
/// lock of its own: the Mac's `Pipeline` guards it and does the sending.
///
/// The phone is told nothing when sound stops: the Mac just sends no more, and the phone plays
/// what it has, which is well under a second.
public struct SoundSendRule {
    /// The Share sound switch.
    public var shareSound: Bool
    /// Set once this Mac could not capture its sound; nothing is sent from then on.
    public private(set) var captureFailed = false

    public init(shareSound: Bool) {
        self.shareSound = shareSound
    }

    public mutating func captureDidFail() {
        captureFailed = true
    }

    /// Whether to send the stretch of sound in hand. `pendingBytes` is the client's unsent
    /// bytes, read only when the answer depends on it. Over the limit at which the picture's
    /// frames are dropped, sound is left out too: it would arrive too late to be played, and
    /// the link is better spent on the picture.
    public func sends(pendingBytes: @autoclosure () -> Int) -> Bool {
        shareSound && !captureFailed && pendingBytes() <= FrameDropper.backlogLimit
    }
}

/// What the Mac does when it cannot capture its sound, and what it tells the user.
public enum SoundCaptureRule {
    public enum AfterFailedStart: Equatable {
        /// Start again without sound: the picture goes on alone.
        case pictureAlone
        /// Do not try again: the session fails as it did before the Mac shared its sound.
        case fail
    }

    /// Screen capture did not start when asked to capture sound with the picture.
    /// `permissionRefused`: macOS refused because Screen Recording is not allowed. A second try
    /// would be refused the same way and can show the permission prompt again, so there is none.
    public static func afterFailedStart(permissionRefused: Bool) -> AfterFailedStart {
        permissionRefused ? .fail : .pictureAlone
    }

    public enum AfterStop: Equatable {
        /// Start the picture again without sound: the session goes on.
        case pictureAlone
        /// The picture is lost: the session ends, as it did before the Mac shared its sound.
        case endSession
    }

    /// The domain of ScreenCaptureKit's errors, `SCStreamErrorDomain`. SidecarKit does not
    /// import ScreenCaptureKit, so it and the codes below are written out; a test compares
    /// them with the framework's own.
    public static let captureErrorDomain = "com.apple.ScreenCaptureKit.SCStreamErrorDomain"
    /// ScreenCaptureKit's codes for a capture it stopped over the sound:
    /// `failedToStartAudioCapture` and `failedToStopAudioCapture` (SCError.h).
    public static let soundStopCodes = [-3818, -3819]

    /// Screen capture that was running stopped by itself, with the error whose `domain` and
    /// `code` these are. `capturedSound`: that capture was of the sound too.
    ///
    /// When macOS names the sound as the reason, the picture is started again alone: the Mac
    /// cannot capture its sound, which is no reason to lose the picture. Capture is started with
    /// sound whatever the Share sound switch says, so on such a Mac every session would end
    /// otherwise. A capture that had no sound is not started again, whatever the error says:
    /// there is nothing left to leave out. Any other stop ends the session.
    public static func afterStop(domain: String, code: Int, capturedSound: Bool) -> AfterStop {
        capturedSound && domain == captureErrorDomain && soundStopCodes.contains(code) ? .pictureAlone : .endSession
    }

    public static let failureText = "this Mac can't capture its sound"

    /// The Mac's status line while it streams. `streaming` is the line without sound's part,
    /// such as "Streaming to iPhone over USB".
    public static func status(_ streaming: String, soundCaptureFailed: Bool) -> String {
        soundCaptureFailed ? "\(streaming) — \(failureText)" : streaming
    }
}

/// Turns sound between the numbers the Mac captures and the phone plays (one decimal number from
/// -1 to 1 for each ear and moment) and the bytes of a `SoundFrame`.
public enum SoundSamples {
    /// The bytes of a `SoundFrame` for sound captured as one run of numbers for each ear. Louder
    /// than full scale is cut off at full scale, and a number that is no number is silence. With
    /// runs of different lengths the shorter one decides.
    public static func pcm(left: UnsafeBufferPointer<Float>, right: UnsafeBufferPointer<Float>) -> Data {
        let count = min(left.count, right.count)
        var data = Data(count: count * SoundFrame.bytesPerSample)
        data.withUnsafeMutableBytes { bytes in
            for index in 0..<count {
                bytes.storeBytes(of: wire(left[index]).littleEndian, toByteOffset: index * 4, as: Int16.self)
                bytes.storeBytes(of: wire(right[index]).littleEndian, toByteOffset: index * 4 + 2, as: Int16.self)
            }
        }
        return data
    }

    /// The same for sound captured as one run: left, right, left, right. An odd number at the
    /// end is left out.
    public static func pcm(interleaved samples: UnsafeBufferPointer<Float>) -> Data {
        let count = samples.count / 2 * 2
        var data = Data(count: count * 2)
        data.withUnsafeMutableBytes { bytes in
            for index in 0..<count {
                bytes.storeBytes(of: wire(samples[index]).littleEndian, toByteOffset: index * 2, as: Int16.self)
            }
        }
        return data
    }

    public static func pcm(left: [Float], right: [Float]) -> Data {
        left.withUnsafeBufferPointer { left in
            right.withUnsafeBufferPointer { right in pcm(left: left, right: right) }
        }
    }

    /// Writes the sound in a `SoundFrame`'s bytes as one run of numbers for each ear, at most
    /// `capacity` moments, and returns how many it wrote. Bytes left over at the end, less than
    /// one whole moment, are left out.
    @discardableResult
    public static func decode(_ pcm: Data, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>,
                              capacity: Int) -> Int {
        let count = min(pcm.count / SoundFrame.bytesPerSample, capacity)
        guard count > 0 else { return 0 }
        pcm.withUnsafeBytes { bytes in
            for index in 0..<count {
                let l = Int16(littleEndian: bytes.loadUnaligned(fromByteOffset: index * 4, as: Int16.self))
                let r = Int16(littleEndian: bytes.loadUnaligned(fromByteOffset: index * 4 + 2, as: Int16.self))
                left[index] = Float(l) / 32768
                right[index] = Float(r) / 32768
            }
        }
        return count
    }

    public static func floats(_ pcm: Data) -> (left: [Float], right: [Float]) {
        let count = pcm.count / SoundFrame.bytesPerSample
        var left = [Float](repeating: 0, count: count), right = [Float](repeating: 0, count: count)
        left.withUnsafeMutableBufferPointer { left in
            right.withUnsafeMutableBufferPointer { right in
                guard let l = left.baseAddress, let r = right.baseAddress else { return }
                decode(pcm, left: l, right: r, capacity: count)
            }
        }
        return (left, right)
    }

    /// One number as the wire carries it. 32767 for full scale, so 1 and -1 are equally loud.
    private static func wire(_ sample: Float) -> Int16 {
        guard !sample.isNaN else { return 0 }
        return Int16((max(-1, min(1, sample)) * 32767).rounded())
    }
}
