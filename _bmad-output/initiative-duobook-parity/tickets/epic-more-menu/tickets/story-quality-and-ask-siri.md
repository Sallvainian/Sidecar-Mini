---
id: 3
type: story
title: "Quality and Ask Siri"
parent: epic-more-menu
covers: [E08-REQ-19, E08-REQ-20, E08-REQ-21, E08-REQ-22, E08-REQ-23]
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/ux-epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/panel-pages.png, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/status-bubbles.png, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Sources/SidecarKit/DisplaySizing.swift, SidecarKit/Tests/SidecarKitTests/WireTests.swift, Host/HostController.swift, Host/Pipeline.swift, Host/H264Encoder.swift, Host/CGVirtualDisplay.h, Phone/PhoneApp.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift, DeviceCheck/run.py, DeviceCheck/probe.swift]
after: [2]
refined: true
hitl: false
risk: medium
---

# Quality and Ask Siri

## Description

The Quality tile opens a page where the user picks Automatic, High, Balanced or Data saver, the Mac streams at that quality, and the phone keeps the choice through restarts; the Ask Siri tile makes the Mac start Siri and a status bubble confirms it. No step needs a person: SidecarKit tests, the GitHub simulator check and a local check on this Mac (the iPhone Duo simulator connected to the real Mac app) prove it.

## Requirements

- **E08-REQ-19 — Quality page:** WHEN the user taps Quality, the More panel shall show the Quality page with "‹ More", the title "Quality" and "Done".
- **E08-REQ-19 — Four rows:** The Quality page shall show Automatic, High, Balanced and Data saver, each with its description from EXPERIENCE.md, Quality page.
- **E08-REQ-19 — Tick:** The Quality page shall mark the current choice with a blue tick.
- **E08-REQ-19 — Pick:** WHEN the user taps a row, the phone app shall move the tick to that row.
- **E08-REQ-19 — Sent at once:** WHEN the user picks a quality while connected, the phone app shall send the choice to the Mac.
- **E08-REQ-19 — Page stays:** WHEN the user picks a quality, the More panel shall keep the Quality page open.
- **E08-REQ-19 — Mac streams:** WHEN the Mac app receives a quality choice, the Mac app shall encode the picture with that choice's settings.
- **E08-REQ-19 — Order of settings:** The Mac app's settings shall give High a higher bit rate than Balanced, and Balanced a higher bit rate than Data saver.
- **E08-REQ-19 — Back:** WHEN the user taps "‹ More", the More panel shall show the item grid.
- **E08-REQ-19 — Tile value:** The Quality tile shall show the current choice as its second line.
- **E08-REQ-20 — First choice:** WHEN the app runs for the first time, the phone app shall use Automatic.
- **E08-REQ-20 — Kept:** WHEN the phone app restarts, the phone app shall show the last choice ticked.
- **E08-REQ-20 — Every connection:** WHEN the phone connects to a Mac, the phone app shall send the saved choice.
- **E08-REQ-20 — Offline pick:** WHILE the phone is not connected, the Quality tile and page shall stay usable and save the choice.
- **E08-REQ-20 — Footnote:** The Quality page shall show "This iPhone keeps the choice and uses it on every connection." under the rows.
- **E08-REQ-21 — Ask Siri:** WHEN the user taps Ask Siri, the phone app shall close the panel and ask the Mac to start Siri.
- **E08-REQ-21 — Mac starts Siri:** WHEN the Mac app receives the Siri request, the Mac app shall start Siri.
- **E08-REQ-21 — Bubble:** WHEN the Siri request is sent, the phone app shall show "Asked the Mac to start Siri. Speak to the Mac." in the bubble.
- **E08-REQ-19 — Row selected:** The ticked Quality row shall report itself selected to VoiceOver.
- **E08-REQ-19 — Tile value read:** The Quality tile shall report the current choice to VoiceOver as its value.
- **E08-REQ-19 — Identifiers:** Each control of this story shall carry the test identifier EXPERIENCE.md, Checks for every control, lists.
- **E08-REQ-22 — USB and Wi-Fi:** The quality and Siri messages shall pass unchanged through the USB packet format and the Wi-Fi framing.
- **E08-REQ-23 — Simulator check:** The GitHub simulator check shall cover the Quality page, a saved choice after relaunch, and the Siri request with its bubble.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility): the quality choice and the Siri request take the next free message codes when this story is built; existing codes and layouts stay. `INV-2` (Version gate): no `Wire.protocolVersion` raise; an older Mac app ignores both, with no message on the phone (UX design, State Patterns). `INV-3` (Private API): starting Siri uses public macOS means if one works; any private selector is declared only once confirmed present at runtime, as `Host/CGVirtualDisplay.h` describes.
- Must not change: the picture's size, frame rate and frame dropping; story 1's panel, tiles and status bubble.
- Out of this story: the Apps, Dictate, Dictation History and Display tiles (story 4).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| INV-1, E08-REQ-22 | Encode and decode each quality choice and the Siri request | Each round-trips unchanged through the Wi-Fi framing and the USB packet format; earlier codes keep their numbers | SidecarKit test (`swift test`) |
| E08-REQ-19 | Settings for each choice at 60 fps | Automatic equals today's bit rate; High above it; Balanced below it; Data saver below Balanced; frame rate unchanged | SidecarKit test |
| E08-REQ-20 | Read a saved choice that is missing or unreadable | Automatic | SidecarKit test |
| E08-REQ-19 | Tap `more-quality`; tap `quality-datasaver`; tap `quality-back` | `quality-page` with four rows and the footnote; `quality-automatic` selected at first; after the tap `quality-datasaver` selected and the stand-in Mac records one Data saver choice; the page is still open; back shows the grid and `more-quality`'s value reads "Data saver" | GitHub simulator check (stand-in Mac) |
| E08-REQ-20 | The test closes and relaunches the phone app; it reconnects | `quality-datasaver` still selected; the stand-in records Data saver among the first messages after hello | GitHub simulator check |
| E08-REQ-20 (offline) | Stop the stand-in; pick High; restart the stand-in | `more-quality` enabled while offline; nothing sent offline; High sent after reconnect | GitHub simulator check |
| E08-REQ-21 | Tap `more-siri` | The stand-in records one Siri request; `more-panel` gone; `more-status` reads "Asked the Mac to start Siri. Speak to the Mac." | GitHub simulator check |
| E08-REQ-19 (real Mac) | Local check: the recording window (`DeviceCheck/probe.swift`) plays a moving test pattern on the display the Mac app made for the simulator; the test picks High, waits 10 s, picks Data saver, waits 10 s | The Mac app's log shows the High settings, then the Data saver settings, within 1 s of each tap; the picture bytes the Mac app logs as sent in the Data saver 10 s are fewer than in the High 10 s | Local check on this Mac: simulator test runner plus a Mac script built on `DeviceCheck/run.py` |
| E08-REQ-20 (real Mac) | The test relaunches the phone app; it reconnects | The Mac app's log shows Data saver settings from the first frame of the new session | Local check on this Mac |
| E08-REQ-21 (real Mac) | The script reads whether Siri is on in the Mac's settings; the test taps `more-siri` | Within 3 s a window owned by Siri is on screen (CGWindowListCopyWindowInfo); the script then closes it | Local check on this Mac (SKIP, never PASS, if Siri is off on this Mac) |

