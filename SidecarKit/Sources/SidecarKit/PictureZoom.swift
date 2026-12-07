import CoreGraphics
import Foundation

/// How far the phone has magnified the Mac's picture, and which part of it shows.
///
/// The phone magnifies the picture it already has: the Mac is told nothing and its display
/// stays as it is. The deck's zoom out and zoom in buttons step through five levels, and
/// while magnified the phone shows only a part of the picture, "the view".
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
    /// is "off" changes nothing. The middle of the view stays where it was, moved only as far
    /// as keeping the view inside the picture needs.
    public mutating func step(_ button: ZoomButton) {
        guard !isOff(button), let index = Self.levels.firstIndex(of: level) else { return }
        level = Self.levels[button == .zoomIn ? index + 1 : index - 1]
        middle = held(middle)
    }

    /// Puts `point` in the middle of the view, or as near to it as the picture's edges allow.
    /// A point that is no number changes nothing.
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
