import SidecarKit
import UIKit

/// The desktop strip: the desktops of the screen this phone shows, one tile each in the Mac's
/// order, in a tray. The current desktop is a blue tile with "Desktop N" in a pill; the others
/// are grey tiles with no number. More tiles than fit scroll sideways under a finger, the tray
/// fades at an edge past which tiles are hidden, and the strip scrolls by itself to keep the
/// current desktop in view when it changes.
///
/// Every size and place comes from `DesktopStrip` in SidecarKit, which the tests compare with
/// the design. The view that holds the strip sets `list` and then calls `layOut`: layout A's
/// row, or the trackpad in layout A with the extra keys open and in layouts B and C.
///
/// A touch that starts on the strip is the strip's until it lifts. One that slides scrolls the
/// tiles and sends the Mac nothing. One that lifts without sliding is a tap: on a grey tile, or
/// in the gap beside, above or below it, it asks the Mac for that desktop (`onRequest`), with a
/// light vibration; on the current desktop's pill it does nothing. Which desktop a tap means is
/// `DesktopStrip`'s rule too. A tap draws nothing new: the pill moves only when the Mac
/// reports another current desktop, so a switch that fails leaves the strip telling the truth.
final class DesktopStripView: UIView, UIScrollViewDelegate {
    /// Where the strip is drawn, which decides the size of the pill's words.
    enum Home {
        case row, trackpad
    }

    /// The desktops the Mac reported; nil until it has, and then nothing is drawn.
    var list: DesktopList? {
        didSet {
            guard list != oldValue else { return }
            // Another desktop became current, or there is one for the first time.
            if list?.currentNumber != oldValue?.currentNumber { bringsCurrentIntoView = true }
        }
    }

    /// A grey tile was tapped: the request to send the Mac. It carries the desktop's own id.
    var onRequest: ((DesktopRequest) -> Void)?

    private let home: Home
    /// The rounded tray as drawn. It clips the tiles and fades at its edges.
    private let tray = UIView()
    private let scroll = UIScrollView()
    private var items: [DesktopItemView] = []
    /// The list as last drawn, with each desktop's rectangle in what scrolls: what a tap is
    /// read against. Nil while nothing shows.
    private var drawn: (list: DesktopList, items: [CGRect])?
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private let fade = CAGradientLayer()
    private var shownFades = DesktopStrip.Fades(left: false, right: false)
    /// Set when the current desktop's number changes and while the strip is hidden: the next
    /// layout scrolls the pill into view. Otherwise the strip stays where the user left it.
    private var bringsCurrentIntoView = true

