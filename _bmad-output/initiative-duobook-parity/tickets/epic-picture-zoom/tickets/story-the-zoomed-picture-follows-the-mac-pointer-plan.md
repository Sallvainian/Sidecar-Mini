---
title: 'The zoomed picture follows the Mac pointer'
type: feature
ticket: '2'
created: '2026-12-06'
status: done
baseline_revision: 'd69cf95e267bbc53262b6b8676a75b6ba21c0c3c'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-picture-zoom/epic-picture-zoom.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
warnings: [oversized]
deferred:
  - summary: >-
      The two new simulator tests have never run, so E05-REQ-18 and the story's Verify line (nine positions from corner to corner at 3x, the pointer inside the view after each) are not yet shown.
    evidence: |-
      They run only on GitHub ("Phone app in the iPhone Duo simulator"); this build compiled them (TEST BUILD SUCCEEDED) and did not push. They are the first tests to read an accessibility value from the picture itself, an element with the "allows direct interaction" trait; the hinge and sound readings they are modelled on sit on plain invisible views. Whether the test runner returns the value for that element cannot be told from the code.
      What settles it: the first GitHub simulator run on this branch. If both tests fail at their first reading, the value is not being returned and the reading has to move to a plain invisible view.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift (testZoomFollowsThePointerTheMacReports, testZoomStepsKeepTheReportedPointerInView); Phone/StreamView.swift (writeZoomReading)
    severity: medium (unverified)
  - summary: >-
      In Built-in Display the Mac works out the pointer's position against the display the phone's display copies, while a touch on the picture is placed against the phone's own display; if macOS gives the two different bounds, the position reported after a tap is not where the finger was.
    evidence: |-
      Pipeline.pictureFrame uses CGDisplayBounds(CGDisplayMirrorsDisplay(displayID)), as InputInjector.bringPointerToDisplay does; InputInjector.handle(PointerEvent) uses CGDisplayBounds(displayID), which is older than this change. Whether the two bounds ever differ on a real Mac is unknown here. If they do, the pointer's frame is the one the pointer really moves in, so the touch mapping would be the one that is off.
      What settles it: on the real Mac with Built-in Display chosen, compare the bounds macOS reports for the Sidecar Mini display and for the main display, and do checklist step 57 (e).
    location: >-
      Host/Pipeline.swift (pictureFrame); Host/InputInjector.swift:50
    severity: medium (unverified)
  - summary: >-
      When a connection the Mac starts takes a live session's place, the stream view goes on listening to the old session's pointer positions, so the zoomed picture does not follow the new session's pointer.
    evidence: |-
      Same root cause as the item story 1 deferred, and older than this change: StreamUIView keeps the session it was made with (`private let session`), and nothing gives the stream view a new identity when PhoneModel puts another session in the same screen. This change set `session.onPointerPosition` in the view's init, so following shares that fault; the deck's zoom buttons do read the new session's position. In that state the picture itself is already the old session's.
      What settles it: fixing the root cause (a new stream view for a new session), then connecting from the Mac menu during a live session.
    location: >-
      Phone/StreamView.swift (StreamUIView.init, followPointer); Phone/PhoneApp.swift:268
    severity: low
---

<intent-contract>

## Intent

**Traces:** E05-REQ-13, E05-REQ-14, E05-REQ-15, E05-REQ-16, E05-REQ-18, INV-1, INV-2, INV-3

**Problem:** While the picture is magnified the phone shows only a part of it, and nothing moves that part: when the Mac's pointer leaves it, the user loses the pointer and cannot reach the rest of the picture.

**Approach:** The Mac app sends the phone where its pointer is in the picture, as two numbers across and down, in a new message (code 19) each time the pointer has moved. The phone keeps the last position and moves the magnified view only when the pointer is outside it; a zoom step centres the view on the pointer. The arithmetic and the message live in `SidecarKit` with tests; the GitHub simulator check proves the phone's side against the stand-in Mac; the real Mac sending positions is compiled and listed as untested.

## Boundaries & Constraints

