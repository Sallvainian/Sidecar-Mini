---
title: 'Dictate into the Mac from the Microphone button'
type: feature # feature | bugfix | refactor | chore
ticket: '1' # the entry id from the ticket tree, or the story file's stem when the entry has no id; empty outside it
created: '2026-12-07'
status: done
baseline_revision: '8a5924a840d74774a23b6e9314eca8a1d06e73f1' # the commit the work starts from, set before any code change
route: 'full' # oneshot | full — set by step-02
route_source: 'auto' # pinned | auto — set with route by step-02
risk: 'medium' # low | medium | high — set by step-02; a CI process can read it to decide how much review the change gets
review: 'quick' # none | quick | thorough — set by step-04
review_source: 'pinned' # pinned | auto — set with review by step-04
lenses_ran: [quick] # ids of the lenses launched, set by step-04
review_loop_iteration: 0 # incremented by step-04 before each review loopback
followup_review_recommended: false # set by step-04 at Finalize — true if the LLM decided another review pass is worthwhile
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
warnings: [oversized] # optional: machine-readable warnings for orchestration, e.g. oversized, multiple-goals
deferred: # append-only machine-readable deferred review findings; each item carries summary/evidence and optional location/severity
  - summary: >-
      Each phrase is sent from the recogniser's interim text after 1 s without a change, and the request is then cancelled, so punctuation or corrections Apple adds only in its final result, and words still in flight when interim results stall for a second, may never be typed.
    evidence: |-
      Phone/Dictation.swift: endRequest() cancels the task and raises the phrase counter, so took() drops whatever the cancelled request still reports; DictationSession.tick sends the interim phrase at phrasePause. Not verifiable here: nothing of AppleRecogniser has run. Device checklist step 67 on a real iPhone settles it: speak two sentences with a pause and compare what the Mac types with what was said. If it loses text, end the request's audio and wait a short time for its final result before sending.
    location: >-
      Phone/Dictation.swift (AppleRecogniser.endRequest, took); SidecarKit/Sources/SidecarKit/Dictation.swift (DictationSession.tick)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E07-REQ-01, E07-REQ-02, E07-REQ-03, E07-REQ-04, E07-REQ-05, E07-REQ-06, E07-REQ-12, E07-REQ-13, E07-REQ-14, E07-REQ-15, E07-REQ-16, E07-REQ-17, E07-REQ-18, E07-REQ-19, E07-REQ-20, E07-REQ-25, E07-REQ-26, E07-REQ-27, E07-REQ-28, INV-1, INV-2, INV-3

**Problem:** The deck's Microphone button is drawn in all three layouts but does nothing ("off"). The user cannot speak into the phone and have the words typed on the Mac.

**Approach:** A tap on Microphone starts listening on the phone; a bubble above the deck shows the words; each finished phrase goes to the Mac in a new text message (code 25) and the Mac types it exactly; a second tap, 3 s of silence or a failure stops it and sends what is left. Every decision (joining space, phrase and silence timing, typing pieces, language) lives in SidecarKit for `swift test`; a scripted stand-in recogniser lets the GitHub simulator check prove the phone's side.

## Boundaries & Constraints

**Always:**
- INV-1 (Wire compatibility): dictated text is a new message, code 25; no existing code or layout changes.
- INV-2 (Version gate): `Wire.protocolVersion` stays 1; an older Mac skips code 25 and types nothing.
- INV-3 (Private API): the Mac types with public CoreGraphics calls only.
- The deck's button rules stay: Microphone acts on finger lift, sliding off does nothing, and it is "off" (faint, no touch) while the Mac's picture is not showing, as Apps is.
- The background connection stays: nothing is removed from `Phone/BackgroundAudio.swift`, `UIBackgroundModes` or its start/stop calls; `appBecameActive` keeps `keepSessionActive: macSound.isPlaying`.
- Pass `.main` for every new timer or callback queue in `Phone/` and `Host/`.
- No test or command drives this Mac, a simulator or a real phone: only `swift test`, compile checks and build-for-testing run here. New simulator tests are "compiled, never run" until GitHub runs them: say so.

