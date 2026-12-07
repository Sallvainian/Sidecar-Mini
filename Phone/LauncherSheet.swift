import SidecarKit
import SwiftUI
import UIKit

/// The launcher sheet, raised over the deck by the deck's Apps button: the Mac's apps in two
/// sections, My Apps above All Apps, with a search field over them. A tap on an app asks the
/// Mac to open it and closes the sheet.
///
/// Edit starts Edit mode, in which the user changes My Apps: a minus badge on an app in My
/// Apps takes it out, a plus badge on an app in All Apps adds it at the end, a grey tick marks
/// an app that is there already, and an app in My Apps is dragged to another place. A tap on
/// an app opens nothing in Edit mode. Done, or Edit again, ends it and the sheet stays open.
/// Edit mode lives in the sheet's own state, like the search text, so every way of closing
/// the sheet ends it. Each change goes to the phone's model at once, which saves it.
///
/// The sheet decides nothing itself. Which apps each section shows and in what order, what the
/// search keeps, each badge, every identifier, all the wording, whether a tap on an app opens
/// it and when My Apps' apps slide are `AppLauncher`'s, the list My Apps is kept in and its
/// edits are `MyApps`', and every size, which place of My Apps is under a finger and what a
/// touch on My Apps does in Edit mode (`myAppsTouch`: a tap on a minus, or the app picked up)
/// are `LauncherSheetLayout`'s (all in `SidecarKit`, tested there). What the list area shows
/// while the Mac has not answered comes in as `area`, decided by `AppLauncher.listArea`.
struct LauncherSheet: View {
    /// The Mac's name for the title and the messages; nil when the phone knows none.
    let macName: String?
    /// What the part under the search field shows.
    let area: AppLauncher.ListArea
    /// The apps the Mac sent for this opening, in the Mac's order.
    let apps: [MacApp]
    /// The icons that have arrived this session, by the app's id.
    let icons: [String: UIImage]
    /// My Apps as the phone keeps it: one list for every Mac.
    let myApps: MyApps
    /// Whether the search field has the keyboard. The screen raises the sheet while it has.
    @Binding var isSearching: Bool
    let onOpen: (MacApp) -> Void
    let onTryAgain: () -> Void
    let onClose: () -> Void
    /// A minus badge was tapped: the app leaves My Apps.
    let onRemove: (MacApp) -> Void
    /// A plus badge was tapped: the app joins the end of My Apps.
    let onAdd: (MacApp) -> Void
    /// A dragged app was let go over a place of My Apps, counted from 0.
    let onMove: (MacApp, Int) -> Void

    /// The text in the search field. It lives as long as the sheet is open: the next opening
    /// starts with an empty field.
    @State private var search = ""
    /// Whether the sheet is in Edit mode. Like the search text it lives as long as the sheet
    /// is open: the next opening starts outside Edit mode.
    @State private var isEditing = false
    /// The app of My Apps a finger holds, from the moment it is picked up until the finger
    /// lifts; nil while none is held.
    @State private var held: Held?
    /// Where the iPhone keyboard's top edge is on the screen; nil while there is no keyboard.
    @State private var keyboardTop: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private typealias Layout = LauncherSheetLayout

    /// An app of My Apps while a finger drags it to another place.
    private struct Held: Equatable {
        /// Which cell it is (`AppLauncher.Cell.id`).
        var cellID: String
        var app: MacApp
        /// The cell's place when it was picked up, counted like `LauncherSheetLayout.cellFrame`.
        var frame: CGRect
        /// Where the finger was when the touch began, and where it is now, counted the same way.
        var start: CGPoint
        var location: CGPoint
    }

