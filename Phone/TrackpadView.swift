import SidecarKit
import UIKit

/// A laptop-style trackpad: one finger moves the cursor, tap clicks, two-finger tap right-clicks,
/// two-finger drag scrolls, and tap-then-drag drags. The big trackpad (keys hidden) adds two click
/// buttons along the bottom, to hold a button with one finger and move with another. With the
/// More panel's switch on, three fingers sliding left send Undo and sliding right send Redo.
///
/// The desktop strip (`DesktopStripView`) lies at the top of the pad when the deck gives it room
/// there: in layout A while the extra keys are open, and in layouts B and C while they are
/// closed. It is a view beside the pad, not inside it, so a touch that starts on the strip
/// never reaches the pad's gestures, and every other touch is a trackpad touch as before. A tap
/// on one of its grey tiles asks the Mac for that desktop (`onDesktopRequest`) and is no click.
final class TrackpadUIView: UIView {
    var onPointer: ((RelativePointerEvent) -> Void)?
    var onScroll: ((ScrollEvent) -> Void)?
    /// The three-finger swipe's Undo and Redo.
    var onKey: ((KeyEvent) -> Void)?
    /// The More panel's switch. Off: three fingers start nothing, exactly as without the swipe.
    var swipeEnabled = false {
        didSet { swipe.isEnabled = swipeEnabled }
    }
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
    /// The desktops the Mac reported; nil until it has, and then the strip's room stays bare
    /// trackpad.
    var desktops: DesktopList? {
        didSet {
            guard desktops != oldValue else { return }
            strip.list = desktops
            setNeedsLayout()
        }
    }
    /// A grey tile of the desktop strip was tapped. The request goes to the Mac alone: no
    /// click with it, and a latched modifier is neither sent nor used up.
    var onDesktopRequest: ((DesktopRequest) -> Void)?
    /// The room the deck keeps for the desktops on the pad, in this view's coordinates; nil
    /// while the desktops are not on the trackpad.
    var desktopRoom: CGRect? {
        didSet {
            guard desktopRoom != oldValue else { return }
            setNeedsLayout()
        }
    }
    let modifiers: ModifierState

    private let pad = UIView()
    private let strip = DesktopStripView(home: .trackpad)
    private let leftButton = ClickButtonView(button: .left, title: "Click")
    private let rightButton = ClickButtonView(button: .right, title: "Right-click")
    private var tracker = PointerTracker()
    private var lastPan = CGPoint.zero
    /// Set by a tap; a drag that starts soon after becomes a click-and-drag.
    private var dragArmedUntil: CFTimeInterval = 0
    private var isDragging = false
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private let swipe = UIPanGestureRecognizer()
    /// One slide sends one shortcut, however far the fingers go on.
    private var swipeHasFired = false
    private let swipePill = SwipePillView()
    private var swipePillTimer: Timer?

    /// How far three fingers slide sideways before the swipe counts. The design gives no number.
    private static let swipeDistance: CGFloat = 40
    /// How long "Undo" or "Redo" stays on the trackpad.
    private static let swipePillTime: TimeInterval = 0.6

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
        swipePill.alpha = 0
        pad.addSubview(swipePill)
        // Over the pad and beside it, so it gets the touches that start on it.
        strip.onRequest = { [weak self] in self?.onDesktopRequest?($0) }
        addSubview(strip)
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
            swipePill.center = CGPoint(x: pad.bounds.midX, y: pad.bounds.midY)
            layOutStrip()
            return
        }
        let gap = DeckLayoutA.clickButtonGap
        let buttonHeight = DeckLayoutA.clickButtonHeight
        pad.frame = CGRect(x: inset, y: 0, width: width, height: max(0, bounds.height - buttonHeight - gap))
        swipePill.center = CGPoint(x: pad.bounds.midX, y: pad.bounds.midY)
        let half = max(0, (bounds.width - inset * 3) / 2)
        leftButton.frame = CGRect(x: inset, y: pad.frame.maxY + gap, width: half, height: buttonHeight)
        rightButton.frame = CGRect(x: inset * 2 + half, y: pad.frame.maxY + gap, width: half, height: buttonHeight)
        layOutStrip()
    }

    /// The strip takes touches from the pad's top edge down to its tray's bottom, and only as
    /// wide as the tray: the rest of the room stays trackpad.
    private func layOutStrip() {
        strip.layOut(in: desktopRoom, top: pad.frame.minY, bottom: nil)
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
        // Exactly three fingers, and only while the switch is on.
        swipe.addTarget(self, action: #selector(swiped))
        swipe.minimumNumberOfTouches = 3
        swipe.maximumNumberOfTouches = 3
        swipe.isEnabled = swipeEnabled
        [move, scroll, tap, rightTap, swipe].forEach(pad.addGestureRecognizer)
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

    // MARK: - Three-finger swipe

    /// Fires once per slide, when the fingers have gone `swipeDistance` sideways and further
    /// sideways than up or down: left is Undo, right is Redo.
    @objc private func swiped(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            swipeHasFired = false
            fallthrough
        case .changed:
            let slide = gesture.translation(in: pad)
            guard !swipeHasFired, abs(slide.x) >= Self.swipeDistance, abs(slide.x) > abs(slide.y) else { return }
            swipeHasFired = true
            sendSwipe(slide.x < 0 ? .undo : .redo)
        default:
            break
        }
    }

    /// The same shortcut as the extra key of that name, down and up at once, with only its own
    /// modifiers: a latched ⌘ or ⇧ is neither added nor used up.
    private func sendSwipe(_ key: ExtraKey) {
        onKey?(KeyEvent(keyCode: key.keyCode, isDown: true, modifiers: key.modifiers))
        onKey?(KeyEvent(keyCode: key.keyCode, isDown: false, modifiers: key.modifiers))
        haptics.impactOccurred()

        swipePill.show(key)
        swipePill.center = CGPoint(x: pad.bounds.midX, y: pad.bounds.midY)
        swipePill.alpha = 1
        swipePillTimer?.invalidate()
        swipePillTimer = Timer.scheduledTimer(withTimeInterval: Self.swipePillTime, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                UIView.animate(withDuration: 0.15) { self.swipePill.alpha = 0 }
            }
        }
    }
}

/// "Undo" or "Redo" with its arrow, shown in the middle of the trackpad after a three-finger swipe.
private final class SwipePillView: UIView {
    private let icon = UIImageView()
    private let label = UILabel()

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = UIColor(white: 0, alpha: 0.55)
        layer.cornerRadius = 22
        layer.cornerCurve = .continuous
        icon.tintColor = .white
        icon.contentMode = .center
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textColor = .white
        addSubview(icon)
        addSubview(label)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Sets the word and arrow and sizes the pill around them: 22 pt at each side, 10 pt above
    /// and below, a 22-pt arrow and 8 pt between it and the word.
    func show(_ key: ExtraKey) {
        let symbols = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        icon.image = UIImage(systemName: key == .undo ? "arrow.uturn.backward" : "arrow.uturn.forward",
                             withConfiguration: symbols)
        label.text = key.label
        let text = label.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: 24))
        let height = max(22, text.height.rounded(.up))
        bounds = CGRect(x: 0, y: 0, width: 22 + 22 + 8 + text.width.rounded(.up) + 22, height: height + 20)
        icon.frame = CGRect(x: 22, y: bounds.midY - 11, width: 22, height: 22)
        label.frame = CGRect(x: icon.frame.maxX + 8, y: 10, width: text.width.rounded(.up), height: height)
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
