---
title: 'Zoom in and out with taps landing on the right spot'
type: feature
ticket: '1'
created: '2026-12-06'
status: done
baseline_revision: 'b483fe1ed7c981a0a7d9740b5a9545fe7196288d'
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
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
warnings: [oversized]
deferred:
  - summary: >-
      The four new simulator tests and the three changed Zoom-pair tests have never run, so E05-REQ-18 (the simulator check covers zoom and passes) is not yet shown.
    evidence: |-
      They run only on GitHub ("Phone app in the iPhone Duo simulator"); this build compiled them (TEST BUILD SUCCEEDED) and did not push. Reading them against the app code found no wrong expectation.
      What settles it: the GitHub simulator check on this branch once it is pushed. Their tolerances (0.015 on a corner tap, 0.02 to 0.03 on a drag) and the AXe two-finger tap on the picture are new and unproven.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift (the four testZoom… tests)
    severity: medium (unverified)
  - summary: >-
      testZoomLeavesTheTrackpadsSpeedAsItWas may fail its 10% limit from timing alone on a slow runner.
    evidence: |-
      Zoom never touches the trackpad code, so the two strokes differ only in when their movement callbacks arrive. PointerTracker.delta works out speed from CACurrentMediaTime gaps floored at 1/240 s: a 40 pt/s stroke delivered evenly is multiplied by about 1.07, the same movement delivered 1/240 s apart by about 1.27. By that arithmetic more than half of one stroke's callbacks would have to arrive in bursts, and none of the other's, to reach 10%. The 10% limit is the story's own (E05-REQ-09), so it was not widened.
      What settles it: the two distances the test prints in its first GitHub runs.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift (testZoomLeavesTheTrackpadsSpeedAsItWas); SidecarKit/Sources/SidecarKit/PointerTracker.swift:24
    severity: medium (unverified)
  - summary: >-
      When a connection the Mac starts takes a live session's place, the stream view keeps drawing and sending touches to the old, stopped session; the zoom's return to 1x on that swap is therefore untested.
    evidence: |-
      Older than this change. StreamUIView holds its session as `private let session` set once in StreamView.makeUIView; updateUIView never replaces it and nothing gives StreamScreen or StreamView an `.id`, while PhoneModel.incomingStateChanged stops the old session and puts the new one in the same StreamScreen. This change only added `zoom.reset()` to the existing `.onChange(of: ObjectIdentifier(session))`.
      The simulator test's reconnect goes through Disconnect and the list of Macs, which builds a new StreamScreen, so it would pass without that reset. What happens on a real phone when the swap occurs is unverified; settle it by connecting from the Mac menu during a live session and touching the picture.
    location: >-
      Phone/StreamView.swift:12; Phone/PhoneApp.swift:268; Phone/PhoneApp.swift:601
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E05-REQ-01, E05-REQ-02, E05-REQ-03, E05-REQ-04, E05-REQ-05, E05-REQ-06, E05-REQ-07, E05-REQ-08, E05-REQ-09, E05-REQ-10, E05-REQ-11, E05-REQ-12, E05-REQ-17, E05-REQ-18

**Problem:** The laptop deck's zoom out and zoom in buttons are drawn "off" and do nothing, so small Mac text cannot be enlarged on the phone.

**Approach:** The phone keeps one zoom state for the picture on screen (one of 1x, 1.5x, 2x, 3x, 4x, and which part of the picture is in the middle of the view). The stream view magnifies the picture inside its unchanged frame and sends every touch through one zoom-aware mapping; the two buttons step the state; it returns to 1x when the deck goes away, on a new session and when the Mac reports another display choice. The arithmetic lives in `SidecarKit` with tests; the GitHub simulator check proves the rest.

## Boundaries & Constraints

