import SidecarKit
import SwiftUI
import UIKit

/// The sheet the deck's Displays button raises over the deck: All Displays, Built-in Display
/// and External Display side by side, each a picture with its name under it. The Mac picture
/// stays visible above it, and touches on that picture go to the Mac as always.
///
/// The sheet decides nothing. A tap on a choice only asks the Mac for it; the blue outline is
/// on the choice the Mac last reported and moves when the Mac reports another. Until the Mac
/// has reported one, no choice is outlined. The sheet stays open after a tap: Done or a swipe
/// down closes it.
struct DisplaysSheet: View {
    /// The choice the Mac last reported; nil until it has.
    let current: DisplayChoice?
    /// The pictures the Mac last sent, by the choice each belongs under. All Displays' picture
    /// is the Mac's too: every Mac screen together, as macOS arranges them.
    let pictures: [DisplayChoice: UIImage]
    /// A tap on a choice: ask the Mac for it.
    let onPick: (DisplayChoice) -> Void
    /// Done or a swipe down: close with no change.
    let onClose: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let picture = DisplaysSheetLayout.pictureSize(sheetWidth: geometry.size.width)
            VStack(spacing: 18) {
                ZStack {
                    Text("Displays").font(.system(size: 17, weight: .semibold))
                    HStack {
                        Spacer()
                        Button("Done", action: onClose)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color(uiColor: .systemBlue))
                    }
                }
                HStack(alignment: .top, spacing: 0) {
                    ForEach(DisplayChoice.sheetOrder, id: \.self) { choice in
                        tile(choice, picture: picture).frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, DisplaysSheetLayout.sideInset)
            .padding(.top, 14)
            .foregroundStyle(.white)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            .background(Color(red: 0x23 / 255, green: 0x23 / 255, blue: 0x25 / 255),
                        in: UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18, style: .continuous))
            .contentShape(Rectangle())
            // A swipe down closes the sheet. Taps on its choices and on Done still reach them.
            .gesture(DragGesture(minimumDistance: 24).onEnded { drag in
                if drag.translation.height > 40, drag.translation.height > abs(drag.translation.width) { onClose() }
            })
        }
        .environment(\.colorScheme, .dark)
    }

    /// The room a picture is drawn in while the Mac has sent none.
    private var roomColor: Color { Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255) }

    /// One choice: its picture with its name under it. The one the Mac reported has a blue
    /// outline. All three are drawn alike and can be tapped.
    private func tile(_ choice: DisplayChoice, picture size: CGSize) -> some View {
        let isCurrent = choice == current
        return Button {
            onPick(choice)
        } label: {
            VStack(spacing: DisplaysSheetLayout.nameGap) {
                onePicture(pictures[choice], in: size, radius: 10, isOutlined: isCurrent)
                    .frame(width: size.width, height: size.height)
                Text(choice.title)
                    .font(.system(size: 14, weight: isCurrent ? .semibold : .regular))
                    .foregroundStyle(.white.opacity(isCurrent ? 1 : 0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.title)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier(choice.identifier)
    }

    /// A display's picture in its own shape, as large as fits the room, or the empty room
    /// while the Mac has sent none. The outline lies inside the picture's edge.
    private func onePicture(_ image: UIImage?, in size: CGSize, radius: CGFloat, isOutlined: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let outline = shape.strokeBorder(isOutlined ? Color(uiColor: .systemBlue) : .clear,
                                         lineWidth: DisplaysSheetLayout.outlineWidth)
        return Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(shape)
                    .overlay(outline)
            } else {
                shape.fill(roomColor).overlay(outline)
            }
        }
        .frame(maxWidth: size.width, maxHeight: size.height)
    }
}
