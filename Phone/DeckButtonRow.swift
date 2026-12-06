import SidecarKit
import UIKit

/// Layout A's row of buttons above the keyboard: Apps, Microphone, Keyboard, esc, tab, the empty
/// room for the desktops, then Emoji, Displays, Zoom, Extra keys and More.
///
/// Every touch is tracked separately, like the keyboard's. esc and tab act as keys: down when the
/// finger touches, repeating while it stays. Keyboard, Emoji and More act when the finger lifts,
/// and not at all if it slid off first. Buttons a later change wires are drawn faint and ignore
/// touches.
final class DeckButtonRowView: UIView {
    var onKey: ((KeyEvent) -> Void)?
    /// A button that acts on lift was tapped: Keyboard, Emoji or More.
    var onAction: ((DeckButton) -> Void)?
    /// The buttons drawn blue: Keyboard while the keys are hidden, More while its panel is open.
    var onButtons: Set<DeckButton> = [] {
        didSet {
            guard onButtons != oldValue else { return }
            for (button, view) in views { view.isOn = onButtons.contains(button) }
        }
    }
    let modifiers: ModifierState

    /// The row is drawn this far inside the view at the top and bottom, so a touch in the gap
    /// above or below a button still belongs to it.
    static let touchMargin: CGFloat = 3

    private struct TouchState {
        let button: DeckButton
        var timer: Timer?
        /// The finger slid off a button that acts on lift: lifting does nothing.
        var slidOff = false
    }

    private var views: [DeckButton: DeckButtonView] = [:]
    private var touches: [ObjectIdentifier: TouchState] = [:]
    private let haptics = UIImpactFeedbackGenerator(style: .light)

    init(modifiers: ModifierState) {
        self.modifiers = modifiers
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        for button in DeckButton.allCases {
            let view = DeckButtonView(button: button)
            views[button] = view
            addSubview(view)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The same rectangles the tests compare with the design; only the row's own top differs.
        let frames = DeckLayoutA.frames(deck: CGSize(width: bounds.width, height: 0), keyboardHidden: false)
        let height = max(0, bounds.height - Self.touchMargin * 2)
        for (button, view) in views {
            guard let slot = frames.slots[button] else { continue }
            view.frame = CGRect(x: slot.minX, y: Self.touchMargin, width: slot.width, height: height)
        }
    }

    // MARK: - Touches

    /// The button whose place the point is in, counting the gap above and below it.
    private func button(at point: CGPoint) -> DeckButton? {
        views.first { $0.value.frame.insetBy(dx: 0, dy: -Self.touchMargin).contains(point) }?.key
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let button = button(at: touch.location(in: self)), let view = views[button] else { continue }
            let id = ObjectIdentifier(touch)
            var state = TouchState(button: button)
            switch button.behaviour {
            case .off:
                // No vibration, nothing sent, nothing opens.
                continue
            case .key(let code):
                state.timer = press(code, id: id)
            case .actsOnLift:
                break
            }
            view.isPressed = true
            haptics.impactOccurred(intensity: 0.6)
            self.touches[id] = state
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let state = self.touches[id], state.button.behaviour == .actsOnLift, !state.slidOff,
                  button(at: touch.location(in: self)) != state.button else { continue }
            self.touches[id]?.slidOff = true
            views[state.button]?.isPressed = false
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
            views[state.button]?.isPressed = false
            switch state.button.behaviour {
            case .key(let code):
                // Like a letter key: the key comes up and a latched modifier is used up.
                onKey?(KeyEvent(keyCode: code, isDown: false, modifiers: modifiers.active))
                modifiers.consume()
            case .actsOnLift:
                if !cancelled, !state.slidOff { onAction?(state.button) }
            case .off:
                break
            }
        }
    }

    /// Key down now; after a pause, repeat like a held hardware key. Returns the timer to cancel
    /// on release. The same two timers as `KeyboardUIView.press`.
    private func press(_ code: UInt16, id: ObjectIdentifier) -> Timer {
        onKey?(KeyEvent(keyCode: code, isDown: true, modifiers: modifiers.active))
        return Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.touches[id] != nil else { return }
                self.touches[id]?.timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 25, repeats: true) { [weak self] timer in
                    MainActor.assumeIsolated {
                        guard let self, self.touches[id] != nil else { timer.invalidate(); return }
                        self.onKey?(KeyEvent(keyCode: code, isDown: true, isRepeat: true, modifiers: self.modifiers.active))
                    }
                }
            }
        }
    }
}

/// One button of the row. Its frame is its whole place in the row (40 or 50 pt wide); the shape
/// drawn inside is a 36-pt circle, or a 46 × 34-pt key for esc and tab.
private final class DeckButtonView: UIView {
    let button: DeckButton
    var isPressed = false { didSet { updateAppearance() } }
    var isOn = false { didSet { updateAppearance() } }

    private let shape = UIView()
    private let icon = UIImageView()
    private let label = UILabel()

    private var isKey: Bool {
        if case .key = button.behaviour { return true }
        return false
    }

    init(button: DeckButton) {
        self.button = button
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityIdentifier = button.identifier
        shape.layer.cornerCurve = .continuous
        addSubview(shape)
        if button == .escape {
            label.text = "esc"
            label.font = .systemFont(ofSize: 15, weight: .medium)
            label.textColor = .white
            label.textAlignment = .center
            shape.addSubview(label)
        } else {
            let symbols = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            icon.image = Self.symbolNames(for: button).lazy.compactMap { UIImage(systemName: $0, withConfiguration: symbols) }.first
            icon.tintColor = .white
            icon.contentMode = .center
            shape.addSubview(icon)
        }
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// The first name this iOS version has is used.
    private static func symbolNames(for button: DeckButton) -> [String] {
        switch button {
        case .apps: ["circle.grid.3x3.fill", "square.grid.3x3.fill"]
        case .microphone: ["mic.fill"]
        case .keyboard: ["keyboard"]
        case .escape: []
        case .tab: ["arrow.right.to.line"]
        case .emoji: ["face.smiling"]
        case .displays: ["rectangle.on.rectangle"]
        case .zoom: ["magnifyingglass"]
        case .extraKeys: ["keyboard.badge.ellipsis", "plus.rectangle.on.rectangle"]
        case .more: ["ellipsis"]
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let size = isKey ? CGSize(width: 46, height: 34) : CGSize(width: 36, height: 36)
        shape.frame = CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                             width: size.width, height: size.height)
        shape.layer.cornerRadius = isKey ? 8 : size.height / 2
        icon.frame = shape.bounds
        label.frame = shape.bounds
    }

    private func updateAppearance() {
        let isOff = button.behaviour == .off
        if isOn, button.hasOnState {
            shape.backgroundColor = .systemBlue
        } else {
            shape.backgroundColor = isPressed ? UIColor(white: 0.58, alpha: 1) : UIColor(white: 0.22, alpha: 1)
        }
        alpha = isOff ? 0.35 : 1
        accessibilityLabel = button.label(isOn: isOn)
        var traits: UIAccessibilityTraits = isKey ? .keyboardKey : .button
        if isOn, button.hasOnState { traits.insert(.selected) }
        if isOff { traits.insert(.notEnabled) }
        accessibilityTraits = traits
    }
}
