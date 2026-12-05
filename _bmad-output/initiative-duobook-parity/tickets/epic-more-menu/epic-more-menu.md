---
type: epic
title: "The \"…\" menu holds DuoBook's items"
parent: "initiative-duobook-parity"
covers: ["CAP-8"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-laptop-deck", "epic-display-choice", "epic-app-launcher", "epic-dictation"]
refined: false
risk: medium
---

# The "…" menu holds DuoBook's items

## Description

The More button opens a menu with Apps, Dictate, Type, Copy, Paste, Dictation History, Send Photos & Videos or Files to the Mac's Downloads, Display, Quality, Ask Siri, and the layout picker from epic-laptop-deck.

## Outcome

The user reaches every DuoBook action from one menu.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- Every item in the menu does what DuoBook's does, confirmed by the user side by side.
- A photo or file sent from the phone appears in the Mac's Downloads folder.
- Copy brings the Mac's selected text to the phone; Paste types the phone's clipboard on the Mac.
- The layout picker still works from the menu.

## Boundaries

- Touch point: Apps, Dictate, Dictation History and Display open the sheets of epic-app-launcher, epic-dictation and epic-display-choice.
- Touch point: this epic owns the clipboard message that epic-screen-privacy's Share clipboard reuses.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-8) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
