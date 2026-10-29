import AppKit
import SidecarKit
import SwiftUI

struct VideoSurface: NSViewRepresentable {
    let session: ClientSession

    func makeNSView(context: Context) -> VideoNSView {
        VideoNSView(session: session)
    }

    func updateNSView(_ view: VideoNSView, context: Context) {}
}

/// Shows the stream and turns mouse input into the same pointer messages a touchscreen sends.
final class VideoNSView: NSView {
    private let session: ClientSession

    init(session: ClientSession) {
        self.session = session
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = .black
        layer?.addSublayer(session.sink.layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        session.sink.layer.frame = bounds
        CATransaction.commit()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect],
                                       owner: self))
    }

    override func mouseMoved(with event: NSEvent) { send(.hover, .left, event) }
    override func mouseDown(with event: NSEvent) { send(.down, .left, event) }
    override func mouseDragged(with event: NSEvent) { send(.drag, .left, event) }
    override func mouseUp(with event: NSEvent) { send(.up, .left, event) }
    override func rightMouseDown(with event: NSEvent) { send(.down, .right, event) }
    override func rightMouseDragged(with event: NSEvent) { send(.drag, .right, event) }
    override func rightMouseUp(with event: NSEvent) { send(.up, .right, event) }

    override func scrollWheel(with event: NSEvent) {
        let factor: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 10
        session.send(ScrollEvent(dx: Float(event.scrollingDeltaX * factor), dy: Float(event.scrollingDeltaY * factor)))
    }

    private func send(_ phase: PointerPhase, _ button: PointerButton, _ event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let video = session.sink.videoRect(in: bounds)
        guard video.width > 0, video.height > 0 else { return }
        let x = (point.x - video.minX) / video.width
        let y = 1 - (point.y - video.minY) / video.height  // AppKit's y axis points up
        session.send(PointerEvent(phase: phase, button: button, x: Float(x), y: Float(y)))
    }
}
