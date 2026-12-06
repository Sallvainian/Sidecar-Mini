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
hitl: false
risk: high
---

# See the phone screen's desktops in the strip

## Description

The Mac reports the desktops of the screen the phone shows, and the strip draws them in the slot laptop deck stories 1.1 and 1.2 leave, marks the current one and follows every change. Story 2 switches desktops from this list. No person checks it and no check uses the user's Mac: SidecarKit tests prove the Mac's rules for picking and sending the list, and the GitHub simulator check proves the phone's drawing against a stand-in Mac. Reading real desktops from macOS is untested; the user tries it himself.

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

Only logic tests run: SidecarKit `swift test` and the GitHub simulator check (`PhoneSimTests` against the stand-in Mac, run on GitHub, never on this Mac). No check uses the real Mac app or the user's Mac. The Mac's decisions move into SidecarKit so `swift test` can run them: the rule that turns macOS's description of its desktops into the list for the phone, the rule that decides when to send a new list, and the check for missing private functions. The Mac app only reads macOS and calls them.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-01 | Recorded description of a Mac's desktops: the phone's screen has 4 desktops, desktop 2 current; the built-in screen has 3, on a different one | The list rule returns the phone screen's 4 desktops, in order, desktop 2 marked current; nothing from the built-in screen | `swift test` |
| E02-REQ-02 | The list rule's last list and a new one: a desktop added, one moved, one removed, the current one changed, and one unchanged | The send rule sends a new list for each of the four changes and nothing for the unchanged one; against a test clock it sends no later than 1 s after macOS signals a change | `swift test` |
| E02-REQ-03, 04, 05, 09 | Recorded descriptions: the phone mirroring the main display; one shared list ("Displays have separate Spaces" off); a list holding a full-screen app; a full-screen app current | The mirrored display's list; the shared list; no entry for the full-screen app; no desktop marked current | `swift test` |
| E02-REQ-01, 06, 07, 08, 19 | Stand-in Mac sends 4 desktops, desktop 2 current | `desktop-1` to `desktop-4` in A's row, in order; desktop 2 labelled "Desktop 2, current", the others "Desktop N" | Simulator check |
| E02-REQ-07, 08 (colours) | Stand-in Mac sends 4 desktops, desktop 2 current | Pixels sampled from a screenshot inside each tile: desktop 2 is iOS system blue with a pill, the others the dark grey DESIGN.md gives, with no text. Stand-in for "looks right": it checks colour and place, not taste | Simulator check |
| E02-REQ-02 (phone) | Stand-in Mac sends 5 desktops, then a new order, then 4, then a new current one | The strip shows 5 tiles, the new order, 4 tiles, then the current label on the new one | Simulator check |
| E02-REQ-09 (phone) | Stand-in Mac sends 4 desktops with none current | Every tile grey; no pill | Simulator check |
| E02-REQ-06 | Extra keys opened in layout A | Tiles move to the top of the trackpad | Simulator check |
| E02-REQ-10 | Stand-in Mac sends one desktop, current | Only the "Desktop 1" pill shows | Simulator check |
| E02-REQ-11, 12 | Stand-in Mac sends 16 desktops, desktop 14 current, then makes desktop 3 current | `desktop-14`, then `desktop-3`, lies inside the strip's frame; a swipe scrolls the strip; screenshot pixels at the hidden edge are darker than the same tile colour mid-strip (the fade) | Simulator check |
| E02-REQ-13 | The test slides a finger that starts on the strip | The strip's visible tiles change; the stand-in Mac records no pointer movement during the slide | Simulator check |
| E02-REQ-14 | Private function reported missing | No list is sent; the session stays connected | `swift test` of the missing-function check |
| E02-REQ-18 | Stand-in Mac sends 4 desktops, desktop 2 current | Labels "Desktop 3" and "Desktop 2, current"; identifiers `desktop-1` to `desktop-4` | Simulator check |
| INV-1 | New desktop-list message | SidecarKit tests encode and decode it; existing codes unchanged | `swift test` |

Untested: the user tries this himself (only the real Mac shows it):
- The Mac app reads the real desktops of the phone's screen, and the private Apple functions it needs are present on this macOS (INV-3).
- Adding, moving, removing or switching a desktop on the Mac updates the strip within 1 s.
- Mirroring, "Displays have separate Spaces" off, and a full-screen app on the phone's screen give the right tiles on the real Mac.
- With the built-in screen on a different desktop, the strip shows the phone screen's desktops.

Verify: `swift test` turns recorded Mac desktop descriptions into the phone screen's list, in order, current marked, full-screen apps left out, and sends a new list for each change; the GitHub simulator check shows 4 tiles with "Desktop 2, current" for the stand-in Mac's list and follows its changes. Reading real Mac desktops is untested.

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

- Check beyond the criteria (high risk): with the Mac's built-in screen on a different desktop from the phone's screen, the strip shows the phone screen's desktops, not the built-in screen's; the list rule's `swift test` covers the logic, the real Mac is in Untested.
- Decision (2026-12-05): Until story 2, the tiles show "off" and ignore taps, as EXPERIENCE.md (Every deck button, State Patterns) gives for unwired tiles; the strip still scrolls (E02-REQ-13) (user).
- Decision (2026-12-05): Laptop deck stories 1.3 and 1.4 place the strip's space in layouts B and C; it works with or without tiles, so no ordering link (user; epic Boundaries).
- Decision (2026-12-05): No person checks this story; hitl is false and every check above is automated (initiative Notes, Decision 2026-12-05 "No story needs a person"). Colours are checked by sampled pixels as a stand-in for how the strip looks, and "Displays have separate Spaces" off by a SidecarKit test as a stand-in, because changing it needs logging out.
- Decision (2026-12-05): No test uses the user's Mac: every scripted Mac check and simulator-to-real-Mac check is gone; the Mac's list, send and missing-function rules move into SidecarKit for `swift test`, the phone side stays in the GitHub simulator check, and what only the real Mac shows is listed under Untested for the user to try (initiative Notes, Decision 2026-12-05 "no test uses the user's Mac"). This replaces the earlier Decision that moved the checks to a simulator connected to the real Mac app.
