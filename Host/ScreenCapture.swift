import CoreMedia
import ScreenCaptureKit
import SidecarKit

enum CaptureError: Error {
    case displayNotFound(CGDirectDisplayID)
}

/// Streams frames of one display via ScreenCaptureKit as NV12 pixel buffers, and with them the
/// Mac's sound. Capturing the sound changes nothing about how the Mac plays it: the Mac's own
/// speakers go on as they were.
final class ScreenCapture: NSObject, SCStreamOutput, SCStreamDelegate {
    /// Called on `queue` for every frame whose content changed.
    var onFrame: ((CVPixelBuffer, CMTime) -> Void)?
    /// Called on `queue` with each stretch of the Mac's sound, while `capturesSound`.
    var onSound: ((CMSampleBuffer) -> Void)?
    var onStop: ((Error) -> Void)?
    /// Called when macOS stopped the running capture over its sound and the picture has been
    /// started again alone. On a queue of no one's.
    var onSoundLost: (() -> Void)?

    /// Frames are delivered here; anything else that feeds the encoder should run here too.
    let queue = DispatchQueue(label: "sidecarmini.capture", qos: .userInteractive)

    /// What the capture was last asked to show.
    private struct Request: Equatable {
        var displayID: CGDirectDisplayID
        var pixelWidth: Int
        var pixelHeight: Int
        var fps: Int
    }

    /// Guards the six properties below: ScreenCaptureKit reports a stop on a queue of its own.
    private let lock = NSLock()
    private var stream: SCStream?
    private var soundCaptured = false
    private var request: Request?
    /// `stop()` was called: a picture being started again alone is not kept.
    private var ended = false
    /// The stream being started, and a stop it reported before its start returned.
    private var starting: SCStream?
    private var stopWhileStarting: Error?

    /// Whether the running stream captures the Mac's sound with the picture. False when a start
    /// with sound failed, or macOS stopped the capture over its sound, and the picture was
    /// started alone.
    var capturesSound: Bool { lock.withLock { soundCaptured } }

    /// Starts the picture with the Mac's sound. If that fails for a reason other than a refused
    /// Screen Recording permission, it starts the picture alone (`SoundCaptureRule`), and so it
    /// does when macOS later stops the capture over its sound (`streamStopped`).
    func start(displayID: CGDirectDisplayID, pixelWidth: Int, pixelHeight: Int, fps: Int) async throws {
        lock.withLock {
            request = Request(displayID: displayID, pixelWidth: pixelWidth, pixelHeight: pixelHeight, fps: fps)
            ended = false
        }
        let display = try await Self.findDisplay(displayID)
        let filter = SCContentFilter(display: display, excludingWindows: [])
        do {
            try await start(filter, pixelWidth, pixelHeight, fps, sound: true)
        } catch {
            let refused = (error as NSError).domain == SCStreamErrorDomain
                && (error as NSError).code == SCStreamError.userDeclined.rawValue
            guard SoundCaptureRule.afterFailedStart(permissionRefused: refused) == .pictureAlone else { throw error }
            log.error("capture didn't start with sound, starting the picture alone: \(error, privacy: .public)")
            try await start(filter, pixelWidth, pixelHeight, fps, sound: false)
        }
    }