**Always:**
- No binding invariant (the story lists none): phone app, `SidecarKit` and tests only; no new message and no change to `Wire.swift`.
- A zoom change sends the Mac nothing, and the stream view's own frame (what `onResize` reports as the screen size) is the same at every level.
- A step keeps the middle of the view where it was, moved only as far as keeping the view inside the picture needs.
- The Zoom pop-out stays open after a step and closes by today's rules (E01-REQ-23, -24, -25). A touch on a half that is "off" gives no vibration and does nothing, and still never reaches what lies under the capsule.
- The picture's gestures stay: tap clicks, drag drags, two-finger tap right-clicks, two-finger drag scrolls, three-finger tap shows the controls.
- Zoom out and zoom in keep the labels "Zoom out" / "Zoom in" and the identifiers `deck-zoom-out` / `deck-zoom-in`.
- Checks run here are `swift test` and compile checks only; the simulator tests are written here and run by GitHub.

**Never:**
- Following the Mac pointer, a pointer-position message, or any change under `Host/`: ticket 5.2.
- Pinch to zoom, a slower trackpad while zoomed, changing a Mac display (epic non-goals). `Phone/TrackpadView.swift` is not edited.
- A launch-environment switch, invisible view or accessibility value added only so a test can read the zoom level: the tests read where taps arrive and which button is "off".
- Booting or driving a simulator, the Mac app or the phone on this Mac; hand-editing `SidecarMini.xcodeproj`, `*/Info.plist` or entitlements.

## I/O & Edge-Case Matrix

"Share" = a fraction of the view's or picture's width and height, 0 to 1. Rows are `PictureZoom` cases for `PictureZoomTests`.

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E05-REQ-01, -02 | Step up | 1x, zoom in × 5 | 1.5, 2, 3, 4, then 4 again | A step on an "off" button changes nothing |
| E05-REQ-03 | Step down | 4x, zoom out × 5 | 3, 2, 1.5, 1, then 1 again | Same |
| E05-REQ-04, -05 | Off states | each level | zoom out off only at 1x; zoom in off only at 4x | No error expected |
| E05-REQ-01..05 | Top-left corner, view centred | each level; view = picture | picture point 0, 0.1667, 0.25, 0.3333, 0.375 across and down (accuracy 0.0001) | No error expected |
| E05-REQ-07 | View pushed to each corner | 4x, middle set to (0,0), (1,0), (0,1), (1,1), (−1,−1), (2,2) | shown part stays inside (0,0,1,1): e.g. (0,0,0.25,0.25) and (0.75,0.75,0.25,0.25) | Clamped |
| E05-REQ-07 | Step out from a corner | 4x showing (0,0,0.25,0.25), zoom out | 3x showing (0,0,⅓,⅓) | Middle moved only as far as needed |
| E05-REQ-08 | Touch at 2x, centred | view (10,20,600,400) = picture; view's centre, then its top-left corner | (0.5, 0.5), then (0.25, 0.25) | No error expected |
| E05-REQ-08 | Two-finger midpoint | same state; midpoint of two touches at the top-left corner | (0.25, 0.25): the one mapping serves one and two fingers | No error expected |
| E05-REQ-08 | 1x is today's mapping | 1x; picture rect larger than the view (aspect fill) | `(point − picture.origin) / picture.size`, unchanged | No error expected |
| E05-REQ-08 | Magnified frame agrees with the mapping | any level and middle; a view point | the point of the magnified view rect under it maps back to the same picture point | No error expected |
| E05-REQ-10, -11, -12 | Reset | 3x, middle off-centre | 1x, middle (0.5, 0.5) | No error expected |
| E05-REQ-02, -03 | Which half of the pair | point by x: left half, right half, left or right of the capsule (layouts A, B, C) | zoom out, zoom in, nil | No error expected |

</intent-contract>

## Code Map