    /// How Edit mode's changes are shown: over 0.2 s, and at once with Reduce Motion.
    private var change: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
    }

    private static let panelColor = Color(red: 0x23 / 255, green: 0x23 / 255, blue: 0x25 / 255)
    static let rowColor = Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255)
    /// iOS's secondary label colour in the dark: the hint under a message.
    private static let secondaryText = Color(red: 235 / 255, green: 235 / 255, blue: 245 / 255).opacity(0.6)

    /// Takes the keyboard from the search field, if it has it. The screen calls this when the
    /// sheet closes, whatever closed it.
    static func endSearch() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            VStack(spacing: 0) {
                header(width: width)
                listArea(width: width, keyboardCovers: keyboardCovers(geometry.frame(in: .global)))
            }
            .frame(width: width, height: geometry.size.height, alignment: .top)
        }
        .foregroundStyle(.white)
        .background {
            // The panel takes every touch that lands on none of its controls, so nothing
            // reaches the deck's keys under it or, while it is raised, the Mac picture.
            Self.panelColor
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
        }
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18, style: .continuous))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AppLauncher.Identifier.sheet)
        // The sheet's element reports the panel's own rectangle. Without this it reported one
        // that ran on to the screen's bottom edge, 34 pt below the drawn panel on the iPhone
        // Duo simulator. Touches are not changed by this.
        .contentShape(.accessibility, Rectangle())
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            keyboardTop = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue.minY
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardTop = nil
        }
        .onChange(of: area) { _, area in
            // Edit mode needs the list: with the list gone it is over.
            if !area.editIsOn { isEditing = false }
            // VoiceOver reads the no-answer message out when it appears.
            guard area == .noAnswer else { return }
            UIAccessibility.post(notification: .announcement,
                                 argument: "\(AppLauncher.noAnswer(macName: macName)) \(AppLauncher.noAnswerHint)")
        }
        // An app is held only while it can be dragged: text in the search field, the end of
        // Edit mode and another list from the Mac each put it back where it was.
        .onChange(of: search) { held = nil }
        .onChange(of: isEditing) { held = nil }
        .onChange(of: apps) { held = nil }
    }

    /// A swipe down closes the sheet when it starts on the header, the grabber included, or on
    /// one of the messages. One that starts on the list scrolls the list, and one on a button
    /// or the search field is theirs.
    private var closeSwipe: some Gesture {
        DragGesture(minimumDistance: 24).onEnded { drag in
            if drag.translation.height > 40, drag.translation.height > abs(drag.translation.width) { onClose() }
        }
    }

    /// How much of the sheet's bottom the iPhone keyboard covers, so the list can be scrolled
    /// clear of it.
    private func keyboardCovers(_ sheet: CGRect) -> CGFloat {
        guard isSearching, let keyboardTop else { return 0 }
        return min(max(0, sheet.maxY - keyboardTop), max(0, sheet.height - Layout.listTop))
    }

    // MARK: - Header

    /// The grabber, Edit, the title, Done and the search field: the sheet's top 112 pt.
    private func header(width: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Capsule()
                .fill(.white.opacity(0.3))
                .frame(width: Layout.grabberSize.width, height: Layout.grabberSize.height)
                .padding(.top, Layout.grabberTop)
                .accessibilityHidden(true)

            HStack(spacing: 0) {
                // Edit starts Edit mode and, blue while it is on, ends it. It is "off" while
                // no list shows.
                pill(AppLauncher.editTitle, width: Layout.editWidth, weight: .regular, isOn: isEditing,
                     action: { isEditing.toggle() })
                    .disabled(!area.editIsOn)
                    .opacity(area.editIsOn ? 1 : 0.35)
                    .accessibilityAddTraits(isEditing ? .isSelected : [])
                    .accessibilityIdentifier(AppLauncher.Identifier.edit)
                Spacer(minLength: 0)
                // Done ends Edit mode first, and the sheet stays; outside it, it closes the sheet.
                pill(AppLauncher.doneTitle, width: Layout.doneWidth, weight: .semibold, action: {
                    if AppLauncher.doneClosesSheet(isEditing: isEditing) { onClose() } else { isEditing = false }
                })
                .accessibilityIdentifier(AppLauncher.Identifier.done)
            }
            .padding(.horizontal, Layout.sideInset)
            .padding(.top, Layout.headerTop)

            Text(AppLauncher.title(macName: macName))
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.tail)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(AppLauncher.Identifier.title)
                .frame(maxWidth: Layout.titleWidth(sheetWidth: width))
                .frame(height: Layout.pillHeight)
                .padding(.top, Layout.headerTop)

            // The field itself is 36 pt high; the view around it is 44, so that the gaps over
            // and under the field take touches for it.
            SearchField(text: $search, isSearching: $isSearching, isOn: area.searchIsOn)
                .frame(width: Layout.searchFrame(sheetWidth: width).width, height: Layout.searchTouchHeight)
                .padding(.top, Layout.searchTop - (Layout.searchTouchHeight - Layout.searchHeight) / 2)
        }
        .frame(width: width, height: Layout.listTop, alignment: .top)
        .contentShape(Rectangle())
        .gesture(closeSwipe)
    }

    /// Edit and Done: a 36-pt pill that takes touches 44 pt high. "On", which Edit is in Edit
    /// mode, is white on blue.
    private func pill(_ title: String, width: CGFloat, weight: Font.Weight, isOn: Bool = false,
                      action: @escaping () -> Void) -> some View {
        let reach = (Layout.pillTouchHeight - Layout.pillHeight) / 2
        let blue = Color(uiColor: .systemBlue)
        return Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: weight))
                .foregroundStyle(isOn ? Color.white : blue)
                .frame(width: width, height: Layout.pillHeight)
                .background(isOn ? blue : Self.rowColor, in: Capsule())
                .contentShape(.interaction, Rectangle().size(width: width, height: Layout.pillTouchHeight).offset(x: 0, y: -reach))
                .animation(change, value: isOn)
        }
        .buttonStyle(.plain)
    }

    // MARK: - List area

    @ViewBuilder
    private func listArea(width: CGFloat, keyboardCovers: CGFloat) -> some View {
        switch area {
        case .nothing:
            // Asked a moment ago: a fast Mac never flashes a spinner.
            message {}
        case .loading:
            message {
                ProgressView().controlSize(.regular).tint(.white)
                Text(AppLauncher.loading)
                    .font(.system(size: 17))
                    .accessibilityIdentifier(AppLauncher.Identifier.loading)
            }
        case .noAnswer:
            message {
                Text(AppLauncher.noAnswer(macName: macName))
                    .font(.system(size: 17))
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier(AppLauncher.Identifier.noAnswer)
                Text(AppLauncher.noAnswerHint)
                    .font(.system(size: 14))
                    .foregroundStyle(Self.secondaryText)
                    .multilineTextAlignment(.center)
                Button(action: onTryAgain) {
                    Text(AppLauncher.tryAgain)
                        .font(.system(size: 17))
                        .foregroundStyle(Color(uiColor: .systemBlue))
                        .padding(.horizontal, 18)
                        .frame(minWidth: 110, minHeight: 44)
                        .background(Self.rowColor, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
                .accessibilityIdentifier(AppLauncher.Identifier.retry)
            }
        case .macEmpty:
            message {
                Text(AppLauncher.macEmpty(macName: macName))
                    .font(.system(size: 17))
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier(AppLauncher.Identifier.macEmpty)
            }
        case .list:
            list(sections(width: width), width: width, keyboardCovers: keyboardCovers)
        }
    }

    /// What the list shows now. While an app of My Apps is held over a place of My Apps, the
    /// apps are in the order that letting go there would give; held anywhere else, they are
    /// in the order they had.
    private func sections(width: CGFloat) -> AppLauncher.Sections {
        var list = myApps
        if let held, let place = Layout.myAppsPlace(at: held.location, count: myApps.apps(in: apps).count, sheetWidth: width) {
            list = myApps.moved(held.app, to: place, in: apps)
        }
        return AppLauncher.sections(in: apps, search: search, myApps: list, isEditing: isEditing)
    }

    /// One of the messages that take the list's place, in the middle of the list's room.
    private func message(@ViewBuilder _ lines: () -> some View) -> some View {
        VStack(spacing: 8, content: lines)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(closeSwipe)
    }

    /// My Apps above All Apps, or the line that says no app matches the search. Every app is
    /// laid out, also the ones scrolled out of sight, so a Mac's whole list is there to find.
    /// The list does not scroll while an app is held.
    private func list(_ sections: AppLauncher.Sections, width: CGFloat, keyboardCovers: CGFloat) -> some View {
        let shown = AppLauncher.Section.allCases.filter(sections.shows)
        return ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: Layout.sectionGap) {
                if let line = sections.noMatch {
                    Text(line)
                        .font(.system(size: 17))
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier(AppLauncher.Identifier.noMatch)
                        .padding(.horizontal, 24)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 72)
                }
                ForEach(shown, id: \.self) { section in
                    self.section(section, in: sections, width: width)
                }
                // Room to scroll the last row clear of the iPhone keyboard.
                Color.clear.frame(height: keyboardCovers)
            }
            .frame(width: width, alignment: .topLeading)
            // An app leaving or joining My Apps, the others closing up, and the badges
            // coming and going take 0.2 s. My Apps changes only in Edit mode, so nothing
            // here moves outside it but the badges going as it ends.
            .animation(change, value: myApps)
            .animation(change, value: isEditing)
        }
        .scrollDismissesKeyboard(.immediately)
        .scrollDisabled(held != nil)
    }

    /// A section's title and under it its apps, seven to a row; under My Apps' title, when it
    /// shows no app, the line that says how to fill it.
    private func section(_ section: AppLauncher.Section, in sections: AppLauncher.Sections, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(section.title)
                .font(.system(size: 20, weight: .semibold))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(section.titleIdentifier)
                .frame(height: Layout.sectionTitleHeight, alignment: .leading)
                .padding(.leading, Layout.sideInset)
            if section == .allApps {
                allAppsRows(sections.allApps, width: width)
            } else if let hint = sections.myAppsHint {
                myAppsHint(hint, isEditing: sections.isEditing, width: width)
            } else {
                myAppsGrid(sections, width: width)
            }
        }
    }

    /// All Apps' cells in rows of seven. In Edit mode each has its badge over it: the badge
    /// is no part of the cell, so it is found and touched by itself.
    private func allAppsRows(_ cells: [AppLauncher.Cell], width: CGFloat) -> some View {
        let cellWidth = Layout.cellWidth(sheetWidth: width)
        let rows = stride(from: 0, to: cells.count, by: Layout.columns).map { Array(cells[$0..<min($0 + Layout.columns, cells.count)]) }
        return ForEach(rows, id: \.first?.id) { row in
            HStack(spacing: 0) {
                ForEach(row) { cell in
                    appCell(cell, width: cellWidth)
                        .overlay(alignment: .topLeading) { badge(of: cell, cellWidth: cellWidth) }
                }
            }
            .padding(.leading, Layout.sideInset)
        }
    }

    /// My Apps' cells, each drawn at its place (`LauncherSheetLayout.cellFrame`), which is
    /// where a row of seven would put it, so that an app can slide from one row to another.
    /// They slide in Edit mode only; outside it they change place at once.
    ///
    /// While apps can be dragged, a surface over the cells and over their badges takes every
    /// touch that begins on a cell, and `LauncherSheetLayout.myAppsTouch` says what it does: a
    /// finger that moves picks the cell's app up, also when it began under a minus, and one
    /// that lifts first tapped the minus it began on, or nothing. The minus buttons stay
    /// under the surface: for VoiceOver, and for the strips of their touch squares that lie
    /// off every cell, above the first row and left of the first column, where the surface
    /// is not. While the search field holds text there is no surface, and each minus is a
    /// plain button, as a plus is.
    ///
    /// The app a finger holds follows the finger, drawn over the other apps and their
    /// badges, and a dashed square marks the place it would land at.
    private func myAppsGrid(_ sections: AppLauncher.Sections, width: CGFloat) -> some View {
        let cells = sections.myApps
        let cellWidth = Layout.cellWidth(sheetWidth: width)
        let height = CGFloat(Layout.rows(for: cells.count)) * Layout.cellHeight
        let placed = Array(cells.enumerated())
        let slide = sections.myAppsSlide ? change : nil
        return ZStack(alignment: .topLeading) {
            if let held, let index = cells.firstIndex(where: { $0.id == held.cellID }) {
                let place = Layout.cellFrame(at: index, sheetWidth: width)
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.white.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .frame(width: Layout.iconSide, height: Layout.iconSide)
                    .offset(x: place.minX + (cellWidth - Layout.iconSide) / 2, y: place.minY + Layout.iconTop)
                    .accessibilityHidden(true)
            }
            ForEach(placed, id: \.element.id) { index, cell in
                let isHeld = held?.cellID == cell.id
                let origin = origin(of: cell, at: index, width: width)
                appCell(cell, width: cellWidth, isHeld: isHeld)
                    .offset(x: origin.x, y: origin.y)
                    .zIndex(isHeld ? 2 : 0)
                    .animation(isHeld ? nil : slide, value: index)
            }
            ForEach(placed, id: \.element.id) { index, cell in
                let isHeld = held?.cellID == cell.id
                let origin = origin(of: cell, at: index, width: width)
                badge(of: cell, cellWidth: cellWidth)
                    .offset(x: origin.x, y: origin.y)
                    .zIndex(isHeld ? 3 : 1)
                    .animation(isHeld ? nil : slide, value: index)
            }
            if sections.reorderIsOn {
                // Over everything in the grid, the held app too: it is clear, and its place
                // among the grid's parts never changes while a finger is on it.
                ReorderSurface(count: cells.count, sheetWidth: width,
                               onRemove: { index in
                                   guard cells.indices.contains(index) else { return }
                                   UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                   onRemove(cells[index].app)
                               },
                               onPickUp: { index, start, location in
                                   guard cells.indices.contains(index) else { return }
                                   UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                   held = Held(cellID: cells[index].id, app: cells[index].app,
                                               frame: Layout.cellFrame(at: index, sheetWidth: width), start: start, location: location)
                               },
                               onDrag: { held?.location = $0 },
                               onDrop: { drop(at: $0, count: cells.count, width: width) })
                    .frame(width: width, height: height)
                    .accessibilityHidden(true)
                    .zIndex(4)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    /// Where a cell of My Apps is drawn, counted from the grid's top-left corner: at its
    /// place, or, while a finger holds it, as far from where it was picked up as the finger
    /// has moved.
    private func origin(of cell: AppLauncher.Cell, at index: Int, width: CGFloat) -> CGPoint {
        if let held, held.cellID == cell.id {
            return CGPoint(x: held.frame.minX + held.location.x - held.start.x, y: held.frame.minY + held.location.y - held.start.y)
        }
        return Layout.cellFrame(at: index, sheetWidth: width).origin
    }

    /// The finger that held an app lifted at `point`, or, with no point, the touch was taken
    /// away. Over a place of My Apps the app moves there; anywhere else it returns to where
    /// it was.
    private func drop(at point: CGPoint?, count: Int, width: CGFloat) {
        guard let held else { return }
        let place = point.flatMap { Layout.myAppsPlace(at: $0, count: count, sheetWidth: width) }
        withAnimation(change) {
            self.held = nil
            if let place { onMove(held.app, place) }
        }
    }

    /// One app: its icon over its name, the whole cell one button. Outside Edit mode a tap
    /// asks the Mac to open the app; in Edit mode it does nothing (`AppLauncher.tapOpensApp`).
    private func appCell(_ cell: AppLauncher.Cell, width: CGFloat, isHeld: Bool = false) -> some View {
        let icon = icons[cell.app.id]
        let opens = AppLauncher.tapOpensApp(isEditing: isEditing)
        return Button(action: { if opens { onOpen(cell.app) } }) { Text(cell.label) }
            .buttonStyle(AppCellStyle(name: cell.label, icon: icon, width: width, fades: !reduceMotion,
                                      reacts: opens, isHeld: isHeld))
            .accessibilityLabel(cell.label)
            .iconReading(hasIcon: icon != nil)
            .accessibilityIdentifier(cell.identifier)
    }

    /// A cell's badge in Edit mode, placed from the cell's top-left corner; nothing outside it.
    @ViewBuilder
    private func badge(of cell: AppLauncher.Cell, cellWidth: CGFloat) -> some View {
        if let badge = cell.badge {
            LauncherBadge(badge: badge, cellWidth: cellWidth) {
                switch badge.kind {
                case .remove: onRemove(cell.app)
                case .add: onAdd(cell.app)
                case .added: break
                }
            }
            .transition(.opacity)
        }
    }

    /// The line under My Apps' title when it shows no app: plain text outside Edit mode, in a
    /// dashed area in Edit mode.
    private func myAppsHint(_ hint: String, isEditing: Bool, width: CGFloat) -> some View {
        let frame = Layout.emptyFrame(sheetWidth: width, isEditing: isEditing)
        return Text(hint)
            .font(.system(size: 15))
            .foregroundStyle(Self.secondaryText)
            .lineLimit(1)
            .accessibilityIdentifier(AppLauncher.Identifier.myAppsEmpty)
            .frame(width: frame.width, height: frame.height, alignment: isEditing ? .center : .leading)
            .background {
                if isEditing {
                    RoundedRectangle(cornerRadius: Layout.emptyAreaCorner, style: .continuous)
                        .strokeBorder(.white.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        .accessibilityHidden(true)
                }
            }
            .padding(.leading, frame.minX)
            .padding(.top, frame.minY)
            .padding(.bottom, Layout.emptyBottom)
    }
}

/// The mark on an app's icon in Edit mode: a red minus, a green plus or a grey tick in a
/// 22-pt circle on the icon's top-left corner. The minus and the plus are buttons that take
/// touches 44 × 44 around the circle, with a light vibration; the tick is no button and takes
/// no touch. It is placed from the top-left corner of its app's cell. While apps can be
/// dragged, the touches on a minus that begin on a cell of My Apps go to the surface that
/// lies over it (`ReorderSurface`), which taps the minus for them.
private struct LauncherBadge: View {
    let badge: AppLauncher.Badge
    let cellWidth: CGFloat
    let action: () -> Void

    private typealias Layout = LauncherSheetLayout

    private static let red = Color(red: 0xFF / 255, green: 0x45 / 255, blue: 0x3A / 255)
    private static let green = Color(red: 0x30 / 255, green: 0xD1 / 255, blue: 0x58 / 255)
    private static let grey = Color(red: 0x63 / 255, green: 0x63 / 255, blue: 0x66 / 255)

    var body: some View {
        if badge.isButton {
            let touch = Layout.badgeTouchFrame(cellWidth: cellWidth)
            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                action()
            }) {
                mark
                    .frame(width: touch.width, height: touch.height)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(badge.label)
            .accessibilityIdentifier(badge.identifier)
            .offset(x: touch.minX, y: touch.minY)
        } else {
            let circle = Layout.badgeFrame(cellWidth: cellWidth)
            mark
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(badge.label)
                .accessibilityIdentifier(badge.identifier)
                .allowsHitTesting(false)
                .offset(x: circle.minX, y: circle.minY)
        }
    }

    private var mark: some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: Layout.badgeSide, height: Layout.badgeSide)
            .background(colour, in: Circle())
            .shadow(color: .black.opacity(0.5), radius: 1.5, y: 1)
    }

    private var symbol: String {
        switch badge.kind {
        case .remove: "minus"
        case .add: "plus"
        case .added: "checkmark"
        }
    }

    private var colour: Color {
        switch badge.kind {
        case .remove: Self.red
        case .add: Self.green
        case .added: Self.grey
        }
    }
}

