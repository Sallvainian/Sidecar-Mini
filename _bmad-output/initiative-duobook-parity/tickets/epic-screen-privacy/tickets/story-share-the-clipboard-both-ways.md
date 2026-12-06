---
id: 3
type: story
title: "Share the clipboard both ways"
parent: epic-screen-privacy
covers: [E10-REQ-25, E10-REQ-26, E10-REQ-27, E10-REQ-28, E10-REQ-29, E10-REQ-30, E10-REQ-31, E10-REQ-32, E10-REQ-33, E10-REQ-34, E10-REQ-35, E10-REQ-36, E10-REQ-37]
invariants: [INV-1, INV-2]
context: [Host/HostController.swift, Phone/PhoneApp.swift, SidecarKit/Sources/SidecarKit/Wire.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift, _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md]
after: [1, '8.1', epic-mac-window]
refined: true
hitl: true
risk: medium
---

# Share the clipboard both ways

## Description

With Share clipboard on, text copied on the Mac arrives on the phone, and text copied on the phone goes to the Mac when the user returns to the phone app. It uses the clipboard message that epic-more-menu's story 1 adds, and follows story 1 (Cover) because both change the same message handling; a person checks it on the real Mac and iPhone Duo and answers iOS's paste prompt.

## Requirements

- **E10-REQ-25 — Clipboard switch:** The Screen & Privacy page shall show a "Share clipboard" switch, on at first launch.
- **E10-REQ-26 — Mac to phone:** WHEN text is copied on the Mac while sharing is on and connected, the phone app shall put it on the phone's clipboard.
- **E10-REQ-27 — Phone to Mac:** WHEN the user reopens the connected phone app after the phone's clipboard changed, the phone app shall send that text to the Mac.
- **E10-REQ-27 — Mac receives:** WHEN text arrives from the phone, the Mac app shall put that text on the Mac's clipboard.
- **E10-REQ-35 — Unchanged phone clipboard:** IF the phone's clipboard change counter is unchanged since the last check, THEN the phone app shall not read the clipboard.
- **E10-REQ-27 — Prompt refused:** IF the user refuses iOS's paste prompt, THEN the phone app shall send nothing.
- **E10-REQ-26 — Background fallback:** IF iOS blocks setting the clipboard in the background, THEN the phone app shall set it to the latest Mac text when opened.
- **E10-REQ-28 — Text only:** IF the copied item holds no plain text, THEN the sending app shall send nothing.
- **E10-REQ-29 — Secrets stay:** IF text copied on the Mac is marked as a password manager's secret, THEN the Mac app shall not send it.
- **E10-REQ-30 — Size limit:** IF copied text exceeds 1,000,000 bytes, THEN the sending app shall not send it.
- **E10-REQ-31 — No echo on the Mac:** WHEN the Mac app has written text from the phone, the Mac app shall not send that text back.
- **E10-REQ-31 — No echo on the phone:** WHEN the phone app has written text from the Mac, the phone app shall not send that text back.
- **E10-REQ-32 — Switch off:** WHILE the Share clipboard switch is off, neither app shall send clipboard text on its own.
- **E10-REQ-32 — Phone told:** WHEN the Share clipboard switch changes, the Mac app shall tell the connected phone the switch's new state.
- **E10-REQ-36 — Ignore when off:** IF the phone sends clipboard text on its own while the switch is off, THEN the Mac app shall ignore it.
- **E10-REQ-32 — Menu still works:** WHILE the Share clipboard switch is off, the "…" menu's Copy and Paste shall still move text.
- **E10-REQ-37 — Paste prompt tip:** The Screen & Privacy page shall show one line under the Share clipboard switch explaining the iPhone's "Paste from Other Apps: Allow" setting.
- **E10-REQ-33 — Clipboard setting kept:** The Mac app shall keep the Share clipboard setting through a restart.
- **E10-REQ-34 — Simulator check:** The GitHub simulator check shall confirm that text sent by the stand-in Mac lands on the phone's clipboard.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate)
- Must not change: the clipboard message epic-more-menu's story 1 defines; reuse it as it is for the text.
- Must not change: the "…" menu's Copy and Paste.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-25, 33 | First launch; turn off, quit, reopen | On at first; off after reopening | Real Mac |
| E10-REQ-26 | Copy "hello from Mac" on the Mac | Pasting in Notes on the phone gives that text | Real Mac and phone |
| E10-REQ-27 | Copy "hello from phone" in Notes, return to Sidecar Mini, allow the prompt | Pasting on the Mac gives that text | Real Mac and phone |
| E10-REQ-35 | Return to Sidecar Mini without copying anything new | No paste prompt appears | Real phone |
| E10-REQ-26, 31 | Copy on the Mac, then return to Sidecar Mini on the phone | No paste prompt; the Mac's clipboard is not rewritten | Real Mac and phone |
| E10-REQ-27 | Copy on the phone, return, tap Don't Allow | Mac clipboard unchanged | Real Mac and phone |
| E10-REQ-28 | Copy an image on the Mac | Phone clipboard unchanged | Real Mac and phone |
| E10-REQ-29 | Copy a password from a password manager on the Mac | Phone clipboard unchanged | Real Mac and phone |
| E10-REQ-29, 30, 31 | Rule tests: secret mark, 1,000,001 bytes, text just received | Nothing sent | `swift test` |
| E10-REQ-32 | Switch off, copy on the Mac; then use the "…" menu's Paste | Nothing crosses on its own; Paste still sends | Real Mac and phone |
| E10-REQ-26 | If iOS blocks background clipboard writes: copy on the Mac while the phone app is in the background, then open it | Pasting in Notes gives the Mac text | Real Mac and phone |
| E10-REQ-36 | Rule test: automatic phone clipboard text arrives with the switch off | Mac clipboard unchanged | `swift test` |
| E10-REQ-37 | Open the Screen & Privacy page | One line under Share clipboard explains "Paste from Other Apps: Allow" | Real Mac |
| E10-REQ-34 | Stand-in Mac sends clipboard text | Phone clipboard holds the text | GitHub simulator check |

Verify: Copy a sentence on the Mac and paste it in Notes on the phone; copy one in Notes, return to Sidecar Mini, allow the prompt, and paste it on the Mac.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#share-clipboard
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): When and how phone copies go, and the "Paste from Other Apps" setting that stops iOS's prompt, are in the epic's Notes.
- Decision (2026-12-05): A small new Mac-to-phone message carries the switch's state, with a new code (INV-1) and no protocol version raise; older phones are covered by E10-REQ-36.
- Assumption: The Mac can tell the phone's automatic sends from a "…" menu Paste on the shared clipboard message, so E10-REQ-36 never blocks the menu's Paste; if it cannot, stop and ask.
- Assumption: UNVERIFIED that the phone app can write its clipboard while in the background (E10-REQ-26); check on the real phone first, and use the approved fallback if it cannot.
- Risk medium: a wrong build could leak copied text the user meant to keep on one device, but the switch and the secret filter limit it.
