---
id: 2
type: story
title: "See and unlock the Mac's lock screen from the phone"
parent: epic-screen-privacy
covers: [E10-REQ-19, E10-REQ-20, E10-REQ-21, E10-REQ-22, E10-REQ-23, E10-REQ-24, E10-REQ-33, E10-REQ-34]
invariants: [INV-1, INV-2, INV-3]
context: [Host/HostController.swift, Host/ScreenCapture.swift, Host/Pipeline.swift, Host/InputInjector.swift, Phone/PhoneApp.swift, Phone/StreamView.swift, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Sources/SidecarKit/SessionRules.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift, _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md]
after: [1, 3, epic-mac-window]
refined: true
hitl: true
risk: high
---

# See and unlock the Mac's lock screen from the phone

## Description

With the lock screen switch on, a locked Mac shows its lock screen on the phone and unlocks with the password typed there, then the live picture returns; with it off the phone shows a plain "Mac is locked" message. It reuses story 1's lock watching; a person first confirms on the real Mac that the lock screen can be captured and typed into, then types the password on the phone.

## Requirements

- **E10-REQ-19 — Lock screen switch:** The Screen & Privacy page shall show a "Show the lock screen on iPhone" switch, on at first launch.
- **E10-REQ-20 — Lock while connected:** WHEN the Mac locks while a phone is connected and the switch is on, the phone shall show the Mac's lock screen.
- **E10-REQ-20 — Connect to a locked Mac:** WHEN the phone connects to a locked Mac with the switch on, the phone shall show the Mac's lock screen.
- **E10-REQ-21 — Asleep display:** IF the Mac's display is asleep when the phone needs the lock screen, THEN the Mac app shall wake the display.
- **E10-REQ-22 — Password from the phone:** WHILE the phone shows the lock screen, the Mac shall accept a password typed on the phone keyboard.
- **E10-REQ-22 — Return unlocks:** WHEN the user presses Return on the phone after the correct password, the Mac shall unlock.
- **E10-REQ-23 — Back to live:** WHEN the Mac unlocks, the phone shall show the live Mac picture again.
- **E10-REQ-24 — Switch off:** WHILE the Mac is locked and the switch is off, the phone shall show a plain "Mac is locked" message with no picture.
- **E10-REQ-24 — Off then unlock:** WHEN the Mac unlocks while the phone shows "Mac is locked", the phone shall show the live Mac picture again.
- **E10-REQ-33 — Lock screen setting kept:** The Mac app shall keep the lock screen switch's setting through a restart.
- **E10-REQ-34 — Simulator check:** The GitHub simulator check shall cover the phone's lock screen picture and its "Mac is locked" message, driven by the stand-in Mac.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate), `INV-3` (Private API)
- Must not change: story 1's cover and lock behaviour.
- Must not change: what the phone shows while the Mac is unlocked.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-19, 33 | First launch; turn off, quit, reopen | On at first; off after reopening | Real Mac |
| E10-REQ-20 | Connected; lock the Mac with Control-Command-Q | Phone shows the lock screen | Real Mac and phone |
| E10-REQ-21 | Lock the Mac, let its display sleep, then connect the phone | Display wakes; phone shows the lock screen | Real Mac and phone |
| E10-REQ-20 | Lock the Mac, then connect the phone | Phone shows the lock screen | Real Mac and phone |
| E10-REQ-22, 23 | Type the password and Return on the phone | Mac unlocks; phone shows the live picture | Real Mac and phone |
| E10-REQ-22 | Type a wrong password and Return | Mac stays locked; phone still shows the lock screen | Real Mac and phone |
| E10-REQ-24 | Switch off; lock the Mac; unlock at the Mac | Phone shows "Mac is locked", then the live picture | Real Mac and phone |
| E10-REQ-20, 21 | Rule tests for lock, unlock, connect while locked and display asleep | Expected wake and report actions | `swift test` |
| E10-REQ-34 | Stand-in Mac reports locked, with and without the lock screen | Phone shows the lock screen picture or "Mac is locked" | GitHub simulator check |

Verify: Lock the Mac while the phone is connected; the phone shows the lock screen; type the password and Return on the phone, and the Mac unlocks.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#show-the-lock-screen-on-iphone
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Assumption: UNVERIFIED that the lock screen can be captured and that keys from the Mac app reach it. A person checks both on the real Mac before the rest is built; if either fails, stop and ask before finding another way.
- Decision (2026-12-05): No message tells the phone the Mac is locked today, so this story adds one: it takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Risk high: a wrong build could leave the phone unable to unlock the Mac from afar, or send the password anywhere but the lock screen. Extra check beyond the criteria: with the lock screen shown, confirm the typed password appears only as dots in the Mac's password field and in no log.
