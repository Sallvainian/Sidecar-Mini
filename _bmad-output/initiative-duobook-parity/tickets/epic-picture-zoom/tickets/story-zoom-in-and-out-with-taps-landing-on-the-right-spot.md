---
id: 1
type: story
title: "Zoom in and out with taps landing on the right spot"
parent: epic-picture-zoom
covers: [E05-REQ-01, E05-REQ-02, E05-REQ-03, E05-REQ-04, E05-REQ-05, E05-REQ-06, E05-REQ-07, E05-REQ-08, E05-REQ-09, E05-REQ-10, E05-REQ-11, E05-REQ-12, E05-REQ-17, E05-REQ-18]
invariants: []
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png]
after: ['1.2', '4.1']
refined: true
hitl: false
risk: low
---

# Zoom in and out with taps landing on the right spot

## Description

On the laptop deck, zoom in and zoom out step the Mac picture between 1x and 4x on the phone, taps and drags on the zoomed picture land under the finger, and the picture returns to 1x when the deck goes away, on reconnect, or when the display choice changes. Phone app only; the picture does not yet follow the Mac pointer (story 2).

## Requirements

- **E05-REQ-01, E05-REQ-02 — Step up:** WHEN the user taps zoom in below 4x, the phone app shall show the picture at the next higher level: 1.5x, 2x, 3x, then 4x.
- **E05-REQ-03 — Step down:** WHEN the user taps zoom out above 1x, the phone app shall show the picture at the next lower level: 3x, 2x, 1.5x, then 1x.
- **E05-REQ-04 — Zoom out off:** WHILE the picture is at 1x, the phone app shall show zoom out "off".
- **E05-REQ-05 — Zoom in off:** WHILE the picture is at 4x, the phone app shall show zoom in "off".
- **E05-REQ-04, E05-REQ-05 — Both available, zoom out:** WHILE the picture is at 1.5x, 2x or 3x, the phone app shall show zoom out not "off".
- **E05-REQ-06 — Nothing sent:** WHEN the zoom level changes, the phone app shall send the Mac no message.
- **E05-REQ-06 — Screen size kept:** WHILE zoomed, the phone app shall report to the Mac the same screen size as at 1x.
- **E05-REQ-07 — No overscroll:** WHILE zoomed, the phone app shall keep the view inside the picture's edges.
- **E05-REQ-08 — Tap:** WHILE zoomed, WHEN a finger taps the picture, the phone app shall send the Mac a click at the point under that finger.
- **E05-REQ-08 — Drag:** WHILE zoomed, WHEN a finger drags on the picture, the phone app shall send each point of the drag as the point under that finger.
- **E05-REQ-08 — Two fingers:** WHILE zoomed, WHEN two fingers tap or scroll on the picture, the phone app shall place the Mac pointer at the point under the fingers.
- **E05-REQ-09 — Trackpad speed:** WHILE zoomed, the trackpad shall send the Mac the same movement for a finger movement as at 1x.
- **E05-REQ-10 — Deck goes away:** WHEN the deck goes away, the phone app shall return the picture to 1x.
- **E05-REQ-11 — Reconnect:** WHEN the phone connects to the Mac, the phone app shall show the picture at 1x.
- **E05-REQ-12 — Display choice:** WHEN the display choice changes, the phone app shall return the picture to 1x.
- **E05-REQ-04, E05-REQ-05 — Both available, zoom in:** WHILE the picture is at 1.5x, 2x or 3x, the phone app shall show zoom in not "off".
- **E05-REQ-17 — VoiceOver labels:** Zoom out and zoom in shall keep the VoiceOver labels "Zoom out" and "Zoom in".
- **E05-REQ-17 — Test identifiers:** Zoom out and zoom in shall keep the test identifiers `deck-zoom-out` and `deck-zoom-in`.
- **E05-REQ-18 — Simulator check:** The GitHub simulator check shall cover each step up and down, both "off" states, a tap while zoomed and the three returns to 1x.

## Invariants & Boundaries

