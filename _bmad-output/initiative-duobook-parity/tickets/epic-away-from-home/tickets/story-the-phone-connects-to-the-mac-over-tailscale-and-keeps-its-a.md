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
hitl: false
risk: low
---

# The phone connects to the Mac over Tailscale and keeps its address

## Description

From another network, the user enters the Mac's Tailscale name or address on the phone once and connects; after that the phone reconnects with one tap or by itself, both apps say "Tailscale", and an unreachable address says why. SidecarKit tests and the GitHub simulator check prove its rules and the phone app's side against the stand-in Mac; a real Tailscale connection is left for the user to try; story 2 reuses this story's rule for telling a Tailscale address apart.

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

No check needs a person and no check uses the user's Mac or a real iPhone. Two mechanisms only: the SidecarKit tests (`swift test`) and the GitHub simulator check (`PhoneSimTests/` against the stand-in Mac, run by GitHub). To make the decisions testable, this story puts them in SidecarKit: the Tailscale-address rule, the rule that tells a Mac-side session is over Tailscale from the address it arrived on, the status-line wording for both apps (the Mac's wording moves out of `Host/HostController.swift`), the kept-address rule and the connect-by-itself rule.

Stand-in: in the simulator check the stand-in Mac is reached on this computer through the test-only port, not over Tailscale, so it checks the phone app's address field, kept address, connecting by itself, Disconnect and the unreachable message, not the Tailscale network or the Tailscale wording on screen.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E11-REQ-12, E11-REQ-13 | Addresses inside and outside Tailscale's ranges, including the edges of 100.64.0.0/10 and fd7a:115c:a1e0::/48 | The rule says Tailscale only for Tailscale addresses | Automated test (`swift test`) |
| E11-REQ-12, E11-REQ-13 | The status-line wording rule for the phone and the Mac, given a USB, a Wi-Fi and a Tailscale session | Phone: "Connected over Tailscale" for Tailscale, today's USB and Wi-Fi wording otherwise; Mac: "over Tailscale" where it says "over Wi-Fi", today's USB wording kept | Automated test (`swift test`) |
| E11-REQ-13 | The Mac-side rule given the address a connection arrived on: a Tailscale address, a home-network address, the USB tunnel | Tailscale only for the Tailscale address | Automated test (`swift test`) |
| E11-REQ-03 | The kept-address rule given a successful connection to a new address, then a failed one to another | The successful address replaces the kept one; the failed one leaves it unchanged | Automated test (`swift test`) |
| E11-REQ-11 | The connect-by-itself rule given: no Mac found by 5 s; a Mac on USB within 5 s; a Mac on the same Wi-Fi within 5 s; Disconnect tapped since opening; one failed try already made | Dial the kept address once in the first case only; never dial in the others | Automated test (`swift test`) |
| E11-REQ-06 (stand-in) | The existing key check test over localhost: a connection with the wrong key | The handshake is refused. It checks the key rule, not a connection arriving over Tailscale | Automated test (`swift test`) |
| E11-REQ-01 (stand-in) | The test types the stand-in Mac's address and test port into the address field and taps Connect | The stand-in Mac records the phone's hello; the phone shows the session | Simulator check on GitHub |
| E11-REQ-03, E11-REQ-04 | After that session the test taps Disconnect, quits and relaunches the app, then taps the kept address's Connect | Before the tap, the start screen shows the kept address with Connect; after it, the stand-in Mac records a new hello | Simulator check on GitHub |
| E11-REQ-03 | Enter a wrong address and tap Connect | Error shown; the earlier kept address is still shown | Simulator check on GitHub |
| E11-REQ-11 | The stand-in Mac does not announce itself on Bonjour (a test-only option of the stand-in); the test relaunches the app and touches nothing | Timed from launch: the stand-in Mac records a hello between 5 s and 15 s, none before 5 s | Simulator check on GitHub |
| E11-REQ-11 | The stand-in Mac announces itself, as it does today; the test relaunches the app with an address kept | The stand-in Mac appears in the phone's list; it records no connection for 15 s | Simulator check on GitHub |
| E11-REQ-11 | The test taps Disconnect during a session and waits 15 s | The start screen stays; the stand-in Mac records no new connection | Simulator check on GitHub |
| E11-REQ-05, E11-REQ-11 | The stand-in Mac is stopped, so the kept address is unreachable; the test relaunches the app | The message says the Mac can't be reached and names Tailscale on both devices; for 20 s the start screen stays and no second try reaches a restarted stand-in | Simulator check on GitHub |
| E11-REQ-09 | GitHub runs the simulator check | Every simulator row above passes | Simulator check on GitHub |

