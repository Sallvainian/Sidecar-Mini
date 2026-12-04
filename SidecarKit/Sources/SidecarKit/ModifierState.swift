import Foundation

/// Modifier keys shared by the keyboard and trackpad. Two ways to use them:
/// - Tap: lights up and applies to the next key or click (double-tap locks it on; tap again to release).
/// - Hold: applies to keys pressed while it's held, like a hardware keyboard.
@MainActor
public final class ModifierState {
    public private(set) var latched: KeyModifiers = []
    public private(set) var locked: KeyModifiers = []
    public private(set) var held: KeyModifiers = []
    /// Held modifiers that have been used for a key; releasing them shouldn't also latch them.
    private var usedWhileHeld: KeyModifiers = []
    private var lastTap: [UInt8: CFTimeInterval] = [:]
    public var onChange: (() -> Void)?

    public init() {}

    public var active: KeyModifiers { latched.union(locked).union(held) }

    public func pressBegan(_ modifier: KeyModifiers) {
        held.insert(modifier)
        usedWhileHeld.remove(modifier)
        onChange?()
    }

    /// Releasing a modifier that wasn't used as a chord counts as a tap. `now` is the time of the
    /// release in seconds, from a clock that only runs forward.
    public func pressEnded(_ modifier: KeyModifiers, cancelled: Bool, now: CFTimeInterval) {
        held.remove(modifier)
        if !cancelled, !usedWhileHeld.contains(modifier) {
            tap(modifier, now: now)
        } else {
            onChange?()
        }
        usedWhileHeld.remove(modifier)
    }

    /// After a key or click: one-shot modifiers are used up; locked and held ones stay.
    public func consume() {
        usedWhileHeld.formUnion(held)
        guard !latched.isEmpty else { return }
        latched = []
        onChange?()
    }

    private func tap(_ modifier: KeyModifiers, now: CFTimeInterval) {
        let isDoubleTap = now - (lastTap[modifier.rawValue] ?? 0) < 0.35
        lastTap[modifier.rawValue] = now
        if locked.contains(modifier) {
            locked.remove(modifier)
            latched.remove(modifier)
        } else if latched.contains(modifier) {
            latched.remove(modifier)
            if isDoubleTap { locked.insert(modifier) }
        } else {
            latched.insert(modifier)
        }
        onChange?()
    }
}