**Never:**
- The dictation history, the long press on Microphone, resend, delete and Clear All: ticket 7.2.
- The "…" menu's Dictate item: epic-more-menu.
- Hand edits to `SidecarMini.xcodeproj`, `*/Info.plist` or `*.entitlements`: change `project.yml`, run `xcodegen generate`.
- A new Mac permission, a compressed or binary text format, or typing through key codes.
- Running the `SimulatorCheck` tests, `DeviceCheck/run.py` or the Mac app locally.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E07-REQ-05 | First phrase | "  hi", nothing sent yet this session | "hi" | A phrase that is empty after this is not sent |
| E07-REQ-05 | Later phrase | "how are you" after "Hello there." | " how are you" | No error expected |
| E07-REQ-05 | Closing punctuation | next phrase starts with any of `. , ! ? ; : ) ] ’ ”` | no space added | No error expected |
| E07-REQ-05 | Opening bracket or space | previous ends with any of `( [ { “ ‘`, or either side has a space or line break | no space added | No error expected |
| E07-REQ-04, INV-1 | Text message | `DictatedText("Ça va? Ünïcödé, 東京.")` | code 25; encodes and decodes to exactly that text; a build that knows codes up to 24 reads past it; codes 1–24 unchanged | Bad JSON throws, like other requests |
| E07-REQ-04, E07-REQ-06 | Typing plan, long text | "東京😀 ok" and a text longer than one piece | pieces of at most 20 UTF-16 units that join back to the exact text; no Character (emoji included) split | A Character longer than 20 units is one piece |
| E07-REQ-06 | Typing plan, line break | "one\ntwo" | "one", Return press, "two"; "\r\n" is one Return | No error expected |
| E07-REQ-03 | Phrase by pause | words heard, then 1 s with no new words | that phrase is sent once; recogniser told to begin a new phrase | No error expected |
| E07-REQ-18, E07-REQ-13 | Silence | 3 s with no new words (also from the start, none heard) | listening stops; nothing more sent | No error expected |
| E07-REQ-16, E07-REQ-17 | Stop mid-phrase | stop (tap, deck gone, session ended, app left the front) with unsent words | the unsent words are sent, then listening stops | No error expected |
| E07-REQ-13, E07-REQ-17 | Failure | recogniser fails after "half a" / after nothing | "half a" sent / nothing sent; listening stops | Failure is a stop, never an alert |
| E07-REQ-25, -26, -27 | Language rule | phone language "fr", supported locales include fr-FR and fr-CA; on-phone yes / no | "fr-FR, on phone" / "fr-FR, server" | Language not supported: listening does not start |
| E07-REQ-12 | Permission | microphone denied / speech denied | the matching message with its Settings step; button not "on"; nothing sent | Restricted counts as denied |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` (codes 1–24, next free 25), `Message` cases, `encoded()`, `decode()`. Model: `AppOpenRequest` (JSON, client → host, line 360). Add only; change nothing existing.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift:178` -- `send(_ request: AppOpenRequest)`: the pattern for `send(_ text: DictatedText)`.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift:64-88` -- `DeckButton.behaviour` (`.microphone: .off` today), `offNow(isStreaming:)` (returns `[.apps]`), `isOff`. `hasOnState` is already true for Microphone; label "Dictate" and identifier `deck-mic` exist.
- `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` -- comments name Microphone as the not-built icon; the rule itself needs no change.
- `SidecarKit/Sources/SidecarKit/Keyboard.swift:19` -- `MacKey.returnKey` (0x24).
- `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- `AppLauncherNote`: the pattern for a pure rule fed made-up times. `ToneProbe.swift`: precedent for a test-support type in SidecarKit shared by the app and the simulator tests.
- `Phone/InputDeck.swift` -- `onButtons(...)` (which buttons are blue) and `act(_:)` (finger lifted); both layouts' views take the same `onButtons`, `offNow`, `act`. `Phone/DeckButtonRow.swift:640-664` already draws "on" blue and reports `.selected`; no change needed there.
- `Phone/PhoneApp.swift` -- `PhoneModel` (session start `begin`/`incomingStateChanged`, end `stateChanged`, `appBecameActive`, `appEnteredBackground`, `SIDECAR_TEST_*` handling in `init`); `StreamScreen.fullScreen` (the ZStack; `LauncherNoteView` placed 12 pt above the fold is the placement model; `.onChange(of: laptop)`, `.onChange(of: model.state)`); `SoundReadingView` in `Phone/MacSoundPlayer.swift:327` is the model for an invisible test readout.
- `Phone/BackgroundAudio.swift:22`, `Phone/MacSoundPlayer.swift:203-207` -- the two places that set the audio category to `.playback` + `.mixWithOthers`; `MacSoundPlayer` resets any other category when it starts.
- `Phone/LauncherSheet.swift:955` -- `LauncherNoteView`: capsule colours `#2A2A2E` fill, `#5A5A60` edge, white 15-pt text.
- `Host/InputInjector.swift:102` -- `handle(_ event: KeyEvent)`; `Host/HostController.swift:589-606` -- the switch over incoming messages.
- `project.yml` -- `SidecarPhone.info.properties`: where the two permission texts go.
- `PhoneSimTests/StandInMac.swift` -- records every message, so code 25 needs no change there. `PhoneSimTests/SimulatorCheckUITests.swift` -- `setUpWithError` (line 111, env per test name), `element(_:)`, `connect()`, `chooseLaptopLayout`, relaunch pattern (lines 452-455); tests that assume Microphone is "off": lines 262-300, ~1083, ~1299, 1344-1406.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift:128-152`, `DeckTouchRuleTests.swift:165,188`, `WireTests.swift:898` ("knows the codes up to 19" pattern) -- tests to update or copy.
- `AGENTS.md`, `.github/workflows/tests.yml` (simulator job comment and test count, 60 today), `_bmad-output/test-artifacts/test-design/device-checklist.md` -- kept in step with every feature.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `case dictatedText = 25` (client → host), `struct DictatedText: Codable, Equatable, Sendable { var text: String }`, the `Message` case, encode and strict JSON decode -- the new text message (INV-1).
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- add `send(_ text: DictatedText)` -- the phone's way to send it.
- [x] `SidecarKit/Sources/SidecarKit/Dictation.swift` (new) -- the joining rule, the typing plan, the language rule with its readout line, the listening session (phrase after 1 s, stop after 3 s, rest at stop, failure, bubble text), the two permission messages, identifiers, and the Codable script the stand-in recogniser plays -- every decision testable without a phone (see Design Notes).
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift`, `DeckTouchRule.swift` -- Microphone `.actsOnLift`; `offNow(isStreaming: false)` is `[.apps, .microphone]`; comments no longer call Microphone unbuilt -- wires the button under the deck's rules.
- [x] `SidecarKit/Tests/SidecarKitTests/DictationTests.swift` (new), `WireTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- one test per matrix row; code 25 round trip and read-past by a build that knows codes up to 24; updated Microphone expectations.
- [x] `Host/InputInjector.swift`, `Host/HostController.swift` -- `type(_ text: String)` carries out `DictationTyping.plan`: each text piece as one key-down and key-up carrying the piece (`keyboardSetUnicodeString`), each Return as `MacKey.returnKey` down and up, all with no modifier flags; the message switch calls it -- the Mac types exactly, whatever its layout (UNVERIFIED on a real Mac: comment it so).
- [x] `project.yml` then `xcodegen generate` -- `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` for `SidecarPhone` -- iOS refuses the microphone and recogniser without them.
- [x] `Phone/Dictation.swift` (new) -- a recogniser protocol; Apple's recogniser (`SFSpeechRecognizer`, `AVAudioEngine` input tap; `requiresOnDeviceRecognition` from the language rule); the scripted stand-in (simulator builds only); `DictationModel` (`@MainActor ObservableObject`: `isListening`, `words`, `message`, `languageReading`) that runs the SidecarKit session on a `.main` timer and sends each phrase through the session on screen.
- [x] `Phone/BackgroundAudio.swift`, `Phone/MacSoundPlayer.swift`, one small shared helper in `Phone/` -- one place decides the audio category: record-and-play (mixing, speaker) while listening, today's `.playback` otherwise; ending listening lets the audio session go only when neither the Mac's sound nor the background silence uses it.
- [x] `Phone/PhoneApp.swift`, `Phone/InputDeck.swift`, `Phone/DictationBubble.swift` (new) -- `PhoneModel` owns the `DictationModel` and stops it when the session ends or is replaced and when the app leaves the front; `InputDeck` gets "is listening" and a Microphone action; `StreamScreen` draws the bubble and the permission message above the fold and stops listening when the deck goes away or the picture stops; the test readout view.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- new `testDictation…` tests (see Acceptance) launched with a script in `SIDECAR_TEST_DICTATION`; the four existing places that expect Microphone "off" updated to the wired button.
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- where dictation lives, what `swift test` and the simulator check cover, the new tests as compiled and never run, and the story's four "Untested" items plus the audio switching as steps for the user.

**Acceptance Criteria:**
- E07-REQ-01, E07-REQ-02, E07-REQ-19: WHEN the user taps Microphone and the stand-in recogniser hears "hello world", the simulator check shall find `deck-mic` selected and `dictation-bubble` reading "hello world".
- E07-REQ-03, E07-REQ-05: WHEN the stand-in recogniser finishes "Hello there." and then hears "how are you", the stand-in Mac shall receive `DictatedText` "Hello there." and then " how are you", and no key message.
- E07-REQ-04, E07-REQ-06: WHEN the stand-in recogniser finishes "Ça va? Ünïcödé, 東京." and "one\ntwo", the stand-in Mac shall receive exactly those texts.
- E07-REQ-16, E07-REQ-17, E07-REQ-20, E07-REQ-02: WHEN the user taps Microphone again while words are still arriving, the stand-in Mac shall receive the unsent words once, `deck-mic` shall stop reporting selected and `dictation-bubble` shall be gone.
- E07-REQ-18: WHEN 3 s pass with no new words, `deck-mic` shall stop reporting selected.
- E07-REQ-13, E07-REQ-17: IF the stand-in recogniser fails, THEN listening shall stop, with "half a" received when it was heard first and no text when nothing was.
- E07-REQ-12: IF the script denies the microphone, or speech recognition, THEN `dictation-message` shall read the matching message, and `deck-mic` shall not report selected.
- E07-REQ-14, E07-REQ-28: `deck-mic` shall carry the label "Dictate" idle and listening, and report selected only while listening.
- E07-REQ-25, E07-REQ-26, E07-REQ-27: WHEN the app is launched with `-AppleLanguages (fr)` and the script says French can, then cannot, be recognised on the phone, `dictation-reading` shall read "fr-FR, on phone", then "fr-FR, server".
- E07-REQ-15: The `testDictation…` tests shall together cover every criterion above, with at least one doing its taps in layout B and one in layout C.
- E07-REQ-01: WHILE the Mac's picture is not showing, `deck-mic` shall be drawn "off" and a tap shall start nothing.
- INV-1, INV-2: `Wire.protocolVersion` shall stay 1 and every existing `WireTests` test shall pass unchanged.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 6 findings — high 0, medium 1, low 3, false 0, maybe-false 2
- findings:
  - `[low]` `[patch]` Words not yet sent are lost when the user taps Disconnect while dictating (E07-REQ-17) — real: `PhoneModel.disconnect()` closed the connection before dictation was stopped. Fixed: `disconnect()` now calls `dictation.sessionEnded()` before `session?.stop()`, as `begin` and `incomingStateChanged` already did.
  - `[maybe-false]` `[reject]` The last words may not reach the old Mac when another Mac's connection replaces the session: the text is handed to the connection and the connection is cancelled on the next line — not decidable here: whether `NWConnection.cancel()` drops a send queued just before it needs a run on real devices (dictate, and have a second Mac connect mid-phrase). If true it is low: at most the one unfinished phrase, only when a session is replaced or disconnected mid-phrase, and a sure fix needs a new send-then-close path in `ClientSession`. The same limit applies to Disconnect after the fix above.
  - `[low]` `[reject]` The criterion "every existing `WireTests` test shall pass unchanged" is not met to the letter: one test's "next code is unknown" check moved from 25 to 26 — a flaw in this plan's wording, not in the code: that check cannot hold once code 25 exists, codes 1–24 and `protocolVersion` 1 are still asserted unchanged.
  - `[low]` `[patch]` The bubble and the permission message were drawn on top of the launcher sheet when it is raised for searching — real by draw order in `StreamScreen`. Fixed: the dictation views are now drawn before the launcher sheet, so the raised sheet covers them.
  - `[medium]` `[patch]` With Bluetooth headphones the Mac's sound would move to the phone's loudspeaker while dictation listens — real by Apple's documented behaviour of the record-and-play audio setup, not tried on a phone. Fixed: `PhoneAudio` adds `.allowBluetoothA2DP` while listening.
  - `[maybe-false]` `[defer]` Each phrase is typed from the recogniser's interim text and its final text is never waited for (E07-REQ-03, -04) — not decidable without a real iPhone; medium if true. Recorded in frontmatter `deferred` with what settles it (device checklist step 67).

## Design Notes

**SidecarKit (`Dictation.swift`), names are suggestions:**
- `DictationJoin.phrase(_ text: String, afterSent previous: String?) -> String?` -- nil when nothing is to be sent. `previous` is everything sent so far this session, nil before the first phrase.
- `DictationTyping.plan(for:) -> [Step]`, `Step` is `.text(String)` or `.returnKey`; `pieceLimit = 20` UTF-16 units (DuoBook's figure). Walk Characters; `Character.isNewline` gives a Return.
- `DictationLanguage.choice(preferred: [String], supported: [String]) -> String?`: exact language-and-region match first, then the language's usual region (`Locale.Language(identifier:).maximalIdentifier`, so "fr" gives "fr-FR"), then the first supported locale of that language. `reading(locale:onPhone:)` gives "fr-FR, on phone" or "fr-FR, server".
- `DictationSession` -- a struct fed times, as `AppLauncherNote` is: `heard(_:at:)` (the phrase so far), `finished(_:at:)` (the recogniser ended a phrase), `failed(at:)`, `stop(at:)`, `tick(at:)`; each returns actions (`.send(String)`, `.beginNewPhrase`, `.stopListening`). `words` is the session's text for the bubble (sent text plus the phrase so far). `phrasePause = 1`, `silenceLimit = 3`; "new words" means the phrase text changed.
- Messages: "Microphone access is off. Turn it on in Settings → Privacy & Security → Microphone → Sidecar Mini." and "Speech recognition is off. Turn it on in Settings → Privacy & Security → Speech Recognition → Sidecar Mini." Microphone is checked first.
- `DictationScript` (Codable): `sessions: [Session]`, each with `permission` (granted, microphoneDenied, speechDenied), `onPhone: Bool` and `steps` (`after` seconds, then one of `hears`, `finishes`, `fails`). Each tap that starts listening plays the next session; past the last, one that hears nothing.

**Phone:**
- Recogniser choice: simulator builds use the scripted stand-in when `SIDECAR_TEST_DICTATION` is set, and an empty script when only `SIDECAR_TEST_MAC_KEY` is (any test launch), so no test ever raises iOS's permission prompts. Real phones always use Apple's recogniser. The stand-in touches no audio.
- Apple's recogniser: one audio engine for the listening session; one recognition request per phrase. `.beginNewPhrase` ends the current request and starts the next, so each transcript starts empty. A result that `isFinal`, or that carries `speechRecognitionMetadata` (on-phone recognition marks a finished stretch this way; UNVERIFIED on a real phone), is `finished`. Ask for both permissions on the first tap and start listening once both are granted.
- Bubble: over the bottom of the Mac picture, its bottom 12 pt above the fold line, colours as `LauncherNoteView`; at most two lines, cut at the start so the newest words show; "Listening…" until words are heard; takes no touches. The permission message uses the same place and look, goes on a tap or the next Microphone tap, and is read out by VoiceOver. If "Couldn't open" shows too, the two must not overlap.
- Identifiers: `dictation-bubble`, `dictation-message`, `dictation-reading` (invisible, only when `SIDECAR_TEST_DICTATION` is set; its value is the last listening session's language line).
- Leaving the front stops listening before `appEnteredBackground` starts the silence, so the background path is today's.

**Mac:** post events one after another on the main thread; clear the flags so a key held on the Mac's own keyboard cannot turn text into a shortcut.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, the new dictation and code-25 tests among them.
- `xcodegen generate` -- expected: the project is written; `git diff --stat` shows `Phone/Info.plist` gained only the two permission texts.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED (signed, as AGENTS.md requires; the app is not started).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator and runs no test).
- `grep -c "func testDictation" PhoneSimTests/SimulatorCheckUITests.swift` -- expected: at least 6.

**Manual checks (if no CLI):**
- The `testDictation…` tests run only on GitHub. Until that run is read they are compiled, not passed: say so.
- Untested by anything, for the user to try (written into `device-checklist.md`): speaking into the real iPhone; the real Mac typing at its cursor with a non-US layout and pressing Return; whether recognition really stays on the phone; dictation over USB and Wi-Fi; the Mac's sound and the background connection while and after listening.

## Auto Run Result

- Status: built
- **Summary:** The deck's Microphone button now works in all three layouts. A tap makes the phone listen and turns the button blue; a bubble over the bottom of the Mac's picture shows the words; each finished phrase goes to the Mac as text in a new message (code 25) and the Mac types it as written, with Return for a line break. A second tap, 3 s without new words, a recogniser failure, the deck going away, the picture stopping, Disconnect or the app leaving the front stops listening, and what was heard and not sent goes first. A refused microphone or speech-recognition permission shows a message with the Settings step. The protocol version is still 1 and no existing message changed.
- **Files changed:**
  - `SidecarKit/Sources/SidecarKit/Wire.swift`, `ClientSession.swift` -- the new text message, code 25, and the phone's call that sends it.
  - `SidecarKit/Sources/SidecarKit/Dictation.swift` (new) -- every decision: the joining space, when a phrase is sent and when listening stops, the typing steps, the language choice, the permission messages, the bubble's text and place, and the script the stand-in recogniser plays.
  - `SidecarKit/Sources/SidecarKit/DeckLayout.swift`, `DeckTouchRule.swift` -- Microphone acts on finger lift and is "off" while the Mac's picture is not showing.
  - `SidecarKit/Tests/SidecarKitTests/DictationTests.swift` (new), `WireTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- 20 new dictation tests, 3 for code 25, updated Microphone expectations.
  - `Host/InputInjector.swift`, `Host/HostController.swift` -- the Mac types received text from the typing steps (never run on a real Mac).
  - `Phone/Dictation.swift` (new) -- the dictation model, Apple's recogniser (never run) and the simulator check's scripted stand-in.
  - `Phone/PhoneAudio.swift` (new), `Phone/BackgroundAudio.swift`, `Phone/MacSoundPlayer.swift` -- one place decides the phone's audio setup, so listening, the Mac's sound and the background silence do not stop each other (never run with a real microphone).
  - `Phone/DictationBubble.swift` (new), `Phone/PhoneApp.swift`, `Phone/InputDeck.swift`; comments in `Phone/DeckButtonRow.swift`, `Phone/SideButtonDeck.swift` -- the bubble, the permission message, the test readout, and wiring to the button and to the session's life.
  - `project.yml`, `Phone/Info.plist` (regenerated) -- the two permission texts.
  - `PhoneSimTests/SimulatorCheckUITests.swift` -- 7 new `testDictation…` tests (67 tests in all) and 4 existing tests updated for the wired button.
  - `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- where dictation lives, what is covered, and steps 67 to 77 for the user to try.
- **Review findings:** 6 from the quick review. Patched 3 (medium 1, low 2): Disconnect now sends the unsent words first; the bubble and message are drawn under the launcher sheet; Bluetooth headphones keep the Mac's sound while listening. Deferred 1 (medium, unverified): phrases are sent from the recogniser's interim text. Rejected 2: the possible loss of the last phrase when a session is replaced mid-phrase (not decidable here, low if true, a sure fix needs a new send-then-close path); the "WireTests pass unchanged" wording (a plan-wording point: one check had to move from code 25 to 26).
- **Follow-up review recommended:** false (patched: high 0, medium 1, low 2).
- **Verification:**
  - `cd SidecarKit && swift test` -- 484 tests, 0 failures, after the review fixes.
  - `xcodegen generate` -- project written; `Phone/Info.plist` gained only the two permission texts.
  - Mac app build (signed, not started), iPhone app build, and `SimulatorCheck` build-for-testing -- all succeeded after the review fixes.
  - `grep -c "func testDictation"` -- 7.
  - Matrix audit: every row of the I/O matrix has a logic test in `DictationTests` or `WireTests` that ran and passed.
- **Residual risks:**
  - The 7 new simulator tests and the 4 edited ones are compiled and have never run; they run only on GitHub.
  - Never run on real devices: Apple's recogniser and the microphone, the Mac's typing (exact characters on a non-US layout, Return), the audio setup while and after listening (the Mac's sound, the background connection, Bluetooth headphones), dictation over USB and Wi-Fi. Device checklist steps 67 to 77; headphones are not in a step.
  - The last unfinished phrase may be lost when Disconnect or another Mac's connection ends the session mid-phrase.
- **Run details:** The skill's render command was run a second time by mistake during planning, with its output discarded; the same rendered workflow folder was in use before and after. The review fixes were applied in this session, because the implementing agent could only be continued in the background, which this workflow forbids.
