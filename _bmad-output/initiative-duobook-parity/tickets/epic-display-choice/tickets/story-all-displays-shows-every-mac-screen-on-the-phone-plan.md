---
title: 'All Displays shows every Mac screen on the phone'
type: feature
ticket: '2'
created: '2026-12-06'
status: done
baseline_revision: 'cfe8aee8206b7228d92c2ffd13d8d5a218b64a9b'
route: 'full'
route_source: 'auto'
risk: 'high'
review: 'thorough'
review_source: 'pinned'
lenses_ran: [blind-hunter, edge-case-hunter, verification-gap, intent-alignment]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-display-choice/epic-display-choice.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg
  - Host/HostController.swift
  - Host/HostApp.swift
  - Host/Pipeline.swift
  - Host/ScreenCapture.swift
  - SidecarKit/Sources/SidecarKit/Wire.swift
  - Phone/PhoneApp.swift
  - Phone/InputDeck.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
  - Host/InputInjector.swift
  - SidecarKit/Sources/SidecarKit/PointerMath.swift
warnings: [oversized]
deferred:
  - summary: >-
      When one other screen's capture stream fails to start or to change size, the Mac stops drawing every screen for the rest of the session and only its log says why.
    evidence: |-
      Read in the code: Pipeline.followAllDisplays catches any error from OtherScreenStreams.follow and ends All Displays; the choice then reads External Display and nothing tries again until the user picks All Displays once more.
      Not settled: whether ScreenCaptureKit really throws while macOS rearranges its displays, as when a monitor is plugged in. Plugging a monitor in and out several times during All Displays on the real Mac (device-checklist step 48) and reading the Mac app's log would settle it.
    location: >-
      Host/Pipeline.swift (followAllDisplays), Host/AllDisplaysPicture.swift (OtherScreenStreams.follow)
    severity: medium (unverified)
  - summary: >-
      The every-screen picture is drawn on the same one-at-a-time work queue that sends the Mac's sound and takes every screen's frames, so a slow draw would delay sound and frames.
    evidence: |-
      Read in the code: AllDisplaysPicture.draw renders synchronously on capture.queue up to fps times a second, and Pipeline.send(sound:) and each stream's frames run on that queue.
      Not settled: how long one draw takes on the real Mac. Logging the draw time beside the 5-second statistics line during All Displays, with two or more screens at 60 frames a second, would settle it.
    location: >-
      Host/AllDisplaysPicture.swift (draw), Host/Pipeline.swift
    severity: medium (unverified)
  - summary: >-
      In All Displays the encoder is handed BGRA frames with no colour tags instead of the tagged frames ScreenCaptureKit delivers, which may shift colours or cost encoder time.
    evidence: |-
      Read in the code: AllDisplaysPicture.makeBuffer makes plain 32BGRA buffers and sets no colour attachments; the ordinary path hands the encoder ScreenCaptureKit's own buffers.
      Not settled: whether the picture's colours differ. Comparing the same window on the phone under External Display and under All Displays on the real devices (device-checklist step 45) would settle it.
    location: >-
      Host/AllDisplaysPicture.swift (makeBuffer, draw)
    severity: medium (unverified)
  - summary: >-
      A capture stream that ends with an error in the instant between starting and being recorded would be kept as if it ran, leaving that screen frozen in the picture until the screens change.
    evidence: |-
      Read in the code: OtherScreenStreams.follow records the stream only after start returns, and the stream's own end handler ignores a stream that is not recorded yet.
      Not settled: whether ScreenCaptureKit can report a stream's end before its start call returns success. Apple's documentation of SCStreamDelegate, or a log line in the end handler's ignored branch on the real Mac, would settle it.
    location: >-
      Host/AllDisplaysPicture.swift (OtherScreenStreams.follow)
    severity: medium (unverified)
  - summary: >-
      The simulator tests for the Displays sheet and All Displays are compiled and have never run in their present form, so whether the GitHub simulator check passes is not known.
    evidence: |-
      .github/workflows/tests.yml says so itself, and this run ran no simulator (the initiative's Decision: no test uses the user's Mac; the simulator check runs on GitHub).
      The GitHub simulator check on this branch, once it is pushed, settles it: the three test…Displays… tests and testWithAllDisplaysReportedATapIsATouchAndTheTrackpadMovesThePointer must pass.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift
    severity: medium (unverified)
  - summary: >-
      When another Mac screen changes its resolution during All Displays, its capture stream is given a new size but is not told about the changed screen, so that screen may be drawn cropped or stretched.
    evidence: |-
      Read in the code: ScreenStream.resize calls updateConfiguration only. ScreenCapture.update, which follows the phone display's own size changes, also calls updateContentFilter with the display as macOS lists it afterwards.
      Not settled: whether a ScreenCaptureKit stream of a display follows that display's new resolution without a new content filter. Changing a second monitor's resolution in System Settings, Displays, during All Displays on the real Mac, and looking at that screen in the phone's picture, would settle it.
    location: >-
      Host/AllDisplaysPicture.swift (ScreenStream.resize, OtherScreenStreams.follow)
    severity: medium (unverified)
  - summary: >-
      AGENTS.md says every timer in Host/ uses the main queue, and the timer that draws the every-screen picture runs on the capture queue on purpose, with no word of that exception in AGENTS.md.
    evidence: |-
      Read in the code: AllDisplaysPicture.startTimer makes its timer on the queue it is given, the pipeline's capture queue. Its callback (draw) never calls MainActor.assumeIsolated, so nothing crashes, and every call into AllDisplaysPicture is on that one queue.
      The harm is to a later change: someone following AGENTS.md's rule to the letter would move this timer to the main queue, and draw would then run beside setFrame on two queues at once. One sentence in AGENTS.md naming the exception fixes it; a review pass may not patch AGENTS.md.
    location: >-
      Host/AllDisplaysPicture.swift (startTimer), AGENTS.md (the rule that starts "Pass .main as the queue")
    severity: low
---

<intent-contract>

## Intent

**Traces:** E04-REQ-02, E04-REQ-03, E04-REQ-04, E04-REQ-05, E04-REQ-09, E04-REQ-10, E04-REQ-11, E04-REQ-12, E04-REQ-13, E04-REQ-14, E04-REQ-15, E04-REQ-16, E04-REQ-17, E04-REQ-18, INV-1, INV-2, INV-3

**Problem:** All Displays is drawn "off" in the phone's Displays sheet and missing from the Mac menu, so the phone can show a copy of the main screen or its own extra screen, never every Mac screen at once.

**Approach:** When All Displays is picked, the Mac keeps the phone's screen an extra screen, draws every Mac screen into the one picture it already streams, placed as macOS arranges them and scaled to fit whole, and maps each touch on that picture back to the screen under the finger. The layout, tap and choice decisions live in SidecarKit so `swift test` proves them; the phone's side is proved by the GitHub simulator check against the stand-in Mac.

## Boundaries & Constraints

**Always:**
- INV-1: the one new message takes a new code, 18; codes 1 to 17 and their layouts stay byte for byte.
- INV-2: `Wire.protocolVersion` stays 1 (epic Decision 2026-12-05).
- INV-3: no new private Apple API: ScreenCaptureKit, CoreImage and CoreGraphics public calls only.
- The phone's display stays extended (not a copy) while All Displays is the choice.
- The current choice stays what is really so: what macOS says of the phone's display plus whether the Mac is drawing every screen. The phone outlines only what the Mac reports (code 14).
- A touch never leaves a Mac mouse button held: every press that reached the Mac gets its release.
- Every connection, listener and timer in `Host/` and `Phone/` uses `.main`. Changes to the pipeline run in `HostController`'s one-after-another `setupTask` chain.
- Verification uses only `swift test`, compile checks and the GitHub simulator check. Nothing opens the Mac app, a simulator or a device on this Mac.

