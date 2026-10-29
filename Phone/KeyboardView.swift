import SidecarKit
import UIKit

/// Modifier keys shared by the keyboard and trackpad. Two ways to use them:
/// - Tap: lights up and applies to the next key or click (double-tap locks it on; tap again to release).
/// - Hold: applies to keys pressed while it's held, like a hardware keyboard.
@MainActor
final class ModifierState {
    private(set) var latched: KeyModifiers = []
    private(set) var locked: KeyModifiers = []
    private(set) var held: KeyModifiers = []
    /// Held modifiers that have been used for a key; releasing them shouldn't also latch them.
    private var usedWhileHeld: KeyModifiers = []
    private var lastTap: [UInt8: CFTimeInterval] = [:]
    var onChange: (() -> Void)?

    var active: KeyModifiers { latched.union(locked).union(held) }

    func pressBegan(_ modifier: KeyModifiers) {
        held.insert(modifier)
        usedWhileHeld.remove(modifier)
        onChange?()
    }

    /// Releasing a modifier that wasn't used as a chord counts as a tap.
    func pressEnded(_ modifier: KeyModifiers, cancelled: Bool) {
        held.remove(modifier)
        if !cancelled, !usedWhileHeld.contains(modifier) {
            tap(modifier)
        } else {
            onChange?()
        }
        usedWhileHeld.remove(modifier)
    }

    /// After a key or click: one-shot modifiers are used up; locked and held ones stay.
    func consume() {
        usedWhileHeld.formUnion(held)
        guard !latched.isEmpty else { return }
        latched = []
        onChange?()
    }

    private func tap(_ modifier: KeyModifiers) {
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
}

/// A Mac keyboard drawn on the phone: letters by default, with `123` / `#+=` layers for numbers
/// and symbols. Every touch is tracked separately, so fast overlapping typing and modifier chords
/// work. Holding the space bar turns the keyboard into a trackpad until the finger lifts.
final class KeyboardUIView: UIView {
    var onKey: ((KeyEvent) -> Void)?
    var onPointer: ((RelativePointerEvent) -> Void)?
    var onShowTrackpad: (() -> Void)?
    let modifiers: ModifierState

    private struct TouchState {
        let cap: KeyCapView
        var keyCode: UInt16?
        var lastPoint: CGPoint
        var isTrackpad = false
        var timer: Timer?
    }

    private var layer_ = KeyboardLayer.letters
    private var rows: [[KeyCapView]] = []
    private var touches: [ObjectIdentifier: TouchState] = [:]
    private var tracker = PointerTracker()
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private let trackpadBanner = UILabel()

    init(modifiers: ModifierState) {
        self.modifiers = modifiers
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        trackpadBanner.text = "Trackpad — lift to type"
        trackpadBanner.font = .preferredFont(forTextStyle: .headline)
        trackpadBanner.textColor = .white
        trackpadBanner.textAlignment = .center
        trackpadBanner.alpha = 0
        addSubview(trackpadBanner)
        modifiers.onChange = { [weak self] in self?.refreshCaps() }
        showLayer(.letters)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func showLayer(_ layer: KeyboardLayer) {
        layer_ = layer
        rows.flatMap { $0 }.forEach { $0.removeFromSuperview() }
        rows = KeyboardLayout.rows(for: layer).map { specs in
            specs.map { spec in
                let cap = KeyCapView(spec: spec)
                if case .spacer = spec.action { cap.isHidden = true }
                insertSubview(cap, belowSubview: trackpadBanner)
                return cap
            }
        }
        refreshCaps()
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let gap: CGFloat = 6
        // The navigation strip is shorter than the character rows.
        let weights = rows.indices.map { $0 == 0 ? 0.7 : 1.0 }
        let unitHeight = (bounds.height - gap * CGFloat(rows.count + 1)) / CGFloat(weights.reduce(0, +))
        let unitWidth = (bounds.width - gap) / KeyboardLayout.rowUnits
        var y = gap
        for (index, row) in rows.enumerated() {
            let height = unitHeight * CGFloat(weights[index])
            var x = gap / 2
            for cap in row {
                let width = unitWidth * CGFloat(cap.spec.width)
                cap.frame = CGRect(x: x + gap / 2, y: y, width: width - gap, height: height)
                x += width
            }
            y += height + gap
        }
        trackpadBanner.frame = bounds
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let point = touch.location(in: self)
            // Generous hit areas: the gap between keys belongs to the nearest key.
            guard let cap = rows.joined().filter({ !$0.isHidden })
                .min(by: { distance(point, $0.frame) < distance(point, $1.frame) }),
                  distance(point, cap.frame) < 12 else { continue }
            var state = TouchState(cap: cap, lastPoint: point)
            cap.isPressed = true
            haptics.impactOccurred(intensity: 0.6)
            let id = ObjectIdentifier(touch)

            switch cap.spec.action {
            case .key(let code, let adding):
                state.keyCode = code
                state.timer = press(code, adding: adding, id: id)
            case .modifier(let modifier):
                modifiers.pressBegan(modifier)
            case .space:
                // Hold to switch to trackpad; a quick tap types a space when it lifts.
                state.timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
                    MainActor.assumeIsolated { self?.beginTrackpad(id) }
                }
            case .layer, .trackpad, .spacer:
                break
            }
            self.touches[id] = state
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
            state.timer?.invalidate()
            state.cap.isPressed = false

            switch state.cap.spec.action {
            case .key(let code, let adding):
                onKey?(KeyEvent(keyCode: code, isDown: false, modifiers: modifiers.active.union(adding)))
                modifiers.consume()
            case .modifier(let modifier):
                modifiers.pressEnded(modifier, cancelled: cancelled)
            case .space:
                if state.isTrackpad {
                    endTrackpad()
                } else if !cancelled {
                    onKey?(KeyEvent(keyCode: MacKey.space, isDown: true, modifiers: modifiers.active))
                    onKey?(KeyEvent(keyCode: MacKey.space, isDown: false, modifiers: modifiers.active))
                    modifiers.consume()
                }
            case .layer(let layer):
                if !cancelled { showLayer(layer) }
            case .trackpad:
                if !cancelled { onShowTrackpad?() }
            case .spacer:
                break
            }
        }
    }

