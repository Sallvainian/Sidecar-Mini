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

With the lock screen switch on, a locked Mac shows its lock screen on the phone and unlocks with the password typed there, then the live picture returns; with it off the phone shows a plain "Mac is locked" message. It reuses story 1's lock watching; its decisions live in SidecarKit and are proven by `swift test`, the phone's screens and typing by the GitHub simulator check, and capturing and unlocking the real lock screen is left for the user to try.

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

Only logic tests run: no test touches the user's Mac. The lock screen decisions move into SidecarKit as a rules type (for example `LockScreenRules`): it takes the Mac locked or unlocked, a phone connected or connecting, the switch and whether the display is asleep, and returns actions (wake the display, tell the phone "locked, with picture", "locked, no picture" or "unlocked", keep or stop the picture). The switch's first-launch value and storage use story 1's SidecarKit settings type.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-19, 33 | Settings type on an empty throwaway store; set the lock screen switch off; open a new settings object on the same store | On at first and off after | `swift test` |
| E10-REQ-20 | Rules: Mac locks while connected with the switch on; separately, the phone connects to a locked Mac | Tell the phone "locked, with picture" and keep the picture both times | `swift test` |
| E10-REQ-21 | Rules: locked, display asleep, the phone needs the picture | Wake the display before sending | `swift test` |
| E10-REQ-23, 24 | Rules: Mac unlocks after "with picture" and after "no picture" | Tell the phone "unlocked" both times | `swift test` |
| E10-REQ-24 | Rules: Mac locked with the switch off | Tell the phone "locked, no picture" and stop the picture | `swift test` |
| E10-REQ-20, 24 | Wire test: the new Mac-locked message in each state | Encodes and decodes to the same value; its code is new, no existing code reused | `swift test` |
| E10-REQ-20, 34 | Stand-in Mac sends "locked, with picture", then frames | Phone shows the picture, not the "Mac is locked" message | GitHub simulator check |
| E10-REQ-24, 34 | Stand-in Mac sends "locked, no picture" | Phone shows "Mac is locked" and no picture | GitHub simulator check |
| E10-REQ-23, 24 | Stand-in Mac sends "unlocked" after each | Phone shows the live picture again | GitHub simulator check |
| E10-REQ-22 | While the phone shows the lock screen, the phone test types a sample password and Return on the phone's keyboard | The stand-in Mac receives those keys and Return as ordinary key messages, in order | GitHub simulator check |
| Risk | Same | The GitHub job finds the sample password nowhere in the simulator's log | GitHub simulator check |
| — | Compile check, Mac: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` | Builds with the new wiring | Compile check |
| — | Compile check, phone: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` | Builds | Compile check |

**Untested: the user tries this himself**

- The Mac's lock screen being captured and shown on the phone (E10-REQ-20).
- The asleep display waking for it (E10-REQ-21).
- macOS accepting the password typed on the phone and unlocking, a wrong password leaving it locked, and the live picture returning (E10-REQ-22, 23).
- The Mac noticing its own lock and unlock, and "Mac is locked" with the switch off on the real Mac (E10-REQ-24).
- The switch on the Screen & Privacy page and the setting surviving a real restart (E10-REQ-19, 33).
- The password showing only as dots in the Mac's password field and in no Mac log.

Verify: `cd SidecarKit && swift test` passes with the lock screen rule, settings and Mac-locked message tests; the GitHub simulator check shows the lock screen picture, "Mac is locked" and the return to live from the stand-in Mac, and the typed keys reaching it; both compile checks pass. Capturing and unlocking the real Mac's lock screen is untested and left for the user to try.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#show-the-lock-screen-on-iphone
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Assumption: UNVERIFIED that the lock screen can be captured and that keys from the Mac app reach it; no test may lock the user's Mac, so the user tries it first after the build. If either fails, stop and ask before finding another way.
- Decision (2026-12-05): No message tells the phone the Mac is locked today, so this story adds one: it takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Risk high: a wrong build could leave the phone unable to unlock the Mac from afar, or send the password anywhere but the lock screen. Extra check beyond the criteria: the "Risk" row checks the phone side keeps the typed password out of its log; the Mac side stays untested.
- Decision (2026-12-05): The lock screen decisions move into SidecarKit so `swift test` can prove them; `Host/` keeps only the macOS calls.
- Decision (2026-12-05): No test uses the user's Mac. Every local, simulator-on-this-Mac and scripted Mac check is deleted; the only checks are SidecarKit `swift test`, the compile checks and the GitHub simulator check (PhoneSimTests against the stand-in Mac, run by GitHub). Decision logic moves into SidecarKit so `swift test` can prove it, and what only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false. Applies the initiative's 2026-12-05 Decision that no test uses the user's Mac (initiative-duobook-parity.md, Notes), which replaces the real-iPhone, cable and local simulator check Decisions.
- Nothing in this story needs the phone's microphone, speaker or hinge sensor.

