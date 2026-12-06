---
id: 1
type: story
title: "The phone connects to the Mac over Tailscale and keeps its address"
parent: epic-away-from-home
covers: [E11-REQ-01, E11-REQ-02, E11-REQ-03, E11-REQ-04, E11-REQ-05, E11-REQ-06, E11-REQ-09, E11-REQ-11, E11-REQ-12, E11-REQ-13]
invariants: [INV-1, INV-2]
context: [Phone/PhoneApp.swift, SidecarKit/Sources/SidecarKit/ClientSession.swift, SidecarKit/Sources/SidecarKit/SessionRules.swift, SidecarKit/Sources/SidecarKit/Pairing.swift, Host/HostController.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift]
after: []
refined: true
hitl: true
risk: low
---

# The phone connects to the Mac over Tailscale and keeps its address

## Description

From another network, the user enters the Mac's Tailscale name or address on the phone once and connects; after that the phone reconnects with one tap or by itself, both apps say "Tailscale", and an unreachable address says why. The user confirms it on mobile data with Tailscale on both devices; story 2 reuses this story's rule for telling a Tailscale address apart.

## Requirements

- **E11-REQ-01 — Tailscale address:** WHEN the user enters a Mac's Tailscale name or address and taps Connect, the phone app shall connect to that Mac with its key.
- **E11-REQ-02 — Mobile data:** The phone app shall reach the Mac over Tailscale while the phone is on mobile data.
- **E11-REQ-03 — Address kept:** WHEN a connection to an entered address succeeds, the phone app shall keep that address after the app restarts.
- **E11-REQ-03 — Failed address not kept:** IF a connection to an entered address fails, THEN the phone app shall keep the address it kept before.
- **E11-REQ-04 — One-tap connect:** WHILE an address is kept and no session runs, the start screen shall show the kept address with a Connect button.
- **E11-REQ-11 — Connects by itself:** WHEN no Mac appears on USB or the same Wi-Fi within 5 s of opening, the phone app shall connect to the kept address.
- **E11-REQ-11 — Nearby Mac first:** IF a Mac appears on USB or the same Wi-Fi within those 5 s, THEN the phone app shall not connect to the kept address.
- **E11-REQ-11 — After Disconnect:** IF the user taps Disconnect, THEN the phone app shall not connect to the kept address by itself until the app next opens.
- **E11-REQ-11 — One try:** IF connecting by itself fails, THEN the phone app shall stay on the start screen until the app next opens.
- **E11-REQ-05 — Unreachable address:** IF an entered or kept address is unreachable, THEN the phone app shall say so, naming Tailscale on both devices as the likely fix.
- **E11-REQ-06 — Key required:** IF a device without the Mac's key connects over Tailscale, THEN the Mac shall refuse the connection.
- **E11-REQ-12 — Phone names Tailscale:** WHILE a session runs over Tailscale, the phone app's status line shall read "Connected over Tailscale".
- **E11-REQ-13 — Mac names Tailscale:** WHILE a session runs over Tailscale, the Mac app's status line shall say "over Tailscale" where it says "over Wi-Fi" today.
- **E11-REQ-12 — Other labels kept:** WHILE a session runs over home Wi-Fi or USB, the phone app's status line shall keep naming Wi-Fi or USB.
- **E11-REQ-13 — Mac labels kept:** WHILE a session runs over home Wi-Fi or USB, the Mac app's status line shall keep naming Wi-Fi or USB.
- **E11-REQ-09 — Simulator check:** The GitHub simulator check shall cover a kept address connecting by tap and by itself, and the unreachable-address message.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility), `INV-2` (version gate) — only if the story turns out to need a message change.
- Must not change: finding Macs on the same Wi-Fi, connecting by USB cable, a USB session taking priority over a network one, and the key check on every connection.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E11-REQ-01, E11-REQ-02 | Phone on mobile data, Tailscale on both devices; user enters the Mac's Tailscale address and taps Connect | The Mac picture streams on the phone | Person, real iPhone and Mac |
| E11-REQ-12, E11-REQ-13 | The session from the row above | Phone reads "Connected over Tailscale"; Mac's status line says "over Tailscale" | Person, real iPhone and Mac |
| E11-REQ-12, E11-REQ-13 | A session over home Wi-Fi, then over USB | Both apps name Wi-Fi, then USB, as today | Person, real iPhone and Mac |
| E11-REQ-12, E11-REQ-13 | Addresses inside and outside Tailscale's ranges | The rule names Tailscale only for Tailscale addresses | Automated test (`swift test`) |
| E11-REQ-03, E11-REQ-04 | Quit the app after a Tailscale session, reopen it with Disconnect tapped first | Start screen shows the kept address with Connect; one tap streams | Person, real iPhone |
| E11-REQ-03 | Enter a wrong address and tap Connect | Error shown; the earlier kept address is still shown | Simulator check |
| E11-REQ-11 | Reopen the app on mobile data, no Mac nearby | The phone connects to the kept address by itself about 5 s after opening | Person, real iPhone; simulator check |
| E11-REQ-11 | Reopen the app with the Mac on the same Wi-Fi | The Mac appears in the list; the phone does not dial the kept address | Person, real iPhone |
| E11-REQ-11 | Tap Disconnect during a Tailscale session | The phone stays on the start screen and does not reconnect by itself | Person, real iPhone; simulator check |
| E11-REQ-05, E11-REQ-11 | Quit Tailscale on the Mac, reopen the app on mobile data | One try, then the message saying the Mac can't be reached and naming Tailscale on both devices | Person, real iPhone; simulator check |
| E11-REQ-06 | A device on the user's Tailscale network without the Mac's key tries port 52020 | The Mac refuses the connection; no picture is sent | Person, or the existing key check test over localhost |
| E11-REQ-09 | GitHub runs the simulator check | Kept-address tap, connecting by itself and the unreachable message pass | Simulator check on GitHub |

Verify: With the phone on mobile data and Tailscale on both devices, the user enters the Mac's Tailscale address and streams; after quitting and reopening the app it connects by itself within about 5 s, and both apps say Tailscale; with Tailscale off on the Mac, the phone says the Mac can't be reached and names Tailscale on both devices.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-away-from-home/epic-away-from-home.md, sections Requirements and Notes

## Notes

- Decision (2026-12-05): Story approved by the user.
- Decision (2026-12-05): Start by typing the Mac's Tailscale address into today's address field from mobile data; the Mac already listens on every network, so this may already connect (UNVERIFIED until tried).
- Decision (2026-12-05): No separate design pass; the kept-address row follows the existing start screen's look (user).
- Decision (2026-12-05): The simulator check reaches the stand-in Mac through a test-only way to set the port, since the stand-in listens on a random port (user confirmed).
- Assumption: A Tailscale address is one in Tailscale's ranges (100.64.0.0/10 and fd7a:115c:a1e0::/48); story 2 reuses this rule.
- Assumption: "Opening" means the app starting or coming back to the screen with no session running.
- Decision (2026-12-05): The phone does not connect by itself after the user taps Disconnect, until the app next opens; it tries once per opening; a USB session still takes priority (user confirmed; epic Notes).
