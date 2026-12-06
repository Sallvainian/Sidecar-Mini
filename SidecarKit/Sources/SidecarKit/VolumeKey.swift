import Foundation

/// The numbers the Mac app needs to act like a real volume key.
///
/// The phone sends volume up and down as ordinary key messages (`MacKey.volumeUp`, `.volumeDown`).
/// A plain key event with those codes leaves the Mac's volume where it was, so the Mac app posts
/// what a hardware volume key makes instead: a system-defined event with `eventSubtype`, whose
/// `data1` names the key and whether it went down or came up.
///
/// Measured once with a script on macOS 27.3 (2026-12-05): pressed then released at once moves the
/// output volume one step. Pressed with no release, macOS repeats by itself until the volume
/// reaches an end, so the Mac app always posts the two together and ignores the phone's own
/// key-up. The Mac app's own posting of these events has not been tried on a Mac.
public enum VolumeKey: Equatable, Sendable {
    case up, down

    /// Nil for every key code that is not a volume key.
    public init?(keyCode: UInt16) {
        switch keyCode {
        case MacKey.volumeUp: self = .up
        case MacKey.volumeDown: self = .down
        default: return nil
        }
    }

    /// The subtype of the system-defined event that carries the keys macOS handles itself
    /// (volume, brightness, play).
    public static let eventSubtype: Int16 = 8

    /// The key's number inside that event: 0 is sound up, 1 is sound down.
    public var systemKey: Int {
        switch self {
        case .up: 0
        case .down: 1
        }
    }

    /// 0xA says the key went down, 0xB that it came up.
    private func state(pressed: Bool) -> Int { pressed ? 0xA : 0xB }

    /// The event's first data field: the key's number in bits 16 and up, the state in bits 8 to 15.
    public func data1(pressed: Bool) -> Int {
        systemKey << 16 | state(pressed: pressed) << 8
    }

    /// The event's modifier flags: the same state, again in bits 8 to 15.
    public func modifierFlags(pressed: Bool) -> UInt {
        UInt(state(pressed: pressed)) << 8
    }
}
