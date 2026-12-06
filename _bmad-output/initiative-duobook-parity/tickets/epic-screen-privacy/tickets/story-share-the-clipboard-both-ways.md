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
hitl: false
risk: medium
---

# Share the clipboard both ways

## Description

With Share clipboard on, text copied on the Mac arrives on the phone, and text copied on the phone goes to the Mac when the user returns to the phone app. It uses the clipboard message that epic-more-menu's story 1 adds, and follows story 1 (Cover) because both change the same message handling; no step needs a person: the local simulator check (the iPhone Duo simulator on this Mac connected to the real Mac app) sets and reads both clipboards with scripts and answers iOS's paste prompt itself.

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

How the local simulator check measures, used in the rows below. A script on this Mac boots the iPhone Duo simulator, runs new phone UI test steps in it with the simulator test runner (`xcodebuild test`), taps and types with AXe, and takes the phone's screenshots with `xcrun simctl io <UDID> screenshot`; the simulator's phone app connects over the network to the real Mac app on the same Mac. It runs on this Mac, not on GitHub, because it needs the real Mac app and its Screen Recording permission. No real iPhone and no USB cable are used. Scripts on the Mac measure:

- **Mac clipboard:** set with `pbcopy` (or a small Swift script for images and marked text) and read with `pbpaste`; whether the Mac app rewrote it is read from the clipboard's change count (`NSPasteboard` `changeCount`) before and after.
- **Phone clipboard, read:** `xcrun simctl pbpaste <UDID>` returns the simulator's clipboard from the Mac side, with no paste prompt.
- **Phone clipboard, written:** `xcrun simctl pbcopy <UDID>` puts text on the simulator's clipboard from outside Sidecar Mini, as a copy in another app would.
- **Simulator clipboard sync off:** the Simulator app normally copies the Mac's clipboard into the simulator on its own, which would fake this feature. The script turns that off (Simulator's "Automatically Sync Pasteboard" setting) before the run, and the first row below proves it is off.
- **iOS's paste prompt:** the phone test watches for the system alert and taps Allow or Don't Allow; "no prompt" means no such alert within 3 s. Before these steps the phone test opens the Settings app and confirms Sidecar Mini's "Paste from Other Apps" still reads Ask, since Allow would hide the prompt.
- **Switch and tip line:** read and changed through macOS's Accessibility interface on the Screen & Privacy page.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| Control | Mac app quit: script copies "sync check" with `pbcopy` | `simctl pbpaste` does not return "sync check", so anything that crosses later came through Sidecar Mini | Local simulator check |
| E10-REQ-25, 33 | Script saves the Mac app's settings (`defaults export`), clears them, opens the app; turns the switch off, quits, reopens; then restores the saved settings | Accessibility reads the switch on at first and off after reopening | Scripted check on the Mac |
| E10-REQ-26 | Connected: script copies "hello from Mac" with `pbcopy` | `simctl pbpaste` returns "hello from Mac" within 3 s | Local simulator check |
| E10-REQ-27 | Script puts "hello from phone" on the simulator's clipboard with `simctl pbcopy`; the phone test reopens Sidecar Mini and taps Allow on the paste prompt | `pbpaste` on the Mac returns "hello from phone" within 3 s | Local simulator check |
| E10-REQ-35 | Phone test leaves and reopens Sidecar Mini without changing the clipboard | No paste prompt within 3 s | Local simulator check |
| E10-REQ-26, 31 | Script copies on the Mac; the phone test then leaves and reopens Sidecar Mini | No paste prompt; the Mac clipboard's change count is the same before and after | Local simulator check |
| E10-REQ-27 | Script changes the simulator's clipboard with `simctl pbcopy`; the phone test reopens Sidecar Mini and taps Don't Allow | `pbpaste` on the Mac still returns the earlier text | Local simulator check |
| E10-REQ-28 | Script puts an image (PNG) on the Mac clipboard | `simctl pbpaste` still returns the earlier text | Local simulator check |
| E10-REQ-29 | Script puts text on the Mac clipboard together with the "concealed" mark password managers add (`org.nspasteboard.ConcealedType`) | `simctl pbpaste` still returns the earlier text | Local simulator check |
| E10-REQ-29, 30, 31 | Rule tests: secret mark, 1,000,001 bytes, text just received | Nothing sent | `swift test` |
| E10-REQ-32 | Script turns the switch off and copies on the Mac, then changes the simulator's clipboard with `simctl pbcopy`; the phone test reopens Sidecar Mini, then uses the "…" menu's Paste | Before the Paste, `simctl pbpaste` returns the simulator's own text, not the Mac's, and no paste prompt appears (the phone was told); after the menu's Paste, the recording window (`DeviceCheck/probe.swift`, the one the "…" menu's checks use) logs exactly the phone's text as keys typed at the cursor, and the Mac clipboard's change count is the same before and after the Paste | Local simulator check |
| E10-REQ-26 | Phone test sends Sidecar Mini to the background (Home); script copies on the Mac and reads `simctl pbpaste`; the phone test reopens Sidecar Mini and the script reads it again | The first read shows whether background writes work in the simulator (Mac text) or not (earlier text); the second returns the Mac text either way | Local simulator check |
| E10-REQ-36 | Rule test: automatic phone clipboard text arrives with the switch off | Mac clipboard unchanged | `swift test` |
| E10-REQ-37 | Script opens the Screen & Privacy page | Accessibility reads one line under Share clipboard containing "Paste from Other Apps" | Scripted check on the Mac |
| E10-REQ-34 | Stand-in Mac sends clipboard text | Phone clipboard holds the text | GitHub simulator check |

