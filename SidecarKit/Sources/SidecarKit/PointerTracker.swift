import CoreGraphics
import Foundation

/// Turns finger movement into cursor movement with acceleration: slow, careful movement
/// stays precise and a quick flick crosses the screen, like a laptop trackpad.
public struct PointerTracker {
    private var lastTime: CFTimeInterval = 0
    /// Fractional points carried over so slow movement isn't lost to rounding on the Mac.
    private var remainder = CGPoint.zero

    /// Overall speed; 1.0 ≈ one Mac point per finger point at slow speeds.
    public var sensitivity: CGFloat = 1.6

    public init() {}

    public mutating func reset() {
        lastTime = 0
        remainder = .zero
    }

    /// Finger movement in phone points since the last call → cursor movement in Mac points.
    /// `now` is the time of this call in seconds, from a clock that only runs forward.
    public mutating func delta(for movement: CGPoint, now: CFTimeInterval) -> CGPoint {
        let elapsed = lastTime > 0 ? max(now - lastTime, 1.0 / 240) : 1.0 / 60
        lastTime = now
        let speed = hypot(movement.x, movement.y) / elapsed  // points per second
        // Gain rises from 1x when slow to ~3.5x for fast flicks.
        let gain = sensitivity * (1 + min(speed / 600, 2.5))
        let raw = CGPoint(x: movement.x * gain + remainder.x, y: movement.y * gain + remainder.y)
        let whole = CGPoint(x: raw.x.rounded(.towardZero), y: raw.y.rounded(.towardZero))
        remainder = CGPoint(x: raw.x - whole.x, y: raw.y - whole.y)
        return whole
    }
}
