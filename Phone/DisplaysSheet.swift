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
    /// The pictures the Mac last sent, by the choice each belongs under. All Displays is drawn
    /// from the other two.
    let pictures: [DisplayChoice: UIImage]
    /// A tap on a choice that can be picked: ask the Mac for it.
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

    /// The room a picture is drawn in while the Mac has sent none, and All Displays' own.
    private var roomColor: Color { Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255) }

    /// One choice: its picture with its name under it. The one the Mac reported has a blue
    /// outline. A choice that cannot be picked is drawn faint and ignores taps.
    private func tile(_ choice: DisplayChoice, picture size: CGSize) -> some View {
        let isCurrent = choice == current
        return Button {
            onPick(choice)
        } label: {
            VStack(spacing: DisplaysSheetLayout.nameGap) {
                Group {
                    if choice == .all {
                        bothPictures(in: size)
                    } else {
                        onePicture(pictures[choice], in: size, radius: 10, isOutlined: isCurrent)
                    }
                }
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
        // Last, so VoiceOver and the checks see a choice that cannot be picked as dimmed.
        .disabled(!choice.isAvailable)
        .opacity(choice.isAvailable ? 1 : DisplaysSheetLayout.offStrength)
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

    /// All Displays: the other two pictures side by side in a room of their own. It is
    /// outlined when the Mac reports All Displays, which no Mac does yet.
    private func bothPictures(in size: CGSize) -> some View {
        let room = CGRect(origin: .zero, size: size)
        let small = DisplaysSheetLayout.smallPictureRooms(in: room)
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return ZStack(alignment: .topLeading) {
            shape.fill(roomColor)
            ForEach([DisplayChoice.builtIn, .external], id: \.self) { choice in
                let place = choice == .builtIn ? small.builtIn : small.external
                smallPicture(pictures[choice])
                    .frame(width: place.width, height: place.height)
                    .offset(x: place.minX, y: place.minY)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .overlay(shape.strokeBorder(current == .all ? Color(uiColor: .systemBlue) : .clear,
                                    lineWidth: DisplaysSheetLayout.outlineWidth))
    }

    /// One of All Displays' two small pictures, or a lighter patch while the Mac has sent none.
    private func smallPicture(_ image: UIImage?) -> some View {
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        return Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(shape)
            } else {
                shape.fill(.white.opacity(0.12))
            }
        }
    }
}
