import SidecarKit
import SwiftUI

/// The panel the deck's More button raises over the deck: the layout picker, the switch for the
/// three-finger swipe and the way to today's controls ("Connection and screen"). The Mac picture
/// stays visible above it.
struct MorePanel: View {
    /// Done or a swipe down: close with no change.
    let onClose: () -> Void
    /// "Connection and screen": close, then open today's controls panel.
    let onConnection: () -> Void
    @AppStorage(DeckLayoutChoice.storageKey) private var savedLayout = DeckLayoutChoice.a.rawValue
    /// Off on a fresh install; kept when the app restarts.
    @AppStorage(PhoneModel.threeFingerSwipeKey) private var swipeEnabled = false

    /// The layout the deck draws: the saved one, or A for a value this build doesn't know or a
    /// layout it cannot show yet (C).
    private var current: DeckLayoutChoice { DeckLayoutChoice.shown(savedLayout) }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Layout").font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("Done", action: onClose)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(DeckLayoutChoice.allCases, id: \.self) { choice in
                    picture(choice).frame(maxWidth: .infinity)
                }
            }
            // The two rows sit 8 pt apart, so the panel still fits a deck that a 34-pt home bar
            // makes 18 pt shorter than the design's 459.5.
            VStack(spacing: 8) {
                Toggle(isOn: $swipeEnabled) {
                    Text("Three-finger swipe for Undo and Redo").font(.system(size: 16))
                }
                .accessibilityIdentifier("swipe-setting")
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(rowColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Button(action: onConnection) {
                    HStack {
                        Text("Connection and screen").font(.system(size: 16))
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(rowColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Connection and screen")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(red: 0x23 / 255, green: 0x23 / 255, blue: 0x25 / 255),
                    in: UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18, style: .continuous))
        .contentShape(Rectangle())
        // A swipe down closes the panel. Taps on its buttons still reach them.
        .gesture(DragGesture(minimumDistance: 24).onEnded { drag in
            if drag.translation.height > 40, drag.translation.height > abs(drag.translation.width) { onClose() }
        })
        .environment(\.colorScheme, .dark)
    }

    private var rowColor: Color { Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255) }

    /// One layout's picture with its name. The current one has a blue outline and a tick. A tap
    /// on A or B saves it, which switches the deck at once, and closes the panel; C is not built
    /// yet, so it is drawn faint and ignores taps.
    private func picture(_ choice: DeckLayoutChoice) -> some View {
        let isCurrent = choice == current
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return Button {
            savedLayout = choice.rawValue
            onClose()
        } label: {
            VStack(spacing: 6) {
                Image("layout-" + choice.rawValue)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 182, height: 259)
                    .clipShape(shape)
                    .overlay(shape.strokeBorder(isCurrent ? Color(uiColor: .systemBlue) : .clear, lineWidth: 3))
                    .overlay(alignment: .bottomTrailing) {
                        if isCurrent {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 22))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Color(uiColor: .systemBlue))
                                .padding(8)
                        }
                    }
                Text(choice.title).font(.system(size: 13, weight: isCurrent ? .semibold : .regular))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.title)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier(choice.identifier)
        // Last, so VoiceOver and the checks see a layout that is not built yet as dimmed.
        .disabled(!choice.isAvailable)
        .opacity(choice.isAvailable ? 1 : 0.35)
    }
}
