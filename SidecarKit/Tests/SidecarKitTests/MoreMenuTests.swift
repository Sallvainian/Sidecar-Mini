import CoreGraphics
import XCTest
@testable import SidecarKit

/// The More menu's items and sizes: the ten tiles in their order with their names, identifiers
/// and pictures, which of them are "off", and the panel's and the Type box's sizes, compared
/// with EXPERIENCE.md, "Layout of the panel" and "Folded and flat".
final class MoreMenuTests: XCTestCase {
    /// E08-REQ-01: the ten items in the requirement's order, each with its name, which is its
    /// VoiceOver label, its identifier and its SF Symbol.
    func testTheTenItemsInOrderWithTheirNamesIdentifiersAndPictures() {
        let expected: [(MoreItem, String, String, String)] = [
            (.apps, "Apps", "more-apps", "circle.grid.3x3.fill"),
            (.dictate, "Dictate", "more-dictate", "mic.fill"),
            (.type, "Type", "more-type", "character.cursor.ibeam"),
            (.copy, "Copy", "more-copy", "doc.on.doc"),
            (.paste, "Paste", "more-paste", "doc.on.clipboard"),
            (.history, "Dictation History", "more-history", "clock.arrow.circlepath"),
            (.send, "Send Photos & Videos or Files", "more-send", "square.and.arrow.up"),
            (.display, "Display", "more-display", "rectangle.on.rectangle"),
            (.quality, "Quality", "more-quality", "slider.horizontal.3"),
            (.siri, "Ask Siri", "more-siri", "waveform.circle"),
        ]
        XCTAssertEqual(MoreItem.allCases, expected.map(\.0))
        for (item, title, identifier, symbol) in expected {
            XCTAssertEqual(item.title, title)
            XCTAssertEqual(item.identifier, identifier)
            XCTAssertEqual(item.symbolName, symbol, title)
        }
        XCTAssertEqual(Set(MoreItem.allCases.map(\.identifier)).count, 10)
    }

    /// E08-REQ-07: a tile is "off" unless its item is built and the phone is connected or the
    /// item works without a connection. Built here: Type, Copy and Paste. Working without a
    /// connection, once built: Dictation History and Quality. So connected, exactly those
    /// three are on, and not connected every tile is off.
    func testATileIsOffUnlessBuiltAndConnectedOrWorkingOffline() {
        XCTAssertEqual(MoreItem.allCases.filter(\.isBuilt), [.type, .copy, .paste])
        XCTAssertEqual(MoreItem.allCases.filter(\.worksOffline), [.history, .quality])
        for item in MoreItem.allCases {
            for connected in [true, false] {
                XCTAssertEqual(item.isOff(connected: connected), !(item.isBuilt && (connected || item.worksOffline)),
                               "\(item), connected \(connected)")
            }
        }
        XCTAssertEqual(MoreItem.allCases.filter { !$0.isOff(connected: true) }, [.type, .copy, .paste])
        XCTAssertEqual(MoreItem.allCases.filter { !$0.isOff(connected: false) }, [])
        // The seven that are not built are off either way, and keep their places in the order.
        for item in [MoreItem.apps, .dictate, .history, .send, .display, .quality, .siri] {
            XCTAssertTrue(item.isOff(connected: true), "\(item)")
            XCTAssertTrue(item.isOff(connected: false), "\(item)")
        }
    }

