import SidecarKit
import SwiftUI
import UIKit

/// The Type box: a card with Cancel, "Type for the Mac" and Done over a text field that the
/// iPhone's own keyboard types into, with its autocorrect and emoji. Nothing goes to the Mac
/// while the user types. Done sends the whole text in one message; Cancel, or a swipe down on
/// the card, closes it and keeps the text for the next time. Done is "off" while the field is
/// empty, while the phone is not connected and while the text is over 1 MB, and a line under
/// the field says which of the last two it is (`TypeBoxRule`).
///
/// `MoreOverlay` puts the card on top of the iPhone keyboard, 16 pt from the screen's sides.
struct TypeBox: View {
    @Binding var text: String
    /// Whether the Mac's picture is showing.
    let connected: Bool
    let onDone: () -> Void
    let onCancel: () -> Void
    /// The field's height: two lines of text at first, up to five as the text grows.
    @State private var fieldHeight = TypeField.height(lines: TypeBoxLayout.fewestLines)

    private static let fill = Color(red: 0x2A / 255, green: 0x2A / 255, blue: 0x2E / 255)
    private static let edge = Color(red: 0x5A / 255, green: 0x5A / 255, blue: 0x60 / 255)
    private static let line = Color(red: 0x3A / 255, green: 0x3A / 255, blue: 0x3C / 255)
    private static let warning = Color(red: 0xFF / 255, green: 0x9F / 255, blue: 0x0A / 255)

    var body: some View {
        let state = TypeBoxRule.state(text: text, connected: connected)
        let shape = RoundedRectangle(cornerRadius: TypeBoxLayout.cornerRadius, style: .continuous)
        VStack(spacing: 0) {
            header(doneIsOn: state.doneIsOn)
            Self.line.frame(height: 1).accessibilityHidden(true)
            TypeField(text: $text, height: $fieldHeight)
                .frame(height: fieldHeight)
            if let reason = state.reason {
                Text(reason)
                    .font(.system(size: 13))
                    .foregroundStyle(Self.warning)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
            }
        }
        .foregroundStyle(.white)
        .background {
            // The card takes every touch that lands on none of its controls.
            Self.fill
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Self.edge, lineWidth: 1).allowsHitTesting(false))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(MoreMenu.Identifier.typeBox)
    }

    /// Cancel, the title and Done, 44 pt high. A swipe down that starts here closes the box
    /// as Cancel does; one that starts on the field scrolls the field or moves its cursor.
    private func header(doneIsOn: Bool) -> some View {
        ZStack {
            Text(MoreMenu.typeTitle)
                .font(.system(size: 16, weight: .semibold))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 0) {
                button(MoreMenu.typeCancelTitle, weight: .regular, action: onCancel)
                    .accessibilityIdentifier(MoreMenu.Identifier.typeCancel)
                Spacer(minLength: 0)
                button(MoreMenu.typeDoneTitle, weight: .semibold, action: onDone)
                    .disabled(!doneIsOn)
                    .opacity(doneIsOn ? 1 : 0.35)
                    .accessibilityIdentifier(MoreMenu.Identifier.typeDone)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: TypeBoxLayout.headerHeight)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 24).onEnded { drag in
            if drag.translation.height >= TypeBoxLayout.closePull, drag.translation.height > abs(drag.translation.width) {
                onCancel()
            }
        })
    }

    private func button(_ title: String, weight: Font.Weight, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: weight))
                .foregroundStyle(Color(uiColor: .systemBlue))
                .frame(height: TypeBoxLayout.headerHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The Type box's text field: a UIKit text view, so that `type-field` is the field itself,
/// which takes the keyboard as soon as it is on screen. Return starts a new line. It reports
/// the height its text needs, between two lines and five; with more text it scrolls.
private struct TypeField: UIViewRepresentable {
    @Binding var text: String
    @Binding var height: CGFloat

    private static let font = UIFont.systemFont(ofSize: TypeBoxLayout.textSize)
    /// The room over and under the text.
    private static let inset: CGFloat = 10

    /// The field's height for `lines` lines of text.
    static func height(lines: Int) -> CGFloat {
        TypeBoxLayout.fieldHeight(lines: lines, lineHeight: font.lineHeight, padding: 2 * inset).rounded(.up)
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> Field {
        let field = Field()
        field.font = Self.font
        field.textColor = .white
        field.tintColor = .systemBlue
        field.backgroundColor = .clear
        field.keyboardAppearance = .dark
        // 14 pt from the card's sides, with the 5 pt the text view keeps by itself.
        field.textContainerInset = UIEdgeInsets(top: Self.inset, left: 9, bottom: Self.inset, right: 9)
        field.alwaysBounceVertical = false
        field.text = text
        field.delegate = context.coordinator
        field.accessibilityIdentifier = MoreMenu.Identifier.typeField
        field.accessibilityLabel = MoreMenu.typeTitle
        field.onLayout = { [weak coordinator = context.coordinator] field in coordinator?.measure(field) }
        return field
    }

    func updateUIView(_ field: Field, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
    }

    static func dismantleUIView(_ field: Field, coordinator: Coordinator) {
        field.delegate = nil
        field.onLayout = nil
        field.resignFirstResponder()
    }

    /// The text view. It asks for the keyboard when it reaches the screen, and tells when its
    /// width or its text has been laid out, so its height can follow.
    final class Field: UITextView {
        var onLayout: ((Field) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { becomeFirstResponder() }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            onLayout?(self)
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TypeField

        init(_ parent: TypeField) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            if parent.text != textView.text { parent.text = textView.text }
            if let field = textView as? Field { measure(field) }
        }

        /// Sets the height the text needs at the field's width: as many lines as it takes,
        /// no fewer than two and no more than five.
        func measure(_ field: Field) {
            guard field.bounds.width > 0 else { return }
            let needed = field.sizeThatFits(CGSize(width: field.bounds.width, height: .greatestFiniteMagnitude)).height
            let lines = Int(((needed - 2 * TypeField.inset) / TypeField.font.lineHeight).rounded())
            let height = TypeField.height(lines: lines)
            guard abs(height - parent.height) > 0.5 else { return }
            // Not during layout: SwiftUI's state changes on the next turn.
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, abs(height - self.parent.height) > 0.5 else { return }
                    self.parent.height = height
                }
            }
        }
    }
}
