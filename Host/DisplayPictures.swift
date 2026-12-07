import CoreGraphics
import ImageIO
import ScreenCaptureKit
import SidecarKit
import UniformTypeIdentifiers

/// The small pictures of the Mac's displays that the phone's Displays sheet shows. Each is one
/// still picture taken with ScreenCaptureKit's public screenshot call; the stream that carries
/// the phone's picture is not touched. UNVERIFIED on a real Mac: no test takes a picture.
enum DisplayPictures {
    /// How much the JPEG is squeezed, from 0 (smallest) to 1 (best). The pictures are shown
    /// about 180 points wide, so a middling value is plenty.
    private static let quality = 0.6

    /// One small JPEG of each display asked for, `DisplayPicture.longestSide` pixels on its
    /// longer side at most. A display that macOS does not offer for capture, or whose picture
    /// could not be taken or turned into a JPEG, is left out, and nothing more.
    static func jpegs(of displayIDs: [CGDirectDisplayID]) async -> [CGDirectDisplayID: Data] {
        guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true) else {
            return [:]
        }
        var found: [CGDirectDisplayID: Data] = [:]
        for id in Set(displayIDs) {
            guard let display = content.displays.first(where: { $0.displayID == id }) else { continue }
            found[id] = await jpeg(of: display)
        }
        return found
    }

    private static func jpeg(of display: SCDisplay) async -> Data? {
        let size = DisplayPicture.size(forWidth: display.width, height: display.height)
        let configuration = SCStreamConfiguration()
        configuration.width = size.width
        configuration.height = size.height
        configuration.showsCursor = false
        let filter = SCContentFilter(display: display, excludingWindows: [])
        guard let image = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration) else {
            return nil
        }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
