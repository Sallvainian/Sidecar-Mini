---
id: 1
type: story
title: "Copy, Paste and Type between phone and Mac"
parent: epic-more-menu
covers: [E08-REQ-01, E08-REQ-02, E08-REQ-07, E08-REQ-08, E08-REQ-09, E08-REQ-10, E08-REQ-11, E08-REQ-12, E08-REQ-13, E08-REQ-22, E08-REQ-23, E08-REQ-24, E08-REQ-26]
invariants: [INV-1, INV-2]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/ux-epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/more-panel.png, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/folded-flat.png, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/type-box.png, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/status-bubbles.png, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Tests/SidecarKitTests/WireTests.swift, Host/HostController.swift, Host/InputInjector.swift, Phone/PhoneApp.swift, Phone/InputDeck.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift, DeviceCheck/run.py, DeviceCheck/probe.swift]
after: ['1.1']
refined: true
hitl: false
risk: medium
---

# Copy, Paste and Type between phone and Mac

## Description

The More panel gets its ten item tiles, with items not yet built shown "off", opens from the floating … button when the phone is folded or flat, and its Copy, Paste and Type move text between the phone and the Mac with a status bubble saying what happened. No step needs a person: SidecarKit tests, the GitHub simulator check and a local check on this Mac (the iPhone Duo simulator connected to the real Mac app) prove it.

## Requirements

