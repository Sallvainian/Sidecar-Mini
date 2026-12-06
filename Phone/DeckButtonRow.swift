import SidecarKit
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Layout A's row of buttons above the keyboard: Apps, Microphone, Keyboard, esc, tab, the room
/// for the desktops, then Emoji, Displays, Zoom, Extra keys and More.
///
/// Every touch is tracked separately, like the keyboard's. esc and tab act as keys: down when the
/// finger touches, repeating while it stays. Keyboard, Emoji, Zoom, Extra keys and More act when
/// the finger lifts, and not at all if it slid off first. Buttons a later change wires are drawn
/// faint and ignore touches.
///
/// Two things the row can show on top of that. The six extra keys take the desktops' room and
/// act as keys that send only their own shortcut. The Zoom pair is a capsule over Emoji and
/// Displays: it takes every touch that lands on it, and a touch anywhere else closes it without
/// losing that touch.
///
/// The same view also draws layout B, where it lies over the whole deck: the ten buttons are
/// keys in a column on each side of the trackpad, and the six extra keys and the Zoom pair are on
/// the trackpad. There it takes only the touches that land on one of those and lets every other
/// touch through to the keyboard or trackpad beneath. The touch rules are the same in both.
final class DeckButtonRowView: UIView {
    var onKey: ((KeyEvent) -> Void)?
    /// A button that acts on lift was tapped: Keyboard, Emoji, Zoom, Extra keys or More.
    var onAction: ((DeckButton) -> Void)?
    /// While the Zoom pair is open, a finger touched down somewhere other than the pair and the
    /// Zoom button: a key, the trackpad, another button, the Mac picture.
    var onTouchOutsideZoomPair: (() -> Void)?
    /// The buttons drawn blue: Keyboard while the keys are hidden, Zoom while its pair is open,
    /// Extra keys while the six keys show, More while its panel is open.
    var onButtons: Set<DeckButton> = [] {
        didSet {
            guard onButtons != oldValue else { return }
            for (button, view) in views { view.isOn = onButtons.contains(button) }
        }
    }
    /// Whether the six extra keys show in the desktops' room.
    var extraKeysOpen = false {
        didSet {
            guard extraKeysOpen != oldValue else { return }
            if !extraKeysOpen { releaseExtraKeys() }
            for view in extraViews.values { view.isHidden = !extraKeysOpen }
            setNeedsLayout()
        }
    }
    /// Whether the zoom out and zoom in pair shows.
    var zoomPairOpen = false {
        didSet { zoomPair.isHidden = !zoomPairOpen }
    }
    /// Layout B only: whether the keys are hidden, which puts the six extra keys at the top of
    /// the big trackpad.
    var keysHidden = false {
        didSet {
            guard keysHidden != oldValue else { return }
            setNeedsLayout()
        }
    }
    let modifiers: ModifierState
    /// Layout A's row, or layout B's columns over the whole deck.
    let layout: DeckLayoutChoice

    /// The row is drawn this far inside the view at the top and bottom, so a touch in the gap
    /// above or below a button still belongs to it.
    static let touchMargin: CGFloat = 3

    /// What a finger landed on. The open Zoom pair's buttons are "off", so a touch on it does
    /// nothing; it belongs to the pair so that Emoji and Displays under it get nothing either.
    private typealias Target = DeckTarget

    private struct TouchState {
        let target: Target
        var timer: Timer?
        /// The finger slid off a button that acts on lift: lifting does nothing.
        var slidOff = false
    }

    private var views: [DeckButton: DeckButtonView] = [:]
    private var extraViews: [ExtraKey: ExtraKeyView] = [:]
    private let zoomPair = ZoomPairView()
    private var touches: [ObjectIdentifier: TouchState] = [:]
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private let touchDowns = TouchDownObserver()

