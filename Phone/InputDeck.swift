import SidecarKit
import SwiftUI

enum DeckMode: String, CaseIterable {
    case keyboard, trackpad
}

/// Whether the screen splits into display + keyboard/trackpad.
enum LaptopSetting: String, CaseIterable {
    /// Split when the phone is bent to roughly a right angle with the fold horizontal.
    case auto
    case on
    case off

    var title: String {
        switch self {
        case .auto: "Auto"
        case .on: "On"
        case .off: "Off"
        }
    }
}

/// The bottom half in laptop mode, in the layout saved by the More panel.
///
/// Layout A: a row of buttons, the keyboard (hold space for a quick trackpad) and a small
/// trackpad. The row's Keyboard button swaps the keys and the small trackpad for one big trackpad
/// with Click and Right-click, and back. Its Extra keys button shows six more keys in the row,
/// and its Zoom button opens the zoom out and zoom in pair, which step the picture's zoom.
///
/// Layout B: the same buttons as keys in a column on each side of a narrower trackpad, under a
/// taller keyboard; the extra keys and the Zoom pair show on the trackpad (`SideButtonDeck`).
///
/// Layout C: the same buttons as plain icons on a full-width trackpad, five along each side,
/// under a keyboard taller still; the extra keys and the Zoom pair show on the trackpad between
/// them. A touch presses an icon only if it starts on it (`SideButtonDeck`, `DeckTouchRule`).
struct InputDeck: View {
    let session: ClientSession
    /// The desktops of the screen this phone shows, as the Mac last reported them; nil until
    /// it has, and then the desktops' room in each layout stays empty.
    let desktops: DesktopList?
    /// Whether the Mac's picture is showing. While it is not, Apps and Microphone are "off":
    /// faint, and a touch on either does nothing.
    let isStreaming: Bool
    /// Whether dictation is listening; the Microphone button shows blue while it is.
    let isListening: Bool
    /// A finger lifted from the Microphone button: dictation starts listening, or stops.
    let onMicrophone: () -> Void
    /// A finger stayed on the Microphone button for the hold time: the dictation history
    /// opens, and nothing starts listening.
    let onMicrophoneHold: () -> Void
    /// Whether the More panel is open; the More button opens it and shows blue while it is.
    @Binding var showsMore: Bool
    /// Whether the Displays sheet is open; the Displays button opens it and shows blue while
    /// it is.
    @Binding var showsDisplays: Bool
    /// Whether the launcher sheet is open; the Apps button opens it and shows blue while it is.
    @Binding var showsLauncher: Bool
    /// Whether the six extra keys show. Kept by the app's model, so it outlives the deck going
    /// away and ends with the app.
    @Binding var extraKeysOpen: Bool
    /// How far the picture above the deck is magnified. Zoom out and zoom in step it, and each
    /// is "off" while it has no level left to go to. A step is told where the Mac last said
    /// its pointer is (`ClientSession.pointerPosition`), so the part that shows afterwards has
    /// the pointer in it; with no position reported the step keeps the middle. Kept by the
    /// screen that also shows the picture, which returns it to 1x when the deck goes away.
    @Binding var zoom: PictureZoom
    /// "trackpad" means the keys are hidden. Kept when the deck goes away and when the app restarts.
    @AppStorage("deckMode") private var mode = DeckMode.keyboard
    /// The layout the More panel saved. Read through `DeckLayoutChoice.shown`, so a value this
    /// build does not know draws layout A.
    @AppStorage(DeckLayoutChoice.storageKey) private var savedLayout = DeckLayoutChoice.a.rawValue
    /// The More panel's switch: three fingers sliding on the trackpad send Undo or Redo.
    @AppStorage(PhoneModel.threeFingerSwipeKey) private var swipeEnabled = false
    /// Whether the Zoom pair is open. The deck's own, so it closes when the deck goes away.
    @State private var zoomPairOpen = false
    @StateObject private var modifiers = ModifierHolder()

    var body: some View {
        let layout = DeckLayoutChoice.shown(savedLayout)
        return GeometryReader { geometry in
            let keysHidden = mode == .trackpad
            if layout != .a {
                // One UIKit view for the whole deck, placed from `DeckLayoutB.frames` or
                // `DeckLayoutC.frames`. B and C each get a view of their own.
                SideButtonDeck(session: session, modifiers: modifiers.state, layout: layout, keysHidden: keysHidden,
                               swipeEnabled: swipeEnabled,
                               onButtons: onButtons(keysHidden: keysHidden, extraKeys: extraKeysOpen),
                               extraKeysOpen: extraKeysOpen, zoomPairOpen: zoomPairOpen, zoomOff: zoomOff,
                               offNow: DeckButton.offNow(isStreaming: isStreaming),
                               desktops: desktops, act: act, hold: hold,
                               stepZoom: { zoom.step($0, pointer: session.pointerPosition) },
                               closeZoomPair: { zoomPairOpen = false })
                    .id(layout)
                    .frame(width: geometry.size.width, height: geometry.size.height)
            } else {
                rowLayout(deck: geometry.size, keysHidden: keysHidden)
            }
        }
        .background(Color(white: 0.1))
        .environment(\.colorScheme, .dark)
        // The Zoom pair closes when the keyboard hides or shows, when the extra keys open and
        // when the layout changes.
        .onChange(of: mode) { zoomPairOpen = false }
        .onChange(of: extraKeysOpen) { _, open in
            if open { zoomPairOpen = false }
        }
        .onChange(of: layout) { zoomPairOpen = false }
    }

