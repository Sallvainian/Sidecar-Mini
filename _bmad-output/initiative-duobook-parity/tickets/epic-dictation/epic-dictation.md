---
type: epic
title: "Speech from the phone is typed on the Mac"
parent: "initiative-duobook-parity"
covers: ["CAP-7"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
  - _bmad-output/initiative-duobook-parity/local/duobook-findings.md
companions:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
after: []
refined: true
risk: medium
status: done
---

# Speech from the phone is typed on the Mac

## Description

The Microphone button listens through the phone's microphone, turns speech into text on the phone, and types it where the Mac's cursor is; a dictation history keeps past results.

## Outcome

The user dictates into any Mac text field from the phone.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

How DuoBook joins phrases and keeps its history is in local/duobook-findings.md, row Dictation; the Microphone button's look and states are in the deck's [EXPERIENCE.md](../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md).

- **E07-REQ-01 — Listen:** WHEN the user taps the Microphone button while it is not listening, the phone app shall start listening through the phone's microphone.
- **E07-REQ-02 — On while listening:** WHILE the phone app listens, the Microphone button shall show "on".
- **E07-REQ-03 — Typed phrase by phrase:** WHEN the speaker pauses after a phrase, the Mac shall type that phrase where its text cursor is.
- **E07-REQ-04 — Exact characters:** The Mac shall type dictated punctuation, capitals, accented letters and non-Latin letters as recognised, whatever keyboard layout the Mac uses.
- **E07-REQ-05 — Joining space:** WHEN a phrase follows an earlier phrase of the same listening session, the phone app shall join them with one space, following DuoBook's joining rule.
- **E07-REQ-06 — New lines:** WHEN dictated text contains a line break, the Mac shall receive a Return key press in its place.
- **E07-REQ-07 — History adds:** WHEN listening stops after text was typed, the phone app shall add that session's text to the top of the dictation history.
- **E07-REQ-08 — No duplicates:** IF the finished text is already in the history, THEN the phone app shall move that entry to the top.
- **E07-REQ-09 — History limit:** The phone app shall keep at most the 100 most recent dictations.
- **E07-REQ-10 — History on the phone:** The phone app shall keep the dictation history on the phone across app restarts.
- **E07-REQ-11 — Resend:** WHEN the user taps a history entry, the Mac shall type that entry's text where its text cursor is.
- **E07-REQ-12 — Permission denied:** IF microphone or speech-recognition permission is denied, THEN the phone app shall name the missing permission and how to allow it.
- **E07-REQ-13 — Recognition fails:** IF recognition fails or hears no words, THEN the phone app shall stop listening.
- **E07-REQ-14 — Accessibility:** The Microphone button shall carry the VoiceOver label "Dictate".
- **E07-REQ-15 — Simulator check:** The GitHub simulator check shall cover the Microphone button's states, the words bubble, the denied-permission message and the history's resend, delete and Clear All.
- **E07-REQ-16 — Tap to stop:** WHEN the user taps the Microphone button while listening, the phone app shall stop listening.
- **E07-REQ-17 — Rest typed at stop:** WHEN listening stops, the Mac shall type any heard text not yet typed.
- **E07-REQ-18 — Silence stop:** WHEN 3 s pass with no new words heard, the phone app shall stop listening.
- **E07-REQ-19 — Words bubble:** WHILE the phone app listens, a bubble above the deck shall show the words as heard.
- **E07-REQ-20 — Bubble hides:** WHEN listening stops, the phone app shall hide the words bubble.
- **E07-REQ-21 — History by long press:** WHEN the user presses and holds the Microphone button, the phone app shall open the dictation history without listening.
- **E07-REQ-22 — Delete one:** WHEN the user swipes a history entry away, the phone app shall delete that entry.
- **E07-REQ-23 — Clear All:** WHEN the user taps Clear All and confirms, the phone app shall delete every history entry.
- **E07-REQ-24 — Clear All cancelled:** IF the user cancels the Clear All confirmation, THEN the phone app shall keep every history entry.
- **E07-REQ-25 — Phone's language:** The phone app shall recognise speech in the phone's language.
- **E07-REQ-26 — On the phone first:** WHERE the phone can recognise its language on the phone, the phone app shall recognise speech without Apple's servers.
- **E07-REQ-27 — Server fallback:** WHERE the phone cannot recognise its language on the phone, the phone app shall use Apple's speech servers.
- **E07-REQ-28 — Selected for VoiceOver:** WHILE the phone app listens, VoiceOver shall report the Microphone button as selected.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Dictate into the Mac: tap to listen, words bubble, phrase-by-phrase typing with exact characters, tap or silence to stop, phone's language, permission help, new text message; logic tests and the GitHub simulator check prove the phone's side, the real microphone and the Mac's typing are left for the user to try | E07-REQ-01, E07-REQ-02, E07-REQ-03, E07-REQ-04, E07-REQ-05, E07-REQ-06, E07-REQ-12, E07-REQ-13, E07-REQ-14, E07-REQ-15, E07-REQ-16, E07-REQ-17, E07-REQ-18, E07-REQ-19, E07-REQ-20, E07-REQ-25, E07-REQ-26, E07-REQ-27, E07-REQ-28 | INV-1, INV-2, INV-3 | — |
| **S2** | Dictation history: kept on the phone, opened by long press, resend, swipe to delete, Clear All with confirmation | E07-REQ-07, E07-REQ-08, E07-REQ-09, E07-REQ-10, E07-REQ-11, E07-REQ-15, E07-REQ-21, E07-REQ-22, E07-REQ-23, E07-REQ-24 | INV-1 | — |

## Done when

- `swift test` and the GitHub simulator check pass for both stories: phrases reach the stand-in Mac exactly, with the joining space and line breaks as Return presses in the typing plan.
- Untested, the user tries it himself: a sentence spoken into the real iPhone appears in the focused Mac text field, punctuation, capitals and non-English letters included.
- Tapping the Microphone button again, or 3 s of silence, stops listening and types what was left.
- A long press on the Microphone button opens the history, which resends, deletes one entry, and clears all after a confirmation.
- Denied microphone or speech permission shows how to allow it.
- The simulator check on GitHub covers the Microphone button, the words bubble, the history and the denied-permission message.

## Boundaries

- Touch point: the Microphone button comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Touch point: the Dictate and Dictation History items in the "…" menu; owner: epic-more-menu.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-7) and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, sections Button states and Accessibility Floor (Microphone "on" while listening, label "Dictate")
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Dictation (kept local)

