import Foundation

/// The phone's rules for reading its fold, on devices with a hinge.
public enum HingeRules {
    /// A laptop-like bend: the halves at roughly a right angle. The range is wide so the mode
    /// doesn't flicker as the angle drifts while typing. `angle` is in degrees; nil when there's
    /// no hinge or it isn't reporting.
    public static func isLaptopAngle(_ angle: Double?, isPartiallyOpen: Bool) -> Bool {
        guard isPartiallyOpen, let angle else { return false }
        return (50...140).contains(angle)
    }
}
