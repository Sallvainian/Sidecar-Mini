import SidecarKit
import SwiftUI
import UIKit

/// The look the bubble and the permission message share: the "Couldn't open" note's colours
/// (`LauncherNoteView`; DESIGN.md's pop-out fill and edge) and its white 15-pt text, in a
/// rounded box that is the note's capsule while the text is one line and grows for a second.
private struct DictationBox: ViewModifier {
    private static let fill = Color(red: 0x2A / 255, green: 0x2A / 255, blue: 0x2E / 255)
    private static let edge = Color(red: 0x5A / 255, green: 0x5A / 255, blue: 0x60 / 255)
    private static let corner = LauncherSheetLayout.noteHeight / 2

    func body(content: Content) -> some View {
        content
            .font(.system(size: 15))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: LauncherSheetLayout.noteHeight)
            .background(Self.fill, in: RoundedRectangle(cornerRadius: Self.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Self.corner, style: .continuous).strokeBorder(Self.edge, lineWidth: 1))
    }
}

/// The words heard in this listening session, over the bottom of the Mac picture while the
/// phone listens: "Listening…" until there are any. At most two lines, cut at the start so the
/// newest words show (`Dictation.bubbleText`). It takes no touches: a touch on it goes to the
/// picture under it.
struct DictationBubble: View {
    let words: String

    var body: some View {
        let text = Dictation.bubbleText(words: words)
        Text(text)
            .lineLimit(2)
            .truncationMode(.head)
            .modifier(DictationBox())
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
            .accessibilityIdentifier(Dictation.Identifier.bubble)
    }
}

/// The message that the microphone or speech recognition is off, with the Settings step, in
/// the bubble's place and look. A tap on it hides it, and so does the next tap on Microphone.
/// VoiceOver reads it out when it shows (`DictationModel`).
struct DictationMessageView: View {
    let message: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(message)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)
                .modifier(DictationBox())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(message)
        .accessibilityIdentifier(Dictation.Identifier.message)
    }
}

#if targetEnvironment(simulator)
/// An invisible view whose value the simulator check reads: the language of the last listening
/// session and where it was recognised (`DictationModel.languageReading`), empty before the
/// first. Never compiled for a real phone, and only on screen when the check launched the app
/// with a dictation script (`DictationModel.showsReading`).
struct DictationReadingView: UIViewRepresentable {
    let reading: String

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = Dictation.Identifier.reading
        view.accessibilityValue = reading
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        view.accessibilityValue = reading
    }
}
#endif
