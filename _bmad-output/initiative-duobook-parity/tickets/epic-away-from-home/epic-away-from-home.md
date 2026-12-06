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
after: []
refined: true
risk: low
---

# The phone reaches the Mac over Tailscale

## Description

The user enters the Mac's Tailscale name or address on the phone once, and the phone connects through Tailscale from any network with the existing security key, by itself when no Mac is nearby.

## Outcome

The user uses the Mac from the iPhone Duo away from home.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

- **E11-REQ-01 — Tailscale address:** WHEN the user enters a Mac's Tailscale name or address, the phone app shall connect to that Mac with the Mac's existing key.
- **E11-REQ-02 — Any network:** The phone app shall reach the Mac over Tailscale from a network other than the Mac's, including mobile data.
- **E11-REQ-03 — Address kept:** WHEN a connection to an entered address succeeds, the phone app shall keep that address after the app restarts.
- **E11-REQ-04 — One-tap connect:** WHILE an address is kept, the phone app's start screen shall show it with a one-tap Connect.
- **E11-REQ-05 — Unreachable address:** IF an entered or kept address is unreachable, THEN the phone app shall say so, naming Tailscale on both devices as the likely fix.
- **E11-REQ-06 — Key required:** IF a device without the Mac's key connects over Tailscale, THEN the Mac shall refuse the connection as it does on Wi-Fi.
- **E11-REQ-07 — Mac shows its address:** WHILE Tailscale is connected on the Mac, the Away from Home page shall show the Mac's Tailscale address.
- **E11-REQ-08 — Tailscale off on the Mac:** IF the Mac has no Tailscale address, THEN the Away from Home page shall say Tailscale is not connected on this Mac.
- **E11-REQ-09 — Simulator check:** The GitHub simulator check shall cover a kept address connecting by tap and by itself, and the unreachable-address message.
- **E11-REQ-10 — Overview tile:** The Overview page's Away from Home tile shall show whether Tailscale is connected on this Mac.
- **E11-REQ-11 — Connects by itself:** WHEN no Mac appears on USB or the same Wi-Fi within 5 s of opening, the phone app shall connect to the kept address.
- **E11-REQ-12 — Phone names Tailscale:** WHILE a session runs over Tailscale, the phone app's status line shall read "Connected over Tailscale".
- **E11-REQ-13 — Mac names Tailscale:** WHILE a session runs over Tailscale, the Mac app's status line shall name Tailscale as the connection.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | The phone connects over Tailscale from another network, keeps the address, reconnects with one tap or by itself, explains an unreachable address, and both apps say "Tailscale"; SidecarKit tests and the GitHub simulator check prove its rules and the phone app's side; a real Tailscale connection is left for the user to try | E11-REQ-01, E11-REQ-02, E11-REQ-03, E11-REQ-04, E11-REQ-05, E11-REQ-06, E11-REQ-09, E11-REQ-11, E11-REQ-12, E11-REQ-13 | INV-1, INV-2 | — |
| **S2** | The Mac window's Away from Home page shows the Mac's Tailscale address, or says Tailscale is off; Overview's Away from Home tile shows whether Tailscale is connected | E11-REQ-07, E11-REQ-08, E11-REQ-10 | INV-3 | — |

## Done when

- `swift test` passes the rules this epic moves into SidecarKit: telling a Tailscale address apart, the Mac noticing a Tailscale session, both apps' status wording, keeping an address, connecting by itself, and the Away from Home page's address and wording; the existing key check still passes.
- The GitHub simulator check passes against the stand-in Mac: an entered address connects, the kept address connects with one tap after a restart and by itself when no Mac announces itself, a nearby Mac and Disconnect stop the automatic connect, and an unreachable address gives one try and the message naming Tailscale.
- The Mac compile check builds.
- Untested, the user tries it himself: from a different network, with Tailscale on both devices, the phone connects to the Mac and streams; both apps say Tailscale; the Away from Home page shows the Mac's Tailscale address; a device without the key is refused.

## Boundaries

