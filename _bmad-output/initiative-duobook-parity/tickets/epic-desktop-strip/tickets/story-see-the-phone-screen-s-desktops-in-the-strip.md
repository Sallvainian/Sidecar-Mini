---
id: 1
type: story
title: "See the phone screen's desktops in the strip"
parent: epic-desktop-strip
covers: [E02-REQ-01, E02-REQ-02, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-09, E02-REQ-10, E02-REQ-11, E02-REQ-12, E02-REQ-13, E02-REQ-14, E02-REQ-18, E02-REQ-19]
okrs: []
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png, _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png]
after: ['1.1', '1.2']
refined: true
hitl: true
risk: high
---

# See the phone screen's desktops in the strip

## Description

The Mac reports the desktops of the screen the phone shows, and the strip draws them in the slot laptop deck stories 1.1 and 1.2 leave, marks the current one and follows every change. Story 2 switches desktops from this list. A person checks the strip against the real Mac's desktops, because the simulator cannot read them.

## Requirements

- **E02-REQ-01 — Desktops reported:** WHEN the phone connects, the Mac shall send it the desktops of the phone's screen, in order, with the current one marked.
- **E02-REQ-02 — Changes reported:** WHEN a desktop on the phone's screen is added, removed, moved or made current, the Mac shall send the new list within 1 s.
- **E02-REQ-03 — Mirrored screen:** WHILE the phone mirrors another display, the Mac shall report the desktops of the display it mirrors.
- **E02-REQ-04 — Shared desktops:** WHILE "Displays have separate Spaces" is off, the Mac shall report the one desktop list that all screens share.
- **E02-REQ-05 — Full-screen apps left out:** The strip shall show no tile for a full-screen app space.
- **E02-REQ-06 — Tiles in A's row:** WHEN the phone receives the desktops, the deck shall show one tile per desktop, in the Mac's order, in layout A's desktop strip slot.
- **E02-REQ-06 — Tiles on the trackpad:** WHILE Extra keys are open in layout A, the deck shall show the tiles at the top of the trackpad.
- **E02-REQ-07 — Current desktop:** The strip shall show the current desktop as a blue tile with "Desktop N" in a pill.
- **E02-REQ-08 — Other desktops:** The strip shall show every other desktop as a grey tile with no number.
- **E02-REQ-09 — Full-screen app current:** WHILE a full-screen app is current on the phone's screen, the strip shall show every desktop as a grey tile with no pill.
- **E02-REQ-10 — One desktop:** WHILE the phone's screen has one desktop and it is current, the strip shall show the current pill alone.
- **E02-REQ-11 — Overflow scroll:** WHILE the tiles do not fit, the strip shall scroll sideways.
- **E02-REQ-11 — Overflow fade:** WHILE tiles are hidden past an edge of the strip, the strip shall fade that edge.
- **E02-REQ-12 — Current kept in view:** WHEN the current desktop changes, the strip shall scroll to keep the current desktop in view.
- **E02-REQ-13 — Strip slide:** WHEN a finger that started on the strip slides sideways, the phone app shall scroll the strip.
- **E02-REQ-13 — Pointer still:** WHILE a finger that started on the strip moves, the phone app shall send no pointer movement to the Mac.
- **E02-REQ-14 — Missing private function:** IF a private Apple function the strip needs is missing at runtime, THEN the Mac shall send no desktops.
- **E02-REQ-14 — Connection kept:** IF a private Apple function the strip needs is missing at runtime, THEN the Mac shall keep the phone connected.
- **E02-REQ-18 — Spoken labels:** Each tile shall carry the VoiceOver label "Desktop N", with ", current" added for the current desktop.
- **E02-REQ-18 — Test names:** Each tile shall carry the test identifier `desktop-N`, where N is the desktop's number.
- **E02-REQ-19 — Strip in the simulator check:** The GitHub simulator check shall confirm the tiles and the current pill match a desktop list the stand-in Mac sends.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility: the desktop list is a new message code), `INV-2` (Version gate: no raise; see the epic's Notes), `INV-3` (Private API: only functions confirmed present at runtime).
- Must not change: the strip's space stays empty, and nothing else moves, until the Mac reports its desktops (E01-REQ-18).
- Must not change: every existing message code and layout.
- Must not change: a touch that starts on the trackpad outside the strip stays a trackpad touch.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-01, 06, 07, 08 | Phone's screen has 4 desktops, desktop 2 current | 4 tiles in A's row; desktop 2 is the blue "Desktop 2" pill; the others are grey with no number | Real Mac and iPhone Duo |
| E02-REQ-02 | On the Mac: add a desktop, drag it to another place, remove it, then switch with Control-Right | The strip gains a tile, reorders, loses it, then the pill moves, each within 1 s | Real Mac and iPhone Duo |
| E02-REQ-03 | Phone set to mirror the Mac's main display | The strip shows that display's desktops | Real Mac and iPhone Duo |
| E02-REQ-04 | "Displays have separate Spaces" off | The strip shows the one shared desktop list | Real Mac and iPhone Duo |
| E02-REQ-05, 09 | A full-screen app open on the phone's screen and current | No tile for the app; every desktop tile grey, no pill | Real Mac and iPhone Duo |
| E02-REQ-06 | Extra keys opened in layout A | Tiles move to the top of the trackpad | Simulator check |
| E02-REQ-10 | One desktop | Only the "Desktop 1" pill shows | Simulator check |
| E02-REQ-11, 12 | 16 desktops, desktop 14 current | Strip scrolls; hidden edges fade; desktop 14 in view, also after the pill moves | Simulator check and real phone |
| E02-REQ-13 | Finger starts on the strip and slides sideways | Strip scrolls; the Mac's pointer does not move | Real Mac and iPhone Duo |
| E02-REQ-14 | Private function reported missing | No tiles; the phone stays connected | Automated test of the Mac's check with the function reported missing |
| E02-REQ-18 | VoiceOver on the strip | "Desktop 3"; "Desktop 2, current"; identifiers `desktop-1` to `desktop-N` | Simulator check |
| E02-REQ-19 | Stand-in Mac sends 4 desktops, desktop 2 current | Check finds `desktop-1` to `desktop-4` with desktop 2 current | Simulator check on GitHub |
| INV-1 | New desktop-list message | SidecarKit tests encode and decode it; existing codes unchanged | `swift test` |

Verify: On the real Mac with 4 desktops on the phone's screen, the strip shows 4 tiles with the right one blue; adding a desktop adds a tile, and switching on the Mac moves the pill.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-desktop-strip/epic-desktop-strip.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#desktop-strip
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#sizes-on-the-iphone-duo
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png
- design — _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png (option 3)
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Desktops

## Notes

- Check beyond the criteria (high risk): with the Mac's built-in screen on a different desktop from the phone's screen, the strip shows the phone screen's desktops, not the built-in screen's.
- Decision (2026-12-05): Until story 2, the tiles show "off" and ignore taps, as EXPERIENCE.md (Every deck button, State Patterns) gives for unwired tiles; the strip still scrolls (E02-REQ-13) (user).
- Decision (2026-12-05): Laptop deck stories 1.3 and 1.4 place the strip's space in layouts B and C; it works with or without tiles, so no ordering link (user; epic Boundaries).
