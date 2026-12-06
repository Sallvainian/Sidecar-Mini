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
hitl: false
risk: high
---

# See and unlock the Mac's lock screen from the phone

## Description

With the lock screen switch on, a locked Mac shows its lock screen on the phone and unlocks with the password typed there, then the live picture returns; with it off the phone shows a plain "Mac is locked" message. It reuses story 1's lock watching; no step needs a person: a scripted check first confirms on the real Mac that the lock screen can be captured and typed into, then the local simulator check (the iPhone Duo simulator on this Mac connected to the real Mac app) types the password on the phone and measures the unlock.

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

How the local simulator check measures, used in the rows below. A script on this Mac boots the iPhone Duo simulator, runs new phone UI test steps in it with the simulator test runner (`xcodebuild test`), taps and types with AXe, and takes the phone's screenshots with `xcrun simctl io <UDID> screenshot`; the simulator's phone app connects over the network to the real Mac app on the same Mac. It runs on this Mac, not on GitHub, because it needs the real Mac app and its Screen Recording permission. No real iPhone and no USB cable are used. Scripts on the Mac measure:

- **Locking and lock state:** the script locks the Mac with the Control-Command-Q shortcut posted as key events, and reads locked or unlocked from macOS's session record (`CGSessionCopyCurrentDictionary`), polled every 0.5 s.
- **Lock screen on the phone:** the phone test's screenshot, read with Apple's text recognition (Vision) on the Mac, contains the Mac user's full name (`id -F`), which the macOS lock screen shows. This is a stand-in for "the phone shows the lock screen": it proves lock screen pixels arrived, not that every detail matches.
- **Live picture back:** after the unlock the script opens a window with a marker word on the phone's screen; the phone screenshot's text recognition finds the word.
- **Password:** the script reads the Mac's login password from fnox and hands it to the phone test, which types it on the simulator's keyboard; it is never printed and never put on a command line.
- **Switch:** read and changed through macOS's Accessibility interface on the Screen & Privacy page.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-19, 33 | Script saves the Mac app's settings (`defaults export`), clears them, opens the app; turns the switch off, quits, reopens; then restores the saved settings | Accessibility reads the switch on at first and off after reopening | Scripted check on the Mac |
| E10-REQ-20 | Connected; script locks the Mac | Phone screenshot shows the user's full name within 5 s | Local simulator check |
| E10-REQ-21 | Script locks the Mac and sleeps its display (`pmset displaysleepnow`) until a Swift script reads it asleep (`CGDisplayIsAsleep`); then the phone test connects | Display reads awake within 5 s; phone screenshot shows the user's full name | Local simulator check |
| E10-REQ-20 | Script locks the Mac; then the phone test connects | Phone screenshot shows the user's full name | Local simulator check |
| E10-REQ-22, 23 | Phone test types the password and Return on the simulator's keyboard | Session reads unlocked within 10 s; phone screenshot shows the marker word | Local simulator check |
| E10-REQ-22 | Phone test types a wrong password and Return | Session still reads locked 5 s later; phone screenshot still shows the user's full name | Local simulator check |
| E10-REQ-24 | Script turns the switch off and locks the Mac; then unlocks it by typing the password with posted key events on the Mac | The phone test finds the text "Mac is locked" and no Mac picture on screen; after the unlock the phone screenshot shows the marker word | Local simulator check |
| E10-REQ-20, 21 | Rule tests for lock, unlock, connect while locked and display asleep | Expected wake and report actions | `swift test` |
| E10-REQ-34 | Stand-in Mac reports locked, with and without the lock screen | Phone shows the lock screen picture or "Mac is locked" | GitHub simulator check |
| Risk | While the phone types the password | Text recognition on the phone screenshots finds no password characters, only dots; the password string appears nowhere in the Mac app's log (`log show`), the simulator's log (`xcrun simctl spawn <UDID> log show`), the check's output or the phone test's result bundle | Local simulator check |

What these checks do not prove, said plainly: "shows the lock screen" is measured by the user's name read off the phone's screenshot, not by matching every detail; the real iPhone Duo is replaced by the iPhone Duo simulator.

Verify: The local simulator check locks the Mac while the simulator's phone app is connected; the phone's screenshot shows the user's name from the lock screen; the phone test types the password and Return, and the Mac's session reads unlocked within 10 s.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#show-the-lock-screen-on-iphone
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Assumption: UNVERIFIED that the lock screen can be captured and that keys from the Mac app reach it. Before the rest is built, a scripted check on the real Mac locks it, has the Mac app capture one frame (logged as black or not) and type the password from fnox, and reads the session state; if either fails, stop and ask before finding another way. Story 1's local simulator check already relies on typed keys reaching the lock screen.
- Assumption: The Mac's login password is stored in fnox for the local simulator check, never printed or logged; the build agent sets up the fnox entry, but the password value has to come from the Mac's owner once.
- Decision (2026-12-05): No message tells the phone the Mac is locked today, so this story adds one: it takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Risk high: a wrong build could leave the phone unable to unlock the Mac from afar, or send the password anywhere but the lock screen. Extra check beyond the criteria: the "Risk" row above measures that the typed password shows only as dots and appears in no log or test record.
- Decision (2026-12-05): No step of this story needs a person (hitl = false). The lock screen probe is a script, the password is typed by the phone test, and "shows the lock screen" is measured by the stand-in named under Verification, per the initiative's 2026-12-05 Decision that no story needs a person.
- Decision (2026-12-05): No check uses the real iPhone. Every check that ran on the real iPhone (DeviceCheck/run.py) runs on the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac and driven by the simulator test runner and AXe; the Mac-side scripts are unchanged. There is no cable, so no check needs it and this epic adds no "ignore the cable" setting. Applies the initiative's 2026-12-05 Decision that no check uses the real iPhone (initiative-duobook-parity.md, Notes), which replaces the cable Decision.
- Assumption: UNVERIFIED that the simulator's phone app can pair with and connect to the real Mac app (the initiative's first story that needs it proves it), and that the simulator, its test runner and AXe keep working and taking screenshots while the cover hides the simulator's window and while the Mac is locked or its display asleep. The first steps of the local simulator check measure this (the phone's screenshots keep changing); stop and ask if they do not.
- Nothing in this story needs the phone's microphone, speaker or hinge sensor.
