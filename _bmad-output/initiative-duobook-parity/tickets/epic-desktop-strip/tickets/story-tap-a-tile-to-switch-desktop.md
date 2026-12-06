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
hitl: true
risk: medium
---

# Tap a tile to switch desktop

## Description

Tapping a grey tile makes the Mac show that desktop on the phone's screen, and a switch that fails leaves the strip telling the truth. It uses story 1's desktop list, whose change reports move the pill. A person checks the switch on the real Mac, because the simulator cannot change Mac desktops.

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

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-15 | 9 desktops, desktop 6 current; tap desktop 9 | Within 1 s the phone shows desktop 9; the pill reads "Desktop 9" and is in view | Real Mac and iPhone Duo |
| E02-REQ-15 | Desktop 9 current; tap desktop 1 | The phone shows desktop 1 within 1 s | Real Mac and iPhone Duo |
| E02-REQ-15 | A full-screen app current on the phone's screen; tap desktop 2 | The phone shows desktop 2; the pill reads "Desktop 2" | Real Mac and iPhone Duo |
| E02-REQ-17 | Control-arrow desktop shortcuts turned off in System Settings; tap a grey tile | The pill stays on the desktop the Mac is showing | Real Mac and iPhone Duo |
| E02-REQ-16, E02-REQ-19 | Simulator check taps `desktop-3`, then the pill | Stand-in Mac records one request for desktop 3, then none | Simulator check on GitHub |
| INV-1 | New desktop-request message | SidecarKit tests encode and decode it; existing codes unchanged | `swift test` |

Verify: With 9 desktops, the user taps desktop 9 in the strip; within a second the phone shows desktop 9 and the pill reads "Desktop 9".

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