    /// E08-REQ-01, E08-REQ-26: in the 637-pt panel the tiles are five to a row in two rows,
    /// each 113 × 70 with 8-pt gaps, 148 pt in all. In the cover screen's panel, 434 pt wide
    /// (466 − 32), they are four to a row in three rows, 80 pt high.
    func testTheGridIsFivePerRowInThe637PtPanelAndFourOnTheCoverScreen() {
        let wide: CGFloat = 637
        XCTAssertEqual(MorePanelLayout.columns(panelWidth: wide), 5)
        XCTAssertEqual(MorePanelLayout.rows(panelWidth: wide), 2)
        XCTAssertEqual(MorePanelLayout.tileSize(panelWidth: wide), CGSize(width: 113, height: 70))
        XCTAssertEqual(MorePanelLayout.gridHeight(panelWidth: wide), 148)
        XCTAssertEqual(MorePanelLayout.tileNameLines(panelWidth: wide), 2)
        XCTAssertEqual(MorePanelLayout.tileFrame(.apps, panelWidth: wide), CGRect(x: 20, y: 0, width: 113, height: 70))
        XCTAssertEqual(MorePanelLayout.tileFrame(.paste, panelWidth: wide), CGRect(x: 504, y: 0, width: 113, height: 70))
        XCTAssertEqual(MorePanelLayout.tileFrame(.history, panelWidth: wide), CGRect(x: 20, y: 78, width: 113, height: 70))
        XCTAssertEqual(MorePanelLayout.tileFrame(.siri, panelWidth: wide), CGRect(x: 504, y: 78, width: 113, height: 70))
        // Row 1 is Apps to Paste and row 2 Dictation History to Ask Siri, left to right.
        let rows = Dictionary(grouping: MoreItem.allCases) { MorePanelLayout.tileFrame($0, panelWidth: wide).minY }
        XCTAssertEqual(rows[0], [.apps, .dictate, .type, .copy, .paste])
        XCTAssertEqual(rows[78], [.history, .send, .display, .quality, .siri])
        for row in rows.values {
            let lefts = row.map { MorePanelLayout.tileFrame($0, panelWidth: wide).minX }
            XCTAssertEqual(lefts, [20, 141, 262, 383, 504])
        }

        let cover: CGFloat = 466 - 2 * MorePanelLayout.floatingMargin
        XCTAssertEqual(cover, 434)
        XCTAssertEqual(MorePanelLayout.floatingWidth(screenWidth: 466), 434)
        XCTAssertEqual(MorePanelLayout.columns(panelWidth: cover), 4)
        XCTAssertEqual(MorePanelLayout.rows(panelWidth: cover), 3)
        XCTAssertEqual(MorePanelLayout.tileSize(panelWidth: cover), CGSize(width: 92.5, height: 80))
        XCTAssertEqual(MorePanelLayout.gridHeight(panelWidth: cover), 256)
        XCTAssertEqual(MorePanelLayout.tileNameLines(panelWidth: cover), 3)
        let coverRows = Dictionary(grouping: MoreItem.allCases) { MorePanelLayout.tileFrame($0, panelWidth: cover).minY }
        XCTAssertEqual(coverRows[0], [.apps, .dictate, .type, .copy])
        XCTAssertEqual(coverRows[88], [.paste, .history, .send, .display])
        XCTAssertEqual(coverRows[176], [.quality, .siri])
        // Every tile stays inside the panel's 20-pt sides.
        for width in [wide, cover] {
            for item in MoreItem.allCases {
                let frame = MorePanelLayout.tileFrame(item, panelWidth: width)
                XCTAssertGreaterThanOrEqual(frame.minX, 20, "\(item) in \(width)")
                XCTAssertLessThanOrEqual(frame.maxX, width - 20 + 0.001, "\(item) in \(width)")
            }
        }
    }

    /// E08-REQ-01: the deck's panel, top to bottom: the header 48, the tiles 148, a gap of 16,
    /// "Layout" 26, the pictures 283, a gap of 12, the switch 58, a gap of 8, "Connection and
    /// screen" 44 and 16 under it: 659 pt, of which 611 scroll under the header. In the deck's
    /// 459.5 pt that leaves about 200 pt to scroll.
    func testTheDeckPanelsSectionsAddUpTo659() {
        XCTAssertEqual(MorePanelLayout.headerHeight, 48)
        XCTAssertEqual(MorePanelLayout.sideInset, 20)
        XCTAssertEqual(MorePanelLayout.tileGap, 8)
        XCTAssertEqual(MorePanelLayout.gapUnderGrid, 16)
        XCTAssertEqual(MorePanelLayout.layoutTitleHeight, 26)
        XCTAssertEqual(MorePanelLayout.picturesHeight, 283)
        XCTAssertEqual(MorePanelLayout.gapUnderPictures, 12)
        XCTAssertEqual(MorePanelLayout.switchHeight, 58)
        XCTAssertEqual(MorePanelLayout.gapUnderSwitch, 8)
        XCTAssertEqual(MorePanelLayout.connectionHeight, 44)
        XCTAssertEqual(MorePanelLayout.bottomSpace, 16)
        XCTAssertEqual(MorePanelLayout.deckContentHeight(panelWidth: 637), 611)
        XCTAssertEqual(MorePanelLayout.headerHeight + MorePanelLayout.deckContentHeight(panelWidth: 637), 659)
        XCTAssertEqual(659 - 459.5, 199.5, "what the panel scrolls by in the deck")
        // All ten tiles show without scrolling: the header and the grid end above the deck's bottom.
        XCTAssertLessThan(MorePanelLayout.headerHeight + MorePanelLayout.gridHeight(panelWidth: 637), 459.5)
        XCTAssertEqual(MorePanelLayout.closePull, 40)
    }

