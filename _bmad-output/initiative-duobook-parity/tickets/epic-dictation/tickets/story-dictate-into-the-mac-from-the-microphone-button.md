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

Using the Microphone button that laptop-deck story 1.1 draws, a tap listens through the phone, shows the words in a bubble above the deck, and types each finished phrase exactly on the Mac through a new text message until a second tap or 3 s of silence stops it. A local check on this Mac then proves it against the real Mac app from the iPhone Duo simulator: the Mac speaks a fixed sentence into its own microphone, which the simulator uses as the phone's, standing in for the user's voice, and records what the Mac types.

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
| E07-REQ-04 | Text "Ça va? Ünïcödé, 東京." fed through the stand-in recogniser in the iPhone Duo simulator (a launch argument only the tests pass), connected over Wi-Fi to the real Mac app; a Mac script switches the Mac to the French keyboard layout, then back | The recording window on the Mac (probe.swift) receives exactly that text, character for character | Local check on this Mac (simulator test runner and AXe; Mac script) |
| E07-REQ-06 | Text "one\ntwo" through the stand-in recogniser in the simulator, connected to the real Mac app | The recording window receives "one", a Return key press, "two" | Local check on this Mac |
| E07-REQ-01, -03, -18 (stand-in voice) | The simulator test taps Microphone with Apple's recogniser, microphone permission granted with `xcrun simctl privacy` and the speech prompt allowed by the test; a Mac script sets the Mac's volume and plays "Hello there, how are you today" with `say`, which the Mac's microphone, the simulator's microphone, hears | Recording window receives at least 5 of the 6 words (case and punctuation ignored); the button stops reporting selected 3 to 5 s after the words bubble last changed | Local check on this Mac. Stand-in: the Mac's synthetic voice and microphone replace a person's voice and the phone's microphone. UNVERIFIED that the simulator hands the Mac's microphone to the app and runs Apple's recogniser; if not, SKIP, and the microphone path stays untested |
| E07-REQ-06 | Text "one\ntwo" | Mac gets "one", a Return press, "two" | Swift test and simulator check |
| E07-REQ-16, -17, -20, -02 | Tap Microphone again mid-phrase | Unsent words arrive; button not "on"; bubble gone | Simulator check |
| E07-REQ-18 | No new words for 3 s | Listening stops | Simulator check |
| E07-REQ-12 | Microphone or speech permission denied | The matching message with the Settings step | Simulator check |
| E07-REQ-13 | Stand-in recogniser hears nothing, then reports a failure | Listening stops; stand-in Mac receives no text | Simulator check |
| E07-REQ-13, -17 | Stand-in recogniser fails after hearing "half a" | Listening stops; stand-in Mac receives "half a" | Simulator check |
| E07-REQ-14, -28 | VoiceOver reads the button, idle and listening | "Dictate"; selected only while listening | Simulator check (accessibility values) |
| E07-REQ-25, -26, -27 | Language rule given a language and whether the phone recognises it on the phone | That language; on the phone when it can, else Apple's servers | Swift test |
| E07-REQ-25, -26, -27 | The simulator test launches the app in French (`-AppleLanguages (fr)`), then in a language Apple reports it cannot recognise on the device, picked from Apple's list at run time | A readout shown only under the tests' launch argument names the recogniser's language and "on phone" or "server", matching what Apple reports; SKIP if every language is on the device | Local check on this Mac. Stand-in: checks the setting the app gives Apple's recogniser, not where Apple processed the speech; UNVERIFIED that the simulator reports the same on-device languages as a real iPhone Duo |
| INV-1 | Swift tests for the new message | Encodes and decodes; older codes unchanged | `swift test` |

Verify: Local check on this Mac, not GitHub: the iPhone Duo simulator connects over Wi-Fi to the real Mac app and is driven by the simulator test runner and AXe, while a Mac script reads what the Mac received. Fixed text “Ça va? Ünïcödé, 東京.” fed through the stand-in recogniser arrives character for character in the recording window on the Mac (probe.swift), with the Mac switched by script to the French keyboard layout. Spoken path: the Mac speaks “Hello there, how are you today” with the say command while the simulator app listens through the simulator's microphone, which is the Mac's own microphone; the recording window receives at least 5 of its 6 words, and the Microphone button stops reporting selected 3 to 5 s after the words bubble last changed. UNVERIFIED that the simulator hands the Mac's microphone to the app and runs Apple's recogniser; if it does not, the spoken part reports SKIP and the microphone and recogniser stay untested. Stand-in: the Mac's synthetic voice replaces the user's; recognition of a real voice, and the punctuation Apple hears in speech, is not tested.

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
- Decision (2026-12-05): No step of this story needs a person (initiative Notes, Decision "No story needs a person"): the spoken check uses the Mac's voice as a stand-in, exact characters run through the stand-in recogniser, and the language rule is checked by what the app asks Apple's recogniser for.
- Decision (2026-12-05): No check uses the real iPhone (initiative Notes, Decision "no check uses the real iPhone", which replaces the cable Decision): the checks that ran on the real iPhone now run in the local check (the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe; a Mac script reads what the Mac received; runs on this Mac, not GitHub). The cable check and the "ignore the cable" setting are dropped; the simulator has no cable, so dictation over USB is not checked, and Wi-Fi carries the same messages. This story adds its local dictation steps and the Mac script that reads the result.
- Assumption: The recording window (probe.swift) stands in for a Mac text field: it records the characters the Mac types as keyboard events, which macOS hands to the front app's cursor. It needs the Accessibility permission for the program running the check, and reports SKIP without it.
- Assumption: The Mac's microphone hears its own speaker playing `say`; the check prints the words received, so a weak result shows.
- Warning: Listening shares the phone's audio settings with Mac sound (epic-mac-sound) and the background-connection silence; see the epic's Notes.