**Never:**
- Change story 1's Built-in and External behaviour, the Arrange Displays window, or how the trackpad moves the pointer (`InputInjector.handle(_: RelativePointerEvent)`).
- Change the phone's video path (`VideoSink`, `StreamView`'s touch sending) or `ScreenCapture`'s sound and restart logic.
- A second video stream, or a change to `PointerEvent`.
- Zoom or desktop-strip behaviour in All Displays (epic-picture-zoom, epic-desktop-strip own them); a way to open the sheet folded or flat (epic-more-menu).
- Hand edits to `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`; `CODE_SIGNING_ALLOWED=NO` on the Mac compile check.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E04-REQ-09 | Layout | frames of a 1512×982 main screen at (0,0) and the phone's 1032×774 screen at (1512,100); picture area 2064×1548 | one rectangle per screen, in the same order; left/right and up/down offsets kept; each rectangle has its screen's width-to-height ratio; one scale for all; all wholly inside the area, centred | no frames, or an empty area: no rectangles |
| E04-REQ-12 | Screen added or removed | the same with a third frame; then with one taken away | a layout with one more, then one fewer rectangle, each unequal to the one before | No error expected |
| E04-REQ-10 | Tap on a screen | picture points at each screen's middle and 2% inside each side of the edge where two screens meet | that screen's id and the matching Mac point inside its frame; each edge point on its own screen | a point exactly on the shared edge belongs to one screen only |
| E04-REQ-10 | Tap between screens | a press beside a shorter screen, in the margin around all screens, or outside 0…1 | no point: the press, its moves, its release and a scroll that starts there are ignored | No error expected |
| E04-REQ-10 | Drag leaves the screens | a press on a screen, moves into the gap, release there | moves and release go to the nearest point on a screen | the release is always passed on |
| E04-REQ-09, E04-REQ-16 | Pick All Displays | current External (or Built-in); pick All; macOS says not mirroring; the Mac draws every screen: yes, or no | yes: All Displays, saved, mirroring asked off. no: the previous choice (for Built-in, after mirroring is put back), still the saved one | no retry; logged |
| E04-REQ-14 | Changed elsewhere during All | current All; macOS says mirroring | Built-in Display, saved | No error expected |
| E04-REQ-16 | All stops by itself | current All; not mirroring; the Mac no longer draws every screen | External Display; the saved choice stays All | Not saved |
| E04-REQ-13, E04-REQ-14 | Mac menu item | each choice | All ↔ "All Displays", listed after "Extended Display" and "Mirror of Main Display"; the other two as before | No error expected |
| E04-REQ-15 | Saved All | "all" saved; a new rule; a new display on which drawing every screen started | All Displays | drawing did not start: what macOS says; saved stays All |
| E04-REQ-15 | Old setting | only the old "mirror" true (or false), nothing under the new key | Built-in (or External) | unknown text counts as none |
| E04-REQ-03 | Sheet pictures, fake clock | sheet opened, later closed | every round due at most 2 s apart holds All Displays' picture; none once closed | No error expected |
| INV-1, E04-REQ-09, E04-REQ-12 | New message | code 18 with choice All and two screens | encodes and decodes back unchanged; a decoder without the code skips it; codes 1 to 17 keep their bytes | a malformed payload throws |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` ends at 17; `DisplayChoiceReport` is the model for a strict JSON message and its doc comment; `Message.encoded()`/`decode`. `DisplayPicture.which` already takes `.all` (0).
- `SidecarKit/Sources/SidecarKit/DisplayChoice.swift` -- `DisplayChoice.isAvailable` (false for All), `DisplaysSheetLayout.offStrength`/`smallPictureShare`/`smallPictureGap`/`smallPictureRooms` (All drawn from the other two), `DisplayChoiceRule` (`mirroring(for:)` nil for All, `saved(in:)` treats All as unknown, `choice(isMirroring:)`, `MenuItem` with two cases, `appliedSavedChoice`, `picked`, `found`), `DisplayPictureRule`. `DisplayChoiceSendRule` needs no change.
- `SidecarKit/Sources/SidecarKit/PointerMath.swift` -- `location(of:in:)` keeps a point inside a frame (`max − 1`); `clampToDisplays` gives the nearest point on a screen. Reuse both.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `displayChoice`/`onDisplayChoice` show how a host report is kept on the main queue.
- `SidecarKit/Tests/SidecarKitTests/DisplayChoiceTests.swift` -- lines 44, 53, 72, 88, 150–170, 253 assert All is off, ignored and has no menu item; `PointerMathTests.swift` and `WireTests.swift` (`testTheDisplayChoiceIsCode14AndRoundTrips`, `testABuildWithoutTheDisplayMessagesReadsPastThem`, `testCodes1To13KeepTheirBytes`) are the models for new tests.
- `Host/Pipeline.swift` -- `capture.onFrame` (on `capture.queue`) sets `lastFrame` and feeds `encoder`; `resize` swaps the encoder; `sendKeyframe` re-encodes `lastFrame`; `injector`. `H264Encoder` is created with no input-format demand, so BGRA frames are accepted.
- `Host/ScreenCapture.swift` -- the phone display's stream, which also carries the Mac's sound; `findDisplay` and `configuration` show how a display stream is made. Leave it running and unchanged in All Displays.
- `Host/InputInjector.swift` -- `handle(_: PointerEvent)` maps into `CGDisplayBounds(displayID)` only; `handle(_: ScrollEvent)` scrolls under the pointer; `heldButton`.
- `Host/HostController.swift` -- `pickDisplayChoice`, `applyMirroring`, `phoneDisplayMirrors`, `refreshMirroring` (1 s), `applySavedDisplayChoice` (called inside `configure`'s `setupTask`), `tellPhoneDisplayChoice`, `takeDisplayPicturesIfDue`, `configure` (in-place resize branch, then `streaming`), `tearDown`.
- `Host/DisplayPictures.swift` -- `jpegs(of:)` takes one still per display. `Host/DisplayArranger.swift:37` -- how the screens are listed: `CGGetActiveDisplayList` minus displays that copy another, `CGDisplayBounds`.
- `Host/HostApp.swift:36` -- "Use As" picker over `MenuItem.allCases` with an optional selection.
- `Phone/DisplaysSheet.swift` -- `tile` (`.disabled`/`.opacity` from `isAvailable`), `bothPictures`, `smallPicture`. `Phone/PhoneApp.swift:349` already keeps a picture under any `which`.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `testTheDisplaysButtonOpensTheSheetWithItsThreeChoices` (2330; taps All and expects nothing sent), `testTheDisplaysSheetAsksTheMacAndOutlinesOnlyWhatItReports` (2427), `checkTheDisplayChoices` (3825; expects All disabled), `sendPlainDisplayPictures`, `reads(_:red:faint:)`, `checkTheSheetInAPicture` (3880; expects All faint with two small pictures), `testTapAndDragSendTheTouchedPlaces` (207) and `testKeyboardAndTrackpadSendKeysAndMoves` (228) for the touch and trackpad checks, `pointers`, `trackpadMoves`, `displayPicks`. `PhoneSimTests/StandInMac.swift` -- `plainPicture`, `send`, `reportsDisplayChoice`.
- `AGENTS.md`, `.github/workflows/tests.yml:62-88` (comments), `_bmad-output/test-artifacts/test-design/device-checklist.md` ("The Displays sheet", steps 39–44; step 43 says a tap on All Displays does nothing).

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/AllDisplays.swift` (new) -- `AllDisplaysLayout` (screen frames + picture area → one rectangle per screen; picture point → screen and Mac point, or none) and `AllDisplaysTouchRule` (which pointer and scroll events are passed on, and where), per Design Notes -- the layout and tap maths, testable without a Mac. This slice first: everything else hangs on it.
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- code 18 `displayLayout` and `DisplayLayoutReport`, documented in the file's style -- the new message.
- [x] `SidecarKit/Sources/SidecarKit/DisplayChoice.swift` -- All Displays becomes a real choice in `DisplayChoiceRule` (matrix rows), `MenuItem.allDisplays` last; `DisplayPictureRule` names the pictures of a round, All included; remove `isAvailable` and the small-picture sizes and `offStrength`, which nothing uses any more -- the choice decisions.
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- keep the last `DisplayLayoutReport` on the main queue (`displayLayout`), as `displayChoice` is kept -- the phone's link takes code 18.
- [x] `SidecarKit/Tests/SidecarKitTests/AllDisplaysTests.swift` (new), `DisplayChoiceTests.swift`, `WireTests.swift` -- one test per matrix row; rewrite the assertions that say All is off -- proof.
- [x] `Host/AllDisplaysPicture.swift` (new) -- a video-only ScreenCaptureKit stream per other screen, and a drawer that keeps each screen's latest frame and draws them by the layout into one frame of the phone's picture size on a black ground, at most `fps` times a second -- the every-screen picture.
- [x] `Host/Pipeline.swift` -- start, re-lay-out and stop drawing every screen; while on, the phone display's frames go to the drawer and the drawn frames to the encoder; `resize` keeps it right; report whether it is on -- one stream, two sources.
- [x] `Host/InputInjector.swift` -- with a layout set, pointer events and scrolls go through `AllDisplaysTouchRule`; without one, as today -- taps land on the screen under the finger.
- [x] `Host/HostController.swift` -- pick, saved choice, look every second (choice, and screens added, removed, moved or resized), code 18 after each layout, All's sheet picture, per Design Notes -- the Mac's side.
- [x] `Host/DisplayPictures.swift` -- one still of all screens together, drawn by the same layout, at most 480 px on its longer side -- E04-REQ-03.
- [x] `Host/HostApp.swift` -- "Use As" lists the three items from the rule -- E04-REQ-13.
- [x] `Phone/DisplaysSheet.swift` -- All Displays is a tile like the other two: the Mac's picture or the empty room, full strength, tappable -- E04-REQ-02, -04, -17.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift`, `PhoneSimTests/StandInMac.swift` -- the five "Simulator check" rows of the story's Verification table, and the existing sheet checks updated: All enabled, its own plain picture (a third colour, not blue), a tap on it sends one pick -- E04-REQ-18.
- [x] `AGENTS.md`, `.github/workflows/tests.yml` (comments only), `_bmad-output/test-artifacts/test-design/device-checklist.md` -- what is tested and untested now; fix step 43; add hands-on steps for every item of the story's "the user tries this himself" list -- keeps the project's record true.
- [x] `project.yml` -- leave unchanged; run `xcodegen generate` -- the generated project lists the new file.

