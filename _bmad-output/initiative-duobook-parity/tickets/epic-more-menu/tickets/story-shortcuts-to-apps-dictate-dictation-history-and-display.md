---
id: 4
type: story
title: "Shortcuts to Apps, Dictate, Dictation History and Display"
parent: epic-more-menu
covers: [E08-REQ-03, E08-REQ-04, E08-REQ-05, E08-REQ-06, E08-REQ-07, E08-REQ-23]
invariants: []
context: [_bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/ux-epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/more-panel.png, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/folded-flat.png, Phone/PhoneApp.swift, Phone/InputDeck.swift, PhoneSimTests/SimulatorCheckUITests.swift]
after: [3, 'epic-app-launcher', 'epic-dictation', 'epic-display-choice']
refined: true
hitl: false
risk: low
---

# Shortcuts to Apps, Dictate, Dictation History and Display

## Description

The More panel's Apps, Dictate, Dictation History and Display tiles turn on and open the app launcher, dictation, its history and the Displays sheet that their own epics built, in laptop mode and from the floating … when folded or flat. Phone app only, no new message; the GitHub simulator check proves it with no person.

## Requirements

- **E08-REQ-03 — Apps:** WHEN the user taps Apps, the phone app shall close the panel and open the app launcher sheet.
- **E08-REQ-03 — Apps button on:** WHILE the launcher sheet opened from the More panel shows, the phone app shall show the deck's Apps button on.
- **E08-REQ-04 — Dictate:** WHEN the user taps Dictate, the phone app shall close the panel and start dictation as the Microphone button does.
- **E08-REQ-04 — Dictate stops:** WHEN the user taps Dictate while dictation listens, the phone app shall stop dictation.
- **E08-REQ-04 — Dictate on:** WHILE dictation listens, the phone app shall show the Dictate tile on and report it selected.
- **E08-REQ-05 — Dictation History:** WHEN the user taps Dictation History, the phone app shall close the panel and open the dictation history.
- **E08-REQ-06 — Display:** WHEN the user taps Display, the phone app shall close the panel and open the Displays sheet.
- **E08-REQ-06 — Displays button on:** WHILE the Displays sheet opened from the More panel shows, the phone app shall show the deck's Displays button on.
- **E08-REQ-07 — Built:** The More panel shall show the Apps, Dictate, Dictation History and Display tiles not "off" while connected.
- **E08-REQ-07 — History offline:** WHILE the phone is not connected, the More panel shall keep the Dictation History tile usable.
- **E08-REQ-07 — Others offline:** WHILE the phone is not connected, the More panel shall show Apps, Dictate and Display "off".
- **E08-REQ-03, E08-REQ-05, E08-REQ-06 — Folded or flat:** WHILE the deck is hidden, the phone app shall open these sheets over the Mac picture.
- **E08-REQ-04 — Folded words bubble:** WHILE the deck is hidden and dictation listens, the phone app shall show epic-dictation's words bubble at the bottom of the Mac picture.
- **E08-REQ-23 — Simulator check:** The GitHub simulator check shall cover each of the four tiles in laptop mode and Display from the floating … when flat.

## Invariants & Boundaries

- Binding invariants: none; this story adds no message and changes only the phone app.
- Must not change: what the launcher, dictation, its history and the Displays sheet do once open (their own epics); the deck's Apps, Microphone and Displays buttons.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E08-REQ-03 | Laptop layout "On"; tap `deck-more`, then `more-apps` | `more-panel` gone; `launcher-sheet` shows; `deck-apps` reports selected | GitHub simulator check (stand-in Mac) |
| E08-REQ-04 | Microphone and speech permission granted with `xcrun simctl privacy`; tap `more-dictate`; reopen More and tap `more-dictate` again | Panel gone; `deck-mic` reports selected (epic-dictation's stand-in recogniser listening); in the reopened panel `more-dictate` reports selected; the second tap leaves `deck-mic` not selected | GitHub simulator check |
| E08-REQ-05 | Tap `more-history` | Panel gone; the dictation history sheet shows, found by the identifier epic-dictation gives it | GitHub simulator check |
| E08-REQ-06 | Tap `more-display` | Panel gone; the Displays sheet shows (its `displays-all` row exists); `deck-displays` reports selected | GitHub simulator check |
| E08-REQ-07 | Stand-in Mac stopped; open More | `more-history` enabled; `more-apps`, `more-dictate`, `more-display` not enabled | GitHub simulator check |
| E08-REQ-03..06 (folded or flat) | AXe lays the simulator flat (`axe hinge set 180 --udid <UDID>`) with Laptop layout "Auto"; tap `picture-more`, then `more-display`; repeat with `more-dictate` | The Displays sheet shows over the picture; dictation's words bubble sits at the bottom of the picture | GitHub simulator check, folded with AXe |

Verify: The GitHub simulator check opens the More panel and, from each of the four tiles, finds the launcher sheet, dictation listening, the dictation history and the Displays sheet, and with the simulator laid flat by AXe opens the Displays sheet from the floating …. What each sheet then does on the Mac is proven by its own epic's checks.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#what-a-tap-on-each-item-does
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#tile-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#folded-and-flat
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#checks-for-every-control
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/more-panel.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/folded-flat.png

## Notes

- Decision (2026-12-05): hitl = false; no test uses the user's Mac (initiative Notes, Decision of 2026-12-05 that replaces every local check on this Mac). The only checks are SidecarKit `swift test`, the compile checks and the GitHub simulator check against the stand-in Mac; nothing drives the real Mac app, its pointer, keys, windows, clipboard or settings, and the simulator never connects to the real Mac app. What only the real Mac shows is listed under "Untested: the user tries this himself".
- Decision (2026-12-05): The simulator check folds with AXe (`axe hinge set <angle> --udid <UDID>`) and makes exact-point taps with AXe (`axe tap -x <x> -y <y> --udid <UDID>`); laptop deck story 1.1 makes the switch away from `PhoneSimTests/SimulatorHinge.swift` (initiative Notes).
- Dictate uses epic-dictation's stand-in recogniser in the simulator check, so no microphone is needed; the real microphone is not used by this story.
- Defaults taken by the product owner (low stakes): the history sheet's identifier is whatever epic-dictation gives it; if it has none, this story adds one.
- Files to touch (expected): `Phone/InputDeck.swift` and `Phone/PhoneApp.swift` (turn the four tiles on and route them), `PhoneSimTests/SimulatorCheckUITests.swift`.
- Risk low: it only routes taps to screens other epics built and checked.
