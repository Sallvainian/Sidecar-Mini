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

Tapping a grey tile makes the Mac show that desktop on the phone's screen, and a switch that fails leaves the strip telling the truth. It uses story 1's desktop list, whose change reports move the pill. No person checks it: the simulator check proves the tap and the failed-switch rule against a stand-in Mac, and the device check proves the switch on the real Mac and iPhone, because the simulator cannot change Mac desktops.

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
- Must not change: the device check leaves the Mac's desktops, wallpapers and keyboard shortcuts as it found them.

## Verification

Every check runs without a person. "Device check" means `DeviceCheck/run.py` on the real Mac and iPhone: `PhoneUITests` taps and reads the phone app while the script sets up the Mac and reads the Mac app's log. "Simulator check" means `PhoneSimTests` against the stand-in Mac, run by GitHub on every change.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-15 | The script sets 9 desktops on the phone's screen, each with its own plain-colour wallpaper, desktop 6 current; `PhoneUITests` taps `desktop-9` | The Mac app's log shows the request arrive and a list with desktop 9 current sent within 1 s; `desktop-9` reads "Desktop 9, current" and lies inside the strip; the screenshot of the Mac picture on the phone shows desktop 9's wallpaper colour | Device check |
| E02-REQ-15 | Desktop 9 current; tap `desktop-1` | The same three readings for desktop 1, within 1 s by the Mac's log | Device check |
| E02-REQ-15 | The script makes a TextEdit window full screen on the phone's screen; tap `desktop-2` | `desktop-2` reads "Desktop 2, current"; the phone's picture shows desktop 2's wallpaper colour | Device check |
| E02-REQ-17 | Stand-in Mac ignores the request for desktop 3 and keeps reporting desktop 2 current | `desktop-2` stays "current"; `desktop-3` stays plain | Simulator check |
| E02-REQ-17 (real Mac) | The script turns off the Control-arrow desktop shortcuts, taps a grey tile, then turns them back on | The current label stays on the desktop the Mac's log reports. UNVERIFIED that the setting takes effect without logging out; if it does not, the step reports SKIP and the simulator row above stands alone | Device check |
| E02-REQ-16, E02-REQ-19 | Simulator check taps `desktop-3`, then the pill | Stand-in Mac records one request for desktop 3, then none | Simulator check on GitHub |
| Control-arrow on the Mac kept | After the taps, the script presses Control-Right on the Mac | The current label moves one desktop right | Device check |
| INV-1 | New desktop-request message | SidecarKit tests encode and decode it; existing codes unchanged | `swift test` |

Verify: The device check sets 9 desktops by script and taps desktop 9 in the strip; within 1 s the Mac's log shows the switch, the strip reads "Desktop 9, current", and the phone's picture shows desktop 9's wallpaper colour.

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
- Decision (2026-12-05): No person checks this story; hitl is false and every check above is automated (initiative Notes, Decision 2026-12-05 "No story needs a person"). The wallpaper colour on the phone's screenshot stands in for a person seeing which desktop the phone shows.
- Assumption: The device check's terminal already has the Accessibility permission the existing typing steps need; the scripted key presses and settings changes need it too.
