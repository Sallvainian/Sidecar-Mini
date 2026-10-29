import CoreMedia
import ScreenCaptureKit

enum CaptureError: Error {
    case displayNotFound(CGDirectDisplayID)
}

/// Streams frames of one display via ScreenCaptureKit as NV12 pixel buffers.
final class ScreenCapture: NSObject, SCStreamOutput, SCStreamDelegate {
    /// Called on `queue` for every frame whose content changed.
    var onFrame: ((CVPixelBuffer, CMTime) -> Void)?
    var onStop: ((Error) -> Void)?

    /// Frames are delivered here; anything else that feeds the encoder should run here too.
    let queue = DispatchQueue(label: "sidecarmini.capture", qos: .userInteractive)
    private var stream: SCStream?

    func start(displayID: CGDirectDisplayID, pixelWidth: Int, pixelHeight: Int, fps: Int) async throws {
        let display = try await Self.findDisplay(displayID)
        let stream = SCStream(filter: SCContentFilter(display: display, excludingWindows: []),
                              configuration: Self.configuration(pixelWidth, pixelHeight, fps), delegate: self)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        try await stream.startCapture()
        self.stream = stream
    }

    /// Follows a display mode change without restarting the stream.
    func update(displayID: CGDirectDisplayID, pixelWidth: Int, pixelHeight: Int, fps: Int) async throws {
        guard let stream else { return }
        try await stream.updateConfiguration(Self.configuration(pixelWidth, pixelHeight, fps))
        let display = try await Self.findDisplay(displayID)
        try await stream.updateContentFilter(SCContentFilter(display: display, excludingWindows: []))
    }

    func stop() async {
        guard let stream else { return }
        self.stream = nil
        try? await stream.stopCapture()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]],
              let rawStatus = attachments.first?[.status] as? Int,
              SCFrameStatus(rawValue: rawStatus) == .complete,
              let pixelBuffer = sampleBuffer.imageBuffer else { return }
        onFrame?(pixelBuffer, sampleBuffer.presentationTimeStamp)
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        onStop?(error)
    }

    private static func configuration(_ pixelWidth: Int, _ pixelHeight: Int, _ fps: Int) -> SCStreamConfiguration {
        let config = SCStreamConfiguration()
        config.width = pixelWidth
        config.height = pixelHeight
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
        config.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        config.queueDepth = 5
        config.showsCursor = true
        return config
    }

    /// A freshly created or resized virtual display can take a moment to show up in shareable content.
    private static func findDisplay(_ displayID: CGDirectDisplayID) async throws -> SCDisplay {
        for _ in 0..<30 {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            if let display = content.displays.first(where: { $0.displayID == displayID }) { return display }
            try await Task.sleep(for: .milliseconds(100))
        }
        throw CaptureError.displayNotFound(displayID)
    }
}