**Always:**
- INV-1: the pointer position is a new `MessageType`, code 19, the next free one; no existing code or message layout changes.
- INV-2: `Wire.protocolVersion` stays 1. An older build skips code 19 and zooms as before.
- INV-3: the Mac reads the pointer with public calls only (`CGEvent(source: nil)?.location`, `CGDisplayBounds`, `CGDisplayMirrorsDisplay`); nothing is added to `Host/CGVirtualDisplay.h`.
- With no position received, or the pointer outside the picture (a number below 0 or above 1), zoom behaves exactly as story 1 left it: a step keeps the middle, nothing follows.
- Taps, drags and scrolls on the zoomed picture still arrive as the point under the finger, and the view never moves while a finger drags or two fingers scroll on the picture.
- The five levels, both "off" states and the three returns to 1x stay as they are; a zoom step still sends the Mac nothing.
- The Mac's new timer and the phone's new callback run on the main queue, as AGENTS.md requires of `Host/` and `Phone/`.
- Checks run here are `swift test` and compile checks only; the simulator tests are written here and run by GitHub.

**Never:**
- Raising `Wire.protocolVersion`, renumbering a code, or a private Apple call.
- Clamping the position on the Mac: numbers below 0 and above 1 are sent as they are.
- Publishing each position through `PhoneModel` or SwiftUI state (the deck would be redrawn 60 times a second); only a view that really moved changes state.
- Pinch to zoom, a slower trackpad, panning the view by finger, animating the view's move.
- Fixing the stream view keeping an old session when the Mac's connection replaces a live one (deferred by story 1); editing `Phone/TrackpadView.swift`, `Host/InputInjector.swift`'s touch mapping or `EXPERIENCE.md`.
- Booting or driving a simulator, the Mac app or the phone on this Mac; `CODE_SIGNING_ALLOWED=NO` on the Mac build; hand-editing `SidecarMini.xcodeproj`, `*/Info.plist` or entitlements.

## I/O & Edge-Case Matrix

