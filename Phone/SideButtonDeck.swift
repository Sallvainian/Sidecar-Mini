import SidecarKit
import SwiftUI
import UIKit

/// The whole deck in layout B: the keyboard above a narrower trackpad, with a column of five
/// key-shaped buttons on each side of it. The six extra keys and the Zoom pair lie on the trackpad.
///
/// And in layout C: the keyboard above a trackpad as wide as layout A's, with the ten buttons
/// drawn on it as plain icons, five along each side.
///
/// In both, the Mac's desktops show at the top of the trackpad, in the room the layout keeps for
/// them, while the six extra keys are closed; the trackpad view draws them there, and a tap on
/// a grey tile asks the Mac for that desktop.
///
/// One UIKit view holds all three parts, placed from `DeckLayoutB.frames` or `DeckLayoutC.frames`.
/// The buttons view lies on top over the whole deck and takes only the touches that land on a
/// button, an extra key or the open Zoom pair (`DeckButtonRowView.point(inside:with:)`); UIKit
/// hands every other touch to the keyboard or the trackpad beneath it, and keeps sending it there
/// until the finger lifts. In layout C that is the whole touch rule: a touch that starts on the
/// trackpad never reaches an icon it slides over.
final class SideButtonDeckView: UIView {
    let buttons: DeckButtonRowView
    let trackpad: TrackpadUIView
    /// Made when the keys show and removed when they hide, as layout A does, so the keys come
    /// back on the letters.
    private(set) var keyboard: KeyboardUIView?
    var onKey: ((KeyEvent) -> Void)? {
        didSet {
            buttons.onKey = onKey
            trackpad.onKey = onKey
            keyboard?.onKey = onKey
        }
    }
    var onPointer: ((RelativePointerEvent) -> Void)? {
        didSet {
            trackpad.onPointer = onPointer
            keyboard?.onPointer = onPointer
        }
    }
    /// Whether the keys are hidden: the trackpad takes their room and gets Click and Right-click.
    var keysHidden: Bool {
        didSet {
            guard keysHidden != oldValue else { return }
            showOrHideKeys()
        }
    }

    /// Whether the six extra keys show at the top of the trackpad, in the desktops' place.
    var extraKeysOpen = false {
        didSet {
            buttons.extraKeysOpen = extraKeysOpen
            guard extraKeysOpen != oldValue else { return }
            setNeedsLayout()
        }
    }

    private let modifiers: ModifierState
    /// B or C. A view is made for one layout and never changes it.
    let layout: DeckLayoutChoice

    init(modifiers: ModifierState, keysHidden: Bool, layout: DeckLayoutChoice) {
        self.modifiers = modifiers
        self.keysHidden = keysHidden
        self.layout = layout
        buttons = DeckButtonRowView(modifiers: modifiers, layout: layout)
        trackpad = TrackpadUIView(modifiers: modifiers)
        super.init(frame: .zero)
        backgroundColor = .clear
        addSubview(trackpad)
        // Last, so it is over the keyboard and the trackpad.
        addSubview(buttons)
        showOrHideKeys()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func showOrHideKeys() {
        buttons.keysHidden = keysHidden
        trackpad.showsButtons = keysHidden
        if keysHidden {
            keyboard?.removeFromSuperview()
            keyboard = nil
        } else if keyboard == nil {
            let view = KeyboardUIView(modifiers: modifiers)
            view.onKey = onKey
            view.onPointer = onPointer
            insertSubview(view, belowSubview: buttons)
            keyboard = view
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The same rectangles the tests compare with the design.
        let frames = layout == .c
            ? DeckLayoutC.frames(deck: bounds.size, keyboardHidden: keysHidden, extraKeysOpen: extraKeysOpen)
            : DeckLayoutB.frames(deck: bounds.size, keyboardHidden: keysHidden, extraKeysOpen: extraKeysOpen)
        buttons.frame = bounds
        trackpad.frame = frames.trackpadArea
        // The desktops' room, as the trackpad view measures it; none while the extra keys have it.
        trackpad.desktopRoom = frames.desktops?.offsetBy(dx: -frames.trackpadArea.minX, dy: -frames.trackpadArea.minY)
        if let keys = frames.keyboard {
            // The view also takes the gap strips above and below the keys; see `touchMargin`.
            let margin = KeyboardUIView.touchMargin
            keyboard?.frame = CGRect(x: keys.minX, y: keys.minY - margin.top, width: keys.width,
                                     height: keys.height + margin.top + margin.bottom)
        }
    }
}

/// Layout B's or layout C's deck for SwiftUI. `InputDeck` owns what is on and what a button does;
/// this only hands it on.
struct SideButtonDeck: UIViewRepresentable {
    let session: ClientSession
    let modifiers: ModifierState
    /// B or C. The UIKit view keeps the layout it was made with, so `InputDeck` gives each
    /// layout its own view (`.id`).
    let layout: DeckLayoutChoice
    let keysHidden: Bool
    let swipeEnabled: Bool
    let onButtons: Set<DeckButton>
    let extraKeysOpen: Bool
    let zoomPairOpen: Bool
    /// The halves of the Zoom pair that are "off" just now: zoom out at 1x, zoom in at 4x.
    let zoomOff: Set<ZoomButton>
    /// The buttons that are "off" just now: Apps and Microphone while the Mac's picture is not
    /// showing.
    let offNow: Set<DeckButton>
    /// The desktops the Mac reported; nil until it has.
    let desktops: DesktopList?
    let act: (DeckButton) -> Void
    /// A finger stayed on Microphone for the hold time.
    let hold: (DeckButton) -> Void
    /// A finger lifted from zoom out or zoom in: one zoom step.
    let stepZoom: (ZoomButton) -> Void
    /// A finger touched down outside the open Zoom pair and the Zoom button.
    let closeZoomPair: () -> Void

    func makeUIView(context: Context) -> SideButtonDeckView {
        let view = SideButtonDeckView(modifiers: modifiers, keysHidden: keysHidden, layout: layout)
        view.onKey = { [session] in session.send($0) }
        view.onPointer = { [session] in session.send($0) }
        view.trackpad.onScroll = { [session] in session.send($0) }
        view.trackpad.onDesktopRequest = { [session] in session.send($0) }
        update(view)
        return view
    }

    func updateUIView(_ view: SideButtonDeckView, context: Context) {
        update(view)
    }

    private func update(_ view: SideButtonDeckView) {
        view.keysHidden = keysHidden
        view.trackpad.swipeEnabled = swipeEnabled
        view.buttons.onButtons = onButtons
        view.extraKeysOpen = extraKeysOpen
        view.trackpad.desktops = desktops
        view.buttons.zoomPairOpen = zoomPairOpen
        view.buttons.zoomOff = zoomOff
        view.buttons.offNow = offNow
        view.buttons.onAction = act
        view.buttons.onHold = hold
        view.buttons.onZoomStep = stepZoom
        view.buttons.onTouchOutsideZoomPair = closeZoomPair
    }
}
