import CoreGraphics
import Foundation

// The More menu on the phone: its ten items (`MoreItem`), the wording and identifiers of the
// panel, the Type box and the status bubble (`MoreMenu`), and the sizes of the panel
// (`MorePanelLayout`) and of the Type box (`TypeBoxLayout`). The phone app draws from these
// and the tests compare them with the design, so the two cannot drift apart. What Copy, Paste
// and Type do is in `TextTransfer.swift`.

/// The ten items of the More panel, in the order their tiles show: five to a row on the inner
/// screen, so `apps` to `paste` are the first row there.
public enum MoreItem: String, CaseIterable, Sendable {
    case apps, dictate, type, copy, paste, history, send, display, quality, siri

    /// The name under the tile's icon, which is also its VoiceOver label.
    public var title: String {
        switch self {
        case .apps: "Apps"
        case .dictate: "Dictate"
        case .type: "Type"
        case .copy: "Copy"
        case .paste: "Paste"
        case .history: "Dictation History"
        case .send: "Send Photos & Videos or Files"
        case .display: "Display"
        case .quality: "Quality"
        case .siri: "Ask Siri"
        }
    }

    /// The identifier the simulator check finds the tile by: `more-apps` to `more-siri`.
    public var identifier: String { "more-" + rawValue }

    /// The SF Symbol drawn on the tile.
    public var symbolName: String {
        switch self {
        case .apps: "circle.grid.3x3.fill"
        case .dictate: "mic.fill"
        case .type: "character.cursor.ibeam"
        case .copy: "doc.on.doc"
        case .paste: "doc.on.clipboard"
        case .history: "clock.arrow.circlepath"
        case .send: "square.and.arrow.up"
        case .display: "rectangle.on.rectangle"
        case .quality: "slider.horizontal.3"
        case .siri: "waveform.circle"
        }
    }

    /// Whether a tap on the tile does anything in this build. A fixed value: the change that
    /// wires an item turns it on here. An item that is not built keeps its place, shows "off"
    /// and sends nothing.
    public var isBuilt: Bool {
        switch self {
        case .type, .copy, .paste: true
        case .apps, .dictate, .history, .send, .display, .quality, .siri: false
        }
    }

    /// Whether the item is of use while the phone is not connected to the Mac: the history
    /// and the quality choice are kept on the phone.
    public var worksOffline: Bool {
        self == .history || self == .quality
    }

    /// Whether the tile shows "off" and ignores taps. `connected`: whether the Mac's picture
    /// is showing, the rule the deck's Apps and Microphone buttons use.
    public func isOff(connected: Bool) -> Bool {
        !(isBuilt && (connected || worksOffline))
    }
}

/// The wording and identifiers of the More panel, the Type box and the status bubble.
public enum MoreMenu {
    /// The identifiers the simulator check finds the parts by.
    public enum Identifier {
        /// The panel itself: there while it is open, over the deck or floating over the picture.
        public static let panel = "more-panel"
        public static let done = "more-done"
        /// The line under the title while the phone is not connected.
        public static let offline = "more-offline"
        /// The panel's last row, "Connection and screen".
        public static let connection = "more-connection"
        /// The round "…" button on the Mac's picture, which opens the panel while the deck
        /// does not show.
        public static let floatingButton = "picture-more"
        /// The Type box itself, its text field and its two buttons.
        public static let typeBox = "type-box"
        public static let typeField = "type-field"
        public static let typeCancel = "type-cancel"
        public static let typeDone = "type-done"
        /// The status bubble. Its label is the message it shows.
        public static let status = "more-status"
    }

    public static let title = "More"
    public static let doneTitle = "Done"
    /// The line under the title while the phone is not connected.
    public static let offlineLine = "Not connected to the Mac"
    /// The title of the section with the three layout pictures.
    public static let layoutTitle = "Layout"
    /// The panel's last row, which opens the controls with Laptop layout and Disconnect.
    public static let connectionTitle = "Connection and screen"
    /// VoiceOver's name for the round "…" button on the Mac's picture.
    public static let floatingButtonLabel = "More"

    public static let typeTitle = "Type for the Mac"
    public static let typeCancelTitle = "Cancel"
    public static let typeDoneTitle = "Done"
}

/// The More panel's sizes, in points, as EXPERIENCE.md, "Layout of the panel" and "Folded and
/// flat", gives them.
///
/// The panel has two forms. Over the deck it fills the deck (637 × 459.5 pt on the iPhone
/// Duo): a fixed header, then content that scrolls under it, top to bottom the tiles, "Layout"
/// with the three layout pictures, the three-finger swipe switch and "Connection and screen".
/// While the deck does not show it floats over the Mac's picture, `floatingMargin` from the
/// screen's sides and bottom, with the tiles and "Connection and screen" only.
public enum MorePanelLayout {
    /// The fixed header with "More" and Done.
    public static let headerHeight: CGFloat = 48
    /// The content stops this far from the panel's left and right edges.
    public static let sideInset: CGFloat = 20
    /// The gap between two tiles, across and down.
    public static let tileGap: CGFloat = 8
    /// A panel at least this wide has five tiles to a row; a narrower one, as on the cover
    /// screen, has four.
    public static let fiveColumnsFromWidth: CGFloat = 572

