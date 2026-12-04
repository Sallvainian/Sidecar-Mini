import AVFoundation
import CoreMedia

/// Turns received H.264 into pictures on an `AVSampleBufferDisplayLayer`, which decodes
/// in hardware on both macOS and iOS. Call `setFormat` / `enqueue` from one serial queue.
public final class VideoSink {
    public let layer = AVSampleBufferDisplayLayer()
    /// Called when decoding can't continue until the host sends a keyframe.
    public var onNeedsKeyframe: (() -> Void)?

    private var format: CMVideoFormatDescription?
    private var waitingForKeyframe = true
    private let sizeLock = NSLock()
    private var dimensions = CGSize.zero

    public init() {
        // Fill, not fit: while the host catches up with a rotation the old frame is briefly
        // cropped instead of showing black bars. Once sizes match, fill and fit are identical.
        layer.videoGravity = .resizeAspectFill
        layer.backgroundColor = CGColor(gray: 0, alpha: 1)
    }

    /// Pixel size of the stream currently being shown.
    public var videoSize: CGSize {
        sizeLock.lock(); defer { sizeLock.unlock() }
        return dimensions
    }

    public func setFormat(_ f: VideoFormat) {
        var description: CMFormatDescription?
        let status = f.sps.withUnsafeBytes { sps in
            f.pps.withUnsafeBytes { pps in
                let pointers = [
                    sps.bindMemory(to: UInt8.self).baseAddress!,
                    pps.bindMemory(to: UInt8.self).baseAddress!,
                ]
                return CMVideoFormatDescriptionCreateFromH264ParameterSets(
                    allocator: kCFAllocatorDefault,
                    parameterSetCount: 2,
                    parameterSetPointers: pointers,
                    parameterSetSizes: [f.sps.count, f.pps.count],
                    nalUnitHeaderLength: 4,
                    formatDescriptionOut: &description)
            }
        }
        guard status == noErr, let description else {
            requestKeyframe()
            return
        }
        if let format, !CMFormatDescriptionEqual(format, otherFormatDescription: description) {
            // Keep the last picture up until the first frame of the new size arrives (no flash).
            layer.sampleBufferRenderer.flush(removingDisplayedImage: false, completionHandler: nil)
        }
        format = description
        let d = CMVideoFormatDescriptionGetDimensions(description)
        sizeLock.lock()
        dimensions = CGSize(width: Int(d.width), height: Int(d.height))
        sizeLock.unlock()
    }

    public func enqueue(_ frame: VideoFrame) {
        let renderer = layer.sampleBufferRenderer
        if renderer.status == .failed {
            renderer.flush()
            requestKeyframe()
        }
        guard let format else {
            requestKeyframe()
            return
        }
        if waitingForKeyframe {
            guard frame.isKeyframe else { return }
            waitingForKeyframe = false
        }
        guard let sample = makeSampleBuffer(frame.data, format: format) else { return }
        renderer.enqueue(sample)
    }

    /// Where the picture sits inside `bounds`, matching the layer's aspect-fill gravity.
    /// Input coordinates are computed against this so taps land where the user sees them.
    public func videoRect(in bounds: CGRect) -> CGRect {
        let size = videoSize
        guard size.width > 0, size.height > 0, bounds.width > 0, bounds.height > 0 else { return bounds }
        let scale = max(bounds.width / size.width, bounds.height / size.height)
        let width = size.width * scale
        let height = size.height * scale
        return CGRect(x: bounds.midX - width / 2, y: bounds.midY - height / 2, width: width, height: height)
    }

    /// Drops frames until a fresh keyframe arrives, and asks for one (after frames were skipped).
    public func restartAtKeyframe() {
        requestKeyframe()
    }

    public func reset() {
        layer.sampleBufferRenderer.flush(removingDisplayedImage: true, completionHandler: nil)
        format = nil
        waitingForKeyframe = true
    }

    private func requestKeyframe() {
        waitingForKeyframe = true
        onNeedsKeyframe?()
    }

    private func makeSampleBuffer(_ data: Data, format: CMVideoFormatDescription) -> CMSampleBuffer? {
        var block: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(
            allocator: kCFAllocatorDefault, memoryBlock: nil, blockLength: data.count,
            blockAllocator: kCFAllocatorDefault, customBlockSource: nil, offsetToData: 0,
            dataLength: data.count, flags: kCMBlockBufferAssureMemoryNowFlag,
            blockBufferOut: &block) == noErr, let block else { return nil }
        let copied = data.withUnsafeBytes {
            CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block,
                                          offsetIntoDestination: 0, dataLength: data.count)
        }
        guard copied == noErr else { return nil }

        var sample: CMSampleBuffer?
        var size = data.count
        guard CMSampleBufferCreateReady(
            allocator: kCFAllocatorDefault, dataBuffer: block, formatDescription: format,
            sampleCount: 1, sampleTimingEntryCount: 0, sampleTimingArray: nil,
            sampleSizeEntryCount: 1, sampleSizeArray: &size, sampleBufferOut: &sample) == noErr,
              let sample else { return nil }

        // No timestamps are sent, so tell the renderer to show each frame as soon as it's decoded.
        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: true),
           CFArrayGetCount(attachments) > 0 {
            let dict = unsafeBitCast(CFArrayGetValueAtIndex(attachments, 0), to: CFMutableDictionary.self)
            CFDictionarySetValue(dict,
                                 Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
                                 Unmanaged.passUnretained(kCFBooleanTrue).toOpaque())
        }
        return sample
    }
}