### Untested: the user tries this himself

- E11-REQ-01, E11-REQ-02: the iPhone Duo connects to the Mac by its Tailscale address from another network or mobile data and shows the Mac's picture.
- E11-REQ-12, E11-REQ-13: during that session the phone reads "Connected over Tailscale" and the Mac's status line says "over Tailscale"; over home Wi-Fi and USB both still name Wi-Fi and USB. The wording rules are tested; the screens are not.
- E11-REQ-06: a device on the Tailscale network without the Mac's key is refused by the real Mac. The key rule is tested over localhost.
- E11-REQ-11: on the real phone, a Mac on the USB cable stops the automatic connect. The rule is tested; the simulator has no cable.

Verify: `swift test` passes the Tailscale-address, Mac-side Tailscale, status-wording, kept-address and connect-by-itself rules and the key check; the GitHub simulator check passes typing an address and connecting, the kept address with one-tap Connect after a relaunch, a wrong address leaving the kept one, connecting by itself between 5 s and 15 s when no Mac announces itself, no automatic connect when one does or after Disconnect, and one try with the message naming Tailscale when the address is unreachable. A real Tailscale connection and both apps' Tailscale wording on screen are untested; the user tries them himself.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-away-from-home/epic-away-from-home.md, sections Requirements and Notes

## Notes

- Decision (2026-12-05): Story approved by the user.
- Decision (2026-12-05): Start by typing the Mac's Tailscale address into today's address field from mobile data; the Mac already listens on every network, so this may already connect (UNVERIFIED until tried). Replaced: the user makes this first try himself when the work is done (see the Decisions below).
- Decision (2026-12-05): No separate design pass; the kept-address row follows the existing start screen's look (user).
- Decision (2026-12-05): The simulator check reaches the stand-in Mac through a test-only way to set the port, since the stand-in listens on a random port (user confirmed).
- Assumption: A Tailscale address is one in Tailscale's ranges (100.64.0.0/10 and fd7a:115c:a1e0::/48); story 2 reuses this rule.
- Assumption: "Opening" means the app starting or coming back to the screen with no session running.
- Decision (2026-12-05): The phone does not connect by itself after the user taps Disconnect, until the app next opens; it tries once per opening; a USB session still takes priority (user confirmed; epic Notes).
- Decision (2026-12-05): No check needs a person; hitl is false. Every person check became a device check, simulator check or `swift test`, with stand-ins named in Verification: the Mac hidden from the phone's same-Wi-Fi search instead of mobile data, a blocked Tailscale port instead of quitting Tailscale, a tool on the Mac with a made-up key instead of a second device, and a rule test for the USB wording. The first try of today's address field over Tailscale runs through the device check, not by hand from mobile data (initiative Notes, Decision "No story needs a person"). Its device-check part is replaced by the Decisions below.
- Decision (2026-12-05): The USB cable stays plugged in for every device check; Wi-Fi and Tailscale steps turn on the Mac app's test-only ignore-the-cable setting and turn it off afterwards, and USB steps use the cable, so the USB wording and "a Mac on the cable comes first" are now checked on the real devices (initiative Notes, Decision "The USB cable ... stays plugged in for every device check"). Replaced by the next Decision.
- Decision (2026-12-05): No check uses the real iPhone; the device-check rows moved to a simulator check on this Mac against the real Mac app (initiative Notes). Replaced by the next Decision.
- Decision (2026-12-05): No test uses the user's Mac. Every local and Mac-side row is deleted; only `swift test` and the GitHub simulator check remain. The decisions are moved into SidecarKit so `swift test` proves them, and what only real devices show is listed under "Untested: the user tries this himself". hitl stays false (initiative Notes, Decision "no test uses the user's Mac", 2026-12-05).
- Assumption: The stand-in Mac in `PhoneSimTests/` gains a test-only option not to announce itself on Bonjour, for the connect-by-itself row.
