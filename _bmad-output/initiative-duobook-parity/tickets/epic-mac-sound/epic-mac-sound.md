---
type: epic
title: "Mac sound plays on the phone"
parent: "initiative-duobook-parity"
covers: ["CAP-2"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-desktop-strip"]
refined: false
risk: medium
---

# Mac sound plays on the phone

## Description

The Mac sends its sound with the picture and the phone plays it, while the Mac keeps playing; a Share sound switch turns it off.

## Outcome

The user hears the Mac's sound from the iPhone Duo.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- A video playing on the Mac is heard from the phone in step with the picture, over USB and Wi-Fi.
- The Mac keeps playing its sound.
- Turning Share sound off stops the phone's sound within a second.
- The phone stays connected in the background with the existing background audio intact.

## Boundaries

- Non-goal: silencing the Mac while the phone plays (user decision 2026-12-05).
- Touch point: this epic changes the incoming-message handling in PhoneApp.swift and HostController.swift after epic-desktop-strip does.
- Touch point: the Share sound switch starts in the Mac menu; epic-mac-window moves it into Screen & Privacy.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-2) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
