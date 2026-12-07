import CoreGraphics
import Foundation

/// How far the phone has magnified the Mac's picture, and which part of it shows.
///
/// The phone magnifies the picture it already has: the Mac is told nothing and its display
/// stays as it is. The deck's zoom out and zoom in buttons step through five levels, and
/// while magnified the phone shows only a part of the picture, "the view".
///
/// The view follows the Mac's pointer, which the Mac reports (`PointerPosition`, message code
/// 19): a step puts the pointer in the middle of the view (`step`), and a pointer that leaves
/// the view moves the view after it (`follow`). With no position reported, as from an older
/// Mac, or with the pointer off the picture, a step keeps the middle and nothing follows.
///
/// Places are shares: a fraction of the width and of the height, 0 at the left or top edge and
/// 1 at the right or bottom. They are shares of the stream view as it is at 1x, which is the
/// picture whenever the Mac's display has the view's size, the steady state.
///
/// The phone's stream view draws and maps touches from this (`Phone/StreamView.swift`); the
/// tests run the arithmetic without a phone.
public struct PictureZoom: Equatable, Sendable {
    /// The five levels, smallest first. 1 is the picture as it arrives.
    public static let levels: [CGFloat] = [1, 1.5, 2, 3, 4]
    /// How far inside the view's edge `follow` puts a pointer that crossed it, as a share of
    /// the view: an eighth. With none the pointer would sit exactly on the right or bottom
    /// edge, and its arrow, drawn right and down from that point, would be out of sight.
    public static let pointerMargin: CGFloat = 0.125
    /// How far outside the view a place still counts as shown, as a share of the picture: room
    /// for the rounding of a position that is exactly on an edge.
    private static let edgeSlack: CGFloat = 0.000001

    /// How many times larger the picture is drawn: one of `levels`.
    public private(set) var level: CGFloat = 1
    /// The place in the middle of the view. It is kept far enough from every edge for the view
    /// to stay inside the picture: between `0.5 / level` and `1 − 0.5 / level` each way, which
    /// at 1x leaves only the picture's own middle.
    public private(set) var middle = CGPoint(x: 0.5, y: 0.5)

    public init() {}

    /// The part that shows: the whole (0, 0, 1, 1) at 1x, a quarter of the width and of the
    /// height at 4x. It never reaches outside (0, 0, 1, 1).
    public var visible: CGRect {
        CGRect(x: middle.x - 0.5 / level, y: middle.y - 0.5 / level, width: 1 / level, height: 1 / level)
    }

    /// Whether a button has nothing to do and is drawn "off": zoom out at 1x, zoom in at 4x.
    public func isOff(_ button: ZoomButton) -> Bool {
        switch button {
        case .zoomOut: level == Self.levels.first
        case .zoomIn: level == Self.levels.last
        }
    }

    /// One step: zoom in to the next higher level, zoom out to the next lower. A button that
    /// is "off" changes nothing.
    ///
    /// `pointer` is where the Mac last said its pointer is. When it is in the picture it is put
    /// in the middle of the view, or as near to it as the picture's edges allow, so the step
    /// shows what the pointer is on with room around it. With no pointer (nil: the Mac has
    /// reported none) or one that is off the picture, the middle of the view stays where it
    /// was, moved only as far as keeping the view inside the picture needs.
    public mutating func step(_ button: ZoomButton, pointer: PointerPosition? = nil) {
        guard !isOff(button), let index = Self.levels.firstIndex(of: level) else { return }
        level = Self.levels[button == .zoomIn ? index + 1 : index - 1]
        middle = held(pointer?.place ?? middle)
    }

    /// Whether `place`, a share of the picture, is in the view, its edges included.
    public func shows(_ place: CGPoint) -> Bool {
        let shown = visible, slack = Self.edgeSlack
        return place.x >= shown.minX - slack && place.x <= shown.maxX + slack
            && place.y >= shown.minY - slack && place.y <= shown.maxY + slack
    }

    /// The Mac's pointer moved to `pointer`: the view moves only when the pointer is outside
    /// it. A pointer that is off the picture, as on another Mac screen, and one anywhere in the
    /// view, changes nothing; at 1x that is every pointer.
    ///
    /// Otherwise the view moves the least that puts the pointer `pointerMargin` of the view
    /// inside the edge it crossed, across, down or both, and stays inside the picture, so at
    /// the picture's own edge the pointer ends nearer the view's edge than that or on it. The
    /// way the pointer did not leave the view, the view does not move.
    public mutating func follow(_ pointer: PointerPosition) {
        guard let place = pointer.place, !shows(place) else { return }
        let shown = visible, slack = Self.edgeSlack
        let reach = 0.5 / level, margin = Self.pointerMargin / level
        var target = middle
        if place.x < shown.minX - slack {
            target.x = place.x - margin + reach
        } else if place.x > shown.maxX + slack {
            target.x = place.x + margin - reach
        }
        if place.y < shown.minY - slack {
            target.y = place.y - margin + reach
        } else if place.y > shown.maxY + slack {
            target.y = place.y + margin - reach
        }
        middle = held(target)
    }