"Share" = a fraction of the picture's width or height. At 3x the view is 1/3 wide and the pointer margin is 0.125/3 = 0.04167. Accuracy 0.0001.

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E05-REQ-13 | Position maths | frame (2000, 0, 1000, 800); points (2250, 200), (2000, 0), (3000, 800), (1900, 400), (3100, 400) | (0.25, 0.25), (0, 0), (1, 1), (−0.1, 0.5), (1.1, 0.5) | No error expected |
| E05-REQ-13 | Unusable frame or point | frame of no width or height, null, infinite; point NaN | nil: nothing to send | The Mac sends nothing |
| E05-REQ-13 | Inverse of the touch mapping | a touch at (0.25, 0.75) placed by `PointerMath.location`, then `position` in the same frame | (0.25, 0.75) | No error expected |
| E05-REQ-13, INV-1 | Message | encode (0.25, 0.75), then (−0.1, 1.1); decode | code 19, payload `3E800000 3F400000` for the first; the same two numbers back each time | Fewer than 8 bytes: `truncated`. NaN or infinity: `badValue` |
| INV-1, INV-2 | Codes and version | every `MessageType` | codes 1 to 18 unchanged, 19 is the pointer position, 20 decodes to nil, version 1 | No error expected |
| INV-2 | Older build | a stream with pointer positions before, between and after a format, a frame, sound and a desktop list, read by a decoder that knows codes up to 18 | every other message comes out in order; each pointer position is skipped | No error expected |
| E05-REQ-13 | When the Mac sends | positions p, p, q, nil, q | p, nothing, q, nothing, nothing | nil (no usable frame) is not sent and not remembered |
| E05-REQ-15 | Follow | 3x centred (view 0.3333 to 0.6667); pointer (0.75, 0.5) | view x 0.4583 to 0.7917, y unchanged | No error expected |
| E05-REQ-15 | Follow to a corner | 3x centred; pointer (1, 1), then (0, 0) | view 0.6667 to 1 both ways, then 0 to 0.3333 | Kept inside the picture |
| E05-REQ-15 | Hold still | 3x centred; pointer (0.5, 0.5), (0.34, 0.66), (0.6667, 0.3333) on the edge | view unchanged | No error expected |
| E05-REQ-15 | Corner to corner | 3x; nine pointers (0, 0), (0.125, 0.125) … (1, 1) | the pointer is inside the view after each | No error expected |
| E05-REQ-16 | Pointer elsewhere | 3x, view anywhere; pointer (−0.1, 0.5), (1.1, 0.5), (0.5, −0.2), (0.5, 1.3) | view unchanged | No error expected |
| E05-REQ-15 | At 1x | 1x; any pointer | view (0, 0, 1, 1) | No error expected |
| E05-REQ-14 | Step with a pointer | 1x, pointer (1, 0.5); zoom in × 3 | views x 0.3333 to 1, 0.5 to 1, 0.6667 to 1; y centred on 0.5; pointer inside each | No error expected |
| E05-REQ-14, -16 | Step without one | pointer nil, or (1.2, 0.5) | as story 1: the middle is kept | No error expected |
| E05-REQ-14 | Step on an "off" button | 4x, pointer (0.1, 0.1), zoom in | nothing changes | No error expected |
| E05-REQ-15 | Reading | pointer (0.25, 0.75) or none; view (0.2083, 0.2083) to (0.5417, 0.5417) | the line reads back as the same pointer (within 0.00001) and view | A line that is no reading: nil |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` ends at `displayLayout = 18`; `Message` enum, `encoded()`, `decode(type:payload:)` (nil for an unknown code), `ByteWriter.f32`, `ByteReader.finiteF32`. `PointerEvent` is the model: two `Float`s. Each payload type has a doc comment giving its bytes and what an older build does.
- `SidecarKit/Sources/SidecarKit/PointerMath.swift` -- `PointerMath.location(of:in:)` turns a touch's shares into a screen point (clamped). The new `position(of:in:)` is its inverse, unclamped.
- `SidecarKit/Sources/SidecarKit/PictureZoom.swift` -- `level`, `middle`, `visible`, `step(_:)`, `centre(on:)`, `reset()`, private `held(_:)` (keeps the view in the picture). `magnified` and `picturePoint` are read-only here.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `handle(_:)` (line 154): each host message is a `case`; `displayLayout` (line 183) is the model: stored on the main queue. Unknown cases fall to `case .message: break`.
- `SidecarKit/Sources/SidecarKit/ToneProbe.swift` -- `SoundReading` (line 140): the model for a reading the app writes as one line and the test parses (`line`, `init?(line:)`).
- `SidecarKit/Sources/SidecarKit/DesktopRules.swift` (line 132, `DesktopSendRule`), `DisplayChoice.swift` (line 261) -- the model for a small "send only what changed" rule with `checkEvery`.
- `Host/HostController.swift` -- `timers` made in `init` on the main run loop, each `MainActor.assumeIsolated`; `promote` (line 497) gives a new client new rules (`desktopRule`, `choiceSendRule`); `streaming(...)` (line 693) runs when a display is ready and after each resize; `tearDown()` (line 779); `sendDesktopsIfChanged()` (line 715) is the model for the guard `isStreaming, let pipeline, let client, pipeline.client === client`.
- `Host/Pipeline.swift` -- `displayID`, `@MainActor allDisplaysLayout` (`shownArea`: the part of the Mac the All Displays picture stands for).
- `Host/InputInjector.swift` -- read-only. `CGEvent(source: nil)?.location` reads the pointer (lines 85, 133); `bringPointerToDisplay` (line 174) takes the bounds of the display the phone's display mirrors.
- `Phone/StreamView.swift` -- `StreamView` passes `zoom` by value; `StreamUIView.zoom` `didSet` calls `placePicture()`; `dragged` and `scrolled` are the two gestures with a finger held down; `session` is `private let`.
- `Phone/PhoneApp.swift` -- `StreamScreen` owns `@State zoom` (line 480), builds `StreamView(session:zoom:…)` (line 521) and the three resets. `PhoneModel` needs no change.
- `Phone/InputDeck.swift` -- the two step sites, `stepZoom: { zoom.step($0) }` (lines 76, 118); `session` is in scope.
- `Phone/HingeMonitor.swift` -- the model for a value only simulator builds expose (`#if targetEnvironment(simulator)`).
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `// MARK: - Zoom` (line 2618) and its helpers (line 4484): `openTheZoomPair`, `tapZoom`, `stepIn`, `checkTheZoomButtons`, `checkACornerTap(lands:at:_:)`; `connect`, `chooseLaptopLayout`, `element`, `waitUntil`, `mac.send`, `mac.clear`. `appAngle()` (line 4402) reads an accessibility value. The four existing `testZoom…` tests send no position and must pass unchanged.
- `PhoneSimTests/StandInMac.swift` -- `send(_:)` already sends any `Message`. No change.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift` -- `testRoundTripsEveryMessage` (15), `testCodes1To10AreUnchangedAndTheVersionIsStill1` (199; asserts code 19 is unknown), `testABuildWithoutTheDisplayLayoutReadsPastIt` (484; the model for the older-build reader), `testNonFiniteInputIsRejected` (606). `PictureZoomTests.swift`, `PointerMathTests.swift` take the new cases.
- `AGENTS.md`, `.github/workflows/tests.yml` (comment above the `simulator` job, lines 62 to 105), `_bmad-output/test-artifacts/test-design/device-checklist.md` (line 5, line 13's "19 to 56", the Zoom section at line 168 with steps 52 to 56) -- all three describe what zoom does and what checks it.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `MessageType.pointerPosition = 19`, the `PointerPosition` payload (Design Notes) and `Message.pointerPosition`, encoded `[f32 x][f32 y]` and decoded with `finiteF32` -- the new message, INV-1.
- [x] `SidecarKit/Sources/SidecarKit/PointerMath.swift` -- add `PointerMath.position(of:in:)` and `PointerPositionSendRule` -- the Mac's maths and its "only when it moved" decision, testable without a Mac.
- [x] `SidecarKit/Sources/SidecarKit/PictureZoom.swift` -- add `pointerMargin`, `shows(_:)`, `follow(_:)`, the `pointer:` argument of `step`, and `ZoomReading`; reword `centre(on:)`'s and the type's comments -- the phone's decisions.
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- keep `pointerPosition` and call `onPointerPosition`, both on the main queue -- the phone and the viewer receive code 19.
- [x] `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `PointerMathTests.swift`, `PictureZoomTests.swift` -- one test or more per matrix row; move the "not a message yet" assertion to code 20 and add 19 to the code and round-trip lists -- proves the matrix.
- [x] `Host/Pipeline.swift`, `Host/HostController.swift` -- `Pipeline.pictureFrame` (the part of the Mac the picture stands for); a main-queue timer every `PointerPositionSendRule.checkEvery`, started when streaming starts and stopped in `tearDown`, that sends the position the rule returns; a new rule for each client in `promote`. Comments say it is UNVERIFIED on a real Mac -- E05-REQ-13.
- [x] `Phone/StreamView.swift` -- `StreamView` takes `zoom` as a binding; `StreamUIView` listens to its session's positions, follows unless a drag or two-finger scroll on the picture is in progress (and once when that ends), and, in simulator builds only, writes `ZoomReading.line` to its `accessibilityValue` on every position and zoom change -- E05-REQ-15, -16.
- [x] `Phone/PhoneApp.swift`, `Phone/InputDeck.swift` -- pass `$zoom` to `StreamView`; both step sites call `zoom.step($0, pointer: session.pointerPosition)`; update the comments on `zoom` -- E05-REQ-14.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- add the two tests in Design Notes and a `zoomReading()` helper -- E05-REQ-18.
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- say where pointer following lives, that code 19 exists, what the tests now cover (six zoom tests, 46 in all) and that the Mac sending positions is untested; in the checklist replace "shows the middle part of the picture and keeps it there" and add hands-on steps 57 and 58 (the view follows the trackpad's and the Mac's own mouse's pointer and stays put when the pointer is on another screen; a zoom step shows the pointer), and make line 13's range end at 58.

**Acceptance Criteria:**
- E05-REQ-13: The calculation from the Mac pointer's screen point and the shown part's frame to two numbers across and down shall live in `SidecarKit`, and the Mac app shall call it.
- E05-REQ-13: The pointer-position message shall decode to the two numbers it was encoded from, including numbers below 0 and above 1.
- E05-REQ-13: WHEN the Mac pointer moves while a phone is connected, the Mac app shall send that phone the pointer's position in the picture it shows. (Shown here by the send rule's tests and the Mac compile check; the sending itself is the story's "Untested" item.)
- E05-REQ-13: WHEN the Mac's own mouse or trackpad moves the pointer, the Mac app shall send the phone the new position. (Untested, as above.)
- E05-REQ-13: WHEN the stand-in Mac sends a position at 3x, the phone app shall report that position, within 0.001, within 1 s.
- E05-REQ-14: WHEN the zoom level changes, the phone app shall place the view so the Mac pointer is inside it.
- E05-REQ-15: WHILE zoomed, WHEN the Mac pointer moves outside the view, the phone app shall move the view so the pointer is inside it.
- E05-REQ-15: WHILE zoomed, WHEN the Mac pointer moves within the view, the phone app shall keep the view still.
- E05-REQ-16: IF the Mac pointer is outside the picture the phone shows, THEN the phone app shall keep the view where it is.
- E05-REQ-14: IF the Mac sends no pointer position, THEN the phone app shall zoom as story 1 does.
- E05-REQ-15: The phone app shall expose the last pointer position it received and the view's edges to UI tests as the picture's accessibility value, in simulator builds only.
- E05-REQ-18: The GitHub simulator check shall cover at least 8 positions stepping from the picture's top-left corner to its bottom-right at 3x, with the reported pointer inside the reported view after each.
- INV-1: The pointer-position message shall have code 19, and codes 1 to 18 shall keep their numbers and layouts.
- INV-2: `Wire.protocolVersion` shall stay 1, and a decoder that knows codes up to 18 shall skip the pointer-position message and decode the frame after it.
- INV-3: The Mac app shall declare no new private selector or function.
- E05-REQ-08 (must not change): WHILE a finger drags or two fingers scroll on the zoomed picture, the phone app shall keep the view still. (Compiled; no test reaches it.)

## Implementation Notes

- Built as planned: message code 19 (`PointerPosition`, two 4-byte numbers), `PointerMath.position` and `PointerPositionSendRule` for the Mac, `PictureZoom.follow`, `step(_:pointer:)` and `ZoomReading` for the phone; the Mac app looks at its pointer 60 times a second while streaming (`sendPointerPositionIfMoved`, `Pipeline.pictureFrame`); the stream view follows, except during a drag or two-finger scroll on the picture, and in simulator builds writes the reading to its accessibility value.
- **Deviation from Design Notes, who follows.** The Design Notes had the stream view work out the followed zoom from its own copy and hand it to its owner. Found while reading the diff: a tap on zoom in or zoom out changes the owner's zoom first, and a position arriving before the view was told would have been followed from the view's older copy and written back, undoing the step. `onFollow` now takes the position and the owner follows from its own zoom, writes it only when it moved, and answers with it; the view takes the answer at once, so the picture and the reading are never a step apart.
- **Added beyond the task list:** checklist steps 52 and 53 are reworded, because a zoom step now centres on the pointer, not on the picture's middle.
- **Not run:** the two new simulator tests are compiled only; they run on GitHub. They are the first to read the picture's accessibility value, which nothing here could try.
- **Known limits, left as they are:** the pointer's place is a share of the Mac's picture, and the view's is a share of the stream view at 1x (story 1's choice); the two are the same only while the picture fills the view, which is the steady state. In Built-in Display the position is worked out against the bounds of the display the phone's display copies; if macOS draws that copy with black bars, the position is off by the bars. Neither can be seen without the real Mac.
- **Message code:** 19 was the next free code in this worktree. If another ticket built at the same time also took 19, one of the two must take the next number before both are on main.

