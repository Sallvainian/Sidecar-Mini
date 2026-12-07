import XCTest
@testable import SidecarKit

/// Layout C's touch rule: where a touch starts decides who owns it until it lifts
/// (E01-REQ-08, -09, -16, -18, -19, -24).
final class DeckTouchRuleTests: XCTestCase {
    /// The deck on the iPhone Duo: 637 pt wide, 459.5 pt tall.
    private let duo = CGSize(width: 637, height: 459.5)
    private var closed: DeckLayoutC.Frames { DeckLayoutC.frames(deck: duo, keyboardHidden: false) }
    private var open: DeckLayoutC.Frames { DeckLayoutC.frames(deck: duo, keyboardHidden: false, extraKeysOpen: true) }

    private func touch(at point: CGPoint, in frames: DeckLayoutC.Frames, zoomPairOpen: Bool = false) -> DeckTouchRule.Touch {
        DeckTouchRule.Touch(startingAt: point, in: frames, zoomPairOpen: zoomPairOpen)
    }

    /// Moves a touch along a straight line in 1-pt steps and returns it at the end.
    private func slide(_ touch: DeckTouchRule.Touch, from start: CGPoint, to end: CGPoint,
                       in frames: DeckLayoutC.Frames) -> DeckTouchRule.Touch {
        var touch = touch
        let steps = max(1, Int(max(abs(end.x - start.x), abs(end.y - start.y)).rounded(.up)))
        for step in 1...steps {
            let share = CGFloat(step) / CGFloat(steps)
            touch.move(to: CGPoint(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share), in: frames)
        }
        return touch
    }

    /// E01-REQ-08: a touch that starts anywhere inside an icon's 44 × 44 area presses that icon,
    /// from its middle to its last point at each corner.
    func testATouchThatStartsInsideAnIconsAreaPressesThatIcon() throws {
        let frames = closed
        for button in DeckButton.allCases where button.behaviour != .off {
            let area = try XCTUnwrap(frames.touchAreas[button])
            XCTAssertEqual(area.size, CGSize(width: 44, height: 44))
            let points = [CGPoint(x: area.midX, y: area.midY), CGPoint(x: area.minX, y: area.minY),
                          CGPoint(x: area.maxX - 0.01, y: area.minY), CGPoint(x: area.minX, y: area.maxY - 0.01),
                          CGPoint(x: area.maxX - 0.01, y: area.maxY - 0.01),
                          // Well outside the 23-pt picture, still the icon's.
                          CGPoint(x: area.minX + 2, y: area.minY + 2), CGPoint(x: area.maxX - 2, y: area.maxY - 2)]
            for point in points {
                let started = touch(at: point, in: frames)
                XCTAssertEqual(started.owner, .press(.button(button)), "\(button) at \(point)")
                XCTAssertEqual(started.pressed, .button(button), "\(button) at \(point)")
                XCTAssertFalse(started.sendsNothing)
            }
        }
    }

    /// E01-REQ-08: the press does what layout A's button does. esc and tab are keys, which go
    /// down at the touch and come up at the lift wherever the finger is by then; Keyboard,
    /// Emoji, Displays, Zoom, Extra keys and More act when the finger lifts.
    func testAPressActsWithLayoutAsTiming() throws {
        let frames = closed
        for button in DeckLayoutC.leftIcons + DeckLayoutC.rightIcons {
            let area = try XCTUnwrap(frames.touchAreas[button])
            let middle = CGPoint(x: area.midX, y: area.midY)
            let started = touch(at: middle, in: frames)
            switch button.behaviour {
            case .key:
                XCTAssertEqual(started.lift(), .keyUp(.button(button)), "\(button)")
                // A key that slid away still comes up, so it is never left held down on the Mac.
                let away = slide(started, from: middle, to: CGPoint(x: 318, y: 340), in: frames)
                XCTAssertFalse(away.slidOff, "\(button)")
                XCTAssertEqual(away.lift(), .keyUp(.button(button)), "\(button)")
                XCTAssertEqual(away.lift(cancelled: true), .keyUp(.button(button)), "\(button)")
            case .actsOnLift:
                XCTAssertEqual(started.lift(), .action(button), "\(button)")
                XCTAssertEqual(started.lift(cancelled: true), .nothing, "\(button): a touch the system took away acted")
                // Moving about inside the icon's own area changes nothing.
                var moved = started
                moved.move(to: CGPoint(x: area.minX + 1, y: area.maxY - 1), in: frames)
                XCTAssertFalse(moved.slidOff, "\(button)")
                XCTAssertEqual(moved.lift(), .action(button), "\(button)")
            case .off:
                XCTAssertEqual(started.lift(), .nothing, "\(button)")
            }
        }
        XCTAssertEqual(DeckButton.allCases.filter { $0.behaviour == .actsOnLift },
                       [.apps, .microphone, .keyboard, .emoji, .displays, .zoom, .extraKeys, .more])
    }