/// Lies over My Apps' cells and their minus badges while apps can be dragged and takes every
/// touch that begins on a cell. What such a touch does is `LauncherSheetLayout.myAppsTouch`'s
/// to say, and this view only carries it out: a finger that moves
/// `LauncherSheetLayout.pickUpDistance` picks the cell's app up, whether or not it paused
/// first and also when it began under a minus; one that lifts before that tapped the minus
/// whose touch square it began in, or nothing. A touch that begins off every cell is not
/// taken: in the part of a minus' square that is off the cells it goes to that minus' button
/// underneath, and anywhere else it scrolls the list.
///
/// It is a UIKit view with a UIKit recognizer because that recognizer has the touch from its
/// first moment, and the list's own scrolling is made to wait for it. Points are counted from
/// the grid's top-left corner, as `LauncherSheetLayout.cellFrame` counts them.
private struct ReorderSurface: UIViewRepresentable {
    /// How many apps My Apps shows.
    let count: Int
    let sheetWidth: CGFloat
    /// The minus of the app in this cell was tapped.
    let onRemove: (Int) -> Void
    /// An app was picked up: which cell, where the touch began and where the finger is now.
    let onPickUp: (Int, CGPoint, CGPoint) -> Void
    /// The finger moved with the app.
    let onDrag: (CGPoint) -> Void
    /// The finger lifted there; nil when the touch was taken away.
    let onDrop: (CGPoint?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> ReorderSurfaceView {
        let view = ReorderSurfaceView()
        // A press of no length: recognized as the touch begins.
        let press = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pressed(_:)))
        press.minimumPressDuration = 0
        press.delegate = context.coordinator
        view.addGestureRecognizer(press)
        return view
    }

    func updateUIView(_ view: ReorderSurfaceView, context: Context) {
        context.coordinator.parent = self
        view.count = count
        view.sheetWidth = sheetWidth
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: ReorderSurface
        /// Where the touch in progress began; nil with none.
        private var start: CGPoint?
        /// Whether that touch has picked its app up.
        private var isHolding = false

        init(_ parent: ReorderSurface) {
            self.parent = parent
        }

        /// The list's own scrolling waits for this press to fail, which it never does: a
        /// touch that begins on an app of My Apps is the app's, not the list's.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            otherGestureRecognizer is UIPanGestureRecognizer
        }

        /// What the touch that began at `start` does now, with the finger at `point`.
        private func touch(from start: CGPoint, to point: CGPoint, lifted: Bool, in view: ReorderSurfaceView) -> LauncherSheetLayout.MyAppsTouch {
            LauncherSheetLayout.myAppsTouch(began: start, moved: hypot(point.x - start.x, point.y - start.y), lifted: lifted,
                                            count: view.count, sheetWidth: view.sheetWidth)
        }

        @objc func pressed(_ press: UILongPressGestureRecognizer) {
            guard let view = press.view as? ReorderSurfaceView else { return }
            let point = press.location(in: view)
            switch press.state {
            case .began:
                start = point
                isHolding = false
            case .changed:
                guard let start else { return }
                if isHolding {
                    parent.onDrag(point)
                } else if case .pickUp(let index) = touch(from: start, to: point, lifted: false, in: view) {
                    isHolding = true
                    parent.onPickUp(index, start, point)
                }
            case .ended:
                if isHolding {
                    parent.onDrop(point)
                } else if let start {
                    switch touch(from: start, to: point, lifted: true, in: view) {
                    case .remove(let index):
                        parent.onRemove(index)
                    case .pickUp(let index):
                        // Moved far enough and lifted in one go: picked up and let go there.
                        // Let go a moment later, once the sheet knows of the app it holds.
                        parent.onPickUp(index, start, point)
                        DispatchQueue.main.async { [weak self] in self?.parent.onDrop(point) }
                    case .nothing, .undecided, .notTaken:
                        break
                    }
                }
                start = nil
                isHolding = false
            case .cancelled, .failed:
                if isHolding { parent.onDrop(nil) }
                start = nil
                isHolding = false
            default:
                break
            }
        }
    }
}