    /// E08-REQ-26: the floating panel keeps 16 pt from the screen's sides and bottom, is never
    /// wider than the deck's 637 pt, and holds the header, the tiles, a gap of 16, "Connection
    /// and screen" and 16 under it.
    func testTheFloatingPanelsSize() {
        XCTAssertEqual(MorePanelLayout.floatingMargin, 16)
        XCTAssertEqual(MorePanelLayout.floatingMaxWidth, 637)
        XCTAssertEqual(MorePanelLayout.floatingWidth(screenWidth: 669), 637, "the inner screen, upright")
        XCTAssertEqual(MorePanelLayout.floatingWidth(screenWidth: 951), 637, "the inner screen, sideways")
        XCTAssertEqual(MorePanelLayout.floatingWidth(screenWidth: 466), 434, "the cover screen")
        XCTAssertEqual(MorePanelLayout.floatingWidth(screenWidth: 0), 0)
        XCTAssertEqual(MorePanelLayout.floatingHeight(panelWidth: 637), 48 + 148 + 16 + 44 + 16)
        XCTAssertEqual(MorePanelLayout.floatingHeight(panelWidth: 434), 48 + 256 + 16 + 44 + 16)
        // It fits the cover screen, 678 pt high, with room above it.
        XCTAssertLessThan(MorePanelLayout.floatingHeight(panelWidth: 434) + MorePanelLayout.floatingMargin, 678)
        // The inner screen has five to a row, as in the deck.
        XCTAssertEqual(MorePanelLayout.columns(panelWidth: MorePanelLayout.floatingWidth(screenWidth: 669)), 5)
    }

    /// E08-REQ-01: the wording and identifiers of the panel, the Type box and the status
    /// bubble, as EXPERIENCE.md, "Checks for every control" and "Accessibility Floor", list them.
    func testTheWordingAndIdentifiers() {
        XCTAssertEqual(MoreMenu.Identifier.panel, "more-panel")
        XCTAssertEqual(MoreMenu.Identifier.done, "more-done")
        XCTAssertEqual(MoreMenu.Identifier.offline, "more-offline")
        XCTAssertEqual(MoreMenu.Identifier.connection, "more-connection")
        XCTAssertEqual(MoreMenu.Identifier.floatingButton, "picture-more")
        XCTAssertEqual(MoreMenu.Identifier.typeBox, "type-box")
        XCTAssertEqual(MoreMenu.Identifier.typeField, "type-field")
        XCTAssertEqual(MoreMenu.Identifier.typeCancel, "type-cancel")
        XCTAssertEqual(MoreMenu.Identifier.typeDone, "type-done")
        XCTAssertEqual(MoreMenu.Identifier.status, "more-status")

        XCTAssertEqual(MoreMenu.title, "More")
        XCTAssertEqual(MoreMenu.doneTitle, "Done")
        XCTAssertEqual(MoreMenu.offlineLine, "Not connected to the Mac")
        XCTAssertEqual(MoreMenu.layoutTitle, "Layout")
        XCTAssertEqual(MoreMenu.connectionTitle, "Connection and screen")
        XCTAssertEqual(MoreMenu.floatingButtonLabel, "More")
        XCTAssertEqual(MoreMenu.typeTitle, "Type for the Mac")
        XCTAssertEqual(MoreMenu.typeCancelTitle, "Cancel")
        XCTAssertEqual(MoreMenu.typeDoneTitle, "Done")
    }

    /// E08-REQ-08: the Type box is 16 pt from the screen's sides with a 44-pt header and 17-pt
    /// text, and its field shows two lines, grows to five and then scrolls.
    func testTheTypeBoxsSizes() {
        XCTAssertEqual(TypeBoxLayout.sideInset, 16)
        XCTAssertEqual(TypeBoxLayout.cornerRadius, 16)
        XCTAssertEqual(TypeBoxLayout.headerHeight, 44)
        XCTAssertEqual(TypeBoxLayout.textSize, 17)
        XCTAssertEqual(TypeBoxLayout.fewestLines, 2)
        XCTAssertEqual(TypeBoxLayout.mostLines, 5)
        XCTAssertEqual(TypeBoxLayout.closePull, 40)
        // With lines 20 pt high and 16 pt of padding: two lines for an empty field, one line
        // more for each line of text up to five, and no more after that.
        let heights = [0, 1, 2, 3, 4, 5, 6, 40].map { TypeBoxLayout.fieldHeight(lines: $0, lineHeight: 20, padding: 16) }
        XCTAssertEqual(heights, [56, 56, 56, 76, 96, 116, 116, 116])
    }
}