    /// E01-REQ-08: a finger that leaves the area of an icon that acts on lift, then lifts, does
    /// nothing, and sliding back first does not bring the press back.
    func testSlidingOffAnIconThatActsOnLiftCancelsEvenAfterSlidingBack() throws {
        let frames = closed
        for button in DeckButton.allCases where button.behaviour == .actsOnLift {
            let area = try XCTUnwrap(frames.touchAreas[button])
            let middle = CGPoint(x: area.midX, y: area.midY)
            // 40 pt towards the middle of the trackpad.
            let outside = CGPoint(x: area.midX < 318 ? area.midX + 40 : area.midX - 40, y: area.midY)
            XCTAssertFalse(area.contains(outside))

            let off = slide(touch(at: middle, in: frames), from: middle, to: outside, in: frames)
            XCTAssertTrue(off.slidOff, "\(button)")
            XCTAssertEqual(off.owner, .press(.button(button)), "\(button): the owner changed")
            XCTAssertEqual(off.lift(), .nothing, "\(button) acted after the finger slid off")

            let back = slide(off, from: outside, to: middle, in: frames)
            XCTAssertTrue(DeckTouchRule.fingerIsOn(.button(button), at: middle, in: frames))
            XCTAssertTrue(back.slidOff, "\(button)")
            XCTAssertEqual(back.lift(), .nothing, "\(button) acted after the finger slid off and back")
        }
        // One point past the area's edge is already off; the last point inside is not.
        let more = try XCTUnwrap(frames.touchAreas[.more])
        XCTAssertTrue(DeckTouchRule.fingerIsOn(.button(.more), at: CGPoint(x: more.minX, y: more.midY), in: frames))
        XCTAssertFalse(DeckTouchRule.fingerIsOn(.button(.more), at: CGPoint(x: more.minX - 1, y: more.midY), in: frames))
        XCTAssertFalse(DeckTouchRule.fingerIsOn(.button(.more), at: CGPoint(x: more.midX, y: more.minY - 1), in: frames))
    }

    /// E01-REQ-09: a touch that starts on the trackpad 1 pt outside an icon's area is the
    /// trackpad's, and stays the trackpad's while it slides across that icon and the others of
    /// the column: nothing is pressed and lifting does nothing.
    func testATouchThatStartsOnePointOutsideAnIconStaysATrackpadTouchWhileItCrossesTheIcon() throws {
        let frames = closed
        for button in DeckButton.allCases {
            let area = try XCTUnwrap(frames.touchAreas[button])
            let starts = [CGPoint(x: area.minX - 1, y: area.midY), CGPoint(x: area.maxX + 1, y: area.midY),
                          CGPoint(x: area.midX, y: area.minY - 1), CGPoint(x: area.midX, y: area.maxY + 1)]
            for start in starts {
                XCTAssertTrue(frames.trackpad.contains(start), "\(start) is not on the trackpad")
                let started = touch(at: start, in: frames)
                XCTAssertEqual(started.owner, .trackpad, "1 pt outside \(button), at \(start)")
                XCTAssertNil(started.pressed)
                XCTAssertFalse(started.sendsNothing, "a trackpad touch moves the pointer")
                // Straight across the icon and out the other side.
                let end = CGPoint(x: 2 * area.midX - start.x, y: 2 * area.midY - start.y)
                let crossed = slide(started, from: start, to: end, in: frames)
                XCTAssertEqual(crossed.owner, .trackpad, "crossing \(button) from \(start)")
                XCTAssertNil(crossed.pressed)
                XCTAssertFalse(crossed.slidOff)
                XCTAssertEqual(crossed.lift(), .nothing, "crossing \(button) from \(start)")
            }
        }
        // The story's swipe: it starts 10 pt right of the left icons' areas and slides left
        // across esc. Then down the whole left column, over all five icons.
        let esc = try XCTUnwrap(frames.touchAreas[.escape]), keyboard = try XCTUnwrap(frames.touchAreas[.keyboard])
        let start = CGPoint(x: esc.maxX + 10, y: esc.midY)
        var swipe = slide(touch(at: start, in: frames), from: start, to: CGPoint(x: esc.minX + 4, y: esc.midY), in: frames)
        swipe = slide(swipe, from: CGPoint(x: esc.minX + 4, y: esc.midY), to: CGPoint(x: keyboard.midX, y: keyboard.maxY - 1), in: frames)
        XCTAssertEqual(swipe.owner, .trackpad)
        XCTAssertEqual(swipe.lift(), .nothing)
    }

