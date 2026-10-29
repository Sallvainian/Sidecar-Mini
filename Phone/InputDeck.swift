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

/// The bottom half in laptop mode: a keyboard (hold space for a quick trackpad) or a full trackpad.
/// The keyboard's "Trackpad" key and the trackpad's "Keyboard" button switch between them.
struct InputDeck: View {
    let session: ClientSession
    @AppStorage("deckMode") private var mode = DeckMode.keyboard
    @StateObject private var modifiers = ModifierHolder()

    var body: some View {
        Group {
            switch mode {
            case .keyboard:
                KeyboardRepresentable(session: session, modifiers: modifiers.state) { mode = .trackpad }
            case .trackpad:
                VStack(spacing: 0) {
                    HStack {
                        Button { mode = .keyboard } label: {
                            Label("Keyboard", systemImage: "keyboard")
                        }
                        .buttonStyle(.bordered)
                        Spacer()
                        Text("Tap to click · two fingers to scroll or right-click")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 6)
                    TrackpadRepresentable(session: session, modifiers: modifiers.state)
                }
            }
        }
        .background(Color(white: 0.1))
        .environment(\.colorScheme, .dark)
    }
}

/// Keeps one modifier state for the deck's lifetime, so a latched ⌘ carries across a mode switch.
@MainActor
private final class ModifierHolder: ObservableObject {
    let state = ModifierState()
}

private struct KeyboardRepresentable: UIViewRepresentable {
    let session: ClientSession
    let modifiers: ModifierState
    let showTrackpad: () -> Void

    func makeUIView(context: Context) -> KeyboardUIView {
        let view = KeyboardUIView(modifiers: modifiers)
        view.onKey = { [session] in session.send($0) }
        view.onPointer = { [session] in session.send($0) }
        return view
    }

    func updateUIView(_ view: KeyboardUIView, context: Context) {
        view.onShowTrackpad = showTrackpad
    }
}

private struct TrackpadRepresentable: UIViewRepresentable {
    let session: ClientSession
    let modifiers: ModifierState

    func makeUIView(context: Context) -> TrackpadUIView {
        let view = TrackpadUIView(modifiers: modifiers)
        view.onPointer = { [session] in session.send($0) }
        view.onScroll = { [session] in session.send($0) }
        return view
    }

    func updateUIView(_ view: TrackpadUIView, context: Context) {}
}
