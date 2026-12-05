---
type: epic
title: "The phone opens Mac apps from a launcher"
parent: "initiative-duobook-parity"
covers: ["CAP-6"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-laptop-deck"]
refined: false
risk: medium
---

# The phone opens Mac apps from a launcher

## Description

The Apps button opens a sheet listing the Mac's apps with icons, a search field, an editable My Apps section and All Apps; tapping an app opens it on the screen the phone shows.

## Outcome

The user starts any Mac app from the phone.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- The sheet lists every app in the Mac's Applications folders with its icon.
- Search narrows the list as the user types.
- My Apps keeps the user's edits after the app restarts.
- A tapped app opens, or comes forward, on the screen the phone shows.

## Boundaries

- Touch point: the Apps button comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Non-goal: quitting or hiding apps.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-6) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