    init(modifiers: ModifierState, layout: DeckLayoutChoice = .a) {
        self.modifiers = modifiers
        self.layout = layout
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        // In layout B a button or extra key is drawn as a key that fills its frame.
        let asKeys = layout == .b
        for button in DeckButton.allCases {
            let view = DeckButtonView(button: button, fillsFrame: asKeys)
            views[button] = view
            addSubview(view)
        }
        for key in ExtraKey.allCases {
            let view = ExtraKeyView(key: key, fillsFrame: asKeys)
            view.isHidden = true
            extraViews[key] = view
            addSubview(view)
        }
        // Last, so it is drawn over Emoji and Displays.
        zoomPair.isHidden = true
        addSubview(zoomPair)
        touchDowns.onTouchDown = { [weak self] touch in self?.sawTouchDown(touch) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Layout B's rectangles for the deck this view covers.
    private var sideFrames: DeckLayoutB.Frames {
        DeckLayoutB.frames(deck: bounds.size, keyboardHidden: keysHidden, extraKeysOpen: extraKeysOpen)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if layout == .b {
            // The view covers the whole deck, so the design's rectangles are used as they are.
            let frames = sideFrames
            for (button, view) in views { view.frame = frames.buttons[button] ?? .zero }
            for (key, view) in extraViews {
                guard let frame = frames.extraKeys[key] else { continue }
                view.frame = frame
            }
            let pair = frames.zoomPair
            zoomPair.frame = pair.capsule
            zoomPair.layout(pair.buttons.mapValues { $0.offsetBy(dx: -pair.capsule.minX, dy: -pair.capsule.minY) })
            return
        }
        // The same rectangles the tests compare with the design; only the row's own top differs.
        let frames = DeckLayoutA.frames(deck: CGSize(width: bounds.width, height: 0), keyboardHidden: false,
                                        extraKeysOpen: extraKeysOpen)
        let height = max(0, bounds.height - Self.touchMargin * 2)
        for (button, view) in views {
            guard let slot = frames.slots[button] else { continue }
            view.frame = CGRect(x: slot.minX, y: Self.touchMargin, width: slot.width, height: height)
        }
        for (key, view) in extraViews {
            guard let slot = frames.extraKeys[key] else { continue }
            view.frame = CGRect(x: slot.minX, y: Self.touchMargin, width: slot.width, height: height)
        }
        // The row is drawn `touchMargin` below the view's top, wherever the deck puts the row.
        let pair = frames.zoomPair
        let rowTop = Self.touchMargin - frames.buttonRow.minY
        zoomPair.frame = pair.capsule.offsetBy(dx: 0, dy: rowTop)
        zoomPair.layout(pair.buttons.mapValues { $0.offsetBy(dx: -pair.capsule.minX, dy: -pair.capsule.minY) })
    }

    /// The observer that sees touches outside the row lives on the window, so it comes and goes
    /// with the row.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        touchDowns.view?.removeGestureRecognizer(touchDowns)
        window?.addGestureRecognizer(touchDowns)
    }

    // MARK: - Touches

    /// What the point is on, counting the gap above and below each place. The open Zoom pair
    /// comes first: it lies over Emoji and Displays, and the whole height of the row at the
    /// capsule belongs to it, so no strip above or below it reaches the buttons underneath.
    ///
    /// In layout B the rule is `DeckLayoutB.Frames.target`, which the package's tests prove.
    private func target(at point: CGPoint) -> Target? {
        if layout == .b { return sideFrames.target(at: point, zoomPairOpen: zoomPairOpen) }
        func holds(_ view: UIView) -> Bool {
            !view.isHidden && view.frame.insetBy(dx: 0, dy: -Self.touchMargin).contains(point)
        }
        if !zoomPair.isHidden, zoomPair.frame.minX <= point.x, point.x < zoomPair.frame.maxX { return .zoomPair }
        if let key = extraViews.first(where: { holds($0.value) })?.key { return .extraKey(key) }
        if let button = views.first(where: { holds($0.value) })?.key { return .button(button) }
        return nil
    }

    /// In layout B the view lies over the keyboard and the trackpad, so it takes a touch only
    /// where a button, an extra key or the open Zoom pair is; any other touch goes to the view
    /// beneath. Layout A's row takes every touch inside it, as before.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard layout == .b else { return super.point(inside: point, with: event) }
        return target(at: point) != nil
    }

