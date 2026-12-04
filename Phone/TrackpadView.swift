import SidecarKit
import UIKit

/// A laptop-style trackpad: one finger moves the cursor, tap clicks, two-finger tap right-clicks,
/// two-finger drag scrolls, and tap-then-drag drags. Two click buttons along the bottom let you
/// hold a button with one finger and move with another.
final class TrackpadUIView: UIView {
    var onPointer: ((RelativePointerEvent) -> Void)?
    var onScroll: ((ScrollEvent) -> Void)?
    let modifiers: ModifierState

    private let pad = UIView()
    private let leftButton = ClickButtonView(button: .left, title: "Click")
    private let rightButton = ClickButtonView(button: .right, title: "Right-click")
    private var tracker = PointerTracker()
    private var lastPan = CGPoint.zero
    /// Set by a tap; a drag that starts soon after becomes a click-and-drag.
    private var dragArmedUntil: CFTimeInterval = 0
    private var isDragging = false
    private let haptics = UIImpactFeedbackGenerator(style: .light)

    init(modifiers: ModifierState) {
        self.modifiers = modifiers
        super.init(frame: .zero)
        pad.backgroundColor = UIColor(white: 0.2, alpha: 1)
        pad.layer.cornerRadius = 14
        pad.layer.cornerCurve = .continuous
        // Lets the device check (PhoneUITests) find the trackpad surface.
        pad.isAccessibilityElement = true
        pad.accessibilityIdentifier = "trackpad-pad"
        pad.accessibilityLabel = "Trackpad"
        pad.accessibilityTraits = .allowsDirectInteraction
        addSubview(pad)
        for button in [leftButton, rightButton] {
            button.onChange = { [weak self] button, isDown in
                guard let self else { return }
                self.haptics.impactOccurred()
                self.onPointer?(RelativePointerEvent(kind: isDown ? .down : .up, button: button, modifiers: self.modifiers.active))
                if !isDown { self.modifiers.consume() }
            }
            addSubview(button)
        }
        installGestures()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let gap: CGFloat = 6
        let buttonHeight = min(56, bounds.height * 0.18)
        pad.frame = CGRect(x: gap, y: gap, width: bounds.width - gap * 2, height: bounds.height - buttonHeight - gap * 3)
        let half = (bounds.width - gap * 3) / 2
        leftButton.frame = CGRect(x: gap, y: pad.frame.maxY + gap, width: half, height: buttonHeight)
        rightButton.frame = CGRect(x: gap * 2 + half, y: pad.frame.maxY + gap, width: half, height: buttonHeight)
    }

    private func installGestures() {
        let move = UIPanGestureRecognizer(target: self, action: #selector(moved))
        move.maximumNumberOfTouches = 1
        let scroll = UIPanGestureRecognizer(target: self, action: #selector(scrolled))
        scroll.minimumNumberOfTouches = 2
        scroll.maximumNumberOfTouches = 2
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        let rightTap = UITapGestureRecognizer(target: self, action: #selector(rightTapped))
        rightTap.numberOfTouchesRequired = 2
        [move, scroll, tap, rightTap].forEach(pad.addGestureRecognizer)
    }

    @objc private func moved(_ gesture: UIPanGestureRecognizer) {
        let point = gesture.translation(in: pad)
        switch gesture.state {
        case .began:
            tracker.reset()
            lastPan = .zero
            if CACurrentMediaTime() < dragArmedUntil {
                isDragging = true
                onPointer?(RelativePointerEvent(kind: .down, modifiers: modifiers.active))
            }
            fallthrough
        case .changed:
            let delta = tracker.delta(for: CGPoint(x: point.x - lastPan.x, y: point.y - lastPan.y), now: CACurrentMediaTime())
            lastPan = point
            if delta != .zero {
                onPointer?(RelativePointerEvent(kind: .move, dx: Float(delta.x), dy: Float(delta.y), modifiers: modifiers.active))
            }
        case .ended, .cancelled, .failed:
            if isDragging {
                isDragging = false
                onPointer?(RelativePointerEvent(kind: .up, modifiers: modifiers.active))
                modifiers.consume()
            }
        default:
            break
        }
    }

    @objc private func scrolled(_ gesture: UIPanGestureRecognizer) {
        guard gesture.state == .changed else { return }
        let delta = gesture.translation(in: pad)
        gesture.setTranslation(.zero, in: pad)
        onScroll?(ScrollEvent(dx: Float(delta.x * 1.5), dy: Float(delta.y * 1.5)))
    }

    @objc private func tapped() {
        click(.left)
        dragArmedUntil = CACurrentMediaTime() + 0.3
    }

    @objc private func rightTapped() {
        click(.right)
    }

    private func click(_ button: PointerButton) {
        haptics.impactOccurred()
        onPointer?(RelativePointerEvent(kind: .down, button: button, modifiers: modifiers.active))
        onPointer?(RelativePointerEvent(kind: .up, button: button, modifiers: modifiers.active))
        modifiers.consume()
    }
}

/// Press-and-hold click button: down while touched, up when released.
private final class ClickButtonView: UIView {
    var onChange: ((PointerButton, Bool) -> Void)?
    private let button: PointerButton
    private let label = UILabel()

    init(button: PointerButton, title: String) {
        self.button = button
        super.init(frame: .zero)
        backgroundColor = UIColor(white: 0.28, alpha: 1)
        layer.cornerRadius = 12
        layer.cornerCurve = .continuous
        label.text = title
        label.textColor = UIColor(white: 0.85, alpha: 1)
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textAlignment = .center
        addSubview(label)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        backgroundColor = UIColor(white: 0.45, alpha: 1)
        onChange?(button, true)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        release()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        release()
    }

    private func release() {
        backgroundColor = UIColor(white: 0.28, alpha: 1)
        onChange?(button, false)
    }
}
