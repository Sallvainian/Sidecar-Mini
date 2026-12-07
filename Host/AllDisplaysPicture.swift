import CoreImage
import CoreMedia
import CoreVideo
import ScreenCaptureKit
import SidecarKit

enum AllDisplaysError: Error {
    /// macOS lists no screen to draw.
    case noScreens
}

/// The every-screen picture of All Displays: keeps the latest frame of each Mac screen and
/// draws them all into one frame the size of the phone's picture, each screen where
/// `AllDisplaysLayout` puts it, on a black ground. It draws when a screen has shown something
/// new, and at most `fps` times a second.
///
/// Every call, and `onFrame`, is on the one queue it is given: the pipeline's capture queue,
/// where the phone display's own frames arrive and the encoder is fed.
/// UNVERIFIED on a real Mac: no test draws a picture.
final class AllDisplaysPicture {
    /// Called with each frame drawn, and the moment it was drawn on the host clock.
    var onFrame: ((CVPixelBuffer, CMTime) -> Void)?

    private let queue: DispatchQueue
    private var layout: AllDisplaysLayout
    private var fps: Int
    /// The latest frame of each screen that has delivered one. ScreenCaptureKit sends nothing
    /// while a screen shows nothing new, so a frame is kept until the next one.
    private var latest: [CGDirectDisplayID: CVPixelBuffer] = [:]
    /// Whether a screen has a frame, or the layout a change, that no drawn frame shows yet.
    private var hasNews = false
    private var timer: DispatchSourceTimer?
    private var pool: CVPixelBufferPool?
    private var poolSize = (width: 0, height: 0)
    private let context = CIContext()
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    init(layout: AllDisplaysLayout, fps: Int, queue: DispatchQueue) {
        self.layout = layout
        self.fps = fps
        self.queue = queue
    }

    /// Every screen of the Mac that copies no other, with its frame in global screen points,
    /// as macOS arranges them: the list the Arrange Displays window shows
    /// (`DisplayArranger.refresh`). The phone's own display is one of them while it is an
    /// extra screen.
    static func screenFrames() -> [(id: UInt32, frame: CGRect)] {
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &ids, &count)
        return ids.prefix(Int(count))
            .filter { CGDisplayMirrorsDisplay($0) == kCGNullDirectDisplay }
            .map { (id: $0, frame: CGDisplayBounds($0)) }
    }

    /// Starts drawing: at once what the screens have delivered so far, then again whenever one
    /// delivers a new frame.
    func start() {
        hasNews = true
        startTimer()
    }

    func stop() {
        timer?.cancel()
        timer = nil
        latest.removeAll()
        pool = nil
    }

    /// A new layout: screens added, removed, moved or resized, or a new size for the phone's
    /// picture. The frames of screens that are gone are let go, and the picture is drawn anew.
    func set(layout: AllDisplaysLayout, fps: Int) {
        self.layout = layout
        latest = latest.filter { entry in layout.screens.contains { $0.id == entry.key } }
        hasNews = true
        if fps != self.fps {
            self.fps = fps
            if timer != nil { startTimer() }
        }
    }

    /// A screen's newest frame; nil when the screen's stream has ended, and its place goes
    /// black. A frame of a screen the layout does not have, such as one still on its way from
    /// a stream that is being stopped, is not kept.
    func setFrame(_ frame: CVPixelBuffer?, for screen: CGDirectDisplayID) {
        guard layout.screens.contains(where: { $0.id == screen }) else { return }
        latest[screen] = frame
        hasNews = true
    }

    private func startTimer() {
        timer?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        let interval = 1 / Double(max(1, fps))
        timer.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(1))
        timer.setEventHandler { [weak self] in self?.draw() }
        self.timer = timer
        timer.resume()
    }

    private func draw() {
        guard hasNews, !layout.screens.isEmpty else { return }
        let width = Int(layout.pictureArea.width), height = Int(layout.pictureArea.height)
        // Without a buffer the news stays news, and the next tick tries again.
        guard let buffer = makeBuffer(width: width, height: height) else { return }
        hasNews = false
        let area = CGRect(x: 0, y: 0, width: width, height: height)
        var picture = CIImage(color: .black).cropped(to: area)
        for screen in layout.screens {
            guard let frame = latest[screen.id] else { continue }
            let image = CIImage(cvPixelBuffer: frame)
            guard image.extent.width > 0, image.extent.height > 0 else { continue }
            // Core Image counts up from the bottom edge, the layout down from the top edge.
            let place = CGRect(x: screen.rect.minX, y: area.height - screen.rect.maxY,
                               width: screen.rect.width, height: screen.rect.height)
            let placed = image.clampedToExtent()
                .transformed(by: CGAffineTransform(scaleX: place.width / image.extent.width, y: place.height / image.extent.height))
                .transformed(by: CGAffineTransform(translationX: place.minX, y: place.minY))
                .cropped(to: place)
            picture = placed.composited(over: picture)
        }
        context.render(picture, to: buffer, bounds: area, colorSpace: colorSpace)
        onFrame?(buffer, CMClockGetTime(CMClockGetHostTimeClock()))
    }

    /// An empty frame of the picture's size, in a format the encoder takes as it is.
    private func makeBuffer(width: Int, height: Int) -> CVPixelBuffer? {
        guard width > 0, height > 0 else { return nil }
        if pool == nil || poolSize != (width, height) {
            let attributes: [CFString: Any] = [
                kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey: width,
                kCVPixelBufferHeightKey: height,
                kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary,
            ]
            var made: CVPixelBufferPool?
            CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &made)
            pool = made
            poolSize = (width, height)
        }
        guard let pool else { return nil }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        return buffer
    }
}