**Acceptance Criteria:**

Proved by the simulator check against the stand-in Mac unless it says otherwise. What the real Mac does is the matrix (logic tests) plus the user's own try.
- E04-REQ-02: The Displays sheet shall show All Displays enabled and at full strength.
- E04-REQ-05, E04-REQ-18: WHEN the user taps All Displays, the phone app shall send the Mac that pick once and keep the sheet open.
- E04-REQ-04, E04-REQ-14, E04-REQ-18: WHEN the Mac reports All Displays while the sheet is open, the sheet shall outline All Displays in system blue within two seconds.
- E04-REQ-17: WHILE All Displays is outlined, the All Displays choice shall report itself selected to VoiceOver.
- E04-REQ-17: The All Displays choice shall carry the VoiceOver label "All Displays" and the test identifier `displays-all`.
- E04-REQ-16: IF the Mac reports the previous choice after a tap on All Displays, THEN the sheet shall keep outlining the previous choice.
- E04-REQ-03: WHILE the Mac has sent a picture for All Displays, the All Displays choice shall show that picture.
- E04-REQ-10: WHEN a finger taps the picture while All Displays is reported, the phone app shall send the Mac a touch at the same point of the picture.
- E04-REQ-11: WHEN a finger swipes on the trackpad while All Displays is reported, the phone app shall send pointer moves and no touch.
- E04-REQ-12: WHEN the Mac sends a new screen layout (code 18), the phone app shall keep the session running.
- E04-REQ-09 (code and compile check; untested): WHILE All Displays is chosen, the Mac app shall draw every Mac screen, the phone's included, into the streamed picture by `AllDisplaysLayout`.
- E04-REQ-12 (code and compile check; untested): WHEN the set or arrangement of Mac screens changes in All Displays, the Mac app shall draw the new layout within two seconds.
- INV-2: `Wire.protocolVersion` shall read 1 (by `grep`).

## Implementation Notes

Implemented 2026-12-06. Nothing is committed.

**What was verified, and how**
- `cd SidecarKit && swift test`: 376 tests, 0 failures (352 before). New: `AllDisplaysTests.swift` (14 tests: the layout, a screen added or removed, taps on a screen, by the shared edge, on the edge itself and between screens, a drag that leaves the screens, scrolls, a press carried across a new layout, the layout as sent, the sheet's picture size). `DisplayChoiceTests.swift`: the tests that said All Displays is off are rewritten into one per matrix row (pick applied, pick not applied, mirroring found during All, All stopping by itself, saved All, the three menu items, every picture round holding All's picture). `WireTests.swift`: code 18 round trip, a malformed code 18, a build without code 18 reading past it, and codes 14 to 17 byte for byte.
- `xcodegen generate`: project generated; `git status --porcelain -- '*/Info.plist' '*.entitlements' project.yml` prints nothing.
- `grep -n "protocolVersion = 1" SidecarKit/Sources/SidecarKit/Wire.swift`: one line (line 13).
- Compile checks: SidecarPhone (unsigned) BUILD SUCCEEDED; SidecarHost and SidecarViewer BUILD SUCCEEDED, signed, in this worktree's own DerivedData folder (`SidecarMini-dnnxqqorjhgrrzeduzdcmjuqhjon`, not the main checkout's), never opened; SimulatorCheck `build-for-testing` TEST BUILD SUCCEEDED. No Swift warnings in any of them.
- The simulator tests are compiled and have not run: they run on GitHub when this is pushed. Nothing in `Host/` has run, and nothing was opened on this Mac: no app, no simulator, no device.