    /// E01-REQ-18: a touch that starts in the empty desktop space is an ordinary trackpad
    /// touch, and so is one that slides through it.
    func testATouchThatStartsInTheEmptyDesktopSpaceIsATrackpadTouch() throws {
        let frames = closed
        let room = try XCTUnwrap(frames.desktops)
        XCTAssertEqual(room, CGRect(x: 62, y: 224, width: 513, height: 26))
        for point in [CGPoint(x: room.midX, y: room.midY), CGPoint(x: room.minX + 1, y: room.minY + 1),
                      CGPoint(x: room.maxX - 1, y: room.maxY - 1)] {
            let started = touch(at: point, in: frames)
            XCTAssertEqual(started.owner, .trackpad, "\(point)")
            XCTAssertEqual(started.lift(), .nothing)
        }
        let below = CGPoint(x: room.midX, y: 380)
        let through = slide(touch(at: below, in: frames), from: below, to: CGPoint(x: room.midX, y: room.minY), in: frames)
        XCTAssertEqual(through.owner, .trackpad)
    }

    /// E01-REQ-16, E07-REQ-01: while the Mac's picture is not showing, Microphone is "off" just
    /// now. A touch that starts on it is swallowed: it sends nothing, lifting starts nothing,
    /// and it never becomes a trackpad touch, however far it slides into the trackpad. With the
    /// picture showing the same touch presses Microphone: lifting on it starts or stops
    /// listening, and lifting after sliding off it does nothing.
    func testATouchThatStartsOnMicrophoneWhileItIsOffJustNowIsSwallowed() throws {
        let frames = closed
        let offNow = DeckButton.offNow(isStreaming: false)
        XCTAssertTrue(offNow.contains(.microphone))
        // No icon is left that a later change wires, unless Emoji ships off.
        XCTAssertEqual(DeckButton.allCases.filter { $0.behaviour == .off }, DeckButton.emojiIsWired ? [] : [.emoji])
        let button = DeckButton.microphone
        let area = try XCTUnwrap(frames.touchAreas[button])
        for start in [CGPoint(x: area.midX, y: area.midY), CGPoint(x: area.minX + 1, y: area.minY + 1),
                      CGPoint(x: area.maxX - 1, y: area.maxY - 1)] {
            let started = DeckTouchRule.Touch(startingAt: start, in: frames, zoomPairOpen: false, offNow: offNow)
            XCTAssertEqual(started.owner, .swallowed(.button(button)), "at \(start)")
            XCTAssertTrue(started.sendsNothing)
            XCTAssertNil(started.pressed)
            XCTAssertEqual(started.lift(), .nothing, "listening started while Microphone was off")
            // 100 pt into the trackpad, the story's swipe.
            let into = CGPoint(x: start.x < 318 ? start.x + 100 : start.x - 100, y: start.y)
            XCTAssertEqual(DeckTouchRule.owner(ofTouchStartingAt: into, in: frames, zoomPairOpen: false, offNow: offNow), .trackpad)
            let slid = slide(started, from: start, to: into, in: frames)
            XCTAssertEqual(slid.owner, .swallowed(.button(button)), "the touch changed owner")
            XCTAssertTrue(slid.sendsNothing)
            XCTAssertEqual(slid.lift(), .nothing)

            // The same touch while the picture shows: a press that acts on lift, and does
            // nothing when the finger slid off first. It never moves the pointer either.
            let streaming = DeckTouchRule.Touch(startingAt: start, in: frames, zoomPairOpen: false,
                                                offNow: DeckButton.offNow(isStreaming: true))
            XCTAssertEqual(streaming.owner, .press(.button(button)), "at \(start)")
            XCTAssertFalse(streaming.sendsNothing)
            XCTAssertEqual(streaming.lift(), .action(.microphone))
            XCTAssertEqual(streaming.lift(cancelled: true), .nothing)
            let slidOff = slide(streaming, from: start, to: into, in: frames)
            XCTAssertEqual(slidOff.owner, .press(.button(button)), "a press that slid off became a trackpad touch")
            XCTAssertEqual(slidOff.lift(), .nothing, "sliding off Microphone still started listening")
        }
    }