    /// Puts `point`, a share of the picture, in the middle of the view, or as near to it as
    /// the picture's edges allow, at the level as it is: what a step does with the Mac's
    /// pointer. A point that is no number changes nothing.
    public mutating func centre(on point: CGPoint) {
        guard point.x.isFinite, point.y.isFinite else { return }
        middle = held(point)
    }

    /// Back to 1x with the whole picture showing.
    public mutating func reset() {
        self = PictureZoom()
    }

    /// Where a rectangle of the view at 1x is drawn now. `view` is the stream view's own
    /// rectangle, which never changes with the level; `rect` is in the same coordinates.
    /// `magnified(view, in: view)` is where the whole picture layer goes: `level` times the
    /// view's size, placed so that `visible` fills the view.
    public func magnified(_ rect: CGRect, in view: CGRect) -> CGRect {
        let shown = visible
        return CGRect(x: view.minX + (rect.minX - view.minX - shown.minX * view.width) * level,
                      y: view.minY + (rect.minY - view.minY - shown.minY * view.height) * level,
                      width: rect.width * level, height: rect.height * level)
    }

    /// The place in the Mac's picture that is under a finger at `point`, as a share of the
    /// picture. `view` is the stream view's rectangle and `picture` where the picture lies in
    /// it at 1x (`VideoSink.videoRect(in:)`), which must not be empty. One finger and the
    /// midpoint of two go through this same mapping.
    ///
    /// Two steps: the point of the view at 1x that is drawn under the finger now, then the
    /// share of the picture that point is. At 1x the first step changes nothing, so the answer
    /// is `(point − picture.origin) / picture.size`, exactly as before there was a zoom.
    public func picturePoint(under point: CGPoint, view: CGRect, picture: CGRect) -> CGPoint {
        var unmagnified = point
        if level != 1 {
            let shown = visible
            unmagnified = CGPoint(x: view.minX + shown.minX * view.width + (point.x - view.minX) / level,
                                  y: view.minY + shown.minY * view.height + (point.y - view.minY) / level)
        }
        return CGPoint(x: (unmagnified.x - picture.minX) / picture.width,
                       y: (unmagnified.y - picture.minY) / picture.height)
    }

    /// `point` moved only as far as it must to keep the view inside (0, 0, 1, 1) at this level.
    private func held(_ point: CGPoint) -> CGPoint {
        let reach = 0.5 / level
        return CGPoint(x: min(max(point.x, reach), 1 - reach), y: min(max(point.y, reach), 1 - reach))
    }
}

/// What the phone app's stream view reports to the simulator check, as one line of text in its
/// accessibility value: `pointer=0.25000,0.75000;view=0.20833,0.20833,0.54167,0.54167;`.
///
/// `pointer` is the last position the Mac reported, across then down, or `none` before any.
/// `view` is the part of the picture that shows, as its left, top, right and bottom edges, all
/// shares of the picture. The phone app writes the line, in simulator builds only, and the test
/// reads it: the stand-in Mac sends no picture, so this is the only way to see the view move.
public struct ZoomReading: Equatable {
    /// Where the Mac last said its pointer is; nil until it has.
    public var pointer: PointerPosition?
    /// The part of the picture that shows (`PictureZoom.visible`).
    public var view: CGRect

    public init(pointer: PointerPosition?, view: CGRect) {
        self.pointer = pointer
        self.view = view
    }

    /// The line: every number with five digits after the point.
    public var line: String {
        func digits(_ value: Double) -> String { String(format: "%.5f", value) }
        let pointer = pointer.map { "\(digits(Double($0.x))),\(digits(Double($0.y)))" } ?? "none"
        let edges = [view.minX, view.minY, view.maxX, view.maxY].map { digits(Double($0)) }.joined(separator: ",")
        return "pointer=\(pointer);view=\(edges);"
    }

    /// Reads a line back. Nil when a part is missing or is not what `line` writes.
    public init?(line: String) {
        var parts: [String: String] = [:]
        for part in line.split(separator: ";") {
            guard let equals = part.firstIndex(of: "=") else { return nil }
            parts[String(part[..<equals])] = String(part[part.index(after: equals)...])
        }
        guard parts.count == 2, let pointerText = parts["pointer"], let viewText = parts["view"] else { return nil }
        /// `count` numbers with commas between them, and nothing else.
        func numbers(_ text: String, count: Int) -> [Double]? {
            let fields = text.split(separator: ",", omittingEmptySubsequences: false)
            let numbers = fields.compactMap { Double($0) }.filter(\.isFinite)
            return fields.count == count && numbers.count == count ? numbers : nil
        }
        var pointer: PointerPosition?
        if pointerText != "none" {
            guard let place = numbers(pointerText, count: 2) else { return nil }
            let x = Float(place[0]), y = Float(place[1])
            guard x.isFinite, y.isFinite else { return nil }
            pointer = PointerPosition(x: x, y: y)
        }
        guard let edges = numbers(viewText, count: 4), edges[2] >= edges[0], edges[3] >= edges[1] else { return nil }
        self.init(pointer: pointer,
                  view: CGRect(x: edges[0], y: edges[1], width: edges[2] - edges[0], height: edges[3] - edges[1]))
    }
}