/// The surface's view: clear, and there for a touch only where the rule takes one, which is
/// on a cell of My Apps.
private final class ReorderSurfaceView: UIView {
    var count = 0
    var sheetWidth: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        LauncherSheetLayout.myAppsTouch(began: point, moved: 0, lifted: false, count: count, sheetWidth: sheetWidth) != .notTaken
    }
}

/// How an app's cell looks: its icon, or a grey square until the icon has arrived, over its
/// name. While a finger is on the cell the icon darkens to 60%, with a light vibration as the
/// touch begins; not in Edit mode, where a touch on the cell opens nothing. The whole cell
/// takes the touch. An app a finger holds to drag it is drawn a tenth larger, over a shadow.
private struct AppCellStyle: ButtonStyle {
    let name: String
    let icon: UIImage?
    let width: CGFloat
    /// Whether an arriving icon fades in, and a held app grows; not with Reduce Motion.
    let fades: Bool
    /// Whether a touch darkens the icon and vibrates: while a tap opens the app, which is
    /// outside Edit mode.
    let reacts: Bool
    /// Whether a finger holds this app to drag it.
    let isHeld: Bool

    private typealias Layout = LauncherSheetLayout

    private static let placeholder = Color(red: 0x38 / 255, green: 0x38 / 255, blue: 0x38 / 255)

    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: Layout.nameGap) {
            ZStack {
                if let icon {
                    // The Mac's own icon, as it is: no mask.
                    Image(uiImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .transition(.opacity)
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Self.placeholder)
                }
            }
            .frame(width: Layout.iconSide, height: Layout.iconSide)
            .opacity(configuration.isPressed && reacts ? 0.6 : 1)
            .animation(fades ? .easeInOut(duration: 0.15) : nil, value: icon != nil)
            .scaleEffect(isHeld ? 1.1 : 1)
            .shadow(color: .black.opacity(isHeld ? 0.6 : 0), radius: isHeld ? 11 : 0, y: isHeld ? 10 : 0)
            .animation(fades ? .easeInOut(duration: 0.2) : nil, value: isHeld)
            .accessibilityHidden(true)

            Text(name)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(width: max(0, width - 4), alignment: .top)
        }
        .padding(.top, Layout.iconTop)
        .frame(width: width, height: Layout.cellHeight, alignment: .top)
        .contentShape(Rectangle())
        .onChange(of: configuration.isPressed) { _, pressed in
            if pressed, reacts { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        }
    }
}

