import ApplicationServices
import CoreGraphics
import SidecarKit

/// Replays the client's pointer and scroll input as real mouse events on the virtual display.
/// Requires the Accessibility permission.
final class InputInjector {
    var displayID: CGDirectDisplayID

    private var heldButton: PointerButton?
    private var lastDown: (time: Date, point: CGPoint, clicks: Int64)?

    init(displayID: CGDirectDisplayID) {
        self.displayID = displayID
    }

    static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    func handle(_ event: PointerEvent) {
        let point = location(of: event)
        let mouseButton: CGMouseButton = event.button == .right ? .right : .left
        let type: CGEventType
        var clickCount: Int64 = 1

        switch event.phase {
        case .hover, .drag:
            switch heldButton {
            case .left: type = .leftMouseDragged
            case .right: type = .rightMouseDragged
            case nil: type = .mouseMoved
            }
        case .down:
            heldButton = event.button
            type = event.button == .right ? .rightMouseDown : .leftMouseDown
            clickCount = nextClickCount(at: point)
        case .up:
            heldButton = nil
            type = event.button == .right ? .rightMouseUp : .leftMouseUp
            clickCount = lastDown?.clicks ?? 1
        }

        guard let cgEvent = CGEvent(mouseEventSource: nil, mouseType: type,
                                    mouseCursorPosition: point, mouseButton: mouseButton) else { return }
        cgEvent.setIntegerValueField(.mouseEventClickState, value: clickCount)
        cgEvent.post(tap: .cghidEventTap)
    }

    func handle(_ event: ScrollEvent) {
        CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                wheel1: event.dy.clamped(to: Int32.self), wheel2: event.dx.clamped(to: Int32.self), wheel3: 0)?
            .post(tap: .cghidEventTap)
    }

    /// A key from the phone's keyboard, typed into whatever app is frontmost on the Mac.
    func handle(_ event: KeyEvent) {
        guard let cgEvent = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(event.keyCode),
                                    keyDown: event.isDown) else { return }
        cgEvent.flags = Self.flags(for: event.modifiers)
        cgEvent.setIntegerValueField(.keyboardEventAutorepeat, value: event.isRepeat ? 1 : 0)
        cgEvent.post(tap: .cghidEventTap)
    }

    /// Trackpad input: moves the Mac's real cursor from wherever it is, across all displays.
    func handle(_ event: RelativePointerEvent) {
        let current = CGEvent(source: nil)?.location ?? .zero
        let mouseButton: CGMouseButton = event.button == .right ? .right : .left
        let type: CGEventType
        var point = current
        var clickCount: Int64 = 1

        switch event.kind {
        case .move:
            point = Self.clampToDisplays(CGPoint(x: current.x + CGFloat(event.dx), y: current.y + CGFloat(event.dy)))
            switch heldButton {
            case .left: type = .leftMouseDragged
            case .right: type = .rightMouseDragged
            case nil: type = .mouseMoved
            }
        case .down:
            heldButton = event.button
            type = event.button == .right ? .rightMouseDown : .leftMouseDown
            clickCount = nextClickCount(at: point)
        case .up:
            heldButton = nil
            type = event.button == .right ? .rightMouseUp : .leftMouseUp
            clickCount = lastDown?.clicks ?? 1
        }

        guard let cgEvent = CGEvent(mouseEventSource: nil, mouseType: type,
                                    mouseCursorPosition: point, mouseButton: mouseButton) else { return }
        cgEvent.flags = Self.flags(for: event.modifiers)
        cgEvent.setIntegerValueField(.mouseEventClickState, value: clickCount)
        if event.kind == .move {
            cgEvent.setIntegerValueField(.mouseEventDeltaX, value: event.dx.clamped(to: Int64.self))
            cgEvent.setIntegerValueField(.mouseEventDeltaY, value: event.dy.clamped(to: Int64.self))
        }
        cgEvent.post(tap: .cghidEventTap)
    }

    private static func flags(for modifiers: KeyModifiers) -> CGEventFlags {
        var flags: CGEventFlags = []
        if modifiers.contains(.shift) { flags.insert(.maskShift) }
        if modifiers.contains(.control) { flags.insert(.maskControl) }
        if modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if modifiers.contains(.command) { flags.insert(.maskCommand) }
        if modifiers.contains(.function) { flags.insert(.maskSecondaryFn) }
        return flags
    }

    /// Keeps the cursor on some display: the nearest point of the nearest one.
    private static func clampToDisplays(_ point: CGPoint) -> CGPoint {
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &ids, &count)
        var best = point
        var bestDistance = CGFloat.infinity
        for id in ids.prefix(Int(count)) {
            let bounds = CGDisplayBounds(id)
            if bounds.contains(point) { return point }
            let clamped = CGPoint(x: min(max(point.x, bounds.minX), bounds.maxX - 1),
                                  y: min(max(point.y, bounds.minY), bounds.maxY - 1))
            let distance = hypot(clamped.x - point.x, clamped.y - point.y)
            if distance < bestDistance {
                best = clamped
                bestDistance = distance
            }
        }
        return best
    }

    /// Normalized client coordinates → global screen points on our display.
    private func location(of event: PointerEvent) -> CGPoint {
        let bounds = CGDisplayBounds(displayID)
        let x = CGFloat(min(max(event.x, 0), 1))
        let y = CGFloat(min(max(event.y, 0), 1))
        return CGPoint(x: min(bounds.minX + x * bounds.width, bounds.maxX - 1),
                       y: min(bounds.minY + y * bounds.height, bounds.maxY - 1))
    }

    /// Double/triple clicks need an increasing click state on quick, nearby presses.
    private func nextClickCount(at point: CGPoint) -> Int64 {
        var clicks: Int64 = 1
        if let last = lastDown,
           Date().timeIntervalSince(last.time) < 0.4,
           hypot(point.x - last.point.x, point.y - last.point.y) < 8 {
            clicks = last.clicks + 1
        }
        lastDown = (Date(), point, clicks)
        return clicks
    }
}