    /// E07-REQ-21: a finger that stays on Microphone for the hold time without sliding off is
    /// a hold: it is reported once, and lifting afterwards does nothing, so nothing listens.
    /// A finger that lifted first tapped, as ever. One that slid off first holds nothing,
    /// and neither does a touch on Microphone while it is "off", on any other icon, on an
    /// extra key, on the open Zoom pair or on the trackpad.
    func testAFingerThatStaysOnMicrophoneHoldsItAndLiftingThenDoesNothing() throws {
        let frames = closed
        let area = try XCTUnwrap(frames.touchAreas[.microphone])
        let middle = CGPoint(x: area.midX, y: area.midY)

        var pressed = touch(at: middle, in: frames)
        XCTAssertFalse(pressed.held)
        XCTAssertEqual(pressed.lift(), .action(.microphone), "a finger lifted before the hold time did not tap")
        XCTAssertTrue(pressed.hold(), "the hold was not reported")
        XCTAssertTrue(pressed.held)
        XCTAssertEqual(pressed.owner, .press(.button(.microphone)), "the owner changed")
        XCTAssertEqual(pressed.lift(), .nothing, "lifting after the hold started listening")
        XCTAssertEqual(pressed.lift(cancelled: true), .nothing)
        XCTAssertFalse(pressed.hold(), "the hold was reported twice")
        XCTAssertEqual(pressed.lift(), .nothing)

        // Moving about inside the icon's own area before the hold time is still a hold.
        var moved = touch(at: middle, in: frames)
        moved.move(to: CGPoint(x: area.minX + 1, y: area.maxY - 1), in: frames)
        XCTAssertTrue(moved.hold())
        XCTAssertEqual(moved.lift(), .nothing)
        // Sliding off after the hold changes nothing: lifting still does nothing.
        let outside = CGPoint(x: area.midX + 100, y: area.midY)
        XCTAssertFalse(area.contains(outside))
        let after = slide(moved, from: middle, to: outside, in: frames)
        XCTAssertTrue(after.held)
        XCTAssertEqual(after.lift(), .nothing)

        // Slid off first: no hold, also after sliding back, and lifting does nothing.
        var off = slide(touch(at: middle, in: frames), from: middle, to: outside, in: frames)
        XCTAssertTrue(off.slidOff)
        XCTAssertFalse(off.hold(), "a finger that slid off Microphone held it")
        XCTAssertFalse(off.held)
        XCTAssertEqual(off.lift(), .nothing)
        var back = slide(off, from: outside, to: middle, in: frames)
        XCTAssertFalse(back.hold(), "a finger that slid off Microphone and back held it")
        XCTAssertEqual(back.lift(), .nothing)

        // Microphone "off" just now: the touch is swallowed, and holding it opens nothing.
        var swallowed = DeckTouchRule.Touch(startingAt: middle, in: frames, zoomPairOpen: false,
                                            offNow: DeckButton.offNow(isStreaming: false))
        XCTAssertEqual(swallowed.owner, .swallowed(.button(.microphone)))
        XCTAssertFalse(swallowed.hold(), "Microphone was held while it was off")
        XCTAssertFalse(swallowed.held)
        XCTAssertEqual(swallowed.lift(), .nothing)

        // Every other icon: no hold, and lifting does what it always did.
        for button in DeckButton.allCases where button != .microphone {
            let other = try XCTUnwrap(frames.touchAreas[button])
            var started = touch(at: CGPoint(x: other.midX, y: other.midY), in: frames)
            let lift = started.lift()
            XCTAssertFalse(started.hold(), "\(button) was held")
            XCTAssertFalse(started.held, "\(button)")
            XCTAssertEqual(started.lift(), lift, "\(button): what lifting does changed after half a second")
            if button.behaviour != .off { XCTAssertNotEqual(lift, .nothing, "\(button)") }
        }

        // An extra key, the open Zoom pair and the trackpad.
        let key = try XCTUnwrap(open.extraKeyTouchAreas[.copy])
        var extra = touch(at: CGPoint(x: key.midX, y: key.midY), in: open)
        XCTAssertFalse(extra.hold())
        XCTAssertEqual(extra.lift(), .keyUp(.extraKey(.copy)))
        let capsule = frames.zoomPair.capsule
        var pair = touch(at: CGPoint(x: capsule.midX, y: capsule.midY), in: frames, zoomPairOpen: true)
        XCTAssertEqual(pair.owner, .press(.zoomPair))
        XCTAssertFalse(pair.hold())
        var trackpad = touch(at: CGPoint(x: 318, y: 340), in: frames)
        XCTAssertEqual(trackpad.owner, .trackpad)
        XCTAssertFalse(trackpad.hold())
        XCTAssertEqual(trackpad.lift(), .nothing)
    }