    public static let gapUnderGrid: CGFloat = 16
    /// The line with the section title "Layout".
    public static let layoutTitleHeight: CGFloat = 26
    /// The three layout pictures with their names.
    public static let picturesHeight: CGFloat = 283
    public static let gapUnderPictures: CGFloat = 12
    /// The row with the three-finger swipe switch.
    public static let switchHeight: CGFloat = 58
    public static let gapUnderSwitch: CGFloat = 8
    /// The row "Connection and screen".
    public static let connectionHeight: CGFloat = 44
    public static let bottomSpace: CGFloat = 16

    /// The floating panel keeps this far from the screen's sides and bottom.
    public static let floatingMargin: CGFloat = 16
    /// The floating panel is never wider than the deck's panel.
    public static let floatingMaxWidth: CGFloat = 637
    /// A swipe down this far closes the panel.
    public static let closePull: CGFloat = 40

    /// How many tiles a row holds in a panel `panelWidth` wide.
    public static func columns(panelWidth: CGFloat) -> Int {
        panelWidth >= fiveColumnsFromWidth ? 5 : 4
    }

    /// How many rows the ten tiles take.
    public static func rows(panelWidth: CGFloat) -> Int {
        let columns = columns(panelWidth: panelWidth)
        return (MoreItem.allCases.count + columns - 1) / columns
    }

    /// One tile's size: 113 × 70 with five to a row in the 637-pt panel, and 80 pt high with
    /// four to a row, so that a name of three lines fits.
    public static func tileSize(panelWidth: CGFloat) -> CGSize {
        let columns = CGFloat(columns(panelWidth: panelWidth))
        let width = (panelWidth - 2 * sideInset - (columns - 1) * tileGap) / columns
        return CGSize(width: max(0, width), height: columns == 5 ? 70 : 80)
    }

    /// How many lines a tile's name may take.
    public static func tileNameLines(panelWidth: CGFloat) -> Int {
        columns(panelWidth: panelWidth) == 5 ? 2 : 3
    }

    /// The height of all the tiles with the gaps between their rows.
    public static func gridHeight(panelWidth: CGFloat) -> CGFloat {
        let rows = CGFloat(rows(panelWidth: panelWidth))
        return rows * tileSize(panelWidth: panelWidth).height + (rows - 1) * tileGap
    }

    /// Where `item`'s tile is, from the panel's left edge and the top of the grid.
    public static func tileFrame(_ item: MoreItem, panelWidth: CGFloat) -> CGRect {
        let index = MoreItem.allCases.firstIndex(of: item) ?? 0
        let columns = columns(panelWidth: panelWidth)
        let size = tileSize(panelWidth: panelWidth)
        return CGRect(x: sideInset + CGFloat(index % columns) * (size.width + tileGap),
                      y: CGFloat(index / columns) * (size.height + tileGap),
                      width: size.width, height: size.height)
    }

    /// The height of what scrolls under the header in the deck's panel: 611 pt in the 637-pt
    /// panel, so 659 with the header.
    public static func deckContentHeight(panelWidth: CGFloat) -> CGFloat {
        gridHeight(panelWidth: panelWidth) + gapUnderGrid + layoutTitleHeight + picturesHeight
            + gapUnderPictures + switchHeight + gapUnderSwitch + connectionHeight + bottomSpace
    }

    /// The floating panel's width on a screen `screenWidth` wide.
    public static func floatingWidth(screenWidth: CGFloat) -> CGFloat {
        max(0, min(floatingMaxWidth, screenWidth - 2 * floatingMargin))
    }

    /// The floating panel's height: the header, the tiles and "Connection and screen".
    public static func floatingHeight(panelWidth: CGFloat) -> CGFloat {
        headerHeight + gridHeight(panelWidth: panelWidth) + gapUnderGrid + connectionHeight + bottomSpace
    }
}

/// The Type box's sizes, in points, as EXPERIENCE.md, "Type box", and DESIGN.md give them.
public enum TypeBoxLayout {
    /// The box keeps this far from the screen's sides.
    public static let sideInset: CGFloat = 16
    public static let cornerRadius: CGFloat = 16
    /// The header with Cancel, the title and Done.
    public static let headerHeight: CGFloat = 44
    /// The size of the text in the field.
    public static let textSize: CGFloat = 17
    /// The field shows at least this many lines and grows to `mostLines`; after that it scrolls.
    public static let fewestLines = 2
    public static let mostLines = 5
    /// A swipe down this far on the box closes it, as Cancel does.
    public static let closePull: CGFloat = 40

    /// The field's height for a text that takes `lines` lines of `lineHeight` each, with
    /// `padding` over and under the text together.
    public static func fieldHeight(lines: Int, lineHeight: CGFloat, padding: CGFloat) -> CGFloat {
        CGFloat(min(max(lines, fewestLines), mostLines)) * lineHeight + padding
    }
}
