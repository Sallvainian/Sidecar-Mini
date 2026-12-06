---
id: 2
type: story
title: "Extra keys, the Zoom pop-out and the three-finger swipe on layout A"
parent: epic-laptop-deck
covers: [E01-REQ-14, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-20, E01-REQ-21, E01-REQ-22, E01-REQ-23, E01-REQ-24, E01-REQ-25, E01-REQ-32, E01-REQ-33, E01-REQ-34, E01-REQ-35, E01-REQ-36]
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png, DeviceCheck/run.py, DeviceCheck/probe.swift, PhoneUITests/DeviceCheckUITests.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift]
after: [1]
refined: true
hitl: false
risk: medium
---

# Extra keys, the Zoom pop-out and the three-finger swipe on layout A

## Description

On story 1's layout A, the Extra keys send Undo, Redo, Copy, Paste and the volume keys to the Mac, the Zoom button opens and closes its pair, and the optional three-finger swipe sends Undo and Redo, with its switch added to story 1's More panel. At the end the local simulator check on this Mac (the iPhone Duo simulator connected to the real Mac app) proves the extra keys and the volume keys on the real Mac; no step needs a person. The swipe is built but deliberately untested.

## Requirements

- **E01-REQ-16 — Buttons wired:** The Extra keys and Zoom buttons shall respond to touches instead of showing "off".
- **E01-REQ-16 — Zoom pair off:** The zoom out and zoom in buttons shall show "off" until epic-picture-zoom wires them.
- **E01-REQ-19 — Extra keys open:** WHEN the user taps Extra keys, the button row shall show Undo, Redo, Copy, Paste, volume down and volume up in the desktop space.
- **E01-REQ-19 — Extra keys close:** WHEN the user taps Extra keys while the six keys show, the button row shall hide them.
- **E01-REQ-19 — Other touches keep them:** WHEN a finger touches anything other than the Extra keys button, the phone app shall keep the six keys showing.
- **E01-REQ-18 — Desktops move down:** WHILE the six keys show, the deck shall place the empty desktop space at the top of the trackpad.
- **E01-REQ-20 — Undo:** WHEN a finger touches Undo, the phone app shall send ⌘Z to the Mac.
- **E01-REQ-20 — Redo:** WHEN a finger touches Redo, the phone app shall send ⇧⌘Z to the Mac.
- **E01-REQ-20 — Copy:** WHEN a finger touches Copy, the phone app shall send ⌘C to the Mac.
- **E01-REQ-20 — Paste:** WHEN a finger touches Paste, the phone app shall send ⌘V to the Mac.
- **E01-REQ-20 — Volume down:** WHEN a finger touches volume down, the Mac shall lower its sound volume by one step.
- **E01-REQ-20 — Volume up:** WHEN a finger touches volume up, the Mac shall raise its sound volume by one step.
- **E01-REQ-20 — Latch ignored and kept:** WHEN a finger touches an extra key, the phone app shall send it without a latched modifier and keep that latch.
- **E01-REQ-14 — Repeat:** WHILE a finger stays on Undo, Redo, volume down or volume up, the phone app shall repeat it after 0.45 s, 25 times a second.
- **E01-REQ-14 — Copy and Paste once:** WHILE a finger stays on Copy or Paste, the phone app shall send it only once.
- **E01-REQ-17 — Extra keys button on:** WHILE the six keys show, the phone app shall show the Extra keys button in system blue.
- **E01-REQ-17 — Zoom button on:** WHILE the Zoom pop-out is open, the phone app shall show the Zoom button in system blue.
- **E01-REQ-21 — Kept through changes:** The phone app shall keep the six keys showing when the keyboard hides or shows and when the deck goes away and returns.
- **E01-REQ-22 — Closed at launch:** WHEN the app opens, the phone app shall show the six extra keys hidden.
- **E01-REQ-23 — Zoom opens:** WHEN the user taps Zoom, the phone app shall open the zoom out and zoom in pair directly left of it, covering Emoji and Displays.
- **E01-REQ-23 — Zoom closes:** WHEN the user taps Zoom while the pair is open, the phone app shall close the pair.
- **E01-REQ-23 — Touches on the pair:** WHEN a finger touches zoom out or zoom in, the phone app shall keep the pair open.
- **E01-REQ-24 — Outside touch closes:** WHEN a finger touches anything outside the open pair and the Zoom button, the phone app shall close the pair.
- **E01-REQ-24 — Outside touch still works:** WHEN a touch closes the pair, the phone app shall still deliver that touch to the key, button or trackpad it landed on.
- **E01-REQ-25 — Closes on change:** WHEN Extra keys opens, the keyboard hides or shows, or the deck goes away, the phone app shall close the Zoom pair.
- **E01-REQ-32 — Swipe switch:** The More panel shall show the switch "Three-finger swipe for Undo and Redo" below the layout pictures, off by default.
- **E01-REQ-32 — Swipe left:** WHILE the swipe switch is on, the phone app shall send ⌘Z for a three-finger slide left on the small or big trackpad.
- **E01-REQ-32 — Swipe right:** WHILE the swipe switch is on, the phone app shall send ⇧⌘Z for a three-finger slide right on the small or big trackpad.
- **E01-REQ-33 — Swipe word:** WHEN a three-finger swipe sends Undo or Redo, the trackpad shall show "Undo" or "Redo" with its arrow in its middle for 0.6 s.
- **E01-REQ-33 — Swipe vibration:** WHEN a three-finger swipe sends Undo or Redo, the phone shall give a light vibration.
- **E01-REQ-34 — Swipe off:** WHILE the swipe switch is off, the phone app shall send nothing for a three-finger slide on the trackpad.
- **E01-REQ-35 — Labels and identifiers:** The Extra keys, the six keys, Zoom, the zoom pair and the swipe switch shall carry the labels and identifiers in EXPERIENCE.md, Accessibility Floor.
- **E01-REQ-36 — Simulator check:** The GitHub simulator check shall cover each extra key's shortcut reaching the stand-in Mac, Extra keys opening and closing, and the Zoom pair's closing rules.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate), `INV-3` (Private API).
- If the volume keys need a new message, it takes the next free `MessageType` code (INV-1). An older Mac skips message types it doesn't know, so a new message alone doesn't require raising the version number (INV-2); the build confirms this.
- Any Mac-side way of changing the volume uses only functions confirmed present at runtime (INV-3).
- Must not change: two-finger scroll and right-click on the trackpad, the three-finger tap on the Mac picture, and story 1's keys and buttons.
- Out of this story: what zoom out and zoom in do (epic-picture-zoom); placing Extra keys and the Zoom pair in layouts B and C, and their behaviour on a layout change (story 3).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-19, -17, -18 | Tap `deck-extra`, then tap it again | Six keys replace the desktop space, button blue; then they hide | Simulator check on GitHub |
| E01-REQ-20 | Latch ⌘, then tap each of Undo, Redo, Copy, Paste | Stand-in Mac gets ⌘Z, ⇧⌘Z, ⌘C, ⌘V with nothing extra; ⌘ still latched | Simulator check on GitHub |
| E01-REQ-14 | Hold Undo 1 s; hold Copy 1 s | Undo repeats; Copy arrives once | Simulator check on GitHub |
| E01-REQ-19, -21, -22 | Keys open: type a letter, hide the keyboard, show it; restart the app | Keys stay open throughout; closed after restart | Simulator check on GitHub |
| E01-REQ-23, -24, -25 | Open Zoom; tap zoom in; tap key h; open Zoom, tap Extra keys | Pair stays after zoom in; h closes it and h reaches the Mac; Extra keys closes it | Simulator check on GitHub |
| E01-REQ-32, -34 | Fresh install, open More | Swipe switch shows, off | Simulator check on GitHub |
| Pairing (initiative Notes) | The local simulator check launches the phone app in the iPhone Duo simulator with the real Mac app's key in `SIDECAR_TEST_MAC_KEY` and taps the Mac in the list | Within 30 s the Mac app's log names a Wi-Fi connection and a virtual display, and the phone shows the Mac picture; every later row on this Mac depends on this one | Local simulator check on this Mac |
| E01-REQ-20 | iPhone Duo simulator on this Mac, connected to the real Mac app: tap `extra-volume-up`, then `extra-volume-down` | A script reads the Mac's output volume (`osascript`, output volume of the volume settings) before and after each tap: it rises one step, then falls back; the script then restores the starting volume. An output with no volume control fails the step | Local simulator check on this Mac plus scripted check on the Mac |
| E01-REQ-20 | Simulator connected to the real Mac app: latch ⌘, tap `extra-copy`, then `extra-paste` | The Mac's recording window (`DeviceCheck/probe.swift`) logs ⌘C (key code 8) and ⌘V (key code 9) from the Mac app with ⌘ alone. Stand-in: whether a Mac app then copies and pastes is macOS's work and is not checked | Local simulator check on this Mac |