    /// Every touch-down in the window passes here before its own view gets it. While the Zoom
    /// pair is open, one that is not on the pair or the Zoom button is reported, so the pair
    /// closes; the touch itself goes on to its view untouched.
    private func sawTouchDown(_ touch: UITouch) {
        guard zoomPairOpen else { return }
        if touch.view === self {
            let target = target(at: touch.location(in: self))
            if target == .zoomPair || target == .button(.zoom) { return }
        }
        onTouchOutsideZoomPair?()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let target = target(at: touch.location(in: self)) else { continue }
            let id = ObjectIdentifier(touch)
            var state = TouchState(target: target)
            switch target {
            case .zoomPair:
                // Zoom out and zoom in are off: no vibration, nothing sent, and nothing for
                // Emoji and Displays under them.
                continue
            case .extraKey(let key):
                state.timer = press(key.keyCode, modifiers: { key.modifiers }, repeats: key.repeats, id: id)
                extraViews[key]?.isPressed = true
            case .button(let button):
                switch button.behaviour {
                case .off:
                    // No vibration, nothing sent, nothing opens.
                    continue
                case .key(let code):
                    state.timer = press(code, modifiers: { [modifiers] in modifiers.active }, repeats: true, id: id)
                case .actsOnLift:
                    break
                }
                views[button]?.isPressed = true
            }
            haptics.impactOccurred(intensity: 0.6)
            self.touches[id] = state
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let state = self.touches[id], case .button(let button) = state.target,
                  button.behaviour == .actsOnLift, !state.slidOff,
                  target(at: touch.location(in: self)) != state.target else { continue }
            self.touches[id]?.slidOff = true
            views[button]?.isPressed = false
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
            switch state.target {
            case .zoomPair:
                break
            case .extraKey(let key):
                release(key)
            case .button(let button):
                views[button]?.isPressed = false
                switch button.behaviour {
                case .key(let code):
                    // Like a letter key: the key comes up and a latched modifier is used up.
                    onKey?(KeyEvent(keyCode: code, isDown: false, modifiers: modifiers.active))
                    modifiers.consume()
                case .actsOnLift:
                    if !cancelled, !state.slidOff { onAction?(button) }
                case .off:
                    break
                }
            }
        }
    }

    /// An extra key comes up with its own modifiers. A latched modifier was not sent with it and
    /// is not used up, so it is still there for the next key.
    private func release(_ key: ExtraKey) {
        extraViews[key]?.isPressed = false
        onKey?(KeyEvent(keyCode: key.keyCode, isDown: false, modifiers: key.modifiers))
    }

    /// The extra keys are going away with fingers still on them: those keys come up now, and
    /// lifting the fingers later does nothing.
    private func releaseExtraKeys() {
        for (id, state) in touches {
            guard case .extraKey(let key) = state.target else { continue }
            state.timer?.invalidate()
            touches[id] = nil
            release(key)
        }
    }

    /// Key down now; with `repeats`, after a pause, repeat like a held hardware key. Returns the
    /// timer to cancel on release. The same two timers as `KeyboardUIView.press`. `modifiers` is
    /// asked at each press: esc and tab send whatever is latched or held then, an extra key
    /// always its own.
    private func press(_ code: UInt16, modifiers: @escaping @MainActor () -> KeyModifiers, repeats: Bool,
                       id: ObjectIdentifier) -> Timer? {
        onKey?(KeyEvent(keyCode: code, isDown: true, modifiers: modifiers()))
        guard repeats else { return nil }
        return Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.touches[id] != nil else { return }
                self.touches[id]?.timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 25, repeats: true) { [weak self] timer in
                    MainActor.assumeIsolated {
                        guard let self, self.touches[id] != nil else { timer.invalidate(); return }
                        self.onKey?(KeyEvent(keyCode: code, isDown: true, isRepeat: true, modifiers: modifiers()))
                    }
                }
            }
        }
    }
}

/// Sees every touch-down in the window it is attached to and takes none of them. It never
/// recognises, never cancels or delays a touch, and neither blocks nor is blocked by any other
/// recogniser, so keys, trackpad gestures, the Mac picture and the panels behave exactly as they
/// do without it.
private final class TouchDownObserver: UIGestureRecognizer {
    var onTouchDown: ((UITouch) -> Void)?

    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        // The state is left alone: a recogniser that failed here would miss a second finger
        // landing while the first is still down.
        for touch in touches { onTouchDown?(touch) }
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }
}

/// One button of the row. Its frame is its whole place in the row (40 or 50 pt wide); the shape
/// drawn inside is a 36-pt circle, or a 46 × 34-pt key for esc and tab. With `fillsFrame`
/// (layout B) the button is a key that fills its frame, 44 × 40 pt on the iPhone Duo.
private final class DeckButtonView: UIView {
    let button: DeckButton
    let fillsFrame: Bool
    var isPressed = false { didSet { updateAppearance() } }
    var isOn = false { didSet { updateAppearance() } }

