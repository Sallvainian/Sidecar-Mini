import CoreGraphics
import Foundation

/// Where each Mac screen sits in the one picture the phone shows while All Displays is the
/// choice: every screen placed as macOS arranges them, all scaled by one number so that each
/// fits whole inside the picture, and the group of them in the picture's middle. What is left
/// over around and between the screens stays black.
///
/// The Mac app draws the picture from this and sends each touch on the picture to the screen
/// under the finger with it, so the two cannot drift apart. Because one scale and one shift
/// place every screen, a point of the picture maps straight back to a point on the Mac.
///
/// It calls nothing itself: the Mac app hands it the screens' frames as macOS reports them, and
/// the tests hand it frames written out by hand, so they need no Mac.
public struct AllDisplaysLayout: Equatable, Sendable {
    public struct Screen: Equatable, Sendable {
        /// macOS's number for the screen.
        public var id: UInt32
        /// The screen on the Mac, in global screen points, as CoreGraphics reports it.
        public var frame: CGRect
        /// The screen in the picture, in the picture area's own units from its top left corner.
        public var rect: CGRect
    }

    /// A point of the picture, found on a screen.
    public struct Place: Equatable, Sendable {
        /// The screen under the point.
        public var screen: UInt32
        /// The matching point on the Mac, in global screen points, inside that screen's frame.
        public var point: CGPoint
    }

    /// One rectangle for each screen, in the order the frames were given. Empty with no
    /// frames, and with a picture area that has no width or no height.
    public let screens: [Screen]
    /// The size of the picture the screens are laid out in.
    public let pictureArea: CGSize
    /// How many of the picture area's units one Mac point takes, the same for every screen and
    /// both ways; 0 while there are no rectangles.
    public let scale: CGFloat
    /// The part of the Mac the whole picture stands for, in global screen points: the smallest
    /// rectangle around every screen, widened by the black margins on either side of it.
    public let shownArea: CGRect

    /// Lays out the screens with these `frames` (global screen points) in a picture of
    /// `pictureArea`. The scale is the smaller of the area's width over the width of all the
    /// screens together and the same for the heights, so the group touches two opposite edges
    /// of the area and is centred between the other two. A frame with no width or height is
    /// left out.
    public init(frames: [(id: UInt32, frame: CGRect)], pictureArea: CGSize) {
        self.pictureArea = pictureArea
        let frames = frames.filter { Self.isUsable($0.frame) }
        let together = Self.union(of: frames.map(\.frame))
        guard let together, pictureArea.width > 0, pictureArea.height > 0,
              pictureArea.width.isFinite, pictureArea.height.isFinite else {
            screens = []
            scale = 0
            shownArea = .zero
            return
        }
        let scale = min(pictureArea.width / together.width, pictureArea.height / together.height)
        let shiftX = (pictureArea.width - together.width * scale) / 2
        let shiftY = (pictureArea.height - together.height * scale) / 2
        self.scale = scale
        screens = frames.map { entry in
            Screen(id: entry.id, frame: entry.frame,
                   rect: CGRect(x: (entry.frame.minX - together.minX) * scale + shiftX,
                                y: (entry.frame.minY - together.minY) * scale + shiftY,
                                width: entry.frame.width * scale, height: entry.frame.height * scale))
        }
        shownArea = CGRect(x: together.minX - shiftX / scale, y: together.minY - shiftY / scale,
                           width: pictureArea.width / scale, height: pictureArea.height / scale)
    }

    /// The layout of the Displays sheet's small picture of all screens together: the same
    /// arrangement in a picture the shape of all the screens together, its longer side
    /// `DisplayPicture.longestSide` pixels at most, so nothing but the gaps between the
    /// screens is black.
    public static func sheetPicture(frames: [(id: UInt32, frame: CGRect)]) -> AllDisplaysLayout {
        guard let together = union(of: frames.map(\.frame).filter(isUsable)),
              together.width < CGFloat(Int32.max), together.height < CGFloat(Int32.max) else {
            return AllDisplaysLayout(frames: [], pictureArea: .zero)
        }
        let size = DisplayPicture.size(forWidth: Int(together.width.rounded()), height: Int(together.height.rounded()))
        return AllDisplaysLayout(frames: frames, pictureArea: CGSize(width: size.width, height: size.height))
    }

    /// Where a touch on the picture lands, wherever on the Mac that is: on a screen, in a gap
    /// between screens or in the margin around them. `event.x` and `event.y` are 0…1 across
    /// the picture; a value outside that counts as the nearest edge.
    public func macPoint(of event: PointerEvent) -> CGPoint {
        PointerMath.location(of: event, in: shownArea)
    }

    /// The screen under a touch on the picture, and the matching point on that screen. Nil
    /// when the touch is on no screen: in the margin around the screens, in a gap beside a
    /// screen that is shorter or narrower than its neighbour, or outside the picture (`x` or
    /// `y` outside 0…1).
    ///
    /// A screen's left and top edges belong to it and its right and bottom edges do not, as
    /// `CGRect.contains` has it, so a point exactly on the edge two screens share belongs to
    /// one of them only.
    public func place(of event: PointerEvent) -> Place? {
        guard (0...1).contains(event.x), (0...1).contains(event.y) else { return nil }
        let point = macPoint(of: event)
        guard let screen = screens.first(where: { $0.frame.contains(point) }) else { return nil }
        return Place(screen: screen.id, point: point)
    }

    /// The point on a screen nearest to a touch that is on none: where a drag that began on a
    /// screen goes on, and ends, once the finger has left the screens.
    public func nearestPoint(to event: PointerEvent) -> CGPoint {
        PointerMath.clampToDisplays(macPoint(of: event), displays: screens.map(\.frame))
    }