- `Phone/StreamView.swift` -- `StreamUIView`: `layoutSubviews` sets `session.sink.layer.frame = bounds` and reports `bounds.size` through `onResize`; `send(_:_:_:)` (line 122) is the one place every picture gesture turns a point into a `PointerEvent`, against `session.sink.videoRect(in: bounds)`. Both get the zoom here; nothing else in the file changes.
- `SidecarKit/Sources/SidecarKit/VideoSink.swift` -- `videoRect(in:)`: where the picture lies at 1x (aspect fill; equals `bounds` when no picture has arrived, as with the stand-in Mac). Read-only.
- `Phone/PhoneApp.swift` -- `StreamScreen` (line 464): owns `showsMore` / `showsDisplays` as `@State`, builds `StreamView` and `InputDeck`, and already has `.onChange(of: laptop)` (deck gone) and `.onChange(of: ObjectIdentifier(session))` (another session). `model.displayChoice` is the choice the Mac reported. A new connection from the list of Macs builds a new `StreamScreen`. `PhoneModel` needs no change.
- `Phone/InputDeck.swift` -- owns `zoomPairOpen`; passes values to `DeckButtonRowRepresentable` (layout A) and `SideButtonDeck` (B, C), as `extraKeysOpen` is passed.
- `Phone/SideButtonDeck.swift` -- `update(_:)` hands values to `view.buttons` (a `DeckButtonRowView`).
- `Phone/DeckButtonRow.swift` -- `DeckButtonRowView` draws all three layouts. `target(at:)` gives `.zoomPair` for the capsule; `touchesBegan` `continue`s on `.zoomPair` (line 296); in layout C `found = started.pressed`, nil for a swallowed touch; `touchesMoved` / `finish` handle slide-off and lift for buttons; `sawTouchDown` keeps the pair open for touches on the pair or the Zoom button (keep). `ZoomPairView` (line 665) draws both icons at `ZoomButton.isWired ? 1 : 0.35` with `.notEnabled`, which is what the checks read as `isEnabled`.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `ZoomButton` (line 151, `isWired = false`), `DeckTarget.zoomPair`, `DeckLayoutA.ZoomPair` (`capsule`, `buttons`: the two halves; used by A, B and C frames; in layout A the row view's x is the deck's x).
- `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` -- layout C's rule: `owner(...)` returns `.swallowed(.zoomPair)` for the open pair.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift` (line 142) and `DeckTouchRuleTests.swift` (`testTheOpenZoomPair`, line 229) -- assert `ZoomButton.isWired == false` and `.swallowed(.zoomPair)`.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- three tests assert both halves "off" and tap `[zoomIn, zoomOut]`: `testTheZoomPairOpensAndClosesOnATouchOutside` (725), `testLayoutBZoomPairOpensOverTheTrackpadAndCloses` (1172), `testLayoutCExtraKeysAndZoomPairShowOnTheTrackpad` (1512). Helpers to reuse: `connect`, `chooseLaptopLayout`, `openControls`, `element`, `near`, `waitUntil`, `waitUntilGone`, `pointers`, `trackpadMoves`, `mac.screens`, `mac.clear()`, `unfoldWithTheFoldAcross`, `requireAXePointsMatchTheTests`, `requireAppAngle`, `keepScreenshot`; `testTapAndDragSendTheTouchedPlaces` (207) is the model for tap and drag checks, `testFoldingSplitsTheScreenAndReportsEachSize` (2617) for hinge steps.
- `PhoneSimTests/FoldHelper.swift` -- `setHinge`, `twoFingerTap(_:_:)` (AXe `gesture two-finger-tap`, already in `fold-helper.py`; GitHub installs AXe 2.2.0). No change.
- `PhoneSimTests/StandInMac.swift` -- `reportsDisplayChoice` (sent after hello) and `send(.displayChoice(DisplayChoiceReport(choice:)))` already exist; it records every message; the phone sends `.keyframeRequest` only in answer to a video frame. No change.
- `AGENTS.md`, `.github/workflows/tests.yml` -- both describe what the simulator check and the `SidecarKit` tests cover.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/PictureZoom.swift` -- new `PictureZoom` value (Design Notes): levels, `isOff`, `step`, `centre(on:)`, `reset`, `visible`, `magnified(_:in:)`, `picturePoint(under:view:picture:)` -- the decisions, testable without a phone.
- [x] `SidecarKit/Tests/SidecarKitTests/PictureZoomTests.swift` -- new; one test per matrix row above -- proves E05-REQ-07 and the touch mapping.
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- delete `ZoomButton.isWired`; add `ZoomPair.button(at:)` (half by x, nil outside the capsule's x range); reword `DeckTarget.zoomPair`'s comment -- the halves are live now.
- [x] `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` -- a touch starting on the open pair is `.press(.zoomPair)`; its `lift()` stays `.nothing` (the view steps the zoom); update comments -- lets layout C's view take the touch as a press.
- [x] `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- drop the `isWired` assertions, expect `.press(.zoomPair)`, add `ZoomPair.button(at:)` cases for A, B and C frames -- keep the package's tests true.
- [x] `Phone/StreamView.swift` -- `StreamView` takes `zoom: PictureZoom`; `StreamUIView.zoom` re-places the picture layer (no animation) and clips to bounds; `send` maps through `picturePoint` -- picture magnified, touches under the finger, size reported unchanged.
- [x] `Phone/PhoneApp.swift` -- `StreamScreen` holds `@State zoom`, passes it to `StreamView` and as a binding to `InputDeck`, and resets it when `laptop` turns false, when the session object changes and when `model.displayChoice` changes -- the three returns to 1x.
- [x] `Phone/InputDeck.swift`, `Phone/SideButtonDeck.swift` -- carry the "off" halves and a step callback to the buttons view in all three layouts; update the doc comments that say the pair is "off".
- [x] `Phone/DeckButtonRow.swift` -- a touch on a live half: vibration, pressed look, one step when the finger lifts from the half it started on (not after sliding off or a cancel); an "off" half behaves as the pair does today. `ZoomPairView` shows each half's off and pressed state and sets `.notEnabled` only on an "off" half.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- update the three existing Zoom-pair tests (zoom in is enabled at 1x, zoom out is "off"; the two taps step in and back out, and in B and C zoom out reads enabled after the first tap and "off" after the second); add the four tests in Design Notes -- E05-REQ-18.
- [x] `AGENTS.md`, `.github/workflows/tests.yml` -- say where zoom lives, what the simulator check and `SidecarKit` tests now cover, and that the magnified picture itself is untested (the stand-in Mac sends no picture); raise the workflow comment's test count.

