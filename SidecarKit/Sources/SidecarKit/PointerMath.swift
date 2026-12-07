import CoreGraphics
import Foundation

/// Double/triple clicks need an increasing click state on quick, nearby presses.
public struct ClickCounter {
    /// The most recent press: when and where it was, and the click state it was given.
    public private(set) var lastDown: (time: Date, point: CGPoint, clicks: Int64)?

    public init() {}

    /// The click state for a press at `point` at the time `now`, which becomes the latest press.
    public mutating func nextClickCount(at point: CGPoint, now: Date) -> Int64 {
        var clicks: Int64 = 1
        if let last = lastDown,
           now.timeIntervalSince(last.time) < 0.4,
           hypot(point.x - last.point.x, point.y - last.point.y) < 8 {
            clicks = last.clicks + 1
        }
        lastDown = (now, point, clicks)
        return clicks
    }
}

/// Where the phone's pointer input lands on the Mac's displays, and where the Mac's pointer is
/// in the phone's picture. `bounds`, `frame` and `displays` are in global screen points, as
/// CoreGraphics reports them.
public enum PointerMath {
    /// Normalized client coordinates → global screen points on the display with these `bounds`.
    public static func location(of event: PointerEvent, in bounds: CGRect) -> CGPoint {
        let x = CGFloat(min(max(event.x, 0), 1))
        let y = CGFloat(min(max(event.y, 0), 1))
        return CGPoint(x: min(bounds.minX + x * bounds.width, bounds.maxX - 1),
                       y: min(bounds.minY + y * bounds.height, bounds.maxY - 1))
    }

    /// Global screen point → where it is in the picture that stands for `frame`: the inverse of
    /// `location(of:in:)`, as `(point − frame.origin) / frame.size`. The Mac app calls it with
    /// its pointer and the part of the Mac the phone's picture shows.
    ///
    /// Never moved to the nearest edge: a point left of or above the frame gives a number below
    /// 0, and one right of or below it a number above 1, so the phone can tell that the pointer
    /// is on another screen. Nil, "nothing to send", for a frame with no width or height, a null
    /// or infinite frame, and a point that is no number, so the answer is never NaN or infinity.
    public static func position(of point: CGPoint, in frame: CGRect) -> PointerPosition? {
        guard !frame.isNull, !frame.isInfinite, frame.width > 0, frame.height > 0,
              frame.minX.isFinite, frame.minY.isFinite, frame.width.isFinite, frame.height.isFinite,
              point.x.isFinite, point.y.isFinite else { return nil }
        let x = Float((point.x - frame.minX) / frame.width)
        let y = Float((point.y - frame.minY) / frame.height)
        // A point so far away that the share has no place in a `Float`.
        guard x.isFinite, y.isFinite else { return nil }
        return PointerPosition(x: x, y: y)
    }

    /// Keeps the cursor on some display: the nearest point of the nearest one.
    public static func clampToDisplays(_ point: CGPoint, displays: [CGRect]) -> CGPoint {
        var best = point
        var bestDistance = CGFloat.infinity
        for bounds in displays {
            if bounds.contains(point) { return point }
            let clamped = CGPoint(x: min(max(point.x, bounds.minX), bounds.maxX - 1),
                                  y: min(max(point.y, bounds.minY), bounds.maxY - 1))
            let distance = hypot(clamped.x - point.x, clamped.y - point.y)
            if distance < bestDistance {
                best = clamped
                bestDistance = distance
            }
        }
        return best
    }
}

/// Decides when the Mac sends the phone its pointer's position in the picture: whenever the
/// position differs from the last one sent, and never otherwise.
///
/// It has no clock of its own. The Mac app calls `check` every `checkEvery` seconds while a
/// phone's display is streaming, with the position `PointerMath.position` gives. Each new
/// phone gets a new rule, and with it the position as it stands.
public struct PointerPositionSendRule {
    /// Seconds between two checks: one for each picture at 60 pictures a second.
    public static let checkEvery: TimeInterval = 1.0 / 60

    /// The position the phone has; nil until one was sent.
    public private(set) var lastSent: PointerPosition?

    public init() {}

    /// The position to send now, or nil for "send nothing": when the pointer has not moved
    /// since the last one sent, and when there is no position (no usable frame), which is
    /// neither sent nor remembered.
    public mutating func check(_ position: PointerPosition?) -> PointerPosition? {
        guard let position, position != lastSent else { return nil }
        lastSent = position
        return position
    }
}
