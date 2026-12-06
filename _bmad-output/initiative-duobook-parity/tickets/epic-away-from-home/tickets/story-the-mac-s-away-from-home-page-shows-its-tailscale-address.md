---
id: 2
type: story
title: "The Mac's Away from Home page shows its Tailscale address"
parent: epic-away-from-home
covers: [E11-REQ-07, E11-REQ-08, E11-REQ-10]
invariants: [INV-3]
context: [Host/HostController.swift, Host/HostApp.swift, _bmad-output/initiative-duobook-parity/duobook-mac-window.md, DeviceCheck/run.py]
after: ['9.1', 1]
refined: true
hitl: false
risk: low
---

# The Mac's Away from Home page shows its Tailscale address

## Description

The Away from Home page that epic-mac-window's story 1 adds shows the Mac's Tailscale address, or says Tailscale is not connected on this Mac, and Overview gains the Away from Home tile, using story 1's rule for telling a Tailscale address apart. A scripted check on the real Mac reads the page with Tailscale on, then with Tailscale down.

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

No check needs a person. Two mechanisms: the SidecarKit tests (`swift test`) and a scripted check on the real Mac, kept in `DeviceCheck/` beside `run.py`. The script uses `osascript` with System Events to open the window and read the page's and tile's text, which needs the Accessibility permission the device check's typing steps already use, and Tailscale's command-line tool to read and change Tailscale's state.

Stand-ins: the script compares the page with `tailscale ip -4`, which reports the same address the Tailscale app shows; it runs `tailscale down` in place of quitting the Tailscale app, since both leave the Mac without a Tailscale address. `tailscale down` briefly cuts every Tailscale connection, so the script runs from a session on the Mac itself, never over Tailscale.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E11-REQ-07, E11-REQ-08, E11-REQ-10 | The address-picking rule given interface addresses: one IPv4 in 100.64.0.0/10, only a Tailscale IPv6, a 100.x address outside the range, none | The page and tile wording: the IPv4 address and "connected" for the first; "not connected on this Mac" and "not connected" otherwise | Automated test (`swift test`) |
| E11-REQ-07, E11-REQ-10 | Tailscale connected on the Mac; the script opens the window and reads Away from Home, then Overview | The page's address equals `tailscale ip -4`; the tile's text says connected | Scripted check on the Mac |
| E11-REQ-08, E11-REQ-10 (stand-in) | The script runs `tailscale down`, reopens the window and reads both pages, then runs `tailscale up`, even after a failure | Away from Home says Tailscale is not connected on this Mac; the tile says not connected; afterwards `tailscale status` shows Tailscale back up | Scripted check on the Mac |

Verify: `swift test` passes the address-picking rule; the scripted check on the Mac finds the Away from Home page showing the address `tailscale ip -4` reports and the Overview tile saying connected, then, after `tailscale down`, both saying Tailscale is not connected, and leaves Tailscale back up.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-away-from-home/epic-away-from-home.md, sections Requirements and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md (Away from Home row)
- sibling — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md (story 1 adds the empty page)

## Notes

- Decision (2026-12-05): Story approved by the user.
- Decision (2026-12-05): No separate design pass for this epic; the page's frame follows epic-mac-window's design (user).
- Decision (2026-12-05): Overview's Away from Home tile lives in this story (user).
- Decision (2026-12-05): Waits on story 9.1 for the empty page and on story 1 for the rule that tells a Tailscale address apart (user approved).
- Decision (2026-12-05): No check needs a person; hitl is false. The two checks by hand on the real Mac became `swift test` plus a scripted check on the Mac, with `tailscale ip -4` standing in for reading the Tailscale app and `tailscale down` for quitting it (initiative Notes, Decision "No story needs a person").
