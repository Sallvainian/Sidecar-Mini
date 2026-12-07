---
title: "Hear the Mac's sound on the phone, with the Share sound switch"
type: feature
ticket: '1'
created: '2026-12-06'
status: done
baseline_revision: '29e157e6d4b24a9985a0d320f224ddf543800703'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-mac-sound/tickets/story-hear-the-mac-s-sound-on-the-phone-with-the-share-sound-switc.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-mac-sound/epic-mac-sound.md
  - PhoneSimTests/StandInMac.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - SidecarKit/Sources/SidecarKit/Wire.swift
warnings: [oversized]
deferred:
  - summary: >-
      The four simulator sound tests and the phone's sound player have been compiled and never run, so everything they alone prove is unverified until GitHub runs the simulator check.
    evidence: |-
      By the ticket, no simulator test runs on the user's Mac. Unproven until GitHub's job "Phone app in the iPhone Duo simulator" runs with this change: that the app's
      player starts on the runner's simulator at all (it needs a sound output there), that the tone is found second by second, that a beep starts within the limits of its
      picture frame, that the tone stops and returns within 1 s, and that it plays on through a minute in the background (E03-REQ-01, -03, -04, -07, -08, -12, -13, -15,
      -16, -18 on the phone's side). Things the tests rest on that reading cannot settle: the test and the app sharing one uptime clock in the simulator; the engine's
      output tap giving times on that clock; XCUITest reading an accessibility value a few thousand characters long; the simulator reporting an output delay under about
      150 ms. Each test says which of these failed. Settled by the first run of that job: the four tests named testSound… pass and the older 33 still do.
    location: >-
      Phone/MacSoundPlayer.swift, PhoneSimTests/SimulatorCheckUITests.swift (testSound…), PhoneSimTests/StandInMac.swift
    severity: medium (unverified)
  - summary: >-
      With an output that takes longer than about 185 ms (many Bluetooth headphones, possibly AirPods) the phone plays none of the Mac's sound.
    evidence: |-
      This is what the ticket's limits ask for, not a fault in the code: E03-REQ-04 forbids sound more than 185 ms after its picture, E03-REQ-05 says to skip sound that is
      behind, and the ticket forbids changing the picture, so the picture cannot wait for a slow output. SoundSchedule therefore skips every sound when the output's own
      delay is over the limit (test testAnOutputSlowerThanTheLimitPlaysNothing; in the 20 s simulation 0 of 1000 sounds play at 200 ms and 985 or more play up to 150 ms).
      What the real iPhone reports for its speaker and for AirPods has not been read. It needs the user's decision once he has tried checklist step 30: keep it, play
      late on slow outputs, or delay the picture while such an output is in use.
    location: >-
      SidecarKit/Sources/SidecarKit/SoundSchedule.swift (lateLimit, sound)
    severity: medium
  - summary: >-
      After the phone has dropped sound that fell behind (one network hiccup is enough), the Mac's sound may stay off for as long as the picture keeps moving.
    evidence: |-
      Read in the code, not seen happen. After a drop SoundSchedule sets catchingUp and skips every sound until one would be at most
      max(60 ms, output delay + 40 ms) behind its picture if started at once (resumeLimit); only a played sound ends catchingUp, and no time limit does. The phone's
      player asks the rule 10 ms ahead (MacSoundPlayer.lead) and a 20 ms stretch is sent only when its last moment is captured, so 30 of those 40 ms are used before
      the Mac's own timing counts. Sound then returns only if the Mac hands over its sound no more than about 10 ms later than it hands over, encodes and sends the
      picture of the same moment, or when a picture happens to arrive that much late, or after the screen has been still for over a second (the rule then times sound
      by its own arrival). Host/Pipeline.swift sends whatever length of sound macOS delivers: a stretch of about 33 ms or more uses up the room by itself.
      The logic tests call the rule without the player's 10 ms and with sound sent 1 ms after capture, so they pass with 23 ms of room; no simulator test stalls the
      link while pictures arrive. Not known: how long the stretches are that macOS delivers, and how much later than the picture the real Mac sends its sound.
      What would settle it: on the real Mac and iPhone, play a video, interrupt Wi-Fi for a moment (or walk out of range and back) and see whether the sound is back
      within a second or two while the video keeps playing; or log, on the phone, how far behind its picture each sound is when it arrives.
      If it is true the fix is in the rule (a plan change, not a small patch): count the stretch's length and the player's lead in resumeLimit, or stop catching up
      after a set time.
    location: >-
      SidecarKit/Sources/SidecarKit/SoundSchedule.swift (sound, resumeLimit, catchingUp), Phone/MacSoundPlayer.swift (play, lead)
    severity: high (unverified)
  - summary: >-
      If macOS reports that it cannot capture sound by stopping the capture, instead of refusing to start it, the Mac app ends the session instead of going on with the picture alone.
    evidence: |-
      Read in the code, not seen happen. ScreenCapture.start tries again without sound only when starting throws an error. A stop that macOS reports while the capture
      is starting is kept and handed on after a start that succeeded, and a later stop is handed on at once; both reach HostController.captureStopped, which ends the
      session with "Screen capture stopped: …". Nothing reads the error's code, so a failure of the sound alone (macOS has error codes named for it,
      failedToStartAudioCapture among them) is treated like a lost picture, and E03-REQ-10 would not hold. Capture is started with sound whatever the Share sound
      switch says, so on such a Mac every session would end. Not known: whether macOS ever reports a sound failure this way; Apple's documentation does not say, and
      no way to make sound capture fail on purpose is known (checklist step 34).
      What would settle it: a Mac on which sound capture fails. If a session ever ends with "Screen capture stopped" just after it starts, the error in that line and
      in the Mac app's log says whether this is it.
    location: >-
      Host/ScreenCapture.swift (start, stream(_:didStopWithError:)), Host/HostController.swift (captureStopped)
    severity: high (unverified)