    init(home: Home) {
        self.home = home
        super.init(frame: .zero)
        isHidden = true
        tray.backgroundColor = UIColor(white: 1, alpha: DesktopStrip.trayStrength)
        tray.layer.cornerRadius = DesktopStrip.trayCornerRadius
        tray.layer.borderColor = UIColor(white: 1, alpha: DesktopStrip.trayEdgeStrength).cgColor
        tray.layer.borderWidth = 1
        tray.layer.masksToBounds = true
        // Lets the simulator check find the tray; VoiceOver reads the tiles, not the tray.
        tray.accessibilityIdentifier = DesktopStrip.trayIdentifier
        addSubview(tray)

        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.scrollsToTop = false
        scroll.delegate = self
        tray.addSubview(scroll)
        // Every touch on the strip goes to the scrolling view (`hitTest`), so a tap anywhere in
        // the strip's height is seen here. A finger that slides scrolls instead and is no tap.
        scroll.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))

        fade.startPoint = CGPoint(x: 0, y: 0.5)
        fade.endPoint = CGPoint(x: 1, y: 0.5)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private var labelFont: UIFont {
        .systemFont(ofSize: home == .row ? DesktopStrip.labelSizeInRow : DesktopStrip.labelSizeOnTrackpad, weight: .semibold)
    }

    /// How wide the pill's words are, in whole points.
    private func labelWidth(for list: DesktopList) -> CGFloat {
        guard let number = list.currentNumber else { return 0 }
        let words = DesktopStrip.pillText(number: number) as NSString
        return words.size(withAttributes: [.font: labelFont]).width.rounded(.up)
    }

    /// Places the strip in `room`, the place the deck keeps for the desktops, given in the
    /// coordinates of the view that holds the strip. The strip takes touches from `top` down to
    /// `bottom` (or to the tray's bottom when nil) and only as wide as the tray, so the rest of
    /// the room stays what it was. With no room, no list or a room too narrow, nothing shows
    /// and nothing takes a touch.
    func layOut(in room: CGRect?, top: CGFloat, bottom: CGFloat?) {
        guard let list, let room,
              let frames = DesktopStrip.frames(list: list, room: room, labelWidth: labelWidth(for: list)) else {
            isHidden = true
            bringsCurrentIntoView = true
            drawn = nil
            return
        }
        drawn = (list, frames.items)
        let wasHidden = isHidden
        isHidden = false
        // On a whole pixel sideways, so the tiles' edges are sharp.
        let scale = max(1, traitCollection.displayScale)
        let left = (frames.tray.minX * scale).rounded() / scale
        frame = CGRect(x: left, y: top, width: frames.tray.width, height: max(0, (bottom ?? frames.tray.maxY) - top))
        tray.frame = CGRect(x: 0, y: frames.tray.minY - top, width: frames.tray.width, height: frames.tray.height)
        scroll.frame = tray.bounds
        scroll.contentSize = CGSize(width: frames.contentWidth, height: frames.tray.height)

        // One view per desktop, kept from one list to the next.
        while items.count > frames.items.count { items.removeLast().removeFromSuperview() }
        while items.count < frames.items.count {
            let item = DesktopItemView()
            items.append(item)
            scroll.addSubview(item)
        }
        let current = list.currentNumber
        for (index, item) in items.enumerated() {
            let place = frames.items[index]
            item.frame = place
            if index + 1 == current, let tile = frames.currentTile, let words = frames.label {
                item.show(number: index + 1, tile: tile.offsetBy(dx: -place.minX, dy: -place.minY),
                          words: words.offsetBy(dx: -place.minX, dy: -place.minY), font: labelFont)
            } else {
                item.show(number: index + 1)
            }
        }

        // Where the strip is scrolled to. It is moved only to bring a new current desktop into
        // view, or back into range when the list got shorter.
        let viewport = frames.tray.width
        let furthest = max(0, frames.contentWidth - viewport)
        let now = scroll.contentOffset.x
        var wanted = now > furthest ? furthest : now
        if bringsCurrentIntoView, let current {
            wanted = DesktopStrip.offset(showing: frames.items[current - 1], from: min(max(now, 0), furthest),
                                         viewport: viewport, content: frames.contentWidth)
        }
        bringsCurrentIntoView = false
        if wanted != now {
            // A strip already on screen slides there; one that is just appearing starts there.
            let slides = !wasHidden && window != nil && !UIAccessibility.isReduceMotionEnabled
            scroll.setContentOffset(CGPoint(x: wanted, y: 0), animated: slides)
        }
        updateFade()
    }

    /// Fades the tray out over 26 pt at each edge past which tiles are hidden.
    private func updateFade() {
        let fades = DesktopStrip.fades(offset: scroll.contentOffset.x, viewport: scroll.bounds.width,
                                       content: scroll.contentSize.width)
        guard fades != shownFades || fade.frame != tray.bounds else { return }
        shownFades = fades
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fade.frame = tray.bounds
        if fades.left || fades.right {
            let solid = UIColor.black.cgColor, gone = UIColor.black.withAlphaComponent(0).cgColor
            let share = tray.bounds.width > 0 ? min(0.5, DesktopStrip.fadeWidth / tray.bounds.width) : 0
            fade.colors = [fades.left ? gone : solid, solid, solid, fades.right ? gone : solid]
            fade.locations = [0, NSNumber(value: Double(share)), NSNumber(value: Double(1 - share)), 1]
            tray.layer.mask = fade
        } else {
            tray.layer.mask = nil
        }
        CATransaction.commit()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateFade()
    }

    /// A finger lifted from the strip without sliding. The tap's place sideways, measured in
    /// what scrolls, says which desktop it means; a grey tile's desktop is asked for, by its id,
    /// and the current desktop's pill is not a button. A latched ⌘, ⌥, ⌃ or ⇧ is neither sent
    /// nor used up.
    @objc private func tapped(_ tap: UITapGestureRecognizer) {
        guard tap.state == .ended, !isHidden, let drawn,
              let number = DesktopStrip.number(at: tap.location(in: scroll).x, items: drawn.items),
              let request = DesktopStrip.request(tapping: number, in: drawn.list) else { return }
        haptics.impactOccurred(intensity: 0.6)
        onRequest?(request)
    }

    /// Every touch on the strip goes to the scrolling view, also one in the gap above or below
    /// the tray, so a slide that starts there scrolls the tiles and a tap there counts for the
    /// tile it is nearest. The tiles take no touch of their own.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard !isHidden, self.point(inside: point, with: event) else { return nil }
        return scroll
    }
}