    private func start(_ filter: SCContentFilter, _ pixelWidth: Int, _ pixelHeight: Int, _ fps: Int, sound: Bool) async throws {
        let stream = SCStream(filter: filter, configuration: Self.configuration(pixelWidth, pixelHeight, fps, sound: sound),
                              delegate: self)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        if sound { try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue) }
        lock.withLock {
            starting = stream
            stopWhileStarting = nil
        }
        do {
            try await stream.startCapture()
        } catch {
            // A stop this stream reported while failing to start is not the session's: the
            // caller has the error, and may start again without sound.
            lock.withLock {
                starting = nil
                stopWhileStarting = nil
            }
            throw error
        }
        let stopped: Error? = lock.withLock {
            defer { stopWhileStarting = nil }
            starting = nil
            self.stream = stream
            soundCaptured = sound
            return stopWhileStarting
        }
        if let stopped { streamStopped(stopped, capturedSound: sound) }
    }

    /// The running stream stopped by itself. When macOS names the sound as the reason
    /// (`SoundCaptureRule.afterStop`), the picture is started again alone and the session goes
    /// on. Any other stop, and a picture that does not start again, is the session's to hear.
    private func streamStopped(_ error: Error, capturedSound: Bool) {
        let reason = error as NSError
        guard SoundCaptureRule.afterStop(domain: reason.domain, code: reason.code, capturedSound: capturedSound) == .pictureAlone else {
            onStop?(error)
            return
        }
        log.error("capture stopped over its sound, starting the picture alone: \(error, privacy: .public)")
        Task { [self] in
            do {
                try await startAgainWithoutSound()
            } catch {
                log.error("the picture didn't start again: \(error, privacy: .public)")
                onStop?(error)
            }
        }
    }

    private func startAgainWithoutSound() async throws {
        let request: Request? = lock.withLock {
            stream = nil
            soundCaptured = false
            return ended ? nil : self.request
        }
        guard let request else { return }
        let display = try await Self.findDisplay(request.displayID)
        try await start(SCContentFilter(display: display, excludingWindows: []), request.pixelWidth, request.pixelHeight,
                        request.fps, sound: false)
        // `stop()` may have been called, or the display's mode changed, while it started.
        let (unwanted, latest): (SCStream?, Request?) = lock.withLock {
            guard ended else { return (nil, self.request) }
            defer { stream = nil }
            return (stream, nil)
        }
        if let unwanted {
            try? await unwanted.stopCapture()
            return
        }
        guard let latest else { return }
        onSoundLost?()
        if latest != request {
            try? await update(displayID: latest.displayID, pixelWidth: latest.pixelWidth, pixelHeight: latest.pixelHeight, fps: latest.fps)
        }
    }

    /// Follows a display mode change without restarting the stream.
    func update(displayID: CGDirectDisplayID, pixelWidth: Int, pixelHeight: Int, fps: Int) async throws {
        let (stream, sound) = lock.withLock {
            request = Request(displayID: displayID, pixelWidth: pixelWidth, pixelHeight: pixelHeight, fps: fps)
            return (self.stream, soundCaptured)
        }
        guard let stream else { return }
        try await stream.updateConfiguration(Self.configuration(pixelWidth, pixelHeight, fps, sound: sound))
        let display = try await Self.findDisplay(displayID)
        try await stream.updateContentFilter(SCContentFilter(display: display, excludingWindows: []))
    }

    func stop() async {
        let stream: SCStream? = lock.withLock {
            ended = true
            defer { self.stream = nil }
            return self.stream
        }
        guard let stream else { return }
        try? await stream.stopCapture()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        if type == .audio {
            if sampleBuffer.isValid { onSound?(sampleBuffer) }
            return
        }
        guard type == .screen, sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]],
              let rawStatus = attachments.first?[.status] as? Int,
              SCFrameStatus(rawValue: rawStatus) == .complete,
              let pixelBuffer = sampleBuffer.imageBuffer else { return }
        onFrame?(pixelBuffer, sampleBuffer.presentationTimeStamp)
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        // Only the running stream's stop counts. One from a stream that is still starting is
        // kept until its start returns; one from a stream that failed to start, or that
        // `stop()` let go of, is nobody's.
        let capturedSound: Bool? = lock.withLock {
            if stream === self.stream { return soundCaptured }
            if stream === starting { stopWhileStarting = error }
            return nil
        }
        if let capturedSound { streamStopped(error, capturedSound: capturedSound) }
    }

    private static func configuration(_ pixelWidth: Int, _ pixelHeight: Int, _ fps: Int, sound: Bool) -> SCStreamConfiguration {
        let config = SCStreamConfiguration()
        config.width = pixelWidth
        config.height = pixelHeight
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
        config.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        config.queueDepth = 5
        config.showsCursor = true
        if sound {
            // The Mac's sound as the phone plays it: `SoundFrame`'s rate and channels. This
            // app's own sound is left out; it makes none.
            config.capturesAudio = true
            config.excludesCurrentProcessAudio = true
            config.sampleRate = SoundFrame.sampleRate
            config.channelCount = SoundFrame.channels
        }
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
