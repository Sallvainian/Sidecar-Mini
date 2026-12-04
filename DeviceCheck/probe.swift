import AppKit

// Records what the Mac receives from the phone, one JSON object per line, for DeviceCheck/run.py.
//
// - Clicks, drags and scrolls: a plain panel covers the phone's display and writes down each one
//   that lands on it. The panel never becomes the active window, so it does not take the
//   keyboard away from whoever is using the Mac.
// - Keys and trackpad moves: an event tap picks out the events the Mac app itself posted (they
//   carry its process ID). Its key presses are written down and then dropped, so nothing the
//   check types reaches a real app. The tap needs the Accessibility permission for the terminal
//   this runs in; without it the line {"type":"keyTap","available":false} tells run.py to skip
//   the typing steps.
//
// usage: probe <log file> <process ID of the Mac app>

let logPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/dev/stdout"
let hostPID = CommandLine.arguments.count > 2 ? Int64(CommandLine.arguments[2]) ?? -1 : -1
FileManager.default.createFile(atPath: logPath, contents: nil)
let logHandle = FileHandle(forWritingAtPath: logPath)!
logHandle.seekToEndOfFile()

func record(_ type: String, _ fields: [String: Any] = [:]) {
    var line = fields
    line["type"] = type
    line["t"] = Date().timeIntervalSince1970
    guard let data = try? JSONSerialization.data(withJSONObject: line, options: [.sortedKeys]) else { return }
    logHandle.write(data)
    logHandle.write(Data([0x0A]))
}

var eventTap: CFMachPort?

func tapped(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, context: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let eventTap { CGEvent.tapEnable(tap: eventTap, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    // Everything a person does at the Mac passes through untouched.
    guard event.getIntegerValueField(.eventSourceUnixProcessID) == hostPID else { return Unmanaged.passUnretained(event) }
    switch type {
    case .keyDown:
        let flags = event.flags
        record("keyDown", ["chars": NSEvent(cgEvent: event)?.charactersIgnoringModifiers ?? "",
                           "keyCode": Int(event.getIntegerValueField(.keyboardEventKeycode)),
                           "command": flags.contains(.maskCommand), "shift": flags.contains(.maskShift),
                           "control": flags.contains(.maskControl), "option": flags.contains(.maskAlternate),
                           "repeat": event.getIntegerValueField(.keyboardEventAutorepeat) != 0])
        return nil
    case .keyUp, .flagsChanged:
        return nil
    case .mouseMoved, .leftMouseDragged, .rightMouseDragged:
        record("hostMove", ["dx": Int(event.getIntegerValueField(.mouseEventDeltaX)),
                            "dy": Int(event.getIntegerValueField(.mouseEventDeltaY))])
        return Unmanaged.passUnretained(event)
    default:
        return Unmanaged.passUnretained(event)
    }
}

final class ProbeView: NSView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// Position as a fraction of the display, measured from the top-left like the phone does.
    private func place(_ event: NSEvent) -> [String: Any] {
        let point = convert(event.locationInWindow, from: nil)
        return ["x": Double(point.x / bounds.width), "y": Double(1 - point.y / bounds.height),
                "clicks": event.clickCount]
    }

    override func mouseDown(with event: NSEvent) { record("leftDown", place(event)) }
    override func mouseDragged(with event: NSEvent) { record("leftDragged", place(event)) }
    override func mouseUp(with event: NSEvent) { record("leftUp", place(event)) }
    override func rightMouseDown(with event: NSEvent) { record("rightDown", place(event)) }
    override func rightMouseUp(with event: NSEvent) { record("rightUp", place(event)) }
    override func scrollWheel(with event: NSEvent) {
        record("scroll", ["dx": Double(event.scrollingDeltaX), "dy": Double(event.scrollingDeltaY)])
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0.12, alpha: 1).setFill()
        bounds.fill()
        let text = "Sidecar Mini device check\nThis window records the input the phone sends."
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [.foregroundColor: NSColor(white: 0.7, alpha: 1),
                                                         .font: NSFont.systemFont(ofSize: 22), .paragraphStyle: style]
        text.draw(in: bounds.insetBy(dx: 20, dy: bounds.height / 2 - 40), withAttributes: attributes)
    }
}

final class Probe: NSObject, NSApplicationDelegate {
    private let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
    private var hadScreen: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.contentView = ProbeView()
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        record("started")

        let mask = [CGEventType.keyDown, .keyUp, .flagsChanged, .mouseMoved, .leftMouseDragged, .rightMouseDragged]
            .reduce(CGEventMask(0)) { $0 | (1 << CGEventMask($1.rawValue)) }
        eventTap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                     eventsOfInterest: mask, callback: tapped, userInfo: nil)
        if let eventTap {
            CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, eventTap, 0), .commonModes)
            CGEvent.tapEnable(tap: eventTap, enable: true)
        }
        record("keyTap", ["available": eventTap != nil])
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.tick() }
    }

    /// The phone's display: the one the Mac app created (`Host/VirtualDisplay.swift` gives it
    /// vendor number 0x5344). It is absent with no session, and while mirroring.
    private func phoneScreen() -> NSScreen? {
        NSScreen.screens.first { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
            else { return false }
            return CGDisplayVendorNumber(id) == 0x5344
        }
    }

    private func tick() {
        if let screen = phoneScreen() {
            if hadScreen != true || panel.frame != screen.frame {
                panel.setFrame(screen.frame, display: true)
                panel.orderFrontRegardless()
                record("screen", ["width": Double(screen.frame.width), "height": Double(screen.frame.height)])
            }
            hadScreen = true
        } else if hadScreen != false {
            panel.orderOut(nil)
            hadScreen = false
            record("noScreen")
        }
    }
}

let application = NSApplication.shared
let probe = Probe()
application.delegate = probe
application.setActivationPolicy(.accessory)
application.run()
