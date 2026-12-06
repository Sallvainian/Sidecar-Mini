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

/// The bottom half in laptop mode, layout A: a row of buttons, the keyboard (hold space for a
/// quick trackpad) and a small trackpad. The row's Keyboard button swaps the keys and the small
/// trackpad for one big trackpad with Click and Right-click, and back.
struct InputDeck: View {
    let session: ClientSession
    /// Whether the More panel is open; the More button opens it and shows blue while it is.
    @Binding var showsMore: Bool
    /// "trackpad" means the keys are hidden. Kept when the deck goes away and when the app restarts.
    @AppStorage("deckMode") private var mode = DeckMode.keyboard
    @StateObject private var modifiers = ModifierHolder()

    var body: some View {
        GeometryReader { geometry in
            let keysHidden = mode == .trackpad
            // One source for every size: the rectangles the tests compare with the design.
            let frames = DeckLayoutA.frames(deck: geometry.size, keyboardHidden: keysHidden)
            let row = frames.buttonRow.insetBy(dx: 0, dy: -DeckButtonRowView.touchMargin)
            ZStack(alignment: .topLeading) {
                DeckButtonRowRepresentable(session: session, modifiers: modifiers.state,
                                           onButtons: onButtons(keysHidden: keysHidden), act: act)
                    .frame(width: row.width, height: row.height)
                    .offset(x: row.minX, y: row.minY)
                if let keys = frames.keyboard {
                    // The view also takes the gap strips next to the keys; see `touchMargin`.
                    let margin = KeyboardUIView.touchMargin
                    let keyboard = CGRect(x: keys.minX, y: keys.minY - margin.top, width: keys.width,
                                          height: keys.height + margin.top + margin.bottom)
                    KeyboardRepresentable(session: session, modifiers: modifiers.state)
                        .frame(width: keyboard.width, height: keyboard.height)
                        .offset(x: keyboard.minX, y: keyboard.minY)
                }
                TrackpadRepresentable(session: session, modifiers: modifiers.state, showsButtons: keysHidden)
                    .frame(width: frames.trackpadArea.width, height: frames.trackpadArea.height)
                    .offset(x: frames.trackpadArea.minX, y: frames.trackpadArea.minY)
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .background(Color(white: 0.1))
        .environment(\.colorScheme, .dark)
    }

    private func onButtons(keysHidden: Bool) -> Set<DeckButton> {
        var on: Set<DeckButton> = []
        if keysHidden { on.insert(.keyboard) }
        if showsMore { on.insert(.more) }
        return on
    }

    /// A finger lifted from Keyboard, Emoji or More.
    private func act(_ button: DeckButton) {
        switch button {
        case .keyboard:
            mode = mode == .keyboard ? .trackpad : .keyboard
        case .emoji:
            // The Mac's emoji picker opens with control-command-space. Only that shortcut is
            // sent: a latched modifier is neither added nor used up.
            let shortcut: KeyModifiers = [.control, .command]
            session.send(KeyEvent(keyCode: MacKey.space, isDown: true, modifiers: shortcut))
            session.send(KeyEvent(keyCode: MacKey.space, isDown: false, modifiers: shortcut))
        case .more:
            showsMore.toggle()
        default:
            break
        }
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
    let act: (DeckButton) -> Void

    func makeUIView(context: Context) -> DeckButtonRowView {
        let view = DeckButtonRowView(modifiers: modifiers)
        view.onKey = { [session] in session.send($0) }
        return view
    }

    func updateUIView(_ view: DeckButtonRowView, context: Context) {
        view.onButtons = onButtons
        view.onAction = act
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

    func makeUIView(context: Context) -> TrackpadUIView {
        let view = TrackpadUIView(modifiers: modifiers)
        view.onPointer = { [session] in session.send($0) }
        view.onScroll = { [session] in session.send($0) }
        view.showsButtons = showsButtons
        return view
    }

    func updateUIView(_ view: TrackpadUIView, context: Context) {
        view.showsButtons = showsButtons
    }
}