## Plan Change Log

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 6 findings — high 0, medium 0, low 4, false 0, maybe-false 2
- findings:
  - `[low]` `[patch]` the Mac stops reporting its pointer while its own menu is open (`Host/HostController.swift`, `startSendingPointerPosition`) — true: `Timer.scheduledTimer` fires only in the run loop's default mode, and the app's interface is a plain menu (`MenuBarExtra`, `Host/HostApp.swift`), which puts the run loop in a tracking mode while it is open. Fixed here (the implementer could not be continued in the same turn): the timer is made with `Timer(timeInterval:…)` and added to the main run loop's `.common` modes. Mac compile check passed afterwards. Like the rest of the Mac's sending it is untested on a real Mac.
  - `[maybe-false]` `[defer]` in Built-in Display the pointer is placed in another rectangle than touches (`Host/Pipeline.swift` `pictureFrame` against `Host/InputInjector.swift:50`) — the two rectangles are different calls, and whether macOS ever answers them differently cannot be told here. If they differ, the pointer's rectangle is the one the pointer really moves in, so the older touch mapping would be the wrong one. Settled by comparing the two bounds on the real Mac and by checklist step 57 (e). Deferred as medium (unverified).
  - `[low]` `[defer]` following is tied to the first session the stream view was made with (`Phone/StreamView.swift`, `Phone/InputDeck.swift`) — true, and the root cause is older than this change: the stream view keeps the session it was made with (story 1's deferred item). In that state the picture itself is already the old session's, so the missing following adds little. Deferred with that item's root cause; not fixed here, because it is not this ticket's.
  - `[maybe-false]` `[defer]` E05-REQ-18 and the story's Verify line are not yet shown; the two tests read an accessibility value from an element with the direct-interaction trait — the tests are compiled and have never run; whether the test runner returns that value cannot be told from the code. Settled by the first GitHub simulator run. Deferred as medium (unverified).
  - `[low]` `[reject]` the view holds still only once the drag or scroll recogniser has begun, so a position arriving between touch-down and that moment still moves the view (`Phone/StreamView.swift`) — true, but it needs the Mac's own mouse or the deck's trackpad to move the pointer out of the view in the fraction of a second between a finger touching the picture and starting to drag. The press is then still sent as the point under the finger on the picture as it is drawn at that moment. Not worth fixing: unlikely in everyday use, and the fix is new touch-tracking state, not a direct correction.
  - `[low]` `[reject]` the plan's record does not match what was built: tasks unticked, Plan Change Log empty, Design Notes still describe the first `onFollow` — a finding about this plan file that names no defect in the code. The tasks are ticked at finalize, the Plan Change Log is for plans sent back for re-planning (none was), and the change to `onFollow` is recorded under Implementation Notes, where deviations go.

## Design Notes

**The message.** Binary, like `PointerEvent`, because up to 60 are sent a second:

```swift
/// On the wire: `[f32 x][f32 y]`. 0…1 is inside the picture; below 0 or above 1 the pointer is
/// off the picture on that side. NaN and infinity are refused.
public struct PointerPosition: Equatable, Sendable {
    public var x: Float, y: Float
    public var isInPicture: Bool        // both 0…1, edges included
    public var place: CGPoint?          // the same two numbers, nil when not in the picture
}
```

`PointerMath.position(of: CGPoint, in: CGRect) -> PointerPosition?` is `(point − frame.origin) / frame.size`, never clamped; nil for a frame with no width or height, a null or infinite frame, or a point that is no number, so the Mac can never send NaN. `PointerPositionSendRule`: `checkEvery = 1.0 / 60`, `lastSent`, `check(_ position: PointerPosition?) -> PointerPosition?` (nil when the position is nil or equals `lastSent`).

**The Mac.** `Pipeline.pictureFrame` (`@MainActor`): `allDisplaysLayout?.shownArea`, else the bounds of the display the phone's display mirrors, else `CGDisplayBounds(displayID)` (the same choice `bringPointerToDisplay` makes). The timer reads `CGEvent(source: nil)?.location`, which is the pointer whoever moved it, so the phone's trackpad, taps and the Mac's own mouse are one case. The first tick of a session sends the position as it stands. No backlog check: a message is 13 bytes.

**Following.** One rule, in `PictureZoom.follow(_ pointer: PointerPosition)`:
- Nothing when the pointer is not in the picture, or `shows(place)`: inside `visible`, edges included, with 0.000001 of slack for rounding.
- Otherwise each axis on which the pointer is outside moves the least that puts the pointer `pointerMargin / level` inside the edge it crossed (`pointerMargin = 0.125`, an eighth of the view), then `held`. An axis on which it is inside does not move.
- Why a margin: with none the pointer would sit exactly on the right or bottom edge and its arrow, drawn right and down from that point, would be out of sight. Why not follow inside the margin band too: E05-REQ-15 says a move within the view keeps the view still.

**A step.** `step(_ button: ZoomButton, pointer: PointerPosition? = nil)`: an "off" button still changes nothing; otherwise the level changes and the view is centred on the pointer when it is in the picture (`held(place)`), else the middle is kept as today. Centring, not the follow rule, because a step is the user asking to see what the pointer is on, with room around it.

**The phone's wiring.** `StreamUIView` sets `session.onPointerPosition` in `init` and tells its owner through `var onFollow: ((PictureZoom) -> Void)?`, which `StreamView.updateUIView` sets to write the binding; the new zoom comes back through `updateUIView`. It reads `session.pointerPosition`, so nothing is published per position. A flag set from `.began` to `.ended/.cancelled/.failed` of `dragged` and `scrolled` holds the view still; when it clears, `follow` runs once with the last position.

**The reading.** `ZoomReading(pointer: PointerPosition?, view: CGRect)`, `line` = `pointer=0.25000,0.75000;view=0.20833,0.20833,0.54167,0.54167;` (view as left, top, right, bottom; `pointer=none;` before any position), `init?(line:)`.

**The two simulator tests** (Laptop layout "On", no AXe; each mirrors the app with its own `PictureZoom` and compares `zoomReading().view` with `visible`, accuracy 0.0001):
1. `testZoomFollowsThePointerTheMacReports`: reading `pointer=none`, view whole; `stepIn(3)`, view 0.3333 to 0.6667 and a corner tap at 0.333 (no position yet: story 1). Send (0.25, 0.25), then (0.75, 0.75): `waitUntil(1)` the reported pointer is within 0.001, and it is inside the view. Nine positions (0, 0) to (1, 1) by 0.125: after each the reported pointer is inside the reported view, the view is inside 0…1, and it equals the mirror's. Then (0.7, 0.7), (0.8, 0.95), (1, 1): view unchanged. Then (−0.1, 0.5), (1.1, 0.5), (0.5, −0.2), (0.5, 1.3): reported, view unchanged. Last, `checkACornerTap(lands: 0.667, …)`: touches still land under the finger. The session is open.
2. `testZoomStepsKeepTheReportedPointerInView`: at 1x send (1, 0.5) and wait for it; three taps on zoom in: after each the pointer is inside the view and the view equals the mirror's (x 0.6667 to 1 at 3x); three taps on zoom out the same, back to the whole picture. Then send (1.2, 0.5); one tap on zoom in: view 0.1667 to 0.8333 both ways.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, including the new position, message, send-rule, follow, step and reading tests.
- `xcodegen generate` -- expected: the project is written; `git status` shows no tracked `Info.plist` or entitlements file changed.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED (signed, as AGENTS.md requires; the app is not started).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarViewer -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator and runs no test).