**Acceptance Criteria:**
- E05-REQ-01, E05-REQ-02: WHEN the user taps zoom in below 4x, the phone app shall show the picture at the next higher level: 1.5x, 2x, 3x, then 4x.
- E05-REQ-03: WHEN the user taps zoom out above 1x, the phone app shall show the picture at the next lower level: 3x, 2x, 1.5x, then 1x.
- E05-REQ-04: WHILE the picture is at 1x, the phone app shall show zoom out "off".
- E05-REQ-05: WHILE the picture is at 4x, the phone app shall show zoom in "off".
- E05-REQ-04, E05-REQ-05: WHILE the picture is at 1.5x, 2x or 3x, the phone app shall show zoom out not "off".
- E05-REQ-04, E05-REQ-05: WHILE the picture is at 1.5x, 2x or 3x, the phone app shall show zoom in not "off".
- E05-REQ-06: WHEN the zoom level changes, the phone app shall send the Mac no message.
- E05-REQ-06: WHILE zoomed, the phone app shall report to the Mac the same screen size as at 1x.
- E05-REQ-07: WHILE zoomed, the phone app shall keep the view inside the picture's edges.
- E05-REQ-08: WHILE zoomed, WHEN a finger taps the picture, the phone app shall send the Mac a click at the point under that finger.
- E05-REQ-08: WHILE zoomed, WHEN a finger drags on the picture, the phone app shall send each point of the drag as the point under that finger.
- E05-REQ-08: WHILE zoomed, WHEN two fingers tap or scroll on the picture, the phone app shall place the Mac pointer at the point under the fingers.
- E05-REQ-09: WHILE zoomed, the trackpad shall send the Mac the same movement for a finger movement as at 1x.
- E05-REQ-10: WHEN the deck goes away, the phone app shall return the picture to 1x.
- E05-REQ-11: WHEN the phone connects to the Mac, the phone app shall show the picture at 1x.
- E05-REQ-12: WHEN the display choice changes, the phone app shall return the picture to 1x.
- E05-REQ-17: Zoom out and zoom in shall keep the VoiceOver labels "Zoom out" and "Zoom in".
- E05-REQ-17: Zoom out and zoom in shall keep the test identifiers `deck-zoom-out` and `deck-zoom-in`.
- E05-REQ-18: The GitHub simulator check shall cover each step up and down, both "off" states, a tap while zoomed and the three returns to 1x.