Verify: On this Mac, the local check hands the real Mac app's key to the phone app in the iPhone Duo simulator through `SIDECAR_TEST_MAC_KEY`, picks High and then Data saver over a moving test pattern, and finds Data saver's settings in the Mac app's log with fewer picture bytes sent; after a relaunch Data saver applies from the first frame; Ask Siri puts a Siri window on the Mac's screen within 3 s. The GitHub simulator check passes every row above against the stand-in Mac. Stand-ins, said plainly: how soft the picture looks is not tested; the encoder settings and the bytes sent stand in for it. The USB cable path is untested beyond the packet-format test.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#quality-page
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#status-bubble
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#checks-for-every-control
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/panel-pages.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/status-bubbles.png

## Notes

- Decision (2026-12-05): hitl = false; no check uses the real iPhone. Checks against the real Mac app run on this Mac with the phone app in the iPhone Duo simulator, connected over Wi-Fi and given the real Mac app's key through `SIDECAR_TEST_MAC_KEY`; how the check gets the key from the Mac app is the builder's call, for example a test-only export (initiative Notes, Decision of 2026-12-05 "no check uses the real iPhone").
- Decision (2026-12-05): The simulator check folds with AXe (`axe hinge set <angle> --udid <UDID>`) and makes exact-point taps with AXe (`axe tap -x <x> -y <y> --udid <UDID>`); laptop deck story 1.1 makes the switch away from `PhoneSimTests/SimulatorHinge.swift` (initiative Notes).
- Defaults taken by the product owner (low stakes): a quality choice changes only the encoder's bit rate, not the picture's size or frame rate; Automatic keeps today's bit rate and today's frame dropping, which already react to a slow connection; High is 1.5 times today's bit rate, Balanced 0.6 times and Data saver 0.3 times (the builder may tune the numbers if the order holds); the Mac app logs its encoder settings and picture bytes sent each second so the local check can read them.
- Decision (2026-12-05): Ask Siri starts Siri on the Mac (epic Notes). UNVERIFIED which macOS means starts Siri from an app without a person; the builder tries public means first (INV-3).
- Siri listens through the Mac's own microphone; no real-phone hardware is used.
- Files to touch (expected): `SidecarKit/Sources/SidecarKit/Wire.swift` and `SidecarKit/Sources/SidecarKit/DisplaySizing.swift` (settings per choice) with tests; `Host/HostController.swift`, `Host/Pipeline.swift` and `Host/H264Encoder.swift` (change the bit rate during a session); a new Mac file that starts Siri; `Phone/PhoneApp.swift` and a new Quality page file; `PhoneSimTests/StandInMac.swift` and `PhoneSimTests/SimulatorCheckUITests.swift`; `DeviceCheck/run.py` and `DeviceCheck/probe.swift` (moving test pattern). Run `xcodegen generate` after adding files.
- Risk medium: it changes the live encoder and may need private API to start Siri.
