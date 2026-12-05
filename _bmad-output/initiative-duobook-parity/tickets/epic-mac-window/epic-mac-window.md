---
type: epic
title: "The Mac app has a window with Overview, iPhones and General"
parent: "initiative-duobook-parity"
covers: ["CAP-9"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-mac-sound"]
refined: false
risk: low
---

# The Mac app has a window with Overview, iPhones and General

## Description

A window with a sidebar like DuoBook's (duobook-mac-window.md): Overview, iPhones with Remove, and General with Keep Mac awake, Open at login, Show in menu bar, Show in Dock, Permissions, About with Copy Diagnostics, and Quit; it takes over the switches earlier epics put in the menu, and adds empty Screen & Privacy and Away from Home pages that epic-screen-privacy and epic-away-from-home fill.

## Outcome

The user manages Sidecar Mini on the Mac from a window instead of only a menu.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- Overview, iPhones and General show the items duobook-mac-window.md lists for them, with working controls; Overview's Away from Home tile reports Tailscale, not router forwarding or a relay.
- Removing an iPhone stops it connecting until it pairs again.
- Copy Diagnostics puts a summary on the clipboard with no passwords or screen contents.
- The Share sound switch appears under Screen & Privacy.

## Boundaries

- Non-goal: Check for Updates, owned by epic-releases.
- Non-goal: router forwarding, relay server and iCloud lookup from DuoBook's window (initiative Boundaries).

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-9) and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
