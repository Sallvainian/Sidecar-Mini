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
hitl: true
risk: high
---

# All Displays shows every Mac screen on the phone

## Description

Picking All Displays shows every Mac screen in one picture, laid out as the Mac arranges them; a tap acts on the screen under the finger and the trackpad moves the pointer across all of them. The Mac menu gains All Displays. The user checks it on the real Mac and iPhone Duo.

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
| E04-REQ-09, 03 | Real Mac: pick All Displays | The Mac's screen and the phone's own screen appear side by side as in Arrange Displays, none cut off, within two seconds | Person, real Mac and iPhone Duo |
| E04-REQ-10, 11 | Real Mac: tap a menu on each screen in the picture; slide on the trackpad from one screen to the other | Each menu opens on its own screen; the pointer crosses screens | Person |
| E04-REQ-12 | Real Mac: plug in or unplug a monitor while All Displays shows (needs a monitor) | The picture shows the new set within two seconds | Person |
| E04-REQ-13, 14 | Real Mac: pick All Displays in the Mac menu | Sheet marks All Displays within two seconds | Person |
| E04-REQ-15 | Real Mac: pick All Displays, quit and reopen the Mac app, reconnect | All Displays shows and is marked | Person |
| E04-REQ-15 | Real Mac: with Mirror saved from before this change, start the new Mac app | Mirror is still chosen | Person |
| E04-REQ-16 | All Displays cannot start | Previous choice stays applied and marked | Unit test of the choice rule in SidecarKit |

Verify: On the real Mac and iPhone Duo, the user picks All Displays, sees the Mac's screen and the phone's own screen side by side, taps a menu on each and it opens on that screen, then picks All Displays in the Mac menu and the sheet marks it.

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
- Decision (2026-12-05): The monitor check for E04-REQ-12 needs a monitor and waits until the user has one; the story's other checks do not wait for it (user).

- Decision (2026-12-05): Risk high (user agreed): the picture joins several screens, and a wrong tap lands on the wrong screen.
- Decision (2026-12-05): Extra check beyond the criteria: on the real Mac, tap the far edge of each screen where two screens meet; each tap lands on its own screen.
- Decision (2026-12-05): The person's step is the real Mac and iPhone Duo check in Verification; screen capture cannot run in the simulator.
