---
id: 2
type: story
title: "Dictation history: resend, delete and clear"
parent: epic-dictation
covers: [E07-REQ-07, E07-REQ-08, E07-REQ-09, E07-REQ-10, E07-REQ-11, E07-REQ-15, E07-REQ-21, E07-REQ-22, E07-REQ-23, E07-REQ-24]
invariants: [INV-1]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md]
after: [1]
refined: true
hitl: false
risk: low
---

# Dictation history: resend, delete and clear

## Description

Each listening session's text from story 1 is kept on the phone, newest first, up to 100; a long press on the Microphone button opens the list, where a tap resends an entry through story 1's text message, a swipe deletes one, and Clear All empties it after a confirmation.

## Requirements

- **E07-REQ-07 — History adds:** WHEN listening stops after text was sent, the phone app shall add the session's text, trimmed, to the top of the history.
- **E07-REQ-07 — Nothing to add:** IF a listening session sent no text, THEN the phone app shall leave the history unchanged.
- **E07-REQ-08 — No duplicates:** IF the finished text matches an existing entry, THEN the phone app shall move that entry to the top.
- **E07-REQ-09 — History limit:** WHEN an entry is added to a history of 100, the phone app shall drop the oldest entry.
- **E07-REQ-10 — Kept on restart:** The phone app shall show the same history after the app restarts.
- **E07-REQ-21 — Long press:** WHEN the user presses and holds the Microphone button, the phone app shall open the dictation history.
- **E07-REQ-21 — No listening:** WHEN a long press opens the history, the phone app shall not start listening.
- **E07-REQ-07 — Newest first:** The history shall list its entries newest first.
- **E07-REQ-11 — Resend:** WHEN the user taps a history entry, the Mac shall type that entry's text where its text cursor is.
- **E07-REQ-22 — Delete one:** WHEN the user swipes a history entry away, the phone app shall delete that entry.
- **E07-REQ-23 — Clear All asks:** WHEN the user taps Clear All, the phone app shall ask for confirmation.
- **E07-REQ-23 — Clear All confirmed:** WHEN the user confirms Clear All, the phone app shall delete every history entry.
- **E07-REQ-24 — Clear All cancelled:** IF the user cancels the Clear All confirmation, THEN the phone app shall keep every history entry.
- **E07-REQ-15 — Simulator check:** The GitHub simulator check shall cover opening the history by long press, resend, swipe delete, and Clear All confirmed and cancelled.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility)
- Must not change: story 1's listening and typing; resend uses story 1's text message, with no new message code.
- Boundary: the "Dictation History" item in the "…" menu belongs to epic-more-menu; the long press stays after it lands.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E07-REQ-07, -08 | Sessions "a", "b", then "a" again | History reads "a", "b" | Swift test |
| E07-REQ-07 | Session text "  hello \n" | Entry "hello" | Swift test |
| E07-REQ-07 | Session that sent no text, or only spaces | History unchanged | Swift test |
| E07-REQ-09 | 101 entries added | 100 kept; the first one added is gone | Swift test |
| E07-REQ-10 | The test terminates and relaunches the app | Same entries, same order | Simulator check |
| E07-REQ-21 | Hold the Microphone button | History opens; button not "on" | Simulator check |
| E07-REQ-11 | Tap an entry | Stand-in Mac receives that text | Simulator check |
| E07-REQ-11 | In the iPhone Duo simulator connected over Wi-Fi to the real Mac app, the simulator test long-presses Microphone and taps an entry left by a stand-in session | The recording window on the Mac (probe.swift) receives that entry's text | Local check on this Mac (simulator test runner and AXe; Mac script) |
| E07-REQ-22 | Swipe one entry away | It is gone; the others stay | Simulator check |
| E07-REQ-23, -24 | Clear All, cancel; then Clear All, confirm | Entries kept; then the list is empty | Simulator check |

Verify: The simulator check runs two stand-in dictation sessions, long-presses the Microphone button (history opens, button not “on”), taps the older entry and the stand-in Mac receives its text, swipes one entry away, cancels then confirms Clear All, and after terminating and relaunching the app finds the list as left; the local check on this Mac (the iPhone Duo simulator connected over Wi-Fi to the real Mac app) repeats the resend, and the recording window on the Mac (probe.swift) receives the entry's text.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-dictation/epic-dictation.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#every-deck-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Dictation (kept local)

## Notes

- Decision (2026-12-05): The history has no mockup; it is a standard iOS list sheet in DESIGN.md's colours (confirmed). Assumption: it closes with Done or a swipe down, like the More panel.
- Decision (2026-12-05): Tapping an entry resends it and closes the history (confirmed; epic Notes).
- Assumption: An empty history says there are no dictations yet, and Clear All is unavailable while it is empty.
- Assumption: The hold that opens the history uses iOS's standard long-press time.
- Decision (2026-12-05): No step of this story needs a person (initiative Notes, Decision "No story needs a person"): the Verify line runs in the simulator check, and the resend also in the local check on this Mac against the real Mac app.
- Decision (2026-12-05): No check uses the real iPhone (initiative Notes, Decision "no check uses the real iPhone"): the resend check that ran on the real iPhone runs in the local check (the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe; a Mac script reads what the Mac received; runs on this Mac, not GitHub).
- Assumption: The history rules (trim, move repeats to the top, keep 100) live in SidecarKit, so `swift test` covers them.