---

<intent-contract>

## Intent

**Traces:** E03-REQ-01, E03-REQ-02, E03-REQ-03, E03-REQ-04, E03-REQ-05, E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-10, E03-REQ-11, E03-REQ-12, E03-REQ-13, E03-REQ-14, E03-REQ-15, E03-REQ-16, E03-REQ-17, E03-REQ-18, INV-1, INV-2, INV-3

**Problem:** The phone shows the Mac's picture and is silent: the Mac captures no sound and no message carries any.

**Approach:** The Mac captures its sound with the picture (ScreenCaptureKit, 48 kHz stereo) and sends it as plain 16-bit sound in one new message, code 13, stamped with the same capture clock as the picture. The phone plays it through its own player, timed against the picture by a rule in SidecarKit, which also holds the Mac's decisions (the Share sound setting, whether to send, what to do when capture fails) so `swift test` proves them.

## Boundaries & Constraints

**Always:**
- INV-1: code 13 is new; codes 1 to 12 and their layouts stay byte for byte.
- INV-2: `Wire.protocolVersion` stays 1. An older phone skips code 13 (`Message.decode` returns nil); an older Mac sends none.
- INV-3: no private Apple selector or function is added.
- The picture, pointer, trackpad and keyboard behave as before; sound never delays, drops or ends the picture. A sound problem on either side leaves the session running.
- `Phone/BackgroundAudio.swift` and its start and stop calls in `Phone/PhoneApp.swift` stay (AGENTS.md).
- The order in which both apps handle the existing messages stays; the new message gets its own `case`.
- `.main` queue and `MainActor.assumeIsolated` rules of AGENTS.md hold for new timers and callbacks in `Host/` and `Phone/`.
- No check runs the simulator, the Mac app or a device on this Mac: only `swift test` and compile commands run here.