    /// E06-REQ-01: while the Mac's picture is not showing, Apps is "off" just now. A touch that
    /// starts on it is swallowed like one on Microphone: nothing is pressed, lifting does
    /// nothing, and it never becomes a trackpad touch, however far it slides. With the picture
    /// showing the same touch presses Apps and acts on lift. The other icons are as ever.
    func testATouchThatStartsOnAppsWhileItIsOffJustNowIsSwallowed() throws {
        let frames = closed
        let offNow = DeckButton.offNow(isStreaming: false)
        let area = try XCTUnwrap(frames.touchAreas[.apps])
        for start in [CGPoint(x: area.midX, y: area.midY), CGPoint(x: area.minX + 1, y: area.minY + 1),
                      CGPoint(x: area.maxX - 1, y: area.maxY - 1)] {
            let started = DeckTouchRule.Touch(startingAt: start, in: frames, zoomPairOpen: false, offNow: offNow)
            XCTAssertEqual(started.owner, .swallowed(.button(.apps)), "at \(start)")
            XCTAssertTrue(started.sendsNothing)
            XCTAssertNil(started.pressed)
            XCTAssertEqual(started.lift(), .nothing, "nothing opens")
            let into = CGPoint(x: start.x + 100, y: start.y)
            XCTAssertEqual(DeckTouchRule.owner(ofTouchStartingAt: into, in: frames, zoomPairOpen: false, offNow: offNow), .trackpad)
            let slid = slide(started, from: start, to: into, in: frames)
            XCTAssertEqual(slid.owner, .swallowed(.button(.apps)), "the touch changed owner")
            XCTAssertTrue(slid.sendsNothing)
            XCTAssertEqual(slid.lift(), .nothing)

            // The same touch while the picture shows: a press that opens the sheet on lift.
            let streaming = DeckTouchRule.Touch(startingAt: start, in: frames, zoomPairOpen: false,
                                                offNow: DeckButton.offNow(isStreaming: true))
            XCTAssertEqual(streaming.owner, .press(.button(.apps)), "at \(start)")
            XCTAssertEqual(streaming.lift(), .action(.apps))
            XCTAssertEqual(touch(at: start, in: frames).owner, .press(.button(.apps)), "nothing is off unless it is said to be")
        }
        // Every other icon is owned as it is with nothing off just now.
        for button in DeckButton.allCases where !offNow.contains(button) {
            let other = try XCTUnwrap(frames.touchAreas[button])
            let point = CGPoint(x: other.midX, y: other.midY)
            XCTAssertEqual(DeckTouchRule.owner(ofTouchStartingAt: point, in: frames, zoomPairOpen: false, offNow: offNow),
                           DeckTouchRule.owner(ofTouchStartingAt: point, in: frames, zoomPairOpen: false), "\(button)")
        }
    }

