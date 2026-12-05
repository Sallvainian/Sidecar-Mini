---
type: epic
title: "The phone picks All Displays, Built-in Display or External Display"
parent: "initiative-duobook-parity"
covers: ["CAP-4"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-laptop-deck"]
refined: false
risk: high
---

# The phone picks All Displays, Built-in Display or External Display

## Description

The Displays button opens a sheet with previews of the three choices; Built-in mirrors the main screen (the Mac menu's existing Mirror choice), External is today's extra screen, and All Displays shows every screen.

## Outcome

The user chooses from the phone what the phone shows.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- Each choice in the sheet changes what the phone shows within two seconds.
- In All Displays, a tap lands on the screen it was made on.
- The sheet and the Mac menu always agree on the current choice.

## Boundaries

- Touch point: the Displays button comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Non-goal: arranging displays, which the existing Arrange Displays window does.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-4) and Notes