Verify: On this Mac, the iPhone Duo simulator connected to the real Mac app (driven by the simulator test runner and AXe, watched by `DeviceCheck/run.py`) taps Copy and Paste and the Mac's recording window logs ⌘C and ⌘V with ⌘ alone; and taps volume up and down and a script reads the Mac's output volume rise one step and fall back. The three-finger swipe is not checked (Decision below). Stand-in: the shortcut arriving stands in for a Mac app pasting, which is not checked.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/epic-laptop-deck.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#extra-keys
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#three-finger-swipe
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#every-deck-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor

## Notes

- Assumption: The Mac does not change its volume from the existing key message; volume needs a Mac app change. UNVERIFIED; the build checks this first.
- Decision (2026-12-05): The three-finger swipe (E01-REQ-32, -33, -34) is built but deliberately untested: no simulator, device or SidecarKit check performs or classifies a three-finger slide, and no requirement exists only to make it testable. Its behaviour requirements stay (user, via the coordinator: confident it won't break).
- Decision (2026-12-05): The swipe switch keeps its setting when the app restarts (user).
- Assumption: The swipe switch starts off; Extra keys start hidden; Copy and Paste do not repeat (EXPERIENCE.md, open to change by the user).
- Decision (2026-12-05): No step needs a person; the local simulator check and a script on the Mac replace the user's tries of the volume keys and Copy and Paste (initiative Notes: no story may need a person).
- Decision (2026-12-05): No check uses the real iPhone. What the device check did on the real phone now runs as the local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac, driven by the simulator test runner and AXe, with `DeviceCheck/run.py` and its recording window watching the Mac. It runs on this Mac, not GitHub, because it needs the real Mac app and its Screen Recording permission. The simulator has no USB cable, so no check uses the cable or the "ignore the cable" setting; Wi-Fi carries the same messages (initiative Notes, Decision 2026-12-05: no check uses the real iPhone).
- Decision (2026-12-05): Pairing in the local simulator check: the simulator has no iCloud Keychain, so the check launches the phone app with the real Mac app's key in `SIDECAR_TEST_MAC_KEY`, the simulator-only launch key the phone app already accepts (`Phone/PhoneApp.swift`, used today by `PhoneSimTests/StandInMac.swift`). How the check gets that key from the Mac app is the builder's call, for example a test-only export from the Mac app. UNVERIFIED that the simulator app then connects to the real Mac app on the same Mac; if no earlier story has proven it, this story proves it first (initiative Notes).
- The local simulator check's key steps need the Accessibility permission for the terminal that runs it, granted once on the Mac; without it they are skipped, and a skip counts as failed for this story.
- The simulator check runs on GitHub, not on the user's Mac (user, 2026-12-05).
- Risk medium: the volume keys may need a change in the Mac app, which only the local simulator check against the real Mac app can check.
