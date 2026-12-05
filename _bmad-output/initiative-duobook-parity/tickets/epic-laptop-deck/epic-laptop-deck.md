---
type: epic
title: "The laptop deck has three layouts with all of DuoBook's buttons"
parent: "initiative-duobook-parity"
covers: ["CAP-1"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: []
refined: false
risk: medium
---

# The laptop deck has three layouts with all of DuoBook's buttons

## Description

Layouts A, B and C from mockups/final-layouts.png, picked in the "…" menu with preview pictures; the keyboard button, the Extra keys button and its keys, the Zoom magnifier's pop-out, and the optional three-finger Undo and Redo swipe.

## Outcome

The user types and points on the bent iPhone Duo with every DuoBook button in reach, in the layout they pick.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- Each of layouts A, B and C matches mockups/final-layouts.png on the iPhone Duo, and the "…" menu switches between them showing mockups/previews/.
- The keyboard has no "Trackpad" key, and the Emoji, esc and tab buttons act on the Mac.
- The keyboard button swaps the keyboard for the big trackpad and back in every layout.
- Undo, Redo, Copy, Paste, volume down and volume up from the Extra keys button act on the Mac.
- With the setting on, a three-finger swipe left undoes and right redoes on the Mac; with it off, nothing happens.
- The simulator check on GitHub covers each layout, the layout picker and the Extra keys.

## Boundaries

- Touch point: Apps, Microphone, Displays, desktops and the Zoom buttons' actions; owners: epic-app-launcher, epic-dictation, epic-display-choice, epic-desktop-strip, epic-picture-zoom. This epic draws them and leaves each a slot its owner wires.
- Touch point: the "…" menu's other items; owner: epic-more-menu, which keeps the layout picker this epic adds.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-1) and Notes
- design — _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/
- design — _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png (option 3)
