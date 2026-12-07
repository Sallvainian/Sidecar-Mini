import AppKit
import ApplicationServices
import CoreGraphics
import SidecarKit

/// Replays the client's pointer and scroll input as real mouse events on the virtual display,
/// or, while the phone shows every Mac screen in one picture (All Displays), on the screen
/// under the finger. Requires the Accessibility permission.
final class InputInjector {
    var displayID: CGDirectDisplayID

    private var heldButton: PointerButton?
    private var clicks = ClickCounter()
    /// All Displays: which touches on the picture are passed on, and where each lands. Nil
    /// while the picture shows the phone's display alone.
    private var allDisplays: AllDisplaysTouchRule?

    init(displayID: CGDirectDisplayID) {
        self.displayID = displayID
    }

    /// All Displays began, its screens changed (`layout`), or it ended (nil). A touch in
    /// progress goes on by the new layout, and a press that already reached the Mac keeps its
    /// release. UNVERIFIED on a real Mac: `AllDisplaysTouchRule` is tested, posting by it is not.
    func setAllDisplaysLayout(_ layout: AllDisplaysLayout?) {
        guard let layout else {
            allDisplays = nil
            return
        }
        if allDisplays != nil {
            allDisplays?.layout = layout
        } else {
            allDisplays = AllDisplaysTouchRule(layout: layout, pressInProgress: heldButton != nil)
        }
    }

    static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    func handle(_ event: PointerEvent) {
        let point: CGPoint
        if allDisplays != nil {
            // All Displays: the picture holds every screen. A touch on none of them, and the
            // rest of a touch that began on none, is not passed on.
            guard let onAScreen = allDisplays?.point(for: event) else { return }
            point = onAScreen
        } else {
            point = PointerMath.location(of: event, in: CGDisplayBounds(displayID))
        }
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
            clickCount = clicks.nextClickCount(at: point, now: Date())
        case .up:
            heldButton = nil
            type = event.button == .right ? .rightMouseUp : .leftMouseUp
            clickCount = clicks.lastDown?.clicks ?? 1
        }

