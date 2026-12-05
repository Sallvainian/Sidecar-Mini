import SidecarKit
import SwiftUI
import UIKit

/// Publishes the fold angle on devices with a hinge (iOS 27.1+). On other devices `angle` stays nil.
@MainActor
final class HingeMonitor: ObservableObject {
    /// Degrees, as reported by UIKit; nil when there's no hinge or it isn't reporting.
    @Published private(set) var angle: Double?
    @Published private(set) var isPartiallyOpen = false

    /// A laptop-like bend: the halves at roughly a right angle (see `HingeRules`).
    var isLaptopAngle: Bool {
        HingeRules.isLaptopAngle(angle, isPartiallyOpen: isPartiallyOpen)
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
        #if targetEnvironment(simulator)
        // The simulator check (PhoneSimTests) reads the fold here instead of opening the controls,
        // whose taps went astray while the layout changed. Never compiled for a real phone.
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "hinge-reading"
        view.accessibilityValue = "none"
        #endif
        if #available(iOS 27.1, *) {
            let interaction = UIHingeInteraction { [weak monitor, weak view] _, update in
                guard let monitor else { return }
                guard let hinge = update.hinge else {
                    monitor.update(angle: nil, partiallyOpen: false)
                    #if targetEnvironment(simulator)
                    view?.accessibilityValue = "none"
                    #endif
                    return
                }
                let degrees = Double(hinge.angle) * 180 / .pi
                monitor.update(angle: degrees, partiallyOpen: hinge.status == .partiallyOpen)
                #if targetEnvironment(simulator)
                view?.accessibilityValue = String(Int(degrees.rounded()))
                #endif
            }
            view.addInteraction(interaction)
        }
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {}
}