    /// Layout A: three views placed from `DeckLayoutA.frames`.
    private func rowLayout(deck: CGSize, keysHidden: Bool) -> some View {
        // One source for every size: the rectangles the tests compare with the design.
        // On a deck with no room for the six keys, such as the folded front screen with Laptop
        // layout "On", Extra keys stays off: no keys, not blue, and a tap on it does nothing. It
        // is open again, if it was, once the deck is wide enough.
        let extraKeysFit = DeckLayoutA.hasRoomForExtraKeys(deckWidth: deck.width)
        let extraKeysShow = extraKeysOpen && extraKeysFit
        let frames = DeckLayoutA.frames(deck: deck, keyboardHidden: keysHidden, extraKeysOpen: extraKeysShow)
        let row = frames.buttonRow.insetBy(dx: 0, dy: -DeckButtonRowView.touchMargin)
        // While the extra keys have the row's room, the desktops are at the top of the trackpad:
        // their room there, as the trackpad view measures it.
        let area = frames.trackpadArea
        let desktopRoomOnTrackpad = extraKeysShow ? frames.desktops.offsetBy(dx: -area.minX, dy: -area.minY) : nil
        return ZStack(alignment: .topLeading) {
            DeckButtonRowRepresentable(session: session, modifiers: modifiers.state,
                                       onButtons: onButtons(keysHidden: keysHidden, extraKeys: extraKeysShow),
                                       extraKeysOpen: extraKeysShow, zoomPairOpen: zoomPairOpen, zoomOff: zoomOff,
                                       offNow: DeckButton.offNow(isStreaming: isStreaming),
                                       desktops: desktops,
                                       act: { button in
                                           if button == .extraKeys, !extraKeysFit { return }
                                           act(button)
                                       },
                                       hold: hold,
                                       stepZoom: { zoom.step($0, pointer: session.pointerPosition) },
                                       closeZoomPair: { zoomPairOpen = false })
                .frame(width: row.width, height: row.height)
                .offset(x: row.minX, y: row.minY)
                // Above the keyboard, so the open Zoom pair's shadow falls on the keys.
                .zIndex(1)
            if let keys = frames.keyboard {
                // The view also takes the gap strips next to the keys; see `touchMargin`.
                let margin = KeyboardUIView.touchMargin
                let keyboard = CGRect(x: keys.minX, y: keys.minY - margin.top, width: keys.width,
                                      height: keys.height + margin.top + margin.bottom)
                KeyboardRepresentable(session: session, modifiers: modifiers.state)
                    .frame(width: keyboard.width, height: keyboard.height)
                    .offset(x: keyboard.minX, y: keyboard.minY)
            }
            TrackpadRepresentable(session: session, modifiers: modifiers.state, showsButtons: keysHidden,
                                  swipeEnabled: swipeEnabled, desktops: desktops, desktopRoom: desktopRoomOnTrackpad)
                .frame(width: frames.trackpadArea.width, height: frames.trackpadArea.height)
                .offset(x: frames.trackpadArea.minX, y: frames.trackpadArea.minY)
        }
        .frame(width: deck.width, height: deck.height, alignment: .topLeading)
    }

    /// The halves of the Zoom pair drawn "off": zoom out at 1x, zoom in at 4x.
    private var zoomOff: Set<ZoomButton> {
        Set(ZoomButton.allCases.filter { zoom.isOff($0) })
    }

    /// `extraKeys`: whether the extra keys show, which in layout A also takes room for them.
    private func onButtons(keysHidden: Bool, extraKeys: Bool) -> Set<DeckButton> {
        var on: Set<DeckButton> = []
        if keysHidden { on.insert(.keyboard) }
        if zoomPairOpen { on.insert(.zoom) }
        if extraKeys { on.insert(.extraKeys) }
        if showsMore { on.insert(.more) }
        if showsDisplays { on.insert(.displays) }
        if showsLauncher { on.insert(.apps) }
        if isListening { on.insert(.microphone) }
        return on
    }

