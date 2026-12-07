---
type: epic
title: "Mac sound plays on the phone"
parent: "initiative-duobook-parity"
covers: ["CAP-2"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-desktop-strip"]
refined: true
risk: medium
status: done
---

# Mac sound plays on the phone

## Description

The Mac sends its sound with the picture and the phone plays it, while the Mac keeps playing; a Share sound switch turns it off.

## Outcome

The user hears the Mac's sound from the iPhone Duo.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

How the sound is captured, encoded and sent is the plan's choice; DuoBook's way is in the research reference. These lines say what must hold.

- **E03-REQ-01 — Sound plays:** WHILE Share sound is on and a phone is connected, the phone app shall play the sound the Mac is playing.
- **E03-REQ-02 — Mac keeps playing:** WHILE the phone plays the Mac's sound, the Mac shall keep playing that sound through its own output.
- **E03-REQ-03 — Both connections:** The phone app shall play the Mac's sound over USB and over Wi-Fi.
- **E03-REQ-04 — In step:** The phone app shall play each sound at most 90 ms before or 185 ms after the picture captured with it.
- **E03-REQ-05 — Catch up:** IF the phone's sound falls more than 185 ms behind the picture, THEN the phone app shall skip queued sound until it is in step.
- **E03-REQ-06 — Share sound switch:** The Mac app's menu shall show a Share sound switch.
- **E03-REQ-07 — Switch off:** WHEN the user turns Share sound off, the phone shall stop playing the Mac's sound within 1 s.
- **E03-REQ-08 — Switch on:** WHEN the user turns Share sound on during a session, the phone shall start playing the Mac's sound within 1 s.
- **E03-REQ-09 — Switch kept:** The Mac app shall keep the Share sound setting when it restarts.
- **E03-REQ-10 — Capture fails:** IF the Mac cannot capture its sound, THEN the Mac app shall stream the picture alone and report the lost sound on its status line.
- **E03-REQ-11 — Older builds:** WHEN a build without sound connects to a build with sound, both apps shall keep the picture and input working without sound.
- **E03-REQ-12 — Background connection:** WHILE the phone app is in the background, the phone app shall keep the session connected as it does today.
- **E03-REQ-13 — Back to the foreground:** WHEN the phone app returns to the foreground during a session, the phone app shall keep playing the Mac's sound.
- **E03-REQ-14 — Tests:** The SidecarKit tests shall cover the sound messages' format and the catch-up rule of E03-REQ-05.
- **E03-REQ-15 — Background sound:** WHILE the phone app is in the background during a session, the phone app shall keep playing the Mac's sound.
- **E03-REQ-16 — Silent switch:** WHILE the phone's ring/silent switch is set to silent, the phone app shall still play the Mac's sound.
- **E03-REQ-17 — Starts on:** The Mac app shall show Share sound on until the user first turns it off.
- **E03-REQ-18 — Other apps' audio:** The phone app shall play the Mac's sound mixed with other apps' audio on the phone.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Hear the Mac's sound on the phone, with the Share sound switch: Mac sends its sound, phone plays it in step over USB and Wi-Fi, in the background and with the silent switch on; proven by SidecarKit tests, the compile checks and the GitHub simulator check, with no person, real iPhone or user's Mac; real-device behaviour listed as untested | E03-REQ-01, E03-REQ-02, E03-REQ-03, E03-REQ-04, E03-REQ-05, E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-10, E03-REQ-11, E03-REQ-12, E03-REQ-13, E03-REQ-14, E03-REQ-15, E03-REQ-16, E03-REQ-17, E03-REQ-18 | INV-1, INV-2, INV-3 | — |

## Done when

Only logic tests count: `swift test`, the compile checks and the GitHub simulator check; no check uses a person, the real iPhone or the user's Mac (initiative Notes, 2026-12-05).

- The GitHub simulator check finds the stand-in Mac's tone in the sound the phone app hands to its speaker, in the background and after the app returns, and the tone stops and returns within 1 s when the stand-in Mac stops and restarts it.
- The phone app's sound category is the one iOS's silent switch does not mute, with mixing with other apps on (no switch is moved).
- `cd SidecarKit && swift test` covers the sound messages, the catch-up rule, the sound-to-picture scheduling rule, the Share sound setting (starts on, kept), the rule that decides whether the Mac sends sound, and the capture-failure rule and status text, and passes.
- Both apps compile.
- Untested, for the user to try himself: the Mac's real sound captured and sent, its speakers still playing, sound over USB, sync on the real iPhone, the Share sound menu item, the capture-failure status line on the real Mac, mixed old and new builds, and background, silent-switch and other-app sound on the real iPhone (story 1 lists them).

## Boundaries

- Non-goal: silencing the Mac while the phone plays (user decision 2026-12-05).
- Non-goal: the Viewer plays no sound; it runs on the Mac, which already plays it (2026-12-05).
- Touch point: this epic changes the incoming-message handling in PhoneApp.swift and HostController.swift after epic-desktop-strip does.
- Touch point: the Share sound switch starts in the Mac menu; epic-mac-window moves it into Screen & Privacy.
- Touch point: the phone's audio session settings, shared with epic-dictation; whichever is built second shall keep the other working (no build-order wait; user 2026-12-05).
- Touch point: the Mac's screen recording and menu, shared with epic-display-choice; whichever is built second shall keep the other working (no build-order wait; user 2026-12-05).
- Touch point: the story extends PhoneSimTests (the stand-in Mac sends sound) and moves the Mac's sound decisions into SidecarKit; other epics extend the same files.
- Touch point: Phone/BackgroundAudio.swift and its start and stop calls in Phone/PhoneApp.swift share the phone's audio session with Mac sound; `appBecameActive` deactivates that session today, and AGENTS.md forbids removing any of them.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-2) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row "Mac sound" (ScreenCaptureKit system sound without its own, AAC-ELD 96 kbit/s 48 kHz stereo)
- code — SidecarKit/Sources/SidecarKit/Wire.swift (`Message.decode` returns nil for unknown message types)
- code — Phone/BackgroundAudio.swift, Phone/PhoneApp.swift (`appBecameActive`, `appEnteredBackground`)
- code — Host/ScreenCapture.swift (captures the picture only today)

## Notes

- Decision (2026-12-05): The phone keeps playing the Mac's sound while the phone app is in the background, as a music app does (user).
- Decision (2026-12-05): The phone plays the Mac's sound with its ring/silent switch on silent, as video apps do (user).
- Decision (2026-12-05): Share sound is on the first time the Mac app opens (user).
- Decision (2026-12-05): "In step" means sound at most 90 ms ahead of or 185 ms behind its picture, the acceptability limits of ITU-R BT.1359 (user).
- Decision (2026-12-05): No `Wire.protocolVersion` raise: an older phone ignores message types it does not know (Wire.swift) (user).
- Decision (2026-12-05): The phone mixes the Mac's sound with other apps' audio, as the background silence already does (user).
- Decision (2026-12-05): No epic PRD, UX design or architecture design: personal stakes, the initiative settles the behaviour, and the only screen change is one Mac menu switch (approved with the split).
- Decision (2026-12-05): The story waits on epic-desktop-strip, per the initiative's build order (laptop deck, then desktop strip, then Mac sound) and their shared message handling.
- Decision (2026-12-05): No new wait on epic-dictation or epic-display-choice; each shares code with this epic and carries a matching warning instead (user).
- Decision (2026-12-05): One story, "Hear the Mac's sound on the phone, with the Share sound switch": one video checks it all in one sitting, and the switch is too small to stand alone (user).
- Decision (2026-12-05): No person checks this epic: story 1 is hitl = false and proven by SidecarKit tests, the GitHub simulator check, the device check (DeviceCheck/run.py with PhoneUITests) and scripted Mac checks, with a named stand-in where a sound cannot be measured as heard; this replaces "the user listens on the real devices" (initiative Notes, Decision "No story needs a person", 2026-12-05).
- Decision (2026-12-05): No check uses the real iPhone: the checks that used DeviceCheck/run.py run on the iPhone Duo simulator on this Mac, connected to the real Mac app and driven by the simulator test runner and AXe; Mac-side scripted checks stay; the USB check is dropped and the ignore-the-cable setting is no longer used by this epic. This replaces the cable Decision for this epic (initiative Notes, Decision "no check uses the real iPhone", 2026-12-05).
- Decision (2026-12-05): No test uses the user's Mac: the epic's Mac-side and local simulator checks are deleted; the Mac's sound decisions move into SidecarKit for `swift test`, the phone side is checked by the GitHub simulator check, and what only the real Mac or iPhone shows is listed as untested in story 1 (initiative Notes, Decision "no test uses the user's Mac", 2026-12-05). This replaces the "no check uses the real iPhone" Decision above.
- Assumption: UNVERIFIED that capturing the Mac's sound needs no permission beyond Screen Recording.
- Assumption: UNVERIFIED that the captured sound is taken before the Mac's volume and mute apply; if so, the phone's volume buttons set its loudness and the Extra keys' volume keys change only the Mac.
- Decision (2026-12-06): Closed as done (user, via the coordinator), after the closure check on pull request 4, branch `feat/mac-sound`, commit `a05a3de`. No retrospective was run: the user does not want one. Two independent reads of the story's first commit, `beb675d`, found 16 of the 18 requirements built and INV-1, INV-2 and INV-3 holding: sound took the next free message code, 13, with nothing old changed; `Wire.protocolVersion` stays 1 and a build from before this epic skips code 13 without losing the messages after it; the sound is captured with public ScreenCaptureKit settings only. Both reads found E03-REQ-05 and E03-REQ-10 only partly built, so the closure check required two fixes on the pull request before closing. Fix 1 (`388fe72`, E03-REQ-05 and E03-REQ-01): after dropping late sound the phone resumed only with sound much nearer its picture than the 185 ms limit, so sound that played before a Wi-Fi stall could stay off for as long as the picture kept moving; it now also resumes inside the limit once the sound no longer gains on the picture, and still plays nothing over the limit (`testSoundThatPlayedBeforeAStallPlaysAgainAfterIt`, which asks the rule as the phone's player does, 10 ms ahead, with sound handed over 1 to 80 ms after its last moment). Fix 2 (`a13b8a0`, E03-REQ-10): a stop of the screen capture that macOS blames on the sound ended the session; the Mac app now starts the picture again alone and reports the lost sound on its status line, and any other stop ends the session as before (`SoundCaptureRule.afterStop`; `testAStopMacOSBlamesOnTheSoundGoesOnWithThePictureAlone`, `testAnyOtherStopEndsTheSession`). Both fixes were read again on `a05a3de` and do what they say; the Mac app's side of fix 2 compiles and is untested. On `a05a3de` GitHub run 47729878363 passed the logic tests and the compile checks (327 logic tests by the coordinator's local count) and the Claude review, run 47729878309, found nothing blocking. The `Done when` lines on `swift test`, on both apps compiling and on the untested list hold on that evidence. The two lines that rest on the simulator check are not shown; the next Decision says why the epic closed without them.
- Decision (2026-12-06): The simulator check does not hold up closing this epic (user, relayed by the coordinator, in the user's words: "No, we're not waiting 50 minutes ever." and "If it's unrelated to the app, we move forward."). What the check showed when the epic closed: it has not passed on any commit of pull request 4. Its one finished run, 47722540309 on `beb675d`, was the first run ever of the four sound tests. `testSoundEachBeepStartsWithItsPicture` passed; the other three failed, every tenth of a second reading "no tone" (read in the run's log). So neither the tone found second by second, in the background and after the return, and stopping and returning within 1 s, nor the sound category with mixing on, has been shown by a test. The coordinator's reading, inferred and not shown: the measuring was at fault, not the sound. The passing test's readings have the tone starting every 2.000 s as sent and each beep 100 to 103 ms after its picture, and the measuring code, which is built only for the simulator, gave its probe a sample rate read before the sound engine started. Commit `a05a3de` changes that measuring code only; its simulator run was still going when the epic closed. Its result is read when it lands: if the three tests fail again, the app's sound may be at fault, and that is fixed in the next pull request (the coordinator's reading of the user's words).
- Not blocking, left as follow-ups (2026-12-06): an output slower than about 150 ms, as many wireless headphones are, plays none of the Mac's sound, which follows from the 185 ms limit and needs the user's decision once he has tried device-checklist step 30 (DW-14); when capture starts but macOS delivers no sound, nothing notices and the status line says nothing; a capture start that fails for a reason other than the sound or a refused permission goes on without sound and blames the sound; the Mac captures its sound even with Share sound off, and only the sending stops; the simulator's background test accepts the tone in 80% of the seconds before and after the background minute, where story 1 says 90%; a return to the app in the instant the player is starting may lose a fraction of a second of sound, and no test fails if `appBecameActive` stops keeping the sound session on; with a still screen and a link stall of a second or more, the sound that piled up plays late for up to 1 s; sound is sent uncompressed, about 1.5 Mbit/s; that macOS stamps sound and picture on one clock is UNVERIFIED on a real Mac; the deferred-work ledger still lists DW-13, DW-15 and DW-16 as open. First things to try on the real devices: that the phone plays the Mac's sound at all, and that it comes back after a Wi-Fi stall while a video plays (device-checklist steps 27 to 38).