    /// E01-REQ-19: with the extra keys showing, a touch that starts on one presses it, and it
    /// comes up at the lift.
    func testATouchThatStartsOnAnExtraKeyPressesIt() throws {
        let frames = open
        for key in ExtraKey.allCases {
            let area = try XCTUnwrap(frames.extraKeyTouchAreas[key])
            XCTAssertEqual(area.size, CGSize(width: 50, height: 44))
            let started = touch(at: CGPoint(x: area.midX, y: area.midY), in: frames)
            XCTAssertEqual(started.owner, .press(.extraKey(key)), "\(key)")
            XCTAssertEqual(started.lift(), .keyUp(.extraKey(key)), "\(key)")
            XCTAssertTrue(DeckTouchRule.fingerIsOn(.extraKey(key), at: CGPoint(x: area.midX, y: area.midY), in: frames))
            XCTAssertFalse(DeckTouchRule.fingerIsOn(.extraKey(key), at: CGPoint(x: area.midX, y: area.maxY + 1), in: frames))
        }
        // The same point is the trackpad's while the keys are closed.
        let copy = try XCTUnwrap(frames.extraKeys[.copy])
        XCTAssertEqual(touch(at: CGPoint(x: copy.midX, y: copy.midY), in: closed).owner, .trackpad)
    }

    /// E01-REQ-09: a trackpad touch that slides over the open extra keys presses none of them.
    func testATrackpadTouchCrossingTheOpenExtraKeysStaysATrackpadTouch() throws {
        let frames = open
        let undo = try XCTUnwrap(frames.extraKeyTouchAreas[.undo]), volumeUp = try XCTUnwrap(frames.extraKeyTouchAreas[.volumeUp])
        // From the trackpad's middle straight up through Copy and Paste to the trackpad's top.
        let middle = CGPoint(x: frames.trackpad.midX, y: frames.trackpad.midY)
        XCTAssertEqual(touch(at: middle, in: frames).owner, .trackpad)
        let up = slide(touch(at: middle, in: frames), from: middle, to: CGPoint(x: middle.x, y: frames.trackpad.minY), in: frames)
        XCTAssertEqual(up.owner, .trackpad)
        XCTAssertNil(up.pressed)
        XCTAssertEqual(up.lift(), .nothing)
        // Sideways across all six, starting 1 pt left of Undo's touch area.
        let start = CGPoint(x: undo.minX - 1, y: undo.midY)
        XCTAssertEqual(touch(at: start, in: frames).owner, .trackpad)
        let across = slide(touch(at: start, in: frames), from: start, to: CGPoint(x: volumeUp.maxX + 1, y: undo.midY), in: frames)
        XCTAssertEqual(across.owner, .trackpad)
        XCTAssertEqual(across.lift(), .nothing)
        // 1 pt below the six keys' touch areas is the trackpad's too.
        XCTAssertEqual(touch(at: CGPoint(x: undo.midX, y: undo.maxY + 1), in: frames).owner, .trackpad)
    }

