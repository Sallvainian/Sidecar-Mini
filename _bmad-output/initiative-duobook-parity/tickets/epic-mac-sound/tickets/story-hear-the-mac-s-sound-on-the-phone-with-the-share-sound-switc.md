---
id: 1
type: story
title: "Hear the Mac's sound on the phone, with the Share sound switch"
parent: epic-mac-sound
covers: [E03-REQ-01, E03-REQ-02, E03-REQ-03, E03-REQ-04, E03-REQ-05, E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-10, E03-REQ-11, E03-REQ-12, E03-REQ-13, E03-REQ-14, E03-REQ-15, E03-REQ-16, E03-REQ-17, E03-REQ-18]
invariants: [INV-1, INV-2, INV-3]
context: [DeviceCheck/probe.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift]
after: [epic-desktop-strip]
refined: true
hitl: false
risk: medium
---

# Hear the Mac's sound on the phone, with the Share sound switch

## Description

The Mac sends its sound with the picture and the phone plays it in step over USB and Wi-Fi, in the background and with the silent switch on, while the Mac keeps playing; a Share sound switch in the Mac menu turns it off. Automated checks prove it: SidecarKit tests, the GitHub simulator check, a simulator check on this Mac against the real Mac app, and scripted checks on the Mac; no person listens or looks, and no check uses the real iPhone.

## Requirements

- **E03-REQ-01 — Sound plays:** WHILE Share sound is on and a phone is connected, the phone app shall play the sound the Mac is playing.
- **E03-REQ-02 — Mac keeps playing:** WHILE the phone plays the Mac's sound, the Mac shall keep playing that sound through its own output.
- **E03-REQ-03 — Over USB:** The phone app shall play the Mac's sound while connected over USB.
- **E03-REQ-03 — Over Wi-Fi:** The phone app shall play the Mac's sound while connected over Wi-Fi.
- **E03-REQ-04 — Not early:** The phone app shall play each sound at most 90 ms before the picture captured with it.
- **E03-REQ-04 — Not late:** The phone app shall play each sound at most 185 ms after the picture captured with it.
- **E03-REQ-05 — Catch up:** IF the phone's sound falls more than 185 ms behind the picture, THEN the phone app shall skip queued sound until it is in step.
- **E03-REQ-06 — Switch in the menu:** The Mac app's menu shall show a Share sound switch.
- **E03-REQ-07 — Switch off:** WHEN the user turns Share sound off, the phone shall stop playing the Mac's sound within 1 s.
- **E03-REQ-08 — Switch on:** WHEN the user turns Share sound on during a session, the phone shall start playing the Mac's sound within 1 s.
- **E03-REQ-09 — Switch kept:** The Mac app shall keep the Share sound setting when it restarts.
- **E03-REQ-17 — Starts on:** The Mac app shall show Share sound on until the user first turns it off.
- **E03-REQ-10 — Picture survives:** IF the Mac cannot capture its sound, THEN the Mac app shall keep streaming the picture.
- **E03-REQ-10 — Status line:** IF the Mac cannot capture its sound, THEN the Mac app's status line shall say that the Mac cannot capture its sound.
- **E03-REQ-11 — Older phone app, picture:** WHEN a phone app without sound connects, the Mac app shall stream the picture as before.
- **E03-REQ-11 — Older phone app, input:** WHEN a phone app without sound connects, the Mac app shall accept its input as before.
- **E03-REQ-11 — Older Mac app, picture:** WHEN the phone app connects to a Mac app without sound, the phone app shall show the picture as before.
- **E03-REQ-11 — Older Mac app, input:** WHEN the phone app connects to a Mac app without sound, the phone app shall send input as before.
- **E03-REQ-12 — Background connection:** WHILE the phone app is in the background, the phone app shall keep the session connected.
- **E03-REQ-15 — Background sound:** WHILE the phone app is in the background during a session, the phone app shall keep playing the Mac's sound.
- **E03-REQ-13 — Back to the foreground:** WHEN the phone app returns to the foreground during a session, the phone app shall keep playing the Mac's sound.
- **E03-REQ-16 — Silent switch:** WHILE the phone's ring/silent switch is set to silent, the phone app shall still play the Mac's sound.
- **E03-REQ-18 — Other apps' audio:** The phone app shall play the Mac's sound mixed with other apps' audio on the phone.
- **E03-REQ-14 — Message tests:** The SidecarKit tests shall check that each sound message decodes to the message that was encoded.
- **E03-REQ-14 — Catch-up tests:** The SidecarKit tests shall check the catch-up rule of E03-REQ-05.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate), `INV-3` (Private API)
- Must not change: the picture, pointer, trackpad and keyboard behaviour.
- Must not change: the phone's background silence that keeps the session connected; the epic's Boundaries name its files.
- Must not change: the order the Mac and phone handle incoming messages that epic-desktop-strip leaves.

