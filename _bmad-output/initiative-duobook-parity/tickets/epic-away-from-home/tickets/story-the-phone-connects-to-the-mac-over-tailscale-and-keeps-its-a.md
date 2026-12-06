---
id: 1
type: story
title: "The phone connects to the Mac over Tailscale and keeps its address"
parent: epic-away-from-home
covers: [E11-REQ-01, E11-REQ-02, E11-REQ-03, E11-REQ-04, E11-REQ-05, E11-REQ-06, E11-REQ-09, E11-REQ-11, E11-REQ-12, E11-REQ-13]
invariants: [INV-1, INV-2]
context: [Phone/PhoneApp.swift, SidecarKit/Sources/SidecarKit/ClientSession.swift, SidecarKit/Sources/SidecarKit/SessionRules.swift, SidecarKit/Sources/SidecarKit/Pairing.swift, Host/HostController.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift, DeviceCheck/run.py]
after: []
refined: true
hitl: false
risk: low
---

# The phone connects to the Mac over Tailscale and keeps its address

## Description

From another network, the user enters the Mac's Tailscale name or address on the phone once and connects; after that the phone reconnects with one tap or by itself, both apps say "Tailscale", and an unreachable address says why. The local simulator check on this Mac proves it with the iPhone Duo simulator reaching the real Mac app only by its Tailscale address, a stand-in for being away from home; story 2 reuses this story's rule for telling a Tailscale address apart.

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

No check needs a person and none uses the real iPhone. Four mechanisms: the SidecarKit tests (`swift test`); the GitHub simulator check (`PhoneSimTests/` against the stand-in Mac); the local simulator check, run on this Mac and not on GitHub: a script in `DeviceCheck/` boots the iPhone Duo simulator, runs a new test class in the simulator test target (beside `PhoneSimTests/`) against the real Mac app on the same Mac, uses AXe to read the phone screen's text, and reads the Mac app's log; and scripted checks on the Mac in the same script. The Mac app writes its status line to its log on every change (one log line this story adds), so the script reads its exact words. The script reads the Mac's Tailscale address with `tailscale ip -4`; if the Mac has none, the Tailscale steps report "not run" with the reason, never a pass. UNVERIFIED that the simulator app can pair with and connect to the real Mac app (initiative Notes); the first story that needs it proves it.

Stand-in for "away from home": the script relaunches the Mac app with a test-only launch argument that stops it announcing itself on the network, so the simulator can reach it only by its Tailscale address. Because the simulator runs on the same Mac, that connection never crosses the Tailscale network: it checks the address handling, the kept address and the wording, not the route through Tailscale. A different network, mobile data and a second device on Tailscale are not tested. The simulator has no USB cable, so no check here uses one.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E11-REQ-01, E11-REQ-02 (stand-in) | Mac app not announcing itself; the simulator test types the Mac's Tailscale address into the address field and taps Connect | The Mac's log shows the connection, a virtual display created and a stats line with frames sent above 0; the simulator test sees the Mac picture | Local simulator check |
| E11-REQ-12, E11-REQ-13 | The session from the row above | AXe reads "Connected over Tailscale" on the phone's status line; the Mac's logged status line says "over Tailscale" | Local simulator check |
| E11-REQ-12, E11-REQ-13 | The simulator test taps the Mac in the phone's list (Mac app announcing itself) | The phone's status line and the Mac's logged status line both name Wi-Fi | Local simulator check |
| E11-REQ-12, E11-REQ-13 (stand-in) | The status-line rule given a USB session, a Wi-Fi session and a Tailscale session | USB and Wi-Fi wording as today for both apps; Tailscale wording only for Tailscale. A real USB session is not run: the simulator has no cable | Automated test (`swift test`) |
| E11-REQ-12, E11-REQ-13 | Addresses inside and outside Tailscale's ranges, including the edges of 100.64.0.0/10 | The rule names Tailscale only for Tailscale addresses | Automated test (`swift test`) |
| E11-REQ-03, E11-REQ-04 | After the Tailscale session the simulator test taps Disconnect, quits and relaunches the app, then taps the kept address's Connect | Before the tap, the start screen shows the kept address with Connect; after it, "Connected over Tailscale" and a new connection in the Mac's log | Local simulator check; simulator check |
| E11-REQ-03 | Enter a wrong address and tap Connect | Error shown; the earlier kept address is still shown | Simulator check |
| E11-REQ-11 | Mac app not announcing itself; the simulator test relaunches the app and touches nothing | Timed on the simulator's clock from launch: "Connected over Tailscale" appears between 5 s and 15 s, and not before 5 s | Local simulator check; simulator check |
| E11-REQ-11 | The script relaunches the Mac app normally, so it announces itself; the simulator test relaunches the app with an address kept | The Mac's name appears in the phone's list; for 15 s the status line never reads "Connected over Tailscale" and the Mac's log shows no new connection | Local simulator check |
| E11-REQ-11 (stand-in) | The decision rule for connecting by itself given a Mac found on USB within 5 s | The rule does not dial the kept address. A Mac on a real cable is not run: the simulator has no cable | Automated test (`swift test`) |
| E11-REQ-11 | The simulator test taps Disconnect during a Tailscale session and waits 15 s | The start screen stays; the Mac's log shows the session closed and no new connection | Local simulator check; simulator check |
| E11-REQ-05, E11-REQ-11 (stand-in) | Stand-in for Tailscale quit on the Mac: the script quits the Mac app, so nothing answers at the kept address, then the simulator test relaunches the app; the script reopens the Mac app afterwards, even after a failure | AXe reads the message saying the Mac can't be reached and naming Tailscale on both devices; for 20 s the start screen stays and no second try appears | Local simulator check; simulator check |
| E11-REQ-06 (stand-in) | A small command-line tool beside `DeviceCheck/probe.swift` dials the Mac's Tailscale address on port 52020 with a made-up key over the same encrypted handshake | The handshake fails; the Mac's log shows the connection arriving and no session or display created. The tool runs on the Mac itself, so it checks the Mac's key rule on its Tailscale address, not a second device's route | Scripted check on the Mac; the existing key check test over localhost (`swift test`) |
| E11-REQ-09 | GitHub runs the simulator check | Kept-address tap, connecting by itself and the unreachable message pass | Simulator check on GitHub |

