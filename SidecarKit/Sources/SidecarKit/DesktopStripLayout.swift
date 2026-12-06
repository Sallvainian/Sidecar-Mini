import CoreGraphics
import Foundation

/// The desktop strip of the laptop deck: one tile per desktop of the phone's screen in a tray
/// that scrolls sideways, with the current desktop drawn as a blue tile and "Desktop N" in a
/// pill. The numbers come from the deck's design (DESIGN.md, EXPERIENCE.md "Desktop strip" and
/// `mockups/desktop-strip.html`). The phone draws the strip from them and the tests compare
/// them with the design, so the two cannot drift apart. A tap on a grey tile asks the Mac for
/// that desktop (`number(at:items:)`, `request(tapping:in:)`); the pill is not a button.
public enum DesktopStrip {
    // MARK: The design's numbers

    public static let trayHeight: CGFloat = 32
    public static let trayCornerRadius: CGFloat = 16
    /// The tray is white at this strength, with a 1-pt edge of white at `trayEdgeStrength`.
    public static let trayStrength: CGFloat = 0.06
    public static let trayEdgeStrength: CGFloat = 0.09
    /// Free room inside the tray before the first tile and after the last.
    public static let padding: CGFloat = 6
    /// Between two tiles, and between a tile and the pill.
    public static let gap: CGFloat = 6

    public static let tileSize = CGSize(width: 26, height: 18)
    public static let tileCornerRadius: CGFloat = 4
    /// A grey tile is #4A4B52 with a 1-pt edge of white at `tileEdgeStrength` and, along its
    /// top, a bar `tileBarHeight` tall of white at `tileBarStrength`.
    public static let tileColour: (red: Int, green: Int, blue: Int) = (0x4A, 0x4B, 0x52)
    public static let tileEdgeStrength: CGFloat = 0.12
    public static let tileBarHeight: CGFloat = 3
    public static let tileBarStrength: CGFloat = 0.55

    /// The pill around the current desktop: white at `pillStrength`, holding a system-blue tile
    /// with a white bar and no edge, then the label.
    public static let pillHeight: CGFloat = 26
    public static let pillCornerRadius: CGFloat = 13
    public static let pillStrength: CGFloat = 0.20
    /// Inside the pill: before its tile, between the tile and the label, and after the label.
    public static let pillLeading: CGFloat = 4
    public static let pillLabelGap: CGFloat = 6
    public static let pillTrailing: CGFloat = 9
    /// The label is white and semibold, this size in layout A's row and on the trackpad.
    public static let labelSizeInRow: CGFloat = 12.5
    public static let labelSizeOnTrackpad: CGFloat = 14

    /// While tiles are hidden past an edge of the tray, that edge fades out over this width.
    public static let fadeWidth: CGFloat = 26

    // MARK: Names

    /// The identifier the simulator check finds the tray by.
    public static let trayIdentifier = "desktop-strip"

    /// The identifier the simulator check finds a desktop by. `number` counts from 1.
    public static func identifier(number: Int) -> String { "desktop-\(number)" }

    /// What VoiceOver reads for a desktop.
    public static func label(number: Int, isCurrent: Bool) -> String {
        isCurrent ? "Desktop \(number), current" : "Desktop \(number)"
    }

    /// The words in the current desktop's pill.
    public static func pillText(number: Int) -> String { "Desktop \(number)" }

    // MARK: Places

    public struct Frames: Equatable, Sendable {
        /// The tray, in the coordinates the room was given in.
        public var tray: CGRect
        /// One rectangle per desktop, in order: a tile, or the whole pill for the current
        /// desktop. Measured from the tray's top and from the left end of everything that
        /// scrolls inside it, so the first starts `padding` in.
        public var items: [CGRect]
        /// The current desktop's tile inside its pill, measured as `items`. Nil when no desktop
        /// is current.
        public var currentTile: CGRect?
        /// The "Desktop N" label inside the pill, measured as `items`. Nil when no desktop is
        /// current.
        public var label: CGRect?
        /// How wide everything that scrolls is, with the padding at both ends. Wider than the
        /// tray means the strip scrolls.
        public var contentWidth: CGFloat
    }

