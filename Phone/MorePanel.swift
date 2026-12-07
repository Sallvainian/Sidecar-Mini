import SidecarKit
import SwiftUI
import UIKit

/// The More panel: a fixed header with "More" and Done, then the ten item tiles.
///
/// It has two forms (`MorePanelLayout`). Over the deck, raised by the deck's More button, the
/// tiles are followed by "Layout" with the layout picker, the switch for the three-finger
/// swipe and the way to today's controls ("Connection and screen"); all of that scrolls under
/// the header, and the panel opens at its top. While the deck does not show, the round "…"
/// button on the Mac's picture raises it floating over the picture, with the tiles and
/// "Connection and screen" only. The Mac picture stays visible above or around it.
///
/// A swipe down closes it when it starts on the header, or anywhere while the content is at
/// its top; lower down in the scrolled content a swipe scrolls.
struct MorePanel: View {
    enum Form {
        /// Over the deck, in the deck's frame, with the top corners rounded.
        case deck
        /// Floating over the picture, with every corner rounded.
        case floating
    }

    let form: Form
    /// Whether the Mac's picture is showing. While it is not, the header says so and every
    /// tile is "off" (`MoreItem.isOff`).
    let connected: Bool
    /// A finger lifted on a tile that is not "off".
    let onItem: (MoreItem) -> Void
    /// Done or a swipe down: close with no change.
    let onClose: () -> Void
    /// "Connection and screen": close, then open today's controls panel.
    let onConnection: () -> Void
    @AppStorage(DeckLayoutChoice.storageKey) private var savedLayout = DeckLayoutChoice.a.rawValue
    /// Off on a fresh install; kept when the app restarts.
    @AppStorage(PhoneModel.threeFingerSwipeKey) private var swipeEnabled = false

    private typealias Layout = MorePanelLayout

    /// The layout the deck draws: the saved one, or A for a value this build doesn't know.
    private var current: DeckLayoutChoice { DeckLayoutChoice.shown(savedLayout) }

