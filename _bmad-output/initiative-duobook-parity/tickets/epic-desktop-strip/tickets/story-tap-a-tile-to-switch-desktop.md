---
id: 2
type: story
title: "Tap a tile to switch desktop"
parent: epic-desktop-strip
covers: [E02-REQ-15, E02-REQ-16, E02-REQ-17, E02-REQ-19]
okrs: []
invariants: [INV-1, INV-2]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png]
after: [1]
refined: true
hitl: false
risk: medium
---

# Tap a tile to switch desktop

## Description

Tapping a grey tile makes the Mac show that desktop on the phone's screen, and a switch that fails leaves the strip telling the truth. It uses story 1's desktop list, whose change reports move the pill. No person checks it and no check uses the user's Mac: the GitHub simulator check proves the tap and the failed-switch rule against a stand-in Mac, and SidecarKit tests prove how the Mac plans the switch. The real Mac switching desktop is untested; the user tries it himself.

## Requirements

- **E02-REQ-15 — Ask for the desktop:** WHEN the user taps a grey tile, the phone app shall ask the Mac for that desktop.
- **E02-REQ-15 — Switch:** WHEN the phone asks for a desktop, the Mac shall show that desktop on the phone's screen within 1 s.
- **E02-REQ-15 — Switch from a full-screen app:** WHILE a full-screen app is current on the phone's screen, the Mac shall switch to a tapped desktop as from any desktop.
- **E02-REQ-16 — Current pill:** WHEN the user taps the current pill, the phone app shall send nothing to the Mac.
- **E02-REQ-17 — Failed switch:** IF the Mac does not reach the tapped desktop, THEN the strip shall keep marking the desktop the Mac reports as current.
- **E02-REQ-19 — Tap in the simulator check:** WHEN the simulator check taps `desktop-3`, the stand-in Mac shall receive a request for desktop 3.
- **E02-REQ-19 — Pill in the simulator check:** WHEN the simulator check taps the current pill, the stand-in Mac shall receive no desktop request.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility: the desktop request is a new message code), `INV-2` (Version gate: no raise; see the epic's Notes).
- Must not change: Control-Left and Control-Right pressed on the Mac's own keyboard keep working as before.
- Must not change: the strip's display rules from story 1.

## Verification

Only logic tests run: SidecarKit `swift test` and the GitHub simulator check (`PhoneSimTests` against the stand-in Mac, run on GitHub, never on this Mac). No check uses the real Mac app or the user's Mac. The Mac's switch plan moves into SidecarKit so `swift test` can run it: from the current desktop and the tapped one, in macOS's full order of spaces, it gives the direction, the number of Control-arrow steps and their timing. The Mac app only sends the steps.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-15 (phone) | Simulator check taps `desktop-3` | Stand-in Mac records one request for desktop 3 | Simulator check on GitHub |
| E02-REQ-15 (plan) | 9 desktops: desktop 6 current, tap desktop 9; desktop 9 current, tap desktop 1 | The plan is 3 Control-Right steps, then 8 Control-Left steps; every plan's last step is due within 1 s of the request. Stand-in: it checks the plan, not that the Mac moved | `swift test` |
| E02-REQ-15 (full-screen) | Spaces in order: desktop 1, desktop 2, a full-screen app (current), desktop 3; tap desktop 2 | The plan starts from the full-screen app's place and is 1 Control-Left step | `swift test` |
| E02-REQ-15 (pill follows) | After the tap on `desktop-3`, the stand-in Mac reports desktop 3 current | `desktop-3` reads "Desktop 3, current" and lies inside the strip | Simulator check |
| E02-REQ-16, E02-REQ-19 | Simulator check taps the current pill | Stand-in Mac records no desktop request | Simulator check on GitHub |
| E02-REQ-17 | Stand-in Mac ignores the request for desktop 3 and keeps reporting desktop 2 current | `desktop-2` stays "current"; `desktop-3` stays plain | Simulator check |
| INV-1 | New desktop-request message | SidecarKit tests encode and decode it; existing codes unchanged | `swift test` |

Untested: the user tries this himself (only the real Mac shows it):
- Tapping a tile makes the real Mac show that desktop on the phone within 1 s, also from a full-screen app.
- With the Control-arrow desktop shortcuts turned off, a tap leaves the strip marking the desktop the Mac is really on.
- Control-Left and Control-Right on the Mac's own keyboard still work.

Verify: The GitHub simulator check taps `desktop-3` and the stand-in Mac receives one request for desktop 3, none for the current pill, and the strip marks only the desktop the stand-in Mac reports; `swift test` plans desktop 6 to 9 as 3 Control-Right steps due within 1 s. The real Mac switching is untested.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-desktop-strip/epic-desktop-strip.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#desktop-strip
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#key-flows (Flow 5)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Desktops

## Notes

- Decision (2026-12-05): A tile tap may move the Mac's pointer onto the phone's screen, the screen the user works on (user; epic Notes).
- Assumption: UNVERIFIED that Control-Left and Control-Right switch the desktop of the screen the pointer is on (epic Notes).
- Assumption: UNVERIFIED that full-screen app spaces count as steps for Control-Left and Control-Right; DuoBook's rebuilt step count includes them, but its switching code is empty in the rebuild.
- Assumption: A tile tap neither uses nor clears a latched ⌘, ⌥, ⌃ or ⇧ on the phone, as the extra keys do (EXPERIENCE.md, Every deck button).
- Decision (2026-12-05): No person checks this story; hitl is false (initiative Notes, Decision 2026-12-05 "No story needs a person").
- Decision (2026-12-05): No test uses the user's Mac: every scripted Mac check and simulator-to-real-Mac check is gone; the switch plan moves into SidecarKit for `swift test`, the tap and failed-switch rule stay in the GitHub simulator check, and the real switch is listed under Untested for the user to try (initiative Notes, Decision 2026-12-05 "no test uses the user's Mac"). This replaces the earlier Decision that moved the checks to a simulator connected to the real Mac app.
- From story 1 (2.1): grey tiles are drawn off and ignore taps while DesktopStrip.tilesAreWired is false, and the four desktop-strip tests in SimulatorCheckUITests assert that; the phone keeps its last list while the Mac can read none, so the Mac must check a requested desktop against its current list before switching.
