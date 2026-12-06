---
id: 1
type: story
title: "Hear the Mac's sound on the phone, with the Share sound switch"
parent: epic-mac-sound
covers: [E03-REQ-01, E03-REQ-02, E03-REQ-03, E03-REQ-04, E03-REQ-05, E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-10, E03-REQ-11, E03-REQ-12, E03-REQ-13, E03-REQ-14, E03-REQ-15, E03-REQ-16, E03-REQ-17, E03-REQ-18]
invariants: [INV-1, INV-2, INV-3]
context: [PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift, SidecarKit/Sources/SidecarKit/Wire.swift]
after: [epic-desktop-strip]
refined: true
hitl: false
risk: medium
---

# Hear the Mac's sound on the phone, with the Share sound switch

## Description

The Mac sends its sound with the picture and the phone plays it in step over USB and Wi-Fi, in the background and with the silent switch on, while the Mac keeps playing; a Share sound switch in the Mac menu turns it off. Logic tests prove it: SidecarKit tests, the compile checks and the GitHub simulator check against the stand-in Mac; no check uses a person, the real iPhone or the user's Mac. What only the real devices show is listed as untested for the user to try.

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

Only logic tests prove this story: `cd SidecarKit && swift test`, the compile checks, and the GitHub simulator check (`PhoneSimTests` against the stand-in Mac, run by GitHub, never on this Mac). No check needs a person, uses the real iPhone or uses the user's Mac (initiative Notes, 2026-12-05). "The phone app's output" means the sound the phone app hands to its speaker, measured inside the app; no check measures sound in the air. To make the Mac's decisions testable, the build moves them into SidecarKit: the Share sound setting (its default and how it is saved), the rule that decides whether the Mac sends sound, the status-line text when sound capture fails, and the rule that schedules each sound against its picture.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E03-REQ-01, E03-REQ-03 (Wi-Fi) | The stand-in Mac connects to the phone app over the simulator's network and sends sound messages carrying a 1 kHz tone (1 s on, 1 s off, for 20 s) | The tone's frequency is found in the phone app's output in at least 18 of the 20 "on" seconds and in none of the "off" seconds | GitHub simulator check: `PhoneSimTests/StandInMac.swift` sends the sound; `PhoneSimTests/SimulatorCheckUITests.swift` reads the phone app's measurement. Stand-in: the stand-in Mac plays the Mac app |
| E03-REQ-04 | Pictures and sound with matching capture times, with the phone's reported output delay from 0 to 200 ms | The scheduling rule plays each sound at most 90 ms before and at most 185 ms after its picture is shown | `cd SidecarKit && swift test` (rule moved into SidecarKit) |
| E03-REQ-04 | The stand-in Mac sends picture frames and sound with matching capture times | For every frame, the phone app's log shows its matching sound starting in the output at most 90 ms before and at most 185 ms after the frame is shown | GitHub simulator check. Stand-in: timing inside the simulator, not a real iPhone's screen and speaker |
| E03-REQ-05, E03-REQ-14 | Sound queued 300 ms behind its picture | The rule skips queued sound until it is at most 185 ms behind | `cd SidecarKit && swift test` |
| E03-REQ-14 | Each sound message encoded, then decoded | The decoded message equals the original | `cd SidecarKit && swift test` |
| E03-REQ-17 | The Share sound setting read from an empty settings store | It reads on | `cd SidecarKit && swift test` (setting moved into SidecarKit; the test uses its own settings store, never the Mac's) |
| E03-REQ-09 | Share sound saved off in a test settings store, then read by a fresh instance | It reads off | `cd SidecarKit && swift test` |
| E03-REQ-07, E03-REQ-08 (Mac's rule) | Share sound turned off, then on, while sound buffers arrive from capture | The rule sends no sound buffer after the switch is off and sends the next buffer after it is on | `cd SidecarKit && swift test` (rule moved into SidecarKit) |
| E03-REQ-07, E03-REQ-08 (phone) | While the tone plays, the stand-in Mac stops sending sound as the Mac does when Share sound is off, waits 5 s, then starts again | The tone leaves the phone app's output within 1 s of the stop and returns within 1 s of the restart | GitHub simulator check |
| E03-REQ-10 | The sound-capture-failed rule is given a capture failure during a session | Picture streaming is kept on, sound is off, and the status-line text says the Mac cannot capture its sound | `cd SidecarKit && swift test` (rule and text moved into SidecarKit) |
| E03-REQ-11 (framing) | A stream of picture, sound and input messages read by a decoder that treats the sound codes as unknown, as a build before this story does | Every picture and input message comes out, in order | `cd SidecarKit && swift test` |
| E03-REQ-11 (older Mac app) | The stand-in Mac sends no sound messages, as a Mac app built before this story does | The existing connect, touch, keyboard and trackpad tests pass unchanged | GitHub simulator check. Stand-in: the stand-in Mac plays the older Mac app |
| E03-REQ-01, E03-REQ-12, E03-REQ-13, E03-REQ-15 | While the stand-in Mac sends the tone, the app goes to the background for a minute, then returns | The session stays connected; the tone is found in the phone app's output in at least 90% of the "on" seconds before, during and for 10 s after the background minute | GitHub simulator check |
| E03-REQ-16, E03-REQ-18 | While the tone plays | The phone app's sound category is `playback` (the iOS category the silent switch does not mute) with mixing with other apps turned on | GitHub simulator check reads the category and option. Stand-in: no switch is moved and no other app plays |
| E03-REQ-06 and the rest | The Mac app and phone app build | Both compile | The compile checks for `SidecarHost` and `SidecarPhone` |
| Existing checks | Full test suite and the GitHub simulator check | Both pass | `cd SidecarKit && swift test`; GitHub |

### Untested: the user tries this himself

These need the real Mac or the real iPhone, which no check may use (initiative Notes, 2026-12-05):

- The Mac capturing its real sound and sending it (E03-REQ-01), and its speakers still playing (E03-REQ-02).
- Sound over USB (USB half of E03-REQ-03).
- Sound in step with the picture on the real iPhone's screen and speaker (E03-REQ-04).
- The Share sound item in the Mac menu, ticked on first launch, clicked off and on during a session, and still off after the Mac app restarts (E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-17).
- The status line when the real Mac cannot capture its sound (E03-REQ-10).
- An older phone app connected to the new Mac app, and the new phone app connected to an older Mac app, on the real devices (E03-REQ-11).
- Sound in the background and back in the foreground, with the silent switch on and another app playing, on the real iPhone (E03-REQ-12, E03-REQ-13, E03-REQ-15, E03-REQ-16, E03-REQ-18).

Verify: `cd SidecarKit && swift test`, the compile checks and the GitHub simulator check pass: the stand-in Mac's tone is found in the phone app's output, in the background and after returning, and stops and returns within 1 s; the scheduling rule keeps each sound within 90 ms before to 185 ms after its picture; the Share sound setting, sending rule and capture-failure rule pass their tests. What only the real Mac or iPhone shows is listed as untested.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-sound/epic-mac-sound.md, section Requirements
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Mac sound

## Notes

- Decision (2026-12-05): Keep Phone/BackgroundAudio.swift and its start and stop calls in Phone/PhoneApp.swift; `appBecameActive` switches the shared phone sound session off today, which E03-REQ-13 must survive (AGENTS.md; confirmed).
- Decision (2026-12-05): New message codes are the next free ones in Wire.swift when this story is built (initiative Notes).
- Decision (2026-12-05): hitl = false; every check in Verification is automated and none waits on a person, per the initiative's Decision "No story needs a person" (initiative Notes, 2026-12-05).
- Decision (2026-12-05): Where a check cannot measure what a person would hear, it measures a stand-in and says so in its row: the sound the phone app hands to the speaker, iOS's sound category for the silent switch (initiative Notes, 2026-12-05).
- Assumption: The phone app gives the simulator checks its sound measurements (tone found per second, beep and flash times, sound category, other audio playing) only when launched with a test launch setting; the build plan picks how.
- Decision (2026-12-05): No check uses the real iPhone: the device-check rows now run on the iPhone Duo simulator on this Mac, connected to the real Mac app and driven by the simulator test runner and AXe; Mac-side scripted checks stay; the USB check is dropped (USB half of E03-REQ-03 UNVERIFIED) and the ignore-the-cable setting is no longer needed by this story (initiative Notes, Decision "no check uses the real iPhone", 2026-12-05). UNVERIFIED that the simulator app can pair with and connect to the real Mac app (initiative Notes).
- Decision (2026-12-05): No test uses the user's Mac: every check on the Mac and every check of the simulator against the real Mac app is deleted; the Share sound setting, the send-sound rule, the capture-failure rule and text, and the sound scheduling rule move into SidecarKit so `swift test` proves them; what only the real Mac or iPhone shows is listed under "Untested: the user tries this himself" (initiative Notes, Decision "no test uses the user's Mac", 2026-12-05). This replaces the "no check uses the real iPhone" Decision above for this story.
- Assumption: UNVERIFIED that the stand-in Mac can send sound and picture frames with capture times the phone app plays; today it sends one empty video frame.
- The two UNVERIFIED assumptions (sound permission, and whether the Mac's volume and mute reach the phone) live in the epic's Notes; the build checks both.
