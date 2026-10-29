import CoreGraphics
import Foundation

/// An extra monitor that exists only in software. macOS treats it like a real display
/// (arrangement, windows, Mission Control) until this object is released.
final class VirtualDisplay {
    let displayID: CGDirectDisplayID
    /// Largest width or height this display can switch to without being recreated.
    let maxPixelSide: Int
    private(set) var pixelWidth: Int
    private(set) var pixelHeight: Int
    private let display: CGVirtualDisplay

    /// Creates a HiDPI display whose backing store is `pixelWidth × pixelHeight`
    /// (both must be even) and whose UI is laid out at half that size in points.
    /// The display is sized for a square of `maxPixelSide`, so rotating (or folding to a
    /// smaller screen) only switches modes instead of replacing the display.
    init?(name: String, pixelWidth: Int, pixelHeight: Int, refreshRate: Double, maxPixelSide: Int) {
        precondition(pixelWidth % 2 == 0 && pixelHeight % 2 == 0)
        let descriptor = CGVirtualDisplayDescriptor()
        descriptor.queue = DispatchQueue.main
        descriptor.name = name
        descriptor.maxPixelsWide = UInt32(maxPixelSide)
        descriptor.maxPixelsHigh = UInt32(maxPixelSide)
        // Physical size only feeds the "looks like" DPI macOS reports; aim for a phone-like ~220 ppi.
        let millimeters = Double(maxPixelSide) * 25.4 / 220
        descriptor.sizeInMillimeters = CGSize(width: millimeters, height: millimeters)
        descriptor.vendorID = 0x5344
        descriptor.productID = 0x0001
        // A stable serial lets macOS remember where the user arranged this display.
        descriptor.serialNum = 0x0001

        guard let display = CGVirtualDisplay(descriptor: descriptor),
              display.apply(Self.settings(pixelWidth, pixelHeight, refreshRate)) else { return nil }
        self.display = display
        self.displayID = display.displayID
        self.maxPixelSide = maxPixelSide
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
    }

    func canResize(toWidth width: Int, height: Int) -> Bool {
        max(width, height) <= maxPixelSide
    }

    /// Switches the existing display to a new size (rotation, fold/unfold) without recreating it.
    func resize(pixelWidth: Int, pixelHeight: Int, refreshRate: Double) async -> Bool {
        precondition(pixelWidth % 2 == 0 && pixelHeight % 2 == 0)
        guard canResize(toWidth: pixelWidth, height: pixelHeight),
              display.apply(Self.settings(pixelWidth, pixelHeight, refreshRate)) else { return false }
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        return await selectHiDPIMode()
    }

    /// Every mode macOS offers for this display, as "points@pixels", for logging.
    var availableModes: [String] {
        allModes().map { "\($0.width)x\($0.height)@\($0.pixelWidth)x\($0.pixelHeight)" }
    }

    /// The refresh rate macOS is actually running the display at.
    var currentRefreshRate: Double {
        CGDisplayCopyDisplayMode(displayID)?.refreshRate ?? 0
    }

    /// macOS may bring the display up at 1x; switch to the mode that lays out at half the
    /// pixel size so the UI is the right physical size on a high-density phone screen.
    /// The mode list updates asynchronously, so this retries briefly.
    func selectHiDPIMode() async -> Bool {
        for _ in 0..<30 {
            if let current = CGDisplayCopyDisplayMode(displayID), isHiDPI(current) { return true }
            if let mode = allModes().first(where: isHiDPI),
               CGDisplaySetDisplayMode(displayID, mode, nil) == .success {
                return true
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    private static func settings(_ pixelWidth: Int, _ pixelHeight: Int, _ refreshRate: Double) -> CGVirtualDisplaySettings {
        let settings = CGVirtualDisplaySettings()
        settings.hiDPI = 1
        settings.modes = [CGVirtualDisplayMode(width: UInt32(pixelWidth / 2), height: UInt32(pixelHeight / 2),
                                               refreshRate: refreshRate)]
        return settings
    }

    private func isHiDPI(_ mode: CGDisplayMode) -> Bool {
        mode.pixelWidth == pixelWidth && mode.pixelHeight == pixelHeight && mode.width * 2 == pixelWidth
    }

    private func allModes() -> [CGDisplayMode] {
        let options = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
        return CGDisplayCopyAllDisplayModes(displayID, options) as? [CGDisplayMode] ?? []
    }
}
