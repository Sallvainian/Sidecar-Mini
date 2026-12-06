---
title: 'Type and point on layout A'
type: feature
ticket: '1'
created: '2026-12-05'
status: done
baseline_revision: '55f0676933118b2c556eca7e902ccb8fc5fea220'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: true
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layout-a.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/fold-states.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png
  - _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
  - _bmad-output/initiative-duobook-parity/mockups/previews/layout-a.png
  - _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png
  - _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png
  - DeviceCheck/run.py
  - DeviceCheck/probe.swift
  - PhoneUITests/DeviceCheckUITests.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
  - .github/workflows/tests.yml
  - AGENTS.md
warnings: [oversized]
deferred:
  - summary: >-
      The device check on the real Mac and iPhone Duo has never run with this change, so its new steps and the requirements they prove are unverified.
    evidence: |-
      DeviceCheck/run.py stopped at its build step on 2026-12-05 21:01 with "The device needs to be unlocked to continue". The new code in DeviceCheck/run.py, DeviceCheck/probe.swift and PhoneUITests/DeviceCheckUITests.swift compiles but has not executed on the phone. Settled by one passing run of: python3 DeviceCheck/run.py --device "Figure it Out".
    location: >-
      DeviceCheck/run.py
    severity: medium (unverified)
  - summary: >-
      Emoji ships switched on although no run has shown that control-command-space sent from the phone opens the Mac's emoji picker.
    evidence: |-
      DeckButton.emojiIsWired is true. The only evidence is a script on the Mac posting the same key event, which opened the picker (owner "Emoji & Symbols"). Settled by step A4 of the device check; if no picker opens, set emojiIsWired to false.
    location: >-
      SidecarKit/Sources/SidecarKit/DeckLayout.swift:22
    severity: medium (unverified)
  - summary: >-
      The fold test now folds the simulator fully shut in one move, a step an earlier comment said took the app off screen on GitHub's simulator.
    evidence: |-
      It passed three times on this Mac's iPhone Duo simulator with AXe 2.2.0. GitHub has not run this change. Settled by the first run of the "Phone app in the iPhone Duo simulator" job; if the floating button never shows after "closed", use 40 degrees as the old test did.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift:526
    severity: medium (unverified)
  - summary: >-
      The Emoji button draws a solid white face; the approved pictures draw an outlined one.
    evidence: |-
      Seen in the simulator screenshot layout-a.png taken on 2026-12-05. The code asks for the symbol "face.smiling"; why iOS 27.2 draws it filled was not found in the time left, so no fix was guessed.
    location: >-
      Phone/DeckButtonRow.swift:197
    severity: low
operator_actions:
  - "Unlock the iPhone Duo named \"Figure it Out\", open it out flat and hold or stand it upright with the fold running across the middle, unplug its cable, and keep it on the same Wi-Fi as the Mac with the Sidecar Mini app open on the Mac."
  - "Allow the terminal you will use under System Settings > Privacy & Security > Accessibility, so the check can catch the phone's keys and clicks."
  - "From a checkout that has this ticket's commit, run: xcodegen generate && python3 DeviceCheck/run.py --device \"Figure it Out\" and confirm every step, including A1 to A5, reads PASS."
  - "If step A4 reports that no emoji picker opened, ask for Emoji to ship off: set DeckButton.emojiIsWired to false in SidecarKit/Sources/SidecarKit/DeckLayout.swift."
  - "Push this work to GitHub and confirm the job \"Phone app in the iPhone Duo simulator\" passes; that is the simulator check the story names."
---

<intent-contract>

## Intent

**Traces:** E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-04, E01-REQ-05, E01-REQ-10, E01-REQ-11, E01-REQ-12, E01-REQ-13, E01-REQ-14, E01-REQ-15, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-26, E01-REQ-27, E01-REQ-29, E01-REQ-30, E01-REQ-31, E01-REQ-35, E01-REQ-36, INV-1

**Problem:** The bent iPhone Duo shows a five-row keyboard with a "Trackpad" key or a full trackpad, never both, and none of DuoBook's buttons. Both automated checks depend on that key, on the "Keyboard" bar and on the floating … button.

**Approach:** Replace the bottom half with layout A at EXPERIENCE.md's sizes: a button row, a four-row keyboard with the arrows in its bottom row, and a small trackpad; the Keyboard button swaps keys for the big trackpad; More opens a panel with the layout picker and "Connection and screen". Move both checks to the new controls, fold the simulator with AXe, and extend the device check to type on layout A and measure it.