## Implementation Notes

- Built as planned: `PictureZoom` in SidecarKit holds the level and the part that shows; `StreamScreen` keeps one as `@State`; the stream view's frame never changes and only the video layer is magnified and clipped; the pair's two halves are wired once in `DeckButtonRowView` for layouts A, B and C; nothing is sent to the Mac.
- **Deviation from Design Notes, test order.** `testZoomReturnsTo1xWhenTheDeckGoesOnReconnectAndOnANewDisplayChoice` checks the three returns in the order deck goes away, another display choice, Disconnect and connect again (the Design Notes had reconnect second). Reconnect is last because its check, a tap in the picture's corner, needs no deck, and no test has shown that a screen made while the phone is already bent gets the deck back at once; after reconnecting the buttons are checked only if the deck is back. All three returns are still each checked by a corner tap landing at 0.
- **Added at review:** `_bmad-output/test-artifacts/test-design/device-checklist.md`, which the task list had left out: its paragraph on the simulator check no longer lists zoom out and zoom in as not built, and a new "Zoom" section has hands-on steps 52 to 56.
- **Not run:** the four new simulator tests and the three changed ones are compiled only; they run on GitHub. How the magnified picture looks is untested by anything (the stand-in Mac sends no picture), and so is the real hinge.
- **Left alone, outside this ticket:** `EXPERIENCE.md` still says zoom out and zoom in stay "off" until this epic is built. The checklist's new Zoom paragraph says the phone keeps the middle of the picture in view; the next story (following the Mac's pointer) will have to change that sentence.

## Plan Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 5 findings — high 0, medium 1, low 1, false 0, maybe-false 3
- findings:
  - `[medium]` `[patch]` `device-checklist.md` still listed zoom out and zoom in as "not built yet" and said nothing about zoom — true: line 5 named them and the file had no zoom step, so a person following the checklist would never look at the magnified picture, which no automated test sees. Fixed by the implementer: line 5 corrected and says what the four zoom tests cover and that the check never sees the magnified picture; new "Zoom" section with steps 52 to 56; line 13's list of steps the local check cannot cover now ends at 56.
  - `[maybe-false]` `[defer]` `testZoomLeavesTheTrackpadsSpeedAsItWas` can exceed its 10% limit by timing alone — the mechanism is real (`PointerTracker.delta` uses wall-clock gaps floored at 1/240 s, gain about 1.07 even and about 1.27 in bursts), but more than half of one stroke's callbacks would have to arrive in bursts to reach 10%; whether GitHub's runner does that cannot be told from the code. Settled by the distances the test prints in its first runs. Deferred as medium (unverified); the limit is the story's and was not widened.
  - `[maybe-false]` `[defer]` E05-REQ-18 and "the simulator check covers zoom and passes" are not yet shown — the tests are compiled and have never run; whether they pass cannot be told here. Settled by the GitHub simulator check once the branch is pushed. Deferred as medium (unverified).
  - `[maybe-false]` `[defer]` the reset on a session taking another's place has no test, and the stream view it resets stays tied to the old session — the stale view is older than this change (`StreamUIView`'s `private let session`, no `.id`, `updateUIView` never replaces it; this diff only added `zoom.reset()` to an `onChange` that was already there), and its effect on a real phone cannot be told from the code. The missing test is low by itself: the story's reconnect (E05-REQ-11) is Disconnect and connect again, which the test covers. Deferred as medium (unverified).
  - `[low]` `[patch]` test 4 runs in another order than the plan's Design Notes and the plan did not record it; the eleven tasks were unticked — true, and the coverage of the three returns to 1x is unchanged (each is a corner tap landing at 0). Fixed: the deviation and its reason are recorded under Implementation Notes; the tasks are ticked at finalize.

## Design Notes

**The value.** Positions are shares of the stream view at 1x, which is the picture whenever the Mac's display matches the view (the steady state).