        guard let cgEvent = CGEvent(mouseEventSource: nil, mouseType: type,
                                    mouseCursorPosition: point, mouseButton: mouseButton) else { return }
        cgEvent.setIntegerValueField(.mouseEventClickState, value: clickCount)
        cgEvent.post(tap: .cghidEventTap)
    }

    /// The session is ending while the phone still has a button pressed (a drag cut off by a lost
    /// connection, say). Its release can no longer arrive, so let go here; otherwise the Mac
    /// would carry on as if the button were held.
    func releaseHeldButton() {
        guard let button = heldButton else { return }
        heldButton = nil
        let point = CGEvent(source: nil)?.location ?? .zero
        CGEvent(mouseEventSource: nil, mouseType: button == .right ? .rightMouseUp : .leftMouseUp,
                mouseCursorPosition: point, mouseButton: button == .right ? .right : .left)?
            .post(tap: .cghidEventTap)
    }

    func handle(_ event: ScrollEvent) {
        // All Displays: a scroll that started on the picture, on no screen, moved no pointer and
        // is not passed on. The trackpad's scrolls always are: the rule tells them from the rest
        // of a scroll on the picture by the pause before them.
        if allDisplays?.passesScroll(at: ProcessInfo.processInfo.systemUptime) == false { return }
        CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                wheel1: event.dy.clamped(to: Int32.self), wheel2: event.dx.clamped(to: Int32.self), wheel3: 0)?
            .post(tap: .cghidEventTap)
    }

    /// A key from the phone's keyboard, typed into whatever app is frontmost on the Mac.
    func handle(_ event: KeyEvent) {
        if let volume = VolumeKey(keyCode: event.keyCode) {
            // A plain key event with a volume key's code changes nothing, so these go out as the
            // event a real volume key makes. Each key-down from the phone, first or repeat, is one
            // step: pressed and released together. The phone's key-up posts nothing: a press left
            // without its release makes macOS repeat by itself, and a connection lost in between
            // would run the volume to an end.
            guard event.isDown else { return }
            postVolumeKey(volume, pressed: true)
            postVolumeKey(volume, pressed: false)
            return
        }
        guard let cgEvent = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(event.keyCode),
                                    keyDown: event.isDown) else { return }
        cgEvent.flags = Self.flags(for: event.modifiers)
        cgEvent.setIntegerValueField(.keyboardEventAutorepeat, value: event.isRepeat ? 1 : 0)
        cgEvent.post(tap: .cghidEventTap)
    }

    /// Dictated text from the phone (message code 25), typed into whatever app is frontmost on
    /// the Mac, as it is written and whatever keyboard layout the Mac uses. `DictationTyping`
    /// plans it, and this only carries the plan out: each piece of text is one key press and
    /// release that carry the piece's characters themselves, in place of a key code for the
    /// layout to turn into a character, and each line break is a press and release of Return.
    /// Every event goes out with no modifier flags, so a key held on the Mac's own keyboard
    /// cannot turn the text into a shortcut. Called on the main thread, and the events are
    /// posted one after another in the plan's order. Public CoreGraphics calls only, under the
    /// Accessibility permission the keys already need.
    ///
    /// UNVERIFIED on a real Mac: the plan is tested (`DictationTests`), posting by it is not.
    /// That an app takes the characters from such an event, in order, with a non-US layout,
    /// is for the user to try (device-checklist.md).
    func type(_ text: String) {
        for step in DictationTyping.plan(for: text) {
            switch step {
            case .text(let piece):
                let units = Array(piece.utf16)
                for isDown in [true, false] {
                    // The key code is not used for the character: the event's own text is.
                    guard let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: isDown) else { continue }
                    event.flags = []
                    event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                    event.post(tap: .cghidEventTap)
                }
            case .returnKey:
                for isDown in [true, false] {
                    guard let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(MacKey.returnKey),
                                              keyDown: isDown) else { continue }
                    event.flags = []
                    event.post(tap: .cghidEventTap)
                }
            }
        }
    }

    /// Half of a volume key press, made with public AppKit and CoreGraphics calls only.
    private func postVolumeKey(_ key: VolumeKey, pressed: Bool) {
        NSEvent.otherEvent(with: .systemDefined, location: .zero,
                           modifierFlags: NSEvent.ModifierFlags(rawValue: key.modifierFlags(pressed: pressed)),
                           timestamp: 0, windowNumber: 0, context: nil, subtype: VolumeKey.eventSubtype,
                           data1: key.data1(pressed: pressed), data2: -1)?
            .cgEvent?.post(tap: .cghidEventTap)
    }

    /// Trackpad input: moves the Mac's real cursor from wherever it is, across all displays.
    func handle(_ event: RelativePointerEvent) {
        allDisplays?.trackpadUsed()
        let current = CGEvent(source: nil)?.location ?? .zero
        let mouseButton: CGMouseButton = event.button == .right ? .right : .left
        let type: CGEventType
        var point = current
        var clickCount: Int64 = 1

        switch event.kind {
        case .move:
            point = PointerMath.clampToDisplays(CGPoint(x: current.x + CGFloat(event.dx), y: current.y + CGFloat(event.dy)),
                                                displays: Self.activeDisplayBounds())
            switch heldButton {
            case .left: type = .leftMouseDragged
            case .right: type = .rightMouseDragged
            case nil: type = .mouseMoved
            }
        case .down:
            heldButton = event.button
            type = event.button == .right ? .rightMouseDown : .leftMouseDown
            clickCount = clicks.nextClickCount(at: point, now: Date())
        case .up:
            heldButton = nil
            type = event.button == .right ? .rightMouseUp : .leftMouseUp
            clickCount = clicks.lastDown?.clicks ?? 1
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

    /// Puts the Mac's pointer in the middle of the phone's display, or of the display it
    /// mirrors, unless it is on that display already. Used before the Control-arrow presses of
    /// a desktop switch: while every screen has desktops of its own, that shortcut switches the
    /// screen the pointer is on. The move is posted like a trackpad move, so a button the phone
    /// holds stays held. UNVERIFIED on a real Mac.
    func bringPointerToDisplay() {
        let mirrored = CGDisplayMirrorsDisplay(displayID)
        let bounds = CGDisplayBounds(mirrored == kCGNullDirectDisplay ? displayID : mirrored)
        let current = CGEvent(source: nil)?.location ?? .zero
        guard !bounds.isEmpty, !bounds.contains(current) else { return }
        let type: CGEventType
        let mouseButton: CGMouseButton
        switch heldButton {
        case .left: (type, mouseButton) = (.leftMouseDragged, .left)
        case .right: (type, mouseButton) = (.rightMouseDragged, .right)
        case nil: (type, mouseButton) = (.mouseMoved, .left)
        }
        CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: CGPoint(x: bounds.midX, y: bounds.midY),
                mouseButton: mouseButton)?
            .post(tap: .cghidEventTap)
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

    /// The bounds of every active display, for keeping the cursor on one of them.
    private static func activeDisplayBounds() -> [CGRect] {
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &ids, &count)
        return ids.prefix(Int(count)).map { CGDisplayBounds($0) }
    }
}
