import SidecarKit
import SwiftUI

/// The status bubble: one line in a capsule over the bottom of the Mac picture that says what
/// a Copy or a Paste did, with a spinner while the Mac has not answered, a green tick for what
/// worked and a red cross for what did not. A tap on it hides it. Its label, which VoiceOver
/// reads and the simulator check compares, is the message. Which message shows and for how
/// long is `MoreMenuModel`'s, by `MoreStatusBubble`'s rule.
struct StatusBubble: View {
    let status: MoreStatus
    let onTap: () -> Void

    private static let fill = Color(red: 0x2A / 255, green: 0x2A / 255, blue: 0x2E / 255)
    private static let edge = Color(red: 0x5A / 255, green: 0x5A / 255, blue: 0x60 / 255)
    private static let success = Color(red: 0x30 / 255, green: 0xD1 / 255, blue: 0x58 / 255)
    private static let failure = Color(red: 0xFF / 255, green: 0x45 / 255, blue: 0x3A / 255)

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                icon
                    .frame(width: MoreStatusLayout.iconSize, height: MoreStatusLayout.iconSize)
                    .accessibilityHidden(true)
                Text(status.text)
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(.horizontal, 16)
            .frame(height: MoreStatusLayout.height)
            .background(Self.fill, in: Capsule())
            .overlay(Capsule().strokeBorder(Self.edge, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .environment(\.colorScheme, .dark)
        .accessibilityLabel(status.text)
        .accessibilityIdentifier(MoreMenu.Identifier.status)
    }

    @ViewBuilder private var icon: some View {
        switch status.kind {
        case .working:
            ProgressView()
                .controlSize(.small)
                .tint(.white)
        case .done:
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Self.success)
        case .failed:
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Self.failure)
        }
    }
}
