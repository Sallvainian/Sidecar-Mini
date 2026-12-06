---
id: 1
type: story
title: "Dictate into the Mac from the Microphone button"
parent: epic-dictation
covers: [E07-REQ-01, E07-REQ-02, E07-REQ-03, E07-REQ-04, E07-REQ-05, E07-REQ-06, E07-REQ-12, E07-REQ-13, E07-REQ-14, E07-REQ-15, E07-REQ-16, E07-REQ-17, E07-REQ-18, E07-REQ-19, E07-REQ-20, E07-REQ-25, E07-REQ-26, E07-REQ-27, E07-REQ-28]
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png]
after: ['1.1']
refined: true
hitl: false
risk: medium
---

# Dictate into the Mac from the Microphone button

## Description

Using the Microphone button that laptop-deck story 1.1 draws, a tap listens through the phone, shows the words in a bubble above the deck, and types each finished phrase exactly on the Mac through a new text message until a second tap or 3 s of silence stops it. The device check then proves it on the real Mac and iPhone Duo: the Mac speaks a fixed sentence to the phone's microphone and records what it is typed, standing in for the user's voice, which the simulator cannot hear.

## Requirements

- **E07-REQ-01 — Listen:** WHEN the user taps the Microphone button while it is not listening, the phone app shall start listening through the phone's microphone.
- **E07-REQ-02 — On while listening:** WHILE the phone app listens, the Microphone button shall show "on".
- **E07-REQ-02 — Off after stop:** WHEN listening stops, the Microphone button shall return to its not-"on" look.
- **E07-REQ-19 — Words bubble:** WHILE the phone app listens, a bubble above the deck shall show the words heard in this session.
- **E07-REQ-03 — Phrase sent:** WHEN a phrase ends, the phone app shall send that phrase's text to the Mac.
- **E07-REQ-03 — Typed at the cursor:** WHEN the Mac receives dictated text, the Mac shall type it where the frontmost app's text cursor is.
- **E07-REQ-04 — Exact characters:** The Mac shall type the received text character for character, whatever keyboard layout the Mac uses.
- **E07-REQ-05 — First phrase:** WHEN the first phrase of a listening session is sent, the phone app shall send it without a leading space.
- **E07-REQ-05 — Joining space:** WHEN a later phrase of the same session is sent, the phone app shall add a leading space wherever DuoBook's joining rule adds one.
- **E07-REQ-06 — New lines:** WHEN dictated text contains a line break, the Mac shall receive a Return key press in its place.
- **E07-REQ-16 — Tap to stop:** WHEN the user taps the Microphone button while listening, the phone app shall stop listening.
- **E07-REQ-17 — Rest sent at stop:** WHEN listening stops, the phone app shall send any heard text not yet sent.
- **E07-REQ-18 — Silence stop:** WHEN 3 s pass with no new words heard, the phone app shall stop listening.
- **E07-REQ-20 — Bubble hides:** WHEN listening stops, the phone app shall hide the words bubble.
- **E07-REQ-25 — Phone's language:** The phone app shall recognise speech in the phone's language.
- **E07-REQ-26 — On the phone first:** WHERE the phone can recognise its language on the phone, the phone app shall recognise speech without Apple's servers.
- **E07-REQ-27 — Server fallback:** WHERE the phone cannot recognise its language on the phone, the phone app shall use Apple's speech servers.
- **E07-REQ-12 — Microphone denied:** IF microphone permission is denied, THEN the phone app shall say microphone access is off and how to turn it on in Settings.
- **E07-REQ-12 — Speech denied:** IF speech-recognition permission is denied, THEN the phone app shall say speech recognition is off and how to turn it on in Settings.
- **E07-REQ-13 — Recognition fails:** IF recognition fails or hears no words, THEN the phone app shall stop listening.
- **E07-REQ-14 — Accessibility:** The Microphone button shall carry the VoiceOver label "Dictate".
- **E07-REQ-28 — Selected for VoiceOver:** WHILE the phone app listens, VoiceOver shall report the Microphone button as selected.
- **E07-REQ-15 — Simulator check:** The GitHub simulator check shall cover the Microphone button's states, the words bubble, the text the stand-in Mac receives, and both denied-permission messages.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate), `INV-3` (Private API)
- Must not change: the key message and every existing message layout; dictated text uses a new message code.
- Must not change: the app staying connected in the background, during and after dictation; the existing background check still passes.
- Must not change: the deck's button rules: the tap acts on finger lift, sliding off does nothing, and buttons send nothing until connected.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E07-REQ-01, -02, -19 | Tap Microphone; stand-in recogniser hears "hello world" | Button "on"; bubble shows "hello world" | Simulator check |
| E07-REQ-03, -05 | Stand-in phrases "Hello there." then "how are you" | Stand-in Mac receives "Hello there." then " how are you" | Simulator check |
| E07-REQ-05 | Next phrase starts with any of `. , ! ? ; : ) ] ’ ”` | No space added | Swift test |
| E07-REQ-05 | Previous phrase ends with any of `( [ { “ ‘`, or either side has a space or line break | No space added | Swift test |
| E07-REQ-05 | First phrase "  hi" of a session | "hi", leading spaces dropped | Swift test |
| E07-REQ-04 | Text "Ça va? Ünïcödé, 東京." fed through the stand-in recogniser on the real phone (a launch argument only the tests pass); run.py switches the Mac to the French keyboard layout by script, then back | The recording window on the Mac (probe.swift) receives exactly that text, character for character | Device check (run.py, PhoneUITests) |
| USB and Wi-Fi (epic Notes) | The E07-REQ-04 text check, run twice with the cable plugged in: first over the cable, then with run.py turning on the Mac app's test-only "ignore the cable" setting so the session runs over Wi-Fi, and turning it off afterwards | The recording window receives exactly that text both times; the Mac's log shows a cable session for the first run and a Wi-Fi session for the second | Device check |
| E07-REQ-06 | Text "one\ntwo" through the stand-in recogniser on the real phone | The recording window receives "one", a Return key press, "two" | Device check |
| E07-REQ-01, -03, -18 (stand-in voice) | PhoneUITests taps Microphone with the real recogniser and accepts iOS's microphone and speech prompts by tapping Allow; run.py sets the Mac's volume by script and plays "Hello there, how are you today" with `say` | Recording window receives at least 5 of the 6 words (case and punctuation ignored); the button stops reporting selected 3 to 5 s after the words bubble last changed | Device check. Stand-in: the Mac's synthetic voice replaces a person's; recognition of a real voice or accent is not tested |
| E07-REQ-06 | Text "one\ntwo" | Mac gets "one", a Return press, "two" | Swift test and simulator check |
| E07-REQ-16, -17, -20, -02 | Tap Microphone again mid-phrase | Unsent words arrive; button not "on"; bubble gone | Simulator check |
| E07-REQ-18 | No new words for 3 s | Listening stops | Simulator check |
| E07-REQ-12 | Microphone or speech permission denied | The matching message with the Settings step | Simulator check |
| E07-REQ-13 | Stand-in recogniser hears nothing, then reports a failure | Listening stops; stand-in Mac receives no text | Simulator check |
| E07-REQ-13, -17 | Stand-in recogniser fails after hearing "half a" | Listening stops; stand-in Mac receives "half a" | Simulator check |
| E07-REQ-14, -28 | VoiceOver reads the button, idle and listening | "Dictate"; selected only while listening | Simulator check (accessibility values) |
| E07-REQ-25, -26, -27 | Language rule given a language and whether the phone recognises it on the phone | That language; on the phone when it can, else Apple's servers | Swift test |
| E07-REQ-25, -26, -27 | PhoneUITests launches the app in French (`-AppleLanguages (fr)`), then in a language this phone cannot recognise on the phone, picked from Apple's list at run time | A readout shown only under the tests' launch argument names the recogniser's language and "on phone" or "server", matching what Apple reports this phone supports; SKIP if every language is on the phone | Device check. Stand-in: checks the setting the app gives Apple's recogniser, not where Apple processed the speech |
| INV-1 | Swift tests for the new message | Encodes and decodes; older codes unchanged | `swift test` |