## Verification

No check needs a person and no check uses the real iPhone (initiative Notes, 2026-12-05). The "local simulator check" runs on this Mac, not on GitHub: the iPhone Duo simulator runs the phone app connected over Wi-Fi to the real Mac app on the same Mac, driven by the simulator test runner (`xcodebuild test` with `PhoneSimTests`) and AXe; a script on this Mac (the build plan picks its file) starts it, plays sounds and reads the Mac side. "The phone app's output" means the sound the phone app hands to its speaker, measured inside the app; the simulator has no speaker of its own (its sound comes out of the Mac), so no check measures sound in the room or at an ear.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E03-REQ-01, E03-REQ-03 (Wi-Fi) | The script plays a test tone on the Mac (1 kHz, 1 s on, 1 s off, for 20 s) while the simulator's phone app is connected to the real Mac app over Wi-Fi | The tone's frequency is found in the phone app's output in at least 18 of the 20 "on" seconds and in none of the "off" seconds | Local simulator check: the test runner reads the phone app's measurement of its own output. Stand-in: what the app hands to the speaker, not the sound in the air |
| E03-REQ-03 (USB) | Not run: the simulator has no USB cable | — | UNVERIFIED. Stand-in: the sound travels as ordinary messages on the same connection code as the picture, and this story does not change the USB code; Wi-Fi carries the same messages (initiative Notes, 2026-12-05) |
| E03-REQ-02 | The same tone, while the phone app plays it | The tone is found in a recording of the Mac's own output that leaves out the Simulator app's sound; the Mac's default output device, volume and mute are the same as before the run | Scripted Mac check: `DeviceCheck/probe.swift` records chosen apps' sound with ScreenCaptureKit; `osascript -e 'get volume settings'` and `system_profiler SPAudioDataType` read volume, mute and output device. Stand-in: what macOS sends to its output, not the speakers' sound |
| E03-REQ-04 | The probe window on the phone's picture of the Mac turns white and plays a 50 ms beep in the same instant, every 2 s, 20 times | For every flash, the beep starts in the phone app's output at most 90 ms before and at most 185 ms after the white picture appears on the simulator's screen | Local simulator check: the phone app logs when each white frame is shown and when each beep starts in its output, plus the output delay iOS reports. Stand-in: timing inside the simulator, not sound reaching an ear; UNVERIFIED that a real iPhone's screen and speaker delays match the simulator's |
| E03-REQ-01, E03-REQ-13, E03-REQ-15 | The stand-in Mac sends sound messages carrying a 1 kHz tone; the app goes to the background for a minute, then returns | The tone is found in the phone app's output before, during and after the background minute | GitHub simulator check: `PhoneSimTests/StandInMac.swift` sends the sound; `PhoneSimTests/SimulatorCheckUITests.swift` reads the app's measurement |
| E03-REQ-05, E03-REQ-14 | Sound queued 300 ms behind its picture | The rule skips queued sound until it is at most 185 ms behind | `cd SidecarKit && swift test` |
| E03-REQ-14 | Each sound message encoded, then decoded | The decoded message equals the original | `cd SidecarKit && swift test` |
| E03-REQ-11 (framing) | A stream of picture, sound and input messages read by a decoder that treats the sound codes as unknown, as a build before this story does | Every picture and input message comes out, in order | `cd SidecarKit && swift test` |
| E03-REQ-06, E03-REQ-17 | The script saves and removes the Mac app's Share sound setting (`defaults`), restarts the Mac app, then puts the setting back | The Mac app's menu has an item named Share sound with a check mark | Scripted Mac check: `osascript` (System Events, macOS Accessibility) reads the menu item and its mark |
| E03-REQ-07, E03-REQ-08 | While the tone plays, the script clicks Share sound off, waits 5 s, then clicks it on, through macOS Accessibility | The tone leaves the phone app's output within 1 s of the off click and returns within 1 s of the on click | Local simulator check: the click times against the phone app's output measurement; the simulator and the Mac share one clock |
| E03-REQ-09 | The script turns Share sound off, quits and reopens the Mac app, then turns it back on | After reopening, the menu item has no check mark and `defaults read` shows the setting off | Scripted Mac check: `osascript` (System Events) and `defaults read` |
| E03-REQ-10 | The script restarts the Mac app with a test launch setting that makes sound capture fail (the build plan names it); the simulator's phone app connects | The Mac's log shows picture frames still sent and the phone app still shows the picture; the Mac's status line, read through Accessibility, says it cannot capture its sound; no tone in the phone app's output | Local simulator check |
| E03-REQ-11 (older phone app) | The script builds the phone app for the simulator from the commit before this story in a temporary git worktree, installs it with `xcrun simctl install`, connects it to the new Mac app and taps and drags on the picture with AXe, then reinstalls the new build | The Mac's log shows the session and picture frames sent, and the probe window records the tap and drag as clicks | Local simulator check |
| E03-REQ-11 (older Mac app) | The stand-in Mac sends no sound messages, as a Mac app built before this story does | The existing connect, touch, keyboard and trackpad tests pass unchanged | GitHub simulator check. Stand-in: the stand-in Mac plays the older Mac app |
| E03-REQ-12, E03-REQ-15, E03-REQ-18 | While the tone plays, a second sound source starts in the simulator (the build plan picks it, for example the test runner playing its own tone); the test runner sends the app to the background for 60 s | The Mac's log shows no session end; the tone is found in the phone app's output in at least 90% of the "on" seconds while in the background; the phone app reports other audio playing (iOS `isOtherAudioPlaying`) and its sound settings mix with other apps | Local simulator check. Stand-in for E03-REQ-18: iOS reports the other source playing; its own sound is not measured. UNVERIFIED that the simulator reports other audio as a real iPhone does |
| E03-REQ-13 | The test runner brings the app back to the foreground | The tone is found in the phone app's output for the next 10 s | Local simulator check |
| E03-REQ-16 | The simulator has no ring/silent switch, and no test can move a real one | While the Mac's sound plays, the phone app's sound category is `playback`, the iOS category the silent switch does not mute | Local simulator check reads the category. Stand-in: no switch is moved; UNVERIFIED on a real iPhone |
| Existing checks | Full test suite and the GitHub simulator check | Both pass | `cd SidecarKit && swift test`; GitHub |