**Decisions made while building**
- The every-screen picture is drawn with CoreImage on the pipeline's capture queue, from the latest frame of each screen, only when a screen showed something new and at most `fps` times a second. Each other screen is captured at the size it is drawn at. The phone display's own stream (`ScreenCapture`) keeps running untouched, sound included; its frames are handed to the drawer instead of the encoder.
- Starting and stopping All Displays makes a new encoder, as `resize` does, so the phone gets the changed picture as a fresh keyframe and frames of the old picture still on their way are not sent.
- A screen macOS does not yet offer for capture (just plugged in) is left black and asked for again on the look every second. A stream of another screen that ends by itself is started again the same way. If a stream cannot be started at all, drawing every screen stops, the phone display's own picture comes back, the choice reads External Display and the saved choice stays All Displays (matrix row "All stops by itself").
- Picks now take their turn in `HostController`'s `setupTask` chain (`afterSetups`), and so do the saved choice and the every-second look's stop and re-lay-out. While a pick or the saved choice is half applied the every-second look waits (`isApplyingChoice`), so it cannot take a half-way state for a change made elsewhere and save it.
- The touch rule is told when a press already reached the Mac before All Displays began, and keeps its state across a new layout, so that press still gets its release (the "never leaves a button held" rule). When All Displays ends mid-touch the release goes the ordinary way.
- Code 18 is sent after the choice report (code 14), after each layout the Mac starts drawing, and again to each new phone. Nothing is sent when the drawing stops; code 14 says so.
- All Displays' sheet picture is put together from the round's stills of every screen that copies no other. While the phone's display is a copy (Built-in Display) that is the Mac's own screens without the phone's.
- Simulator check: the first Displays test now expects All Displays enabled, its own yellow picture at full strength and one pick from a tap on it; the second adds "tap All Displays, the Mac reports the choice before, which stays outlined" and "the Mac reports All Displays, outlined within 2 s"; a third, new test covers the tap on the picture, the trackpad swipe and code 18 with All Displays reported. 40 tests in all (`grep -c "    func test"`).