/// One picture-only ScreenCaptureKit stream for each Mac screen other than the phone's own,
/// while All Displays is the choice. The phone display's stream (`ScreenCapture`) is left as
/// it is: it carries the Mac's sound and has restart rules of its own, which these streams
/// must not share. Each screen is captured at the size it is drawn at.
/// UNVERIFIED on a real Mac: no test captures a screen.
@MainActor
final class OtherScreenStreams {
    private let phoneDisplay: CGDirectDisplayID
    private let queue: DispatchQueue
    /// Called on `queue` with each new frame of a screen, and with nil when its stream ended.
    private let onFrame: (CGDirectDisplayID, CVPixelBuffer?) -> Void
    private var streams: [CGDirectDisplayID: ScreenStream] = [:]
    /// Whether a screen of the last layout has no stream: macOS did not offer it for capture
    /// yet, as just after it was plugged in, or its stream ended by itself. `follow` again
    /// starts it.
    private(set) var isWaiting = false

    init(phoneDisplay: CGDirectDisplayID, queue: DispatchQueue, onFrame: @escaping (CGDirectDisplayID, CVPixelBuffer?) -> Void) {
        self.phoneDisplay = phoneDisplay
        self.queue = queue
        self.onFrame = onFrame
    }

    /// Makes the streams fit a layout: stops those of screens that are gone, starts one for
    /// each new screen, and changes the size of those whose screen is drawn at another size.
    /// A screen macOS does not offer for capture is left black and waited for. Throws when
    /// macOS refuses its list of screens or a stream does not start; the streams that run are
    /// then left running, for the caller to stop.
    func follow(_ layout: AllDisplaysLayout, fps: Int) async throws {
        isWaiting = false
        let wanted = layout.screens.filter { $0.id != phoneDisplay }
        for (id, stream) in streams where !wanted.contains(where: { $0.id == id }) {
            streams[id] = nil
            await stream.stop()
        }
        var offered: [SCDisplay]?
        for screen in wanted {
            let width = max(2, Int(screen.rect.width.rounded())), height = max(2, Int(screen.rect.height.rounded()))
            if let stream = streams[screen.id] {
                try await stream.resize(width: width, height: height, fps: fps)
                continue
            }
            if offered == nil {
                offered = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true).displays
            }
            guard let display = offered?.first(where: { $0.displayID == screen.id }) else {
                isWaiting = true
                continue
            }
            let stream = ScreenStream()
            let id = screen.id
            stream.onFrame = { [onFrame] frame in onFrame(id, frame) }
            stream.onStop = { [weak self, weak stream, queue, onFrame] error in
                // ScreenCaptureKit calls this on a queue of its own.
                Task { @MainActor in
                    guard let self, let stream, self.streams[id] === stream else { return }
                    log.error("the stream of screen \(id) ended by itself: \(error, privacy: .public)")
                    self.streams[id] = nil
                    self.isWaiting = true
                    queue.async { onFrame(id, nil) }
                }
            }
            try await stream.start(display, width: width, height: height, fps: fps, queue: queue)
            streams[id] = stream
        }
    }

    func stop() async {
        let running = streams.values
        streams.removeAll()
        isWaiting = false
        for stream in running { await stream.stop() }
    }
}

/// One screen's picture, without sound, as BGRA frames of the size asked for.
private final class ScreenStream: NSObject, SCStreamOutput, SCStreamDelegate {
    /// Called on the queue given to `start` for every frame whose content changed.
    var onFrame: ((CVPixelBuffer) -> Void)?
    /// Called on a queue of ScreenCaptureKit's own when the stream ended with an error.
    var onStop: ((Error) -> Void)?

    private var stream: SCStream?
    private var size = (width: 0, height: 0, fps: 0)

    @MainActor
    func start(_ display: SCDisplay, width: Int, height: Int, fps: Int, queue: DispatchQueue) async throws {
        let stream = SCStream(filter: SCContentFilter(display: display, excludingWindows: []),
                              configuration: Self.configuration(width, height, fps), delegate: self)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        try await stream.startCapture()
        self.stream = stream
        size = (width, height, fps)
    }

    /// Follows a new size or frame rate without restarting the stream; nothing when neither
    /// changed.
    @MainActor
    func resize(width: Int, height: Int, fps: Int) async throws {
        guard let stream, size != (width, height, fps) else { return }
        try await stream.updateConfiguration(Self.configuration(width, height, fps))
        size = (width, height, fps)
    }

    @MainActor
    func stop() async {
        let stream = stream
        self.stream = nil
        try? await stream?.stopCapture()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]],
              let rawStatus = attachments.first?[.status] as? Int,
              SCFrameStatus(rawValue: rawStatus) == .complete,
              let pixelBuffer = sampleBuffer.imageBuffer else { return }
        onFrame?(pixelBuffer)
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        onStop?(error)
    }

    private static func configuration(_ width: Int, _ height: Int, _ fps: Int) -> SCStreamConfiguration {
        let config = SCStreamConfiguration()
        config.width = width
        config.height = height
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(max(1, fps)))
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.queueDepth = 5
        config.showsCursor = true
        return config
    }
}