- **E08-REQ-01 — Ten tiles:** The More panel shall show ten tiles above "Layout" in the order of EXPERIENCE.md, Item order: Apps to Paste, then Dictation History to Ask Siri.
- **E08-REQ-01 — Panel layout:** The More panel shall give its header, tile grid and sections the order and sizes in EXPERIENCE.md, Layout of the panel.
- **E08-REQ-01 — Title:** The More panel shall show the title "More" with "Layout" as a section title.
- **E08-REQ-01 — Opens at the top:** WHEN the More panel opens, the phone app shall show the panel scrolled to its top.
- **E08-REQ-01 — Swipe closes at the top only:** WHILE the panel content is scrolled below its top, a swipe down starting below the header shall scroll the panel.
- **E08-REQ-01 — Tap on lift:** WHEN a finger lifts on a tile it touched down on, the phone app shall act on that tile.
- **E08-REQ-01 — Slide off:** IF the finger slides off a tile before lifting, THEN the phone app shall do nothing for that tile.
- **E08-REQ-02 — Deck items kept:** The More panel shall keep the layout pictures, the three-finger swipe switch and "Connection and screen" as its last row.
- **E08-REQ-07 — Unbuilt tiles:** WHILE an item is not built, the phone app shall show its tile "off" and send nothing when it is tapped.
- **E08-REQ-07 — Places kept:** The More panel shall keep each unbuilt tile in its place in the grid.
- **E08-REQ-07 — Not connected:** WHILE the phone is not connected, the More panel shall show "Not connected to the Mac" under the title.
- **E08-REQ-07 — Off while not connected:** WHILE the phone is not connected, the phone app shall show every tile "off" except Dictation History and Quality.
- **E08-REQ-07 — Off as not enabled:** An "off" tile shall report itself to VoiceOver as not enabled.
- **E08-REQ-26 — Folded or flat:** WHEN the user taps the floating … button while the deck is hidden, the phone app shall open the More panel.
- **E08-REQ-26 — Folded contents:** WHILE the deck is hidden, the More panel shall show the ten tiles and "Connection and screen" last, without the layout pictures or swipe switch.
- **E08-REQ-26 — Cover screen grid:** WHILE the More panel shows on the cover screen, the panel shall show 4 tiles per row in 3 rows.
- **E08-REQ-26 — Floating button label:** The floating … button shall carry the VoiceOver label "More".
- **E08-REQ-26 — Three-finger tap kept:** WHEN the user taps the picture with three fingers, the phone app shall open today's controls panel.
- **E08-REQ-26 — Fold closes the panel:** WHEN the phone folds while the deck's More panel is open, the phone app shall close the panel.
- **E08-REQ-08 — Type opens:** WHEN the user taps Type, the phone app shall close the panel and open the Type box with the iPhone keyboard up.
- **E08-REQ-24 — Nothing while typing:** WHILE the Type box is open, the phone app shall send the Mac no text.
- **E08-REQ-24 — Done sends:** WHEN the user taps Done in the Type box, the phone app shall send the field's whole text to the Mac in one message.
- **E08-REQ-24 — Draft cleared:** WHEN the Type box text has been sent, the phone app shall clear the draft.
- **E08-REQ-24 — Done off:** WHILE the field is empty, the phone is not connected, or the text is over 1 MB, the Type box shall show Done "off".
- **E08-REQ-24 — Reason line:** WHILE the field holds text and Done is "off", the Type box shall show the reason line from EXPERIENCE.md, Type box.
- **E08-REQ-24 — Cancel:** WHEN the user taps Cancel or swipes the Type box down, the phone app shall close the box and send nothing.
- **E08-REQ-24 — Draft kept:** WHEN the user opens Type after a Cancel, the Type box shall show the cancelled draft.
- **E08-REQ-24 — Connection drops:** IF the connection ends while the Type box is open, THEN the phone app shall keep the box and its text open.
- **E08-REQ-24 — Line breaks:** WHEN the Mac app types received text, the Mac app shall press Return for each line break.
- **E08-REQ-09 — Copy asks:** WHEN the user taps Copy, the phone app shall close the panel, show "Copying…" and ask the Mac for its selected text.
- **E08-REQ-09 — Mac copies:** WHEN the phone asks for the selected text, the Mac app shall press ⌘C and wait up to 1.5 s for its clipboard to change.
- **E08-REQ-09 — Text arrives:** WHEN the Mac's reply holds text, the phone app shall put that text on the phone's clipboard.
- **E08-REQ-09 — Copied bubble:** WHEN the phone has put copied text on its clipboard, the phone app shall show "Copied" with the text's first line.
- **E08-REQ-10 — No change:** IF the Mac's clipboard does not change within 1.5 s, THEN the Mac app shall reply with no text and the reason "nothing selected".
- **E08-REQ-10 — Too large:** IF the Mac's copied text is over 1 MB, THEN the Mac app shall reply with no text and the reason "too large".
- **E08-REQ-10 — No reply:** IF no reply arrives within 3 s of the Copy tap, THEN the phone app shall show "Nothing copied: the Mac didn't answer".
- **E08-REQ-10 — Clipboard kept:** IF the Copy reply holds no text, THEN the phone app shall leave the phone's clipboard unchanged.
- **E08-REQ-10 — Reason shown:** IF the Copy reply holds no text, THEN the phone app shall show the bubble EXPERIENCE.md, Copy, gives for its reason.
- **E08-REQ-11 — Secrets stay on the Mac:** IF the Mac's copied text carries the password-manager marker, THEN the Mac app shall reply with no text and the reason "secret".
- **E08-REQ-12 — Paste sends:** WHEN the user taps Paste with text on the phone's clipboard, the phone app shall send that text to the Mac in one message.
- **E08-REQ-12 — Mac types:** WHEN the Mac app receives the pasted text, the Mac app shall type it where its cursor is.
- **E08-REQ-12 — Pasted bubble:** WHEN the phone app has sent pasted text, the phone app shall show "Pasted on the Mac".
- **E08-REQ-13 — Nothing to paste:** IF the phone's clipboard holds no text, THEN the phone app shall send nothing and show "Nothing to paste: the iPhone's clipboard is empty".
- **E08-REQ-13 — No prompt when empty:** IF the phone's clipboard holds no text, THEN the phone app shall not read the clipboard.
- **E08-REQ-13 — Paste refused:** IF the user refuses iOS's paste prompt, THEN the phone app shall send nothing and show "Nothing pasted: paste wasn't allowed".
- **E08-REQ-13 — Paste too large:** IF the clipboard text is over 1 MB, THEN the phone app shall send nothing and show "Nothing pasted: more than 1 MB of text".
- **E08-REQ-09 — Status bubble:** The phone app shall show each Copy and Paste message in the status bubble EXPERIENCE.md, Status bubble, describes, for 2.5 s.
- **E08-REQ-09 — Bubble tap:** WHEN the user taps the status bubble, the phone app shall hide it.
- **E08-REQ-01 — Identifiers:** Each control of this story shall carry the test identifier and VoiceOver label EXPERIENCE.md lists in Accessibility Floor and Checks for every control.
- **E08-REQ-22 — USB and Wi-Fi:** Each new message shall pass unchanged through the USB packet format and the Wi-Fi framing.
- **E08-REQ-23 — Simulator check:** The GitHub simulator check shall cover the grid, "off" tiles, the folded panel, Copy, Paste, Type and every bubble message of this story.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility): the Copy request, the Copy reply and the phone-to-Mac text message take the next free message codes when this story is built; codes 1 to 10 keep their numbers and layouts. If epic-dictation's first story already added the text message, this story reuses it. `INV-2` (Version gate): no `Wire.protocolVersion` raise; an older Mac app ignores the new codes, so Copy shows "the Mac didn't answer" and Paste and Type do nothing there.
- The Copy reply carries its reason field from the start, because epic-screen-privacy reuses the clipboard message as it is.
- Menu Paste uses the text message, not the clipboard message, so the Mac can tell it apart from Share clipboard sends (epic-screen-privacy).
- Must not change: the deck's More panel size, the layout picker, the swipe switch, "Connection and screen" opening today's controls, and the Extra keys' Copy and Paste (⌘C and ⌘V).
- Out of this story: wiring Apps, Dictate, Dictation History and Display (story 4), Send (story 2), Quality and Ask Siri (story 3). Their tiles show "off" until those stories land.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| INV-1, E08-REQ-22 | Encode and decode the Copy request, a Copy reply with text, a Copy reply with each reason, and a text message with two lines and an emoji | Each round-trips unchanged through the Wi-Fi framing and the USB packet format; codes 1 to 10 keep their numbers; an unknown code still decodes to nothing | SidecarKit test (`swift test`) |
| E08-REQ-10, -11 | The Mac's send rule given: no change in 1.5 s; text with the `org.nspasteboard.ConcealedType` marker; 1,048,577 bytes; exactly 1,048,576 bytes | Replies "nothing selected", "secret", "too large", then the text | SidecarKit test |
| E08-REQ-24 (line breaks) | Text "one\ntwo", "one\r\ntwo" | Each gives the keys o, n, e, Return, t, w, o | SidecarKit test |
| E08-REQ-13, -24 (rules) | Phone rules given: empty clipboard, picture only, text, text over 1 MB, refused prompt; Type box empty, offline, over 1 MB | Paste: send only for text up to 1 MB, with the matching bubble otherwise; Done "off" in each Type case | SidecarKit test |
| E08-REQ-01, -02 | Laptop layout "On"; tap `deck-more` | `more-panel` with the header "More"; `more-apps` … `more-siri` in two rows in the requirement's order (read from element frames); all ten hittable without scrolling; scrolling down reaches `layout-a`, `swipe-setting`, then `more-connection` last | GitHub simulator check (stand-in Mac) |
| E08-REQ-01 (sizes) | Same | Header, tile and section frames equal EXPERIENCE.md, Layout of the panel, within 1 pt | GitHub simulator check |
| E08-REQ-07 | Tap `more-apps`, `more-dictate`, `more-history`, `more-display`, `more-send`, `more-quality`, `more-siri` | Each reports not enabled; the stand-in Mac records no message; no sheet or page appears | GitHub simulator check |
| E08-REQ-07 (offline) | Stop the stand-in Mac with the panel open | `more-offline` appears; every tile reports not enabled | GitHub simulator check |
| E08-REQ-26 | AXe lays the simulator flat (`axe hinge set 180 --udid <UDID>`) with Laptop layout "Auto"; tap `picture-more`; then fold to the cover screen and tap it again | `picture-more` labelled "More"; `more-panel` with ten tiles and `more-connection`, no `layout-a` or `swipe-setting`; on the cover screen tile frames form 4 per row in 3 rows; `more-connection` opens today's controls | GitHub simulator check, folded with AXe |
| E08-REQ-26 (fold closes, three fingers) | Deck panel open, AXe folds the simulator; then a three-finger tap on the picture | Panel gone after the fold; the three-finger tap shows today's controls | GitHub simulator check |
| E08-REQ-09 | Stand-in replies "Bring the quarterly numbers" | `more-status` reads "Copying…", then "Copied “Bring the quarterly numbers”"; the simulator's clipboard holds that text | GitHub simulator check |
| E08-REQ-10, -11 | Clipboard first holds "marker"; stand-in replies no text with "nothing selected", "secret", "too large"; then stays silent | The three bubbles of EXPERIENCE.md, Copy, in turn; silent: "Copying…" still at 2.5 s, "Nothing copied: the Mac didn't answer" by 4 s; the clipboard still holds "marker" after each | GitHub simulator check |
| E08-REQ-12 | Clipboard holds "line one\nline two 🙂"; tap `more-paste` (the test answers iOS's "Allow Paste" if it appears) | The stand-in records one text message equal to the clipboard text; `more-status` reads "Pasted on the Mac" | GitHub simulator check |
| E08-REQ-13 | Empty clipboard; then a test taps "Don't Allow" on iOS's prompt | Empty: no message, no iOS prompt, "Nothing to paste: the iPhone's clipboard is empty". Refused: no message, "Nothing pasted: paste wasn't allowed" | GitHub simulator check (refused row runs only if the simulator shows the prompt; see Notes) |
| E08-REQ-08, -24 | Tap `more-type`; type "Hello Mac", Return, "second line 🙂"; wait 3 s; tap `type-done` | `type-box` and the keyboard show; the stand-in records nothing before Done, then one text message with the field's text; `type-box` gone | GitHub simulator check |
| E08-REQ-24 (Done off, Cancel, drop) | Empty field; stop the stand-in with text in the field; restart it; tap `type-cancel`, reopen | `type-done` not enabled when empty and offline, with the offline reason line; enabled again after reconnect; Cancel sends nothing and the reopened box holds the draft | GitHub simulator check |
| E08-REQ-09 (bubble) | Two Copy taps 1 s apart; a tap on the bubble | The second message replaces the first; the bubble hides after 2.5 s (present at 2 s, gone by 3.5 s) or at once on tap | GitHub simulator check |
| E08-REQ-09, -22 (real Mac) | Local check: the script turns off the Simulator's clipboard sync and confirms a marker copied on the Mac with `pbcopy` does not reach `xcrun simctl pbpaste`; opens a TextEdit document on the phone's display with "Bring the quarterly numbers" selected; the recording window (`DeviceCheck/probe.swift`) lets the Mac app's ⌘C through; the test taps `more-copy` | `xcrun simctl pbpaste` returns "Bring the quarterly numbers" | Local check on this Mac: simulator test runner plus a Mac script built on `DeviceCheck/run.py` |
| E08-REQ-10 (real Mac) | TextEdit with nothing selected; tap `more-copy` | "Nothing copied: select text on the Mac first"; `simctl pbpaste` still returns the earlier text | Local check on this Mac |
| E08-REQ-11 (real Mac) | The recording window shows a field whose ⌘C writes "s3cret" with the `org.nspasteboard.ConcealedType` marker; tap `more-copy` | "Nothing copied: passwords stay on the Mac"; `simctl pbpaste` never returns "s3cret"; the Mac app's log shows no text sent | Local check on this Mac |
| E08-REQ-12 (real Mac) | `xcrun simctl pbcopy` puts "line one\nline two 🙂" on the simulator's clipboard; tap `more-paste` | The recording window logs exactly those characters with one Return (key code 36) between the lines | Local check on this Mac |
| E08-REQ-24 (real Mac) | The test types "Hello Mac", Return, "second line" in `type-field`, waits 3 s, taps `type-done` | The recording window logs no key from the Mac app before Done, then exactly the field's text with one Return | Local check on this Mac |

Verify: On this Mac, the local check hands the real Mac app's key to the phone app in the iPhone Duo simulator through `SIDECAR_TEST_MAC_KEY`, and with the Simulator's own clipboard sync off: Copy brings a selected TextEdit sentence to the simulator's clipboard (`simctl pbpaste`), a marked password never arrives, Paste and Type make the Mac's recording window log exactly the sent characters with a Return per line break. The GitHub simulator check passes every row above against the stand-in Mac. Stand-ins, said plainly: autocorrect belongs to iOS and is not tested, only that the text the field holds at Done is what the Mac receives; the full USB cable path is untested, and the packet-format test stands in for it.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#more-panel
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#tile-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#unbuilt-items
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#folded-and-flat
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#type-box
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#copy-and-paste
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#status-bubble
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#checks-for-every-control
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/ux-epic-more-menu.md#system-impact-and-deferred
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/more-panel.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/folded-flat.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/type-box.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/status-bubbles.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker

## Notes

- Decision (2026-12-05): hitl = false; no check uses the real iPhone. Checks against the real Mac app run on this Mac with the phone app in the iPhone Duo simulator, connected over Wi-Fi and given the real Mac app's key through `SIDECAR_TEST_MAC_KEY`; how the check gets the key from the Mac app is the builder's call, for example a test-only export (initiative Notes, Decision of 2026-12-05 "no check uses the real iPhone").
- Decision (2026-12-05): The simulator check folds with AXe (`axe hinge set <angle> --udid <UDID>`) and makes exact-point taps with AXe (`axe tap -x <x> -y <y> --udid <UDID>`); laptop deck story 1.1 makes the switch away from `PhoneSimTests/SimulatorHinge.swift` (initiative Notes).
- Decision (2026-12-05): Folded or flat, the floating … opens this More panel with "Connection and screen" last; the three-finger tap still opens today's controls (UX design, coordinator). This story builds it, because it builds the grid.
- Defaults taken by the product owner (low stakes): 1 MB means 1,048,576 bytes of UTF-8 text, for Copy, Paste and Type alike; "\r\n" counts as one line break; until stories 2 to 4 land, the Send, Quality, Ask Siri, Apps, Dictate, Dictation History and Display tiles are "off", each with a fixed "built" value in the app that its story turns on (EXPERIENCE.md assumption); timing windows are 2.5 s / 4 s for the 3 s Copy wait and 2 s / 3.5 s for the 2.5 s bubble; the real-Mac password case uses a field in the recording window rather than a real password manager.
- Tests that change: today's simulator steps that tap "Show controls" for Disconnect and Laptop layout tap `picture-more`, then `more-connection` (UX design, System impact).
- Assumption: UNVERIFIED that the iPhone Duo simulator shows iOS's "Allow Paste" prompt for text set by `xcrun simctl pbcopy`. If it never shows, the refused row is not run and the refused case rests on the SidecarKit rule test; the check says so rather than passing it.
- Assumption: UNVERIFIED that the simulator app connects to the real Mac app on the same Mac and that the Mac app makes a display for it. If no earlier story has proven it, this story proves it first; the real-Mac rows count only after that.
- Assumption: UNVERIFIED how the Simulator's clipboard sync is switched off by script; the check confirms it with the marker before any Copy row and fails rather than passes if the marker gets through.
- Not checked: the light vibration on touch (the simulator has no haptics) and VoiceOver announcing the bubble.
- Files to touch (expected): `SidecarKit/Sources/SidecarKit/Wire.swift`, a new clipboard and text rules file in SidecarKit with tests beside `WireTests.swift`; `Host/HostController.swift` and `Host/InputInjector.swift` for ⌘C, the reply and typing text; `Phone/PhoneApp.swift` (floating … opens the panel), `Phone/InputDeck.swift` (the More panel's grid) and new files for the Type box and status bubble; `PhoneSimTests/StandInMac.swift` and `PhoneSimTests/SimulatorCheckUITests.swift`; `DeviceCheck/run.py` and `DeviceCheck/probe.swift` for the local check. Run `xcodegen generate` after adding files.
- No real-phone-only hardware is used: no microphone, speaker or hinge sensor; AXe moving the simulator's hinge stands in for folding.
- Risk medium: it changes how today's controls are reached when folded or flat, and Copy reads the Mac's clipboard.