    /// A finger lifted from Apps, Microphone, Keyboard, Emoji, Displays, Zoom, Extra keys or
    /// More.
    private func act(_ button: DeckButton) {
        switch button {
        case .microphone:
            // Nothing listens while the Mac's picture is not showing: Microphone is "off"
            // then, as Apps is. Dictation opens no panel and closes none.
            guard isStreaming else { return }
            onMicrophone()
        case .apps:
            // Nothing opens while the Mac's picture is not showing: Apps is "off" then.
            guard isStreaming else { return }
            if showsLauncher {
                showsLauncher = false
            } else {
                // One panel at a time: opening the launcher closes the Zoom pair and the More
                // panel. The extra keys stay as they are.
                zoomPairOpen = false
                showsMore = false
                showsLauncher = true
            }
        case .keyboard:
            mode = mode == .keyboard ? .trackpad : .keyboard
        case .zoom:
            zoomPairOpen.toggle()
        case .extraKeys:
            extraKeysOpen.toggle()
        case .emoji:
            // The Mac's emoji picker opens with control-command-space. Only that shortcut is
            // sent: a latched modifier is neither added nor used up.
            let shortcut: KeyModifiers = [.control, .command]
            session.send(KeyEvent(keyCode: MacKey.space, isDown: true, modifiers: shortcut))
            session.send(KeyEvent(keyCode: MacKey.space, isDown: false, modifiers: shortcut))
        case .displays:
            showsDisplays.toggle()
        case .more:
            showsMore.toggle()
        default:
            break
        }
    }

    /// A finger stayed on a button that opens something on a hold: Microphone, which opens
    /// the dictation history.
    private func hold(_ button: DeckButton) {
        // Nothing opens while the Mac's picture is not showing: Microphone is "off" then.
        guard button == .microphone, isStreaming else { return }
        // One panel at a time: the history closes the Zoom pair, the More panel, the Displays
        // sheet and the launcher. The extra keys stay as they are.
        zoomPairOpen = false
        showsMore = false
        showsDisplays = false
        showsLauncher = false
        onMicrophoneHold()
    }
}

/// Keeps one modifier state for the deck's lifetime, so a latched ⌘ carries across hiding the
/// keys and reaches esc and tab on the button row.
@MainActor
private final class ModifierHolder: ObservableObject {
    let state = ModifierState()
}

private struct DeckButtonRowRepresentable: UIViewRepresentable {
    let session: ClientSession
    let modifiers: ModifierState
    let onButtons: Set<DeckButton>
    let extraKeysOpen: Bool
    let zoomPairOpen: Bool
    /// The halves of the Zoom pair that are "off" just now.
    let zoomOff: Set<ZoomButton>
    /// The buttons that are "off" just now: Apps and Microphone while the Mac's picture is not
    /// showing.
    let offNow: Set<DeckButton>
    let desktops: DesktopList?
    let act: (DeckButton) -> Void
    /// A finger stayed on Microphone for the hold time.
    let hold: (DeckButton) -> Void
    /// A finger lifted from zoom out or zoom in: one zoom step.
    let stepZoom: (ZoomButton) -> Void
    /// A finger touched down outside the open Zoom pair and the Zoom button.
    let closeZoomPair: () -> Void

    func makeUIView(context: Context) -> DeckButtonRowView {
        let view = DeckButtonRowView(modifiers: modifiers)
        view.onKey = { [session] in session.send($0) }
        view.onDesktopRequest = { [session] in session.send($0) }
        return view
    }

    func updateUIView(_ view: DeckButtonRowView, context: Context) {
        view.onButtons = onButtons
        view.extraKeysOpen = extraKeysOpen
        view.zoomPairOpen = zoomPairOpen
        view.zoomOff = zoomOff
        view.offNow = offNow
        view.desktops = desktops
        view.onAction = act
        view.onHold = hold
        view.onZoomStep = stepZoom
        view.onTouchOutsideZoomPair = closeZoomPair
    }
}

private struct KeyboardRepresentable: UIViewRepresentable {
    let session: ClientSession
    let modifiers: ModifierState

    func makeUIView(context: Context) -> KeyboardUIView {
        let view = KeyboardUIView(modifiers: modifiers)
        view.onKey = { [session] in session.send($0) }
        view.onPointer = { [session] in session.send($0) }
        return view
    }

    func updateUIView(_ view: KeyboardUIView, context: Context) {}
}

private struct TrackpadRepresentable: UIViewRepresentable {
    let session: ClientSession
    let modifiers: ModifierState
    let showsButtons: Bool
    let swipeEnabled: Bool
    let desktops: DesktopList?
    /// The desktops' room on the trackpad, in the trackpad view's coordinates; nil while the
    /// desktops are in the row.
    let desktopRoom: CGRect?

    func makeUIView(context: Context) -> TrackpadUIView {
        let view = TrackpadUIView(modifiers: modifiers)
        view.onPointer = { [session] in session.send($0) }
        view.onScroll = { [session] in session.send($0) }
        view.onKey = { [session] in session.send($0) }
        view.onDesktopRequest = { [session] in session.send($0) }
        view.showsButtons = showsButtons
        view.swipeEnabled = swipeEnabled
        view.desktops = desktops
        view.desktopRoom = desktopRoom
        return view
    }

    func updateUIView(_ view: TrackpadUIView, context: Context) {
        view.showsButtons = showsButtons
        view.swipeEnabled = swipeEnabled
        view.desktops = desktops
        view.desktopRoom = desktopRoom
    }
}
