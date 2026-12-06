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

The Mac app sends the phone its pointer position in a new message, and the phone keeps the pointer inside the zoomed view. The local simulator check proves it: the iPhone Duo simulator on this Mac runs the phone app, connected over Wi-Fi to the real Mac app on the same Mac, driven by the simulator test runner and AXe, while scripts on the Mac check the Mac side. It runs on this Mac, not on GitHub, because it needs the real Mac app. No person and no real iPhone take part.

## Requirements

- **E05-REQ-13 — Mac sends position:** WHEN the Mac pointer moves while a phone is connected, the Mac app shall send that phone the pointer's position in the picture it shows.
- **E05-REQ-13 — Any source:** WHEN the Mac's own mouse or trackpad moves the pointer, the Mac app shall send the phone the new position.
- **E05-REQ-14 — Zoom keeps pointer:** WHEN the zoom level changes, the phone app shall place the view so the Mac pointer is inside it.
- **E05-REQ-15 — Follow:** WHILE zoomed, WHEN the Mac pointer moves outside the view, the phone app shall move the view so the pointer is inside it.
- **E05-REQ-15 — Hold still:** WHILE zoomed, WHEN the Mac pointer moves within the view, the phone app shall keep the view still.
- **E05-REQ-16 — Pointer elsewhere:** IF the Mac pointer is outside the picture the phone shows, THEN the phone app shall keep the view where it is.
- **E05-REQ-14 — Older Mac:** IF the Mac sends no pointer position, THEN the phone app shall zoom as story 1 does.
- **E05-REQ-18 — Simulator check:** The GitHub simulator check shall cover the view following a pointer position that the stand-in Mac sends.
- **E05-REQ-13 — Readable for tests:** The phone app shall expose the last pointer position it received and the view's edges to UI tests, as the picture's accessibility value, the way `Phone/HingeMonitor.swift` exposes the hinge angle.
- **E05-REQ-13 — Local simulator check:** The local simulator check shall run a zoom phase, with the iPhone Duo simulator connected to the real Mac app on this Mac, that checks every row marked "Local simulator check" below.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility: the pointer-position message takes the next free `MessageType` code when built), `INV-2` (version gate), `INV-3` (private API)
- Must not change: taps and drags on the zoomed picture still land under the finger (E05-REQ-08); the view does not move under a finger dragging inside it.
- Must not change: the zoom levels, "off" states and returns to 1x from story 1.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E05-REQ-13 (phone's trackpad) | At 3x, the simulator test runner drags the simulator's trackpad to the right | The position the phone app reports moves right by more than 0.02 within 1 s, and the Mac app's log (read by a script on the Mac) shows a pointer position sent after the stroke | Local simulator check |
| E05-REQ-13 (Mac's own pointer) | At 3x, a script on the Mac moves the Mac pointer to 0.25, 0.25 and then 0.75, 0.75 of the display the Mac app made for the simulator | Within 1 s of each move, the position the phone app reports is within 0.02 of where the script put the pointer | Local simulator check (a scripted pointer move stands in for a hand on the Mac's mouse) |
| E05-REQ-14 | Pointer at the picture's right edge; zoom from 1x to 3x | The pointer is inside the view after the step | Simulator check, stand-in Mac sends the position |
| E05-REQ-15 | At 3x, the stand-in Mac sends positions moving past the view's edge | The view moves and the pointer stays inside it | Simulator check |
| E05-REQ-15 | At 3x, positions moving within the view | The view stays still | Simulator check |
| E05-REQ-16 | At 3x, the stand-in Mac sends a position below 0 or above 1 | The view stays where it was | Simulator check |
| E05-REQ-14 (older Mac) | Stand-in Mac sends no pointer positions | Zoom works as in story 1 | Simulator check |
| INV-2 | A message stream holding the pointer-position message followed by a frame, read by the decoder as it was before this story (unknown codes skipped) | The pointer-position message is skipped and the frame after it still decodes | SidecarKit test (stands in for running an older phone build; it checks the decoder rule that build uses, not the old build itself) |

Verify: The local simulator check's zoom phase passes on this Mac, with the iPhone Duo simulator connected to the real Mac app: at 3x the simulator test runner drags the trackpad in at least 8 strokes from the top-left corner of the Mac screen to the bottom-right, and after every stroke the pointer position the phone app reports lies inside the view's edges it reports. Readings are taken after each stroke, so a moment out of view between readings is not caught; the GitHub simulator check covers that by checking the view after every position the stand-in Mac sends.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-picture-zoom/epic-picture-zoom.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out

## Notes

- Decision (2026-12-05): `Wire.protocolVersion` stays 1, because older builds skip a message type they do not know (epic Notes); the INV-2 row checks it.
- Decision (2026-12-05): The Mac sends its pointer position as two numbers, across and down the picture the phone shows; the builder picks the exact format.
- Decision (2026-12-05): The Mac also sends positions outside the picture, as numbers below 0 or above 1, so the phone can tell the pointer has left the picture it shows.
- Decision (2026-12-05): No person takes part; the local simulator check, the GitHub simulator check and a SidecarKit test cover every row (initiative Decision of 2026-12-05, "No story needs a person").
- Decision (2026-12-05): No check uses the real iPhone. The rows that ran on the real iPhone through `DeviceCheck/run.py` run instead on the iPhone Duo simulator on this Mac, connected to the real Mac app (initiative Decision of 2026-12-05, "no check uses the real iPhone"). Nothing in this story needs the USB cable, the microphone, the speaker or the hinge sensor.
- UNVERIFIED: that the simulator's phone app can pair with and connect to the real Mac app on the same Mac (initiative Notes). If no earlier story has proved and set this up, this story does, before its own rows.
- Assumption: the Mac script moves the pointer by warping it (`CGWarpMouseCursorPosition`), which needs no permission, so the Mac app picks up pointer moves from any source, not only from mouse events. If the builder posts mouse events instead, the script needs the Accessibility permission for the terminal it runs in, and without it the row is skipped, which does not count as passed.
- Assumption: the local simulator check starts the Mac app and the simulator itself; opening them is how the check starts, not a check a person performs.