private extension View {
    /// Simulator builds say in each app cell's accessibility value whether it shows its icon
    /// or the grey square, so the simulator check can tell the two apart. Builds for the
    /// iPhone leave the value alone.
    func iconReading(hasIcon: Bool) -> some View {
        #if targetEnvironment(simulator)
        accessibilityValue(AppLauncher.iconReading(hasIcon: hasIcon))
        #else
        self
        #endif
    }
}

// MARK: - Search field

/// The sheet's search field: a UIKit text field as large as the whole field, 605 × 36 on the
/// iPhone Duo, with the magnifier and the clear button inside it. `launcher-search` is the
/// text field itself, so its frame, its placeholder and whether it is "on" are read from one
/// element, and typing goes into it. The clear button lies over the field's right end and
/// shows only while the field holds text. The view is 44 pt high, 4 pt more than the field
/// over and under it, and a touch in those gaps goes to the field.
private struct SearchField: UIViewRepresentable {
    @Binding var text: String
    @Binding var isSearching: Bool
    /// Whether the field takes touches: only with a list to search. "Off" is drawn at 35%.
    let isOn: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> SearchFieldView {
        let view = SearchFieldView()
        view.field.delegate = context.coordinator
        view.field.addTarget(context.coordinator, action: #selector(Coordinator.typed(_:)), for: .editingChanged)
        view.clear.addTarget(context.coordinator, action: #selector(Coordinator.cleared(_:)), for: .touchUpInside)
        context.coordinator.view = view
        return view
    }

    func updateUIView(_ view: SearchFieldView, context: Context) {
        context.coordinator.parent = self
        if view.field.text != text { view.field.text = text }
        view.clear.isHidden = text.isEmpty
        if view.field.isEnabled != isOn {
            view.field.isEnabled = isOn
            view.alpha = isOn ? 1 : 0.35
            // Nothing to search any more: the keyboard goes. Not from inside this update:
            // giving it up tells the screen, which may not be told while it is being drawn.
            if !isOn, view.field.isFirstResponder {
                DispatchQueue.main.async { view.field.resignFirstResponder() }
            }
        }
    }

    /// The sheet has gone: the keyboard goes with it. The screen is told nothing from here; it
    /// set the sheet back to the deck's size itself when it closed it.
    static func dismantleUIView(_ view: SearchFieldView, coordinator: Coordinator) {
        view.field.delegate = nil
        view.field.resignFirstResponder()
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: SearchField
        weak var view: SearchFieldView?

        init(_ parent: SearchField) {
            self.parent = parent
        }

        @objc func typed(_ field: UITextField) {
            parent.text = field.text ?? ""
            view?.clear.isHidden = (field.text ?? "").isEmpty
        }

        /// The clear button: the field is emptied and keeps the keyboard.
        @objc func cleared(_ button: UIButton) {
            view?.field.text = ""
            button.isHidden = true
            parent.text = ""
        }

        func textFieldDidBeginEditing(_ field: UITextField) {
            view?.showsFocus(true)
            parent.isSearching = true
        }

        func textFieldDidEndEditing(_ field: UITextField) {
            view?.showsFocus(false)
            parent.isSearching = false
        }

        /// The keyboard's Search key gives the keyboard up. The text stays.
        func textFieldShouldReturn(_ field: UITextField) -> Bool {
            field.resignFirstResponder()
            return false
        }
    }
}

/// The search field's views: the text field, 36 pt high in the view's middle, and the clear
/// button over its right end.
private final class SearchFieldView: UIView {
    let field = InsetTextField()
    let clear = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        overrideUserInterfaceStyle = .dark
        alpha = 0.35

        field.isEnabled = false
        field.backgroundColor = UIColor(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255, alpha: 1)
        field.layer.cornerRadius = 10
        field.layer.cornerCurve = .continuous
        field.layer.borderColor = UIColor.systemBlue.cgColor
        field.font = .systemFont(ofSize: 17)
        field.textColor = .white
        field.tintColor = .systemBlue
        let placeholderColor = UIColor(red: 235 / 255, green: 235 / 255, blue: 245 / 255, alpha: 0.6)
        field.attributedPlaceholder = NSAttributedString(string: AppLauncher.searchPlaceholder,
                                                         attributes: [.foregroundColor: placeholderColor])
        field.keyboardAppearance = .dark
        field.returnKeyType = .search
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.spellCheckingType = .no
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.clearButtonMode = .never
        field.accessibilityIdentifier = AppLauncher.Identifier.search

        let magnifier = UIImageView(image: UIImage(systemName: "magnifyingglass",
                                                   withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .regular)))
        magnifier.tintColor = placeholderColor
        magnifier.contentMode = .center
        magnifier.frame = CGRect(x: 0, y: 0, width: InsetTextField.leftRoom, height: LauncherSheetLayout.searchHeight)
        magnifier.isAccessibilityElement = false
        field.leftView = magnifier
        field.leftViewMode = .always
        addSubview(field)

        clear.setImage(UIImage(systemName: "xmark.circle.fill",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)), for: .normal)
        clear.tintColor = placeholderColor
        clear.isHidden = true
        clear.accessibilityLabel = "Clear text"
        clear.accessibilityIdentifier = AppLauncher.Identifier.searchClear
        addSubview(clear)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let height = min(bounds.height, LauncherSheetLayout.searchHeight)
        field.frame = CGRect(x: 0, y: (bounds.height - height) / 2, width: bounds.width, height: height)
        let size = LauncherSheetLayout.clearSize
        clear.frame = CGRect(x: bounds.maxX - size.width, y: field.frame.minY, width: size.width, height: height)
    }

    /// A touch in the gap over or under the field is the field's, while the field is "on".
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit === self && field.isEnabled ? field : hit
    }

    /// A blue edge while the field has the keyboard.
    func showsFocus(_ focused: Bool) {
        field.layer.borderWidth = focused ? 1.5 : 0
    }
}