```swift
public struct PictureZoom: Equatable, Sendable {
    public static let levels: [CGFloat] = [1, 1.5, 2, 3, 4]
    public private(set) var level: CGFloat      // starts 1
    public private(set) var middle: CGPoint     // starts (0.5, 0.5); clamped to [0.5/level, 1 − 0.5/level]
    public var visible: CGRect                  // origin middle − 0.5/level, size 1/level
    public func isOff(_ button: ZoomButton) -> Bool
    public mutating func step(_ button: ZoomButton)
    public mutating func centre(on point: CGPoint)   // only tests call it until ticket 5.2
    public mutating func reset()
    public func magnified(_ rect: CGRect, in view: CGRect) -> CGRect
    public func picturePoint(under point: CGPoint, view: CGRect, picture: CGRect) -> CGPoint
}
```

`picturePoint`: first the 1x point shown under the finger, `view.origin + visible.origin × view.size + (point − view.origin) / level`, then today's `(that − picture.origin) / picture.size`. `magnified` is its inverse for rectangles: `magnified(view, in: view)` has size `view.size × level` and origin `view.origin − visible.origin × view.size × level`.

**Drawing.** The stream view's frame never changes. Place the video layer from `magnified(bounds, in: bounds)` with implicit animations off, as `layoutSubviews` does today. Prefer keeping the layer's `bounds` at the view's size and magnifying with `position` plus an affine scale, so the video layer is never laid out at four times the screen; set `clipsToBounds` so the picture cannot cover the margin or the deck.

**The pair's touches.** One path for A, B and C in `DeckButtonRowView`: the half comes from `ZoomPair.button(at:)`, "off" from the values `InputDeck` passes. Keep repeating the existing per-touch pattern (`TouchState`, `slidOff`) for the pair; do not move it into `DeckTouchRule`, which only layout C uses. Pressed look: a 30-pt circle of `{colors.key-pressed}` (`UIColor(white: 0.58, alpha: 1)`) behind the icon.

**The four simulator tests** (names contain "Zoom"). A tap on the picture closes the pop-out and still clicks, so each test reopens the pop-out with `deck-zoom` before the next step. "Corner tap" = a tap 2 pt inside the stream element's top-left corner (a touch on the very edge can miss the view); the expected point comes from `PictureZoom.picturePoint` for that point and must also be within 0.01 of the story's number.
1. `testZoomStepsThroughFiveLevelsAndEachCornerTapLands` (Laptop layout "On", no AXe): at 1x zoom out is not enabled and zoom in is; after `mac.clear()`, four taps on zoom in and four on zoom out with the pop-out staying open, the expected enabled states at each level, and then `mac.messages` empty (no message, so no screen size change); then up again with a corner tap after each step arriving at 0.167, 0.25, 0.333, 0.375, a tap on the "off" zoom in at 4x changing nothing, and down through 0.333, 0.25, 0.167 to 0; `mac.screens.count` as before.
2. `testZoomLeavesTheTrackpadsSpeedAsItWas` (no AXe): the same 120-pt stroke on `trackpad-pad` at 1x and at 4x, at `XCUIGestureVelocity(40)` so the trackpad's acceleration adds little; the two `trackpadMoves` totals differ by no more than 10%.
3. `testZoomedAt2xATapADragAndTwoFingersLandUnderTheFinger` (AXe: `ping`, `unfoldWithTheFoldAcross`, "On", `requireAXePointsMatchTheTests`): at 2x a tap on the view's centre arrives at (0.5, 0.5) and a corner tap at (0.25, 0.25); a drag from the centre to the corner arrives as a press near (0.5, 0.5), three or more drag points and a release near (0.25, 0.25); `FoldHelper.twoFingerTap` 40 pt apart with its midpoint 30 pt in from the corner arrives as a right press and release within 0.02 of `picturePoint` for that midpoint.
4. `testZoomReturnsTo1xWhenTheDeckGoesOnReconnectAndOnANewDisplayChoice` (AXe hinge; `mac.reportsDisplayChoice = .external`; `addTeardownBlock` opens the hinge again): bent to 90°, at 3x (corner tap at 0.333) each time: hinge 180° → corner tap at 0, and bent again zoom out is "off"; Disconnect and connect again → corner tap at 0; `mac.send(.displayChoice(DisplayChoiceReport(choice: .builtIn)))` → zoom out turns "off" and the corner tap arrives at 0.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, including `PictureZoomTests`.
- `xcodegen generate` -- expected: the project is written; `git status` shows no change to tracked `Info.plist` or entitlements files.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator and runs no test).

