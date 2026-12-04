import Foundation

/// How the Mac sizes the virtual display and the video for a phone's screen.
public enum DisplaySizing {
    /// Keeps the encoder within what H.264 hardware handles comfortably.
    public static let maxPixelSide = 3840

    /// The client's pixel size, capped and rounded to even numbers (H.264 and 2x HiDPI both need that).
    public static func pixelSize(for screen: ScreenInfo) -> (Int, Int) {
        let width = Double(max(screen.widthPixels, 320))
        let height = Double(max(screen.heightPixels, 320))
        let scale = min(1, Double(maxPixelSide) / max(width, height))
        return (Int(width * scale) & ~1, Int(height * scale) & ~1)
    }

    /// Match the client's screen (120 Hz ProMotion phones get 120), within what we can encode.
    public static func frameRate(for screen: ScreenInfo) -> Int {
        min(max(screen.maxRefreshRate, 30), 120)
    }

    public static func bitrate(fps: Int) -> Int {
        fps > 60 ? 30_000_000 : 20_000_000
    }
}