/// One desktop in the strip: a grey tile, which is a button, or, for the current desktop, the
/// pill with a blue tile and "Desktop N", which is not. A tile is a small screen with a bar
/// along its top.
private final class DesktopItemView: UIView {
    private let tile = UIView()
    private let bar = UIView()
    private let words = UILabel()

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        tile.layer.cornerRadius = DesktopStrip.tileCornerRadius
        tile.layer.masksToBounds = true
        tile.layer.borderColor = UIColor(white: 1, alpha: DesktopStrip.tileEdgeStrength).cgColor
        tile.addSubview(bar)
        addSubview(tile)
        words.textColor = .white
        words.isHidden = true
        addSubview(words)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// A desktop that is not the current one: a grey tile that fills the view, with no number.
    /// Tapping it asks the Mac for that desktop; the strip sees the tap, not this view.
    func show(number: Int) {
        backgroundColor = .clear
        layer.cornerRadius = 0
        let grey = DesktopStrip.tileColour
        tile.backgroundColor = UIColor(red: CGFloat(grey.red) / 255, green: CGFloat(grey.green) / 255,
                                       blue: CGFloat(grey.blue) / 255, alpha: 1)
        tile.layer.borderWidth = 1
        bar.backgroundColor = UIColor(white: 1, alpha: DesktopStrip.tileBarStrength)
        words.isHidden = true
        place(tile: bounds)
        accessibilityIdentifier = DesktopStrip.identifier(number: number)
        accessibilityLabel = DesktopStrip.label(number: number, isCurrent: false)
        accessibilityTraits = .button
    }

    /// The current desktop: the view is the pill, with a blue tile at `tile` and the words
    /// "Desktop N" at `words`, both measured from the pill's corner. The pill is not a button.
    func show(number: Int, tile place: CGRect, words wordsPlace: CGRect, font: UIFont) {
        backgroundColor = UIColor(white: 1, alpha: DesktopStrip.pillStrength)
        layer.cornerRadius = DesktopStrip.pillCornerRadius
        tile.backgroundColor = .systemBlue
        tile.layer.borderWidth = 0
        bar.backgroundColor = .white
        words.isHidden = false
        words.font = font
        words.text = DesktopStrip.pillText(number: number)
        words.frame = wordsPlace
        self.place(tile: place)
        accessibilityIdentifier = DesktopStrip.identifier(number: number)
        accessibilityLabel = DesktopStrip.label(number: number, isCurrent: true)
        accessibilityTraits = .staticText
    }

    private func place(tile frame: CGRect) {
        tile.frame = frame
        bar.frame = CGRect(x: 0, y: 0, width: frame.width, height: DesktopStrip.tileBarHeight)
    }
}
