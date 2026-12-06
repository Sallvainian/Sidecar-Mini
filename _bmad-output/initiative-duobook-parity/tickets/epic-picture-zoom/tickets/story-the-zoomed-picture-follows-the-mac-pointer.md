---
id: 2
type: story
title: "The zoomed picture follows the Mac pointer"
parent: epic-picture-zoom
covers: [E05-REQ-13, E05-REQ-14, E05-REQ-15, E05-REQ-16, E05-REQ-18]
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md]
after: [1]
refined: true
hitl: true
risk: medium
---

# The zoomed picture follows the Mac pointer

## Description

The Mac app sends the phone its pointer position in a new message, and the phone keeps the pointer inside the zoomed view. A person confirms it with the trackpad on the real Mac and iPhone Duo, since the Mac side cannot run in the simulator.

## Requirements

- **E05-REQ-13 — Mac sends position:** WHEN the Mac pointer moves while a phone is connected, the Mac app shall send that phone the pointer's position in the picture it shows.
- **E05-REQ-13 — Any source:** WHEN the Mac's own mouse or trackpad moves the pointer, the Mac app shall send the phone the new position.
- **E05-REQ-14 — Zoom keeps pointer:** WHEN the zoom level changes, the phone app shall place the view so the Mac pointer is inside it.
- **E05-REQ-15 — Follow:** WHILE zoomed, WHEN the Mac pointer moves outside the view, the phone app shall move the view so the pointer is inside it.
- **E05-REQ-15 — Hold still:** WHILE zoomed, WHEN the Mac pointer moves within the view, the phone app shall keep the view still.
- **E05-REQ-16 — Pointer elsewhere:** IF the Mac pointer is outside the picture the phone shows, THEN the phone app shall keep the view where it is.
- **E05-REQ-14 — Older Mac:** IF the Mac sends no pointer position, THEN the phone app shall zoom as story 1 does.
- **E05-REQ-18 — Simulator check:** The GitHub simulator check shall cover the view following a pointer position that the stand-in Mac sends.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility: the pointer-position message takes the next free `MessageType` code when built), `INV-2` (version gate), `INV-3` (private API)
- Must not change: taps and drags on the zoomed picture still land under the finger (E05-REQ-08); the view does not move under a finger dragging inside it.
- Must not change: the zoom levels, "off" states and returns to 1x from story 1.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E05-REQ-13 | Move the Mac pointer with the phone's trackpad, then with the Mac's own mouse | The phone receives the new position each time | Real Mac and iPhone Duo (person) |
| E05-REQ-14 | Pointer at the picture's right edge; zoom from 1x to 3x | The pointer is inside the view after the step | Simulator check, stand-in Mac sends the position |
| E05-REQ-15 | At 3x, the stand-in Mac sends positions moving past the view's edge | The view moves and the pointer stays inside it | Simulator check |
| E05-REQ-15 | At 3x, positions moving within the view | The view stays still | Simulator check |
| E05-REQ-16 | At 3x, the stand-in Mac sends a position below 0 or above 1 | The view stays where it was | Simulator check |
| E05-REQ-14 (older Mac) | Stand-in Mac sends no pointer positions | Zoom works as in story 1 | Simulator check |
| INV-2 | A phone built before this story connects to a Mac built with it | It connects and works, ignoring the new message | Real Mac and iPhone Duo (person), or a SidecarKit test that the decoder skips an unknown code |

Verify: On the real iPhone Duo at 3x, the user moves the pointer with the trackpad from one corner of the Mac screen to the opposite one, and the pointer never leaves the view.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-picture-zoom/epic-picture-zoom.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out

## Notes

- Decision (2026-12-05): `Wire.protocolVersion` stays 1, because older builds skip a message type they do not know (epic Notes); the INV-2 row checks it.
- Decision (2026-12-05): The Mac sends its pointer position as two numbers, across and down the picture the phone shows; the builder picks the exact format.
- Decision (2026-12-05): The Mac also sends positions outside the picture, as numbers below 0 or above 1, so the phone can tell the pointer has left the picture it shows.
- Person's step: with the Mac app open and the phone connected, move the pointer across the Mac screen at 3x, once with the phone's trackpad and once with the Mac's own mouse.
