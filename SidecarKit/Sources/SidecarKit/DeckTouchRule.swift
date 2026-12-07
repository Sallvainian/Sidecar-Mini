import CoreGraphics
import Foundation

/// Who a touch on layout C's deck belongs to. In layout C the ten buttons are icons drawn on the
/// trackpad, so one rule has to say which touches press an icon and which stay the trackpad's.
///
/// The rule: where a touch **starts** decides who owns it, and the owner keeps it until the
/// finger lifts. A touch that starts on an icon is a press of that icon. A touch that starts
/// anywhere else on the trackpad is a trackpad touch for its whole path, even while it slides
/// over an icon, the desktops' room or the open extra keys: it presses nothing there.
///
/// The phone's buttons view asks this rule which touches to take (`Phone/DeckButtonRow.swift`);
/// the tests run whole touch paths through `Touch`.
public enum DeckTouchRule {
    /// Who owns a touch, from the moment it starts until it lifts.
    public enum Owner: Equatable, Sendable {
        /// A press of an icon, of one of the six extra keys or of the open Zoom pair. Which
        /// half of the pair, and whether that half is "off" just now, the phone's view decides.
        case press(DeckTarget)
        /// The touch started on an icon drawn "off": one whose `behaviour` is `.off`, or one
        /// that is "off" just now (Apps and Microphone while the Mac's picture is not showing).
        /// Nothing is sent for it, and it never becomes a trackpad touch, however far it slides.
        case swallowed(DeckTarget)
        /// A trackpad touch: the pointer moves, a tap clicks. It presses nothing it slides over.
        case trackpad
        /// Not on the trackpad at all: the keyboard, Click and Right-click, the gaps between
        /// the parts.
        case elsewhere
    }

    /// What lifting the finger does.
    public enum Lift: Equatable, Sendable {
        /// Nothing from the deck's buttons. A trackpad touch is finished by the trackpad's own
        /// gestures (a tap clicks), which this rule does not decide. Nor does it decide a touch
        /// on the Zoom pair: the phone's view steps the zoom itself, the same way in all three
        /// layouts.
        case nothing
        /// The key the touch pressed comes up: esc, tab or an extra key.
        case keyUp(DeckTarget)
        /// The button does its job: Apps, Microphone, Keyboard, Emoji, Displays, Zoom, Extra keys
        /// or More.
        case action(DeckButton)
    }

    /// Who owns a touch that starts at `point`, in the deck's coordinates. The open Zoom pair
    /// comes first, then the extra keys, then the icons, as in `DeckLayoutB.Frames.target`.
    /// `offNow` holds the icons that are "off" just now (`DeckButton.offNow`): a touch that
    /// starts on one is swallowed, like a touch on an icon whose `behaviour` is `.off`.
    public static func owner(ofTouchStartingAt point: CGPoint, in frames: DeckLayoutC.Frames,
                             zoomPairOpen: Bool, offNow: Set<DeckButton> = []) -> Owner {
        guard let target = frames.target(at: point, zoomPairOpen: zoomPairOpen) else {
            return frames.trackpad.contains(point) ? .trackpad : .elsewhere
        }
        switch target {
        case .zoomPair, .extraKey:
            return .press(target)
        case .button(let button):
            return button.isOff(offNow: offNow) ? .swallowed(target) : .press(target)
        }
    }

    /// Whether a finger at `point` is still on the icon or extra key it pressed: inside that
    /// one's own touch area, whatever else is drawn nearby.
    public static func fingerIsOn(_ target: DeckTarget, at point: CGPoint, in frames: DeckLayoutC.Frames) -> Bool {
        switch target {
        case .button(let button): frames.touchAreas[button]?.contains(point) == true
        case .extraKey(let key): frames.extraKeyTouchAreas[key]?.contains(point) == true
        case .zoomPair: frames.zoomPair.capsule.contains(point)
        }
    }

    /// One touch, from where it starts to where it lifts.
    public struct Touch: Equatable, Sendable {
        /// Decided where the touch started; nothing that happens later changes it.
        public let owner: Owner
        /// The finger left the touch area of an icon that acts on lift. Sliding back does not
        /// undo it: lifting then does nothing.
        public private(set) var slidOff = false
        /// The finger stayed on an icon that opens something on a hold (`DeckButton.opensOnHold`)
        /// for the hold time: the hold was reported, and lifting does nothing.
        public private(set) var held = false

        /// `offNow` is what is "off" at the moment the touch starts. A button that turns
        /// "off" or back on while the finger is down changes nothing for this touch.
        public init(startingAt point: CGPoint, in frames: DeckLayoutC.Frames, zoomPairOpen: Bool,
                    offNow: Set<DeckButton> = []) {
            owner = DeckTouchRule.owner(ofTouchStartingAt: point, in: frames, zoomPairOpen: zoomPairOpen,
                                        offNow: offNow)
        }

        /// The icon, extra key or open Zoom pair this touch presses; nil for every touch that
        /// presses nothing.
        public var pressed: DeckTarget? {
            if case .press(let target) = owner { return target }
            return nil
        }

        /// Whether nothing at all is sent for this touch: no key, no click, no pointer move.
        public var sendsNothing: Bool {
            if case .swallowed = owner { return true }
            return false
        }

        /// The finger moved to `point`. The owner stays; only a press of an icon that acts on
        /// lift can change, by sliding off its icon.
        public mutating func move(to point: CGPoint, in frames: DeckLayoutC.Frames) {
            guard case .press(let target) = owner, case .button(let button) = target,
                  button.behaviour == .actsOnLift else { return }
            if !DeckTouchRule.fingerIsOn(target, at: point, in: frames) { slidOff = true }
        }

        /// The finger has been down for `DeckButton.holdDuration`. Returns whether that is a
        /// hold to report: only the first time, for a press of an icon that opens something
        /// on a hold, with the finger never having left that icon. A touch on an icon that is
        /// "off", on any other icon or key, or on the trackpad is never one.
        public mutating func hold() -> Bool {
            guard !held, !slidOff, case .press(.button(let button)) = owner, button.opensOnHold else { return false }
            held = true
            return true
        }

        /// What lifting the finger does. `cancelled` is the system taking the touch away.
        public func lift(cancelled: Bool = false) -> Lift {
            guard case .press(let target) = owner else { return .nothing }
            switch target {
            case .zoomPair:
                // The view steps the zoom, from the half the touch started on.
                return .nothing
            case .extraKey:
                return .keyUp(target)
            case .button(let button):
                switch button.behaviour {
                case .key: return .keyUp(target)
                case .actsOnLift: return cancelled || slidOff || held ? .nothing : .action(button)
                case .off: return .nothing
                }
            }
        }
    }
}
