import Foundation

/// Folds and turns the iPhone Duo simulator from inside a test, so no tool has to run beside it.
///
/// It posts the event Xcode's Device Hub sends for its hidden hinge slider and its rotate
/// buttons: a vendor-defined HID event carrying a small dictionary. The event, its numbers and
/// its fields come from `hinge` by Artem Novichkov (MIT licence,
/// https://github.com/artemnovichkov/hinge, file `hinge_helper.m`), which posts the same event
/// from a helper process. These are private Apple interfaces: an Xcode or simulator update can
/// change them, and then `isAvailable` turns false or the angle stops moving.
enum SimulatorHinge {
    private typealias CreateClient = @convention(c) (CFAllocator?, Int32, CFDictionary?) -> Unmanaged<AnyObject>?
    private typealias CreateEvent = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32,
                                                    UnsafePointer<UInt8>?, CFIndex, UInt32) -> Unmanaged<AnyObject>?
    private typealias DispatchEvent = @convention(c) (AnyObject, AnyObject) -> Void
    private typealias Serialize = @convention(c) (AnyObject, CFOptionFlags) -> Unmanaged<CFData>?

    private static let iokit = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        guard let pointer = dlsym(iokit ?? UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(pointer, to: type)
    }

    private static let createClient = symbol("IOHIDEventSystemClientCreateWithType", as: CreateClient.self)
    private static let createEvent = symbol("IOHIDEventCreateVendorDefinedEvent", as: CreateEvent.self)
    private static let dispatchEvent = symbol("IOHIDEventSystemClientDispatchEvent", as: DispatchEvent.self)
    private static let serialize = symbol("IOCFSerialize", as: Serialize.self)
    /// Kept for the whole run; the events go out through it.
    private static let client: AnyObject? = createClient?(nil, 4, nil)?.takeRetainedValue()

    static var isAvailable: Bool {
        client != nil && createEvent != nil && dispatchEvent != nil && serialize != nil
    }

    /// Moves the hinge from one angle to another in small steps. A jump straight between closed
    /// and open can freeze the simulator, as the `hinge` README warns.
    static func sweep(from: Double, to: Double, seconds: Double = 1) {
        let steps = max(1, Int((seconds * 60).rounded()))
        for step in 0...steps {
            setAngle(from + (to - from) * Double(step) / Double(steps))
            if step < steps { usleep(useconds_t(seconds * 1_000_000 / Double(steps))) }
        }
    }

    /// 0 is closed, 180 is flat.
    static func setAngle(_ degrees: Double) {
        send(source: "hinge-slider-control", type: "range", value: NSNumber(value: min(max(degrees, 0), 180)))
    }

    /// "portrait", "landscape-left", "landscape-right" or "portrait-upside-down".
    static func orient(_ orientation: String) {
        send(source: "orientation-picker-control", type: "enum", value: orientation as NSString)
    }

    private static func send(source: String, type: String, value: AnyObject) {
        guard let client, let createEvent, let dispatchEvent, let serialize else { return }
        let payload: NSDictionary = ["provider": "com.apple.Virtualization.VirtualMachines",
                                     "source": source, "type": type, "value": value]
        guard let data = serialize(payload, 1)?.takeRetainedValue() as Data? else { return }
        let event = data.withUnsafeBytes { bytes in
            createEvent(nil, mach_absolute_time(), 0xFF61, 0x5B, 0,
                        bytes.bindMemory(to: UInt8.self).baseAddress, data.count, 0)?.takeRetainedValue()
        }
        if let event { dispatchEvent(client, event) }
    }
}
