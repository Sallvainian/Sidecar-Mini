---
id: 2
type: story
title: "The Mac's Away from Home page shows its Tailscale address"
parent: epic-away-from-home
covers: [E11-REQ-07, E11-REQ-08, E11-REQ-10]
invariants: [INV-3]
context: [Host/HostController.swift, Host/HostApp.swift, _bmad-output/initiative-duobook-parity/duobook-mac-window.md]
after: ['9.1', 1]
refined: true
hitl: false
risk: low
---

# The Mac's Away from Home page shows its Tailscale address

## Description

The Away from Home page that epic-mac-window's story 1 adds shows the Mac's Tailscale address, or says Tailscale is not connected on this Mac, and Overview gains the Away from Home tile, using story 1's rule for telling a Tailscale address apart. SidecarKit tests prove the address rule and wording; the page itself is left for the user to try.

## Requirements

- **E11-REQ-07 — Mac shows its address:** WHILE Tailscale is connected on the Mac, the Away from Home page shall show the Mac's Tailscale address.
- **E11-REQ-07 — Same address as Tailscale:** The Away from Home page shall show the same IPv4 address the Tailscale app shows for this Mac.
- **E11-REQ-08 — Tailscale off on the Mac:** IF the Mac has no Tailscale address, THEN the Away from Home page shall say Tailscale is not connected on this Mac.
- **E11-REQ-10 — Tile connected:** WHILE Tailscale is connected on the Mac, the Overview page's Away from Home tile shall say Tailscale is connected.
- **E11-REQ-10 — Tile not connected:** IF the Mac has no Tailscale address, THEN the Overview page's Away from Home tile shall say Tailscale is not connected.

## Invariants & Boundaries

- Binding invariants: `INV-3` (private API) — the address is read without undeclared private Apple interfaces.
- Must not change: the window's frame, sidebar and other pages (epic-mac-window), and the Same Wi-Fi tile.

## Verification

No check needs a person and no check uses the user's Mac. Mechanisms: the SidecarKit tests (`swift test`) and the Mac compile check. This story puts the address-picking rule and the page and tile wording in SidecarKit so `swift test` proves them; `Host/` only reads the Mac's network addresses and shows the result.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E11-REQ-07, E11-REQ-08, E11-REQ-10 | The address-picking rule given network addresses: one IPv4 in 100.64.0.0/10; only a Tailscale IPv6; a 100.x address outside the range; none | The IPv4 address with "connected" for the first; "Tailscale is not connected on this Mac" for the page and "not connected" for the tile otherwise | Automated test (`swift test`) |
| E11-REQ-07, E11-REQ-08, E11-REQ-10 | The Mac app with the page and tile | Builds | Compile check (Mac) |

### Untested: the user tries this himself

- E11-REQ-07, E11-REQ-10: with Tailscale connected, the Away from Home page shows the same address the Tailscale app shows for this Mac, and the Overview tile says connected.
- E11-REQ-08, E11-REQ-10: with Tailscale quit, the page says Tailscale is not connected on this Mac and the tile says not connected.

Verify: `swift test` passes the address-picking and wording rule for a Tailscale IPv4, a Tailscale IPv6 only, an address outside the range and no address, and the Mac compile check builds. The page and tile on the real Mac are untested; the user tries them himself.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-away-from-home/epic-away-from-home.md, sections Requirements and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md (Away from Home row)
- sibling — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md (story 1 adds the empty page)

## Notes

- Decision (2026-12-05): Story approved by the user.
- Decision (2026-12-05): No separate design pass for this epic; the page's frame follows epic-mac-window's design (user).
- Decision (2026-12-05): Overview's Away from Home tile lives in this story (user).
- Decision (2026-12-05): Waits on story 9.1 for the empty page and on story 1 for the rule that tells a Tailscale address apart (user approved).
- Decision (2026-12-05): No check needs a person; hitl is false. The two checks by hand on the real Mac became `swift test` plus a scripted check on the Mac, with `tailscale ip -4` standing in for reading the Tailscale app and `tailscale down` for quitting it (initiative Notes, Decision "No story needs a person"). Its scripted Mac check is replaced by the next Decision.
- Decision (2026-12-05): No test uses the user's Mac. The scripted Mac rows are deleted; the address rule and wording move into SidecarKit for `swift test`, and the real page and tile are listed under "Untested: the user tries this himself". hitl stays false (initiative Notes, Decision "no test uses the user's Mac", 2026-12-05).
