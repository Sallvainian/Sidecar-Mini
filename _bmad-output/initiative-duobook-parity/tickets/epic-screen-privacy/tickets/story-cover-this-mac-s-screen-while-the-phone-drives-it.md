---
id: 1
type: story
title: "Cover this Mac's screen while the phone drives it"
parent: epic-screen-privacy
covers: [E10-REQ-01, E10-REQ-02, E10-REQ-03, E10-REQ-04, E10-REQ-05, E10-REQ-06, E10-REQ-07, E10-REQ-08, E10-REQ-09, E10-REQ-10, E10-REQ-11, E10-REQ-12, E10-REQ-13, E10-REQ-14, E10-REQ-15, E10-REQ-16, E10-REQ-17, E10-REQ-18, E10-REQ-33]
invariants: [INV-1, INV-2, INV-3]
context: [Host/HostController.swift, Host/ScreenCapture.swift, Host/Pipeline.swift, Host/InputInjector.swift, Host/CGVirtualDisplay.h, Phone/PhoneApp.swift, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Sources/SidecarKit/SessionRules.swift, _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md]
after: [epic-mac-window]
refined: true
hitl: true
risk: high
---

# Cover this Mac's screen while the phone drives it

## Description

With the Cover switch on, every Mac screen goes black while the phone still sees and controls everything, and the Mac locks when the phone leaves, with the safety nets the epic lists. It builds the lock watching and locking that story 2 (lock screen) reuses; a person checks it on the real Mac and iPhone Duo, because covering, locking and the Mac's own keyboard cannot be tested without them.

## Requirements