**Never:**
- Silencing the Mac; sound in the Viewer; a codec (AAC) or a second sound message; a "sound off" message (the Mac just stops sending).
- Delaying the picture to wait for sound.
- Moving the Share sound switch into a window (epic-mac-window does that); changing USB code; changing `project.yml`.
- Hand-editing `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E03-REQ-14, INV-1 | Sound message round trip | `SoundFrame` with several capture times and sample counts, encoded then decoded | Decoded equals original; type byte is 13 | Payload shorter than 8 bytes throws `WireError.truncated` |
| E03-REQ-11 | Older build reads a mixed stream | Framed picture, sound and input messages, read by a reader that treats 13 as unknown | Every picture and input message comes out, in order | — |
| E03-REQ-04 | Scheduling | Pictures and sound with matching capture times, output delay 0 to 200 ms in steps, with jitter and one stall | Every sound the rule plays reaches the output 90 ms before to 185 ms after its picture; with delay up to 100 ms at least 95% of sounds play | Sound that cannot be in step is skipped, never played late |
| E03-REQ-05, E03-REQ-14 | Catch up | 300 ms of sound queued behind its picture | The rule drops the queued sound; the next sound played is at most 185 ms behind | — |
| E03-REQ-17 | Setting, first read | Empty settings store | Share sound reads on | — |
| E03-REQ-09 | Setting kept | Saved off in a test store, read by a fresh instance | Reads off | — |
| E03-REQ-07, E03-REQ-08 | Mac's send rule | Switch off, then on, while buffers arrive | No buffer sent while off; the next buffer after on is sent | Backlog above `FrameDropper.backlogLimit`: buffer not sent |
| E03-REQ-10 | Capture fails | The capture rule is given a failure to start with sound | Picture goes on without sound; the rule sends no sound; status text says this Mac cannot capture its sound | Permission refused: no second try, the session fails as today |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` ends at 12; `Message` enum, `encoded()`, `decode` each need the new case. `VideoFrame.captureTime` is host-clock nanoseconds: sound uses the same clock.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `handle(_:)` runs on the session's own queue; `.videoFrame` goes to `sink` unless `paused`. Shared with the Viewer, which must stay silent: expose callbacks, play nothing here.
- `SidecarKit/Sources/SidecarKit/FrameDropper.swift` -- `backlogLimit`, reused for sound.
- `Host/ScreenCapture.swift` -- one `SCStream`; `start`, `update` (resize keeps the stream), `configuration(...)`. Only `.screen` output today.
- `Host/Pipeline.swift` -- owns capture and encoder; `lock` guards state touched off the main queue; `client.send` is called from encoder threads already.
- `Host/HostController.swift` -- `configure` builds the `Pipeline` and maps `SCStreamError.userDeclined` to `captureDenied`; `streaming(...)` writes `status`; `prefersMirroring` shows how a setting is kept.
- `Host/HostApp.swift` -- `HostMenu`: the menu-bar menu.
- `Phone/PhoneApp.swift` -- `PhoneModel`: `accept` and `begin` wire a session's callbacks; `incomingStateChanged` and `begin` make a session the one on screen; `stateChanged` ends it; `appBecameActive` calls `backgroundAudio.stop()`, which deactivates the shared audio session (and so would stop any other running player: Apple's `setActive(false)` stops running audio objects).
- `Phone/BackgroundAudio.swift` -- silence loop, category `.playback` with `.mixWithOthers`.
- `Phone/HingeMonitor.swift` -- `HingeReader`: the pattern for an invisible simulator-only view whose `accessibilityValue` a test reads.
- `PhoneSimTests/StandInMac.swift` -- plays the Mac; `send(_:)`; sends one frame with capture time 0 after hello.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `setUpWithError` launches with `SIDECAR_TEST_RESET`; `connect()`, `element(_:)`, `waitUntil`; the background test brings Settings to the front.
- `AGENTS.md`, `.github/workflows/tests.yml` (comments only), `_bmad-output/test-artifacts/test-design/device-checklist.md` -- say what the tests cover; the checklist holds the hands-on steps (last step is 26).

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `MessageType.sound = 13` (host → client), `struct SoundFrame { captureTime: UInt64; pcm: Data }`, `Message.sound`, encode as `[u64 captureTime][pcm]`, decode the same -- the one new message. Document the fixed format: 48 kHz, stereo, 16-bit signed little-endian, left then right.
- [x] `SidecarKit/Sources/SidecarKit/SoundShare.swift` (new) -- the Mac's decisions: `ShareSoundSetting` over a small store protocol that `UserDefaults` meets (key `shareSound`, on when absent); `SoundSendRule` (switch, capture failed, backlog); `SoundCaptureRule` (after a failed start with sound: go on with the picture alone, unless permission was refused; the status-line text); and the conversion between float samples and the wire's 16-bit bytes, both ways -- moved here so `swift test` proves them.
- [x] `SidecarKit/Sources/SidecarKit/SoundSchedule.swift` (new) -- the phone's rule, per Design Notes -- E03-REQ-04, E03-REQ-05.
- [x] `SidecarKit/Sources/SidecarKit/ToneProbe.swift` (new) -- measures what a player renders: per 100 ms window whether a 1 kHz tone is there (Goertzel), and the times sound starts after quiet -- the simulator check's measurement, tested here because the simulator check cannot run on this Mac.
- [x] `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `SoundShareTests.swift` (new), `SoundScheduleTests.swift` (new), `ToneProbeTests.swift` (new) -- one test per `swift test` row of the matrix, plus code 13 in the "codes are unchanged" test and the probe on a made tone, silence, noise and a beep -- the tests use an in-memory settings store, never `UserDefaults`.
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- add `onSound` and `onPicture` (capture time), called on the session's queue; call `onPicture` for every frame, paused or not -- the phone's player needs both; the Viewer sets neither.
- [x] `Host/ScreenCapture.swift` -- capture sound with the picture (`capturesAudio`, `excludesCurrentProcessAudio`, 48 kHz, 2 channels, an `.audio` output on `queue`); on a failed start with sound ask `SoundCaptureRule` and start again without; keep the sound setting through `update`; hand each sound buffer on -- E03-REQ-01, E03-REQ-10.
- [x] `Host/Pipeline.swift` -- turn each sound buffer into a `SoundFrame` (capture time as `H264Encoder` computes it) and send it when `SoundSendRule` says so; expose the switch and "sound capture failed"; a buffer in a format other than 48 kHz float counts as capture failed -- E03-REQ-01, E03-REQ-07, E03-REQ-08.
- [x] `Host/HostController.swift` -- hold `shareSound` (published, from `ShareSoundSetting`), `setShareSound(_:)` saves it and tells the pipeline; `streaming(...)` passes the status through `SoundCaptureRule` -- E03-REQ-09, E03-REQ-10, E03-REQ-17.
- [x] `Host/HostApp.swift` -- a `Toggle("Share sound")` in `HostMenu`, always shown -- E03-REQ-06.
- [x] `Phone/MacSoundPlayer.swift` (new) -- an `AVAudioEngine` player for the session on screen: started on the first sound (category `.playback`, `.mixWithOthers`), each `SoundFrame` scheduled as `SoundSchedule` decides, restarted on the next sound if iOS stopped it, stopped with the session. In simulator builds launched with `SIDECAR_TEST_SOUND`, a tap on the engine's output feeds `ToneProbe` and the readings are published on an invisible view `sound-reading` -- E03-REQ-01, E03-REQ-16, E03-REQ-18.
- [x] `Phone/BackgroundAudio.swift`, `Phone/PhoneApp.swift` -- wire the player to sessions in `accept` and `begin`, name the session on screen to it, stop it where the session ends; `appBecameActive` still calls `backgroundAudio.stop`, which now leaves the shared audio session active while the Mac's sound plays -- E03-REQ-12, E03-REQ-13, E03-REQ-15.
- [x] `PhoneSimTests/StandInMac.swift` -- send sound as the Mac does (20 ms of 48 kHz stereo every 20 ms, a 1 kHz tone or silence by a pattern, capture times on the uptime clock), send picture frames with given capture times, stop and restart -- the stand-in for the Mac app.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- four tests named `testSound…` for the simulator rows of the matrix; `setUpWithError` adds `SIDECAR_TEST_SOUND` for tests so named; no existing test changes -- E03-REQ-01, -03, -04, -07, -08, -11, -12, -13, -15, -16, -18.
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- what the tests now cover (comments only in the workflow) and hands-on steps 27 onward for everything under "Untested" in the story -- the user tries those himself.

**Acceptance Criteria:**
- E03-REQ-06: The Mac app's menu shall show a "Share sound" switch.
- E03-REQ-17: WHEN the Mac app starts with no saved setting, the switch shall be on.
- E03-REQ-02: WHILE sound is shared, the Mac app shall call nothing that mutes the Mac or changes its output volume or output device.
- E03-REQ-03: The Mac app shall send sound through `MessageChannel.send`, which USB and Wi-Fi sessions share, with no condition on the connection type.
- E03-REQ-10: IF sound capture fails, THEN the Mac app's status line shall show the text `SoundCaptureRule` gives.
- E03-REQ-11: WHEN a phone app without sound connects, the Mac app shall send it picture and take its input as before.
- INV-2: `Wire.protocolVersion` shall read 1.
- The `SidecarHost`, `SidecarPhone` and `SimulatorCheck` (build-for-testing) compile commands shall succeed.

Simulator tests: written and compiled here, run by GitHub (no simulator runs on this Mac), so they are criteria and not matrix rows.
- E03-REQ-01, E03-REQ-03: WHEN the stand-in Mac sends a 1 kHz tone, 1 s on and 1 s off, 20 times over the simulator's network, the simulator test shall find the tone in the phone app's output in at least 18 of the 20 "on" seconds and in no "off" second.
- E03-REQ-16, E03-REQ-18: WHILE that tone plays, the simulator test shall read the sound category `playback` with mixing with other apps on.
- E03-REQ-04: WHEN the stand-in Mac sends 20 beeps, each with a picture frame of the same capture time, the simulator test shall find each beep starting in the output between 90 ms before and 185 ms after its frame arrived.
- E03-REQ-07: WHEN the stand-in Mac stops sending sound while the tone plays, the simulator test shall find no tone from 1 s after the stop.
- E03-REQ-08: WHEN the stand-in Mac sends the tone again after 5 s, the simulator test shall find the tone within 1 s.
- E03-REQ-01, E03-REQ-12, E03-REQ-13, E03-REQ-15: WHEN the app spends 60 s in the background while the tone pattern runs and then returns, the simulator test shall find the session connected and the tone in at least 90% of the "on" seconds before, during and for 10 s after.
- E03-REQ-11: The existing simulator tests, in which the stand-in Mac sends no sound, shall be left unedited.

## Implementation Notes

- **Route: full.** A subagent implemented the plan; this session read the whole diff, ran every command under Verification, and ran them again after the review's fixes.
- **Which picture a sound is timed against (differs from Design Notes).** The notes time a sound against the newest picture. `SoundSchedule` keeps about two seconds of pictures and uses the one captured with the sound (the newest captured no later than it). With the newest picture, the first sound after a stall would be timed against a picture that arrived late and could play about the stall's length behind, which the matrix row "with jitter and one stall" forbids.
- **The player says where its queue ends (adds to Design Notes).** `SoundSchedule.sound` takes an optional `queueEnd` from the player; without it the rule counts for itself. The phone's sound clock and its main clock drift apart, so over a long session the rule's own count would go wrong unnoticed (test `testAnOutputThatRunsSlowIsKeptInStepByThePlayersWord`).
- **Where the test readings live.** `SoundReading` (the line the app publishes and the test reads) sits in `SidecarKit/Sources/SidecarKit/ToneProbe.swift`, so `swift test` covers writing and reading it. `SoundClock` (uptime seconds) sits in `SoundSchedule.swift`; the app, the stand-in Mac and the test all use it.
- **Settings store.** `SettingsStore` is a two-function protocol that `UserDefaults` already meets; the tests use an in-memory one, so no test touches the Mac's settings.
- **Capture start.** `ScreenCapture.start` tries with sound, and on any failure except a refused Screen Recording permission tries once more with the picture alone. It also keeps a stop that a stream reports while it is still starting, so a stream that failed to start cannot end the session.
- **Status line.** With capture failed it reads "Streaming to {phone} over {Wi-Fi or USB} — this Mac can't capture its sound", whatever the switch says: the plan sets no condition on the switch.
- **A sound buffer in the wrong format** (not 48 kHz float) marks capture as failed for the rest of the session; one that states no format is skipped and nothing more (review fix).
- **Sound that waited while the player started** (more than 50 ms on the player's queue) is skipped (review fix), so start-up time is never taken for the link's delay.
- **Files beyond the task list:** none. `SidecarViewer` was compiled as well, because GitHub compiles it; it has no sound code.
- **The epic's two open assumptions stay open.** Whether capturing the Mac's sound needs a permission beyond Screen Recording, and whether the Mac's volume and mute reach the phone, can only be seen on the real Mac, which no check may use. Apple's documentation for `capturesAudio`, read during planning, names no further permission and does not say where volume applies. Both are checklist steps (27 and 28).
- **Surprise:** `AVAudioSession.setActive(false)` stops every running player in the app (Apple's documentation), so `BackgroundAudio.stop` had to learn to leave the session active while the Mac's sound plays; AGENTS.md now says so.

## Plan Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 4 findings — high 0, medium 3, low 0, false 0, maybe-false 1
- findings:
  - `[medium]` `[patch]` The background test applied its 90% bar only to before, during and after added together, so it passed with the tone in 1 of the 5 "on" seconds after the app returned (E03-REQ-13) — confirmed by reading `testSoundPlaysOnThroughAMinuteInTheBackground`: each part only had to be above zero. Fixed: the overall 90% bar stays, "during" needs 90% of its own "on" seconds, and "before" and "after" may each miss one at most.
  - `[medium]` `[patch]` Sound that arrived while the player was starting was played late by the start-up time for about a second and then dropped; in the tone test a start-up of about 0.4 s would put tone into an "off" second — confirmed by reading: `play` read the time only after `ensureRunning`, which blocks, and with no picture `SoundSchedule` took its offset from that old sound. Fixed in `Phone/MacSoundPlayer.swift`: each sound's arrival is noted on the session's queue, and a sound that waited more than 50 ms is skipped. `SoundSchedule` unchanged.
  - `[medium]` `[patch]` A sound buffer with no format description was treated as one in the wrong format and silenced the rest of the session, where the plan asks that only of "a format other than 48 kHz float" — the deviation is confirmed by reading `Pipeline.send(sound:)`; whether ScreenCaptureKit ever delivers such a buffer is not known, and graded medium because a silent session is what it would cost. Fixed: such a buffer is skipped and nothing more.
  - `[maybe-false]` `[reject]` The 90 ms "not early" limit is measured from when a picture arrives at the app, not from when it lights the screen, so at the edge sound could be more than 90 ms ahead of the picture seen — true as far as it goes: the app cannot see when a frame reaches the glass, and the story names this stand-in for its simulator row and lists sync on the real iPhone as untested. What would settle it: a camera on the real phone (checklist step 30). If true it is low: it needs the picture to arrive over 150 ms later than its sound, and adds only the decode and display time, a few hundredths of a second; rejected with this note, and named under residual risks.

### 2026-12-06 — Review pass
- verdicts: 4 findings — high 0, medium 0, low 2, false 0, maybe-false 2
- findings:
  - `[maybe-false]` `[defer]` After one network hiccup the phone can stay silent for as long as the Mac's picture keeps moving (E03-REQ-05, E03-REQ-01) — the mechanism is confirmed by reading `SoundSchedule.sound` and `MacSoundPlayer.play`: after a drop, sound resumes only when one is at most output delay + 40 ms behind its picture, 30 ms of which the 20 ms stretch and the player's 10 ms lead use up, and nothing ends the catching-up but a played sound. Whether the real Mac leaves less than the remaining 10 ms cannot be told here: it depends on how long macOS's sound stretches are and how much later than the picture the Mac sends them. What would settle it: on the real devices, interrupt Wi-Fi during a video and see whether the sound returns. If true it is high, so it is recorded in `deferred` as high (unverified); the fix would change the plan's rule, not be a small patch.
  - `[maybe-false]` `[defer]` If macOS reports a sound-capture failure by stopping the stream instead of refusing to start it, the session ends instead of going on with the picture alone (E03-REQ-10) — confirmed by reading that `ScreenCapture.start` retries without sound only when `startCapture()` throws and that every reported stop reaches `HostController.captureStopped`, which ends the session; whether macOS ever reports a sound failure that way is not known and cannot be caused on purpose. What would settle it: a Mac on which sound capture fails, or the error named in a "Screen capture stopped" line. If true it is high for such a Mac; recorded in `deferred` as high (unverified).
  - `[low]` `[patch]` The documents say an output slower than about 185 ms plays nothing; the real cut-off is about 150 ms — confirmed: a sound is skipped when it would reach the output over 185 ms after its picture, and it is already about 30 ms behind (20 ms stretch, 10 ms lead) before the output's delay is added; `.github/workflows/tests.yml` already says 150. Fixed by correcting the figure in the header comment of `SidecarKit/Sources/SidecarKit/SoundSchedule.swift` and in step 30 of `device-checklist.md`. Not touched: ledger entry DW-14 and the second item of `deferred`, which say 185 and belong to the orchestrator, and this plan's Design Notes.
  - `[low]` `[reject]` The simulator tests' "no tone" checks pass on tenths of a second that were never measured (E03-REQ-07, and "in no off second") — true as read: `hasNoTone` only looks for a tenth marked tone, and an unmeasured tenth is not one. Not worth fixing: the measurement listens to the player's own output, so a tenth without measurement is one in which the player handed the output nothing; the stop test relies on exactly that (its comment: the player "measured only until what it had was played"); and a measurement that had died would fail the "tone is there" checks on either side of every "no tone" check. Demanding measured tenths would be a change of the tests' design that cannot be tried here, since no simulator runs on this Mac.

## Design Notes

**Plain sound, one message.** 16-bit 48 kHz stereo is about 1.5 Mbit/s beside a 20 to 30 Mbit/s picture, needs no encoder on either side, and lets the stand-in Mac make a tone with a sine loop. A codec later takes a new code (INV-1).

**`SoundSchedule` (all times in seconds on the phone's clock).** Limits: 0.090 early, 0.185 late; aim 0.060 late.
- A picture gives `offset = arrival − captureTime` (a capture time of 0 means "no time" and is ignored). With no picture in the last second, a sound sets it instead: `offset = now − (captureTime + duration)`, so a still screen never leaves the rule on an old offset.
- For a sound: `shown = captureTime + offset`; `late(start) = start + outputDelay − shown`.
- Nothing queued: if `late(now)` is over the late limit, skip it. Otherwise play at `max(now, shown + 0.060 − outputDelay)`.
- Sound queued: if appending would be over the late limit, drop the queue, then skip sounds until one's `late(now)` is at most `min(0.185, max(0.060, outputDelay + 0.040))`, so play resumes with room to spare instead of at the edge. If appending would be more than 0.090 early, play at `shown + 0.060 − outputDelay`. Otherwise append.
- The decision says: skip, or play at a time; whether queued sound is dropped first; whether it follows the queue exactly (then the player appends it with no time, which avoids gaps of a sample).
- Consequence, by the ticket's own limits: an output slower than about 185 ms (some Bluetooth headphones) plays nothing, because the sound cannot be in step without delaying the picture.

**20 "on" seconds.** The story says "for 20 s" and "18 of the 20 on seconds"; twenty cycles (40 s) give twenty "on" seconds and satisfy both.

**Simulator readings.** `sound-reading`'s value is one line of `key=value;` pairs: `now` (uptime), `category`, `mix`, `first` (index of the first 100 ms window, uptime × 10), `tone` (one character a window: 1 tone, 0 none, - no data), `frames` and `onsets` (uptime milliseconds). The test and the app share the Mac's uptime clock in the simulator; the test fails with a clear message if `now` is more than 2 s off its own. A second counts as "on" or "off" from the windows 0.4 s to 1.0 s after it began at the stand-in Mac.

**Repeat or consolidate.** `accept` and `begin` in `PhoneModel` already repeat the callback wiring; add the two sound callbacks in both, as `onDesktops` was.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new sound tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `grep -rn "AudioObjectSetPropertyData\|kAudioDevicePropertyMute\|kAudioHardwareServiceDeviceProperty_VirtualMainVolume" Host SidecarKit/Sources` -- expected: empty (E03-REQ-02).
- `git diff 29e157e6d4b24a9985a0d320f224ddf543800703 -- Host SidecarKit/Sources Phone | grep "^+" | grep -n "\.usb\|\.wifi\|clientTransport"` -- expected: no line that makes sound depend on the connection type (E03-REQ-03).
- `grep -n "protocolVersion = " SidecarKit/Sources/SidecarKit/Wire.swift` -- expected: 1 (INV-2).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' -derivedDataPath build/dd-host build` -- expected: BUILD SUCCEEDED, signed, in this folder's own build location. It compiles only; the result is never opened.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.