What these checks do not prove, said plainly: a real password manager (E10-REQ-29) is replaced by text carrying the same concealed mark such apps add; a copy made by a finger in another app (E10-REQ-27) by `simctl pbcopy` writing the same clipboard; the real iPhone Duo by the iPhone Duo simulator, so whether a real iPhone lets the app write its clipboard in the background (E10-REQ-26) stays UNVERIFIED.

Verify: With the Simulator's own clipboard sync off, the local simulator check copies a sentence on the Mac with `pbcopy` and `simctl pbpaste` returns it from the simulator; a sentence put on the simulator's clipboard with `simctl pbcopy` reaches the Mac (`pbpaste`) after the phone test reopens Sidecar Mini and allows the prompt.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#share-clipboard
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): When and how phone copies go, and the "Paste from Other Apps" setting that stops iOS's prompt, are in the epic's Notes.
- Decision (2026-12-05): A small new Mac-to-phone message carries the switch's state, with a new code (INV-1) and no protocol version raise; older phones are covered by E10-REQ-36.
- Assumption: The Mac can tell the phone's automatic sends from a "…" menu Paste on the shared clipboard message, so E10-REQ-36 never blocks the menu's Paste; if it cannot, stop and ask.
- Assumption: UNVERIFIED that the phone app can write its clipboard while in the background (E10-REQ-26); the local simulator check's background row measures it in the simulator only, and the build uses the approved fallback if it cannot; whether a real iPhone matches stays UNVERIFIED.
- Risk medium: a wrong build could leak copied text the user meant to keep on one device, but the switch and the secret filter limit it.
- Assumption: The local simulator check leaves Sidecar Mini's "Paste from Other Apps" setting at its default, Ask, and checks it in the simulator's Settings app first; the paste-prompt rows cannot tell anything apart under Allow.
- Decision (2026-12-05): No step of this story needs a person (hitl = false). The clipboards are set and read by scripts and the phone test answers iOS's paste prompt, with the stand-ins named under Verification, per the initiative's 2026-12-05 Decision that no story needs a person.
- Decision (2026-12-05): No check uses the real iPhone. Every check that ran on the real iPhone (DeviceCheck/run.py) runs on the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac and driven by the simulator test runner and AXe; the Mac-side scripts are unchanged. There is no cable, so no check needs it and this epic adds no "ignore the cable" setting. Applies the initiative's 2026-12-05 Decision that no check uses the real iPhone (initiative-duobook-parity.md, Notes), which replaces the cable Decision.
- Assumption: UNVERIFIED that the simulator's phone app can pair with and connect to the real Mac app (the initiative's first story that needs it proves it), and that the simulator, its test runner and AXe keep working and taking screenshots while the cover hides the simulator's window and while the Mac is locked or its display asleep. The first steps of the local simulator check measure this (the phone's screenshots keep changing); stop and ask if they do not.
- Assumption: UNVERIFIED that the Simulator app's "Automatically Sync Pasteboard" setting can be turned off by script; the Control row proves it is off before any other row counts.
- Decision (2026-12-05): The "…" menu's Paste types the phone's text into the Mac at the cursor and never puts it on the Mac's clipboard (epic-more-menu's final design). The E10-REQ-32 row now checks the typed keys in the recording window and that the Mac clipboard's change count does not move, instead of reading the Mac clipboard with `pbpaste`.
