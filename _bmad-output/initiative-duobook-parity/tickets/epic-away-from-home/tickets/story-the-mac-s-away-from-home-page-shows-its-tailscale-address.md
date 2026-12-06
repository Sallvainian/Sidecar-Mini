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
hitl: true
risk: low
---

# The Mac's Away from Home page shows its Tailscale address

## Description

The Away from Home page that epic-mac-window's story 1 adds shows the Mac's Tailscale address, or says Tailscale is not connected on this Mac, and Overview gains the Away from Home tile, using story 1's rule for telling a Tailscale address apart. The user checks it on the real Mac with Tailscale on, then with Tailscale quit.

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

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E11-REQ-07, E11-REQ-10 | Tailscale on the Mac connected; open the window | Away from Home shows the address the Tailscale app shows; the Overview tile says connected | Person, real Mac |
| E11-REQ-08, E11-REQ-10 | Quit Tailscale on the Mac; open the window | Away from Home says Tailscale is not connected on this Mac; the tile says not connected | Person, real Mac |

Verify: With Tailscale on, the page shows the same address as the Tailscale app on the Mac and the Overview tile says connected; with Tailscale quit, both say Tailscale is not connected.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-away-from-home/epic-away-from-home.md, sections Requirements and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md (Away from Home row)
- sibling — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md (story 1 adds the empty page)

## Notes

- Decision (2026-12-05): Story approved by the user.
- Decision (2026-12-05): No separate design pass for this epic; the page's frame follows epic-mac-window's design (user).
- Decision (2026-12-05): Overview's Away from Home tile lives in this story (user).
- Decision (2026-12-05): Waits on story 9.1 for the empty page and on story 1 for the rule that tells a Tailscale address apart (user approved).