**Manual checks (if no CLI):**
- The four new simulator tests and the three changed ones run only on GitHub ("Phone app in the iPhone Duo simulator"). Until that run is read they are compiled, not passed: say so.
- Untested by anything: how the magnified picture looks (the stand-in Mac sends no picture), and the real hinge sensor.

## Auto Run Result

Status: built

**Summary.** The deck's zoom out and zoom in buttons now work in layouts A, B and C. They step the Mac's picture on the phone through 1x, 1.5x, 2x, 3x and 4x; zoom out is drawn "off" only at 1x and zoom in only at 4x. The picture is magnified inside the stream view's unchanged frame, every touch is sent as the point of the picture under the finger, the Mac is told nothing, and the picture returns to 1x when the deck goes away, when another session starts and when the Mac reports another display choice.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/PictureZoom.swift` -- new: the five levels, which button is "off", the view kept inside the picture, where the picture is drawn and which point is under a finger.
- `SidecarKit/Tests/SidecarKitTests/PictureZoomTests.swift` -- new: 12 tests, one or more per matrix row.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `ZoomButton.isWired` removed; `ZoomPair.button(at:)` says which half a touch is on.
- `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` -- a touch starting on the open pair is a press of the pair, no longer swallowed.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- follow those two changes; new test for the halves in A, B and C.
- `Phone/StreamView.swift` -- magnifies and clips the picture layer; maps touches through `PictureZoom`.
- `Phone/PhoneApp.swift` -- `StreamScreen` keeps the zoom and resets it on the three returns to 1x.
- `Phone/InputDeck.swift`, `Phone/SideButtonDeck.swift` -- pass the "off" halves and the step to the buttons view.
- `Phone/DeckButtonRow.swift` -- the pair's halves: pressed look, "off" look, one step on lift.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- three Zoom-pair tests updated, four `testZoom…` tests added.
- `AGENTS.md`, `.github/workflows/tests.yml` -- where zoom lives, what is covered, what is untested.
- `_bmad-output/test-artifacts/test-design/device-checklist.md` -- simulator-check paragraph corrected; hands-on "Zoom" steps 52 to 56.
- this plan.

**Review findings.** Quick lens, 5 findings: medium 1, low 1, maybe-false 3, high 0, false 0.
- Patches applied: 2 (medium 1, low 1; high 0) -- the device checklist brought in step with zoom; the test-order deviation recorded in Implementation Notes.
- Deferred: 3, each medium (unverified) -- the simulator tests have never run; the trackpad-speed test's 10% limit might be exceeded by timing on a slow runner; the stream view keeps the old session when the Mac's connection takes a live one's place (older than this change).
- Rejected: none.

**Follow-up review recommended:** false. Patched this pass: high 0, medium 1, low 1.

**Verification performed** (re-run after the review patch).
- `cd SidecarKit && swift test` -- 393 tests, 0 failures; the 12 `PictureZoomTests`, `testWhichHalfOfTheZoomPairATouchIsOn` and `testTheOpenZoomPair` each ran and passed.
- `xcodegen generate` -- project written; no tracked `Info.plist` or entitlements file changed.
- Phone compile (`SidecarPhone`, generic iOS, unsigned) -- BUILD SUCCEEDED.
- Simulator tests compile (`SimulatorCheck`, `build-for-testing`) -- TEST BUILD SUCCEEDED. No simulator was started and no simulator test ran.
- Matrix test audit: each of the 12 matrix rows has a `SidecarKit` test that ran and passed.

**Residual risks.**
- The four new simulator tests and the three changed ones are compiled, not passed: they run only on GitHub. E05-REQ-18 is unproven until that run is read.
- How the magnified picture looks is untested by anything; the checklist's steps 52 to 56 are the only check, on the real Mac and iPhone.
- The simulator tests' tolerances and the AXe two-finger tap on the picture are new and unproven.
- No execution task is unfinished.
