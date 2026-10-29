import SwiftUI
import UIKit

/// Publishes the fold angle on devices with a hinge (iOS 27.1+). On other devices `angle` stays nil.
@MainActor
final class HingeMonitor: ObservableObject {
    /// Degrees, as reported by UIKit; nil when there's no hinge or it isn't reporting.
    @Published private(set) var angle: Double?
    @Published private(set) var isPartiallyOpen = false

    /// A laptop-like bend: the halves at roughly a right angle. The range is wide so the mode
    /// doesn't flicker as the angle drifts while typing.
    var isLaptopAngle: Bool {
        guard isPartiallyOpen, let angle else { return false }
        return (50...140).contains(angle)
    }

    fileprivate func update(angle: Double?, partiallyOpen: Bool) {
        if self.angle != angle { self.angle = angle }
        if isPartiallyOpen != partiallyOpen { isPartiallyOpen = partiallyOpen }
    }
}

/// An invisible view that feeds a `HingeMonitor`. UIKit only delivers hinge updates to
/// interactions installed in a view hierarchy, so place this somewhere on screen.
struct HingeReader: UIViewRepresentable {
    let monitor: HingeMonitor

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        if #available(iOS 27.1, *) {
            let interaction = UIHingeInteraction { [weak monitor] _, update in
                guard let monitor else { return }
                guard let hinge = update.hinge else {
                    monitor.update(angle: nil, partiallyOpen: false)
                    return
                }
                monitor.update(angle: Double(hinge.angle) * 180 / .pi, partiallyOpen: hinge.status == .partiallyOpen)
            }
            view.addInteraction(interaction)
        }
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {}
}
