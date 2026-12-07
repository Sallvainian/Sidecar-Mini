import SidecarKit
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Layout A's row of buttons above the keyboard: Apps, Microphone, Keyboard, esc, tab, the room
/// for the desktops, then Emoji, Displays, Zoom, Extra keys and More.
///
/// Every touch is tracked separately, like the keyboard's. esc and tab act as keys: down when the
/// finger touches, repeating while it stays. Keyboard, Emoji, Zoom, Extra keys and More act when
/// the finger lifts, and not at all if it slid off first. Buttons a later change wires are drawn
/// faint and ignore touches. A finger that stays on Microphone for half a second holds it
/// (`DeckButton.opensOnHold`): the hold is reported, and lifting afterwards does nothing.
///
/// Two things the row can show on top of that. The six extra keys take the desktops' room and
/// act as keys that send only their own shortcut. The Zoom pair is a capsule over Emoji and
/// Displays: it takes every touch that lands on it, and a touch anywhere else closes it without
/// losing that touch. Its two halves, zoom out and zoom in, each step the picture's zoom when the
/// finger lifts from the half it touched; a half with no level left to go to is "off".
///
/// The same view also draws layout B, where it lies over the whole deck: the ten buttons are
/// keys in a column on each side of the trackpad, and the six extra keys and the Zoom pair are on
/// the trackpad. There it takes only the touches that land on one of those and lets every other
/// touch through to the keyboard or trackpad beneath. The touch rules are the same in both.
///
/// In layout A the row also holds the desktop strip (`DesktopStripView`), in the room between
/// tab and Emoji, once the Mac has reported its desktops and while the extra keys are closed. A
/// touch that starts on the strip scrolls it, or, lifted without sliding from a grey tile, asks
/// the Mac for that desktop (`onDesktopRequest`); until then the room is empty and a touch
/// there does nothing.
///
/// And it draws layout C, again over the whole deck: the ten buttons are plain icons on the
/// trackpad itself, five along each side, with the six extra keys and the Zoom pair between
/// them. `DeckTouchRule` says which touches are the view's: one that starts on an icon, an extra
/// key or the open Zoom pair. Every other touch goes to the trackpad beneath and stays the
/// trackpad's until it lifts, so sliding over an icon presses nothing.
final class DeckButtonRowView: UIView {
    var onKey: ((KeyEvent) -> Void)?
    /// A button that acts on lift was tapped: Apps, Microphone, Keyboard, Emoji, Displays, Zoom,
    /// Extra keys or More.
    var onAction: ((DeckButton) -> Void)?
    /// A finger stayed on a button that opens something on a hold, Microphone, for
    /// `DeckButton.holdDuration` without sliding off. Reported once, while the finger is still
    /// down; its lift then does nothing.
    var onHold: ((DeckButton) -> Void)?
    /// While the Zoom pair is open, a finger touched down somewhere other than the pair and the
    /// Zoom button: a key, the trackpad, another button, the Mac picture.
    var onTouchOutsideZoomPair: (() -> Void)?
    /// The buttons drawn blue: Apps while the launcher sheet is open, Microphone while
    /// dictation listens, Keyboard while the keys are hidden, Zoom while its pair is open, Extra
    /// keys while the six keys show, More while its panel is open.
    var onButtons: Set<DeckButton> = [] {
        didSet {
            guard onButtons != oldValue else { return }
            for (button, view) in views { view.isOn = onButtons.contains(button) }
        }
    }
    /// Layout A only: the desktops the Mac reported, drawn in the desktops' room; nil until it
    /// has. In layouts B and C the desktops are on the trackpad, which draws them itself.
    var desktops: DesktopList? {
        didSet {
            guard desktops != oldValue else { return }
            strip?.list = desktops
            setNeedsLayout()
        }
    }
    /// Layout A only: a grey tile of the desktop strip was tapped. The request goes to the Mac
    /// alone: no key with it, and a latched modifier is neither sent nor used up.
    var onDesktopRequest: ((DesktopRequest) -> Void)?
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
        didSet {
            zoomPair.isHidden = !zoomPairOpen
            if oldValue, !zoomPairOpen { dropZoomPairTouches() }
        }
    }
    /// The halves of the Zoom pair that are "off": zoom out while the picture is at 1x, zoom in
    /// while it is at 4x. An "off" half is drawn faint and a touch on it does nothing.
    var zoomOff: Set<ZoomButton> = [] {
        didSet { zoomPair.off = zoomOff }
    }
    /// The buttons that are "off" just now although they are wired (`DeckButton.offNow`): Apps
    /// and Microphone while the Mac's picture is not showing. Such a button is drawn faint, and
    /// a touch that starts on it gives no vibration and does nothing; in layout C it also never
    /// becomes a trackpad touch.
    var offNow: Set<DeckButton> = [] {
        didSet {
            guard offNow != oldValue else { return }
            for (button, view) in views { view.isOffNow = offNow.contains(button) }
        }
    }
    /// A finger lifted from zoom out or zoom in, on the half it touched: one zoom step. Nothing
    /// is sent to the Mac for it.
    var onZoomStep: ((ZoomButton) -> Void)?
    /// Layouts B and C only: whether the keys are hidden, which puts the six extra keys at the
    /// top of the big trackpad and, in layout C, spreads the icons over its height.
    var keysHidden = false {
        didSet {
            guard keysHidden != oldValue else { return }
            setNeedsLayout()
        }
    }
    let modifiers: ModifierState
    /// Layout A's row, or layout B's columns or layout C's icons over the whole deck.
    let layout: DeckLayoutChoice

    /// The row is drawn this far inside the view at the top and bottom, so a touch in the gap
    /// above or below a button still belongs to it.
    static let touchMargin: CGFloat = 3

    /// What a finger landed on. A touch on the open Zoom pair belongs to the pair, also on a
    /// half that is "off", so that Emoji and Displays under it get nothing.
    private typealias Target = DeckTarget

    private struct TouchState {
        let target: Target
        var timer: Timer?
        /// The finger slid off a button that acts on lift: lifting does nothing.
        var slidOff = false
        /// The press was held and the hold reported: lifting does nothing. Layouts A and B
        /// keep it here; in layout C `rule` keeps it too and is the one asked.
        var held = false
        /// The half of the Zoom pair the touch started on, when it started on one that was
        /// not "off".
        var zoomHalf: ZoomButton?
        /// Layout C only: the touch rule's own record of this touch, which says whether the
        /// finger is still on its icon and what lifting does.
        var rule: DeckTouchRule.Touch?
    }

    private var views: [DeckButton: DeckButtonView] = [:]
    private var extraViews: [ExtraKey: ExtraKeyView] = [:]
    private let zoomPair = ZoomPairView()
    /// Layout A only: the desktop strip in the row.
    private let strip: DesktopStripView?
    private var touches: [ObjectIdentifier: TouchState] = [:]
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private let touchDowns = TouchDownObserver()

    init(modifiers: ModifierState, layout: DeckLayoutChoice = .a) {
        self.modifiers = modifiers
        self.layout = layout
        strip = layout == .a ? DesktopStripView(home: .row) : nil
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        // In layout B a button is drawn as a key that fills its frame, in layout C as a plain
        // icon. On the trackpad (B and C) an extra key is a key that fills its frame.
        let style: DeckButtonView.Style = switch layout {
        case .a: .row
        case .b: .key
        case .c: .icon
        }
        for button in DeckButton.allCases {
            let view = DeckButtonView(button: button, style: style)
            views[button] = view
            addSubview(view)
        }
        for key in ExtraKey.allCases {
            let view = ExtraKeyView(key: key, fillsFrame: layout != .a)
            view.isHidden = true
            extraViews[key] = view
            addSubview(view)
        }
        if let strip {
            strip.onRequest = { [weak self] in self?.onDesktopRequest?($0) }
            addSubview(strip)
        }
        // Last, so it is drawn over Emoji and Displays, and over the end of the desktop strip.
        zoomPair.isHidden = true
        addSubview(zoomPair)
        touchDowns.onTouchDown = { [weak self] touch in self?.sawTouchDown(touch) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Layout B's rectangles for the deck this view covers, or layout C's in the same shape.
    private var sideFrames: DeckLayoutB.Frames {
        if layout == .c {
            return DeckLayoutC.frames(deck: bounds.size, keyboardHidden: keysHidden, extraKeysOpen: extraKeysOpen)
        }
        return DeckLayoutB.frames(deck: bounds.size, keyboardHidden: keysHidden, extraKeysOpen: extraKeysOpen)
    }

    /// The Zoom pair's capsule and halves for this view. Across, they are in the view's own
    /// coordinates in every layout: layout A's row starts at the deck's left edge.
    private var pairFrames: DeckLayoutA.ZoomPair {
        if layout != .a { return sideFrames.zoomPair }
        return DeckLayoutA.frames(deck: CGSize(width: bounds.width, height: 0), keyboardHidden: false,
                                  extraKeysOpen: extraKeysOpen).zoomPair
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if layout != .a {
            // The view covers the whole deck, so the design's rectangles are used as they are.
            let frames = sideFrames
            for (button, view) in views {
                guard layout == .c else {
                    view.frame = frames.buttons[button] ?? .zero
                    continue
                }
                // An icon's view is its whole touch area, which is also what VoiceOver and the
                // checks measure; the picture is drawn in the middle of it.
                let area = frames.touchAreas[button] ?? .zero
                view.frame = area
                view.pictureFrame = (frames.buttons[button] ?? .zero).offsetBy(dx: -area.minX, dy: -area.minY)
            }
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
        // The desktop strip, in the room between tab and Emoji and as tall as this view, so the
        // gaps above and below its tray are the strip's too. While the six extra keys have the
        // room the desktops are on the trackpad instead.
        let slot = frames.desktopSlot
        let room = CGRect(x: slot.minX, y: Self.touchMargin, width: slot.width, height: height)
        strip?.layOut(in: extraKeysOpen ? nil : room, top: 0, bottom: bounds.height)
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
    /// In layout C it is `DeckTouchRule`: what the touch presses, or the "off" icon that
    /// swallows it. Nil there is a touch the trackpad or the keyboard keeps.
    private func target(at point: CGPoint) -> Target? {
        if layout == .b { return sideFrames.target(at: point, zoomPairOpen: zoomPairOpen) }
        if layout == .c {
            switch DeckTouchRule.owner(ofTouchStartingAt: point, in: sideFrames, zoomPairOpen: zoomPairOpen,
                                       offNow: offNow) {
            case .press(let target), .swallowed(let target): return target
            case .trackpad, .elsewhere: return nil
            }
        }
        func holds(_ view: UIView) -> Bool {
            !view.isHidden && view.frame.insetBy(dx: 0, dy: -Self.touchMargin).contains(point)
        }
        if !zoomPair.isHidden, zoomPair.frame.minX <= point.x, point.x < zoomPair.frame.maxX { return .zoomPair }
        if let key = extraViews.first(where: { holds($0.value) })?.key { return .extraKey(key) }
        if let button = views.first(where: { holds($0.value) })?.key { return .button(button) }
        return nil
    }

    /// In layouts B and C the view lies over the keyboard and the trackpad, so it takes a touch
    /// only where a button, an extra key or the open Zoom pair is; any other touch goes to the
    /// view beneath. Layout A's row takes every touch inside it, as before.
    ///
    /// UIKit asks this once, when a finger first touches, and sends the touch to the same view
    /// until it lifts. That is what keeps a touch that starts on layout C's trackpad a trackpad
    /// touch while it slides over an icon, and a touch that starts on an "off" icon away from
    /// the trackpad.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard layout != .a else { return super.point(inside: point, with: event) }
        return target(at: point) != nil
    }

    /// Layout A's desktop strip takes the touches that start on it, to scroll or as a tap on a
    /// tile. Where the row has something of its own at that point the touch stays the row's:
    /// the open Zoom pair lies over the strip's right end, and a touch on the pair belongs to
    /// the pair.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        if let strip, let hit, hit.isDescendant(of: strip), target(at: point) != nil { return self }
        return hit
    }

    /// The half of the open Zoom pair a point is on, zoom out or zoom in; nil off the pair.
    private func zoomHalf(at point: CGPoint) -> ZoomButton? {
        guard bounds.contains(point), target(at: point) == .zoomPair else { return nil }
        return pairFrames.button(at: point.x)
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
            let point = touch.location(in: self)
            // Layout C asks the touch rule what this touch presses. Nothing, for a touch on an
            // "off" icon: no vibration and nothing sent.
            var rule: DeckTouchRule.Touch?
            let found: Target?
            if layout == .c {
                let started = DeckTouchRule.Touch(startingAt: point, in: sideFrames, zoomPairOpen: zoomPairOpen,
                                                  offNow: offNow)
                rule = started
                found = started.pressed
            } else {
                found = target(at: point)
            }
            guard let target = found else { continue }
            let id = ObjectIdentifier(touch)
            var state = TouchState(target: target, rule: rule)
            switch target {
            case .zoomPair:
                // A half that is "off": no vibration and no step, and nothing for what lies
                // under the capsule either. Otherwise the half steps the zoom on lift.
                guard let half = pairFrames.button(at: point.x), !zoomOff.contains(half) else { continue }
                state.zoomHalf = half
            case .extraKey(let key):
                state.timer = press(key.keyCode, modifiers: { key.modifiers }, repeats: key.repeats, id: id)
                extraViews[key]?.isPressed = true
            case .button(let button):
                // "Off" just now: no vibration, nothing sent, nothing opens.
                if button.isOff(offNow: offNow) { continue }
                switch button.behaviour {
                case .off:
                    // No vibration, nothing sent, nothing opens.
                    continue
                case .key(let code):
                    state.timer = press(code, modifiers: { [modifiers] in modifiers.active }, repeats: true, id: id)
                case .actsOnLift:
                    // Microphone: a finger that is still on it after the hold time holds it.
                    if button.opensOnHold { state.timer = holdTimer(id: id) }
                }
                views[button]?.isPressed = true
            }
            haptics.impactOccurred(intensity: 0.6)
            self.touches[id] = state
            if state.zoomHalf != nil { showPressedZoomHalves() }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let state = self.touches[id], !state.slidOff else { continue }
            let point = touch.location(in: self)
            if let half = state.zoomHalf {
                // The Zoom pair, the same in all three layouts: off the half the touch started
                // on is off the button, and sliding back does not undo it.
                guard zoomHalf(at: point) != half else { continue }
                self.touches[id]?.slidOff = true
                showPressedZoomHalves()
                continue
            }
            guard case .button(let button) = state.target, button.behaviour == .actsOnLift else { continue }
            if var rule = state.rule {
                // Layout C: off the icon's own touch area is off the icon.
                rule.move(to: point, in: sideFrames)
                self.touches[id]?.rule = rule
                guard rule.slidOff else { continue }
            } else {
                guard target(at: point) != state.target else { continue }
            }
            self.touches[id]?.slidOff = true
            // A finger that slid off holds nothing.
            if button.opensOnHold { state.timer?.invalidate() }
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
                guard let half = state.zoomHalf else { break }
                showPressedZoomHalves()
                // One step, when the finger lifts from the half it started on and that half
                // has not turned "off" under it.
                if !cancelled, !state.slidOff, !zoomOff.contains(half) { onZoomStep?(half) }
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
                    if let rule = state.rule {
                        // Layout C: the touch rule says what lifting does.
                        if rule.lift(cancelled: cancelled) == .action(button) { onAction?(button) }
                    } else if !cancelled, !state.slidOff, !state.held {
                        onAction?(button)
                    }
                case .off:
                    break
                }
            }
        }
    }

    /// Fires once, `DeckButton.holdDuration` after a finger touched a button that opens
    /// something on a hold. On the main run loop, in the modes that also run while a finger
    /// scrolls the desktop strip. `finish` cancels it when the finger lifts first.
    private func holdTimer(id: ObjectIdentifier) -> Timer {
        let timer = Timer(timeInterval: DeckButton.holdDuration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.holdTimeIsUp(id) }
        }
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }

    /// The hold time is up for a touch. With the finger still on the button it touched, the
    /// press is a hold: the button is drawn unpressed, the hold is reported, and the lift
    /// that follows does nothing. A finger that slid off first holds nothing.
    private func holdTimeIsUp(_ id: ObjectIdentifier) {
        guard var state = touches[id], case .button(let button) = state.target, button.opensOnHold,
              !state.slidOff, !state.held else { return }
        if var rule = state.rule {
            // Layout C: the touch rule says whether this is a hold.
            guard rule.hold() else { return }
            state.rule = rule
        }
        state.held = true
        state.timer = nil
        touches[id] = state
        views[button]?.isPressed = false
        onHold?(button)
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

    /// The Zoom pair closed with fingers still on it: lifting them later does nothing.
    private func dropZoomPairTouches() {
        for (id, state) in touches where state.target == .zoomPair { touches[id] = nil }
        showPressedZoomHalves()
    }

    /// Draws as pressed the halves of the Zoom pair that have a finger on them.
    private func showPressedZoomHalves() {
        zoomPair.pressed = Set(touches.values.filter { !$0.slidOff }.compactMap(\.zoomHalf))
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
/// drawn inside is a 36-pt circle, or a 46 × 34-pt key for esc and tab. In layout B the button is
/// a key that fills its frame, 44 × 40 pt on the iPhone Duo. In layout C its frame is its touch
/// area, 44 × 44 pt, and all that is drawn is a picture in `pictureFrame`, 23 × 23 pt: no box.
private final class DeckButtonView: UIView {
    enum Style {
        /// Layout A: a circle, or a key for esc and tab, inside the button's place in the row.
        case row
        /// Layout B: a key that fills the frame.
        case key
        /// Layout C: a plain icon on the trackpad.
        case icon
    }

    let button: DeckButton
    let style: Style
    var isPressed = false { didSet { updateAppearance() } }
    var isOn = false { didSet { updateAppearance() } }
    /// "Off" just now although it is wired: drawn faint and reported as not enabled.
    var isOffNow = false { didSet { updateAppearance() } }
    /// Layout C only: where the picture is drawn, measured from this view's corner.
    var pictureFrame = CGRect.zero {
        didSet {
            guard pictureFrame != oldValue else { return }
            setNeedsLayout()
        }
    }

    /// Layout C: the circle behind the picture while a finger is on the icon.
    private static let pressedHaloSize: CGFloat = 40
    /// Layout C: the picture at rest is white at this strength.
    private static let iconStrength: CGFloat = 0.55

    private let shape = UIView()
    private let icon = UIImageView()
    private let label = UILabel()

    private var isKey: Bool {
        if case .key = button.behaviour { return true }
        return false
    }

    init(button: DeckButton, style: Style = .row) {
        self.button = button
        self.style = style
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityIdentifier = button.identifier
        shape.layer.cornerCurve = .continuous
        addSubview(shape)
        if style == .icon {
            // The shape is only the circle shown while pressed; the picture lies over it, in
            // its own rectangle, and is scaled to fit that rectangle whatever the symbol's shape.
            if button == .escape {
                label.text = "esc"
                label.font = .systemFont(ofSize: 15, weight: .semibold)
                label.textAlignment = .center
                label.adjustsFontSizeToFitWidth = true
                label.minimumScaleFactor = 0.5
                label.baselineAdjustment = .alignCenters
                addSubview(label)
            } else {
                let symbols = UIImage.SymbolConfiguration(pointSize: DeckLayoutC.pictureSize, weight: .regular)
                icon.image = Self.symbolNames(for: button).lazy.compactMap { UIImage(systemName: $0, withConfiguration: symbols) }.first
                icon.contentMode = .scaleAspectFit
                addSubview(icon)
            }
        } else if button == .escape {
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
        if style == .icon {
            // The circle never reaches outside the touch area.
            let halo = min(Self.pressedHaloSize, bounds.width, bounds.height)
            shape.frame = CGRect(x: bounds.midX - halo / 2, y: bounds.midY - halo / 2, width: halo, height: halo)
            shape.layer.cornerRadius = halo / 2
            icon.frame = pictureFrame
            label.frame = pictureFrame
            return
        }
        if style == .key {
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
        let isOff = button.behaviour == .off || isOffNow
        if style == .icon {
            // No box. At rest the picture is white at 55%; under a finger it is full white on a
            // circle of white at 14%; while its panel, pop-out or mode is active it is blue.
            let colour: UIColor
            if isOn, button.hasOnState {
                colour = .systemBlue
            } else {
                colour = isPressed ? .white : UIColor(white: 1, alpha: Self.iconStrength)
            }
            icon.tintColor = colour
            label.textColor = colour
            shape.backgroundColor = isPressed ? UIColor(white: 1, alpha: 0.14) : .clear
        } else if isOn, button.hasOnState {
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
/// Duo); the key drawn inside is 32 × 34 pt. With `fillsFrame` (layouts B and C, on the trackpad)
/// the key fills its frame, 44 × 36 pt on the iPhone Duo.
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

/// The capsule the Zoom button opens over Emoji and Displays (layout A), over the trackpad's
/// right edge (layout B) or on the trackpad left of the magnifier icon (layout C), with zoom out
/// on its left half and zoom in on its right. A half with no level left to go to is drawn
/// "off"; a half with a finger on it gets a light circle behind its icon.
private final class ZoomPairView: UIView {
    /// The halves drawn "off": faint, and reported as not enabled.
    var off: Set<ZoomButton> = [] {
        didSet {
            guard off != oldValue else { return }
            updateAppearance()
        }
    }
    /// The halves with a finger on them.
    var pressed: Set<ZoomButton> = [] {
        didSet {
            guard pressed != oldValue else { return }
            updateAppearance()
        }
    }

    /// The circle behind the icon of a half with a finger on it.
    private static let pressedCircleSize: CGFloat = 30

    private var buttons: [ZoomButton: UIImageView] = [:]
    private var circles: [ZoomButton: UIView] = [:]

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
            // The pressed colour of the keys and of the row's buttons.
            let circle = UIView()
            circle.backgroundColor = UIColor(white: 0.58, alpha: 1)
            circle.isHidden = true
            circles[button] = circle
            addSubview(circle)
            let view = UIImageView(image: UIImage(systemName: button == .zoomOut ? "minus.magnifyingglass" : "plus.magnifyingglass",
                                                  withConfiguration: symbols))
            view.tintColor = .white
            view.contentMode = .center
            view.isAccessibilityElement = true
            view.accessibilityIdentifier = button.identifier
            view.accessibilityLabel = button.label
            buttons[button] = view
            addSubview(view)
        }
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Places each button; `frames` are measured from the capsule's own corner.
    func layout(_ frames: [ZoomButton: CGRect]) {
        for (button, view) in buttons {
            let frame = frames[button] ?? .zero
            view.frame = frame
            let size = min(Self.pressedCircleSize, frame.width, frame.height)
            circles[button]?.frame = CGRect(x: frame.midX - size / 2, y: frame.midY - size / 2, width: size, height: size)
            circles[button]?.layer.cornerRadius = size / 2
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    private func updateAppearance() {
        for (button, view) in buttons {
            let isOff = off.contains(button)
            view.alpha = isOff ? 0.35 : 1
            view.accessibilityTraits = isOff ? [.button, .notEnabled] : .button
            circles[button]?.isHidden = isOff || !pressed.contains(button)
        }
    }
}