/// A text field whose text keeps clear of the magnifier at its left end and of the clear
/// button at its right end.
private final class InsetTextField: UITextField {
    /// The room the magnifier takes at the left end.
    static let leftRoom: CGFloat = 34

    private func room(in bounds: CGRect) -> CGRect {
        let right = LauncherSheetLayout.clearSize.width - 6
        return CGRect(x: Self.leftRoom, y: 0, width: max(0, bounds.width - Self.leftRoom - right), height: bounds.height)
    }

    override func textRect(forBounds bounds: CGRect) -> CGRect { room(in: bounds) }
    override func editingRect(forBounds bounds: CGRect) -> CGRect { room(in: bounds) }
    override func placeholderRect(forBounds bounds: CGRect) -> CGRect { room(in: bounds) }
}

// MARK: - The "Couldn't open" note

/// "Couldn't open" and an app's name, in a capsule over the bottom of the Mac picture, shown
/// when the Mac answered that it could not open the app. A tap on it hides it. It takes
/// touches 4 pt around the capsule, which makes 48 pt of its 40.
struct LauncherNoteView: View {
    /// How far around the capsule a touch still counts as on the note.
    static let touchMargin = LauncherSheetLayout.noteTouchMargin

    let name: String
    let onTap: () -> Void

    private static let fill = Color(red: 0x2A / 255, green: 0x2A / 255, blue: 0x2E / 255)
    private static let edge = Color(red: 0x5A / 255, green: 0x5A / 255, blue: 0x60 / 255)
    private static let warning = Color(red: 0xFF / 255, green: 0x9F / 255, blue: 0x0A / 255)

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Text("!")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 20, height: 20)
                    .background(Self.warning, in: Circle())
                Text(AppLauncher.couldntOpen(name: name))
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(.leading, 10)
            .padding(.trailing, 16)
            .frame(height: LauncherSheetLayout.noteHeight)
            .background(Self.fill, in: Capsule())
            .overlay(Capsule().strokeBorder(Self.edge, lineWidth: 1))
            .padding(Self.touchMargin)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLauncher.couldntOpen(name: name))
        .accessibilityIdentifier(AppLauncher.Identifier.couldntOpen)
    }
}
