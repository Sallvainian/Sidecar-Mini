import SidecarKit
import UIKit

/// Modifier keys shared by the keyboard and trackpad. Tap a modifier to apply it to the next
/// key (or click); double-tap to lock it on; tap again to release.
@MainActor
final class ModifierState {
    private(set) var latched: KeyModifiers = []
    private(set) var locked: KeyModifiers = []
    private var lastTap: [UInt8: CFTimeInterval] = [:]
    var onChange: (() -> Void)?

    var active: KeyModifiers { latched.union(locked) }

    func tap(_ modifier: KeyModifiers) {
        let now = CACurrentMediaTime()
        let isDoubleTap = now - (lastTap[modifier.rawValue] ?? 0) < 0.35
        lastTap[modifier.rawValue] = now
        if locked.contains(modifier) {
            locked.remove(modifier)
            latched.remove(modifier)
        } else if latched.contains(modifier) {
            latched.remove(modifier)
            if isDoubleTap { locked.insert(modifier) }
        } else {
            latched.insert(modifier)
        }
        onChange?()
    }

    /// After a key or click: one-shot modifiers are used up, locked ones stay.
    func consume() {
        guard !latched.isEmpty else { return }
        latched = []
        onChange?()
    }
}

/// A Mac keyboard drawn on the phone. Every touch is tracked separately, so fast typing with
/// overlapping touches works. Holding the space bar turns the whole keyboard into a trackpad
/// until the finger lifts, the same gesture the iPhone keyboard uses.
final class KeyboardUIView: UIView {
    var onKey: ((KeyEvent) -> Void)?
    var onPointer: ((RelativePointerEvent) -> Void)?
    let modifiers: ModifierState

    private struct TouchState {
        let keyIndex: Int
        var keyCode: UInt16?
        var startTime: CFTimeInterval
        var lastPoint: CGPoint
        var isTrackpad = false
        var repeatTimer: Timer?
    }

    private let specs: [[KeySpec]] = KeyboardLayout.rows
    private var caps: [KeyCapView] = []
    private var specByIndex: [KeySpec] = []
    private var touches: [ObjectIdentifier: TouchState] = [:]
    private var tracker = PointerTracker()
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private let trackpadBanner = UILabel()

    init(modifiers: ModifierState) {
        self.modifiers = modifiers
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        for row in specs {
            for spec in row {
                let cap = KeyCapView(spec: spec)
                addSubview(cap)
                caps.append(cap)
                specByIndex.append(spec)
            }
        }
        trackpadBanner.text = "Trackpad — lift to type"
        trackpadBanner.font = .preferredFont(forTextStyle: .headline)
        trackpadBanner.textColor = .white
        trackpadBanner.textAlignment = .center
        trackpadBanner.alpha = 0
        addSubview(trackpadBanner)
        modifiers.onChange = { [weak self] in self?.refreshCaps() }
        refreshCaps()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let gap: CGFloat = 5
        let rowHeight = (bounds.height - gap * CGFloat(specs.count + 1)) / CGFloat(specs.count)
        let unit = (bounds.width - gap) / KeyboardLayout.rowUnits
        var index = 0
        for (rowIndex, row) in specs.enumerated() {
            var x = gap / 2
            let y = gap + CGFloat(rowIndex) * (rowHeight + gap)
            for spec in row {
                let width = unit * spec.width
                caps[index].frame = CGRect(x: x + gap / 2, y: y, width: width - gap, height: rowHeight)
                x += width
                index += 1
            }
        }
        trackpadBanner.frame = bounds
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let point = touch.location(in: self)
            guard let index = caps.firstIndex(where: { $0.frame.insetBy(dx: -2.5, dy: -2.5).contains(point) }) else { continue }
            var state = TouchState(keyIndex: index, startTime: CACurrentMediaTime(), lastPoint: point)
            caps[index].isPressed = true
            haptics.impactOccurred(intensity: 0.6)

            switch specByIndex[index].action {
            case .key(let code):
                state.keyCode = code
                press(code, touch: touch, state: &state)
            case .verticalArrows:
                let code = point.y < caps[index].frame.midY ? MacKey.upArrow : MacKey.downArrow
                state.keyCode = code
                press(code, touch: touch, state: &state)
            case .space:
                // Hold to switch to trackpad; a quick tap types a space when it lifts.
                let id = ObjectIdentifier(touch)
                state.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
                    MainActor.assumeIsolated { self?.beginTrackpad(id) }
                }
            case .modifier:
                break
            }
            self.touches[ObjectIdentifier(touch)] = state
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard var state = self.touches[id] else { continue }
            let point = touch.location(in: self)
            if state.isTrackpad {
                let delta = tracker.delta(for: CGPoint(x: point.x - state.lastPoint.x, y: point.y - state.lastPoint.y))
                if delta != .zero {
                    onPointer?(RelativePointerEvent(kind: .move, dx: Float(delta.x), dy: Float(delta.y),
                                                    modifiers: modifiers.active))
                }
            }
            state.lastPoint = point
            self.touches[id] = state
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        finish(touches, cancelled: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        finish(touches, cancelled: true)
    }