    private let shape = UIView()
    private let icon = UIImageView()
    private let label = UILabel()

    private var isKey: Bool {
        if case .key = button.behaviour { return true }
        return false
    }

    init(button: DeckButton, fillsFrame: Bool = false) {
        self.button = button
        self.fillsFrame = fillsFrame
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
        if fillsFrame {
            shape.frame = bounds
            shape.layer.cornerRadius = 8
            icon.frame = shape.bounds
            label.frame = shape.bounds
            return
        }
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

/// One of the six extra keys. Its frame is its whole place in the row (36 pt wide on the iPhone
/// Duo); the key drawn inside is 32 × 34 pt. With `fillsFrame` (layout B, on the trackpad) the
/// key fills its frame, 44 × 36 pt on the iPhone Duo.
private final class ExtraKeyView: UIView {
    let key: ExtraKey
    let fillsFrame: Bool
    var isPressed = false { didSet { updateAppearance() } }

    private let shape = UIView()
    private let icon = UIImageView()

    init(key: ExtraKey, fillsFrame: Bool = false) {
        self.key = key
        self.fillsFrame = fillsFrame
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityIdentifier = key.identifier
        accessibilityLabel = key.label
        accessibilityTraits = .keyboardKey
        shape.layer.cornerRadius = 8
        shape.layer.cornerCurve = .continuous
        addSubview(shape)
        let symbols = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        icon.image = Self.symbolNames(for: key).lazy.compactMap { UIImage(systemName: $0, withConfiguration: symbols) }.first
        icon.tintColor = .white
        icon.contentMode = .center
        shape.addSubview(icon)
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// The first name this iOS version has is used.
    private static func symbolNames(for key: ExtraKey) -> [String] {
        switch key {
        case .undo: ["arrow.uturn.backward"]
        case .redo: ["arrow.uturn.forward"]
        case .copy: ["square.on.square", "doc.on.doc"]
        case .paste: ["list.clipboard", "doc.on.clipboard"]
        case .volumeDown: ["speaker.minus.fill", "speaker.wave.1.fill"]
        case .volumeUp: ["speaker.plus.fill", "speaker.wave.3.fill"]
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if fillsFrame {
            shape.frame = bounds
            icon.frame = shape.bounds
            return
        }
        // 2 pt free on each side of the key; a narrower place gives a narrower key.
        let size = CGSize(width: max(0, min(32, bounds.width - 4)), height: min(34, bounds.height))
        shape.frame = CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                             width: size.width, height: size.height)
        icon.frame = shape.bounds
    }

    private func updateAppearance() {
        shape.backgroundColor = isPressed ? UIColor(white: 0.58, alpha: 1) : UIColor(white: 0.22, alpha: 1)
    }
}

/// The capsule the Zoom button opens over Emoji and Displays (layout A) or over the trackpad's
/// right edge (layout B), with zoom out on its left half and zoom in on its right. Both are
/// drawn "off" until a later change gives them something to do.
private final class ZoomPairView: UIView {
    private var buttons: [ZoomButton: UIImageView] = [:]

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = UIColor(red: 0x2A / 255, green: 0x2A / 255, blue: 0x2E / 255, alpha: 1)
        layer.borderColor = UIColor(red: 0x5A / 255, green: 0x5A / 255, blue: 0x60 / 255, alpha: 1).cgColor
        layer.borderWidth = 1
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.5
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 7
        let symbols = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        for button in ZoomButton.allCases {
            let view = UIImageView(image: UIImage(systemName: button == .zoomOut ? "minus.magnifyingglass" : "plus.magnifyingglass",
                                                  withConfiguration: symbols))
            view.tintColor = .white
            view.contentMode = .center
            view.alpha = ZoomButton.isWired ? 1 : 0.35
            view.isAccessibilityElement = true
            view.accessibilityIdentifier = button.identifier
            view.accessibilityLabel = button.label
            view.accessibilityTraits = ZoomButton.isWired ? .button : [.button, .notEnabled]
            buttons[button] = view
            addSubview(view)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Places each button; `frames` are measured from the capsule's own corner.
    func layout(_ frames: [ZoomButton: CGRect]) {
        for (button, view) in buttons { view.frame = frames[button] ?? .zero }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }
}
