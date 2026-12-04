import Foundation

/// Decides which encoded video frames reach the client when the link is slow. It holds no lock
/// of its own: the Mac's `Pipeline` guards it, counts the frames and does the sending.
public struct FrameDropper {
    public enum Decision: Equatable {
        /// From a replaced encoder: neither sent nor counted.
        case ignore
        case send
        /// `requestKeyframe` is true for the first frame dropped and false for the ones after it.
        case drop(requestKeyframe: Bool)
    }

    /// Unsent bytes above which we drop video rather than queue it (adds latency otherwise).
    public static let backlogLimit = 1_500_000

    private var activeEncoder: ObjectIdentifier?
    /// After dropping a frame, later frames can't be decoded until the next keyframe.
    private var droppingUntilKeyframe = false

    public init() {}

    /// A new encoder takes over: frames from any earlier one are ignored from now on.
    public mutating func activate(_ id: ObjectIdentifier) {
        activeEncoder = id
        droppingUntilKeyframe = false
    }

    public func isActive(_ id: ObjectIdentifier) -> Bool {
        activeEncoder == id
    }

    /// What to do with a frame from encoder `id`. `pendingBytes` is the client's unsent bytes,
    /// read only when the answer depends on it.
    public mutating func decide(from id: ObjectIdentifier, isKeyframe: Bool,
                                pendingBytes: @autoclosure () -> Int) -> Decision {
        // Frames still draining from a replaced encoder belong to the old size; never send them.
        guard activeEncoder == id else { return .ignore }
        if isKeyframe {
            droppingUntilKeyframe = false
        } else if droppingUntilKeyframe || pendingBytes() > Self.backlogLimit {
            if !droppingUntilKeyframe {
                droppingUntilKeyframe = true
                return .drop(requestKeyframe: true)
            }
            return .drop(requestKeyframe: false)
        }
        return .send
    }
}