Verify: `swift test` passes the Tailscale-address, status-line and connect-by-itself rules; the GitHub simulator check passes kept-address tap, connecting by itself and the unreachable message; the local simulator check on this Mac, with the iPhone Duo simulator talking to the real Mac app by its Tailscale address, passes: a typed Tailscale address streams and both apps say Tailscale, a Wi-Fi session still names Wi-Fi, the kept address reconnects by tap and by itself between 5 s and 15 s after opening, an announcing Mac and Disconnect each stop the automatic connect, a quit Mac app gives one try and the message naming Tailscale, and a made-up key is refused.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-away-from-home/epic-away-from-home.md, sections Requirements and Notes

## Notes

- Decision (2026-12-05): Story approved by the user.
- Decision (2026-12-05): Start by typing the Mac's Tailscale address into today's address field from mobile data; the Mac already listens on every network, so this may already connect (UNVERIFIED until tried). Replaced: the local simulator check now makes this first try (see the Decisions below).
- Decision (2026-12-05): No separate design pass; the kept-address row follows the existing start screen's look (user).
- Decision (2026-12-05): The simulator check reaches the stand-in Mac through a test-only way to set the port, since the stand-in listens on a random port (user confirmed).
- Assumption: A Tailscale address is one in Tailscale's ranges (100.64.0.0/10 and fd7a:115c:a1e0::/48); story 2 reuses this rule.
- Assumption: "Opening" means the app starting or coming back to the screen with no session running.
- Decision (2026-12-05): The phone does not connect by itself after the user taps Disconnect, until the app next opens; it tries once per opening; a USB session still takes priority (user confirmed; epic Notes).
- Decision (2026-12-05): No check needs a person; hitl is false. Every person check became a device check, simulator check or `swift test`, with stand-ins named in Verification: the Mac hidden from the phone's same-Wi-Fi search instead of mobile data, a blocked Tailscale port instead of quitting Tailscale, a tool on the Mac with a made-up key instead of a second device, and a rule test for the USB wording. The first try of today's address field over Tailscale runs through the device check, not by hand from mobile data (initiative Notes, Decision "No story needs a person"). Its device-check part is replaced by the last Decision.
- Decision (2026-12-05): The USB cable stays plugged in for every device check; Wi-Fi and Tailscale steps turn on the Mac app's test-only ignore-the-cable setting and turn it off afterwards, and USB steps use the cable, so the USB wording and "a Mac on the cable comes first" are now checked on the real devices (initiative Notes, Decision "The USB cable ... stays plugged in for every device check"). Replaced by the next Decision.
- Decision (2026-12-05): No check uses the real iPhone. The device-check rows now run in the local simulator check on this Mac: the iPhone Duo simulator, driven by the simulator test runner and AXe, talks to the real Mac app on the same Mac. The cable rows and the ignore-the-cable setting are dropped; the USB wording and "a Mac on the cable comes first" are checked only as rules in `swift test`. The pf block is replaced by quitting the Mac app (initiative Notes, Decision "no check uses the real iPhone", 2026-12-05).
- Assumption: The local simulator check gains a test-only launch argument that stops the Mac app announcing itself on the network; it changes nothing when absent.
- Assumption: The Mac tells a Tailscale session by the address the connection arrived on (its own Tailscale address), which works the same for a phone on Tailscale and for the simulator on this Mac.
- Assumption: The connect-by-itself decision is a rule in SidecarKit, so `swift test` can give it "a Mac found on USB".
