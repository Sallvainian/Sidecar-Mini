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
hitl: false
risk: medium
---

# The zoomed picture follows the Mac pointer

## Description

The Mac app sends the phone its pointer position in a new message, and the phone keeps the pointer inside the zoomed view. SidecarKit tests prove the Mac's pointer-position calculation and the new message; the GitHub simulator check proves the phone's side against the stand-in Mac. No check uses the user's Mac or a real iPhone; what only the real Mac shows is listed under Untested.

## Requirements

- **E05-REQ-13 — Position maths in SidecarKit:** The calculation that turns the Mac pointer's screen point and the shown display's frame into two numbers across and down that display shall live in SidecarKit, so a `swift test` can check it; the Mac app calls it.
- **E05-REQ-13 — Message round trip:** The pointer-position message shall encode and decode in SidecarKit to the same two numbers, including numbers below 0 and above 1.
- **E05-REQ-13 — Mac sends position:** WHEN the Mac pointer moves while a phone is connected, the Mac app shall send that phone the pointer's position in the picture it shows.
- **E05-REQ-13 — Any source:** WHEN the Mac's own mouse or trackpad moves the pointer, the Mac app shall send the phone the new position.
- **E05-REQ-14 — Zoom keeps pointer:** WHEN the zoom level changes, the phone app shall place the view so the Mac pointer is inside it.
- **E05-REQ-15 — Follow:** WHILE zoomed, WHEN the Mac pointer moves outside the view, the phone app shall move the view so the pointer is inside it.
- **E05-REQ-15 — Hold still:** WHILE zoomed, WHEN the Mac pointer moves within the view, the phone app shall keep the view still.
- **E05-REQ-16 — Pointer elsewhere:** IF the Mac pointer is outside the picture the phone shows, THEN the phone app shall keep the view where it is.
- **E05-REQ-14 — Older Mac:** IF the Mac sends no pointer position, THEN the phone app shall zoom as story 1 does.
- **E05-REQ-18 — Simulator check:** The GitHub simulator check shall cover the view following a pointer position that the stand-in Mac sends.
- **E05-REQ-15 — Readable for tests:** The phone app shall expose the last pointer position it received and the view's edges to UI tests, as the picture's accessibility value, the way `Phone/HingeMonitor.swift` exposes the hinge angle.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility: the pointer-position message takes the next free `MessageType` code when built), `INV-2` (version gate), `INV-3` (private API)
- Must not change: taps and drags on the zoomed picture still land under the finger (E05-REQ-08); the view does not move under a finger dragging inside it.
- Must not change: the zoom levels, "off" states and returns to 1x from story 1.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E05-REQ-13 (position maths) | A display 1000 by 800 points at screen point (2000, 0); pointer points (2250, 200), (2000, 0), (3000, 800), (1900, 400) and (3100, 400) | (0.25, 0.25), (0, 0), (1, 1), (-0.1, 0.5) and (1.1, 0.5) | SidecarKit test |
| E05-REQ-13 (message) | Encode a pointer-position message holding (0.25, 0.75), then (-0.1, 1.1), and decode it | The same two numbers come back each time | SidecarKit test |
| E05-REQ-13 (phone receives) | At 3x, the stand-in Mac sends (0.25, 0.25), then (0.75, 0.75) | Within 1 s of each, the position the phone app reports is within 0.001 of what was sent | Simulator check |
| E05-REQ-14 | Pointer at the picture's right edge; zoom from 1x to 3x | The pointer is inside the view after the step | Simulator check, stand-in Mac sends the position |
| E05-REQ-15 | At 3x, the stand-in Mac sends positions moving past the view's edge | The view moves and the pointer stays inside it | Simulator check |
| E05-REQ-15 | At 3x, positions moving within the view | The view stays still | Simulator check |
| E05-REQ-16 | At 3x, the stand-in Mac sends a position below 0 or above 1 | The view stays where it was | Simulator check |
| E05-REQ-14 (older Mac) | Stand-in Mac sends no pointer positions | Zoom works as in story 1 | Simulator check |
| INV-2 | A message stream holding the pointer-position message followed by a frame, read by the decoder as it was before this story (unknown codes skipped) | The pointer-position message is skipped and the frame after it still decodes | SidecarKit test (stands in for running an older phone build; it checks the decoder rule that build uses, not the old build itself) |

Verify: In the GitHub simulator check at 3x, the stand-in Mac sends at least 8 pointer positions stepping from the picture's top-left corner to its bottom-right, and after every one the pointer position the phone app reports lies inside the view's edges it reports; and `swift test` passes the position-maths and message tests.

## Untested: the user tries this himself

- The real Mac app sending its pointer position whenever the pointer moves, whether the phone's trackpad or the Mac's own mouse moves it (E05-REQ-13, "Mac sends position" and "Any source"). Only the real Mac shows this; the SidecarKit tests check the maths and the message, not that the Mac app sends them.
- The zoomed picture following the pointer end to end on the real Mac and iPhone Duo.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-picture-zoom/epic-picture-zoom.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out

## Notes

- Decision (2026-12-05): `Wire.protocolVersion` stays 1, because older builds skip a message type they do not know (epic Notes); the INV-2 row checks it.
- Decision (2026-12-05): The Mac sends its pointer position as two numbers, across and down the picture the phone shows; the builder picks the exact format.
- Decision (2026-12-05): The Mac also sends positions outside the picture, as numbers below 0 or above 1, so the phone can tell the pointer has left the picture it shows.
- Decision (2026-12-05): No person takes part (initiative Decision of 2026-12-05, "No story needs a person").
- Decision (2026-12-05): No test uses the user's Mac (initiative Decision of 2026-12-05, "no test uses the user's Mac"; it replaces the local simulator check). The two rows that drove the real Mac app are deleted. The Mac's pointer-position maths moves into SidecarKit so `swift test` checks it, the message gets a SidecarKit round-trip test, and the phone receiving positions is checked against the stand-in Mac on GitHub. The Mac app actually sending positions is listed under Untested.