    /// Key down now; after a pause, repeat like a held hardware key. Returns the timer to cancel on release.
    private func press(_ code: UInt16, adding: KeyModifiers, id: ObjectIdentifier) -> Timer {
        onKey?(KeyEvent(keyCode: code, isDown: true, modifiers: modifiers.active.union(adding)))
        return Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.touches[id] != nil else { return }
                self.touches[id]?.timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 25, repeats: true) { [weak self] timer in
                    MainActor.assumeIsolated {
                        guard let self, self.touches[id] != nil else { timer.invalidate(); return }
                        self.onKey?(KeyEvent(keyCode: code, isDown: true, isRepeat: true,
                                             modifiers: self.modifiers.active.union(adding)))
                    }
                }
            }
        }
    }

    private func beginTrackpad(_ id: ObjectIdentifier) {
        guard touches[id] != nil else { return }
        touches[id]?.isTrackpad = true
        tracker.reset()
        haptics.impactOccurred(intensity: 1)
        UIView.animate(withDuration: 0.15) {
            self.rows.joined().forEach { $0.alpha = 0.15 }
            self.trackpadBanner.alpha = 1
        }
    }

    private func endTrackpad() {
        UIView.animate(withDuration: 0.15) {
            self.rows.joined().forEach { $0.alpha = 1 }
            self.trackpadBanner.alpha = 0
        }
    }

    private func refreshCaps() {
        let shifted = modifiers.active.contains(.shift)
        for cap in rows.joined() {
            cap.showsShifted = shifted
            if case .modifier(let modifier) = cap.spec.action {
                cap.modifierState = modifiers.locked.contains(modifier) ? .locked
                    : modifiers.active.contains(modifier) ? .latched : .off
            }
        }
    }

    private func distance(_ point: CGPoint, _ rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return hypot(dx, dy)
    }
}

final class KeyCapView: UIView {
    enum ModifierDisplay { case off, latched, locked }

    let spec: KeySpec
    var isPressed = false { didSet { updateAppearance() } }
    var showsShifted = false { didSet { updateLabel() } }
    var modifierState = ModifierDisplay.off { didSet { updateAppearance() } }

    private let label = UILabel()
    /// A small bar under a locked modifier, like a Caps Lock light.
    private let lockIndicator = UIView()

    init(spec: KeySpec) {
        self.spec = spec
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        addSubview(label)
        lockIndicator.backgroundColor = .white
        lockIndicator.layer.cornerRadius = 1.5
        addSubview(lockIndicator)
        updateLabel()
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 4, dy: 2)
        let size = spec.isCharacter ? bounds.height * 0.45 : bounds.height * 0.34
        label.font = .systemFont(ofSize: min(size, 28), weight: spec.isCharacter ? .regular : .medium)
        lockIndicator.frame = CGRect(x: bounds.midX - 8, y: bounds.maxY - 7, width: 16, height: 3)
    }

    private func updateLabel() {
        label.text = showsShifted ? (spec.shiftedLabel ?? spec.label) : spec.label
    }

    private func updateAppearance() {
        let base: UIColor = spec.isCharacter ? UIColor(white: 0.36, alpha: 1) : UIColor(white: 0.22, alpha: 1)
        switch modifierState {
        case .off: backgroundColor = isPressed ? UIColor(white: 0.58, alpha: 1) : base
        case .latched, .locked: backgroundColor = .systemBlue
        }
        lockIndicator.isHidden = modifierState != .locked
        label.textColor = .white
    }
}
