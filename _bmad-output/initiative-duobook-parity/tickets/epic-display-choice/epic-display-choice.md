---
type: epic
title: "The phone picks All Displays, Built-in Display or External Display"
parent: "initiative-duobook-parity"
covers: ["CAP-4"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg
companions: []
after: ["epic-laptop-deck"]
refined: true
risk: high
status: done
---

# The phone picks All Displays, Built-in Display or External Display

## Description

The Displays button opens a sheet with previews of the three choices; Built-in mirrors the main screen (the Mac menu's existing Mirror choice), External is today's extra screen, and All Displays shows every screen.

## Outcome

The user chooses from the phone what the phone shows.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

The sheet's look follows DuoBook's Displays sheet in local/inputs/IMG_0192.jpg: a Done button and three pictures with their names, the current one outlined in blue.

- **E04-REQ-01 — Sheet opens:** WHEN the user taps the Displays button, the phone app shall open the Displays sheet.
- **E04-REQ-02 — Three choices:** The Displays sheet shall show All Displays, Built-in Display and External Display, each with a picture of what it shows.
- **E04-REQ-03 — Pictures current:** WHILE the Displays sheet is open, the Mac app shall keep each choice's picture current.
- **E04-REQ-04 — Current choice marked:** The Displays sheet shall mark the choice the Mac currently applies.
- **E04-REQ-05 — Pick a choice:** WHEN the user taps a choice in the sheet, the Mac app shall apply that choice within two seconds.
- **E04-REQ-06 — Close:** WHEN the user taps Done or swipes the sheet down, the phone app shall close the sheet without changing the choice.
- **E04-REQ-07 — Built-in Display:** WHILE Built-in Display is chosen, the Mac app shall make the phone's screen a mirror of the Mac's main display.
- **E04-REQ-08 — External Display:** WHILE External Display is chosen, the Mac app shall use the phone's screen as a separate extended desktop.
- **E04-REQ-09 — All Displays:** WHILE All Displays is chosen, the phone app shall show every Mac screen at once, placed as the Mac arranges them.
- **E04-REQ-10 — Taps in All Displays:** WHEN a finger touches the picture in All Displays, the Mac app shall act at the matching point of the screen under the finger.
- **E04-REQ-11 — Trackpad in All Displays:** WHILE All Displays is chosen, the trackpad shall move the Mac pointer across every Mac screen.
- **E04-REQ-12 — Screens change:** WHEN a Mac screen is added or removed in All Displays, the phone app shall show the new set within two seconds.
- **E04-REQ-13 — Mac menu choices:** The Mac menu shall offer All Displays beside its Extended Display and Mirror of Main Display choices.
- **E04-REQ-14 — Change from the Mac:** WHEN the choice changes in the Mac menu or System Settings, the Displays sheet shall mark the new choice within two seconds.
- **E04-REQ-15 — Choice kept:** The Mac app shall keep the last choice through reconnects and Mac app restarts.
- **E04-REQ-16 — Choice fails:** IF the Mac app cannot apply a picked choice, THEN the Mac app shall keep the previous choice.
- **E04-REQ-17 — Accessibility:** Each sheet choice shall carry a VoiceOver label with its name and a test identifier for the simulator check.
- **E04-REQ-18 — Simulator check:** The GitHub simulator check shall cover opening the sheet, picking each choice and the marked choice.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Built-in and External Display from the sheet: the Displays button opens the sheet with live pictures, a tap switches between mirror and extended, the sheet and Mac menu agree both ways, the choice is kept; All Displays shows "off" | E04-REQ-01, E04-REQ-02, E04-REQ-03, E04-REQ-04, E04-REQ-05, E04-REQ-06, E04-REQ-07, E04-REQ-08, E04-REQ-14, E04-REQ-15, E04-REQ-16, E04-REQ-17, E04-REQ-18 | INV-1, INV-2, INV-3 | — |
| **S2** | All Displays: every Mac screen in one picture, taps landing on the screen under the finger, the trackpad across screens, screens added or removed, and All Displays in the Mac menu | E04-REQ-02, E04-REQ-03, E04-REQ-04, E04-REQ-05, E04-REQ-09, E04-REQ-10, E04-REQ-11, E04-REQ-12, E04-REQ-13, E04-REQ-14, E04-REQ-15, E04-REQ-16, E04-REQ-17, E04-REQ-18 | INV-1, INV-2, INV-3 | — |

## Done when

- Each choice in the sheet changes what the phone shows within two seconds.
- In All Displays, a tap lands on the screen it was made on.
- The sheet and the Mac menu always agree on the current choice.
- The GitHub simulator check covers the Displays sheet and passes.

## Boundaries

- Touch point: the Displays button comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Touch point: the sheet is also opened by the "…" menu's Display item; owner: epic-more-menu.
- Touch point: zoom and the desktop strip follow what All Displays changes (tap positions, which screen the phone shows); owners: epic-picture-zoom, epic-desktop-strip.
- Non-goal: arranging displays, which the existing Arrange Displays window does.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-4) and Notes
- input — _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg (DuoBook's Displays sheet on the iPhone Duo; kept local)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md (system blue for the current choice)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, sections Every deck button, Button states and Accessibility Floor (the Displays button, its "on" state while the sheet is open, its label and `deck-displays` identifier)
- code — Host/HostController.swift (`setMirroring`, `refreshMirroring`, the saved "mirror" choice) and Host/HostApp.swift (the "Use As" menu, today an on/off Mirror switch); Host/InputInjector.swift (trackpad moves already cross every screen; taps map only into the phone's own screen)

## Notes

- Decision (2026-12-05): No epic PRD, UX run or architecture design: CAP-4, DuoBook's sheet photo and the existing Mirror code settle the behaviour at personal-project stakes.
- Decision (2026-12-05): Two stories in build order: S1 Built-in and External Display from the sheet; S2 All Displays (user approved).
- Decision (2026-12-05): epic-desktop-strip and this epic may be built in either order; whichever lands second adapts the shared message handling (user).
- Decision (2026-12-05): This epic and epic-mac-window may both change the Mac menu's "Use As" choice, with no wait either way (user).
- Decision (2026-12-05): Built-in Display is the Mac's Mirror choice, as CAP-4 says (user confirmed).
- Decision (2026-12-05): All Displays includes the phone's own extra screen, laid out as the Mac arranges its screens, as DuoBook's photo shows (user confirmed).
- Decision (2026-12-05): Picking a choice leaves the sheet open until Done or a swipe down (user confirmed).
- Decision (2026-12-05): The Mac menu keeps its Extended Display and Mirror of Main Display names and adds All Displays (user confirmed).
- Decision (2026-12-05): On a Mac with no built-in screen, Built-in Display mirrors the main display and keeps its name (user confirmed).
- Decision (2026-12-05): Folded or flat, the sheet has no button until epic-more-menu adds its Display item; the Mac menu still works (user confirmed).
- Decision (2026-12-05): No `Wire.protocolVersion` raise (INV-2), as epic-desktop-strip decided: both apps skip unknown message codes, so a mismatched pair connects with the sheet unmarked (user confirmed).
- Assumption: UNVERIFIED how often the sheet's pictures refresh; story 1 picks a rate that keeps E04-REQ-05's two seconds.
- Decision (2026-12-05): No story needs a person, per the initiative's Decision of 2026-12-05 ("No story needs a person"): both stories are hitl = false, and each step a person did on the real Mac and iPhone Duo is now done by the device check (DeviceCheck/run.py with PhoneUITests), a Mac UI test that clicks the Mac menu, or a script on the Mac. Stand-ins, said plainly: a second virtual display for plugging in a monitor, a script changing mirroring for System Settings, a click arriving on the right screen for a menu opening there, and Laptop layout switched On for bending the phone. Story 2's monitor check no longer waits for a monitor (user; its checks are replaced by the Decisions below).
- Decision (2026-12-05): No check uses the real iPhone, per the initiative's Decision of 2026-12-05 ("no check uses the real iPhone"; it replaces the cable Decision): both stories' real-iPhone checks now run on the iPhone Duo simulator on this Mac, connected to the real Mac app and driven by the simulator test runner and AXe; the Mac-side scripts and the Mac UI test stay, and the checks run on this Mac, not on GitHub. No check here needed the USB cable or the "ignore the cable" setting. The laptop pose comes from folding the simulator with AXe; the real hinge sensor is not tested here. Hitl stays false (user; replaced by the next Decision).
- Decision (2026-12-05): No test uses the user's Mac, per the initiative's Decision of 2026-12-05 ("no test uses the user's Mac"): both stories keep only SidecarKit `swift test`, the compile checks and the GitHub simulator check against the stand-in Mac. The choice decisions, the All Displays layout maths and the picture timing move into SidecarKit to be unit tested; real mirroring, the real all-screens picture, taps and the trackpad on real screens, a monitor, the Mac menu, System Settings and restarts are listed in each story as untested, for the user to try. Done when's real-Mac checks are therefore the user's own tries. hitl stays false (user).
- Closure check (2026-12-06): done, with no fix required first. Checked on pull request 5 (`feat/display-choice`, `d8805dd`, the same files as the loop's branch at `a1a9fba`). Two separate reads of the code, one of the sheet with Built-in and External Display and one of All Displays, each followed every requirement from the tap to the Mac and back: all 18 requirements have code behind them and the three invariants hold (`Wire.swift` only gained lines, the new message codes 14 to 18; `Wire.protocolVersion` is still 1; `Host/CGVirtualDisplay.h` is unchanged). Two requirements are less than fully shown. E04-REQ-12: the Mac looks for added and removed screens every second and redraws, but an error from macOS while it starts or resizes a screen's capture ends All Displays for the session and the phone goes back to External Display (DW-18); whether macOS gives that error when a monitor is plugged in is UNVERIFIED. E04-REQ-18: the three Displays tests are written, check real things and are run by the GitHub workflow, and have not passed yet (next Decision). On `d8805dd` the short job of GitHub run 47748947838 passed: 380 logic tests with 0 failures, and the Mac app, the viewer and the phone app compile. The Claude review, run 47748947686, found "no blocking issues" and made two minor remarks (DW-24 and a comment in `Phone/PhoneApp.swift` that leaves out All Displays). The sheet's look was compared with the photo on one screenshot, taken by simulator run 47739457060 at story 1's commit `a6955e0`: the title, a blue Done, three pictures in the photo's order with their names under them, and a blue outline on the current one. The sheet as story 2 left it, with All Displays drawn like the other two, has not been seen in a picture. `Done when` lines 1 to 3 hold in the code and the logic tests; on the real Mac and phone they are untested and are the user's own tries, by the Decision of 2026-12-05 above (device-checklist steps 39 to 51).
- Decision (2026-12-06): The simulator check does not hold up closing this epic, by the owner's decision of 2026-12-06 recorded in epic-mac-sound's Notes ("No, we're not waiting 50 minutes ever." and "If it's unrelated to the app, we move forward."). What the check showed when the epic closed: it has not passed on any commit of pull request 5, so `Done when` line 4's "and passes" and E04-REQ-18 are not shown. Its one finished run, 47739457060 on `a6955e0`, passed 37 tests, skipped 4 and failed the 2 new Displays tests, both at the same check near their start (read in the run's log): All Displays' name, drawn faint by story 1, read 58, darker than the test allowed. Neither test got as far as tapping a choice or closing the sheet, so no test has yet shown a pick, the outline following the Mac, Done or the swipe. Story 2 draws All Displays like the other two and that check is gone from the tests. The run on `d8805dd` (the simulator job of run 47748947838) was still going when the epic closed. Its result is read when it lands: a failure that is or may be the app's is fixed in the next pull request.
- Not blocking, left as follow-ups (2026-12-06): UNVERIFIED and first to try by hand: a swipe down that starts on one of the three pictures may ask the Mac for that choice instead of closing the sheet, which would break E04-REQ-06 (in `Phone/DisplaysSheet.swift` the swipe belongs to the sheet and each picture is a button; the simulator test swipes only from the title); a test swipe that starts on a picture belongs in the next pull request. The deferred-work ledger lists DW-17 to DW-24 as open: of these, DW-17 (if macOS by itself stops the copy during Built-in Display, as it might on a fold or turn, External Display is saved as the choice) bears on E04-REQ-15 and DW-18 on E04-REQ-12. With the sheet left open while the phone app goes to the background, the Mac goes on taking the sheet's pictures every second. If All Displays stops by itself and a new pick of it fails, External Display is saved, so the next connection does not come back as All Displays. While Built-in Display is chosen, External Display's picture in the sheet is the same main-screen picture. With an older Mac app the All Displays picture can be tapped and does nothing. If System Settings is set so that the Mac's own screen copies the phone's display, the sheet and the menu may show External Display (UNVERIFIED). The simulator test for taps and the trackpad in All Displays shows only the phone's half and would pass with no All Displays code on the Mac. `EXPERIENCE.md` of epic-laptop-deck still lists Displays as "off" (lines 120 and 211). First things to try on the real devices: that Built-in Display and External Display really switch the phone's screen (step 40), that All Displays shows every screen in its place (step 45), that a tap lands on the screen it was made on (step 46), and a monitor plugged in and out during All Displays (step 48).