- Non-goal: a relay server, router port forwarding or iCloud lookup (user decision 2026-12-05).
- Touch point: the empty Away from Home page; owner: epic-mac-window (its story 1). Story 2 fills it and adds Overview's Away from Home tile.
- Touch point: picture quality over a slow link; owner: epic-more-menu (its Quality item).

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-11) and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): No epic PRD and no separate design pass: the epic, the initiative and the code settle the behaviour at personal-project stakes; epic-mac-window's design covers the Away from Home page's frame (user).
- Decision (2026-12-05): Two stories: S1 the phone side, waiting on nothing; S2 the Mac's Away from Home page and Overview tile, waiting on story 9.1 for the empty page and on S1 for the shared rule that tells a Tailscale address apart (user approved).
- Decision (2026-12-05): The phone connects to the kept address by itself when no Mac appears on USB or the same Wi-Fi within 5 s of opening; the user asked for "a few seconds" and Sofia picked 5 s.
- Decision (2026-12-05): Status lines on both devices say "Tailscale" for a Tailscale session (user).
- Decision (2026-12-05): Overview's Away from Home tile lives in S2; epic-mac-window was told each later epic adds its own tile (user).
- Decision (2026-12-05): The phone keeps an address only after a connection to it succeeds, so a mistyped address is not kept (user confirmed).
- Decision (2026-12-05): One Mac trusts this iPhone; with several, an entered address stays refused, as today (user confirmed).
- Decision (2026-12-05): Over Tailscale only the phone starts the connection; the Mac's menu still lists only phones on the same Wi-Fi (user confirmed).
- Decision (2026-12-05): The simulator check reaches the stand-in Mac, which listens on a random port, through a test-only way to set the port (user confirmed).
- Decision (2026-12-05): S1 starts by trying today's address field over Tailscale; the Mac already listens on every network, so connecting may already work (UNVERIFIED until tried).
- Decision (2026-12-05): The phone does not connect by itself after the user taps Disconnect, until the app next opens (user confirmed).
- Decision (2026-12-05): Connecting by itself is tried once per opening; after a failure the phone stays on the start screen (user confirmed).
- Decision (2026-12-05): A Tailscale session follows today's Wi-Fi rules, so a USB session still takes priority (user confirmed).
- Decision (2026-12-05): No story needs a person: both stories are hitl = false and every check is automated: `swift test`, the GitHub simulator check, the device check on the real Mac and iPhone (`DeviceCheck/run.py` with `PhoneUITests/`), or a scripted check on the Mac. Stand-ins are named in each story: the Mac hidden from the phone's same-Wi-Fi search instead of mobile data, a blocked Tailscale port or `tailscale down` instead of quitting Tailscale, a made-up key from a tool on the Mac instead of a second device, and a rule test for the USB wording (initiative Notes, Decision "No story needs a person", user). Its real-iPhone part is replaced by the last Decision.
- Decision (2026-12-05): The USB cable stays plugged in for every device check; S1's Wi-Fi and Tailscale steps turn on the Mac app's test-only ignore-the-cable setting and turn it off afterwards, and its USB steps use the cable, so the USB wording and a Mac on the cable coming first are checked on the real devices. S1 adds the setting if no earlier story has; S2 uses no phone and is unchanged (initiative Notes, Decision "The USB cable ... stays plugged in for every device check"). Replaced by the next Decision.
- Decision (2026-12-05): No check uses the real iPhone. S1's device-check rows run in a local simulator check on this Mac: the iPhone Duo simulator, driven by the simulator test runner and AXe, talks to the real Mac app on the same Mac; Mac-side scripted checks stay. The cable rows and the ignore-the-cable setting are dropped; the USB wording and "a Mac on the cable comes first" are rule tests only; quitting the Mac app replaces the pf block. S2 already used only the Mac (initiative Notes, Decision "no check uses the real iPhone", 2026-12-05).
- Decision (2026-12-05): No test uses the user's Mac. The local simulator check and every scripted Mac check are deleted from both stories; the decision rules move into SidecarKit for `swift test`, the phone app's side stays in the GitHub simulator check against the stand-in Mac, and what only the real Mac and iPhone show is listed in each story under "Untested: the user tries this himself". Both stories stay hitl = false and refined (initiative Notes, Decision "no test uses the user's Mac", 2026-12-05; replaces the Decision above on the real iPhone).
