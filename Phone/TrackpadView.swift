import SidecarKit
import UIKit

/// A laptop-style trackpad: one finger moves the cursor, tap clicks, two-finger tap right-clicks,
/// two-finger drag scrolls, and tap-then-drag drags. The big trackpad (keys hidden) adds two click
/// buttons along the bottom, to hold a button with one finger and move with another.
final class TrackpadUIView: UIView {
    var onPointer: ((RelativePointerEvent) -> Void)?
    var onScroll: ((ScrollEvent) -> Void)?
    /// Off: the pad fills the height (the small trackpad under the keys). On: Click and
    /// Right-click sit below the pad (the big trackpad).
    var showsButtons = false {
        didSet {
            guard showsButtons != oldValue else { return }
            leftButton.isHidden = !showsButtons
            rightButton.isHidden = !showsButtons
            setNeedsLayout()
        }
    }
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
            button.isHidden = !showsButtons
            addSubview(button)
        }
        installGestures()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The same sums as `DeckLayoutA.frames`, which the tests compare with the design.
        let inset = DeckLayoutA.trackpadInset
        let width = max(0, bounds.width - inset * 2)
        guard showsButtons else {
            pad.frame = CGRect(x: inset, y: 0, width: width, height: bounds.height)
            return
        }
        let gap = DeckLayoutA.clickButtonGap
        let buttonHeight = DeckLayoutA.clickButtonHeight
        pad.frame = CGRect(x: inset, y: 0, width: width, height: max(0, bounds.height - buttonHeight - gap))
        let half = max(0, (bounds.width - inset * 3) / 2)
        leftButton.frame = CGRect(x: inset, y: pad.frame.maxY + gap, width: half, height: buttonHeight)
        rightButton.frame = CGRect(x: inset * 2 + half, y: pad.frame.maxY + gap, width: half, height: buttonHeight)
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
        // Lets VoiceOver and the checks find the button by its name.
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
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
