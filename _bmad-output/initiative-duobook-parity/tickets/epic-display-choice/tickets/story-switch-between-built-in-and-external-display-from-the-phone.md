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

The Displays button, drawn "off" by laptop-deck story 1, opens a sheet with live pictures where Built-in Display mirrors the Mac's main screen and External Display makes it an extra screen again, with All Displays "off" for now. The sheet and the Mac menu always show the same choice, and the local simulator check proves it with the iPhone Duo simulator and the real Mac app on this Mac.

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
| E04-REQ-01, 02, 17, 18 | Simulator: tap the Displays button | Sheet opens; three choices with their identifiers; All Displays "off"; Displays button reports selected | Simulator check |
| E04-REQ-05, 18 | Simulator: tap Built-in Display, then External Display | Stand-in Mac records each choice; sheet stays open | Simulator check |
| E04-REQ-06 | Simulator: tap Done, then swipe the reopened sheet down | Sheet closes; stand-in Mac receives no new choice | Simulator check |
| E04-REQ-14 | Simulator: phone connects to a stand-in Mac that reports Built-in Display | Built-in Display outlined when the sheet opens | Simulator check |
| E04-REQ-04, 14, 18 | Simulator: stand-in Mac reports External Display | External Display outlined in blue | Simulator check |
| E04-REQ-04 | Simulator: stand-in Mac reports nothing | No choice outlined | Simulator check |
| E04-REQ-03 | Local simulator check, the simulator folded into the laptop pose with AXe: open the sheet for 10 s, then tap Done | The Mac app's log shows a picture of the main display and of the phone's screen sent at least every 2 s while the sheet is open, and none from 3 s after Done | Local simulator check (a script reads the Mac log) |
| E04-REQ-05, 07 | Local simulator check: the recording window draws a coloured marker on the main display; the simulator test taps Built-in Display | Within 2 s of the tap, a script on the Mac finds the phone's display mirroring the main display (macOS's display mirroring query), and the simulator's screenshot shows the marker at the matching place | Local simulator check with a scripted Mac check |
| E04-REQ-05, 08 | Local simulator check: the simulator test taps External Display | Within 2 s, the phone's display is a separate screen again, the recording window lands on it, and the simulator's screenshot shows the recording window's colour | Local simulator check with a scripted Mac check |
| E04-REQ-14 | Local simulator check: a Mac UI test picks Use As › Mirror of Main Display in the Mac menu while the sheet is open | The simulator test finds Built-in Display reported selected within 2 s | Local simulator check with a Mac UI test |
| E04-REQ-14 | Local simulator check: the simulator test picks External Display | The Mac UI test reads Use As › Extended Display as the checked item | Local simulator check with a Mac UI test |
| E04-REQ-14 | Stand-in for System Settings: with the sheet open, a script on the Mac sets the phone's display to mirror the main display through macOS's display-configuration call, the setting System Settings changes, outside the Mac app | The simulator test finds Built-in Display reported selected within 2 s | Scripted Mac check inside the local simulator check; clicking in System Settings itself is not tested |
| E04-REQ-15 | Local simulator check: pick Built-in Display; a script ends the Mac app and opens it again; the simulator test reconnects | The script finds the phone's display mirroring the main display, and the simulator test finds Built-in Display reported selected | Local simulator check with a scripted Mac check |
| E04-REQ-16 | Choice cannot be applied | Previous choice stays applied and outlined | Unit test of the choice rule in SidecarKit |

Verify: The local simulator check on this Mac, with the iPhone Duo simulator folded into the laptop pose by AXe and connected to the real Mac app, taps Displays, picks Built-in Display, then External Display: a script on the Mac measures each change of mirroring within two seconds, the simulator's screenshot shows the main display's marker then the recording window, and a Mac UI test reads "Use As" following; then the Mac UI test picks Mirror of Main Display in the Mac menu and the simulator test finds Built-in Display selected within two seconds.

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
- Decision (2026-12-05): No step needs a person, per the initiative's Decision of 2026-12-05 ("No story needs a person"): hitl = false, and every check is a SidecarKit test, the GitHub simulator check, the device check on the real Mac and iPhone Duo (DeviceCheck/run.py with PhoneUITests and the recording window DeviceCheck/probe.swift), a Mac UI test or a scripted Mac check (user; the real-iPhone part is replaced by the next Decision). Screen capture and mirroring cannot run in the simulator against a stand-in Mac, so they are proven on the real Mac app (see the next Decision). Stand-ins, said plainly: the simulator folded by AXe instead of a bent phone; a script changes mirroring the way System Settings does instead of clicking System Settings; the simulator's screenshot showing a marker drawn on the Mac stands in for "the phone shows the main screen".
- Assumption: The Mac menu is clicked by a Mac UI test (XCUITest on macOS) that drives the already running, signed Mac app by its bundle identifier, never rebuilding it unsigned; its one-time setup, letting UI tests run without a password prompt (`sudo automationmodetool enable-automationmode-without-authentication`), is done by the build agent. UNVERIFIED that this needs no person on this Mac; if it does, the build reports the menu rows as not run.
- Decision (2026-12-05): No check uses the real iPhone, per the initiative's Decision of 2026-12-05 ("no check uses the real iPhone"): every check that used the real iPhone through DeviceCheck/run.py now runs as the local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac over Wi-Fi, driven by the simulator test runner and AXe, while scripts on the Mac read the Mac app's log, the recording window (DeviceCheck/probe.swift) and the Mac's display state as before. It runs on this Mac, not on GitHub, because it needs the real Mac app and its Screen Recording permission. No check here needs the USB cable, and none ever added the "ignore the cable" setting. Phone screenshots come from the simulator. The laptop pose comes from folding the simulator with AXe (`axe hinge set`), so the real hinge sensor is not tested here. Hitl stays false (user).
- Assumption: UNVERIFIED that the simulator app can pair with and connect to the real Mac app (initiative Decision); if no earlier story has proven it, this story proves it first, before its other local simulator checks.
