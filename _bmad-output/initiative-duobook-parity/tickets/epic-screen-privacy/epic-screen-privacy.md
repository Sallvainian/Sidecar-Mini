---
type: epic
title: "Screen & Privacy: cover the Mac, lock screen on iPhone, share clipboard"
parent: "initiative-duobook-parity"
covers: ["CAP-10"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-mac-window", "epic-more-menu"]
refined: false
risk: high
---

# Screen & Privacy: cover the Mac, lock screen on iPhone, share clipboard

## Description

Cover this Mac's screen keeps it dark while the phone controls it and locks the Mac after disconnecting; Show the lock screen on iPhone lets the user unlock from the phone; Share clipboard copies on one and pastes on the other.

## Outcome

The user works from the phone without the Mac's screen showing to anyone nearby.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- With Cover on, the Mac screen stays dark while the phone sees and controls everything, and the Mac is locked after disconnect.
- With the lock screen setting on, a locked Mac shows its lock screen on the phone and accepts the password typed there.
- Text copied on either device pastes on the other.
- Each setting sits on the Screen & Privacy page.

## Boundaries

- Touch point: Share clipboard reuses the clipboard message epic-more-menu adds.
- Non-goal: hiding notifications or individual windows.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-10) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