- Binding invariants: none; this story changes only the phone app and adds no message.
- Must not change: the Zoom pop-out stays open after a step and closes by the rules of E01-REQ-23, E01-REQ-24 and E01-REQ-25.
- Must not change: the picture's gestures: tap clicks, drag drags, two-finger tap right-clicks, two-finger drag scrolls, three-finger tap shows the controls.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E05-REQ-01..05 | From 1x, tap zoom in four times, then zoom out four times, tapping the view's top-left corner after each step | That tap reaches the stand-in Mac at 0.167, 0.25, 0.333, 0.375 across and down, then back through 0.333, 0.25, 0.167 to 0; zoom in "off" at 4x, zoom out "off" at 1x | Simulator check |
| E05-REQ-06 | Step from 1x to 4x and back while connected to the stand-in Mac | The stand-in Mac receives no message and no screen size change | Simulator check |
| E05-REQ-07 | At 4x, move the view as far as it goes toward each corner | The view never goes past the picture's edges | SidecarKit test of the view maths |
| E05-REQ-08 | At 2x with the view centred, tap the view's centre, then its top-left corner | The stand-in Mac receives clicks at the picture's centre (0.5, 0.5), then at (0.25, 0.25) | Simulator check |
| E05-REQ-08 | At 2x with the view centred, drag from the view's centre to its top-left corner | The stand-in Mac receives a press at (0.5, 0.5), drag points, and a release at (0.25, 0.25) | Simulator check |
| E05-REQ-08 (two-finger position) | At 2x with the view centred, a two-finger touch whose midpoint is the view's top-left corner goes through the zoom-aware touch-to-Mac mapping | The mapping gives the picture point (0.25, 0.25), the same as a one-finger tap there | SidecarKit test of the touch-to-Mac maths |
| E05-REQ-08 (two-finger tap at the corner) | At 2x with the view centred, AXe (`axe gesture two-finger-tap -x … -y … --x2 … --y2 … --udid …`) taps two fingers 40 points apart whose midpoint is 30 points in from the view's top-left corner | The stand-in Mac receives a right click at the picture point the SidecarKit mapping gives for that midpoint (close to 0.25, 0.25), within 0.02 | Simulator check (AXe aims the two fingers at exact points; the GitHub job installs AXe v2.2.0 or later) |
| E05-REQ-09 | Same trackpad stroke at 1x and at 4x | The stand-in Mac's total movement differs by no more than 10% | Simulator check |
| E05-REQ-10..12 | At 3x: lay the phone flat; then disconnect and reconnect; then change the display choice | The picture shows at 1x after each | Simulator check (AXe lays the phone flat with `axe hinge set 180 --udid …`; stand-in Mac sends the display choice) |

Verify: The GitHub simulator check passes with every row above that it runs, including the top-left tap at 2x reaching the stand-in Mac at (0.25, 0.25).

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-picture-zoom/epic-picture-zoom.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#button-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png

## Notes

- Decision (2026-12-05): a zoom step keeps the centre of the view where it was, moved only as far as E05-REQ-07 needs; story 2 replaces this with keeping the Mac pointer in view (epic Notes).
- If the display-choice epic's story 1 does not make the stand-in Mac send a display choice, this story adds that to the stand-in Mac for the E05-REQ-12 row.
- Decision (2026-12-05): The two-finger corner tap is back in the simulator check, aimed with AXe (v2.2.0 or later, `axe gesture two-finger-tap`), which taps two fingers at exact points on the simulator; the SidecarKit test of the corner mapping stays alongside it (coordinator). This replaces the earlier split that tapped only the picture's centre.
- Decision (2026-12-05): The simulator check folds and flattens the phone with AXe (`axe hinge set <angle>`), not `PhoneSimTests/SimulatorHinge.swift` (initiative Decision of 2026-12-05 on AXe folding). The laptop deck's story 1, built before this one, makes the switch, so this story only uses it. AXe moves the simulator's hinge; the real iPhone Duo's hinge sensor is not checked by this story (UNVERIFIED on the real phone; initiative Decision of 2026-12-05, "no check uses the real iPhone").
- Waits on the laptop deck's story 2 for the Zoom pop-out, and on the display-choice epic's story 1 for the display choice (epic Notes).