    private static let panelColor = Color(red: 0x23 / 255, green: 0x23 / 255, blue: 0x25 / 255)
    private static let rowColor = Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255)
    private static let warning = Color(red: 0xFF / 255, green: 0x9F / 255, blue: 0x0A / 255)

    private var shape: UnevenRoundedRectangle {
        let bottom: CGFloat = form == .floating ? 18 : 0
        return UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: bottom,
                                      bottomTrailingRadius: bottom, topTrailingRadius: 18, style: .continuous)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            VStack(spacing: 0) {
                header
                switch form {
                case .deck:
                    ScrollView(.vertical) {
                        VStack(spacing: 0) {
                            grid(width: width)
                            deckRows
                        }
                        .frame(width: width, alignment: .top)
                        // Tells the pull from the top, which closes, from a scroll.
                        .background(PullFromTopWatcher(onPull: onClose))
                    }
                    .scrollIndicators(.hidden)
                case .floating:
                    VStack(spacing: 0) {
                        grid(width: width)
                        connectionRow
                            .padding(.horizontal, Layout.sideInset)
                            .padding(.top, Layout.gapUnderGrid)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                    .contentShape(Rectangle())
                    .gesture(closeSwipe)
                }
            }
            .frame(width: width, height: geometry.size.height, alignment: .top)
        }
        .foregroundStyle(.white)
        .background {
            // The panel takes every touch that lands on none of its controls, so nothing
            // reaches the deck's keys or the Mac picture under it.
            Self.panelColor
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
        }
        .clipShape(shape)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(MoreMenu.Identifier.panel)
        // The panel's element reports the panel's own rectangle, as the launcher sheet's does.
        .contentShape(.accessibility, Rectangle())
    }

    /// A swipe down of 40 pt or more closes the panel. Taps on its buttons still reach them.
    private var closeSwipe: some Gesture {
        DragGesture(minimumDistance: 24).onEnded { drag in
            if drag.translation.height >= Layout.closePull, drag.translation.height > abs(drag.translation.width) { onClose() }
        }
    }

    // MARK: - Header

    /// "More", with the line that says the phone is not connected under it, and Done. It
    /// stays where it is while the rest scrolls, and a swipe down that starts on it closes
    /// the panel.
    private var header: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(MoreMenu.title)
                    .font(.system(size: 17, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if !connected {
                    Text(MoreMenu.offlineLine)
                        .font(.system(size: 12))
                        .foregroundStyle(Self.warning)
                        .lineLimit(1)
                        .accessibilityIdentifier(MoreMenu.Identifier.offline)
                }
            }
            Spacer(minLength: 8)
            Button(action: onClose) {
                Text(MoreMenu.doneTitle)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(MoreMenu.Identifier.done)
        }
        .padding(.horizontal, Layout.sideInset)
        .frame(height: Layout.headerHeight)
        .contentShape(Rectangle())
        .gesture(closeSwipe)
    }

    // MARK: - Tiles

    /// The ten tiles, each at the place `MorePanelLayout.tileFrame` gives it: five to a row,
    /// or four in a narrow panel.
    private func grid(width: CGFloat) -> some View {
        let size = Layout.tileSize(panelWidth: width)
        let lines = Layout.tileNameLines(panelWidth: width)
        return ZStack(alignment: .topLeading) {
            ForEach(MoreItem.allCases, id: \.self) { item in
                let frame = Layout.tileFrame(item, panelWidth: width)
                tile(item, size: size, lines: lines)
                    .offset(x: frame.minX, y: frame.minY)
            }
        }
        .frame(width: width, height: Layout.gridHeight(panelWidth: width), alignment: .topLeading)
    }

    /// One item's tile: its icon over its name. It acts when the finger lifts on it; a finger
    /// that slides off first does nothing. An "off" tile is dimmed, reports as not enabled
    /// and takes no touch.
    private func tile(_ item: MoreItem, size: CGSize, lines: Int) -> some View {
        let isOff = item.isOff(connected: connected)
        return Button { onItem(item) } label: {
            VStack(spacing: 4) {
                Image(systemName: item.symbolName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .accessibilityHidden(true)
                Text(item.title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(lines)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 4)
            }
            .frame(width: size.width, height: size.height)
        }
        .buttonStyle(MoreTileStyle())
        .accessibilityLabel(item.title)
        .accessibilityIdentifier(item.identifier)
        .disabled(isOff)
        .opacity(isOff ? 0.35 : 1)
    }

    // MARK: - The deck's rows

    /// What follows the tiles over the deck: "Layout" with the three pictures, the switch for
    /// the three-finger swipe and "Connection and screen", the last row.
    private var deckRows: some View {
        VStack(spacing: 0) {
            Text(MoreMenu.layoutTitle)
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: Layout.layoutTitleHeight, alignment: .top)
                .padding(.top, Layout.gapUnderGrid)
            HStack(alignment: .top, spacing: 0) {
                ForEach(DeckLayoutChoice.allCases, id: \.self) { choice in
                    picture(choice).frame(maxWidth: .infinity)
                }
            }
            .frame(height: Layout.picturesHeight, alignment: .top)
            Toggle(isOn: $swipeEnabled) {
                Text("Three-finger swipe for Undo and Redo").font(.system(size: 16)).lineLimit(1)
            }
            .accessibilityIdentifier("swipe-setting")
            .padding(.horizontal, 14)
            .frame(height: Layout.switchHeight)
            .background(Self.rowColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.top, Layout.gapUnderPictures)
            connectionRow
                .padding(.top, Layout.gapUnderSwitch)
        }
        .padding(.horizontal, Layout.sideInset)
        .padding(.bottom, Layout.bottomSpace)
    }

    private var connectionRow: some View {
        Button(action: onConnection) {
            HStack {
                Text(MoreMenu.connectionTitle).font(.system(size: 16))
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(height: Layout.connectionHeight)
            .background(Self.rowColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(MoreMenu.connectionTitle)
        .accessibilityIdentifier(MoreMenu.Identifier.connection)
    }

    /// One layout's picture with its name. The current one has a blue outline and a tick. A tap
    /// on A, B or C saves it, which switches the deck at once, and closes the panel.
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
        // Last, so VoiceOver and the checks would see a layout that is not built as dimmed. All
        // three are built, so today this dims none.
        .disabled(!choice.isAvailable)
        .opacity(choice.isAvailable ? 1 : 0.35)
    }
}

/// How a tile is drawn: a rounded rectangle in the panel's row colour, lighter while a finger
/// is on it, with a light vibration as the finger lands. An "off" tile is a disabled button,
/// which is never pressed, so it does neither.
private struct MoreTileStyle: ButtonStyle {
    private static let fill = Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255)
    private static let pressed = Color(red: 0x94 / 255, green: 0x94 / 255, blue: 0x94 / 255)

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .background(configuration.isPressed ? Self.pressed : Self.fill, in: shape)
            .contentShape(shape)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
    }
}

/// Tells a pull down from the top of the deck panel's content, which closes the panel, from a
/// scroll. It sits in the scrolling content and listens to the pan of the scroll view around
/// it: a drag that began with the content at its top and ended `MorePanelLayout.closePull` or
/// more further down is a pull. Where the content is when the finger lifts does not count: a
/// hard fling back up overshoots the top, and that must not close the panel.
private struct PullFromTopWatcher: UIViewRepresentable {
    let onPull: () -> Void

    func makeUIView(context: Context) -> WatcherView {
        let view = WatcherView()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.onPull = onPull
        return view
    }

    func updateUIView(_ view: WatcherView, context: Context) {
        view.onPull = onPull
    }

    final class WatcherView: UIView {
        var onPull: (() -> Void)?
        private weak var scrollView: UIScrollView?
        /// Whether the drag in progress began with the content at its top.
        private var beganAtTop = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, scrollView == nil else { return }
            var ancestor = superview
            while let view = ancestor, !(view is UIScrollView) { ancestor = view.superview }
            guard let found = ancestor as? UIScrollView else { return }
            scrollView = found
            found.panGestureRecognizer.addTarget(self, action: #selector(panned(_:)))
        }

        @objc private func panned(_ pan: UIPanGestureRecognizer) {
            guard let scrollView else { return }
            switch pan.state {
            case .began:
                // At the top, or already pulled past it by this drag's first points.
                beganAtTop = scrollView.contentOffset.y <= -scrollView.adjustedContentInset.top + 0.5
            case .ended:
                let move = pan.translation(in: scrollView)
                if beganAtTop, move.y >= MorePanelLayout.closePull, move.y > abs(move.x) { onPull?() }
                beganAtTop = false
            case .cancelled, .failed:
                beganAtTop = false
            default:
                break
            }
        }
    }
}
