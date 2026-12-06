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

Using the Microphone button that laptop-deck story 1.1 draws, a tap listens through the phone, shows the words in a bubble above the deck, and types each finished phrase exactly on the Mac through a new text message until a second tap or 3 s of silence stops it. Logic tests and the GitHub simulator check prove the phone's side; the real microphone and the Mac's typing are left for the user to try.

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
| E07-REQ-04 | The new text message given "Ça va? Ünïcödé, 東京." | Encodes and decodes to exactly that text | Swift test |
| E07-REQ-04 | Stand-in recogniser hears "Ça va? Ünïcödé, 東京." | Stand-in Mac receives exactly that text | Simulator check |
| E07-REQ-04, -06 | Typing plan given "東京😀 ok" and a text longer than one typing piece | Pieces join back to the exact text; no character, emoji included, is split | Swift test |
| E07-REQ-06 | Text "one\ntwo" | Typing plan: "one", a Return press, "two"; the stand-in Mac receives "one\ntwo" in the text message | Swift test and simulator check |
| E07-REQ-16, -17, -20, -02 | Tap Microphone again mid-phrase | Unsent words arrive; button not "on"; bubble gone | Simulator check |
| E07-REQ-18 | No new words for 3 s | Listening stops | Simulator check |
| E07-REQ-12 | Microphone or speech permission denied | The matching message with the Settings step | Simulator check |
| E07-REQ-13 | Stand-in recogniser hears nothing, then reports a failure | Listening stops; stand-in Mac receives no text | Simulator check |
| E07-REQ-13, -17 | Stand-in recogniser fails after hearing "half a" | Listening stops; stand-in Mac receives "half a" | Simulator check |
| E07-REQ-14, -28 | VoiceOver reads the button, idle and listening | "Dictate"; selected only while listening | Simulator check (accessibility values) |
| E07-REQ-25, -26, -27 | Language rule given a language and whether the phone recognises it on the phone | That language; on the phone when it can, else Apple's servers | Swift test |
| E07-REQ-25, -26, -27 | App launched in French (`-AppleLanguages (fr)`); the stand-in recogniser says French can, then cannot, be recognised on the phone | A readout shown only under the tests' launch argument reads "fr-FR, on phone", then "fr-FR, server" | Simulator check |
| INV-1 | Swift tests for the new message | Encodes and decodes; older codes unchanged | `swift test` |

Verify: swift test covers the joining rule, the new text message carrying “Ça va? Ünïcödé, 東京.” unchanged, the SidecarKit plan that turns received text into typing steps (“one” line break “two” becomes “one”, a Return press, “two”, never splitting a character) and the language rule. The GitHub simulator check, with the stand-in recogniser and the stand-in Mac, shows the button “on” and the words bubble while listening; the stand-in Mac receiving each phrase exactly, with the joining space; listening stopping on a second tap, after 3 s of silence or on a failure, with the rest sent; both denied-permission messages; the VoiceOver label and selected state; and the chosen language and on-phone or server choice. Untested, the user tries it himself: speaking into the real iPhone and the real Mac typing the text.

## Untested: the user tries this himself

- Speaking into the real iPhone's microphone and Apple's recogniser turning it into words, including which punctuation it hears (E07-REQ-01, -03).
- The real Mac typing received text where its cursor is, character for character with a non-US keyboard layout, and pressing Return for a line break (E07-REQ-03, -04, -06; the Mac-side code in `Host/`).
- Whether Apple's recogniser really works on the phone without its servers for the phone's language (E07-REQ-26, -27); the tests check only what the app asks for.
- Dictation over the USB cable and over Wi-Fi with the real Mac app.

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
- Decision (2026-12-05): The joining rule, the language rule and the typing plan (received text into text pieces and Return presses, never splitting a character) live in SidecarKit so `swift test` covers them; the Mac only carries out the plan (initiative Notes, Decision "no test uses the user's Mac").
- Assumption: The phone asks for microphone and speech-recognition permission on the first tap; their explanation texts go in `project.yml`, followed by `xcodegen generate`.
- Assumption: Listening needs the phone's audio set up for recording as well as playback; the silent background audio that keeps the connection alive must keep working (AGENTS.md lists its three parts).
- Decision (2026-12-05): This story waits only on laptop-deck story 1.1 (layout A's greyed-out Microphone button); layouts B and C place the same button when their deck stories land (epic Notes).
- Assumption: The stand-in recogniser also plays the permission states (granted, microphone denied, speech denied), since it is UNVERIFIED that the simulator can deny speech-recognition permission.
- Decision (2026-12-05): No step of this story needs a person (initiative Notes, Decision "No story needs a person"); what the tests cannot reach is listed under Untested for the user to try.
- Decision (2026-12-05): No test uses the user's Mac (initiative Notes, Decision "no test uses the user's Mac", which replaces the local check on this Mac). The local checks against the real Mac app (exact characters on a French layout, the spoken sentence, the language readout) are deleted; their logic moves to `swift test` and the GitHub simulator check, and the rest is listed under Untested.
- Warning: Listening shares the phone's audio settings with Mac sound (epic-mac-sound) and the background-connection silence; see the epic's Notes.
