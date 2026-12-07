import CoreGraphics
import ImageIO
import ScreenCaptureKit
import SidecarKit
import UniformTypeIdentifiers

/// The small pictures of the Mac's displays that the phone's Displays sheet shows. Each is one
/// still picture taken with ScreenCaptureKit's public screenshot call; the stream that carries
/// the phone's picture is not touched. All Displays' picture is put together from the stills
/// of every screen. UNVERIFIED on a real Mac: no test takes a picture.
enum DisplayPictures {
    /// How much the JPEG is squeezed, from 0 (smallest) to 1 (best). The pictures are shown
    /// about 180 points wide, so a middling value is plenty.
    private static let quality = 0.6

    /// One small still of each display asked for, `DisplayPicture.longestSide` pixels on its
    /// longer side at most. A display that macOS does not offer for capture, or whose picture
    /// could not be taken, is left out, and nothing more.
    static func stills(of displayIDs: [CGDirectDisplayID]) async -> [CGDirectDisplayID: CGImage] {
        guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true) else {
            return [:]
        }
        var found: [CGDirectDisplayID: CGImage] = [:]
        for id in Set(displayIDs) {
            guard let display = content.displays.first(where: { $0.displayID == id }) else { continue }
            found[id] = await still(of: display)
        }
        return found
    }

    private static func still(of display: SCDisplay) async -> CGImage? {
        let size = DisplayPicture.size(forWidth: display.width, height: display.height)
        let configuration = SCStreamConfiguration()
        configuration.width = size.width
        configuration.height = size.height
        configuration.showsCursor = false
        let filter = SCContentFilter(display: display, excludingWindows: [])
        return try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
    }

    /// One small JPEG of all screens together, for All Displays: each screen's still drawn
    /// where `AllDisplaysLayout.sheetPicture` puts the screen, as macOS arranges them, on a
    /// black ground, `DisplayPicture.longestSide` pixels on its longer side at most. A screen
    /// with no still stays black; nil when no screen has one, or the picture could not be
    /// made.
    static func jpeg(ofAll screens: [(id: UInt32, frame: CGRect)], stills: [CGDirectDisplayID: CGImage]) -> Data? {
        let layout = AllDisplaysLayout.sheetPicture(frames: screens)
        let width = Int(layout.pictureArea.width), height = Int(layout.pictureArea.height)
        guard width > 0, height > 0, layout.screens.contains(where: { stills[$0.id] != nil }),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.interpolationQuality = .high
        for screen in layout.screens {
            guard let still = stills[screen.id] else { continue }
            // CoreGraphics counts up from the bottom edge, the layout down from the top edge.
            context.draw(still, in: CGRect(x: screen.rect.minX, y: layout.pictureArea.height - screen.rect.maxY,
                                           width: screen.rect.width, height: screen.rect.height))
        }
        return context.makeImage().flatMap(jpeg(of:))
    }

    /// A still as a JPEG; nil when it could not be made.
    static func jpeg(of image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