    private func finish(_ touches: Set<UITouch>, cancelled: Bool) {
        for touch in touches {
            guard let state = self.touches.removeValue(forKey: ObjectIdentifier(touch)) else { continue }
            state.repeatTimer?.invalidate()
            caps[state.keyIndex].isPressed = false

            switch specByIndex[state.keyIndex].action {
            case .key, .verticalArrows:
                if let code = state.keyCode {
                    onKey?(KeyEvent(keyCode: code, isDown: false, modifiers: modifiers.active))
                    modifiers.consume()
                }
            case .space:
                if state.isTrackpad {
                    endTrackpad()
                } else if !cancelled {
                    onKey?(KeyEvent(keyCode: MacKey.space, isDown: true, modifiers: modifiers.active))
                    onKey?(KeyEvent(keyCode: MacKey.space, isDown: false, modifiers: modifiers.active))
                    modifiers.consume()
                }
            case .modifier(let modifier):
                if !cancelled { modifiers.tap(modifier) }
            }
        }
    }

    /// Key down now; after a pause, repeat like a held hardware key.
    private func press(_ code: UInt16, touch: UITouch, state: inout TouchState) {
        onKey?(KeyEvent(keyCode: code, isDown: true, modifiers: modifiers.active))
        let id = ObjectIdentifier(touch)
        state.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.touches[id] != nil else { return }
                let repeater = Timer.scheduledTimer(withTimeInterval: 1.0 / 25, repeats: true) { [weak self] timer in
                    MainActor.assumeIsolated {
                        guard let self, self.touches[id] != nil else { timer.invalidate(); return }
                        self.onKey?(KeyEvent(keyCode: code, isDown: true, isRepeat: true, modifiers: self.modifiers.active))
                    }
                }
                self.touches[id]?.repeatTimer = repeater
            }
        }
    }

    private func beginTrackpad(_ id: ObjectIdentifier) {
        guard touches[id] != nil else { return }
        touches[id]?.isTrackpad = true
        tracker.reset()
        haptics.impactOccurred(intensity: 1)
        UIView.animate(withDuration: 0.15) {
            self.caps.forEach { $0.alpha = 0.15 }
            self.trackpadBanner.alpha = 1
        }
    }

    private func endTrackpad() {
        UIView.animate(withDuration: 0.15) {
            self.caps.forEach { $0.alpha = 1 }
            self.trackpadBanner.alpha = 0
        }
    }

    private func refreshCaps() {
        let shifted = modifiers.active.contains(.shift)
        for cap in caps {
            cap.showsShifted = shifted
            if case .modifier(let modifier) = cap.spec.action {
                cap.modifierState = modifiers.locked.contains(modifier) ? .locked
                    : modifiers.latched.contains(modifier) ? .latched : .off
            }
        }
    }
}

final class KeyCapView: UIView {
    enum ModifierDisplay { case off, latched, locked }

    let spec: KeySpec
    var isPressed = false { didSet { updateAppearance() } }
    var showsShifted = false { didSet { updateLabel() } }
    var modifierState = ModifierDisplay.off { didSet { updateAppearance() } }

    private let label = UILabel()
    private var isSpecial: Bool {
        switch spec.action {
        case .key: return spec.shiftedLabel == nil
        case .space: return false
        case .modifier, .verticalArrows: return true
        }
    }

    init(spec: KeySpec) {
        self.spec = spec
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        layer.cornerRadius = 7
        layer.cornerCurve = .continuous
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.numberOfLines = 1
        addSubview(label)
        updateLabel()
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 3, dy: 2)
        label.font = .systemFont(ofSize: min(bounds.height * (isSpecial ? 0.32 : 0.42), 26),
                                 weight: isSpecial ? .medium : .regular)
    }

    private func updateLabel() {
        if case .verticalArrows = spec.action {
            label.numberOfLines = 2
            label.text = "↑\n↓"
            return
        }
        label.text = showsShifted ? (spec.shiftedLabel ?? spec.label) : spec.label
    }

    private func updateAppearance() {
        let base: UIColor = isSpecial ? UIColor(white: 0.24, alpha: 1) : UIColor(white: 0.36, alpha: 1)
        switch modifierState {
        case .off: backgroundColor = isPressed ? UIColor(white: 0.55, alpha: 1) : base
        case .latched: backgroundColor = .systemBlue.withAlphaComponent(0.55)
        case .locked: backgroundColor = .systemBlue
        }
        label.textColor = .white
    }
}
