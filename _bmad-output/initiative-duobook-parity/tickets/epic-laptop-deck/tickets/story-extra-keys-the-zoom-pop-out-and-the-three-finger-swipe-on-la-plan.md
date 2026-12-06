---
title: 'Extra keys, the Zoom pop-out and the three-finger swipe on layout A'
type: feature
ticket: '2'
created: '2026-12-05'
status: done
baseline_revision: '8eb92a73fa189153e5a264dc27e5cf1ec725bf03'
route: 'oneshot'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/tickets/story-extra-keys-the-zoom-pop-out-and-the-three-finger-swipe-on-la.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Traces:** E01-REQ-14, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-20, E01-REQ-21, E01-REQ-22, E01-REQ-23, E01-REQ-24, E01-REQ-25, E01-REQ-32, E01-REQ-33, E01-REQ-34, E01-REQ-35, E01-REQ-36, INV-1, INV-2, INV-3

**Problem:** On layout A the Extra keys and Zoom buttons are drawn "off", the More panel has no swipe switch, and the Mac app posts a volume key as a plain key event, which does not change the volume. An earlier attempt at this ticket was stopped mid-build; its work sits uncommitted in the working tree. It builds the feature, and it also adds two steps to the check that drives the user's Mac, which the ticket as it now stands leaves out.

**Approach:** Keep the working tree's feature code and simulator tests as they are: six extra keys in the desktops' slot that send their own shortcuts through the existing key message (INV-1: no new message, `Wire.swift` untouched; INV-2: version number stays 1), a Zoom pair that an outside touch closes without swallowing that touch, a saved swipe switch with the three-finger slide built and deliberately untested, and the Mac app turning key codes 72 and 73 into the event a real volume key makes, with public calls only (INV-3). Take out the two added Mac-check steps and the sentences that describe them. Check the result the only ways the ticket allows on this Mac: `swift test` and the compile checks. The simulator tests are compiled, not run; GitHub runs them.

</intent-contract>

## Implementation Notes

- **Why one session, no implementing subagent.** The feature's code is already in the working tree, about 1,200 lines from the earlier attempt. What is left to change is under 100 lines in four files, all of it removal or wording.
- **Kept from the earlier attempt, read line by line in this run, not rewritten:** `SidecarKit/Sources/SidecarKit/DeckLayout.swift` (`ExtraKey`, `ZoomButton`, the six places, the desktops' place on the trackpad, the Zoom pair's place), `Keyboard.swift` (key codes 72 and 73), `VolumeKey.swift`, their tests; `Host/InputInjector.swift`; `Phone/DeckButtonRow.swift`, `InputDeck.swift`, `PhoneApp.swift`, `MorePanel.swift`, `TrackpadView.swift`; four new simulator tests and the switch's asserts in `testTheMorePanel`.
- **Taken out:** the earlier attempt's edits to `DeviceCheck/run.py` and `PhoneUITests/DeviceCheckUITests.swift` (steps A7 and A8, which changed the Mac's volume and typed on it), back to the committed files; the sentences about A7, A8 and rebuilding the Mac app in `AGENTS.md` and `_bmad-output/test-artifacts/test-design/device-checklist.md`.
- **Changed:** one comment in `DeckLayout.swift` that named the local check; `AGENTS.md`'s "Tests cover" sentence now names the extra keys and the volume key numbers; the checklist's paragraph on what GitHub's simulator check covers names the extra keys, the Zoom pair and the swipe switch.
- **Volume, settled by reading and an earlier measurement.** `Host/InputInjector.swift` at 8eb92a7 posts every key as a plain keyboard event. The earlier attempt measured on this Mac on 2026-12-05, before the rule against it, that such an event with code 72 or 73 leaves the volume alone, and that a system-defined event, subtype 8, pressed then released, moves it one step. Not measured again. So the Mac app needed the change, no message was added, and the version number stays 1.
- **Held volume key.** The phone repeats a held volume key 25 times a second after 0.45 s, as EXPERIENCE.md says, and the Mac takes one step for each. One step measured about 6 of 100, so a held key reaches the top or the bottom about 1.1 s after the finger lands. Built as specified; UNVERIFIED on the Mac.
- **Not run, by the ticket's rule:** every simulator test. They compile. GitHub runs them when this work is pushed. Whether the earlier attempt ran them is not recorded.
- **Untested, as the ticket lists:** the real Mac's volume changing; a Mac app undoing, redoing, copying and pasting; the three-finger swipe; the vibration.