## Boundaries & Constraints

**Always:**
- INV-1 (Wire compatibility): esc, tab and Emoji use the existing `KeyEvent` message; no new `MessageType`, no change to `Wire.swift`.
- Unchanged: trackpad gestures (move, tap, two-finger tap, two-finger scroll, tap-then-drag); hold-space trackpad; letter keys, ⇧ ⌃ ⌥ ⌘ latch and lock; the 123 and #+= layers' character keys; the folded and flat screens; the contents of today's controls panel.
- `.main` queue and `MainActor.assumeIsolated` for every timer in `Phone/`.
- Sizes come from EXPERIENCE.md, "Sizes on the iPhone Duo"; colours from DESIGN.md.
- A device-check step that is skipped for a missing Mac permission counts as failed.

**Never:**
- Story 1.2: Extra keys' six keys, the Zoom pop-out, the three-finger swipe and its switch in the More panel. `deck-extra` and `deck-zoom` are drawn "off".
- Stories 1.3 and 1.4: layouts B and C. Their pictures show "off".
- Later epics: actions for Apps, Microphone, Displays, desktop tiles.
- No change to `Host/`, no hand edits to `SidecarMini.xcodeproj`, `*/Info.plist` or `*.entitlements`.
- No private Apple interface in `PhoneSimTests/` once `SimulatorHinge.swift` is gone.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01-REQ-01, -02, -03, -05 | Deck on | Laptop layout "On", reset settings | Top to bottom: button row, keyboard, small trackpad; no floating … | No error expected |
| E01-REQ-01, -02 | Deck off | Laptop layout "Off", or "Auto" with the hinge closed or open | No deck; floating … shows | No error expected |
| E01-REQ-01, -02 | Auto, bent | "Auto", fold across, hinge inside 50–140° | Deck shows; no floating … | No error expected |
| E01-REQ-04 | Keyboard shape | Each of letters, 123, #+= | 4 rows of 10 units; no "Trackpad" key; bottom row ends ← ↑ ↓ →, ↑ above ↓ in one 0.7-unit column | No error expected |
| E01-REQ-05 | Sizes | Deck 637 × 459.5 pt | Gap 6, row 40 (slots 40·40·40·50·50·217·40·40·40·40·40), gap 6, keyboard 170 (rows of 38, 6-pt gaps), gap 8, trackpad 229.5 × 625; each within 1 pt | Bottom safe area over 16 pt: only the trackpad is shorter |
| E01-REQ-10, -11, -17 | Hide keys | Tap `deck-keyboard`; restart; tap again | Big trackpad 625 × 354 with Click and Right-click 48 pt tall 6 pt below, button blue and selected; still hidden after restart; keys back | No error expected |
| E01-REQ-10 | Small trackpad | Keys showing | No Click, no Right-click, no hint line | No error expected |
| E01-REQ-12, -14 | esc and tab | Tap ⌘, touch `key-⇥`; hold `key-esc` 1 s | tab down with ⌘ on touch; latch cleared on lift; esc repeats after 0.45 s, 25 per second | No error expected |
| E01-REQ-13 | Emoji | Finger lifts from `deck-emoji` | Space (key code 49) down then up with ⌃ and ⌘ only; a latched modifier is kept | If the device check finds no picker, Emoji ships "off" |
| E01-REQ-15 | Slide off | Touch Keyboard, Emoji or More, slide off, lift | No action | No error expected |
| E01-REQ-16 | Unwired | Touch Apps, Microphone, Displays, Zoom, Extra keys | 35% strength; no vibration; nothing sent; nothing opens | No error expected |
| E01-REQ-16 | Vibration | Touch any button that is not off | Light vibration | No error expected |
| E01-REQ-18 | Desktop space | Button row | The 217-pt slot is empty | No error expected |
| E01-REQ-26, -27, -17 | More panel | Tap `deck-more` | Panel over the deck, picture visible; three pictures with their labels; A has a 3-pt blue outline and a tick; B and C "off"; More blue | Reduce Motion: no slide for deck or panel |
| E01-REQ-29 | Layout saved | Restart | Layout A still shown, read from saved settings | Unknown saved value: layout A |
| E01-REQ-30 | Close | Done, a tap on the picture, a swipe down, or the deck going away | Panel closes; the picture tap sends no click | No error expected |
| E01-REQ-31 | Controls | Tap "Connection and screen" | Panel closes; today's controls panel opens unchanged | No error expected |
| E01-REQ-35 | Identifiers | Layout A buttons | Labels and identifiers of EXPERIENCE.md, Accessibility Floor; "on" reported as selected | No error expected |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Keyboard.swift` -- `KeyboardLayout.strip` (line 121) and `KeySpec.Action.trackpad` go; `bottomRow` (133) gets the arrows. `rows(for:)` returns 5 rows today.
- `SidecarKit/Tests/SidecarKitTests/KeyboardTests.swift` -- `testEveryRowFillsTheWidth` sums `width`; needs the stacked ↑↓ rule.
- `Phone/KeyboardView.swift` -- `layoutSubviews` (61) weights row 0 at 0.7 and pads a gap above and below; `press` (171) is the repeat rule to copy (0.45 s, then 1/25 s); `.trackpad` cases at 107 and 162; `KeyCapView` sets `key-<label>` identifiers (242) and colours (273).
- `Phone/TrackpadView.swift` -- `layoutSubviews` (49) always draws Click and Right-click at `min(56, 18%)`; `ClickButtonView` has no identifier.
- `Phone/InputDeck.swift` -- `@AppStorage("deckMode")` (keep the key and `DeckMode`), `ModifierHolder` shared by keyboard and trackpad, the "Keyboard" bar and hint line to remove.
- `Phone/PhoneApp.swift` -- `StreamScreen.fullScreen` (402): deck placement, `controlsButton` condition (431), `.animation` on `laptop` (445), `isLaptop` (452), `controls` (474, unchanged). `PhoneModel.init` (57) holds the simulator-only `SIDECAR_TEST_MAC_KEY` hook.
- `Phone/Assets.xcassets` -- only `AppIcon` today. Preview sources are 1200 × 1707 px.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `showControls` doubles as "session is live" (15, 84, 103, 242); `chooseLaptopLayout` (271); `key-Trackpad` (146); `app.buttons["Keyboard"]` (153); fold test (168) and `unfoldWithTheFoldAcross` (278) use `SimulatorHinge`; `requireAppAngle`/`appAngle` read `hinge-reading` (keep).
- `PhoneSimTests/SimulatorHinge.swift` -- private-interface fold; delete.
- `PhoneUITests/DeviceCheckUITests.swift` -- `showControls` as liveness (14, 110), `disconnect` (113), `setLaptopLayout` (123), `test04_keyboardAndTrackpad` (61).
- `DeviceCheck/run.py` -- phases at 271–292; `finish` (327) exits 1 only on FAIL. `DeviceCheck/probe.swift` -- event tap drops every host key (41–50); clicks are seen only on its panel.
- `.github/workflows/tests.yml` -- `simulator` job; `SIM_UDID` is set at line 85.
- AXe 2.2.0: `axe hinge set <closed|open|0–180> --udid`, `axe rotate left|right --udid`, `axe displays --udid --verbose` (JSON, `activePanel.currentOrientation`). AXe runs on the Mac; a UI test runs inside the simulator and shares the Mac's loopback network.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Keyboard.swift` -- remove `strip` and `.trackpad`; add `KeySpec.half` (`full`, `top`, `bottom`); bottom row 123 1.1 · ⌃ 0.85 · ⌥ 0.85 · ⌘ 0.95 · space 2.9 · ⏎ 1.35 · ← 0.65 · ↑ 0.7 top · ↓ 0.7 bottom · → 0.65; add `KeyboardLayout.units(of:)` that counts a `bottom` key as sharing the column before it -- E01-REQ-04.
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- new: `DeckButton` (order, identifier, VoiceOver label, slot width, behaviour: key / acts on lift / off), `emojiIsWired`, and `DeckLayoutA.frames(deck:keyboardHidden:)` returning the button row, each slot, keyboard, trackpad and click-button rects -- one tested source for E01-REQ-05, -16, -35.
- [x] `SidecarKit/Tests/SidecarKitTests/KeyboardTests.swift`, `DeckLayoutTests.swift` -- four rows of 10 units per layer, no "Trackpad" label, arrow order; layout A frames equal EXPERIENCE.md for 637 × 459.5 and for a shorter deck -- the matrix's edge cases.
- [x] `Phone/KeyboardView.swift` -- equal rows with gaps only between them; stack `top`/`bottom` halves in one column; drop `.trackpad` and `onShowTrackpad` -- E01-REQ-04, -05.
- [x] `Phone/TrackpadView.swift` -- `showsButtons`: off = pad fills the height, 6 pt in from each side; on = pad, 6-pt gap, 48-pt Click and Right-click; give the click buttons labels and button traits -- E01-REQ-10.
- [x] `Phone/DeckButtonRow.swift` -- new UIKit row: draws the eleven slots, tracks each touch, sends esc/tab with repeat, reports Keyboard, Emoji and More on lift, cancels on slide-off, shows on/off/pressed, vibrates, sets identifiers -- E01-REQ-12 to -18, -35.
- [x] `Phone/InputDeck.swift` -- lay out row, keyboard and trackpad from `DeckLayoutA.frames`; keep `deckMode`; send Emoji; expose the More state -- E01-REQ-05, -10, -11, -13.
- [x] `Phone/MorePanel.swift`, `Phone/Assets.xcassets/layout-{a,b,c}.imageset` -- new panel: "Layout", Done, three pictures, "Connection and screen"; saved layout in `@AppStorage("deckLayout")` -- E01-REQ-26, -27, -29, -31.
- [x] `Phone/PhoneApp.swift` -- hide the floating … while the deck shows; host the panel over the deck; a tap catcher over the picture while it is open; close it when the deck goes; no slide under Reduce Motion; simulator-only `SIDECAR_TEST_RESET` clears `laptopMode`, `deckMode`, `deckLayout` -- E01-REQ-02, -26, -30.
- [x] `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift`, delete `PhoneSimTests/SimulatorHinge.swift`, `xcodegen generate` -- the helper listens on the Mac's loopback and runs AXe; the test asks it and waits for the answer -- story Decision 2026-12-05.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- liveness and controls through More while the deck shows; new tests per matrix row; fold test on AXe, with sizes measured at the laptop angle -- E01-REQ-36.
- [x] `.github/workflows/tests.yml` -- `brew install cameroncooke/axe/axe`; start the helper before the check -- E01-REQ-36.
- [x] `PhoneUITests/DeviceCheckUITests.swift`, `DeviceCheck/run.py`, `DeviceCheck/probe.swift` -- phases for typing "the quick brown fox", ⌘ then tab, held esc, big trackpad and Click, More then "Connection and screen", Emoji, sizes with a screenshot; the probe lets ⌃⌘Space through, reports new on-screen windows, and records then drops a host click that falls outside the phone's display -- E01-REQ-36 and the story's `Verify`.
- [x] `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- replace the sentences about the private-interface fold, the "Trackpad" key and the "Keyboard" button.

**Acceptance Criteria:**
- E01-REQ-36: WHEN the GitHub simulator job runs, the simulator check shall cover layout A's keys, esc, tab, the Keyboard button swap, the unwired buttons and the More panel.
- E01-REQ-36: WHILE the deck shows, the simulator and device checks shall reach Laptop layout and Disconnect through `deck-more`, then "Connection and screen".
- E01-REQ-12, -14: WHEN the device check types "the quick brown fox", taps ⌘ then `key-⇥`, and holds `key-esc` 1 s, the Mac's recording window shall log exactly those letters, tab (48) with ⌘ alone, the next key without ⌘, and esc (53) about 14 times with the second 0.4–0.5 s after the first.
- E01-REQ-10: WHEN the device check slides right on the big trackpad and taps Click, the Mac's cursor shall move at least 40 pt right and one click shall arrive.
- E01-REQ-13: WHEN the device check taps `deck-emoji`, the recording window shall log ⌃⌘Space and a new on-screen emoji picker window shall appear within 2 s and be closed with esc.
- E01-REQ-05: WHEN either check measures layout A, each frame shall equal EXPERIENCE.md within 1 pt, and a screenshot shall be kept with the results.
- INV-1: The change shall leave `Wire.swift` and `Wire.protocolVersion` untouched.

## Implementation Notes

- **Not run: the device check.** `python3 DeviceCheck/run.py --device "Figure it Out"` was started once at 21:01 on 2026-12-05 and stopped at its build step: "The device needs to be unlocked to continue". Nothing was installed on the phone. As the Limits say, it was reported and not retried. So the new code in `DeviceCheck/run.py`, `DeviceCheck/probe.swift` (compiles) and `PhoneUITests/DeviceCheckUITests.swift` (compiles) has never run against the phone, and the acceptance criteria that name the device check (typing "the quick brown fox", ⌘ then tab, held esc, the big trackpad and Click, Emoji, sizes on the real phone) are UNVERIFIED.
- **Emoji stays wired, UNVERIFIED from the phone.** `DeckButton.emojiIsWired` is `true`. The fallback ("off") applies if the device check finds no picker; the check did not run, so it found nothing either way. Stand-in run on this Mac (macOS 27.3): a script posted the same event the Mac app posts for a key message (`CGEvent` for key code 49 with the control and command flags, to `.cghidEventTap`, no modifier key presses, as `Host/InputInjector.swift` does) and the emoji picker opened; esc closed it.
- **Emoji picker window.** Its windows are owned by "Emoji & Symbols" (two at layer 20, sometimes a third at layer 103). Learnt by pressing control-command-space from a script (System Events) with ghostty in front and comparing the on-screen window list before and after. `run.py` matches that owner name exactly.
- **Bottom safe area: 34 pt on the iPhone Duo simulator, not 16.** The deck there is 637 × 441.3 pt, so EXPERIENCE.md's rule applies: the row and keyboard keep their sizes and only the trackpad is shorter, by 18.2 pt (small trackpad 211.3 pt tall, big trackpad 335.3). Both checks accept a margin of 16 to 35 pt under the deck and shorten only the trackpad's expected height by the difference. UNVERIFIED on the real phone.
- **Fold turn-taking works.** `fold-helper.py` listens on 127.0.0.1:52031; the fold test passed locally with `hinge open|150|180|120|90|closed` and `rotate left` (run on the booted iPhone Duo simulator, Xcode's OS 27.2, AXe 2.2.0). Folding fully shut with AXe kept the app on the outer screen here; the old comment said it left the screen on GitHub's simulator, so that step is the one to watch in the first GitHub run.
- **Screenshots.** A picture taken by the test itself (`XCUIScreen.main.screenshot()` or `app.screenshot()`) is black on the iPhone Duo simulator, so the fold test asks the helper for `axe screenshot` at the laptop angle (`layout-a.png`, `big-trackpad.png`, `more-panel.png`); on GitHub they land in `build/screenshots` and are uploaded with the results file. The device check still attaches `XCUIScreen.main.screenshot()` and copies it out of the results file; whether that picture is black on the real open phone is UNVERIFIED.
- **Key labels.** EXPERIENCE.md says key labels keep today's sizing rule; at 38-pt keys that rule gives 13-pt function labels and 6-pt arrows on the half-height keys. `KeyCapView` uses DESIGN.md's typography instead: characters min(50% of key height, 22), function keys 15 to 18 pt, sized from the full row height for ↑ and ↓.
- **Device check steps.** The laptop deck's phases report as steps A1 (⌘ then tab, held esc), A2 (Keyboard button, Click), A3 (More, "Connection and screen"), A4 (Emoji), A5 (sizes, with the screenshot's path); typing and the trackpad stay steps 10 and 11. A step that cannot run without the Accessibility permission is reported FAIL, not SKIP.
- **Simulator tests run locally (`-only-testing`), all passing:** the six that are new or changed for layout A, the fold test, Disconnect and the stranger-without-the-key test. The one-minute background test and the version-refusal test were not run locally.

- **After review (2026-12-05).** Fixes applied in the main session, because a message to the implementing subagent would have run in the background, which this workflow forbids:
  - `DeviceCheck/run.py`, `PhoneUITests/DeviceCheckUITests.swift`: the phase that turns Laptop layout on (`test04_showLayoutA`) is split from the typing phase (`test04a_typeOnLayoutA`). Without the Accessibility permission nothing is typed or clicked: steps 10, A1, 11, A2 and A4 report FAIL without running. The Emoji step presses esc only when the picker itself opened, and a stuck esc no longer stops the script. When the phone never reports the Laptop layout choice from before, the script leaves the setting alone and says so.
  - `Phone/PhoneApp.swift`: the floating … stays when the screen is too narrow for the button row (under 420 pt of deck), where More would be cut off. On both iPhone Duo screens the row fits, so E01-REQ-02 holds there.
  - `Phone/KeyboardView.swift`, `Phone/InputDeck.swift`: the keyboard view also takes 3 pt above and 4 pt below the keys, so a touch in those gaps reaches the nearest key. Key positions are unchanged.
  - `Phone/MorePanel.swift`: a saved layout this build cannot show counts as A in the picker.
  - `PhoneSimTests/SimulatorCheckUITests.swift`: the tap on B must send nothing to the Mac.
  - Stale sentences in `DeviceCheck/run.py`, `PhoneUITests/DeviceCheckUITests.swift` and `_bmad-output/test-artifacts/test-design/test-design-qa.md`.
- **Matrix audit.** Every row has a test that ran and passed, with two limits no test can lift: the vibration itself cannot be observed (the test covers which buttons are off, and the same branch vibrates), and Reduce Motion is not switched on by any check (the code reads the system setting in `Phone/PhoneApp.swift`).

## Plan Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 13 findings — high 1, medium 2, low 6, false 1, maybe-false 3
- findings:
  - `[high]` `[patch]` The device check typed and clicked on the Mac even without the Accessibility permission, so the keys and the Click reached the real front window — confirmed at `DeviceCheck/run.py` (the typing phase ran before `can_type` was read; the trackpad phase ran unconditionally). Fixed: the layout phase is split from the typing phase, and steps 10, A1, 11, A2, A4 are not run and report FAIL without the permission.
  - `[maybe-false]` `[defer]` The device half of E01-REQ-05, -10, -12, -13, -14, -36 and the story's Verify line is unproven because the device check never ran — the phone was locked. Settled by one passing run on the unlocked phone; listed under `operator_actions`.
  - `[maybe-false]` `[defer]` Emoji ships wired without proof from the phone — settled by step A4 of the device check.
  - `[medium]` `[patch]` On a phone narrower than the button row with Laptop layout "On", More was cut off and the floating … was hidden — confirmed: the row needs 420 pt and a 393-pt phone gives 361. Fixed: the floating … stays when the row does not fit.
  - `[maybe-false]` `[defer]` Folding fully shut may take the app off screen on GitHub's simulator — passes on this Mac; settled by the first GitHub run.
  - `[low]` `[patch]` Touches in the gap strips beside the keyboard reached nothing, so top and bottom row keys answered to 41 pt instead of 44 — confirmed from the frames in `Phone/InputDeck.swift`. Fixed: the keyboard view takes 3 pt above and 4 pt below. The 3 pt above the button row stays outside it, as the design's 40 × 46 target says.
  - `[false]` `[reject]` Key label sizes break "key labels keep today's sizing rule" — that sentence sits under "Contrast and Dynamic Type" and says labels do not follow the system text size, which still holds; DESIGN.md, this epic's size contract, gives exactly the sizes used (characters min(50% of key height, 22), function keys 15–18), and the screenshot matches `mockups/sizes-layout-a.png`.
  - `[low]` `[patch]` A saved layout "b" or "c" would mark a dimmed picture as current while the deck shows A — confirmed in `Phone/MorePanel.swift`. Fixed: a layout that is not available counts as A.
  - `[medium]` `[patch]` The Emoji step could send esc into another app, leave a late picker open, or die on a stuck esc before restoring the setting — confirmed at `DeviceCheck/run.py`. Fixed: esc only when a picker window opened at any time in the recording, and the timeout is caught.
  - `[low]` `[patch]` The restore fell back to "Auto" when the earlier choice was unknown — confirmed. Fixed: unknown means the setting is left alone and step A6 says so. The other half (a failed trackpad phase can leave the keys hidden) is not changed: the next tap on the Keyboard button brings them back.
  - `[low]` `[defer]` The Emoji icon is a solid face, the mockups show an outline — confirmed in the screenshot; no verified fix in the time left, recorded under `deferred`. Not a pre-existing issue: deferred as a known cosmetic difference instead of guessing a symbol.
  - `[low]` `[patch]` The "B is off" test could not see a tap leaking through the panel — fixed: it now asserts nothing reached the Mac.
  - `[low]` `[patch]` Stale sentences about private Apple interfaces and step names — fixed in `test-design-qa.md`, `run.py` and `DeviceCheckUITests.swift`.

## Design Notes

- **One geometry source.** `DeckLayoutA.frames` is pure and tested against EXPERIENCE.md; the phone lays its three views out from the same rects, so the unit test and the screen cannot drift apart.
- **Stacked arrows.** `[…, ←(0.65), ↑(0.7, .top), ↓(0.7, .bottom), →(0.65)]`: the row reads ← ↑ ↓ → and `units(of:)` returns 10 because ↓ shares ↑'s column. Each half is `(rowHeight − 4) / 2` tall.
- **Key width.** Today's maths stays: unit `(637 − 6) / 10 = 63.1`, key `57.1`, inside the 1-pt allowance of "58".
- **Repeat code.** The deck row copies `KeyboardUIView.press`'s two timers instead of sharing them: the keyboard's touch code is under "must not change", and story 1.2's extra keys live in the same row view, so the copies stop at two.
- **Emoji.** Sends its own shortcut only, like the extra keys will: `KeyEvent(space, modifiers: [.control, .command])`, no `consume()`. `DeckButton.emojiIsWired` is the single switch for the fallback; the simulator check asserts whichever state it holds.
- **Fold turn-taking.** The test sends one line (`hinge 90`, `rotate left`, `displays`) over a loopback TCP connection (Network framework, so App Transport Security does not apply) and blocks for the one-line reply; `fold-helper.py` runs the matching `axe` command. No helper reachable is a failure, not a skip.
- **Test reset.** `SIDECAR_TEST_RESET` follows `SIDECAR_TEST_MAC_KEY`: simulator builds only. The restart test relaunches without it.
- **Emoji picker window.** Its owner name is unknown. The probe reports the owner of every window that comes on screen after ⌃⌘Space; `run.py` passes when one is the picker. Learn the name once by posting ⌃⌘Space on this Mac from a short script (needs Accessibility), close the picker with esc, and record the name in Implementation Notes. If it cannot be learnt, match owners containing "Emoji" or "Character" and write UNVERIFIED beside it.
- **Liveness in the checks.** Streaming is "Show controls" on screen, or `deck-more` on screen with no "Disconnect" button.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all tests pass, including the new keyboard and deck-layout tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project regenerated, no tracked file changed.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.2' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED.
- `python3 PhoneSimTests/fold-helper.py --udid <UDID> &` then the same `xcodebuild … test` with `-only-testing:SidecarPhoneSimTests/SimulatorCheckUITests/<each new or changed test>` -- expected: each passes; the full check stays for GitHub.
- `python3 DeviceCheck/run.py --device "Figure it Out"` -- expected: every step PASS, none skipped; needs the Mac app open, the iPhone Duo unlocked, unfolded and upright on the same Wi-Fi, and Accessibility for the terminal.

**Limits:**
- The whole build session ends at 22:05 local time on 2026-12-05. Finish the code, `swift test` and the two compile checks first; then the local simulator tests; then the device check. Report what did not fit instead of running past 21:35.
- Local simulator runs use `-only-testing` for the new or changed tests only, never the one-minute background test. An iPhone Duo simulator is already booted (`xcrun simctl list devices available`); leave it booted.
- The device check installs this build on the real iPhone Duo and moves the Mac's cursor. Run it once. A locked, folded or unreachable phone is reported, not retried.

**Manual checks (if no CLI):**
- Look at a simulator screenshot of layout A, the big trackpad and the More panel beside `mockups/sizes-layout-a.png`, `keyboard-hidden.png` and `layout-picker.png`.

## Auto Run Result

Status: awaiting-operator

**Summary.** Layout A of the laptop deck is built: a button row (Apps, Microphone, Keyboard, esc, tab, room for the desktops, Emoji, Displays, Zoom, Extra keys, More), a four-row keyboard with the arrows in its bottom row and no "Trackpad" key, and a small trackpad. The Keyboard button swaps the keys for the big trackpad with Click and Right-click and the choice survives a restart. More opens a panel with the three layout pictures (A marked, B and C off) and "Connection and screen". The floating … hides while the deck shows. Both checks use the new controls, the simulator check folds with AXe instead of private Apple interfaces, and the device check has new steps for layout A.

**Owed by a person.** The device check on the real iPhone Duo could not run: the phone was locked. See `operator_actions` in the frontmatter.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Keyboard.swift` — four rows, arrows in the bottom row, stacked ↑ and ↓.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` — new: layout A's sizes, buttons, labels and identifiers.
- `SidecarKit/Tests/SidecarKitTests/KeyboardTests.swift`, `DeckLayoutTests.swift` — tests for both.
- `Phone/DeckButtonRow.swift` — new: the button row and its touch rules.
- `Phone/MorePanel.swift`, `Phone/Assets.xcassets/layout-{a,b,c}.imageset` — new: the More panel and its pictures.
- `Phone/InputDeck.swift`, `Phone/KeyboardView.swift`, `Phone/TrackpadView.swift`, `Phone/PhoneApp.swift` — layout A, the hidden floating …, the panel, Reduce Motion, the test reset.
- `PhoneSimTests/SimulatorCheckUITests.swift`, `FoldHelper.swift`, `fold-helper.py`; `SimulatorHinge.swift` deleted — the simulator check on AXe with five new tests.
- `PhoneUITests/DeviceCheckUITests.swift`, `DeviceCheck/run.py`, `DeviceCheck/probe.swift` — the device check's layout A steps.
- `.github/workflows/tests.yml` — installs AXe, starts the fold helper, keeps the screenshots.
- `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md`, `test-design-qa.md` — the sentences this change made stale.

**Review.** One quick review, 13 findings: 8 patched (1 high, 2 medium, 5 low), 4 deferred (3 unverified until the device check or GitHub runs, 1 cosmetic), 1 rejected (key label sizes: DESIGN.md gives the sizes used and the cited sentence is about system text size). Patched counts by verdict: high 1, medium 2, low 5.

**Follow-up review recommended: true.** A high finding was patched after the only review: the device check's rule for what runs without the Accessibility permission (`DeviceCheck/run.py`, `test04_showLayoutA` and `test04a_typeOnLayoutA`). That patch and the keyboard's touch-margin patch have been read by no reviewer, and the device-check code has never run on a phone.

**Verification performed.**
- `cd SidecarKit && swift test` — 176 tests, 0 failures.
- `xcodegen generate` — no `Info.plist` or entitlements file changed. `Wire.swift` and `Host/` untouched.
- Phone app compile and device-test compile (`build-for-testing`, generic iOS) — succeeded.
- Simulator, on this Mac's iPhone Duo simulator with the fold helper, after the review fixes: 9 tests, 0 failures (deck on and off, four rows and arrows, esc/tab/Emoji/slide-off, Keyboard button with restart, More panel, keyboard and trackpad, folding with sizes, Disconnect, tap and drag).
- Screenshots of layout A, the big trackpad and the More panel were looked at beside the mockups; they match except the Emoji icon.
- Not run: the full simulator check on GitHub (nothing was pushed), the one-minute background test, the version-refusal test, the Mac app compile (no file under `Host/` changed), and the device check.

**Residual risks.**
- Everything the story assigns to the real phone is unverified: typing, ⌘ then tab, held esc, the big trackpad and Click, Emoji, and the sizes on the real screen.
- The iPhone Duo simulator keeps 34 pt free at the bottom, not 16, so the small trackpad there is 211.3 pt tall, not 229.5; the row and keyboard keep their sizes, as EXPERIENCE.md rules. The real phone's value is unknown.
- Key labels follow DESIGN.md's sizes, not the old percentage rule; say so if the old rule was meant.
- No check observes the vibration or switches on Reduce Motion.
- On GitHub, folding fully shut is the step to watch.

## Operator Confirmation

Confirmed 2026-12-05: the external actions this story owed were carried out.

- Unlock the iPhone Duo named "Figure it Out", open it out flat and hold or stand it upright with the fold running across the middle, unplug its cable, and keep it on the same Wi-Fi as the Mac with the Sidecar Mini app open on the Mac.
- Allow the terminal you will use under System Settings > Privacy & Security > Accessibility, so the check can catch the phone's keys and clicks.
- From a checkout that has this ticket's commit, run: xcodegen generate && python3 DeviceCheck/run.py --device "Figure it Out" and confirm every step, including A1 to A5, reads PASS.
- If step A4 reports that no emoji picker opened, ask for Emoji to ship off: set DeckButton.emojiIsWired to false in SidecarKit/Sources/SidecarKit/DeckLayout.swift.
- Push this work to GitHub and confirm the job "Phone app in the iPhone Duo simulator" passes; that is the simulator check the story names.

_Appended by the bmad-loop orchestrator (`bmad-loop confirm`, #335): a human confirmed these external actions out of band, and the story was advanced from `awaiting-operator` to `done`._
