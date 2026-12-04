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

/// Where the phone's pointer input lands on the Mac's displays. `bounds` and `displays` are in
/// global screen points, as CoreGraphics reports them.
public enum PointerMath {
    /// Normalized client coordinates → global screen points on the display with these `bounds`.
    public static func location(of event: PointerEvent, in bounds: CGRect) -> CGPoint {
        let x = CGFloat(min(max(event.x, 0), 1))
        let y = CGFloat(min(max(event.y, 0), 1))
        return CGPoint(x: min(bounds.minX + x * bounds.width, bounds.maxX - 1),
                       y: min(bounds.minY + y * bounds.height, bounds.maxY - 1))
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