    /// E01-REQ-23, -24, E05-REQ-02, -03: a touch that starts on the open Zoom pair is a press
    /// of the pair, so the view takes it; the view steps the zoom itself, so this rule's lift
    /// does nothing. It never becomes a trackpad touch. A touch that starts on the trackpad
    /// outside the pair is the trackpad's, and stays so while it slides under the pair. Closed,
    /// the pair takes nothing.
    func testTheOpenZoomPair() throws {
        let frames = closed
        let pair = frames.zoomPair.capsule
        for point in [CGPoint(x: pair.midX, y: pair.midY), CGPoint(x: pair.minX + 1, y: pair.minY + 1),
                      CGPoint(x: pair.maxX - 1, y: pair.maxY - 1)] {
            let started = touch(at: point, in: frames, zoomPairOpen: true)
            XCTAssertEqual(started.owner, .press(.zoomPair), "\(point)")
            XCTAssertEqual(started.pressed, .zoomPair, "\(point)")
            XCTAssertFalse(started.sendsNothing)
            XCTAssertEqual(started.lift(), .nothing)
            XCTAssertEqual(started.lift(cancelled: true), .nothing)
            XCTAssertTrue(DeckTouchRule.fingerIsOn(.zoomPair, at: point, in: frames))
            // Sliding off the pair into the trackpad leaves it the pair's touch: the trackpad
            // gets nothing of it.
            let slid = slide(started, from: point, to: CGPoint(x: 300, y: 380), in: frames)
            XCTAssertEqual(slid.owner, .press(.zoomPair))
            XCTAssertEqual(slid.lift(), .nothing)
            XCTAssertFalse(DeckTouchRule.fingerIsOn(.zoomPair, at: CGPoint(x: 300, y: 380), in: frames))
            // Once the pair is closed the same point is the trackpad's.
            XCTAssertEqual(touch(at: point, in: frames, zoomPairOpen: false).owner, .trackpad, "\(point)")
        }
        // Outside the pair and every icon, with the pair open: a trackpad touch that the pair
        // does not stop, wherever it slides.
        let outside = CGPoint(x: pair.minX - 5, y: pair.midY)
        let started = touch(at: outside, in: frames, zoomPairOpen: true)
        XCTAssertEqual(started.owner, .trackpad)
        let under = slide(started, from: outside, to: CGPoint(x: pair.maxX - 1, y: pair.midY), in: frames)
        XCTAssertEqual(under.owner, .trackpad)
        XCTAssertEqual(under.lift(), .nothing)
        // The magnifier next to the open pair is still its own icon: a tap on it closes the pair.
        let zoom = try XCTUnwrap(frames.touchAreas[.zoom])
        let onZoom = touch(at: CGPoint(x: zoom.midX, y: zoom.midY), in: frames, zoomPairOpen: true)
        XCTAssertEqual(onZoom.owner, .press(.button(.zoom)))
        XCTAssertEqual(onZoom.lift(), .action(.zoom))
        // Sliding from the magnifier onto its pair is sliding off.
        let ontoPair = slide(onZoom, from: CGPoint(x: zoom.midX, y: zoom.midY), to: CGPoint(x: pair.midX, y: pair.midY), in: frames)
        XCTAssertEqual(ontoPair.lift(), .nothing)
    }

    /// A touch that starts off the trackpad is not this rule's: the keys, the gap between the
    /// keys and the trackpad, the strips beside the trackpad, Click and Right-click.
    func testATouchThatStartsOffTheTrackpadIsNotOnIt() throws {
        let frames = closed
        for point in [CGPoint(x: 318, y: 100), CGPoint(x: 30, y: 100), CGPoint(x: 318, y: 212), CGPoint(x: 3, y: 300),
                      CGPoint(x: 634, y: 300)] {
            let started = touch(at: point, in: frames)
            XCTAssertEqual(started.owner, .elsewhere, "\(point)")
            XCTAssertNil(started.pressed)
            XCTAssertEqual(started.lift(), .nothing)
        }
        let hidden = DeckLayoutC.frames(deck: duo, keyboardHidden: true)
        let clicks = try XCTUnwrap(hidden.clickButtons)
        XCTAssertEqual(touch(at: CGPoint(x: clicks.left.midX, y: clicks.left.midY), in: hidden).owner, .elsewhere)
        XCTAssertEqual(touch(at: CGPoint(x: clicks.right.midX, y: clicks.right.midY), in: hidden).owner, .elsewhere)
    }

    /// E01-REQ-10: with the keys hidden the icons are on the big trackpad, and the rule follows
    /// them: each icon's new place presses it and its old place is trackpad.
    func testTheRuleFollowsTheIconsWhenTheKeysHide() throws {
        let showing = closed
        let hidden = DeckLayoutC.frames(deck: duo, keyboardHidden: true)
        for button in DeckButton.allCases {
            let area = try XCTUnwrap(hidden.touchAreas[button])
            let expected: DeckTouchRule.Owner = button.behaviour == .off ? .swallowed(.button(button)) : .press(.button(button))
            XCTAssertEqual(touch(at: CGPoint(x: area.midX, y: area.midY), in: hidden).owner, expected, "\(button)")
        }
        // Where esc was with the keys showing, there is now trackpad between Apps and Microphone.
        let was = try XCTUnwrap(showing.touchAreas[.escape])
        XCTAssertEqual(touch(at: CGPoint(x: was.midX, y: was.midY), in: showing).owner, .press(.button(.escape)))
        XCTAssertEqual(touch(at: CGPoint(x: was.midX, y: was.midY), in: hidden).owner, .trackpad)
        XCTAssertEqual(touch(at: CGPoint(x: 318, y: 100), in: hidden).owner, .trackpad, "the keys' old room is trackpad")
    }
}