**Manual checks (if no CLI):**
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run.
- Untested, for the user to try on the real Mac and iPhone: everything under "Untested: the user tries this himself" in the story, as checklist steps 27 onward.

## Auto Run Result

Status: built

**Summary.** The Mac now captures its sound together with the picture and sends it to the phone in a new message (code 13: plain 48 kHz stereo sound stamped with the picture's capture clock). The phone plays it through its own player, in the sound category the silent switch does not mute, mixed with other apps, in the background too. A rule decides when each stretch of sound is played so it stays between 90 ms before and 185 ms after its picture, aiming at 60 ms after; sound that cannot be in step is skipped, never played late, and the picture never waits. The Mac menu has a "Share sound" switch, on until first turned off and kept between launches; off means the Mac simply stops sending. If the Mac cannot capture its sound the picture goes on and the status line says so. `Wire.protocolVersion` is still 1: an older phone skips the new message, an older Mac sends none.

This was a second review pass over that finished work. It changed two lines of wording and no behaviour.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Wire.swift` — message code 13 and `SoundFrame`.
- `SidecarKit/Sources/SidecarKit/SoundShare.swift` (new) — the Share sound setting, the rule for sending, what to do and say when capture fails, sample conversion.
- `SidecarKit/Sources/SidecarKit/SoundSchedule.swift` (new) — when the phone plays each stretch of sound. This pass: its header comment now gives about 150 ms, not 185 ms, as the output delay above which nothing plays.
- `SidecarKit/Sources/SidecarKit/ToneProbe.swift` (new) — the simulator check's measurement and the line it is published in.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` — hands sound and each picture's capture time to whoever asks; the Viewer asks for neither.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `SoundShareTests.swift` (new), `SoundScheduleTests.swift` (new), `ToneProbeTests.swift` (new) — the logic tests.
- `Host/ScreenCapture.swift` — captures sound with the picture; falls back to the picture alone.
- `Host/Pipeline.swift` — converts and sends the sound when the rule says so.
- `Host/HostController.swift`, `Host/HostApp.swift` — the saved switch, the status line, the "Share sound" menu item.
- `Phone/MacSoundPlayer.swift` (new) — the player, and in simulator builds its measurement.
- `Phone/PhoneApp.swift`, `Phone/BackgroundAudio.swift` — wire the player to sessions; the background silence no longer switches the shared audio session off while the Mac's sound plays.
- `PhoneSimTests/StandInMac.swift`, `PhoneSimTests/SimulatorCheckUITests.swift` — the stand-in Mac sends a tone; four new tests named `testSound…`. No existing test was edited.
- `AGENTS.md`, `.github/workflows/tests.yml` (comments only), `_bmad-output/test-artifacts/test-design/device-checklist.md` — what the tests cover; hands-on steps 27 to 38. This pass: step 30 now says about 0.15 s, not 0.185 s.

**Review findings, this pass** (follow-up pass, quick: one reviewer, 4 findings; every row is in the Review Triage Log; none repeats a row of the first pass).
- Patches applied: 1 — 0 high, 0 medium, 1 low.
  - low: two documents gave about 185 ms as the output delay above which the phone plays nothing; the real figure is about 150 ms. Corrected in the comment at the top of `SoundSchedule.swift` and in checklist step 30. The same figure in ledger entry DW-14 and in the second `deferred` item was left alone: those belong to the orchestrator.
- Deferred: 2, both possible faults that only the real Mac and iPhone can confirm, recorded in `deferred` as high (unverified).
  - After one network hiccup the phone's sound may stay off for as long as the picture keeps moving. The rule for resuming leaves about 10 ms of room once the sound's own length and the player's lead are counted; whether the real Mac fits in it is not known. Settled by: interrupt Wi-Fi during a video on the real devices and see whether the sound returns.
  - If macOS reports that it cannot capture sound by stopping the capture instead of refusing to start it, the Mac app ends the session instead of going on with the picture alone. Whether macOS ever does is not known. Settled by: a Mac on which sound capture fails, or the error in a "Screen capture stopped" line.
- Rejected: 1 — "the simulator tests' no-tone checks pass on tenths of a second that were never measured" (low): an unmeasured tenth is one in which the player handed the output nothing, the stop test relies on that, and a dead measurement would fail the "tone is there" checks beside every "no tone" check; demanding measured tenths is a change of the tests' design that cannot be tried on this Mac.
- First pass, for the record: 3 medium patches, 0 deferred, 1 rejected (rows in the log above).

**Follow-up review recommendation: false.** Patched this pass: 0 high, 0 medium, 1 low. On a follow-up pass only a patched high asks for another one.

**Verification performed** (on the patched code, this pass).
- `cd SidecarKit && swift test` — 321 tests, 0 failures.
- `xcodegen generate` — project generated; no tracked `Info.plist` or entitlements file changed.
- Search for calls that mute the Mac or change its volume or output — empty (E03-REQ-02). Search for added lines that make sound depend on USB or Wi-Fi — empty (E03-REQ-03). `Wire.protocolVersion` reads 1 (INV-2).
- Phone app compile (`SidecarPhone`, unsigned) — BUILD SUCCEEDED.
- Mac app compile (`SidecarHost`, signed, in this folder's own build location, never opened) — BUILD SUCCEEDED.
- Simulator tests compile (`SimulatorCheck`, `build-for-testing`) — TEST BUILD SUCCEEDED. Nothing was run.

**Residual risks.**
- The simulator sound tests are compiled and not run; GitHub runs them when this is pushed. The acceptance criteria that name the simulator check are met in code only until then (in `deferred`).
- Everything on the real Mac and iPhone is UNVERIFIED, for the user to try with checklist steps 27 to 38: the Mac capturing and sending its real sound while its speakers keep playing, sound over USB, sync on the real screen and speaker, the menu switch, the status line, mixed old and new builds, and background, silent-switch and other-app sound.
- The two possible faults deferred this pass (sound not returning after a hiccup; a sound-capture failure ending the session) are UNVERIFIED either way. No checklist step tries the first one: a Wi-Fi interruption during a video is not among steps 27 to 38.
- Outputs slower than about 150 ms (many Bluetooth headphones) play none of the Mac's sound, by the ticket's own limits (in `deferred`, where the text still says 185 ms; a decision for the user).
- The limits are measured against when a picture arrives at the phone app, not when it lights the screen.
- Assumptions the Mac side rests on, all UNVERIFIED: capturing sound needs no permission beyond Screen Recording; captured sound and picture carry times on one clock (if not, the phone stays silent rather than out of step); a display capture includes the sound of all apps; ScreenCaptureKit delivers 48 kHz float sound when asked.
- Not known: whether the Mac's volume and mute change what the phone plays (checklist step 28).
- The local simulator check (`DeviceCheck/run.py`), if someone runs it with Share sound on, will probably play the Mac's sound back through the Mac's own speakers from the simulator. That script was not changed and not run.
- All execution tasks are done; none is left unticked.
