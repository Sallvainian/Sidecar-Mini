import CoreMedia
import SidecarKit
import VideoToolbox

enum EncoderError: Error {
    case createFailed(OSStatus)
}

/// Hardware H.264 encoder tuned for latency over quality: no B-frames, real-time mode,
/// and Apple's low-latency rate control when the hardware offers it.
final class H264Encoder {
    var onFormat: ((VideoFormat) -> Void)?
    var onFrame: ((VideoFrame) -> Void)?

    private let session: VTCompressionSession
    private let lock = NSLock()
    private var keyframeRequested = true
    private var lastTime = CMTime.invalid

    init(width: Int, height: Int, fps: Int, bitrate: Int) throws {
        var session: VTCompressionSession?
        let lowLatency = [kVTVideoEncoderSpecification_EnableLowLatencyRateControl: true] as CFDictionary
        var status = VTCompressionSessionCreate(
            allocator: nil, width: Int32(width), height: Int32(height), codecType: kCMVideoCodecType_H264,
            encoderSpecification: lowLatency, imageBufferAttributes: nil, compressedDataAllocator: nil,
            outputCallback: nil, refcon: nil, compressionSessionOut: &session)
        if status != noErr {
            status = VTCompressionSessionCreate(
                allocator: nil, width: Int32(width), height: Int32(height), codecType: kCMVideoCodecType_H264,
                encoderSpecification: nil, imageBufferAttributes: nil, compressedDataAllocator: nil,
                outputCallback: nil, refcon: nil, compressionSessionOut: &session)
        }
        guard status == noErr, let session else { throw EncoderError.createFailed(status) }
        self.session = session

        let properties: [CFString: Any] = [
            kVTCompressionPropertyKey_RealTime: true,
            kVTCompressionPropertyKey_ProfileLevel: kVTProfileLevel_H264_ConstrainedHigh_AutoLevel,
            kVTCompressionPropertyKey_AllowFrameReordering: false,
            kVTCompressionPropertyKey_AverageBitRate: bitrate,
            kVTCompressionPropertyKey_ExpectedFrameRate: fps,
            kVTCompressionPropertyKey_MaxKeyFrameInterval: fps * 10,
        ]
        for (key, value) in properties {
            VTSessionSetProperty(session, key: key, value: value as CFTypeRef)
        }
        VTCompressionSessionPrepareToEncodeFrames(session)
    }

    deinit {
        VTCompressionSessionCompleteFrames(session, untilPresentationTimeStamp: .invalid)
        VTCompressionSessionInvalidate(session)
    }

    /// The next encoded frame will be a keyframe (new client, decoder error, dropped frames).
    func requestKeyframe() {
        lock.lock()
        keyframeRequested = true
        lock.unlock()
    }

    /// Call from a single queue; timestamps are forced to increase as VideoToolbox requires.
    func encode(_ pixelBuffer: CVPixelBuffer, at captureTime: CMTime) {
        lock.lock()
        let forceKeyframe = keyframeRequested
        keyframeRequested = false
        lock.unlock()

        var time = captureTime
        if lastTime.isValid, time <= lastTime {
            time = lastTime + CMTime(value: 1, timescale: 1000)
        }
        lastTime = time

        let options = forceKeyframe ? [kVTEncodeFrameOptionKey_ForceKeyFrame: true] as CFDictionary : nil
        VTCompressionSessionEncodeFrame(session, imageBuffer: pixelBuffer, presentationTimeStamp: time,
                                        duration: .invalid, frameProperties: options,
                                        infoFlagsOut: nil) { [weak self] status, _, sample in
            guard status == noErr, let sample else { return }
            self?.emit(sample, time: time)
        }
    }

    private func emit(_ sample: CMSampleBuffer, time: CMTime) {
        let attachments = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false) as? [[CFString: Any]]
        let isKeyframe = (attachments?.first?[kCMSampleAttachmentKey_NotSync] as? Bool) != true

        // Parameter sets go out with every keyframe so a client can join at any keyframe.
        if isKeyframe, let description = sample.formatDescription, let format = Self.parameterSets(description) {
            onFormat?(format)
        }

        guard let block = sample.dataBuffer else { return }
        let length = CMBlockBufferGetDataLength(block)
        var data = Data(count: length)
        let copied = data.withUnsafeMutableBytes {
            CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: length, destination: $0.baseAddress!)
        }
        guard copied == noErr else { return }
        let nanoseconds = time.isValid ? UInt64(max(0, time.seconds) * 1_000_000_000) : 0
        onFrame?(VideoFrame(captureTime: nanoseconds, isKeyframe: isKeyframe, data: data))
    }

    private static func parameterSets(_ description: CMFormatDescription) -> VideoFormat? {
        func parameterSet(_ index: Int) -> Data? {
            var pointer: UnsafePointer<UInt8>?
            var size = 0
            guard CMVideoFormatDescriptionGetH264ParameterSetAtIndex(
                description, parameterSetIndex: index, parameterSetPointerOut: &pointer,
                parameterSetSizeOut: &size, parameterSetCountOut: nil, nalUnitHeaderLengthOut: nil) == noErr,
                  let pointer else { return nil }
            return Data(bytes: pointer, count: size)
        }
        guard let sps = parameterSet(0), let pps = parameterSet(1) else { return nil }
        return VideoFormat(sps: sps, pps: pps)
    }
}
