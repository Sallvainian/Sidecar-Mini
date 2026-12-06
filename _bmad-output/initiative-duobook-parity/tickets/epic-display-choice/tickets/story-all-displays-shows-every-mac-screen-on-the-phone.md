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

Picking All Displays shows every Mac screen in one picture, laid out as the Mac arranges them; a tap acts on the screen under the finger and the trackpad moves the pointer across all of them. The Mac menu gains All Displays. Logic tests plus the GitHub simulator check prove it; what only the real Mac shows is left for the user to try.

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
| E04-REQ-04, 17, 18 | Simulator: with the sheet open, stand-in Mac reports All Displays | All Displays outlined, named "All Displays" and reported selected within 2 s | Simulator check |
| E04-REQ-10 | Simulator: with All Displays reported, tap the picture at a fixed point | Stand-in Mac receives a touch at the same point of the picture | Simulator check |
| E04-REQ-11 | Simulator: with All Displays reported, swipe on the trackpad | Stand-in Mac receives pointer moves, not touches | Simulator check |
| E04-REQ-16 | Simulator: tap All Displays; stand-in Mac reports the previous choice is still applied | The previous choice stays outlined | Simulator check |
| E04-REQ-10 | Screen layout and a touch point: inside each screen, 2% inside each edge where two screens meet, and in the gap between screens | The matching screen and point; each edge point on its own screen; no point for the gap | Unit test of the tap maths in SidecarKit |
| E04-REQ-09 | The Mac's screen frames (the phone's extra screen included) and the picture area | One rectangle per screen, placed as the frames are arranged, each with its screen's width-to-height ratio, all wholly inside the picture area | Unit test of the All Displays layout maths in SidecarKit |
| E04-REQ-12 | A screen added to or removed from the set | A new layout with one more or one fewer rectangle | Unit test of the All Displays layout maths in SidecarKit |
| INV-1, E04-REQ-09, 12 | The new All Displays message (choice and screen layout) | Encodes and decodes back unchanged; an older build skips the new code | Unit test of Wire in SidecarKit |
| E04-REQ-09, 16 | Current choice, a pick of All Displays, and whether the Mac could apply it | All Displays on success with the phone's screen kept extended; the previous choice on failure | Unit test of the choice rule in SidecarKit |
| E04-REQ-13, 14 | All Displays | Matches the Mac menu's "Use As" All Displays item, and back | Unit test of the choice rule in SidecarKit |
| E04-REQ-15 | All Displays saved as the last choice, on a new connection or app start | All Displays is applied | Unit test of the choice rule in SidecarKit |
| E04-REQ-15 | Only the old saved Mirror setting (or the old Extended setting), and no new choice | The choice rule reads Mirror (or Extended) | Unit test of the choice rule in SidecarKit |
| E04-REQ-03 | All Displays sheet picture with the sheet open, on a fake clock | Due at least every 2 s; none once closed | Unit test of the picture timing rule in SidecarKit |

**Untested: the user tries this himself** (only the real Mac shows these):

- E04-REQ-05, 09: picking All Displays really shows every Mac screen, the phone's own included, side by side as in Arrange Displays and none cut off, within 2 s.
- E04-REQ-10: a tap on each screen in the picture really clicks that screen at that spot, including just inside the edge where two screens meet; a tap in the gap does nothing.
- E04-REQ-11: the trackpad really moves the Mac pointer from one screen onto another.
- E04-REQ-12: plugging in or unplugging a monitor changes the picture within 2 s (needs a monitor).
- E04-REQ-13, 14: the Mac menu offers All Displays, and picking it there moves the sheet's outline within 2 s; picking it in the sheet ticks it in the menu.
- E04-REQ-15: All Displays comes back after the Mac app restarts, and a Mirror choice saved before this change is still applied.
- E04-REQ-03: the All Displays sheet picture really keeps up while the sheet is open.

Verify: `swift test` passes the tap maths, All Displays layout, Wire, choice-rule and picture-timing tests in SidecarKit, both compile checks pass, and the GitHub simulator check picks All Displays with the stand-in Mac recording it, marks it when the stand-in Mac reports it, and sends a tap on the picture as a touch at the same point.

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
- Decision (2026-12-05): E04-REQ-12 does not wait for a monitor: the layout maths for a screen added or removed is unit tested, and a real monitor is left for the user to try (initiative Decision of 2026-12-05, "no test uses the user's Mac").

- Decision (2026-12-05): Risk high (user agreed): the picture joins several screens, and a wrong tap lands on the wrong screen.
- Decision (2026-12-05): Extra check beyond the criteria: the tap maths unit test covers points 2% inside each edge where two screens meet, and each must map to its own screen (row E04-REQ-10).
- Decision (2026-12-05): No step needs a person; hitl = false (initiative Decision of 2026-12-05, "No story needs a person").
- Decision (2026-12-05): No test uses the user's Mac, per the initiative's Decision of 2026-12-05 ("no test uses the user's Mac"; it replaces the device check, local simulator check, Mac UI test and scripted Mac checks named in earlier Decisions): every check row that drove the real Mac app, read its log or display state, or connected the simulator to it is deleted. What remains is SidecarKit `swift test`, the compile checks and the GitHub simulator check against the stand-in Mac. The choice decisions (what a pick, a failure, an outside mirroring change or a saved setting makes the current choice, which Mac menu item matches a choice, when sheet pictures are due) move into SidecarKit so they can be unit tested; behaviour only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false and refined stays true (user). This story also moves the All Displays layout maths (where each screen sits in the picture, scaled to fit whole) into SidecarKit beside the tap maths, so it can be unit tested.
