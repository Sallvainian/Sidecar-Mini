---
id: 1
type: story
title: "Switch between Built-in and External Display from the phone"
parent: epic-display-choice
covers: [E04-REQ-01, E04-REQ-02, E04-REQ-03, E04-REQ-04, E04-REQ-05, E04-REQ-06, E04-REQ-07, E04-REQ-08, E04-REQ-14, E04-REQ-15, E04-REQ-16, E04-REQ-17, E04-REQ-18]
okrs: []
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-display-choice/epic-display-choice.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg, Host/HostController.swift, Host/HostApp.swift, Host/Pipeline.swift, Host/ScreenCapture.swift, SidecarKit/Sources/SidecarKit/Wire.swift, Phone/PhoneApp.swift, Phone/InputDeck.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift]
after: ['1.1']
refined: true
hitl: false
risk: medium
---

# Switch between Built-in and External Display from the phone

## Description

The Displays button, drawn "off" by laptop-deck story 1, opens a sheet with live pictures where Built-in Display mirrors the Mac's main screen and External Display makes it an extra screen again, with All Displays "off" for now. The sheet and the Mac menu always show the same choice, and logic tests plus the GitHub simulator check prove it; what only the real Mac shows is left for the user to try.

## Requirements

- **E04-REQ-01 — Sheet opens:** WHEN the user taps the Displays button, the phone app shall open the Displays sheet.
- **E04-REQ-01 — Button on:** WHILE the Displays sheet is open, the phone app shall show the Displays button "on" in system blue.
- **E04-REQ-02 — Three choices:** The Displays sheet shall show All Displays, Built-in Display and External Display, in that order, each with its name under a picture.
- **E04-REQ-02 — All Displays off:** The Displays sheet shall show All Displays "off".
- **E04-REQ-02 — All Displays ignored:** WHEN the user taps the "off" All Displays choice, the phone app shall take no action.
- **E04-REQ-03 — Live pictures:** WHILE the sheet is open, the Mac app shall send fresh pictures of the main display and the phone's screen every two seconds or faster.
- **E04-REQ-03 — Pictures stop:** WHEN the Displays sheet closes, the Mac app shall stop sending pictures.
- **E04-REQ-04 — Current choice marked:** The Displays sheet shall outline in system blue the choice the Mac currently applies.
- **E04-REQ-04 — Unknown choice:** IF the Mac has not reported a choice, THEN the Displays sheet shall mark no choice.
- **E04-REQ-05 — Pick a choice:** WHEN the user taps Built-in Display or External Display, the Mac app shall apply that choice within two seconds.
- **E04-REQ-05 — Sheet stays open:** WHEN the user taps a choice, the phone app shall keep the Displays sheet open.
- **E04-REQ-06 — Close:** WHEN the user taps Done or swipes the sheet down, the phone app shall close the Displays sheet.
- **E04-REQ-06 — Close changes nothing:** WHEN the Displays sheet closes, the Mac app shall keep the current choice.
- **E04-REQ-07 — Built-in Display:** WHILE Built-in Display is chosen, the Mac app shall make the phone's screen a mirror of the Mac's main display.
- **E04-REQ-08 — External Display:** WHILE External Display is chosen, the Mac app shall use the phone's screen as a separate extended desktop.
- **E04-REQ-14 — Choice on connect:** WHEN the phone connects, the Mac app shall tell the phone the current choice.
- **E04-REQ-14 — Change from the Mac menu:** WHEN the user changes "Use As" in the Mac menu, the Displays sheet shall mark the matching choice within two seconds.
- **E04-REQ-14 — Change from System Settings:** WHEN mirroring of the phone's screen changes in System Settings, the Displays sheet shall mark the matching choice within two seconds.
- **E04-REQ-14 — Sheet to Mac menu:** WHEN the user picks a choice in the Displays sheet, the Mac menu's "Use As" shall show the matching item.
- **E04-REQ-15 — Choice kept:** The Mac app shall apply the last choice on each new connection and after a Mac app restart.
- **E04-REQ-16 — Choice fails on the Mac:** IF the Mac cannot apply a picked choice, THEN the Mac app shall keep the previous choice.
- **E04-REQ-16 — Choice fails on the phone:** IF the Mac cannot apply a picked choice, THEN the Displays sheet shall keep marking the previous choice.
- **E04-REQ-17 — VoiceOver names:** Each sheet choice shall carry a VoiceOver label with its name.
- **E04-REQ-17 — VoiceOver selected:** The marked choice shall report itself selected to VoiceOver.
- **E04-REQ-17 — Displays button selected:** WHILE the Displays sheet is open, the Displays button shall report itself selected to VoiceOver.
- **E04-REQ-17 — Test identifiers:** The sheet choices shall carry the test identifiers `displays-all`, `displays-builtin` and `displays-external`.
- **E04-REQ-18 — Simulator check, sheet:** The simulator check shall open the sheet with the Displays button and find all three choices.
- **E04-REQ-18 — Simulator check, Built-in:** The simulator check shall tap Built-in Display and confirm the stand-in Mac received that choice.
- **E04-REQ-18 — Simulator check, External:** The simulator check shall tap External Display and confirm the stand-in Mac received that choice.
- **E04-REQ-18 — Simulator check, mark:** The simulator check shall confirm the sheet marks the choice the stand-in Mac reports.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility), `INV-2` (version gate; no raise, per the epic's Decision), `INV-3` (private API)
- Must not change: the Arrange Displays window, the existing message codes, or how the phone's screen is sized.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E04-REQ-01, 02, 17, 18 | Simulator: tap the Displays button | Sheet opens; three choices with their identifiers and VoiceOver names; All Displays "off"; Displays button reports selected | Simulator check |
| E04-REQ-02 | Simulator: tap the "off" All Displays choice | Stand-in Mac receives no choice | Simulator check |
| E04-REQ-05, 18 | Simulator: tap Built-in Display, then External Display | Stand-in Mac records each choice; sheet stays open | Simulator check |
| E04-REQ-06 | Simulator: tap Done, then swipe the reopened sheet down | Sheet closes; stand-in Mac receives no new choice | Simulator check |
| E04-REQ-03 | Simulator: open the sheet, then tap Done | Stand-in Mac records a request to start sheet pictures, then one to stop them | Simulator check |
| E04-REQ-03 | Simulator: stand-in Mac sends a picture for each choice while the sheet is open | Each choice shows a picture | Simulator check |
| E04-REQ-14 | Simulator: phone connects to a stand-in Mac that reports Built-in Display | Built-in Display outlined when the sheet opens | Simulator check |
| E04-REQ-04, 14, 18 | Simulator: with the sheet open, stand-in Mac reports External Display | External Display outlined in blue and reported selected within 2 s | Simulator check |
| E04-REQ-04 | Simulator: stand-in Mac reports nothing | No choice outlined | Simulator check |
| E04-REQ-16 | Simulator: tap Built-in Display; stand-in Mac reports External Display is still applied | External Display stays outlined | Simulator check |
| INV-1, E04-REQ-03, 14 | Each new message (pick a choice, current choice, start and stop sheet pictures, sheet picture) | Encodes and decodes back unchanged; an older build skips the new codes | Unit test of Wire in SidecarKit |
| E04-REQ-05, 07, 08, 16 | Current choice, a pick, and whether the Mac could apply it | New current choice: the pick on success, the previous choice on failure | Unit test of the choice rule in SidecarKit |
| E04-REQ-14 | The phone's display found mirroring the main display, or not, after a change from outside the app | Choice reads Built-in Display, or External Display | Unit test of the choice rule in SidecarKit |
| E04-REQ-14 | Each choice | The matching Mac menu "Use As" item (Built-in → Mirror of Main Display, External → Extended Display), and back | Unit test of the choice rule in SidecarKit |
| E04-REQ-15 | A saved choice (Built-in, External, or none) on a new connection or app start | The choice to apply; none falls back to today's saved Mirror setting | Unit test of the choice rule in SidecarKit |
| E04-REQ-03 | Sheet open or closed, and the time since the last picture, on a fake clock | Pictures due at least every 2 s while open; none once closed | Unit test of the picture timing rule in SidecarKit |

**Untested: the user tries this himself** (only the real Mac shows these):

- E04-REQ-05, 07, 08: the Mac really switches the phone's screen to a mirror of the main display, and back to an extra screen, within 2 s.
- E04-REQ-03: the sheet pictures really show the Mac's main display and the phone's screen, and keep up while the sheet is open.
- E04-REQ-14: the Mac menu's "Use As" follows a pick in the sheet, and a change in the Mac menu or in System Settings moves the sheet's outline within 2 s.
- E04-REQ-15: the choice is applied again after a reconnect and after the Mac app restarts.
- The sheet and Displays button in laptop pose on the real iPhone Duo hinge.

Verify: `swift test` passes the Wire, choice-rule and picture-timing tests in SidecarKit, both compile checks pass, and the GitHub simulator check opens the sheet with the Displays button, picks Built-in Display then External Display with the stand-in Mac recording each, and moves the outline when the stand-in Mac reports a choice.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-display-choice/epic-display-choice.md
- input — _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg (DuoBook's Displays sheet)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#every-deck-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#button-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md

## Notes

- Decision (2026-12-05): Story approved as written (user).

- Assumption: UNVERIFIED how often the sheet's pictures should refresh; this story uses every two seconds or faster to keep E04-REQ-05's limit.
- Decision (2026-12-05): Risk medium (user agreed): a wrong build changes the Mac's screen setup, which the Mac menu can undo.
- Decision (2026-12-05): No step needs a person; hitl = false (initiative Decision of 2026-12-05, "No story needs a person").
- Decision (2026-12-05): No test uses the user's Mac, per the initiative's Decision of 2026-12-05 ("no test uses the user's Mac"; it replaces the device check, local simulator check, Mac UI test and scripted Mac checks named in earlier Decisions): every check row that drove the real Mac app, read its log or display state, or connected the simulator to it is deleted. What remains is SidecarKit `swift test`, the compile checks and the GitHub simulator check against the stand-in Mac. The choice decisions (what a pick, a failure, an outside mirroring change or a saved setting makes the current choice, which Mac menu item matches a choice, when sheet pictures are due) move into SidecarKit so they can be unit tested; behaviour only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false and refined stays true (user).