    /// The layout as the Mac sends it to the phone (code 18): each screen's rectangle as
    /// shares of the picture's width and height.
    public var report: DisplayLayoutReport {
        DisplayLayoutReport(choice: .all, screens: screens.map {
            DisplayLayoutReport.Screen(id: $0.id,
                                       x: Double($0.rect.minX / pictureArea.width), y: Double($0.rect.minY / pictureArea.height),
                                       width: Double($0.rect.width / pictureArea.width),
                                       height: Double($0.rect.height / pictureArea.height))
        })
    }

    private static func isUsable(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.width > 0 && frame.height > 0
            && frame.minX.isFinite && frame.minY.isFinite && frame.width.isFinite && frame.height.isFinite
    }

    /// The smallest rectangle around every frame; nil with no frames.
    private static func union(of frames: [CGRect]) -> CGRect? {
        guard let first = frames.first else { return nil }
        return frames.dropFirst().reduce(first) { $0.union($1) }
    }
}

/// Decides, while the phone shows every Mac screen in one picture, which of the phone's touches
/// on that picture are passed on to the Mac, and where on the Mac each lands.
///
/// A touch that begins on a screen is that screen's: its press lands at the matching point,
/// and when the finger then slides off the screens, into a gap or the margin, its moves and its
/// release go to the nearest point that is on a screen. So the release is always passed on and
/// the Mac is never left with a mouse button held. A touch that begins on no screen is
/// ignored whole, up to and including its release.
///
/// A scroll is passed on unless it starts on no screen. The Mac scrolls whatever is under its
/// pointer, and a scroll that starts in a gap has moved no pointer, so it would scroll the wrong
/// thing. The phone says where a scroll on the picture starts by sending the pointer's place
/// first; a scroll on the deck's trackpad sends none and is always passed on, as it was before
/// All Displays: the Mac's pointer is on a screen whenever no touch on the picture says otherwise.
/// The phone does not say when a scroll on the picture is over, and the trackpad's scrolls look
/// the same as the picture's, so a scroll that started on no screen counts as over once no
/// scroll has arrived for `scrollPause`: the next one is the trackpad's, or says where it
/// starts with a place of its own (`passesScroll(at:)`).
///
/// It posts nothing itself: the Mac app asks it about each event, and the tests feed it events
/// written out by hand.
public struct AllDisplaysTouchRule {
    /// Where the screens are in the picture. The Mac app sets it anew when the screens change;
    /// a touch in progress goes on by the new layout.
    public var layout: AllDisplaysLayout
    /// Whether the touch in progress began on a screen; nil while no finger is down.
    private var beganOnScreen: Bool?
    /// Whether a scroll is passed on now. It is not from the moment the pointer is put on no
    /// screen, as two fingers do when they start a scroll in a gap, until the pointer is put on
    /// a screen, a touch ends, the trackpad is used or the scrolls pause (`passesScroll(at:)`).
    public private(set) var passesScroll = true {
        // Whatever set it, the scrolls held back before are another scroll's.
        didSet { lastHeldScroll = nil }
    }
    /// When the last scroll was held back, on the caller's clock; nil while none has been since
    /// `passesScroll` was last set.
    private var lastHeldScroll: TimeInterval?

    /// How long no scroll must arrive, in seconds, for a scroll that started on no screen to
    /// count as over: longer than the gaps between the steps of one scroll, shorter than it
    /// takes to move two fingers from the picture to the trackpad.
    public static let scrollPause: TimeInterval = 0.3

    /// Whether the scroll that arrives at `now` is passed on; `now` is in seconds on any clock
    /// that only runs forward. Each scroll must be asked about once, in order. A scroll that
    /// started on no screen is held back step by step, and the first scroll more than
    /// `scrollPause` after the last step held back is passed on, and so are those after it.
    public mutating func passesScroll(at now: TimeInterval) -> Bool {
        guard !passesScroll else { return true }
        if let last = lastHeldScroll, now - last > Self.scrollPause {
            passesScroll = true
            return true
        }
        lastHeldScroll = now
        return false
    }

    /// `pressInProgress`: a press already reached the Mac before this rule took over, as when
    /// All Displays starts while a finger is down. Its moves and its release are then passed on
    /// like those of a touch that began on a screen.
    public init(layout: AllDisplaysLayout, pressInProgress: Bool = false) {
        self.layout = layout
        beganOnScreen = pressInProgress ? true : nil
    }

    /// The deck's trackpad moved the Mac's pointer or clicked. The pointer is on a screen, so
    /// the scroll that follows is passed on, wherever the picture was last touched.
    public mutating func trackpadUsed() {
        passesScroll = true
    }

    /// Where on the Mac a pointer event lands, in global screen points, or nil for "pass
    /// nothing on". Each event of a touch must be asked about once, in order.
    public mutating func point(for event: PointerEvent) -> CGPoint? {
        let place = layout.place(of: event)
        switch event.phase {
        case .down:
            beganOnScreen = place != nil
            passesScroll = place != nil
            return place?.point
        case .hover, .drag:
            guard let beganOnScreen else {
                // No finger is down: the pointer follows only while it is on a screen.
                if event.phase == .hover { passesScroll = place != nil }
                return place?.point
            }
            return beganOnScreen ? place?.point ?? layout.nearestPoint(to: event) : nil
        case .up:
            defer { beganOnScreen = nil }
            // The touch is over. A scroll that follows comes from the trackpad, or starts on
            // the picture and says where with a hover of its own.
            passesScroll = true
            // A release with no press before it has nothing to release.
            guard beganOnScreen == true else { return nil }
            return place?.point ?? layout.nearestPoint(to: event)
        }
    }
}
