---
id: 2
type: story
title: "All Displays shows every Mac screen on the phone"
parent: epic-display-choice
covers: [E04-REQ-02, E04-REQ-03, E04-REQ-04, E04-REQ-05, E04-REQ-09, E04-REQ-10, E04-REQ-11, E04-REQ-12, E04-REQ-13, E04-REQ-14, E04-REQ-15, E04-REQ-16, E04-REQ-17, E04-REQ-18]
okrs: []
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-display-choice/epic-display-choice.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg, Host/HostController.swift, Host/HostApp.swift, Host/Pipeline.swift, Host/ScreenCapture.swift, SidecarKit/Sources/SidecarKit/Wire.swift, Phone/PhoneApp.swift, Phone/InputDeck.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift, Host/InputInjector.swift, SidecarKit/Sources/SidecarKit/PointerMath.swift]
after: [1]
refined: true
hitl: false
risk: high
---

# All Displays shows every Mac screen on the phone

## Description

Picking All Displays shows every Mac screen in one picture, laid out as the Mac arranges them; a tap acts on the screen under the finger and the trackpad moves the pointer across all of them. The Mac menu gains All Displays. The local simulator check proves it with the iPhone Duo simulator and the real Mac app on this Mac.

## Requirements

- **E04-REQ-02 — All Displays on:** The Displays sheet shall make All Displays selectable.
- **E04-REQ-03 — All Displays picture:** WHILE the Displays sheet is open, the Mac app shall send a fresh picture of all screens together every two seconds or faster.
- **E04-REQ-05 — Pick All Displays:** WHEN the user taps All Displays, the Mac app shall apply it within two seconds.
- **E04-REQ-04 — All Displays marked:** WHILE the Mac applies All Displays, the Displays sheet shall outline All Displays in system blue.
- **E04-REQ-09 — Every screen:** WHILE All Displays is chosen, the phone app shall show every Mac screen, the phone's own extra screen included.
- **E04-REQ-09 — Arrangement:** WHILE All Displays is chosen, the phone app shall place the screens as the Mac arranges them.
- **E04-REQ-09 — Nothing cropped:** WHILE All Displays is chosen, the phone app shall fit every screen whole inside the picture area.
- **E04-REQ-09 — Extra screen kept:** WHILE All Displays is chosen, the Mac app shall keep the phone's screen a separate extended desktop.
- **E04-REQ-10 — Taps:** WHEN a finger touches the picture in All Displays, the Mac app shall act at the matching point of the screen under the finger.
- **E04-REQ-10 — Taps between screens:** IF a finger touches a part of the picture outside every screen, THEN the Mac app shall ignore that touch.
- **E04-REQ-11 — Trackpad:** WHILE All Displays is chosen, the trackpad shall move the Mac pointer across every Mac screen.
- **E04-REQ-12 — Screens change:** WHEN a Mac screen is added or removed in All Displays, the phone app shall show the new set within two seconds.
- **E04-REQ-13 — Mac menu item:** The Mac menu's "Use As" shall offer All Displays beside Extended Display and Mirror of Main Display.
- **E04-REQ-14 — Mac menu to sheet:** WHEN the user picks All Displays in the Mac menu, the Displays sheet shall mark All Displays within two seconds.
- **E04-REQ-14 — Sheet to Mac menu:** WHEN the user picks All Displays in the Displays sheet, the Mac menu's "Use As" shall show All Displays.
- **E04-REQ-15 — All Displays kept:** The Mac app shall restore All Displays on a new connection and after a restart when it was the last choice.
- **E04-REQ-15 — Saved choice carried over:** WHEN the Mac app first starts with this change, the Mac app shall keep the user's saved Extended or Mirror choice.
- **E04-REQ-16 — All Displays fails:** IF the Mac cannot show All Displays, THEN the Mac app shall keep the previous choice.
- **E04-REQ-17 — All Displays label:** The All Displays choice shall carry the VoiceOver label "All Displays".
- **E04-REQ-17 — All Displays selected:** WHILE All Displays is marked, the All Displays choice shall report itself selected to VoiceOver.
- **E04-REQ-17 — All Displays identifier:** The All Displays choice shall carry the test identifier `displays-all`.
- **E04-REQ-18 — Simulator check, pick:** The simulator check shall tap All Displays and confirm the stand-in Mac received that choice.
- **E04-REQ-18 — Simulator check, mark:** The simulator check shall confirm the sheet marks All Displays when the stand-in Mac reports it.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility), `INV-2` (version gate; no raise, per the epic's Decision), `INV-3` (private API)
- Must not change: story 1's Built-in and External behaviour, the Arrange Displays window, or how the trackpad moves the pointer today.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E04-REQ-02, 17, 18 | Simulator: open the sheet, tap All Displays | Stand-in Mac records the All Displays choice | Simulator check |
| E04-REQ-04, 17, 18 | Simulator: stand-in Mac reports All Displays | All Displays outlined and reported selected | Simulator check |
| E04-REQ-10 | Screen layout and a touch point, including a point between screens | The matching screen and point, or no point | Unit test of the tap maths in SidecarKit |
| E04-REQ-05, 09 | Local simulator check: the recording window paints each Mac screen, the phone's own extra screen included, a different solid colour; the simulator test taps All Displays | Within 2 s, the simulator's screenshot holds one rectangle per Mac screen, placed and sized relative to each other as the Mac's screen frames to within 3%, each with its screen's width-to-height ratio to within 2% (so none is cropped) and wholly inside the picture area; a script on the Mac finds the phone's display still a separate screen | Local simulator check with screenshot analysis and a scripted Mac check |
| E04-REQ-03 | Local simulator check: the sheet stays open 10 s with All Displays available | The Mac app's log shows an all-screens picture sent at least every 2 s | Local simulator check (a script reads the Mac log) |
| E04-REQ-10 | Local simulator check: a script works out from the Mac's screen frames a point inside each screen's rectangle and a point 2% inside each edge where two screens meet, and the simulator test (or AXe) taps each, plus one tap in the gap outside every screen | For every aimed tap, the recording window on the intended screen records a click within 0.04 of the intended point (as a fraction of that screen); no window records the gap tap | Local simulator check; stand-in: the click arriving at the right screen and point stands in for "a menu opens there", which is not checked |
| E04-REQ-11 | Local simulator check: the simulator test makes a long swipe on the trackpad toward the other screen | The recording window reads the Mac pointer's position before and after (no permission needed): it starts on one screen and ends on another | Local simulator check |
| E04-REQ-12 | Stand-in for plugging in a monitor: a helper on the Mac adds a second extra virtual display (declared only as Host/CGVirtualDisplay.h declares it), waits, then removes it | The simulator's screenshot gains one rectangle, then loses it, each within 2 s | Scripted Mac check inside the local simulator check; a real monitor and its cable are not tested |
| E04-REQ-13, 14 | Local simulator check: a Mac UI test picks Use As › All Displays in the Mac menu while the sheet is open | The simulator test finds All Displays reported selected within 2 s | Local simulator check with a Mac UI test |
| E04-REQ-14 | Local simulator check: the simulator test picks All Displays in the sheet | The Mac UI test reads Use As › All Displays as the checked item | Local simulator check with a Mac UI test |
| E04-REQ-15 | Local simulator check: pick All Displays; a script ends the Mac app and opens it again; the simulator test reconnects | The simulator's screenshot shows every screen's rectangle again, and the simulator test finds All Displays reported selected | Local simulator check with a scripted Mac check |
| E04-REQ-15 | Only the old saved Mirror setting (or the old Extended setting), and no new choice | The choice rule reads Mirror (or Extended) | Unit test of the choice rule in SidecarKit |
| E04-REQ-15 | Local simulator check: a script ends the Mac app, writes the old saved Mirror setting with `defaults`, removes the new choice and opens the Mac app; the simulator test connects | A script on the Mac finds the phone's display mirroring the main display | Local simulator check with a scripted Mac check |
| E04-REQ-16 | All Displays cannot start | Previous choice stays applied and marked | Unit test of the choice rule in SidecarKit |

Verify: The local simulator check on this Mac, with the iPhone Duo simulator connected to the real Mac app, picks All Displays: the simulator's screenshot shows one rectangle per Mac screen, the phone's own included, placed as the Mac arranges them and none cut off; taps aimed at each screen and just inside each shared edge land on that screen's recording window at the aimed point; then a Mac UI test picks All Displays in the Mac menu and the simulator test finds it selected within two seconds.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-display-choice/epic-display-choice.md
- input — _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg (DuoBook's Displays sheet)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#every-deck-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#button-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md

## Notes

- Decision (2026-12-05): Story approved as written (user).
- Decision (2026-12-05): A tap on the empty gap between screens does nothing (user).
- Decision (2026-12-05): E04-REQ-12 no longer waits for a monitor: a script adds and removes a second virtual display as a stand-in, per the initiative's Decision of 2026-12-05 ("No story needs a person"); a real monitor and cable stay untested (user).

- Decision (2026-12-05): Risk high (user agreed): the picture joins several screens, and a wrong tap lands on the wrong screen.
- Decision (2026-12-05): Extra check beyond the criteria: the local simulator check taps 2% inside each edge where two screens meet, and each tap must land on its own screen's recording window (row E04-REQ-10).
- Decision (2026-12-05): No step needs a person, per the initiative's Decision of 2026-12-05 ("No story needs a person"): hitl = false, and every check is a SidecarKit test, the GitHub simulator check, the device check on the real Mac and iPhone Duo (DeviceCheck/run.py with PhoneUITests and the recording window DeviceCheck/probe.swift), a Mac UI test or a scripted Mac check (user; the real-iPhone part is replaced by the next Decision). Screen capture cannot run in the simulator against a stand-in Mac, so the picture, taps, trackpad and Mac menu are proven on the real Mac app (see the next Decision). Stand-ins, said plainly: a click arriving on the right screen at the right point stands in for a menu opening there; a second virtual display stands in for a monitor.
- Assumption: The Mac menu is clicked by a Mac UI test (XCUITest on macOS) that drives the already running, signed Mac app by its bundle identifier, never rebuilding it unsigned; its one-time setup, letting UI tests run without a password prompt (`sudo automationmodetool enable-automationmode-without-authentication`), is done by the build agent. UNVERIFIED that this needs no person on this Mac; if it does, the build reports the menu rows as not run.
- Decision (2026-12-05): No check uses the real iPhone, per the initiative's Decision of 2026-12-05 ("no check uses the real iPhone"): every check that used the real iPhone through DeviceCheck/run.py now runs as the local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac over Wi-Fi, driven by the simulator test runner and AXe, while scripts on the Mac read the Mac app's log, the recording window (DeviceCheck/probe.swift) and the Mac's display state as before. It runs on this Mac, not on GitHub, because it needs the real Mac app and its Screen Recording permission. No check here needs the USB cable, and none ever added the "ignore the cable" setting. Phone screenshots come from the simulator. The laptop pose comes from folding the simulator with AXe (`axe hinge set`), so the real hinge sensor is not tested here. Hitl stays false (user).