    /// Where the strip goes in `room`, the place a deck layout keeps for the desktops.
    /// `labelWidth` is how wide the pill's words are in the label's font.
    ///
    /// The tray is as wide as its tiles, or as the room when they do not fit, and centred in
    /// the room sideways. In a room at least as tall as the tray (layout A's row) it is centred
    /// in the height too; in a lower room (the top of the trackpad) its top is the room's top.
    /// Nil when the list is empty, or when the room is narrower than the widest thing in it
    /// (the pill, or one tile) with the padding on both sides.
    public static func frames(list: DesktopList, room: CGRect, labelWidth: CGFloat) -> Frames? {
        guard !list.ids.isEmpty else { return nil }
        let current = list.currentNumber
        let tileTop = (trayHeight - tileSize.height) / 2
        let pillTop = (trayHeight - pillHeight) / 2
        var items: [CGRect] = []
        var currentTile: CGRect?
        var label: CGRect?
        var x = padding
        var widest: CGFloat = 0
        for number in 1...list.ids.count {
            let item: CGRect
            if number == current {
                let tile = CGRect(x: x + pillLeading, y: tileTop, width: tileSize.width, height: tileSize.height)
                let words = CGRect(x: tile.maxX + pillLabelGap, y: pillTop, width: max(0, labelWidth), height: pillHeight)
                item = CGRect(x: x, y: pillTop, width: words.maxX + pillTrailing - x, height: pillHeight)
                currentTile = tile
                label = words
            } else {
                item = CGRect(x: x, y: tileTop, width: tileSize.width, height: tileSize.height)
            }
            items.append(item)
            widest = max(widest, item.width)
            x = item.maxX + gap
        }
        let contentWidth = x - gap + padding
        guard room.width >= widest + padding * 2 else { return nil }
        let width = min(contentWidth, room.width)
        let top = room.height >= trayHeight ? room.midY - trayHeight / 2 : room.minY
        return Frames(tray: CGRect(x: room.midX - width / 2, y: top, width: width, height: trayHeight),
                      items: items, currentTile: currentTile, label: label, contentWidth: contentWidth)
    }

    // MARK: Taps

    /// Which desktop a tap means, counted from 1: the one whose rectangle is nearest `x`.
    /// `x` and `items` (`Frames.items`) are both measured from the left end of everything that
    /// scrolls, so `x` already includes how far the strip is scrolled.
    ///
    /// Only `x` counts: a desktop's touch area is as tall as the strip. Sideways it is the tile
    /// or pill plus half the gap on each side, and the padding at either end belongs to the
    /// first and last desktop, so every `x` means some desktop. Exactly halfway between two,
    /// it means the one on the right. Nil when there is no desktop, or `x` is not a finite
    /// number.
    public static func number(at x: CGFloat, items: [CGRect]) -> Int? {
        guard x.isFinite else { return nil }
        var nearest: (number: Int, distance: CGFloat)?
        for (index, item) in items.enumerated() {
            let distance = max(item.minX - x, x - item.maxX, 0)
            if nearest.map({ distance <= $0.distance }) ?? true { nearest = (index + 1, distance) }
        }
        return nearest?.number
    }

    /// What a tap on desktop `number` (counted from 1) asks the Mac: for that desktop, by its
    /// id. Nil, so nothing is sent, for the current desktop, whose pill is not a button, and
    /// for a number the list does not have.
    public static func request(tapping number: Int, in list: DesktopList) -> DesktopRequest? {
        guard number >= 1, number <= list.ids.count, number != list.currentNumber else { return nil }
        return DesktopRequest(id: list.ids[number - 1])
    }

    // MARK: Scrolling

    /// How far the strip is scrolled to show `item` (the current desktop's pill, measured as
    /// `Frames.items`), starting from the scroll position `current`. `viewport` is the tray's
    /// width and `content` the width of everything that scrolls.
    ///
    /// The answer puts the whole item inside the tray and clear of an edge that fades, moving
    /// the strip no further than that takes: a pill already in clear view stays where it is. It
    /// never leaves the scroll range. A tray too narrow to clear both fades gets the item in
    /// its middle.
    public static func offset(showing item: CGRect, from current: CGFloat, viewport: CGFloat, content: CGFloat) -> CGFloat {
        let furthest = max(0, content - viewport)
        // Scrolled at least this far, the item's right end clears the right fade; at most that
        // far, its left end clears the left fade.
        let least = item.maxX - viewport + fadeWidth
        let most = item.minX - fadeWidth
        let wanted = least > most ? item.midX - viewport / 2 : min(max(current, least), most)
        // At either end of the range that edge does not fade, so stopping there is clear too.
        return min(max(wanted, 0), furthest)
    }

    public struct Fades: Equatable, Sendable {
        public var left: Bool
        public var right: Bool

        public init(left: Bool, right: Bool) {
            self.left = left
            self.right = right
        }
    }

    /// Which edges of the tray fade at the scroll position `offset`: each one past which part
    /// of a tile is hidden. Scrolled only into the padding, nothing of a tile is hidden, and
    /// when everything fits nothing ever is.
    public static func fades(offset: CGFloat, viewport: CGFloat, content: CGFloat) -> Fades {
        guard content > viewport else { return Fades(left: false, right: false) }
        return Fades(left: offset > padding, right: content - viewport - offset > padding)
    }
}
