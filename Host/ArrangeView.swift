import SwiftUI

/// Drag the phone's display around the Mac's displays; it snaps to the nearest edge on release.
struct ArrangeView: View {
    @ObservedObject var arranger: DisplayArranger
    @State private var dragOffset: CGSize = .zero
    @State private var draggingID: CGDirectDisplayID?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Drag the phone's display to where it sits next to your Mac. Your pointer moves between displays across the edges that touch.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            GeometryReader { geometry in
                let layout = Layout(displays: arranger.displays, in: geometry.size)
                ZStack(alignment: .topLeading) {
                    ForEach(arranger.displays) { display in
                        let isMovable = display.id == arranger.movableID
                        let rect = layout.rect(for: display.frame)
                        let offset = draggingID == display.id ? dragOffset : .zero
                        DisplayTile(display: display, isMovable: isMovable)
                            .frame(width: rect.width, height: rect.height)
                            .offset(x: rect.minX + offset.width, y: rect.minY + offset.height)
                            .gesture(isMovable ? drag(display, layout: layout) : nil)
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            }
            .frame(minHeight: 260)
            .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))

            if arranger.movableID == nil {
                Text("Connect your phone to arrange its display.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(minWidth: 520, minHeight: 360)
        .onAppear { arranger.startWatching() }
        .onDisappear { arranger.stopWatching() }
    }

    private func drag(_ display: DisplayArranger.Display, layout: Layout) -> some Gesture {
        DragGesture()
            .onChanged { value in
                draggingID = display.id
                dragOffset = value.translation
            }
            .onEnded { value in
                let proposed = CGPoint(x: display.frame.minX + value.translation.width / layout.scale,
                                       y: display.frame.minY + value.translation.height / layout.scale)
                let target = arranger.snappedOrigin(for: display.id, proposed: proposed)
                arranger.move(display.id, to: target)
                draggingID = nil
                dragOffset = .zero
            }
    }

    /// Fits every display's global frame into the canvas with some margin.
    private struct Layout {
        let scale: CGFloat
        let origin: CGPoint
        let inset: CGPoint

        init(displays: [DisplayArranger.Display], in size: CGSize) {
            let union = displays.map(\.frame).reduce(CGRect.null) { $0.union($1) }
            guard !union.isNull, union.width > 0, union.height > 0 else {
                scale = 1; origin = .zero; inset = .zero
                return
            }
            // Leave room to drag the tile past the current outline.
            let padded = union.insetBy(dx: -union.width * 0.25, dy: -union.height * 0.25)
            scale = min(size.width / padded.width, size.height / padded.height)
            origin = padded.origin
            inset = CGPoint(x: (size.width - padded.width * scale) / 2, y: (size.height - padded.height * scale) / 2)
        }

        func rect(for frame: CGRect) -> CGRect {
            CGRect(x: inset.x + (frame.minX - origin.x) * scale, y: inset.y + (frame.minY - origin.y) * scale,
                   width: frame.width * scale, height: frame.height * scale)
        }
    }
}

private struct DisplayTile: View {
    let display: DisplayArranger.Display
    let isMovable: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(isMovable ? Color.accentColor.opacity(0.85) : Color.secondary.opacity(0.35))
            .overlay {
                VStack(spacing: 2) {
                    Image(systemName: isMovable ? "iphone" : "display")
                    Text(display.name).font(.caption).lineLimit(2).multilineTextAlignment(.center)
                    Text("\(Int(display.frame.width))×\(Int(display.frame.height))").font(.caption2).opacity(0.7)
                }
                .padding(4)
                .foregroundStyle(isMovable ? .white : .primary)
            }
            .overlay(alignment: .top) {
                if display.isMain {
                    // Menu bar marker, like System Settings shows on the main display.
                    Rectangle().fill(.white.opacity(0.8)).frame(height: 4).padding(.horizontal, 6).padding(.top, 4)
                }
            }
            .contentShape(Rectangle())
    }
}
