import CoreGraphics
import Foundation

/// Where a dragged display lands among the others. Coordinates are global points.
public enum DisplaySnapping {
    /// Where `moving` would land if dropped at `origin`: flush against the nearest edge of
    /// another display, overlapping it by at least a little so macOS keeps them adjacent.
    public static func snappedOrigin(moving: CGRect, others: [CGRect], proposed origin: CGPoint) -> CGPoint {
        let size = moving.size
        let minOverlap: CGFloat = 40
        var best = origin
        var bestDistance = CGFloat.infinity

        for f in others {
            let clampedX = min(max(origin.x, f.minX - size.width + minOverlap), f.maxX - minOverlap)
            let clampedY = min(max(origin.y, f.minY - size.height + minOverlap), f.maxY - minOverlap)
            let candidates = [
                CGPoint(x: f.minX - size.width, y: clampedY),  // left of it
                CGPoint(x: f.maxX, y: clampedY),               // right of it
                CGPoint(x: clampedX, y: f.minY - size.height), // above it
                CGPoint(x: clampedX, y: f.maxY),               // below it
            ]
            for candidate in candidates {
                let overlapsAnother = others.contains {
                    $0.intersects(CGRect(origin: candidate, size: size).insetBy(dx: 1, dy: 1))
                }
                let distance = hypot(candidate.x - origin.x, candidate.y - origin.y)
                if !overlapsAnother, distance < bestDistance {
                    best = candidate
                    bestDistance = distance
                }
            }
        }
        return CGPoint(x: best.x.rounded(), y: best.y.rounded())
    }
}