**Untested, for the user to try** (steps 45 to 51 of `device-checklist.md`, which follow the story's list item by item): everything the real Mac does for All Displays. In particular: whether the picture appears at all and is smooth (compositing every frame is new work for the Mac); whether the screens sit as in Arrange Displays and none is upside down or mis-coloured (the drawing flips the vertical axis by hand); whether taps land on the right screen and spot; whether the picture follows a monitor plugged in or out within two seconds; whether macOS reports the new mirroring state at once after a pick of All Displays from Built-in Display (if it lags, the first try reads "not applied" and the phone is told the old choice); whether turning or folding the phone during All Displays keeps every screen in the picture; whether sound stays in step with the picture (drawn frames are stamped with the moment they are drawn, a few milliseconds after capture).

## Plan Change Log

- 2026-12-06: A pick of Built-in Display during All Displays stops the drawing of every screen only once macOS says the phone's display mirrors. Design Notes say "Any other pick … stops drawing every screen". Trigger: if macOS did not apply the mirroring, stopping anyway would leave the phone on External Display, a choice nobody picked; left as it was, the choice stays All Displays, which is what "a pick that was not applied leaves everything as it was" asks. A pick of External Display stops it always.
- 2026-12-06: Added to SidecarKit beyond the task list: `AllDisplaysLayout.sheetPicture(frames:)` (the size and layout of the sheet's All Displays picture), `AllDisplaysLayout.report` (the layout as code 18 carries it), `AllDisplaysTouchRule.init(layout:pressInProgress:)`, `DisplayPictureRule.roundPictures`. `DisplayChoiceRule.mirroring(for:)` and `menuItem(for:)` no longer return an optional, since every choice now has an answer. Trigger: the plan's "the layout, tap and choice decisions live in SidecarKit so `swift test` proves them".
- 2026-12-06: The simulator check's tap-on-the-picture and trackpad rows are a third test of their own that needs no AXe, and its tap is made on the full-screen picture before the deck is shown, as `testTapAndDragSendTheTouchedPlaces` does. Trigger: that is the one place where a tap at a fixed share of the picture is already known to arrive at the same share; with the deck up the picture's place on screen has never been measured by a test, and these tests cannot be run here to find out.

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 42 findings — high 5, medium 7, low 19, false 4, maybe-false 7
- findings:
  - `[high]` `[patch]` Blind: two-finger scrolling on the deck's trackpad is dropped in All Displays until a screen in the picture is touched, and again after a tap on the black — real: `AllDisplaysTouchRule.passesScroll` started false and only a touch on the picture set it, while `Phone/TrackpadView.swift` sends its scrolls with no touch. Patched: it starts true, a touch that ends sets it true again, and the new `trackpadUsed()`, called by `InputInjector.handle(RelativePointerEvent)`, sets it true; only a pointer place on no screen holds scrolls back.
  - `[medium]` `[patch]` Blind: no check covers scrolling in All Displays — real: the one unit test pinned the wrong rule and the checklist never scrolled. Patched with the entry above: `testAScrollIsPassedOnUnlessItStartsOnNoScreen` replaces it, and device-checklist step 47 now scrolls on the trackpad, after a tap on the black, and on the picture over a page and over the black.
  - `[low]` `[patch]` Blind: taps are mapped by the old screen layout while the picture already shows the new one — real, for as long as `streams.follow` takes after a screen change or a turn of the phone. Patched: `Pipeline.followAllDisplays` hands the layout to the injector before that wait instead of after it.
  - `[maybe-false]` `[defer]` Blind: one stream that fails to start or resize ends All Displays for the session with nothing shown to the user — the code does end it on any error (by the plan: "All stops by itself"); whether ScreenCaptureKit throws while displays rearrange needs the real Mac with a monitor. Deferred, medium if true.
  - `[maybe-false]` `[defer]` Blind: the drawing shares one work queue with the sound and the phone display's frames — true as read; whether a draw ever takes longer than a frame needs a measured draw time on the real Mac. Deferred, medium if true.
  - `[maybe-false]` `[defer]` Blind: the encoder is fed BGRA frames with no colour tags in All Displays — true as read; whether colours shift needs the picture compared on the real phone. Deferred, medium if true.
  - `[maybe-false]` `[reject]` Blind: screens are drawn at fractional pixel positions — the resampling is real (rectangles such as y 375.64 against streams of whole-pixel size); whether text looks softer or a hairline shows needs the real phone. Low if true: every screen is already shrunk to fit, and snapping needs one rounding shared by the drawing and the stream sizes, more than a direct correction. Named under residual risks.
  - `[medium]` `[patch]` Blind: tap maths is tested only for screens that start at (0,0) with black above and below — real. Patched: `testTouchesLandOnTheRightScreenWithAMonitorLeftOfAndAboveTheMainScreen` and `testTouchesLandOnTheRightScreenWithScreensStackedAndBlackAtTheSides`, with the numbers worked out by hand.
  - `[low]` `[patch]` Blind: one new test cannot fail (`testEveryRoundHoldsAllDisplaysPictureAndNoneIsDueOnceClosed` compared a constant with itself) — real. Patched: the self-comparison is deleted; the check of the constant and the timing checks stay.
  - `[low]` `[reject]` Blind: the "older build skips code 18" test checks its own stand-in — true, and no test can run a past build; the real code's skipping of an unknown code is checked by `testUnknownTypeIsIgnored` (`WireTests.swift:26`), so nothing is left unproven that a test could prove.
  - `[medium]` `[patch]` Blind: the steps of a pick are decided in untested Mac code — real for the two decisions the story's table gives to the choice rule. Patched with the verification-gap entry below: `DisplayChoiceRule.drawsEveryScreen(for:isMirroring:)` and `mirroringAfterAllDisplaysDidNotStart(previous:)`, both unit tested and followed by `HostController`. The rest of `pickDisplayChoice` stays Mac code, untested by the initiative's Decision.
  - `[low]` `[reject]` Blind: message code 18 is sent and stored but nothing reads it, is never cleared, and is decoded strictly — the story's check table asks for the message and the phone only keeps it (Design Notes); `ClientSession.displayLayout`'s comment says it means something only while the choice is All Displays; a malformed payload cannot be sent, because `AllDisplaysLayout` leaves out every frame that is not finite and has no screens for an empty picture, so `report` holds finite numbers only. Nobody meets the stale value while nothing reads it, and clearing it adds a branch.
  - `[low]` `[reject]` Blind: a new phone with an older Mac app shows an All Displays tile that does nothing — real only for a phone and a Mac built from different commits, which the user's own two devices are not in everyday use; the older Mac answers the pick with the choice it has, so the outline stays put (what E04-REQ-16 asks). The fix adds state to the sheet.
  - `[low]` `[reject]` Blind: a queued pick is applied even if the phone that asked has gone — real only when the connection drops in the moment between the tap and the pick's turn; with no display nothing is applied or saved, and with the same phone back the pick is what the user asked for. The fix adds a guard for a case not met in everyday use.
  - `[low]` `[patch]` Blind: checklist step 51 is two checks with a missing instruction, its commands are not undone, and no step puts a monitor left of or above the main screen — real. Patched: step 51 says to tap All Displays for its second check, a line under the commands says nothing needs putting back, and step 48 adds the monitor on the left or above.
  - `[low]` `[reject]` Blind: the list of Mac screens exists in three places — `AllDisplaysPicture.screenFrames()` and `DisplayArranger.refresh` leave out copies the same way, so the picture and the Arrange window agree today, and `InputInjector.activeDisplayBounds` only adds copies whose bounds equal the copied screen's. No caller diverges; merging them is a refactor of code from before this change.
  - `[low]` `[reject]` Blind: the sheet's All Displays picture does duplicate work and, during Built-in Display, leaves out the phone's own screen — true, and it shows the screens as they are at that moment; showing what a pick would give means guessing where macOS will put the phone's screen. The stills are taken only while the sheet is open.
  - `[high]` `[patch]` Edge: a trackpad scroll in All Displays with no touch on a screen before it is dropped — same defect as the first row; patched there.
  - `[low]` `[reject]` Edge: a second button pressed on no screen while a press that began on a screen is held loses the first press's release — real only for the Mac test viewer with two mouse buttons at once; the phone sends one press at a time. The fix adds a branch for a case not met in everyday use.
  - `[low]` `[patch]` Edge: a tap that arrives while `streams.follow` waits lands by the old layout — same defect as the blind lens's third row; patched there.
  - `[maybe-false]` `[reject]` Edge: a screen macOS never offers for capture is asked for every second without limit — the retry is real; whether any screen is never offered needs the real Mac. Low if true: one list of screens a second while All Displays runs, and the screen's black place is the visible part either way. A limit adds state.
  - `[maybe-false]` `[defer]` Edge: a stream that ends with an error between starting and being recorded stays recorded, frozen — whether ScreenCaptureKit can report the end before the start call returns is not known from the code. Deferred, medium if true.
  - `[low]` `[patch]` Edge: when no buffer can be made for a draw, the "something new" mark is already cleared and the picture waits for the next change — real. Patched: `AllDisplaysPicture.draw` clears the mark only once it has a buffer, so the next tick tries again.
  - `[low]` `[reject]` Edge: a pick that fails after All Displays stopped by itself saves External Display over the saved All Displays — real, and needs two failures in a row; the user then picks All Displays once more. Saving only an applied pick would change how story 1's rule saves, which the story says must not change.
  - `[low]` `[reject]` Edge: the tile no longer falls back to the other two pictures and is always enabled, so with an older Mac build it is empty and does nothing — same case as the blind lens's older-Mac row, rejected for the same reason.
  - `[medium]` `[patch]` Gap: tap maths is never checked with a screen left of or above the main screen, or with black at the picture's sides — pre-verified. Patched with the blind lens's row: the two new tests cover each screen's middle and corners, points 2 % either side of each shared edge, the gaps, and a release in the black, on both layouts.
  - `[high]` `[patch]` Gap: the scroll test pins a rule that drops the trackpad's scrolls — pre-verified; same defect as the first row. Patched there: the test now asserts that a scroll with no touch before it is passed on.
  - `[medium]` `[patch]` Gap: putting mirroring back after a failed All Displays, and starting a saved All Displays, are decided only in the Mac app — pre-verified. Patched: both decisions are functions of `DisplayChoiceRule` now; `testAPickOfAllDisplaysThatTheMacCouldNotApplyKeepsThePreviousChoice` feeds `picked` the rule's own answer instead of a hand-written one, and `testEveryScreenIsDrawnForAllDisplaysOnADisplayThatMirrorsNone` covers the start. That `HostController` calls them is still Mac code no test runs.
  - `[high]` `[patch]` Gap, other: trackpad two-finger scrolls are dropped in All Displays — same defect as the first row; patched there.
  - `[low]` `[reject]` Gap, other: the rule is told "a press is in progress" from `heldButton`, which a trackpad click also sets — real only when All Displays starts while the trackpad's click is held down; hovers on the picture then count as a drag until the next press. Not met in everyday use, and the fix adds a parameter.
  - `[low]` `[patch]` Gap, other: `testEveryRoundHoldsAllDisplaysPictureAndNoneIsDueOnceClosed` repeats the constant — same defect as the blind lens's row; patched there.
  - `[false]` `[reject]` Intent: E04-REQ-09 and 12 name the phone app, and the Mac app was changed — no bad outcome: the phone shows every screen either way, the story's table checks these two by the layout and Wire unit tests, which exist, and it lists the real picture under "the user tries this himself".
  - `[false]` `[reject]` Intent: the new layout message has no reader and the simulator test only checks the session survives it — as the story's table asks: the message is checked by the Wire unit test; the simulator step is extra.
  - `[false]` `[reject]` Intent: the simulator tests for E04-REQ-10 and 11 show phone behaviour that is the same under any choice — they are the story's two rows as written (the stand-in Mac receives a touch at the same point; pointer moves, not touches).
  - `[high]` `[patch]` Intent: scrolling goes beyond the intent, dropping trackpad scrolls — same defect as the first row; patched there.
  - `[medium]` `[patch]` Intent: E04-REQ-16 has three outcomes and only the phone's outline is checked — the two pick-time outcomes keep the previous choice and are now decided and tested in `DisplayChoiceRule` (the gap lens's third row, patched there). All Displays stopping later reads External Display because that is what the Mac then has; the plan's matrix row "All stops by itself" covers it.
  - `[low]` `[reject]` Intent: "All Displays reported" is not "every screen shown": a screen macOS does not yet offer is black — true for the second after a monitor is plugged in; refusing All Displays until every screen is offered would fail it exactly then, against E04-REQ-12.
  - `[false]` `[reject]` Intent: story 1's code paths changed — read again: the Built-in and External picks make the same macOS calls and hand `picked` the same answers as before (`stopAllDisplays` does nothing while every screen is not drawn); they only take their turn after display setups. The edited assertions in story 1's simulator test are the All Displays tile being enabled, which E04-REQ-02 asks.
  - `[low]` `[patch]` Intent: the E04-REQ-03 test compares a constant with itself — same defect as the blind lens's row; patched there.
  - `[medium]` `[patch]` Intent: the 2 % edge check runs on one edge of one layout — patched with the tap-maths rows: the two new tests add the monitor's edge with the main screen and the edge between stacked screens.
  - `[maybe-false]` `[defer]` Intent: the Displays simulator tests have never run as they are now, so whether the GitHub check passes is unknown — true; only the GitHub simulator check on the pushed branch settles it. Deferred, medium if they fail.
  - `[low]` `[reject]` Intent: the invariants hold, and the "older build skips it" test plays the older build itself — same as the blind lens's row, rejected for the same reason.

Patches were applied in the main session: re-engaging the implementing subagent would have meant ending the turn to wait for its notice, which this unattended run may not do. The scroll fix and the two choice-rule functions add `public` functions to SidecarKit; they are routed as patches because SidecarKit is this repository's own package, used by its three apps only, so nothing outside the repository gains a surface, each is a few lines, and the plan's intent (matrix row "Tap between screens": "a scroll that starts there" is ignored) already describes the corrected behaviour.

### 2026-12-06 — Review pass
- verdicts: 39 findings — high 0, medium 3, low 19, false 11, maybe-false 6
- findings:
  - `[medium]` `[patch]` Blind: after two fingers scroll on the black part of the picture, two fingers on the deck's trackpad scroll nothing until the pointer is moved — real: `Phone/StreamView.swift` sends the pointer's place when a picture scroll starts and nothing when it ends, `Phone/TrackpadView.swift` sends bare scrolls, and `AllDisplaysTouchRule.passesScroll` stayed false. Patched: `AllDisplaysTouchRule.passesScroll(at:)` holds a scroll back step by step and passes the first scroll that comes more than `scrollPause` (0.3 s) after the last step held back; `InputInjector.handle(ScrollEvent)` asks it with the Mac's uptime clock; new test `testAScrollAfterAPauseIsPassedOnThoughTheOneBeforeStartedOnNoScreen`; device-checklist step 47 ends with that order.
  - `[low]` `[reject]` Blind: a pick that fails after All Displays stopped by itself saves External Display over the saved All Displays — carried: `DisplayChoiceRule.picked` still saves what the Mac really has; two failures in a row, and saving only an applied pick would change how story 1's rule saves.
  - `[maybe-false]` `[reject]` Blind: after the phone is turned or folded in All Displays, its own screen is drawn once from a frame of the old shape, stretched — `AllDisplaysPicture.set(layout:fps:)` does keep that frame; whether a stretched frame is ever seen depends on how soon ScreenCaptureKit delivers the first frame of the new size, which needs the real Mac. Low if true (one moment), and blanking the screen's place instead is no better for that moment.
  - `[low]` `[reject]` Blind: when All Displays stops with no frame of the phone's display at hand, the phone keeps the old every-screen picture — real only when a turn of the phone, a failing stream and a still phone display fall together (`Pipeline.resize` clears `displayFrame`, then `endAllDisplays` has nothing to send). The fix takes a still of the display, new capture code no test can run.
  - `[maybe-false]` `[reject]` Blind: a screen macOS never offers for capture is asked for every second, and nothing is logged — carried: `OtherScreenStreams.follow` still sets `isWaiting`; whether any screen is never offered needs the real Mac; low if true.
  - `[low]` `[reject]` Blind: message code 18 is decoded strictly and could end a session though nothing reads it — carried: `AllDisplaysLayout.report` holds finite numbers only and the choice is always "all", so the Mac cannot send a payload the phone refuses.
  - `[low]` `[reject]` Blind: nothing checks that the phone keeps the layout, and it is never cleared — carried: `ClientSession.displayLayout` is set in one place and read nowhere, as the story's table asks (the Wire test checks the message; the phone only keeps it).
  - `[low]` `[patch]` Blind: the sheet's All Displays picture leaves out the phone's screen while it is a copy, and checklist step 39 expects "side by side on black" whatever is outlined — the picture is carried (rejected: it shows the screens as they are). The step's wording is new and real: a tester on a one-screen Mac with Built-in Display outlined would fail a correct build. Patched: step 39 says the picture is placed as in Arrange, with black only in gaps, and looks like Built-in Display's while the phone's screen is a copy.
  - `[low]` `[reject]` Blind: what the desktop strip does in All Displays is not decided, tested or on the checklist — true (`switchDesktop` still works on the phone's own screen), and the intent excludes it: "Never: zoom or desktop-strip behaviour in All Displays (epic-picture-zoom, epic-desktop-strip own them)".
  - `[low]` `[reject]` Blind: All Displays ending in the middle of a touch re-aims the rest of that touch at the phone's own screen — real (`InputInjector.setAllDisplaysLayout(nil)` drops the rule at once): a drag ends on the phone's screen, and a touch that began on the black sends moves and a release with no press. It needs All Displays to end while a finger is down; the release is still sent, so no button stays held; the fix adds state to Mac code no test runs.
  - `[low]` `[reject]` Blind: the Mac app's main thread waits on the capture queue (`capture.queue.sync` in `startAllDisplays`, `followScreens`, `endAllDisplays`) — real, for the length of one draw or one encode, on a start, a stop or a screen change. Not noticeable; making these waits asynchronous is a restructuring.
  - `[low]` `[reject]` Blind: `screensChanged` reads the picture's size on the main thread while `resize` writes it elsewhere, with no lock — real as read; the worst result is one wrong "changed" answer, which `followScreens` checks again in its turn after the resize, and the look repeats a second later. The fix adds a lock.
  - `[low]` `[reject]` Blind: the drawing timer fires at the full frame rate while nothing has changed — real and by design (`draw` returns at its first line without news); an idle tick costs next to nothing, and drawing on arrival instead is a redesign of the frame-rate cap.
  - `[low]` `[patch]` Blind: checklist step 42 says "choose the other item under Use As", and the menu now has three — real. Patched: the step names the two items, "Extended Display" and "Mirror of Main Display"; step 49 covers All Displays in the menu.
  - `[medium]` `[patch]` Edge: a trackpad scroll right after a two-finger scroll that began on the black is dropped — same defect as the first row; patched there.
  - `[maybe-false]` `[defer]` Edge: a new screen's stream that ends before it is recorded stays recorded, frozen — carried: `OtherScreenStreams.follow` still records the stream after `start` returns; already in `deferred`, not added again.
  - `[maybe-false]` `[reject]` Edge: a screen macOS never offers, or whose stream keeps ending, is retried every second without end — carried, as the blind lens's row above.
  - `[low]` `[reject]` Edge: All Displays stops before the phone's display delivered a frame since a resize — same case as the blind lens's fourth row, rejected for the same reason.
  - `[false]` `[reject]` Edge: another phone takes over while a saved All Displays starts, and the status line says streaming to the phone that was replaced — a takeover runs `tearDown`, which raises `generation` (`HostController.swift`, `tearDown`), so `if generation == self.generation` after `applySavedDisplayChoice` is false and `streaming` is not called.
  - `[low]` `[reject]` Edge: All Displays starts while a deck trackpad button is held, and hovers on the black then act on the nearest screen until the next press — carried: `pressInProgress` is still read from `heldButton`; only when All Displays starts during a held trackpad click.
  - `[low]` `[reject]` Edge: All Displays ends while a finger that began on the black is still down — same defect as the blind lens's mid-touch row, rejected for the same reason.
  - `[maybe-false]` `[defer]` Edge: another screen changes resolution while its stream runs, and the stream may keep the old capture area — `ScreenStream.resize` updates the stream's size only, where `ScreenCapture.update` also updates the content filter; whether ScreenCaptureKit needs that for a display it already follows needs a second monitor's resolution changed during All Displays on the real Mac. Deferred, medium if true.
  - `[low]` `[reject]` Edge: mirroring changed in System Settings under a second before an All Displays pick that then fails is put back by the outdated choice — real (`previous` is the choice as of the last look, up to a second old), and needs both in the same second; the fix changes what the tested rule `mirroringAfterAllDisplaysDidNotStart(previous:)` is given.
  - `[medium]` `[patch]` Gap, other: trackpad scrolling stops after a two-finger scroll over black in the picture — same defect as the first row; patched there. The lens filed no gap: every matrix row and every phone-side criterion has a test that would fail on the named regression.
  - `[false]` `[reject]` Intent: "never a second video stream", and the Mac adds a capture stream per other screen — one encoded stream still goes to the phone; the plan's own task asks for "a video-only ScreenCaptureKit stream per other screen" on the Mac.
  - `[low]` `[defer]` Intent: "every timer in Host/ uses .main", and the drawing timer runs on the capture queue — nothing crashes: `draw` never calls `MainActor.assumeIsolated`, the reason AGENTS.md gives for the rule, and drawing on the main queue would stall the menu. The harm is to a later change made by AGENTS.md's letter; the fix is a sentence in AGENTS.md, which a review pass does not patch. Deferred, low.
  - `[false]` `[reject]` Intent: "never change how the trackpad moves the pointer", and `handle(_: RelativePointerEvent)` gained a line — the line is `allDisplays?.trackpadUsed()`, which sets one flag of the scroll rule; the move arithmetic and the posted event are as before.
  - `[false]` `[reject]` Intent: story 1's Built-in and External picks now wait their turn after display setups — carried: they make the same macOS calls and hand `picked` the same answers; `stopAllDisplays` does nothing while every screen is not drawn.
  - `[false]` `[reject]` Intent: the Mac's drawing and its two seconds are compiled only — carried: the intent marks them "code and compile check; untested" and the story lists them for the user to try.
  - `[low]` `[reject]` Intent: the touch glue in `InputInjector` is compiled only (the rule dropped mid-touch, made mid-press from `heldButton`) — the two cases are the mid-touch and held-button rows above, rejected there.
  - `[false]` `[reject]` Intent: the steps of a pick, "no retry; logged", are shown only by the rule — `pickDisplayChoice` calls `picked` once and logs "was not applied" when the answer differs from the pick; the decisions the table gives the rule are unit tested, and the rest is Mac code the initiative's Decision leaves untested.
  - `[low]` `[reject]` Intent: "the previous choice … still the saved one" is tested only where saved and previous are equal — carried, as the blind lens's second row.
  - `[false]` `[reject]` Intent: a round may carry no All Displays picture, since `DisplayPictures.jpeg(ofAll:)` can return nothing — it returns nothing only when no still of any screen could be taken, and then the other two pictures are left out as well and the phone keeps the ones it has, as since story 1; the matrix row is the timing rule's, which is tested.
  - `[low]` `[reject]` Intent: "a decoder without the code skips it" is tested with a hand-written reader, not an older build — carried: no test can run a past build; `testUnknownTypeIsIgnored` checks the real skip.
  - `[false]` `[reject]` Intent: the outline's two seconds are proved on the "selected" flag, the blue read later from a picture — `DisplaysSheet.tile` takes both from the one value `isCurrent`, so they cannot differ in time.
  - `[false]` `[reject]` Intent: the simulator tests for the tap and the trackpad show phone behaviour that did not change — carried: they are the story's two rows as written.
  - `[false]` `[reject]` Intent: code 18 keeps the session running, and nothing asserts the layout was stored — carried: as the story's table asks.
  - `[false]` `[reject]` Intent: the Mac menu's order is tested as the order of `MenuItem.allCases` only — `Host/HostApp.swift` builds the menu from `MenuItem.allCases`; the real menu is on the user's own list (checklist step 49).
  - `[maybe-false]` `[defer]` Intent: "proved by the simulator check" is not yet so, the Displays tests never ran as they are — carried: already in `deferred`, not added again; the GitHub simulator check on the pushed branch settles it.

Patches were applied in the main session: this pass began at the review step, so there was no implementing subagent to hand them to. `passesScroll(at:)` and `scrollPause` are new `public` members of `AllDisplaysTouchRule`; they are routed as a patch for the reason the first pass recorded (SidecarKit is this repository's own package), and because the plan already says the trackpad's scrolls always pass.

## Design Notes

**One picture, drawn on the Mac.** The stream stays one H.264 stream of the phone's picture size, so the phone shows it as today and sends touches as today (0…1 across the picture). The Mac is the only side that uses the layout: to draw, and to map touches.

**Layout.** `AllDisplaysLayout(frames: [(id, CGRect)], pictureArea: CGSize)`. Scale = the smaller of area width ÷ union width and area height ÷ union height; the union is centred. Because one scale and one shift place everything, a picture point maps straight back to a Mac point, and the screen under the finger is the frame that holds it (edges as `CGRect.contains`: left/top in, right/bottom out). The Mac lists screens as `DisplayArranger.refresh` does and passes `CGSize(pixelWidth, pixelHeight)`.

**Touches.** `AllDisplaysTouchRule` remembers whether the touch in progress began on a screen. Began on a screen: later points outside go to `PointerMath.clampToDisplays`. Began outside: everything up to and including its release is dropped. A scroll is passed on unless it starts on no screen: the phone sends the pointer's place before a scroll on the picture, and a place on no screen holds scrolls back until the pointer is put on a screen, a touch ends or the trackpad is used (`trackpadUsed()`); the trackpad's own scrolls carry no place and always pass (changed in review, 2026-12-06: the first version passed a scroll only after a hover or press on a screen, which dropped the trackpad's scrolls). The phone does not say when a scroll on the picture is over, and the Mac cannot tell the trackpad's scrolls from the picture's, so a scroll held back also counts as over once no scroll has arrived for `AllDisplaysTouchRule.scrollPause` (0.3 s): the next scroll is passed on (`passesScroll(at:)`; added in the follow-up review, 2026-12-06: without it the trackpad's scrolls were dropped after a scroll on the black until the pointer was moved).

**Choice.** `choice(isMirroring:showsAll:)`: mirroring → Built-in; else drawing every screen → All; else External. `mirroring(for: .all)` is false. Pick All: ask mirroring off, read macOS, start drawing; if that fails and the previous choice was Built-in, ask mirroring back on, read again; hand both answers to `picked`. Any other pick, and any change away from All that `found` sees, stops drawing every screen. `found` saves a change of mirroring as before, but not All → External (the Mac stopped by itself).

**Message 18.** `{"choice":"all","screens":[{"id":1,"x":0,"y":0.18,"width":0.59,"height":0.64},…]}`: each screen's rectangle as fractions of the picture, sent after each layout the Mac starts drawing. Code 14 stays the one report of the current choice. The story's check table asks for this message; the phone app keeps it in `ClientSession` and draws nothing from it, because the picture already shows the screens.

**Sheet.** All's picture is composed from the round's stills of every screen; `DisplayPicture.size` of the union gives its size. The stand-in Mac's third picture must not be blue, which the outline check reads.

**Repeating code.** The new display stream repeats part of `ScreenCapture`. Keep it separate: `ScreenCapture` carries sound and restart rules that these streams must not share.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new layout, tap, Wire, choice-rule and picture-timing tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements' project.yml` -- expected: project generated, no tracked file changed.
- `grep -n "protocolVersion = 1" SidecarKit/Sources/SidecarKit/Wire.swift` -- expected: one line.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, signed, in this folder's own build location. It compiles only; the result is never opened.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarViewer -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, never opened (it shares `ClientSession`).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.

**Manual checks (if no CLI):**
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run.
- Untested, for the user to try on the real Mac (the story's list): the every-screen picture and its arrangement, taps on each screen and in the gap, the trackpad across screens, a monitor plugged in or out, the Mac menu both ways, All Displays after a restart and a carried-over Mirror choice, the sheet's All Displays picture keeping up.

## Auto Run Result

Status: built

**Summary.** All Displays is built as far as code and logic tests go, and has now had two review passes. The Mac draws every one of its screens into the one picture it already streams, laid out as macOS arranges them and scaled so each fits whole; a touch on the picture goes to the screen under the finger, a touch on the black is ignored, and the deck's trackpad moves and scrolls as before. The Displays sheet's All Displays tile is enabled and shows its own picture, the Mac menu's "Use As" offers All Displays, the choice is saved and comes back on a new connection and after a restart, and a pick the Mac cannot apply leaves the previous choice. A new message, code 18, carries the screen layout to the phone, which keeps it and draws nothing from it. `Wire.protocolVersion` stays 1. Nothing in `Host/` has run on a real Mac.

This follow-up pass found one fault left by the first pass's scroll fix and corrected it: after two fingers scrolled on the black part of the picture, two fingers on the trackpad scrolled nothing until the pointer was moved. A scroll held back now counts as over after 0.3 s without a scroll.

**Files changed**
- `SidecarKit/Sources/SidecarKit/AllDisplays.swift` (new) -- where each screen sits in the picture, which screen and point a touch lands on, which touches and scrolls are passed on. This pass: `passesScroll(at:)` and `scrollPause`.
- `SidecarKit/Sources/SidecarKit/DisplayChoice.swift` -- All Displays as a real choice: what the Mac has after a pick, a failure, a change made elsewhere and a restart; when every screen is drawn; what is put back after a failed pick; the three "Use As" items; three pictures a round.
- `SidecarKit/Sources/SidecarKit/Wire.swift` -- message code 18, the screen layout.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- the phone keeps the layout it is sent.
- `SidecarKit/Tests/SidecarKitTests/AllDisplaysTests.swift` (new), `DisplayChoiceTests.swift`, `WireTests.swift` -- the logic tests for the above. This pass: one new test of the scroll pause.
- `Host/AllDisplaysPicture.swift` (new) -- captures the other screens and draws the every-screen picture.
- `Host/Pipeline.swift` -- starts, stops and re-lays-out the every-screen picture and feeds it to the encoder.
- `Host/InputInjector.swift` -- sends each touch to the screen under the finger. This pass: asks the rule about each scroll with the time it arrived.
- `Host/HostController.swift` -- applies a pick or the saved choice of All Displays, follows screens that come and go, sends the layout and three sheet pictures.
- `Host/DisplayPictures.swift` -- the sheet's picture of all screens together.
- `Host/HostApp.swift` -- "Use As" lists All Displays.
- `Phone/DisplaysSheet.swift` -- the All Displays tile is an ordinary, enabled tile with its own picture.
- `PhoneSimTests/SimulatorCheckUITests.swift`, `PhoneSimTests/StandInMac.swift` -- the simulator check's All Displays steps and the stand-in Mac's layout message.
- `AGENTS.md`, `.github/workflows/tests.yml` (comments only) -- where All Displays lives and what is tested.
- `_bmad-output/test-artifacts/test-design/device-checklist.md` -- step 43 corrected; hands-on steps 45 to 51 for the real Mac. This pass: steps 39, 42 and 47 reworded.

**Review findings, this pass** (thorough: four lenses, 39 findings; each has a row in the second entry of the Review Triage Log. The first pass's 42 findings are in the first entry.)
- Patched, 3 entries covering 5 findings: trackpad scrolls dropped after a scroll on the black (medium; found by three lenses); checklist step 39 described a picture a correct build does not always show (low); checklist step 42 said "the other item" of a menu that now has three (low).
- Deferred, 2 new (in frontmatter `deferred`, the last two items): another screen's resolution changed during All Displays may leave that screen cropped or stretched (medium, unverified until tried on the real Mac); AGENTS.md's "every timer uses the main queue" has an unnamed exception in the drawing timer (low; the fix is a sentence in AGENTS.md).
- Carried from the first pass, not acted on again, 14: the same claims at the same places, with the code unchanged. Two of them are already in `deferred` (a stream that ends as it starts; the simulator tests never run).
- Rejected, new this pass, 18:
  - The phone's own screen drawn once from a stretched frame after a turn -- unverified, one moment if true, and blanking it instead is no better.
  - All Displays stopping with no frame of the phone's display at hand (two findings) -- needs a turn of the phone, a failing stream and a still screen together; the fix is new capture code.
  - The desktop strip in All Displays -- the intent leaves it to epic-desktop-strip.
  - All Displays ending in the middle of a touch (three findings) -- needs it to end while a finger is down; no button stays held; the fix adds state.
  - The main thread waiting on the capture queue -- for one draw, on a start, stop or screen change.
  - The picture's size read without a lock -- the answer is checked again in turn.
  - The drawing timer ticking while nothing changed -- by design; an idle tick costs next to nothing.
  - Another phone taking over during a saved All Displays -- false: the takeover raises the setup counter and the status line is not written.
  - Mirroring changed elsewhere in the second before a failing pick -- two rare things in one second.
  - "A second video stream" and the line added to the trackpad function -- false: one stream goes to the phone; the trackpad's move is as before.
  - The pick's steps, the round without an All Displays picture, the outline's timing, the menu's order (four findings) -- false: each is as the story's table asks or follows from one value in the code.

**Follow-up review recommended: false.** Patched this pass: high 0, medium 1, low 2. On a follow-up pass only a patched high asks for another review.

**Verification performed** (after this pass's patches)
- `cd SidecarKit && swift test`: 380 tests, 0 failures (379 before this pass, 352 before this story).
- `xcodegen generate`: project generated; `git status --porcelain -- '*/Info.plist' '*.entitlements' project.yml` prints nothing.
- `grep -n "protocolVersion = 1" SidecarKit/Sources/SidecarKit/Wire.swift`: one line (line 13).
- Compile checks: SidecarPhone (unsigned) BUILD SUCCEEDED; SidecarHost BUILD SUCCEEDED, signed, in this worktree's own build folder, never opened; SidecarViewer BUILD SUCCEEDED, never opened; SimulatorCheck `build-for-testing` TEST BUILD SUCCEEDED. No Swift warnings or errors in the output.
- Not run: the simulator tests (they run on GitHub once this is pushed; nothing was pushed) and anything on the Mac, a simulator or a phone.

**Residual risks**
- UNVERIFIED on a real Mac: everything in `Host/` for All Displays. Whether the picture appears, is smooth and rightly coloured, whether screens sit as in Arrange Displays, whether taps land on the right screen and spot, whether a monitor plugged in or out is followed within two seconds, whether sound stays in step. Device-checklist steps 45 to 51 are the user's hands-on list.
- The scroll pause is a guess at 0.3 s and has run in no hands. Two fingers that rest on the black for longer than that in the middle of a scroll and then go on will scroll whatever is under the Mac's pointer; a trackpad scroll begun within 0.3 s of a scroll on the black is still dropped until the fingers pause. Checklist step 47 tries the ordinary order.
- The simulator check has not run with these tests; a failure there would show on GitHub after the push.
- Screens are drawn at fractional pixel positions, which may soften text slightly; not looked at on a phone.
- The seven deferred items in frontmatter: the first pass's five and this pass's two.
- All tasks are ticked; none is unfinished.