Verify: `cd SidecarKit && swift test`, the GitHub simulator check and the local simulator check on this Mac (iPhone Duo simulator connected to the real Mac app) all pass: the Mac's test tone is found in the phone app's output over Wi-Fi, in the background and after returning, and still in the Mac's own output; every beep is within 90 ms before to 185 ms after its flash; Share sound off and on take effect within 1 s. The USB half of E03-REQ-03 is not run.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-sound/epic-mac-sound.md, section Requirements
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Mac sound

## Notes

- Decision (2026-12-05): Keep Phone/BackgroundAudio.swift and its start and stop calls in Phone/PhoneApp.swift; `appBecameActive` switches the shared phone sound session off today, which E03-REQ-13 must survive (AGENTS.md; confirmed).
- Decision (2026-12-05): New message codes are the next free ones in Wire.swift when this story is built (initiative Notes).
- Decision (2026-12-05): hitl = false; every check in Verification is automated and none waits on a person, per the initiative's Decision "No story needs a person" (initiative Notes, 2026-12-05).
- Decision (2026-12-05): Where a check cannot measure what a person would hear, it measures a stand-in and says so in its row: the sound the phone app hands to the speaker, the Mac's output, iOS's sound category for the silent switch (initiative Notes, 2026-12-05).
- Assumption: The phone app gives the simulator checks its sound measurements (tone found per second, beep and flash times, sound category, other audio playing) only when launched with a test launch setting; the build plan picks how.
- Decision (2026-12-05): No check uses the real iPhone: the device-check rows now run on the iPhone Duo simulator on this Mac, connected to the real Mac app and driven by the simulator test runner and AXe; Mac-side scripted checks stay; the USB check is dropped (USB half of E03-REQ-03 UNVERIFIED) and the ignore-the-cable setting is no longer needed by this story (initiative Notes, Decision "no check uses the real iPhone", 2026-12-05). UNVERIFIED that the simulator app can pair with and connect to the real Mac app (initiative Notes).
- Assumption: UNVERIFIED that the terminal running the local check already has the macOS Accessibility permission (for the menu clicks) and the Screen Recording permission the probe needs to record the Mac's output; without them those steps are skipped.
- Assumption: UNVERIFIED that ScreenCaptureKit can leave the Simulator app's sound out of the recording of the Mac's output; if not, E03-REQ-02 falls back to checking output device, volume and mute only.
- The two UNVERIFIED assumptions (sound permission, and whether the Mac's volume and mute reach the phone) live in the epic's Notes; the build checks both.
