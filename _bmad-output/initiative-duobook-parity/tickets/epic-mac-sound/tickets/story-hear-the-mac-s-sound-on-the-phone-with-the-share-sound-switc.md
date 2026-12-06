---
id: 1
type: story
title: "Hear the Mac's sound on the phone, with the Share sound switch"
parent: epic-mac-sound
covers: [E03-REQ-01, E03-REQ-02, E03-REQ-03, E03-REQ-04, E03-REQ-05, E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-10, E03-REQ-11, E03-REQ-12, E03-REQ-13, E03-REQ-14, E03-REQ-15, E03-REQ-16, E03-REQ-17, E03-REQ-18]
invariants: [INV-1, INV-2, INV-3]
context: []
after: [epic-desktop-strip]
refined: true
hitl: true
risk: medium
---

# Hear the Mac's sound on the phone, with the Share sound switch

## Description

The Mac sends its sound with the picture and the phone plays it in step over USB and Wi-Fi, in the background and with the silent switch on, while the Mac keeps playing; a Share sound switch in the Mac menu turns it off. At the end the user listens on the real Mac and iPhone Duo, which no automated check can do.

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

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E03-REQ-01, E03-REQ-02, E03-REQ-03 | A video plays on the Mac; phone connected by USB, then by Wi-Fi | The phone plays the video's sound and the Mac's speakers keep playing it | Person on the real Mac and iPhone Duo |
| E03-REQ-04 | A video with a flash and a beep at the same moment plays on the Mac | On the phone, the beep is heard at most 90 ms before or 185 ms after the flash | Person films the phone in slow motion and counts frames between flash and beep |
| E03-REQ-05, E03-REQ-14 | Sound queued 300 ms behind its picture | The rule skips queued sound until it is at most 185 ms behind | `cd SidecarKit && swift test` |
| E03-REQ-14 | Each sound message encoded, then decoded | The decoded message equals the original | `cd SidecarKit && swift test` |
| E03-REQ-06, E03-REQ-17 | The Mac app opens with no saved Share sound setting | The menu shows Share sound, switched on | Person |
| E03-REQ-07, E03-REQ-08 | Share sound turned off, then on, while a video plays | The phone goes silent within 1 s; its sound returns within 1 s | Person with a stopwatch |
| E03-REQ-09 | Share sound off; quit and reopen the Mac app | Share sound is still off | Person |
| E03-REQ-10 | Sound capture made to fail, by a way the build plan picks | The picture keeps streaming; the status line says the Mac cannot capture its sound | Person or test, per the plan |
| E03-REQ-11 | A phone app built before this story connects to the new Mac app, then the new phone app connects to an older Mac app | Picture and input work, with no sound | Person |
| E03-REQ-12, E03-REQ-15, E03-REQ-18 | Phone app sent to the background while another app plays music on the phone | The session stays connected; the Mac's sound and the music both play | Person |
| E03-REQ-13 | Phone app brought back to the foreground during playback | The Mac's sound keeps playing | Person |
| E03-REQ-16 | The phone's ring/silent switch set to silent | The Mac's sound still plays from the phone | Person |
| Existing checks | Full test suite and the GitHub simulator check | Both pass | `cd SidecarKit && swift test`; GitHub |

Verify: The user plays a video of someone speaking on the Mac and hears it in step from the phone over USB, then Wi-Fi; with the silent switch on and another app open the sound carries on; Share sound off silences the phone within a second.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-sound/epic-mac-sound.md, section Requirements
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Mac sound

## Notes

- Decision (2026-12-05): Keep Phone/BackgroundAudio.swift and its start and stop calls in Phone/PhoneApp.swift; `appBecameActive` switches the shared phone sound session off today, which E03-REQ-13 must survive (AGENTS.md; confirmed).
- Decision (2026-12-05): New message codes are the next free ones in Wire.swift when this story is built (initiative Notes).
- The two UNVERIFIED assumptions (sound permission, and whether the Mac's volume and mute reach the phone) live in the epic's Notes; the build checks both.
