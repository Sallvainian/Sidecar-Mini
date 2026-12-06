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

With Share clipboard on, text copied on the Mac arrives on the phone, and text copied on the phone goes to the Mac when the user returns to the phone app. It uses the clipboard message that epic-more-menu's story 1 adds, and follows story 1 (Cover) because both change the same message handling; its send-or-not decisions live in SidecarKit and are proven by `swift test`, the phone side by the GitHub simulator check against the stand-in Mac, and the Mac's real clipboard is left for the user to try.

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

Only logic tests run: no test touches the user's Mac or its clipboard. The send-or-not decisions move into SidecarKit as a rules type (for example `ClipboardRules`) used by both apps: the switch, whether the item holds plain text, the password-manager "concealed" mark, the 1,000,000-byte limit, text just received from the other device, the phone clipboard's change counter, an automatic send versus the "…" menu's Paste, and keeping Mac text for when the app opens if a background write fails. The switch's first-launch value and storage use story 1's SidecarKit settings type. Before the phone rows, the GitHub job turns off the Simulator's own clipboard sync and the phone test confirms Sidecar Mini's "Paste from Other Apps" reads Ask in the simulator's Settings app.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-25, 33 | Settings type on an empty throwaway store; set Share clipboard off; open a new settings object on the same store | On at first and off after | `swift test` |
| E10-REQ-26, 28, 29, 30, 32 | Rules, Mac side: plain text; no plain text; text with the concealed mark; 1,000,001 bytes and 1,000,000 bytes; switch off | Send; nothing; nothing; nothing and send; nothing | `swift test` |
| E10-REQ-31 | Rules, both sides: copied text equal to text just received from the other device | Nothing sent | `swift test` |
| E10-REQ-27, 35 | Rules, phone side: change counter moved; unchanged; switch off as told by the Mac | Read and send; do not read; do not read | `swift test` |
| E10-REQ-36 | Rules, Mac side: automatic phone text with the switch off; the "…" menu's Paste with the switch off | Ignore; type it at the cursor | `swift test` |
| E10-REQ-26 | Rules, phone side: Mac text arrives in the background and the write fails | Kept and written when the app opens | `swift test` |
| E10-REQ-32 | Wire test: the new switch-state message | Encodes and decodes to the same value; its code is new, no existing code reused | `swift test` |
| E10-REQ-26, 34 | Stand-in Mac sends clipboard text | The simulator's clipboard holds the text | GitHub simulator check |
| E10-REQ-27 | Phone test puts text on the simulator's clipboard, reopens Sidecar Mini, taps Allow on the paste prompt | The stand-in Mac receives the text | GitHub simulator check |
| E10-REQ-27 | As above, tapping Don't Allow | The stand-in Mac receives nothing | GitHub simulator check |
| E10-REQ-35 | Phone test leaves and reopens Sidecar Mini without changing the clipboard | No paste prompt within 3 s; the stand-in Mac receives nothing | GitHub simulator check |
| E10-REQ-31 | Stand-in Mac sends text; the phone test leaves and reopens Sidecar Mini | No paste prompt; nothing sent back | GitHub simulator check |
| E10-REQ-32 | Stand-in Mac sends "switch off"; the phone test changes the clipboard and reopens Sidecar Mini; then uses the "…" menu's Paste | No paste prompt and no automatic send; after the Paste, the stand-in Mac receives the text as text to type | GitHub simulator check |
| E10-REQ-26 | Phone test sends Sidecar Mini to the background; the stand-in Mac sends text; the phone test reopens Sidecar Mini | The simulator's clipboard holds the text | GitHub simulator check |
| — | Compile check, Mac: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` | Builds with the new wiring | Compile check |
| — | Compile check, phone: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` | Builds | Compile check |

**Untested: the user tries this himself**

- The Mac noticing a copy on its clipboard and sending it, and writing phone text onto its clipboard (E10-REQ-26, 27).
- A real password manager's copy staying on the Mac, and an image copy on the Mac sending nothing (E10-REQ-28, 29).
- The "…" menu's Paste typing at the Mac's cursor without touching its clipboard with the switch off (E10-REQ-32).
- The switch and its tip line on the Screen & Privacy page, and the setting surviving a real restart (E10-REQ-25, 33, 37).
- Whether a real iPhone lets the app write its clipboard in the background, and iOS's paste prompt on a real iPhone (E10-REQ-26, 27).

Verify: `cd SidecarKit && swift test` passes with the clipboard rule, settings and switch-state message tests; the GitHub simulator check shows stand-in Mac text landing on the simulator's clipboard, phone text reaching the stand-in Mac only after Allow and only when changed, no echo, and nothing automatic with the switch off while the menu's Paste still sends; both compile checks pass. The Mac's real clipboard is untested and left for the user to try.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#share-clipboard
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): When and how phone copies go, and the "Paste from Other Apps" setting that stops iOS's prompt, are in the epic's Notes.
- Decision (2026-12-05): A small new Mac-to-phone message carries the switch's state, with a new code (INV-1) and no protocol version raise; older phones are covered by E10-REQ-36.
- Assumption: The Mac can tell the phone's automatic sends from a "…" menu Paste on the shared clipboard message, so E10-REQ-36 never blocks the menu's Paste; if it cannot, stop and ask.
- Decision (2026-12-05): The "…" menu's Paste types the phone's text into the Mac at the cursor and never puts it on the Mac's clipboard (epic-more-menu's final design).
- Assumption: UNVERIFIED that the phone app can write its clipboard while in the background (E10-REQ-26); the GitHub simulator check shows only what the simulator does, the build keeps the approved fallback, and the user tries it on his iPhone.
- Risk medium: a wrong build could leak copied text the user meant to keep on one device, but the switch and the secret filter limit it.
- Decision (2026-12-05): The send-or-not decisions and the switch's storage move into SidecarKit so `swift test` can prove them; `Host/` and `Phone/` keep only the clipboard calls.
- Decision (2026-12-05): No test uses the user's Mac. Every local, simulator-on-this-Mac and scripted Mac check is deleted; the only checks are SidecarKit `swift test`, the compile checks and the GitHub simulator check (PhoneSimTests against the stand-in Mac, run by GitHub). Decision logic moves into SidecarKit so `swift test` can prove it, and what only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false. Applies the initiative's 2026-12-05 Decision that no test uses the user's Mac (initiative-duobook-parity.md, Notes), which replaces the real-iPhone, cable and local simulator check Decisions.