**Manual checks (if no CLI):**
- The two new simulator tests run only on GitHub. Until that run is read they are compiled, not passed: say so.
- Untested by anything, for the user to try: the real Mac app sending its pointer position (from the phone's trackpad and from the Mac's own mouse), which frame it uses in Built-in Display and All Displays, the view holding still under a dragging finger, and how the picture looks as it follows.

## Auto Run Result

Status: built

**Summary.** While the picture is magnified on the phone, the part that shows now follows the Mac's pointer. The Mac app sends the phone where its pointer is in the picture, in a new message (code 19), about 60 times a second while the pointer moves. A tap on zoom in or zoom out centres the part that shows on the pointer; after that the part moves only when the pointer leaves it, and stays still while a finger drags or two fingers scroll on the picture. With no position (an older Mac) or the pointer on another screen, zoom behaves as story 1 left it. `Wire.protocolVersion` is still 1.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Wire.swift` -- message code 19 and its payload, `PointerPosition`.
- `SidecarKit/Sources/SidecarKit/PointerMath.swift` -- `PointerMath.position` (the pointer's place in the picture) and `PointerPositionSendRule` (send only when it moved).
- `SidecarKit/Sources/SidecarKit/PictureZoom.swift` -- `follow`, `shows`, `step(_:pointer:)`, `pointerMargin`, and `ZoomReading`, the line the simulator tests read.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- keeps the last position and calls `onPointerPosition`, on the main queue.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `PointerMathTests.swift`, `PictureZoomTests.swift` -- 19 new tests and three existing ones extended.
- `Host/Pipeline.swift`, `Host/HostController.swift` -- `pictureFrame`, and the timer that reads the pointer and sends its position while streaming.
- `Phone/StreamView.swift`, `Phone/PhoneApp.swift`, `Phone/InputDeck.swift` -- the stream view follows the pointer and, in simulator builds, publishes the reading; the zoom buttons pass the last position to a step.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `testZoomFollowsThePointerTheMacReports`, `testZoomStepsKeepTheReportedPointerInView` and their helpers.
- `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- where following lives, what is covered and what is untested; hands-on steps 57 and 58.
- this plan.

**Review findings.** Quick lens, 6 findings: low 4, maybe-false 2, high 0, medium 0, false 0.
- Patches applied: 1 (low) -- the Mac's pointer timer also runs while the Mac app's own menu is open.
- Deferred: 3 -- the two new simulator tests have never run (medium, unverified); in Built-in Display the pointer and touches are placed against different rectangles, which may or may not differ on a real Mac (medium, unverified); after the Mac's connection replaces a live session the stream view listens to the old session (low; root cause older than this change).
- Rejected: 2 -- a position arriving in the instant between a finger touching the picture and starting to drag can still move the view (low: unlikely in everyday use, and the fix is new touch-tracking state); the plan's own record (a finding about the plan file that names no defect in the code).

**Follow-up review recommended:** false. Patched this pass: high 0, medium 0, low 1.

**Verification performed** (re-run after the review patch).
- `cd SidecarKit && swift test` -- 412 tests, 0 failures.
- `xcodegen generate` -- project written; no tracked `Info.plist` or entitlements file changed.
- Mac app compile (`SidecarHost`, signed, not started) -- BUILD SUCCEEDED.
- Viewer compile (`SidecarViewer`, unsigned) -- BUILD SUCCEEDED.
- Phone compile (`SidecarPhone`, generic iOS, unsigned) -- BUILD SUCCEEDED.
- Simulator tests compile (`SimulatorCheck`, `build-for-testing`) -- TEST BUILD SUCCEEDED. No simulator was started and no simulator test ran.
- Matrix test audit: each of the 17 matrix rows has a `SidecarKit` test that ran and passed.

**Residual risks.**
- The two new simulator tests are compiled, not passed: they run only on GitHub, and they are the first to read a value from the picture's own accessibility element.
- The real Mac app sending its pointer position is untested by anything: reading the pointer, the rectangle it is placed in for each display choice, and the timer. The story lists this as the user's to try; checklist steps 57 and 58 say how.
- The view holding still under a dragging finger, and how the picture looks as it follows, are untested by anything.
- The pointer's place is a share of the Mac's picture and the view's a share of the stream view; they agree only while the picture fills the view, the steady state.
- Message code 19 was free in this worktree; a ticket built at the same time that also took 19 would have to be renumbered before both reach main.
- No execution task is unfinished.
