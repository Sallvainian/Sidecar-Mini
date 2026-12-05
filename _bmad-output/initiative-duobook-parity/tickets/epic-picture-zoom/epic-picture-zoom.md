---
type: epic
title: "Zoom in and zoom out magnify the picture on the phone"
parent: "initiative-duobook-parity"
covers: ["CAP-5"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-laptop-deck", "epic-display-choice"]
refined: false
risk: low
---

# Zoom in and zoom out magnify the picture on the phone

## Description

The magnifier's zoom in and zoom out step the picture through 1x, 1.5x, 2x, 3x and 4x on the phone, as DuoBook does (local/duobook-findings.md); the Mac does not change.

## Outcome

The user enlarges small Mac text on the phone without changing the Mac.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- Each press steps the zoom one level, up to 4x and back to 1x.
- Taps and the trackpad still hit the right place while zoomed.
- The zoomed picture follows the pointer so it never leaves the view.

## Boundaries

- Touch point: the Zoom magnifier and its pop-out comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Touch point: tap positions on the Mac follow epic-display-choice's mapping for All Displays.
- Non-goal: changing the Mac display's resolution.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-5) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
