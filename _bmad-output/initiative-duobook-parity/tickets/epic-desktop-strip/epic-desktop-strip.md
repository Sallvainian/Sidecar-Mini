---
type: epic
title: "The desktop strip shows and switches the phone screen's desktops"
parent: "initiative-duobook-parity"
covers: ["CAP-3"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-laptop-deck"]
refined: false
risk: high
---

# The desktop strip shows and switches the phone screen's desktops

## Description

The strip lists the desktops of the screen the phone shows, marks the current one, and switches desktop when one is tapped (local/duobook-findings.md: private CGSCopyManagedDisplaySpaces, then Control-Left/Right).

## Outcome

The user sees and changes the Mac desktop shown on the phone with one tap.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- The strip shows as many tiles as the phone screen has desktops, styled as mockups/desktop-styles.png option 3, with the current one labelled.
- Tapping a tile shows that desktop on the phone within a second.
- Adding, removing or switching desktops on the Mac updates the strip.
- Private Apple functions used are confirmed present at runtime (INV-3).

## Notes

- Assumption: In All Displays, the strip shows the desktops of the screen the pointer is on.

## Boundaries

- Touch point: the desktop strip slot in every layout comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Non-goal: full-screen app spaces, which the user did not ask for.

## References

- design — _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png (option 3)
- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-3) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