## Plan Change Log

- **2026-12-05, before implementation resumed.** Trigger: the ticket was rewritten in commit 8eb92a7 ("Test only the logic; no check uses the Mac") after the first version of this plan was written, and nobody changed it back. That first version told the builder to quit the user's Mac app, change the Mac's volume and run the simulator on this Mac. Amended: the whole plan, against the ticket as it stands; the route goes from full to oneshot because the code is already written. `baseline_revision` moves from f3ec8df to 8eb92a7, where the branch now sits; the only commit between them changes planning documents. Avoids: any check on the user's Mac, and two device-check steps the ticket no longer has. KEEP: the earlier attempt's phone, SidecarKit and Mac-app code and its four simulator tests, with their design choices (volume rides the key message; the Mac ignores the phone's key-up; extra keys send only their own shortcut and never use up a latch; a window-wide touch-down observer closes the Zoom pair; the capsule owns every touch on it).

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 7 findings — high 0, medium 0, low 6, false 0, maybe-false 1
- findings:
  - `[low]` `[patch]` `testTheMorePanel` and the fold test both saved a picture named "more-panel", so GitHub kept only one — confirmed at `PhoneSimTests/SimulatorCheckUITests.swift` (389 and 789) and `PhoneSimTests/fold-helper.py:69`, which names the file after that word alone. Fixed: line 389 is back to the committed `attachScreenshot("More panel")`; the fold test's picture shows the same panel.
  - `[low]` `[patch]` Comments gave the Mac's volume behaviour as measured without saying the Mac app's own code was never tried — confirmed in `SidecarKit/Sources/SidecarKit/VolumeKey.swift` and `Tests/SidecarKitTests/VolumeKeyTests.swift`. Fixed: both now say a script was measured once and the Mac app changing the volume is untested. The sentences in `Host/InputInjector.swift` and `Keyboard.swift` say what a plain key event does, which is what the script measured; left as they are.
  - `[low]` `[reject]` With the six keys and the Zoom pair both open, the pair lies over the right 7.5 pt of volume up's place and takes touches there — confirmed by the numbers (keys end at x 436.5, pair starts at 429). Not fixed: both sizes are the design's own (EXPERIENCE.md, `mockups/popouts.html`), the pair is drawn on top there so the finger sees it, the rest of the key works, and any fix changes a designed size. Listed under residual risks.
  - `[low]` `[reject]` No check turns the swipe switch on or reads it after a restart — true. Not fixed: the ticket's check for the switch is "shows, off"; the setting is saved the way `deckMode` is, whose restart is checked; the fix is new simulator steps that cannot be run here.
  - `[low]` `[reject]` No check covers the Zoom pair closing when the deck goes away — true. Not fixed: the ticket's check for E01-REQ-25 names Extra keys opening; `zoomPairOpen` is `InputDeck`'s own state and `InputDeck` exists only inside `if laptop` (`Phone/PhoneApp.swift:439`), so it ends with the deck; the fix is new fold steps that need AXe and cannot be run here.
  - `[low]` `[patch]` `InputDeck` asked for the deck's rectangles without saying the six keys show, so the desktops' place it held was the row even with the keys open — confirmed at `Phone/InputDeck.swift:47`. Nothing shows today because that space is empty, but the change that draws desktops would have read the wrong place. Fixed: `extraKeysOpen` is passed.
  - `[maybe-false]` `[reject]` The three-finger slide may not count when one finger lands and moves before the other two — cannot be told without a phone. The one-finger recogniser allows one touch and the scroll two, so three fingers landing together leave only the swipe. Settled by sliding three fingers on the real phone with one landing early. If true it is low (lift and slide again), so it is not carried forward; the ticket leaves the swipe untested on purpose.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the deck-layout and volume-key tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `git status --porcelain -- SidecarKit/Sources/SidecarKit/Wire.swift DeviceCheck PhoneUITests` -- expected: empty.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, signed. It compiles only; the result is never opened.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.

**Limits:**
- Nothing uses the user's Mac or a phone (ticket Decision 2026-12-05). Never run a simulator test, boot or drive a simulator, start AXe or `fold-helper.py`, run `DeviceCheck/run.py` or `osascript`, launch a built app, or touch the Mac's volume, clipboard, pointer or keys.
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run.

## Auto Run Result

Status: built

**Summary.** On layout A the Extra keys button now shows six keys in the desktops' place: Undo, Redo, Copy, Paste, volume down and volume up. Each sends only its own shortcut, leaves a latched ⌘ alone, and Undo, Redo and the volume keys repeat while held. The Zoom button opens a pair of buttons (drawn "off" until the zoom work is built) that closes on any touch outside it without swallowing that touch. The More panel has the switch "Three-finger swipe for Undo and Redo", off by default; with it on, three fingers sliding left or right on the trackpad send Undo or Redo. The Mac app turns the two volume key codes into the event a real volume key makes. No message was added and the version number is unchanged.

**How this run went.** An earlier attempt was stopped mid-build. Its unfinished code was put back in the working folder and is what this run finished. Its plan told the builder to quit the Mac app, change the Mac's volume and run the simulator on this Mac. The ticket had since been rewritten to forbid that and was not changed back, so this run followed the ticket: it removed the two Mac-check steps the earlier attempt had added and ran nothing on the Mac.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` — the six extra keys (order, names, shortcuts, which repeat), the zoom pair, and where each sits.
- `SidecarKit/Sources/SidecarKit/Keyboard.swift`, `VolumeKey.swift` (new) — the volume key codes and the numbers the Mac app posts for them.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift`, `KeyboardTests.swift`, `VolumeKeyTests.swift` (new) — tests for the above.
- `Host/InputInjector.swift` — a volume key from the phone is posted as a real volume key press and release.
- `Phone/DeckButtonRow.swift` — draws and tracks the six keys and the zoom pair; notices touches outside the pair.
- `Phone/InputDeck.swift`, `Phone/PhoneApp.swift` — what is open, what closes it, and what survives the deck going away.
- `Phone/MorePanel.swift` — the swipe switch.
- `Phone/TrackpadView.swift` — the three-finger slide and the "Undo" / "Redo" word.
- `PhoneSimTests/SimulatorCheckUITests.swift` — four new simulator tests and the switch's checks.
- `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md` — one sentence each on what the tests now cover.

**Review.** One quick review, 7 findings: 3 patched (all low), 0 deferred, 4 rejected. Patched counts by verdict: high 0, medium 0, low 3. Rejected:
- The zoom pair covers 7.5 pt of volume up when both are open: both sizes are the design's own, and a fix would change a designed size.
- No check turns the swipe switch on or reads it after a restart: the ticket's check is "shows, off"; new simulator steps cannot be run here.
- No check covers the pair closing when the deck goes away: it ends with the deck by construction; new fold steps cannot be run here.
- The three-finger slide may not count when one finger lands early: cannot be told without a phone, low if true, and the ticket leaves the swipe untested.

**Follow-up review recommended: false.** No high finding and no medium finding was patched.

**Verification performed.**
- `cd SidecarKit && swift test` — 184 tests, 0 failures, before and after the review fixes.
- `xcodegen generate` — no `Info.plist` or entitlements file changed.
- `Wire.swift`, `DeviceCheck/` and `PhoneUITests/` — identical to the committed files.
- Phone app compile — BUILD SUCCEEDED.
- Mac app compile, signed — BUILD SUCCEEDED. It was built in this folder's own build location and never opened; the Sidecar Mini that was running kept running untouched.
- Simulator tests compile (`build-for-testing`) — TEST BUILD SUCCEEDED.
- Not run: every simulator test. This is most of what the ticket's checks are; GitHub runs them when this work is pushed. Nothing ran on the Mac or a phone.

**Residual risks.**
- The new simulator tests have never run in this run. A test that fails on GitHub would show first there.
- The Mac changing its volume has never been tried with the Mac app's own code; only the numbers are tested.
- A held volume key repeats 25 times a second, as the design says, and the Mac takes a step for each, so holding it reaches full or zero volume in about a second.
- With the six keys and the zoom pair both open, the pair covers the right edge of volume up.
- The three-finger swipe, the vibration, and a Mac app's undo, redo, copy and paste are untested, as the ticket lists.
- The two Mac-check steps the earlier attempt wrote (Copy and Paste at the Mac, volume read back) are not in this change. A copy is at /private/tmp/claude-501/s/132363592590/scratchpad/ticket-1.2-removed-mac-check-steps.patch, a temporary folder.