- **E10-REQ-01 — Cover switch:** The Screen & Privacy page shall show a "Cover this Mac's screen" switch, off on first launch.
- **E10-REQ-02 — Cover up:** WHEN a phone connects while the cover switch is on, the Mac app shall black out every one of the Mac's own screens.
- **E10-REQ-02 — Switch on mid-session:** WHEN the user turns the cover switch on during a connection, the Mac app shall black out every one of the Mac's own screens.
- **E10-REQ-03 — Phone sees through:** WHILE the cover is up, the phone shall show the Mac's desktop, not the black cover.
- **E10-REQ-03 — Control unchanged:** WHILE the cover is up, the Mac shall act on taps, keys and trackpad moves from the phone.
- **E10-REQ-04 — Cover text:** WHILE the cover is up and a phone is connected, the cover shall read "In use from iPhone".
- **E10-REQ-05 — Pointer hidden:** WHILE the cover is up, the Mac app shall hide the pointer on the Mac's own screens.
- **E10-REQ-06 — Disconnect on purpose:** WHEN the user taps Disconnect on the phone while the cover is up, the Mac app shall lock the Mac at once.
- **E10-REQ-07 — Connection lost:** IF the connection drops while the cover is up, THEN the Mac app shall lock the Mac 60 s later.
- **E10-REQ-08 — Countdown:** WHILE the Mac app waits to lock, the cover shall read "iPhone disconnected" with the seconds left, updated each second.
- **E10-REQ-09 — Phone back:** WHEN the phone reconnects before the 60 s end, the Mac app shall cancel the lock.
- **E10-REQ-09 — Cover stays:** WHEN the phone reconnects before the 60 s end, the cover shall return to "In use from iPhone".
- **E10-REQ-10 — Uncover after lock:** WHEN macOS reports the Mac locked after the phone left, the Mac app shall take the cover down.
- **E10-REQ-11 — Lock failed:** IF macOS does not report the Mac locked within 5 s of a lock, THEN the Mac app shall take the cover down.
- **E10-REQ-12 — Used at the Mac, phone gone:** IF someone uses the Mac's physical keyboard or trackpad while covered with no phone connected, THEN the Mac app shall lock the Mac.
- **E10-REQ-13 — Used at the Mac, phone connected:** IF someone uses the Mac's physical keyboard or trackpad while covered and connected, THEN the Screen & Privacy page shall show the time it happened.
- **E10-REQ-13 — Phone input ignored:** The Mac app shall not count taps, keys or trackpad moves sent from the phone as use of the Mac.
- **E10-REQ-14 — macOS prompt:** WHILE a macOS prompt is on screen, the Mac app shall lift the cover.
- **E10-REQ-14 — Prompt gone:** WHEN the macOS prompt closes while the cover should be up, the Mac app shall put the cover back.
- **E10-REQ-15 — Screens change:** WHEN a screen is added or removed while covered, the Mac app shall black out every own screen then present.
- **E10-REQ-16 — Cover switch off:** WHEN the user turns the cover switch off, the Mac app shall take the cover down at once.
- **E10-REQ-16 — No lock when off:** WHILE the cover switch is off, the Mac app shall not lock the Mac when the phone leaves.
- **E10-REQ-17 — Mac app hangs:** IF the Mac app's main work stops responding for 15 s while covered, THEN its separate watchdog shall lock the Mac.
- **E10-REQ-17 — Uncover after hang:** WHEN the watchdog has locked the Mac, the watchdog shall take the cover down.
- **E10-REQ-18 — Quit while covered:** WHEN the Mac app quits while the cover is up, the Mac app shall lock the Mac.
- **E10-REQ-33 — Cover setting kept:** The Mac app shall keep the cover switch's setting through a restart.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate), `INV-3` (Private API)
- Must not change: what the phone shows and how it controls the Mac with the cover switch off.
- Must not change: today's Extend and Mirror choice.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-01, 33 | First launch; then turn on, quit, reopen | Switch off at first; on after reopening | Real Mac |
| E10-REQ-02, 03, 04, 05 | Cover on, phone connects | Mac screens black with "In use from iPhone", no pointer; phone shows and controls the desktop | Real Mac and phone |
| E10-REQ-06, 10 | Tap Disconnect on the phone | Mac locks at once; cover comes down after the lock | Real Mac and phone |
| E10-REQ-07, 08, 10 | Turn off the phone's Wi-Fi (USB unplugged) | Countdown from 60 on the cover; Mac locks at 0 | Real Mac and phone |
| E10-REQ-09 | Reconnect at about 30 s left | Countdown stops; "In use from iPhone" returns; no lock | Real Mac and phone |
| E10-REQ-11 | Rule test: lock requested, no locked report for 5 s | Rules ask to take the cover down | `swift test` |
| E10-REQ-12 | During the 60 s countdown, press a key on the Mac | Mac locks at once | Real Mac and phone |
| E10-REQ-13 | Phone connected, press a key on the Mac; then type on the phone | Page shows the time of the Mac key press only | Real Mac and phone |
| E10-REQ-14 | Trigger a macOS permission prompt while covered | Cover lifts for the prompt and returns after it closes | Real Mac |
| E10-REQ-15 | Plug in or unplug an external display while covered | Every present screen of the Mac is black | Real Mac |
| E10-REQ-16 | Turn the switch off while covered; then disconnect | Cover comes down; Mac does not lock | Real Mac and phone |
| E10-REQ-17 | Rule test: no heartbeat for 15 s while covered | Rules ask to lock, then to take the cover down | `swift test` |
| E10-REQ-17 | While covered, freeze the Mac app from Terminal with `kill -STOP` | Mac locks within about 16 s and the cover comes down | Real Mac and phone |
| E10-REQ-18 | Quit the Mac app while covered | Mac locks | Real Mac |
| E10-REQ-07, 09, 12 | Rule tests for each timing and state change | Expected lock and cover actions | `swift test` |

Verify: On the real Mac and iPhone Duo, turn Cover on and connect: the Mac's screens go black while the phone works normally; tap Disconnect and the Mac locks.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#cover-this-macs-screen
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): The Screen & Privacy page and its look come from epic-mac-window; this story adds the switch and the "used at the Mac" time to it.
- Assumption: UNVERIFIED that the phone picture keeps its pointer while the Mac's own pointer is hidden, and that the cover stays out of the phone's picture in Mirror mode; check both on the real Mac first, and stop to ask if either fails.
- Decision (2026-12-05): Today the phone's Disconnect only closes the connection, so telling it from a lost connection needs a new message: it takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Risk high: a wrong build leaves the Mac unlocked and on show, or stuck black. Extra check beyond the criteria: with the cover up, force-quit the Mac app from Activity Monitor and confirm the Mac ends up locked or visible, never black and unlocked.
