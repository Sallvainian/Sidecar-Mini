import SidecarKit
import SwiftUI
import UIKit

struct StreamView: UIViewRepresentable {
    let session: ClientSession
    var onResize: (CGSize, CGFloat) -> Void
    var onThreeFingerTap: () -> Void

    func makeUIView(context: Context) -> StreamUIView {
        StreamUIView(session: session)
    }

    func updateUIView(_ view: StreamUIView, context: Context) {
        view.onResize = onResize
        view.onThreeFingerTap = onThreeFingerTap
    }
}

/// Shows the Mac's display and turns touches into pointer input:
/// tap = click, drag = click-and-drag, two-finger tap = right click,
/// two-finger drag = scroll, three-finger tap = show/hide controls.
final class StreamUIView: UIView {
    var onResize: ((CGSize, CGFloat) -> Void)?
    var onThreeFingerTap: (() -> Void)?

    private let session: ClientSession
    private var lastReportedSize = CGSize.zero

    init(session: ClientSession) {
        self.session = session
        super.init(frame: .zero)
        backgroundColor = .black
        // Lets the device check (PhoneUITests) find the picture and aim touches at it.
        isAccessibilityElement = true
        accessibilityIdentifier = "stream"
        accessibilityLabel = "Mac display"
        accessibilityTraits = .allowsDirectInteraction
        layer.addSublayer(session.sink.layer)
        installGestures()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        session.sink.layer.frame = bounds
        CATransaction.commit()
        if bounds.size != lastReportedSize, bounds.width > 0 {
            lastReportedSize = bounds.size
            onResize?(bounds.size, window?.screen.scale ?? traitCollection.displayScale)
        }
    }

    private func installGestures() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        let rightTap = UITapGestureRecognizer(target: self, action: #selector(rightTapped))
        rightTap.numberOfTouchesRequired = 2
        let controlsTap = UITapGestureRecognizer(target: self, action: #selector(threeFingerTapped))
        controlsTap.numberOfTouchesRequired = 3

        let drag = UIPanGestureRecognizer(target: self, action: #selector(dragged))
        drag.maximumNumberOfTouches = 1
        let scroll = UIPanGestureRecognizer(target: self, action: #selector(scrolled))
        scroll.minimumNumberOfTouches = 2
        scroll.maximumNumberOfTouches = 2

        [tap, rightTap, controlsTap, drag, scroll].forEach(addGestureRecognizer)
    }

    @objc private func tapped(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        send(.hover, .left, point)
        send(.down, .left, point)
        send(.up, .left, point)
    }

    @objc private func rightTapped(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        send(.hover, .left, point)
        send(.down, .right, point)
        send(.up, .right, point)
    }

    @objc private func threeFingerTapped() {
        onThreeFingerTap?()
    }

    @objc private func dragged(_ gesture: UIPanGestureRecognizer) {
        let point = gesture.location(in: self)
        switch gesture.state {
        case .began:
            // The recognizer fires after the finger has already moved a little; press where it started.
            let translation = gesture.translation(in: self)
            let start = CGPoint(x: point.x - translation.x, y: point.y - translation.y)
            send(.hover, .left, start)
            send(.down, .left, start)
            send(.drag, .left, point)
        case .changed:
            send(.drag, .left, point)
        case .ended, .cancelled, .failed:
            send(.up, .left, point)
        default:
            break
        }
    }

    @objc private func scrolled(_ gesture: UIPanGestureRecognizer) {
        // The Mac scrolls whatever is under the pointer, so put it under the fingers first.
        if gesture.state == .began {
            send(.hover, .left, gesture.location(in: self))
        }
        guard gesture.state == .changed else { return }
        let delta = gesture.translation(in: self)
        gesture.setTranslation(.zero, in: self)
        session.send(ScrollEvent(dx: Float(delta.x), dy: Float(delta.y)))
    }

    private func send(_ phase: PointerPhase, _ button: PointerButton, _ point: CGPoint) {
        let video = session.sink.videoRect(in: bounds)
        guard video.width > 0, video.height > 0 else { return }
        session.send(PointerEvent(phase: phase, button: button,
                                  x: Float((point.x - video.minX) / video.width),
                                  y: Float((point.y - video.minY) / video.height)))
    }
}
