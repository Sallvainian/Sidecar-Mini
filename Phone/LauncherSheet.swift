import SidecarKit
import SwiftUI
import UIKit

/// The launcher sheet, raised over the deck by the deck's Apps button: the Mac's apps in two
/// sections, My Apps above All Apps, with a search field over them. A tap on an app asks the
/// Mac to open it and closes the sheet.
///
/// The sheet decides nothing itself. Which apps each section shows and in what order, what the
/// search keeps, every identifier and all the wording are `AppLauncher`'s, and every size is
/// `LauncherSheetLayout`'s (both in `SidecarKit`, tested there). What the list area shows while
/// the Mac has not answered comes in as `area`, decided by `AppLauncher.listArea`.
///
/// Edit is drawn "off": changing My Apps is not built yet.
struct LauncherSheet: View {
    /// The Mac's name for the title and the messages; nil when the phone knows none.
    let macName: String?
    /// What the part under the search field shows.
    let area: AppLauncher.ListArea
    /// The apps the Mac sent for this opening, in the Mac's order.
    let apps: [MacApp]
    /// The icons that have arrived this session, by the app's id.
    let icons: [String: UIImage]
    /// Whether the search field has the keyboard. The screen raises the sheet while it has.
    @Binding var isSearching: Bool
    let onOpen: (MacApp) -> Void
    let onTryAgain: () -> Void
    let onClose: () -> Void

    /// The text in the search field. It lives as long as the sheet is open: the next opening
    /// starts with an empty field.
    @State private var search = ""
    /// Where the iPhone keyboard's top edge is on the screen; nil while there is no keyboard.
    @State private var keyboardTop: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private typealias Layout = LauncherSheetLayout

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
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            keyboardTop = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue.minY
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardTop = nil
        }
        // VoiceOver reads the no-answer message out when it appears.
        .onChange(of: area) { _, area in
            guard area == .noAnswer else { return }
            UIAccessibility.post(notification: .announcement,
                                 argument: "\(AppLauncher.noAnswer(macName: macName)) \(AppLauncher.noAnswerHint)")
        }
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
                // Edit is "off" until My Apps can be changed.
                pill(AppLauncher.editTitle, width: Layout.editWidth, weight: .regular, action: {})
                    .disabled(true)
                    .opacity(0.35)
                    .accessibilityIdentifier(AppLauncher.Identifier.edit)
                Spacer(minLength: 0)
                pill(AppLauncher.doneTitle, width: Layout.doneWidth, weight: .semibold, action: onClose)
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

    /// Edit and Done: a 36-pt pill that takes touches 44 pt high.
    private func pill(_ title: String, width: CGFloat, weight: Font.Weight, action: @escaping () -> Void) -> some View {
        let reach = (Layout.pillTouchHeight - Layout.pillHeight) / 2
        return Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: weight))
                .foregroundStyle(Color(uiColor: .systemBlue))
                .frame(width: width, height: Layout.pillHeight)
                .background(Self.rowColor, in: Capsule())
                .contentShape(.interaction, Rectangle().size(width: width, height: Layout.pillTouchHeight).offset(x: 0, y: -reach))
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
            list(AppLauncher.sections(in: apps, search: search), width: width, keyboardCovers: keyboardCovers)
        }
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
                    self.section(section, cells: sections.cells(of: section), width: width)
                }
                // Room to scroll the last row clear of the iPhone keyboard.
                Color.clear.frame(height: keyboardCovers)
            }
            .frame(width: width, alignment: .topLeading)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    /// A section's title and under it its apps, seven to a row.
    private func section(_ section: AppLauncher.Section, cells: [AppLauncher.Cell], width: CGFloat) -> some View {
        let cellWidth = Layout.cellWidth(sheetWidth: width)
        let rows = stride(from: 0, to: cells.count, by: Layout.columns).map { Array(cells[$0..<min($0 + Layout.columns, cells.count)]) }
        return VStack(alignment: .leading, spacing: 0) {
            Text(section.title)
                .font(.system(size: 20, weight: .semibold))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(section.titleIdentifier)
                .frame(height: Layout.sectionTitleHeight, alignment: .leading)
                .padding(.leading, Layout.sideInset)
            ForEach(rows, id: \.first?.id) { row in
                HStack(spacing: 0) {
                    ForEach(row) { cell in
                        let icon = icons[cell.app.id]
                        Button(action: { onOpen(cell.app) }) { Text(cell.label) }
                            .buttonStyle(AppCellStyle(name: cell.label, icon: icon, width: cellWidth, fades: !reduceMotion))
                            .accessibilityLabel(cell.label)
                            .iconReading(hasIcon: icon != nil)
                            .accessibilityIdentifier(cell.identifier)
                    }
                }
                .padding(.leading, Layout.sideInset)
            }
        }
    }
}

/// How an app's cell looks: its icon, or a grey square until the icon has arrived, over its
/// name. While a finger is on the cell the icon darkens to 60%, with a light vibration as the
/// touch begins. The whole cell takes the touch.
private struct AppCellStyle: ButtonStyle {
    let name: String
    let icon: UIImage?
    let width: CGFloat
    /// Whether an arriving icon fades in; not with Reduce Motion.
    let fades: Bool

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
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(fades ? .easeInOut(duration: 0.15) : nil, value: icon != nil)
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
            if pressed { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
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
