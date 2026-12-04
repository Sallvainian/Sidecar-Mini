import XCTest
@testable import SidecarKit

/// `ModifierState` belongs to the main thread, like the views that share it, so these tests run there too.
@MainActor
final class ModifierStateTests: XCTestCase {
    /// A press and release with no key in between, released at `time` seconds.
    private func tap(_ modifier: KeyModifiers, on state: ModifierState, at time: CFTimeInterval) {
        state.pressBegan(modifier)
        state.pressEnded(modifier, cancelled: false, now: time)
    }

    func testNothingIsActiveAtFirst() {
        let state = ModifierState()
        XCTAssertEqual(state.active, [])
    }

    // MARK: - Tap

    func testATapLatchesTheModifier() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        XCTAssertEqual(state.latched, .shift)
        XCTAssertEqual(state.locked, [])
        XCTAssertEqual(state.held, [])
        XCTAssertEqual(state.active, .shift)
    }

    func testConsumeClearsALatchedModifier() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        state.consume()
        XCTAssertEqual(state.latched, [])
        XCTAssertEqual(state.active, [])
    }

    func testTwoTappedModifiersAreBothLatched() {
        let state = ModifierState()
        tap(.command, on: state, at: 100)
        tap(.shift, on: state, at: 100.1)
        XCTAssertEqual(state.latched, [.command, .shift])
    }

    func testASecondTapLaterTurnsTheModifierOff() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.shift, on: state, at: 100.5)
        XCTAssertEqual(state.latched, [])
        XCTAssertEqual(state.locked, [])
    }

    // MARK: - Double-tap

    func testASecondTapWithin350MillisecondsLocksTheModifier() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.shift, on: state, at: 100.25)
        XCTAssertEqual(state.locked, .shift)
        XCTAssertEqual(state.latched, [])
        XCTAssertEqual(state.active, .shift)
    }

    func testConsumeLeavesALockedModifierLocked() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.shift, on: state, at: 100.25)
        state.consume()
        XCTAssertEqual(state.locked, .shift)
        XCTAssertEqual(state.active, .shift)
    }

    func testASecondTapExactly350MillisecondsLaterDoesNotLock() {
        let state = ModifierState()
        // Timed from zero so that 0.35 is exact.
        tap(.shift, on: state, at: 0)
        tap(.shift, on: state, at: 0.35)
        XCTAssertEqual(state.locked, [])
        XCTAssertEqual(state.latched, [])
    }

    func testTappingALockedModifierReleasesIt() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.shift, on: state, at: 100.25)
        tap(.shift, on: state, at: 105)
        XCTAssertEqual(state.locked, [])
        XCTAssertEqual(state.active, [])
    }

    func testTheDoubleTapWindowIsTimedForEachModifierSeparately() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.command, on: state, at: 100.3)
        // 0.1 s after the ⌘ tap but 0.4 s after the last ⇧ tap: ⇧ goes off and is not locked.
        tap(.shift, on: state, at: 100.4)
        XCTAssertEqual(state.locked, [])
        XCTAssertEqual(state.latched, .command)
    }

    func testLockingOneModifierLeavesAnotherLatched() {
        let state = ModifierState()
        tap(.command, on: state, at: 100)
        tap(.shift, on: state, at: 100.1)
        tap(.shift, on: state, at: 100.2)
        XCTAssertEqual(state.locked, .shift)
        XCTAssertEqual(state.latched, .command)
    }

    // MARK: - Hold

    func testAHeldModifierIsActiveWhileHeld() {
        let state = ModifierState()
        state.pressBegan(.command)
        XCTAssertEqual(state.held, .command)
        XCTAssertEqual(state.active, .command)
        XCTAssertEqual(state.latched, [])
    }

    func testAHeldModifierStaysActiveAfterAKey() {
        let state = ModifierState()
        state.pressBegan(.command)
        state.consume()
        XCTAssertEqual(state.active, .command)
    }

    func testAModifierHeldWhileAKeyIsPressedIsNotLatchedOnRelease() {
        let state = ModifierState()
        state.pressBegan(.command)
        state.consume()
        state.pressEnded(.command, cancelled: false, now: 100)
        XCTAssertEqual(state.held, [])
        XCTAssertEqual(state.latched, [])
        XCTAssertEqual(state.active, [])
    }

    func testAModifierHeldWithNoKeyPressedIsLatchedOnRelease() {
        let state = ModifierState()
        state.pressBegan(.command)
        state.pressEnded(.command, cancelled: false, now: 100)
        XCTAssertEqual(state.held, [])
        XCTAssertEqual(state.latched, .command)
    }

    func testACancelledPressDoesNotLatch() {
        let state = ModifierState()
        state.pressBegan(.command)
        state.pressEnded(.command, cancelled: true, now: 100)
        XCTAssertEqual(state.held, [])
        XCTAssertEqual(state.latched, [])
    }

    func testATapAfterAHoldThatWasUsedForAKeyStillLatches() {
        let state = ModifierState()
        state.pressBegan(.command)
        state.consume()
        state.pressEnded(.command, cancelled: false, now: 100)
        tap(.command, on: state, at: 105)
        XCTAssertEqual(state.latched, .command)
    }

    func testAKeyUsesUpALatchedModifierButNotAHeldOne() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        state.pressBegan(.command)
        state.consume()
        XCTAssertEqual(state.latched, [])
        XCTAssertEqual(state.held, .command)
    }

    func testOnlyTheModifierHeldDuringTheKeyIsKeptFromLatching() {
        let state = ModifierState()
        state.pressBegan(.command)
        state.consume()
        state.pressBegan(.shift)
        state.pressEnded(.command, cancelled: false, now: 100)
        state.pressEnded(.shift, cancelled: false, now: 100.1)
        XCTAssertEqual(state.latched, .shift)
    }

    func testActiveCombinesLatchedLockedAndHeld() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.shift, on: state, at: 100.1)
        tap(.command, on: state, at: 101)
        state.pressBegan(.option)
        XCTAssertEqual(state.locked, .shift)
        XCTAssertEqual(state.latched, .command)
        XCTAssertEqual(state.held, .option)
        XCTAssertEqual(state.active, [.shift, .command, .option])
    }

    // MARK: - onChange

    func testOnChangeIsCalledWhenAPressBegins() {
        let state = ModifierState()
        var changes = 0
        state.onChange = { changes += 1 }
        state.pressBegan(.shift)
        XCTAssertEqual(changes, 1)
    }

    func testOnChangeIsCalledOnceWhenAPressEndsAsATap() {
        let state = ModifierState()
        state.pressBegan(.shift)
        var changes = 0
        state.onChange = { changes += 1 }
        state.pressEnded(.shift, cancelled: false, now: 100)
        XCTAssertEqual(changes, 1)
    }

    func testOnChangeIsCalledOnceWhenAPressIsCancelled() {
        let state = ModifierState()
        state.pressBegan(.shift)
        var changes = 0
        state.onChange = { changes += 1 }
        state.pressEnded(.shift, cancelled: true, now: 100)
        XCTAssertEqual(changes, 1)
    }

    func testOnChangeIsCalledWhenConsumeClearsALatch() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        var changes = 0
        state.onChange = { changes += 1 }
        state.consume()
        XCTAssertEqual(changes, 1)
    }

    func testOnChangeIsNotCalledWhenConsumeHasNothingToClear() {
        let state = ModifierState()
        tap(.shift, on: state, at: 100)
        tap(.shift, on: state, at: 100.1)
        state.pressBegan(.command)
        var changes = 0
        state.onChange = { changes += 1 }
        state.consume()
        XCTAssertEqual(changes, 0)
    }

    /// The keyboard redraws its keys from `onChange`, so the new state must already be in place.
    func testOnChangeSeesTheNewState() {
        let state = ModifierState()
        var seen: [KeyModifiers] = []
        state.onChange = { [unowned state] in seen.append(state.active) }
        tap(.shift, on: state, at: 100)
        state.consume()
        XCTAssertEqual(seen, [.shift, .shift, []])
    }
}