Verify: Device check on the real Mac and iPhone Duo (DeviceCheck/run.py driving PhoneUITests): while the phone app listens through its real microphone, the Mac speaks the fixed sentence “Hello there, how are you today” with the say command, and the recording window on the Mac (probe.swift) receives at least 5 of its 6 words; the Microphone button then stops reporting selected 3 to 5 s after the words bubble last changed. Fixed text “Ça va? Ünïcödé, 東京.” fed through the stand-in recogniser on the real phone arrives character for character with the Mac switched by script to the French keyboard layout, run twice with the cable plugged in: once over the cable, and once over Wi-Fi with the Mac app's test-only “ignore the cable” setting on, which the check turns off afterwards. Stand-in: the Mac's synthetic voice replaces the user's; how well Apple's recogniser understands a real voice, and which punctuation it hears in speech, is not tested.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-dictation/epic-dictation.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#button-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#every-deck-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Dictation (kept local)

## Notes

- Decision (2026-12-05): The words bubble has no mockup; it follows DESIGN.md's colours and sits above the deck without covering the keyboard (confirmed).
- Decision (2026-12-05): If the "…" menu's story 1 has not already added the phone-to-Mac text message, this story adds it with the next free `MessageType` code; otherwise it reuses that message (epic Notes).
- Assumption: The joining and line-break rules live in SidecarKit, so `swift test` covers them.
- Assumption: The phone asks for microphone and speech-recognition permission on the first tap; their explanation texts go in `project.yml`, followed by `xcodegen generate`.
- Assumption: Listening needs the phone's audio set up for recording as well as playback; the silent background audio that keeps the connection alive must keep working (AGENTS.md lists its three parts).
- Decision (2026-12-05): This story waits only on laptop-deck story 1.1 (layout A's greyed-out Microphone button); layouts B and C place the same button when their deck stories land (epic Notes).
- Assumption: The stand-in recogniser also plays the permission states (granted, microphone denied, speech denied), since it is UNVERIFIED that the simulator can deny speech-recognition permission.
- Decision (2026-12-05): No step of this story needs a person (initiative Notes, Decision "No story needs a person"): the spoken check runs in the device check with the Mac's voice as a stand-in, exact characters run through the stand-in recogniser on the real phone, and the language rule is checked by what the app asks Apple's recogniser for. This story adds its dictation steps to DeviceCheck/run.py and PhoneUITests.
- Decision (2026-12-05): The typed-text device check runs twice, over the cable and over Wi-Fi, so "Dictation works over USB and Wi-Fi" (epic Notes) is checked. The cable stays plugged in; the Wi-Fi run uses the Mac app's test-only "ignore the cable" setting and turns it off after (initiative Notes, Decision on the cable staying plugged in; coordinator). If no earlier story has added that setting, this story adds it.
- Assumption: The recording window (probe.swift) stands in for a Mac text field: it records the characters the Mac types as keyboard events, which macOS hands to the front app's cursor. It needs the Accessibility permission the device check's typing steps already use, and reports SKIP without it.
- Assumption: The phone lies near enough to the Mac's speaker to hear `say`; the device check prints the words received, so a weak result shows.
- Warning: Listening shares the phone's audio settings with Mac sound (epic-mac-sound) and the background-connection silence; see the epic's Notes.