## Notes

- Decision (2026-12-05): Tap the Microphone button to start and tap again to stop; listening also stops after 3 s with no new words (coordinator for the user; 3 s chosen here: long enough for a breath between sentences, short enough that a forgotten stop costs little).
- Decision (2026-12-05): Text is typed phrase by phrase when the speaker pauses, plus whatever is left when listening stops; never word by word, because recognition revises words as it goes (coordinator for the user).
- Decision (2026-12-05): While listening, the Microphone button is blue and a small bubble above the deck shows the words as heard (coordinator for the user).
- Decision (2026-12-05): A long press on the Microphone button opens the history; epic-more-menu adds its menu item later and the long press stays (coordinator for the user).
- Decision (2026-12-05): The history deletes one entry by swipe and has Clear All with a confirmation (coordinator for the user).
- Decision (2026-12-05): Dictation hears the phone's language (coordinator for the user).
- Decision (2026-12-05): Speech is recognised on the phone when the language allows it, otherwise by Apple's servers (coordinator for the user).
- Decision (2026-12-05): No `Wire.protocolVersion` raise: an older Mac skips unknown message types (`Message.decode` returns nil), so dictation types nothing there and nothing else breaks (confirmed).
- Decision (2026-12-05): Dictated text travels in a new text message under INV-1, because today's key message sends key codes that the Mac's keyboard layout turns into characters (confirmed).
- Decision (2026-12-05): The Mac types dictated text under the Accessibility permission it already uses for keys; no new Mac permission (confirmed).
- Decision (2026-12-05): The simulator check feeds a stand-in recogniser fixed text, because the check cannot speak into the simulator (confirmed).
- Decision (2026-12-05): Dictation works over USB and Wi-Fi (confirmed).
- Decision (2026-12-05): No epic PRD and no UX design pass: the answers above settle the behaviour of this small overlay (coordinator for the user).
- Decision (2026-12-05): Two stories: S1 dictate into the Mac, S2 the history; S2 waits on S1, which records nothing to resend until it types.
- Decision (2026-12-05): S1 starts once the laptop deck's story 1.1 is done, not the whole deck epic: story 1.1 draws the Microphone button greyed out for this epic to wire; layouts B and C (deck stories 1.3 and 1.4) place the same button whenever they land (coordinator for the user, as epic-app-launcher did).
- Decision (2026-12-05): Whichever of dictation story 1 and the "…" menu's story 1 is built first creates the phone-to-Mac text message (next free `MessageType` code, INV-1); the other reuses it. Neither waits on the other (coordinator for the user).
- Decision (2026-12-05): A failure counts as listening stopping, so heard text not yet typed is still typed (E07-REQ-17); E07-REQ-13 no longer says "type nothing", which contradicted it.
- Warning: Dictation shares the phone's audio session settings with Mac sound (epic-mac-sound) and the silence that keeps the connection alive in the background (Phone/BackgroundAudio.swift). Whichever of dictation and Mac sound is built second must keep the others working, and nothing in BackgroundAudio may be removed (AGENTS.md). This is a warning, not a wait (coordinator).
- Code: today's key message sends key codes, and an older Mac skips unknown message types (SidecarKit/Sources/SidecarKit/Wire.swift, KeyEvent and Message.decode).
- Decision (2026-12-05): A history entry is one listening session's text, from tap to stop, not each phrase (confirmed).
- Decision (2026-12-05): A new listening session starts with no joining space, since the Mac's cursor may have moved to another field (confirmed).
- Decision (2026-12-05): A phrase ends when the recogniser finishes it or after 1 s with no new words (confirmed).
- Decision (2026-12-05): Tapping a history entry resends it and closes the history (confirmed).
- Decision (2026-12-05): Each history entry keeps the date it was dictated, as DuoBook's does (confirmed).
- Decision (2026-12-05): No mockup for the words bubble or the history list; the builder follows DESIGN.md and standard iOS style (confirmed).
- Decision (2026-12-05): Both stories approved (coordinator for the user).
- Decision (2026-12-05): No story needs a person (initiative Notes, Decision "No story needs a person"). Both stories are hitl = false. Nothing in this epic waited on a typing verdict.
- Decision (2026-12-05): No test uses the user's Mac (initiative Notes, Decision "no test uses the user's Mac", which replaces the local check on this Mac). Every check against the real Mac app or with the real iPhone is deleted. The joining rule, the language rule and the typing plan (text into pieces and Return presses) live in SidecarKit for `swift test`; the phone's side runs in the GitHub simulator check against the stand-in Mac; speaking into the real phone and the Mac typing are listed in each story under Untested for the user to try.
- Closure check (2026-12-07): done, with no fix required first. Checked on the loop's branch `loop/integration` at `78aa4bb`, the same files as pull request 8 (`feat/dictation`, `27b4ea1`). Two separate reads of the code, one of listening and typing (story 1) and one of the history (story 2), each followed every requirement from the touch or the incoming message to its effect and to the test that proves it: all 28 requirements have code behind them, every dated Decision above that fixes behaviour is followed, and the three invariants hold (`Wire.swift` only gained lines, 23 added and none removed, the new message being code 25, and a logic test shows a build that knows codes up to 24 reading past it; story 2 added no message and resends an entry in that same message; `Wire.protocolVersion` is still 1; `Host/CGVirtualDisplay.h` is unchanged and the Mac types with macOS's public calls). The Warning above about the phone's one audio session is heeded as far as reading can tell: nothing was removed from `Phone/BackgroundAudio.swift`, the session's settings are chosen in one place (`PhoneAudio.setCategory()`), and `stop(keepSessionActive: macSound.isPlaying)` is kept; that the Mac's sound and the background connection go on around dictation on a real iPhone is untried. Nothing was built that Boundaries rules out: the "…" menu has no dictation item. Requirements less than fully shown. E07-REQ-15: the ten dictation tests of the simulator check (seven of story 1, three of the history) are written, check real things and are run by the GitHub workflow, and have never run to the end (next Decision). E07-REQ-03, E07-REQ-04, E07-REQ-06, E07-REQ-11 and E07-REQ-17, the Mac's side: the Mac typing the text and pressing Return is compiled and untested, as the Decision of 2026-12-05 above ("No test uses the user's Mac") says it would be; the message, the typing plan and when a phrase is sent are proven by logic tests. E07-REQ-01, E07-REQ-26 and E07-REQ-27: the real microphone and Apple's recogniser (`AppleRecogniser`) have never run anywhere; the simulator check uses the stand-in recogniser. E07-REQ-02, E07-REQ-20, E07-REQ-24 and E07-REQ-28 have simulator tests only, no logic test. E07-REQ-10: logic tests prove each change saved and read back on a settings store of the test's own; the phone's real settings surviving a real restart is shown only by a simulator test. E07-REQ-21: the rule for the hold is proven by logic tests for layout C; the half-second timer, and in layouts A and B the whole hold, are checked only by simulator tests. The logic tests pass: 501 run with 0 failures, on this branch and in the short job of GitHub run 47816636358 on `27b4ea1`, where the Mac app, the viewer and the phone app also compile. The Claude review, run 47816636255 on `27b4ea1`, found "no blocking issues". `Done when` lines 3, 4 and 5 hold in the code and the logic tests; line 2, which the epic leaves to the user, is device-checklist steps 67 to 77, and steps 78 to 81 are the history on the real phone. No retrospective was written: the owner does not want one run (epic-mac-sound's Notes, Decision of 2026-12-06).
- Decision (2026-12-07): The simulator check does not hold up closing this epic, by the owner's decision of 2026-12-06 recorded in epic-mac-sound's Notes ("No, we're not waiting 50 minutes ever." and "If it's unrelated to the app, we move forward."). What the check showed when the epic closed: no run with the dictation tests has finished, so `Done when` line 1's "and the GitHub simulator check pass", line 6 and E07-REQ-15 are not shown. The run on story 1's commit `3433d3e` (the simulator job of run 47810222902) was cancelled when story 2's commit was pushed; the run on `27b4ea1` (the simulator job of run 47816636358) was still going when the epic closed. Its result is read when it lands: a failure that is or may be the app's is fixed in the next pull request. Read first: the two tests in which a finger slides off Microphone, because story 2's half-second hold made them depend on timing and a slow simulator may open the history there (DW-35), and the three history tests, the only check of the hold in the running app.
- Not blocking, left as follow-ups (2026-12-07): the deferred-work ledger lists DW-34 and DW-35 as open. DW-34 is the one to try first on the real phone (checklist step 67): each phrase is sent from the recogniser's unfinished text after 1 s without new words and the request is then ended, so punctuation or a correction Apple adds only at the end may never be typed, which touches E07-REQ-04. From the Claude review and both reads: a tap on Microphone does nothing on screen when none of the phone's languages is one the recogniser knows, or when the recogniser cannot start, for example offline with a language that needs Apple's servers; only a log line is written, where the user should be told why. For the owner to judge: E07-REQ-07 says an entry is added after text was "typed", and the phone adds what it sent, so with a connection that drops in the middle of a phrase the entry may hold words the Mac never got; an entry is saved trimmed, so a dictation that ended with a line break is sent again without it. UNVERIFIED beyond the reads: on Disconnect, or when another Mac takes over, the last unfinished phrase is sent and the connection is closed on the next line, so it may not arrive. No test reads the date shown under a history entry. Each story had one review pass. How the bubble and the history sheet look, the long press and the swipe under a real finger, and iOS's two permission questions are untested by anything and are the user's own tries.
