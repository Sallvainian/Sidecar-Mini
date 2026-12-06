---
title: 'Tap a tile to switch desktop'
type: feature
ticket: '2'
created: '2026-12-06'
status: done
baseline_revision: '8457f62a5b2a5d6f7bf519c4af05386f1db953f3'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-desktop-strip/tickets/story-tap-a-tile-to-switch-desktop.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png
warnings: [oversized]
deferred:
  - summary: >-
      A touch that only stops a strip that is still gliding after a flick may also count as a tap on the tile under the finger, and so ask the Mac for a desktop the user did not choose.
    evidence: |-
      Not shown to happen: no simulator test may run on the user's Mac, and no test flicks the strip and then touches it. By reading, the tap recogniser sits on the
      scrolling view and `tapped` checks only that the tap ended, that the strip shows and that a list is drawn; nothing tells a touch that stops a glide from a tap.
      Whether iOS reports that touch as a tap is the open question. It needs more desktops than fit (about seven or more in layout A's row), a flick, and a touch while
      the tiles still move. If true: the Mac goes to a desktop the user only touched to stop the strip; the strip then shows where the Mac really is.
      What settles it: on the phone, or in a simulator test on GitHub, flick a strip of sixteen desktops, touch it once while it glides, and see whether the stand-in Mac
      (or the real Mac) receives a desktop request. If it does, the fix is to ignore a tap whose touch began while the strip was gliding.
    location: >-
      Phone/DesktopStripView.swift (init: the tap recogniser; tapped)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E02-REQ-15, E02-REQ-16, E02-REQ-17, E02-REQ-19, INV-1, INV-2

**Problem:** The strip shows the Mac's desktops, but its grey tiles are drawn "off" and ignore taps. The phone has no way to ask the Mac for a desktop, and the Mac has no way to go to one.

**Approach:** Add one new message, the desktop request (code 12), sent by the phone when a grey tile is tapped. The Mac's decision goes into SidecarKit so `swift test` proves it: from macOS's description of its spaces and the requested desktop it gives a plan (left or right, how many Control-arrow presses, when each is due). The Mac app only sends the presses. The phone never moves the pill by itself: the pill follows the lists the Mac sends, so a switch that fails leaves the strip telling the truth.

## Boundaries & Constraints

**Always:**
- INV-1: the desktop request is a new `MessageType` code, 12, the next free number. No existing code or message layout changes.
- INV-2: `Wire.protocolVersion` stays 1. Both apps skip codes they do not know, so an old Mac ignores a new phone's request.
- The pill shows only what the Mac last reported. A tap changes nothing on the phone's screen.
- The Mac plans every request afresh from what macOS says at that moment, by the desktop's id, and sends nothing for a desktop that is not in the phone screen's current list (story 1's note).
- A tile tap sends the request alone: it neither uses nor clears a latched ⌘, ⌥, ⌃ or ⇧.
- Story 1's display rules stay: places, sizes, scrolling, fades, labels, identifiers. `DesktopStrip.frames`, `offset` and `fades` are untouched and their tests pass unchanged.
- `.main` queue and `MainActor.assumeIsolated` for every timer in `Host/`.
- Never hand-edit `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`.

**Never:**
- Nothing uses the user's Mac beyond `swift test` and the compile checks: no simulator boot or test run, no AXe, no `fold-helper.py`, no `DeviceCheck/run.py`, no launched app, no script that presses keys, moves the pointer or reads or changes the Mac's desktops.
- No private Apple function to switch desktops, no event tap, no hot-key registration, no key remapping: Control-Left and Control-Right on the Mac's own keyboard keep working as before.
- No pill moved by the phone ahead of the Mac's report, no "switching…" state, no retry, no error text.
- No tile or request for a full-screen app space (epic non-goal).
- epic-display-choice: which screen is "the phone's screen" in All Displays.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| INV-1 | Message | A desktop request for id 13 | Encodes as code 12 with payload `{"id":13}` and decodes to the same value; codes 1 to 11 unchanged; code 13 still decodes to nil; version still 1 | Bad JSON: decode throws, as for hello |
| E02-REQ-15 | Plan, 9 desktops | Desktop 6 current, request desktop 9; desktop 9 current, request desktop 1 | 3 Control-Right presses; 8 Control-Left presses. First due at 0 s, each later than the one before, last within 1 s | No error expected |
| E02-REQ-15 | Many presses | 40 presses needed | Last press still due within 1 s: the gaps shrink | No error expected |
| E02-REQ-15 | Full-screen app current | Spaces: desktop 1, desktop 2, full-screen app (current), desktop 3; request desktop 2, then desktop 3 | 1 Control-Left; 1 Control-Right. The plan starts from the app's place | No error expected |
| E02-REQ-15 | Full-screen app in between | Spaces: desktop 1 (current), full-screen app, desktop 2; request desktop 2 | 2 Control-Right: the app's space counts as a press | No error expected |
| E02-REQ-15 | Which screen | Phone's screen and built-in screen described; phone mirrors main; one shared entry "Main" | The plan counts in the phone screen's entry; in the mirrored screen's entry; in "Main" with "bring the pointer over" false (true in the other two) | Phone's screen not described: no plan |
| E02-REQ-17 | Nothing to do or not possible | Requested id is current; is unknown; is a full-screen app's; is on the built-in screen only; no "Current Space"; a private function missing; description unreadable | No plan, so the Mac sends no key. With a function missing the description is never asked for | No crash, session untouched |
| E02-REQ-16 | Which tile a tap means | Tap at an x inside tile 3; in the gap between 3 and 4; in the padding before tile 1; on the pill | Tile 3; the nearer of 3 and 4; tile 1; the pill's number. A request is made for a grey tile's id and none for the current desktop | Empty list or number out of range: no request |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` (codes 1-11), `DesktopList` (JSON, code 11) is the pattern for the new JSON message; `Message.encoded()` / `decode` (nil for unknown codes).
- `SidecarKit/Sources/SidecarKit/DesktopRules.swift` -- `DesktopSource` (three closures the Mac app fills in), `DesktopFunctions.missing(in:)`, `DesktopListRule.list(from:screen:mirrors:)`: its first lines choose the screen's entry (mirrored, else own, else the lone "Main"); `id(of:)`, `isDesktop`. The plan must choose the entry by the same rule: share it, do not copy it.
- `SidecarKit/Sources/SidecarKit/DesktopStripLayout.swift` -- `DesktopStrip.tilesAreWired` (false) and `offStrength`; `Frames.items` (one rectangle per desktop, measured from the left end of what scrolls), `gap`, `padding`.
- `SidecarKit/Sources/SidecarKit/Keyboard.swift` -- `MacKey.leftArrow` 0x7B, `MacKey.rightArrow` 0x7C. `KeyModifiers.control` is in `Wire.swift`.
- `SidecarKit/Sources/SidecarKit/VolumeKey.swift` -- the pattern for "SidecarKit gives the numbers, the Mac app posts them".
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `send(_:)` overloads call `connection.send`.
- `Host/HostController.swift` -- `handle(_:from:)` switch on client messages (`.key` goes to `pipeline?.injector.handle`), `sendDesktopsIfChanged` (its `guard` is the "session is live" test to reuse), `timers`, `tearDown`, `promote`. `DesktopReader.source(for: pipeline.displayID)` builds the `DesktopSource`.
- `Host/InputInjector.swift` -- `handle(_ event: KeyEvent)` posts a key with its modifier flags: a latched ⌃ and ← from the phone's keyboard already go this way. `displayID`, `heldButton`, and how a pointer move is posted (`handle(_ event: RelativePointerEvent)`).
- `Phone/DesktopStripView.swift` -- `hitTest` gives every touch to `scroll`; `DesktopItemView.show(number:)` draws a grey tile off (`alpha`, `.notEnabled`); `layOut` computes `frames` each time and does not keep them.
- `Phone/DeckButtonRow.swift` -- owns layout A's strip (`strip`, `desktops`); its `hitTest` keeps the open Zoom pair's touches. `Phone/TrackpadView.swift` -- owns the strip on the trackpad (`strip`, `desktops`); `haptics` there and in the row are the pattern for a light vibration.
- `Phone/InputDeck.swift` -- `DeckButtonRowRepresentable` and `TrackpadRepresentable` set `view.onKey = { [session] in session.send($0) }`. `Phone/SideButtonDeck.swift` -- same for layouts B and C (`view.trackpad`).
- `PhoneSimTests/StandInMac.swift` -- records every message it decodes, so it records the new one with no change; it sends only what a test tells it to, so it "ignores" a request by default.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `MARK: - Desktop strip` (4 tests) and `MARK: Desktop strip` helpers: `showTheDeckUprightForTheStrip`, `showDesktops`, `stripOnScreen`, `settledStrip`, `inputMessages`, `checkGreyTiles` (expects the off strength). Lines that assert the tiles are off or that a tile tap sends nothing: the row test (`isEnabled` twice, and the "Tapping a tile belongs to a later change" block), the extra-keys test (`FoldHelper.tap` on a tile), the B-and-C test (same).
- `SidecarKit/Tests/SidecarKitTests/` -- `WireTests.testCodes1To10AreUnchangedAndTheVersionIsStill1` (asserts code 12 is unknown), `DesktopRulesTests` (hand-written descriptions: `space`, `fullScreenApp`, `screen`, `source` helpers), `DesktopStripLayoutTests` (asserts `tilesAreWired` false and `offStrength`), `RefusalTests.swift` `startHost { connection, event in }` for a localhost test.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `MessageType.desktopRequest = 12` (client → host, JSON), `struct DesktopRequest: Codable, Equatable, Sendable { id: UInt64 }`, `Message.desktopRequest`, encode and decode -- the tracer bullet's first layer (INV-1).
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `send(_ request: DesktopRequest)` -- the phone's way to send it.
- [x] `SidecarKit/Sources/SidecarKit/DesktopRules.swift` -- move the "which screen's entry" choice out of `DesktopListRule.list` into one function both rules call, which also says whether the entry is the shared "Main" one; `list` behaves as before.
- [x] `SidecarKit/Sources/SidecarKit/DesktopSwitch.swift` (new) -- `DesktopSwitchPlan` (direction, number of presses, when each is due, the key code and modifier of a press, whether the pointer must be on the screen first) and `DesktopSwitchRule.plan(for:from:)` taking a `DesktopRequest` and a `DesktopSource` -- the Mac's decision, testable without a Mac.
- [x] `SidecarKit/Sources/SidecarKit/DesktopStripLayout.swift` -- remove `tilesAreWired` and `offStrength`; add the tap rule: which desktop an x in the scrolling content means, and the request a tap on that desktop makes (none for the current one).
- [x] `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `DesktopSwitchTests.swift` (new), `DesktopStripLayoutTests.swift`, `DesktopRulesTests.swift`, `RefusalTests.swift` -- one test per matrix row; the existing wire test moves its "unknown code" check to 13; a localhost test that a request sent by a `ClientSession` reaches the host; existing list-rule tests pass unchanged.
- [x] `Phone/DesktopStripView.swift` -- grey tiles at full strength with the button trait; a tap (finger lifted without sliding) anywhere in the strip's height asks the tap rule and hands a request to `onRequest`, with a light vibration; the pill does nothing.
- [x] `Phone/DeckButtonRow.swift`, `Phone/TrackpadView.swift`, `Phone/InputDeck.swift`, `Phone/SideButtonDeck.swift` -- carry the strip's request to `session.send` in layouts A, B and C.
- [x] `Host/InputInjector.swift` -- one function that puts the pointer on the phone's display (or the display it mirrors) when it is not there already.
- [x] `Host/HostController.swift` -- on `.desktopRequest` in a live session: ask `DesktopSwitchRule` for a plan, drop presses still waiting from an earlier request, bring the pointer over if the plan says so, send each press (Control-arrow down, then up) through `pipeline.injector` when it is due; drop waiting presses when the session ends or a new client takes over; one log line per request.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- new test `testTappingATileAsksTheMacForThatDesktop`; update the three existing tests where they assert tiles are off or that a tile tap sends nothing; `checkGreyTiles` reads the grey at full strength.
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- one phrase each on what the tests now cover (33 simulator tests); checklist steps for the story's three Untested items, and its "Tapping a tile does nothing yet" sentence removed.

**Acceptance Criteria:**
- E02-REQ-15: WHEN the simulator check taps `desktop-3` while the stand-in Mac's list is ids 11, 12, 13, 14 with 12 current, the stand-in Mac shall record exactly one desktop request, for id 13.
- E02-REQ-15: WHEN that tap is made, the stand-in Mac shall record no key, pointer, click or scroll message.
- E02-REQ-17: WHILE the stand-in Mac ignores that request and keeps reporting 12 current, `desktop-2` shall stay labelled "Desktop 2, current" and `desktop-3` "Desktop 3".
- E02-REQ-16, E02-REQ-19: WHEN the simulator check taps the current pill, the stand-in Mac shall record no desktop request.
- E02-REQ-15: WHEN the stand-in Mac then reports 13 current, `desktop-3` shall be labelled "Desktop 3, current" and lie inside the tray.
- E02-REQ-15: WHEN AXe taps the third tile where the strip lies on the trackpad (layout A with Extra keys open, layout B, layout C), the stand-in Mac shall record one desktop request for id 13 and no click.
- E02-REQ-15: WHILE the strip shows, each grey tile shall be reported enabled and its centre pixel shall read DESIGN.md's tile grey at full strength.
- E02-REQ-19: The new test shall be part of `SimulatorCheckUITests`, which the GitHub job "Phone app in the iPhone Duo simulator" runs.
- INV-2: `Wire.protocolVersion` shall equal 1 after this change.
- Must not change: `grep -rn "tapCreate\|RegisterEventHotKey\|CGSManagedDisplaySetCurrentSpace" Host SidecarKit/Sources` shall print nothing.

## Implementation Notes

- **Files touched.** SidecarKit: `Wire.swift` (code 12, `DesktopRequest`), `ClientSession.swift`, `DesktopRules.swift` (one shared "which screen's entry" rule), `DesktopSwitch.swift` (new), `DesktopStripLayout.swift` (tap rule; `tilesAreWired` and `offStrength` removed); tests `WireTests.swift`, `DesktopSwitchTests.swift` (new), `DesktopStripLayoutTests.swift`, `DesktopRulesTests.swift`, `RefusalTests.swift`. Mac app: `Host/HostController.swift`, `Host/InputInjector.swift`. Phone app: `Phone/DesktopStripView.swift`, `DeckButtonRow.swift`, `TrackpadView.swift`, `InputDeck.swift`, `SideButtonDeck.swift`. Simulator check: `PhoneSimTests/SimulatorCheckUITests.swift`. Documents: `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md`.
- **Decision: a tap exactly halfway between two tiles means the tile on the right.** The plan said "the nearer"; at the exact middle neither is nearer.
- **Decision: the pointer move keeps a held button held.** If the phone is holding Click when the pointer is brought to the phone's display, the move is posted as a drag, as trackpad moves are.
- **Changed at review: a press carries the function flag as well as Control.** Design Notes and the first build said Control alone. Apple's documentation of `NSEvent.ModifierFlags.function` counts the arrow keys as function keys (read 2026-12-06), so a real Control-arrow press has that flag and the first build's press did not. Whether macOS ignores a press without it is UNVERIFIED.
- **Review fixes were applied by this session, not by the implementing subagent.** The workflow asks for the same subagent; the only way to reach it again does not wait for its answer, and this run may not end its turn to wait.
- **Review diff.** The plan file was part of the diff the reviewer read, as the workflow says.
- **No note left for a later ticket.** Story 2 is the last entry of this epic.
- **Not run on this Mac, by the user's rule:** every simulator test. Compiled only.

## Plan Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 5 findings — high 0, medium 1, low 2, false 1, maybe-false 1
- findings:
  - `[maybe-false]` `[defer]` Quick 1: a touch that only stops a gliding strip probably also asks the Mac for the desktop under the finger — cannot be settled here: it turns on whether iOS reports that touch as a tap, and no simulator test may run on this Mac. By reading, nothing in `DesktopStripView.tapped` tells the two apart. If true it is medium: a desktop switch the user did not ask for. What would settle it: flick a strip of sixteen desktops and touch it while it glides, on the phone or in a simulator test on GitHub. The fix would be a guard on a state not shown to happen, so it is not patched. In `deferred`, medium (unverified).
  - `[medium]` `[patch]` Quick 2: the Control-arrow press is posted without the function flag a real arrow key carries, so macOS may not take it for its desktop shortcut — true as far as it can be read: `InputInjector.handle(KeyEvent)` sets the event's flags to exactly the message's modifiers, and the plan gave Control alone. Apple's documentation counts the arrow keys as function keys. Whether macOS ignores a press without the flag is UNVERIFIED; if it does, no tile tap would switch the real Mac. Fixed: `DesktopSwitchPlan.modifiers` is Control and function; `testAPressIsControlAndAnArrowKey` pins it. The phone keyboard's own arrow keys send no such flag; that was so before this change and is left alone.
  - `[low]` `[patch]` Quick 3: when the shortcuts are off, a tap still moves the Mac's pointer to the phone's display and types the presses into the app in front, and checklist step 25 does not say so — true by reading `HostController.switchDesktop`: the pointer move and the presses go out with no check that the Mac moved. The story's approach is those presses, and the epic assumes the shortcuts are on, so the behaviour stays. Fixed: step 25 now names both effects as expected.
  - `[false]` `[reject]` Quick 4: the plan's tasks are unticked and its notes and logs are empty — about the plan file, with no defect in the code. They are filled in after the review, which is when the reviewer read it.
  - `[low]` `[patch]` Quick 5: one comment line in `SimulatorCheckUITests.swift` was left unwrapped — true. Fixed: re-wrapped.

## Design Notes

**Wire.** `{"id":13}`: the desktop's own id from the list the phone holds, not its number. If a desktop was moved or removed after the phone's last list, the Mac still finds the right one or finds none; a number would name the wrong desktop.

**Plan.** Take the phone screen's entry by the list rule's choice. Count places in the entry's whole "Spaces" array, full-screen apps included: from the place of "Current Space" to the place of the requested id. Further right in the array means Control-Right. The target must be one of the desktops `DesktopListRule.list` gives for that entry. Whether full-screen apps count as a press on a real Mac is the story's UNVERIFIED assumption.

**Timing.** First press at 0 s. Later presses 0.1 s apart, or closer when that would put the last one after 0.9 s: the gap is `min(0.1, 0.9 / (presses - 1))`. Examples: 3 presses at 0, 0.1, 0.2; 8 presses end at 0.7; 40 presses end at 0.9. How fast macOS takes repeated presses is UNVERIFIED.

**Pointer.** The story assumes Control-arrows switch the desktops of the screen the pointer is on, and the user's Decision allows moving it. So when the plan's entry is a screen's own (not "Main"), the Mac app first moves the pointer to the middle of that screen unless it is already on it. With shared desktops every screen switches together, so the pointer stays.

**A second request while presses wait.** The waiting presses are dropped and the new request is planned from what macOS reports then. Simplest rule; what macOS reports in the middle of a switch is UNVERIFIED, so two taps inside a second may land on the wrong desktop. The strip still shows where the Mac really is.

**Tap rule.** A tile's touch area is the tile plus half the 6-pt gap each side, over the strip's whole height (EXPERIENCE.md, Touch Targets: 32 × 46 in the row, 32 × 40 on the trackpad); the padding at each end belongs to the first and last. So every x maps to the nearest item. The view asks the rule with the tap's x in the scrolling content.

**Tap, not touch-down.** The strip scrolls, so a touch is a tap only once it lifts without sliding. A tile therefore acts on lift, as EXPERIENCE.md says for buttons that are not keys, and the light vibration comes with the tap, not at touch-down: a vibration at every touch-down would also fire at the start of each scroll.

**`tilesAreWired` goes.** Nothing in the strip is off any more, so the switch and `offStrength` are removed, not left set to true.

**Simulator test.** Starts like the other strip tests (`showTheDeckUprightForTheStrip`), sends ids 11-14 with 12 current, then in order: tap `desktop-3` (one request, id 13, no input message); wait 1.5 s and send the same list again (labels unchanged); tap `desktop-2` (still one request); send 13 current (pill on `desktop-3`, inside the tray); tap `desktop-1` (a second request, id 11).

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new wire, switch-plan and tap-rule tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `grep -rn "tapCreate\|RegisterEventHotKey\|CGSManagedDisplaySetCurrentSpace" Host SidecarKit/Sources` -- expected: empty.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, signed, in this folder's own build location. It compiles only; the result is never opened.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.

**Manual checks (if no CLI):**
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run.
- Untested, for the user to try on the real Mac: tapping a tile shows that desktop on the phone within 1 s, also from a full-screen app; with the Control-arrow desktop shortcuts turned off, a tap leaves the strip marking the desktop the Mac is really on; Control-Left and Control-Right on the Mac's own keyboard still work.

## Auto Run Result

Status: built

**Summary.** Tapping a grey tile in the desktop strip now asks the Mac for that desktop (a new message, code 12, carrying the desktop's own id). The Mac works out a plan from what macOS says at that moment: Control-Left or Control-Right, how many presses, and when each is due, the last within a second. It moves its pointer onto the phone's display first when each screen has desktops of its own, then sends the presses. The phone never moves the blue pill by itself: the pill follows the Mac's reports, so a switch that fails leaves the strip showing where the Mac really is. A tap on the current desktop's pill sends nothing. Grey tiles are no longer drawn "off". `Wire.protocolVersion` is still 1.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Wire.swift` — message code 12 and `DesktopRequest`.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` — sends a desktop request.
- `SidecarKit/Sources/SidecarKit/DesktopRules.swift` — one shared rule for "which screen's entry", used by the list and by the switch plan; the list behaves as before.
- `SidecarKit/Sources/SidecarKit/DesktopSwitch.swift` (new) — the switch plan: direction, number of presses, timing, the key of a press, whether the pointer is brought over.
- `SidecarKit/Sources/SidecarKit/DesktopStripLayout.swift` — which tile a tap means and what it asks for; the "tiles are off" switch is gone.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `DesktopSwitchTests.swift` (new), `DesktopStripLayoutTests.swift`, `DesktopRulesTests.swift`, `RefusalTests.swift` — the logic tests.
- `Host/HostController.swift` — handles a desktop request: plans it, sends the presses when due, drops waiting presses when another request arrives or the session ends.
- `Host/InputInjector.swift` — moves the pointer to the phone's display when it is elsewhere.
- `Phone/DesktopStripView.swift` — grey tiles at full strength, as buttons; a tap sends a request with a light vibration.
- `Phone/DeckButtonRow.swift`, `TrackpadView.swift`, `InputDeck.swift`, `SideButtonDeck.swift` — carry the request to the session in layouts A, B and C.
- `PhoneSimTests/SimulatorCheckUITests.swift` — new test `testTappingATileAsksTheMacForThatDesktop` (33 tests in all); three existing strip tests now expect enabled tiles and a request on a tile tap.
- `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` — what the tests cover; hands-on steps 24 to 26.

**Review findings** (quick: one reviewer, 5 findings; every row is in the Review Triage Log).
- Patches applied: 3 — 0 high, 1 medium, 2 low.
  - medium: a press now carries the function flag a real arrow key carries, as well as Control.
  - low: checklist step 25 says the pointer may jump and the app in front gets the presses when the shortcuts are off; one comment re-wrapped.
- Deferred: 1 — a touch that stops a gliding strip may count as a tile tap (medium, unverified).
- Rejected: 1 — "the plan's tasks are unticked and its notes are empty": about the plan file, not the code; it is filled in after the review.

**Follow-up review recommendation: false.** Patched this pass: 0 high, 1 medium, 2 low. A first pass asks for another review after a patched high or two patched mediums; there was one medium, and its fix is one constant with its test.

**Verification performed** (on the patched code).
- `cd SidecarKit && swift test` — 261 tests, 0 failures. Every row of the case table has a test that ran and passed.
- `xcodegen generate` — project generated; no tracked `Info.plist` or entitlements file changed.
- `grep -rn "tapCreate\|RegisterEventHotKey\|CGSManagedDisplaySetCurrentSpace" Host SidecarKit/Sources` — empty. `Wire.protocolVersion` reads 1 (INV-2).
- Phone app compile (`SidecarPhone`, unsigned) — BUILD SUCCEEDED.
- Mac app compile (`SidecarHost`, in this folder's own build location, never opened) — BUILD SUCCEEDED.
- Simulator tests compile (`SimulatorCheck`, `build-for-testing`) — TEST BUILD SUCCEEDED. Nothing was run.

**Residual risks.**
- The simulator tests are compiled and not run, the new one and the changed ones included. GitHub runs them when this is pushed. The acceptance criteria that name the simulator check are met in code only until then.
- Everything on the real Mac is UNVERIFIED, for the user to try with checklist steps 24 to 26: that a tap shows the desktop within 1 s, also from a full-screen app; that the strip stays truthful with the shortcuts off; that Control-arrows on the Mac's own keyboard work as before.
- Assumptions the switch rests on, all UNVERIFIED: Control-arrows switch the screen the pointer is on; an app in full screen counts as one press; macOS takes presses 0.1 s apart or closer; macOS takes the app's posted press for its shortcut; the pointer move takes effect before the first press.
- Two taps inside a second: the second is planned from what macOS reports in the middle of the first switch, so the Mac may land on the wrong desktop. The strip still shows where it is.
- With the Control-arrow shortcuts turned off or changed, a tap moves the pointer to the phone's display and types the presses into the app in front.
- A touch that stops a gliding strip may count as a tap (in `deferred`).
- All execution tasks are done; none is left unticked.
