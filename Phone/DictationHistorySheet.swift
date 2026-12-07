import SidecarKit
import SwiftUI

/// The sheet a long press on the deck's Microphone button raises over the deck: the dictation
/// history, newest first, each entry its text with the date it was dictated under it. The Mac
/// picture stays visible above it, and touches on that picture go to the Mac as always, so a
/// text field can be clicked there before an entry is sent.
///
/// A tap on an entry sends its text to the Mac again and closes the sheet; the history stays
/// as it is. A swipe to the left on an entry deletes it. Clear All asks first and then empties
/// the list; it is "off" while the list is empty. Done, or a swipe down that starts on the
/// header, closes the sheet with no change.
///
/// The sheet decides nothing: what the history holds is `DictationHistory`'s (SidecarKit), and
/// `PhoneModel` keeps and saves it.
struct DictationHistorySheet: View {
    let history: DictationHistory
    /// A tap on an entry: send its text to the Mac and close.
    let onResend: (DictationHistory.Entry) -> Void
    /// A swipe on an entry: delete it.
    let onDelete: (DictationHistory.Entry) -> Void
    /// Clear All, confirmed: delete every entry.
    let onClear: () -> Void
    /// Done or a swipe down: close with no change.
    let onClose: () -> Void
    /// The question Clear All raises is showing.
    @State private var asksToClear = false

    /// DESIGN.md's panel and panel-row colours, as the Displays sheet and the More panel use.
    private static let panelColor = Color(red: 0x23 / 255, green: 0x23 / 255, blue: 0x25 / 255)
    private static let rowColor = Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255)
    private static let blue = Color(uiColor: .systemBlue)

    var body: some View {
        VStack(spacing: 0) {
            header
            if history.entries.isEmpty {
                Text(DictationHistory.emptyLine)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.6))
                    .accessibilityIdentifier(DictationHistory.Identifier.empty)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                list
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background {
            // The panel takes every touch that lands on none of its controls, so nothing
            // reaches the deck's keys under it.
            Self.panelColor
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
        }
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18, style: .continuous))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(DictationHistory.Identifier.sheet)
        // An alert, not a confirmation dialog: on the wide inner screen a dialog becomes a
        // popover, and an alert is the same everywhere. Cancel calls nothing.
        .alert(DictationHistory.clearQuestion, isPresented: $asksToClear) {
            Button(DictationHistory.clearTitle, role: .destructive, action: onClear)
            Button(DictationHistory.cancelTitle, role: .cancel) {}
        }
    }

    /// Clear All, the title and Done. A swipe down that starts here closes the sheet; one
    /// that starts on the list scrolls the list, and a sideways one there is the entry's.
    private var header: some View {
        ZStack {
            Text(DictationHistory.title)
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            HStack {
                headerButton(DictationHistory.clearTitle, weight: .regular) { asksToClear = true }
                    .disabled(history.entries.isEmpty)
                    .opacity(history.entries.isEmpty ? 0.35 : 1)
                    .accessibilityIdentifier(DictationHistory.Identifier.clear)
                Spacer(minLength: 0)
                headerButton(DictationHistory.doneTitle, weight: .semibold, action: onClose)
                    .accessibilityIdentifier(DictationHistory.Identifier.done)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 24).onEnded { drag in
            if drag.translation.height > 40, drag.translation.height > abs(drag.translation.width) { onClose() }
        })
    }

    /// Blue words that take touches 44 pt high.
    private func headerButton(_ title: String, weight: Font.Weight, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: weight))
                .foregroundStyle(Self.blue)
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The entries, newest first. The list is the system's, so a swipe to the left on an
    /// entry uncovers Delete, and a swipe all the way deletes at once.
    private var list: some View {
        List {
            ForEach(Array(history.entries.enumerated()), id: \.element.text) { place, entry in
                row(entry, place: place)
                    .listRowBackground(Self.rowColor)
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    .listRowSeparatorTint(.white.opacity(0.14))
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(DictationHistory.deleteTitle, role: .destructive) { onDelete(entry) }
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    /// One entry: its text, at most two lines, with its date under it. VoiceOver and the
    /// simulator check read the text as its label, whole, and the date as its value.
    private func row(_ entry: DictationHistory.Entry, place: Int) -> some View {
        let date = entry.date.formatted(date: .abbreviated, time: .shortened)
        return Button {
            onResend(entry)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.text)
                    .font(.system(size: 16))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(date)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.text)
        .accessibilityValue(date)
        .accessibilityIdentifier(DictationHistory.Identifier.entry(place))
    }
}
