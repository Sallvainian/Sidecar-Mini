---
type: epic
title: "Speech from the phone is typed on the Mac"
parent: "initiative-duobook-parity"
covers: ["CAP-7"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-laptop-deck"]
refined: false
risk: medium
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

## Done when

- A spoken sentence appears in the focused Mac text field.
- Punctuation, capitals and non-English letters arrive as spoken.
- The history lists recent dictations and can resend one.
- Denied microphone or speech permission shows how to allow it.

## Boundaries

- Touch point: the Microphone button comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Touch point: the Dictate and Dictation History items in the "…" menu; owner: epic-more-menu.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-7) and Notes
