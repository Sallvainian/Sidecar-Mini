---
type: epic
title: "The phone reaches the Mac over Tailscale"
parent: "initiative-duobook-parity"
covers: ["CAP-11"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-mac-window"]
refined: false
risk: medium
---

# The phone reaches the Mac over Tailscale

## Description

The user enters the Mac's Tailscale name or address on the phone once, and the phone connects through Tailscale from any network with the existing security key.

## Outcome

The user uses the Mac from the iPhone Duo away from home.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- From a different network, with Tailscale on both devices, the phone connects to the Mac and streams.
- The Away from Home page shows the Mac's Tailscale address.
- Without the security key the connection is refused, as on Wi-Fi.

## Boundaries

- Non-goal: a relay server, router port forwarding or iCloud lookup (user decision 2026-12-05).

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-11) and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
