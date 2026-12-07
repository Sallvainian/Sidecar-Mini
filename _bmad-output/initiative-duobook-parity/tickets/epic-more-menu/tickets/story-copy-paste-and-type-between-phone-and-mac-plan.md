---
title: 'Copy, Paste and Type between phone and Mac'
type: feature # feature | bugfix | refactor | chore
ticket: '1' # the entry id from the ticket tree, or the story file's stem when the entry has no id; empty outside it
created: '2026-12-07'
status: done
baseline_revision: 'a743e72ea922af702a5d3d0eb06050798908eee4' # the commit the work starts from, set before any code change
route: 'full' # oneshot | full — set by step-02
route_source: 'auto' # pinned | auto — set with route by step-02
risk: 'medium' # low | medium | high — set by step-02; a CI process can read it to decide how much review the change gets
review: 'quick' # none | quick | thorough — set by step-04
review_source: 'pinned' # pinned | auto — set with review by step-04
lenses_ran: [quick] # ids of the lenses launched, set by step-04
review_loop_iteration: 0 # incremented by step-04 before each review loopback
followup_review_recommended: false # set by step-04 at Finalize — true if the LLM decided another review pass is worthwhile
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/ux-epic-more-menu.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/more-panel.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/folded-flat.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/type-box.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/status-bubbles.png
  - SidecarKit/Sources/SidecarKit/Wire.swift
  - SidecarKit/Tests/SidecarKitTests/WireTests.swift
  - Host/HostController.swift
  - Host/InputInjector.swift
  - Phone/PhoneApp.swift
  - Phone/InputDeck.swift
  - PhoneSimTests/StandInMac.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - AGENTS.md
warnings: [oversized] # optional: machine-readable warnings for orchestration, e.g. oversized, multiple-goals
deferred: # append-only machine-readable deferred review findings; each item carries summary/evidence and optional location/severity
  - summary: >-
      Paste and Type can hand the Mac up to 1 MB of text, which it types in one unpaced run of about 105,000 key events on its main thread.
    evidence: |-
      Host/InputInjector.swift `type` posts each piece of at most 20 UTF-16 units as a key-down and key-up in one loop with no pause; this change did not touch it, but Paste and Type now feed it text up to TextLimit.bytes (1,048,576).
      Unverified whether a real Mac drops characters or the Mac app stops answering for a while. What would settle it: paste about 1 MB of plain text from the real iPhone into a text editor on the real Mac and compare.
    location: >-
      Host/InputInjector.swift:134
    severity: medium (unverified)
  - summary: >-
      The Mac answers a Copy on the first look that sees its clipboard changed, so a clipboard written in two steps could be read half-written, including a password whose "secret" marker is added in a second step.
    evidence: |-
      MacCopy.look in SidecarKit/Sources/SidecarKit/TextTransfer.swift answers at once when the change count differs, and HostController looks every 50 ms. NSPasteboard counts a change at clearContents, before any data is written, so a look that lands between an app's writes sees no marker (and may read the text) or no text ("nothing selected").
      Unverified whether any real password manager writes the text before the marker, and the window is a few microseconds in every 50 ms. What would settle it: watch the general pasteboard's types on a real Mac while 1Password, Apple Passwords and Bitwarden copy a password. A fix that waits one more look changes the plan's matrix wording "nothingSelected at once" (E08-REQ-10), so it needs a plan change, not a patch.
    location: >-
      SidecarKit/Sources/SidecarKit/TextTransfer.swift:74
    severity: high (unverified)
  - summary: >-
      The simulator test of the status bubble's replacement counts a go only inside narrow time windows and may fail on a slow GitHub machine with the app correct.
    evidence: |-
      testMoreStatusBubbleIsReplacedByANewMessageAndGoesAfterItsTimeOrOnATap in PhoneSimTests/SimulatorCheckUITests.swift counts a go only when the second answer lands 0.5 to 2.3 s after the first and the look is over within 2.4 s, with three goes; each tapCopy is two taps and a wait. The test has never run.
      What would settle it: read this test's result and its SIMCHECK lines in the first GitHub simulator run of this change.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift:5929
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E08-REQ-01, E08-REQ-02, E08-REQ-07, E08-REQ-08, E08-REQ-09, E08-REQ-10, E08-REQ-11, E08-REQ-12, E08-REQ-13, E08-REQ-22, E08-REQ-23, E08-REQ-24, E08-REQ-26, INV-1, INV-2

**Problem:** The More panel holds only the layout picker, and nothing moves text between the phone and the Mac: the user cannot copy the Mac's selected text to the phone, paste the phone's clipboard on the Mac, or type with the iPhone's own keyboard.

**Approach:** The More panel gets a fixed "More" header and ten item tiles above "Layout", scrolls, and also opens from the floating … button when the deck is hidden. Type, Copy and Paste are wired; the other seven tiles show "off". Copy uses two new messages (request, code 26; clipboard reply with a reason, code 27); Paste and Type reuse dictation's text message (code 25), which the Mac already types. Every decision lives in SidecarKit for `swift test`; new `testMore…` simulator tests prove the phone side against the stand-in Mac.

## Boundaries & Constraints

**Always:**
- INV-1: codes 1 to 25 keep their numbers and layouts; the Copy request is code 26 and the clipboard reply code 27; the reply carries its reason field from the start; Type and Paste reuse code 25 (`DictatedText`).
- INV-2: `Wire.protocolVersion` stays 1; a build that does not know codes 26 and 27 reads past them.
- 1 MB means 1,048,576 bytes of UTF-8, for Copy, Paste and Type alike; a text of exactly that size passes.
- "Connected" means the Mac's picture is showing (`PhoneModel.state == .streaming`), the rule the deck's Apps and Microphone already use.
- Wording, identifiers and VoiceOver labels are exactly EXPERIENCE.md's (Status bubble, Type box, Accessibility Floor, Checks for every control).
- No check may use this Mac's real app, clipboard, keys or a device: `swift test`, compile checks and GitHub's simulator check only. Say "compiled, never run" of the new simulator tests.
- `.main` queue and `MainActor.assumeIsolated` conventions of AGENTS.md; `xcodegen generate` after adding files; never hand-edit generated files.

**Never:**
- Wiring Apps, Dictate, Dictation History, Display (ticket 8.4), Send (ticket 8.2), Quality, Ask Siri (ticket 8.3): their tiles stay "off" behind a fixed `isBuilt` value.
- Changing the deck's panel size, the layout picker's behaviour, the swipe switch's label or setting, what "Connection and screen" opens, the Extra keys' Copy and Paste (⌘C, ⌘V), `DictationTyping`, `InputInjector.type` or `DictatedText`.
- Reading the phone's clipboard when it holds no text; putting a no-text or late Copy reply on the phone's clipboard; sending the Mac's text when it carries `org.nspasteboard.ConcealedType`.
- Acting on a clipboard message (code 27) that arrives while no Copy waits: Share clipboard (epic-screen-privacy) owns that later.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| INV-1, E08-REQ-22 | New messages | Copy request; reply with text; reply with each of the three reasons; `DictatedText` "line one\nline two 🙂" | 26 = empty payload, 27 = `{"text":…}` or `{"reason":"nothingSelected"\|"secret"\|"tooLarge"}`; each round-trips byte for byte through `framed()` and through a `FramedConnection` over localhost (the one connection type Wi-Fi and the cable tunnel both carry); codes 1 to 25 unchanged; code 28 decodes to nil; version 1 | Code 27 that is not JSON, or whose `text` is not a string, throws; unknown extra fields are skipped |
| INV-2 | Older build | A stream with 26 and 27 among keys and pictures, read by a reader that knows codes up to 25 | Every other message comes out in order; 26 and 27 are skipped | — |
| E08-REQ-22 | Size | A 1,048,576-byte text of worst-case JSON escaping, in codes 25 and 27 | The frame is under `Wire.maxMessageSize` and round-trips | — |
| E08-REQ-09 | Mac copies | Stand-in clipboard changes 0.3 s after the request, plain text | Exactly one ⌘C (C down, C up, Command), then a reply with that text | — |
| E08-REQ-10 | No change | Clipboard never changes | No reply before 1.5 s; `nothingSelected` at 1.5 s | A change that holds no text: `nothingSelected` at once |
| E08-REQ-11 | Secret | Change carries `org.nspasteboard.ConcealedType` | Reply `secret`, no text; the text is never read | — |
| E08-REQ-10 | Too large | Change of 1,048,577 bytes; of 1,048,576 bytes | `tooLarge`, no text; then the text | — |
| E08-REQ-12, E08-REQ-24 | Mac types | `DictationTyping.plan` for "one\ntwo", "one\r\ntwo", "hi 🙂" | text "one", Return, text "two" for both; "hi 🙂" one piece with the emoji whole | — |
| E08-REQ-13 | Paste rule | No text (empty, picture only); text; text over 1 MB; has text but the read gives nil (prompt refused) | Nothing sent and the clipboard never read, "Nothing to paste: the iPhone's clipboard is empty"; send, "Pasted on the Mac"; nothing sent, "Nothing pasted: more than 1 MB of text"; nothing sent, "Nothing pasted: paste wasn't allowed" | A read that gives "" counts as no text |
| E08-REQ-24 | Done rule | Empty; text + offline; text over 1 MB; text + connected | Off, no reason line; off, "Not connected to the Mac. Your text stays here until it reconnects."; off, "More than 1 MB of text."; on | — |
| E08-REQ-09, E08-REQ-10 | Copy on the phone | Reply with text; each reason; nothing for 3 s; a reply after that; the connection ends while waiting | Text on the clipboard, "Copied “<first line>”"; the reason's bubble, clipboard untouched; "Nothing copied: the Mac didn't answer" at 3 s (not before); ignored; "didn't answer" at once | A no-text reply with a reason this build does not know reads as `nothingSelected` |
| E08-REQ-09 | Bubble time | A message at t; "Copying…" at t; a second message at t+1 | Shown until t+2.5; "Copying…" shown until a reply or t+3; the second replaces the first and its 2.5 s start again | — |
| E08-REQ-07 | Tile off | Each of ten items × connected or not | Off unless built and (connected or works offline); built: Type, Copy, Paste; works offline: Dictation History, Quality | — |
| E08-REQ-01, E08-REQ-26 | Grid | Panel 637 wide; 434 wide (cover screen) | 5 per row, tiles 113 × 70, grid 148 tall; 4 per row in 3 rows, tiles 80 tall | — |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` (L17, next free 26), `Message` (L556), `encoded`/`decode` (L590-738). `appListRequest` (20) is the model for an empty request; `AppOpenResult` for a JSON answer with doc comment. `DictatedText` (L396, code 25) is reused as it is.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `send(_ text: DictatedText)` L184; `handle` L188 delivers host messages on `.main` (`onAppOpenResult` L234 is the model for `onClipboardText`); add `sendCopyRequest()`.
- `SidecarKit/Sources/SidecarKit/Dictation.swift` -- `DictationTyping.plan` L230: the text-to-keys conversion, already one Return per "\n", "\r\n" or "\r", never splitting a character. Read-only.
- `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- `AppLauncherNote` (timed note with a test clock) and `LauncherSheetLayout.noteHeight`/`noteAboveFold` (L611): models for the bubble's timing and place. `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `DeckButton.offNow(isStreaming:)` L78, `DeckLayoutChoice` L210, `MacKey`.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift` -- `roundTrip` L6; `testCodes1To10AreUnchangedAndTheVersionIsStill1` L200 (asserts code 26 is nil: becomes 28, add 26 and 27); `testABuildWithoutDictationReadsPastDictatedText` L985 (model for the older-build reader); `PairingTLSTests` L1118 (`startHost`, `attempt`: model for the localhost test).
- `Host/HostController.swift` -- `handle(_:from:)` L540, message cases L587-611; `openApp` L829 (answer only `client === self.client`, `Task { @MainActor in … }`); `iconTask` L102 and `resetLauncher` L764 (where a per-phone task is cancelled). `Host/InputInjector.swift` -- `handle(_ event: KeyEvent)` L102 posts a key with modifiers; `type` L134 untouched.
- `Phone/MorePanel.swift` -- today's panel (113 lines): header "Layout", pictures, switch (44 pt), "Connection and screen", swipe-down gesture. Rewritten here.
- `Phone/PhoneApp.swift` -- `PhoneModel` L16 (`dictation = DictationModel()` L108 is the model for an owned sub-model; `followLauncher` L454; `state` L18; `begin` L392, `accept` L293, `stateChanged` L651). `PhoneRoot` L714 swaps `StreamScreen` for `HostPicker` when `session` is nil. `StreamScreen` L744: `showsMore` L756, deck overlay with `MorePanel` L848, picture tap-catcher L881, dictation bubble block L892-912, floating button L960 and `controlsButton` L1059 (label "Show controls"), `controls` L1072, `.onChange(of: laptop)` L990, `onThreeFingerTap` L820 (kept).
- `Phone/InputDeck.swift` -- `showsMore` binding L53, set false at L195 and L227. `Phone/LauncherSheet.swift` -- `AppCellStyle` L710 (pressed look + light vibration in a `ButtonStyle`), `SearchField` L785 (UIKit field so the identifier is the field itself), `LauncherNoteView` L959 (capsule colours `#2A2A2E`/`#5A5A60`). `Phone/DictationHistorySheet.swift` -- header buttons 44 pt high, panel `#232325`, row `#2C2C2E`.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `showControls` L22 (`app.buttons["Show controls"]`), `panelTitle` L26 (static text "Layout", the tests' sign that the deck panel is open; still valid), `isStreaming` L5332, `openControls` L5342, `chooseLaptopLayout` L6463, `tapMac`/`connect` L5317, `testTheMorePanel` L478 (L514 asserts the last row inside the deck: false once the panel scrolls), `element` L7084, `waitUntil` L7092, `wait(until:)` L6788, `drag` L6701, `dictatedTexts`/`assertDictated` L6811, `unfoldWithTheFoldAcross` L6508, `requireAppAngle` L6440, restart pattern L4275. `setUpWithError` L107 keys extras on the test's name.
- `PhoneSimTests/StandInMac.swift` -- `accept` L404 records every message, then `answerLauncher` L271 (model for answering Copy); `dropConnection` L266 ends the connection and keeps listening, so the phone can reconnect from its list. `PhoneSimTests/FoldHelper.swift` + `fold-helper.py` (`answer` L315, `axe_arguments` L89): one line in, one line out on port 52031; no clipboard command yet.
- `PhoneUITests/DeviceCheckUITests.swift` -- `showControls` L21, `openControls` L278: same floating-button change; never run here.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `copyRequest = 26` (phone → Mac, empty, later bytes not read) and `clipboardText = 27` (Mac → phone, `ClipboardText`: optional `text`, optional `reason` string; known reasons `nothingSelected`, `secret`, `tooLarge`), their `Message` cases, encode/decode and doc comments in the file's style -- INV-1.
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `sendCopyRequest()` and `onClipboardText` (main queue) -- the phone's ends of 26 and 27.
- [x] `SidecarKit/Sources/SidecarKit/TextTransfer.swift` (new) -- `TextLimit` (1,048,576 bytes); `MacCopy`, the Mac's Copy decision fed a clock, a change count and closures for the clipboard's types and text (the ⌘C keys, the 1.5 s wait, marker, limit, reply); the phone's Copy rule (3 s wait, reply → clipboard text or bubble, first line cut at 60 characters with "…"); `PasteRule`; `TypeBoxRule`; `MoreStatus` (message, kind working/done/failed, 2.5 s, "Copying…" until answered) and the bubble's sizes and place (36 tall, at most 420 wide, 12 above the picture's lower edge, 8 above another bubble); every message string -- the matrix's rows.
- [x] `SidecarKit/Sources/SidecarKit/MoreMenu.swift` (new) -- `MoreItem` (ten cases in EXPERIENCE.md's order: title, identifier `more-apps` … `more-siri`, SF Symbol from DESIGN.md, `isBuilt`, `worksOffline`, `isOff(connected:)`); identifiers and titles of the panel, header, offline line, connection row, floating button, Type box and bubble; `MorePanelLayout` (header 48, sides 20, columns and tile size for a width, section heights 16/26/283/12/58/8/44/16, floating form: 16 from sides and bottom, at most 637 wide, 16 between grid and connection row, the 40-pt pull that closes) -- one source for app and tests.
- [x] `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `TextTransferTests.swift` (new), `MoreMenuTests.swift` (new) -- one test per matrix row, with stand-in clipboard, key recorder and clock; update the code table test -- proof by `swift test`.
- [x] `Host/HostController.swift` -- on `.copyRequest`: press `MacCopy`'s keys through `pipeline.injector.handle`, then look at `NSPasteboard.general` every 50 ms on the main actor until `MacCopy` gives the reply; send it only to the phone that asked; a newer request or `resetLauncher`'s moment cancels the wait; no pipeline: reply `nothingSelected`. Mark UNVERIFIED on a real Mac -- E08-REQ-09, -10, -11.
- [x] `Phone/MoreMenu.swift` (new) -- `MoreMenuModel` (ObservableObject owned by `PhoneModel` like `dictation`): panel open, Type box open, draft, status bubble, connected; `tap(_ item:)`, Copy wait and reply, Paste (panel closes first, `hasStrings` before `string`), Type done/cancel, bubble timer and VoiceOver announcement; plus the root overlay view drawn over whichever screen shows: the Type box on top of the iPhone keyboard, and, while no session exists, the floating panel and the bubble -- state that outlives the session.
- [x] `Phone/MorePanel.swift` -- rewrite: fixed header ("More", `more-offline` line in DESIGN.md's warning colour, Done `more-done`), tile grid (`Button`s with a style: panel-row fill, radius 12, 24-pt icon, 12.5-pt semibold name, pressed `#949494`, light vibration, off = disabled at 0.35), then in deck form "Layout", today's pictures, the switch row at 58 pt, `more-connection`; floating form: grid and `more-connection` only, all corners rounded; deck form scrolls under the header; swipe-down close as the AC says; `more-panel` contains its children -- E08-REQ-01, -02, -07, -26.
- [x] `Phone/TypeBox.swift` (new) -- card (radius 16, 16 from the sides): 44-pt header Cancel `type-cancel` · "Type for the Mac" · Done `type-done`; a UIKit text view `type-field` (17 pt, first responder on appearing, 2 to 5 lines then scrolls, Return = new line); reason line; swipe down = Cancel; `type-box` contains its children. `Phone/StatusBubble.swift` (new) -- capsule button `more-status`, label = the message, spinner, green tick or red cross -- E08-REQ-08, -24, -09.
- [x] `Phone/PhoneApp.swift` -- `PhoneModel`: own `more`, wire its send and Copy closures, follow `onClipboardText` for the session on screen (both `begin` and `accept`), tell it connected or not on every `state` change. `PhoneRoot`: the root overlay. `StreamScreen`: `showsMore` becomes `more.showsPanel`; floating button → identifier `picture-more`, label "More", opens the panel; floating panel with a tap-catcher over the rest of the screen while the deck is hidden; panel closes whenever the deck appears or goes; status bubble stacked 8 pt above the dictation bubble's place (laptop: above the fold line; else above the picture's lower edge); dark touch-swallowing cover over the deck while the Type box is open -- E08-REQ-26 and placement.
- [x] `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` -- `pbcopy <base64>` and `pbpaste` (answers `ok <base64>`) through `xcrun simctl pbcopy|pbpaste <udid>`; `FoldHelper.setClipboard(_:)`, `clipboard()` -- the simulator's clipboard, read without a prompt.
- [x] `PhoneSimTests/StandInMac.swift` -- `copyAnswer` (text, reason, or silence; optional delay), `copyRequestTimes`, `copyReplyTimes`; an init that reuses a given key and name is not needed (`dropConnection` keeps the listener) -- Copy's stand-in.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- (a) `showControls` → the element `picture-more`; `isStreaming` and `openControls` follow it (`picture-more`, then `more-connection`); every tap on `swipe-setting` or the connection row first scrolls the deck panel to its end through one helper; `testTheMorePanel` checks the last row after scrolling. (b) new `testMore…` tests, one per story Verification row from "E08-REQ-01, -02" to "E08-REQ-09 (bubble)", with the refused-paste case in a test of its own that is skipped with a stated reason when no "Allow Paste" alert appears -- E08-REQ-23.
- [x] `PhoneUITests/DeviceCheckUITests.swift` -- the same floating-button change -- keeps the unrun local check right.
- [x] `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- where the More menu's parts are, what `swift test` and the simulator check cover, that the new simulator tests are compiled and have never run, and the story's five "Untested" items for the user -- project policy.

**Acceptance Criteria:**
- E08-REQ-01: The More panel shall show a fixed header with "More" and Done, then ten tiles in the order Apps, Dictate, Type, Copy, Paste, Dictation History, Send Photos & Videos or Files, Display, Quality, Ask Siri, above the section title "Layout", at EXPERIENCE.md's sizes within 1 pt.
- E08-REQ-01: WHEN the More panel opens, the phone app shall show it scrolled to its top, with all ten tiles hittable.
- E08-REQ-01: WHILE the panel content is at its top, a swipe down of 40 pt or more shall close the panel.
- E08-REQ-01: WHILE the panel content is scrolled below its top, a swipe down starting below the header shall scroll the panel.
- E08-REQ-01: WHEN a swipe down starts on the header, the phone app shall close the panel.
- E08-REQ-01: WHEN a finger lifts on a tile it touched down on, the phone app shall act on that tile.
- E08-REQ-01: IF the finger slides off a tile before lifting, THEN the phone app shall do nothing for that tile.
- E08-REQ-01: Each control shall carry the identifier and VoiceOver label of EXPERIENCE.md, Checks for every control and Accessibility Floor.
- E08-REQ-02: The deck's panel shall keep the layout pictures, the three-finger swipe switch and "Connection and screen" as its last row, each acting as before.
- E08-REQ-07: WHILE an item is not built, its tile shall keep its place, report not enabled, and send nothing when tapped.
- E08-REQ-07: An "off" tile shall report itself to VoiceOver as not enabled.
- E08-REQ-07: WHILE the phone is not connected, the panel shall show "Not connected to the Mac" under the title.
- E08-REQ-07: WHILE the phone is not connected, the phone app shall show every tile "off" except Dictation History and Quality once those are built.
- E08-REQ-07: IF the connection ends while the panel is open, THEN the panel shall stay open with its tiles "off".
- E08-REQ-26: The floating … button shall carry the VoiceOver label "More".
- E08-REQ-26: WHEN the user taps the floating … button while the deck is hidden, the phone app shall open the More panel.
- E08-REQ-26: WHILE the deck is hidden, the More panel shall show the ten tiles and "Connection and screen" last, without the layout pictures or swipe switch.
- E08-REQ-26: WHILE the More panel shows on the cover screen, the panel shall show 4 tiles per row in 3 rows.
- E08-REQ-26: WHEN the user taps the picture with three fingers, the phone app shall open today's controls panel.
- E08-REQ-26: WHEN the phone folds or unbends while the deck's More panel is open, the phone app shall close the panel.
- E08-REQ-08: WHEN the user taps Type, the phone app shall close the panel and open the Type box with the iPhone keyboard up and the cursor in the field.
- E08-REQ-24: WHILE the Type box is open, the phone app shall send the Mac no text.
- E08-REQ-24: WHEN the user taps Done in the Type box, the phone app shall send the field's whole text to the Mac in one code-25 message and close the box.
- E08-REQ-24: WHEN the Type box text has been sent, the phone app shall clear the draft.
- E08-REQ-24: WHEN the user taps Cancel or swipes the Type box down, the phone app shall close the box and send nothing.
- E08-REQ-24: WHEN the user opens Type after a Cancel, the Type box shall show the cancelled draft, kept until the app quits.
- E08-REQ-24: IF the connection ends while the Type box is open, THEN the phone app shall keep the box and its text open.
- E08-REQ-24: WHEN the Mac's picture shows again while the Type box holds text, the Type box shall show Done enabled.
- E08-REQ-09: WHEN the user taps Copy, the phone app shall close the panel, show "Copying…" and send one Copy request.
- E08-REQ-12: WHEN the user taps Paste with text on the phone's clipboard, the phone app shall close the panel and send that text to the Mac in one code-25 message.
- E08-REQ-12: WHEN the phone app has sent pasted text, the phone app shall show "Pasted on the Mac".
- E08-REQ-12: WHEN the Mac app receives a code-25 text, the Mac app shall type it where its cursor is, as it does today.
- E08-REQ-09: The phone app shall show each Copy and Paste message in the status bubble at EXPERIENCE.md's place for 2.5 s.
- E08-REQ-09: WHEN the user taps the status bubble, the phone app shall hide it.
- E08-REQ-23: The new `testMore…` simulator tests shall cover each simulator row of the story's Verification table; the 1 MB Paste and Type cases rest on SidecarKit tests, and the tests say so.

## Implementation Notes

- 2026-12-07, implementation (subagent, then checked by the parent session against the diff):
  - Files touched: `SidecarKit/Sources/SidecarKit/Wire.swift`, `ClientSession.swift`, `TextTransfer.swift` (new), `MoreMenu.swift` (new); `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `TextTransferTests.swift` (new), `MoreMenuTests.swift` (new); `Host/HostController.swift`; `Phone/MoreMenu.swift` (new), `MorePanel.swift`, `TypeBox.swift` (new), `StatusBubble.swift` (new), `PhoneApp.swift`; `PhoneSimTests/SimulatorCheckUITests.swift`, `StandInMac.swift`, `FoldHelper.swift`, `fold-helper.py`; `PhoneUITests/DeviceCheckUITests.swift`; `AGENTS.md`; `_bmad-output/test-artifacts/test-design/device-checklist.md`.
  - Decision: Paste waits 0.3 s after the tap before it reads the clipboard, so the panel's 0.25 s close is over before iOS can stop the app with its "Allow Paste" question.
  - Decision: simulator tests with tight time windows (such as "Copying…" before a 1-second answer) try up to three times when the simulator was too slow to tell, as the launcher's note test does.
  - Decision: fifteen `testMore…` tests were written, where the plan asked for at least twelve.
  - Surprise: `python3 -m py_compile PhoneSimTests/fold-helper.py` leaves `PhoneSimTests/__pycache__/`, which XcodeGen would pull into the project. The check is run with `PYTHONPYCACHEPREFIX` pointing at a scratch folder, so nothing is written beside the helper.
  - Not changed, observed: the device checklist's sentence that lists the steps the local check cannot cover still says "19 to 58"; it was out of date before this change. The Apps tile uses the design's `square.grid.3x3.fill` symbol, which is not the deck's Apps button's symbol.
  - Nothing here has run on a simulator, a phone or the real Mac: the fifteen `testMore…` tests and the changed helpers are compiled only.

## Plan Change Log

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 12 findings — high 0, medium 0, low 5, false 4, maybe-false 3
- findings:
  - `[low]` `[reject]` Type box: a swipe down closes it only from its header, where EXPERIENCE.md says "a swipe down on the box" (E08-REQ-24) — true: the only drag handler in `Phone/TypeBox.swift` is on the header. Not fixed: a swipe that starts on the text field belongs to the field (scrolling, the cursor), every other sheet in the app closes from its header only, Cancel sits in the same header, and closing from the field needs gesture arbitration with the UIKit text view that cannot be tried without a simulator run. Reported to the user as a difference from the design's wording.
  - `[maybe-false]` `[defer]` Paste and Type can hand the Mac up to 1 MB to type in one unpaced burst — `Host/InputInjector.swift` `type` is unchanged and loops with no pause; whether a real Mac drops characters cannot be told here. Would settle it: a 1 MB paste from the real iPhone to the real Mac. Deferred, medium (unverified).
  - `[false]` `[reject]` The test "one press of ⌘C" proves nothing — `testTheMacPressesCommandCOnceAndAnswersWithTheCopiedText` first compares `MacCopy.keys` with the literal list C down, C up, each with Command, and `MacKey.c` with 0x08, so a wrong key list fails it; the later `result.keys` line is redundant, not the check. The Mac app's own press is `Host/` code, which the project declares untested without the real Mac (AGENTS.md).
  - `[false]` `[reject]` No test passes the new messages through the USB packet format (E08-REQ-22) — `USBMuxPacket` frames only usbmuxd's own requests (Listen, Connect; used in `Host/USBMux.swift` alone). After Connect the cable is a plain byte tunnel carrying the same framing as Wi-Fi, which `testTheCopyRequestIsCode26…`, `testOneMegabyteOfTheWorstTextFitsOneMessage` and `testTheCopyAndTextMessagesCrossARealConnectionUnchanged` cover. There is no second format to test; the cable itself stays on the user's list.
  - `[low]` `[reject]` A late answer to an earlier Copy can be taken as the answer to a newer one — true: request and answer carry no number. It needs two taps on Copy within 3 s on a slow connection, and the text taken is then what was selected a moment before, usually the same. The fix adds a field to both messages and a rule on both sides; not worth it for this.
  - `[maybe-false]` `[defer]` The Mac answers on the first look that sees its clipboard changed, which may be half-written; a secret marked in a second step could be read (E08-REQ-10, -11) — `MacCopy.look` does answer at once; whether any real password manager writes text before its marker, and whether a 50-ms look ever lands in that gap, cannot be told here. Would settle it: watching the pasteboard's types on a real Mac while password managers copy. A one-look wait changes the matrix's "at once", so it is a plan change. Deferred, high (unverified).
  - `[low]` `[patch]` Paste reads the clipboard before checking the Mac is still connected — true: `guard connected` sat after the read in `Phone/MoreMenu.swift` `paste()`. Fixed: the same guard now also stands before the read, so with the picture gone the clipboard is not read and iOS asks nothing.
  - `[low]` `[reject]` With the floating More panel open, the status bubble cannot be tapped away — partly true: the panel does not hide the bubble (it is drawn 8 pt above the panel, `bubbleBottom` in `Phone/PhoneApp.swift`), but the full-screen tap-catcher is drawn over it, so a tap on the bubble closes the panel and the bubble goes when its 2.5 s end. It needs the panel reopened within 2.5 s of a Copy or Paste and then a tap on the bubble; the fix reorders the screen's layers, which changes what the "…" button and the sheets do under a tap.
  - `[maybe-false]` `[defer]` The bubble-replacement simulator test may fail for slowness — its windows (0.5 to 2.3 s, look within 2.4 s, three goes) may or may not be met on GitHub's machines; the test has never run. Would settle it: its first GitHub run. Deferred, medium (unverified).
  - `[low]` `[patch]` The Apps tile's picture differs from the deck's Apps button — true: DESIGN.md says Apps uses the same picture as the deck's button, which draws `circle.grid.3x3.fill` first (`Phone/DeckButtonRow.swift`); the tile used the suggested `square.grid.3x3.fill`. Fixed: `MoreItem.symbolName` and its test now name `circle.grid.3x3.fill`.
  - `[false]` `[reject]` The change rewires how every existing simulator test reaches the controls, and none of it has run — names no defect: the finding itself says the project rule is followed. That nothing has run is stated in AGENTS.md and under residual risks below.
  - `[false]` `[reject]` The plan's task list is not ticked off — a finding about this plan file that names no defect in the code; the boxes are ticked at Finalize.
- Patches were applied by the parent session, not by the implementing subagent: this platform can only continue that subagent in the background, and the workflow forbids waiting on a background agent.

## Design Notes

- **State outlives the session.** Today the whole stream screen goes when a session ends (`PhoneRoot`). The story needs the panel and the Type box to survive that, so their state is `MoreMenuModel`'s, not `StreamScreen`'s. With a session, `StreamScreen` draws the panel and bubble; with none, the root overlay draws the floating panel and the bubble over the Mac list, and the Type box is always the root's. Touches outside them reach the Mac list, so the user (and the test, with `tapMac()`) can reconnect while the Type box is open. With no session, "Connection and screen" only closes the panel: the Mac list under it is the connection screen.
- **No Mac change for Paste and Type.** Code 25 already reaches `InputInjector.type`. Keep one conversion: do not copy or rename `DictationTyping`; only add the story's three inputs as tests.
- **`MacCopy` shape** (a sketch, names free):
  ```swift
  var copy = MacCopy(changeCount: board.changeCount, at: now)   // MacCopy.keys: ⌘C down, up
  if let reply = copy.look(changeCount: n, types: { … }, text: { … }, at: now) { send(reply) }
  ```
  `text` is called only after the marker and change checks, so a secret is never read.
- **Swipe-to-close while scrolling.** Whether the drag began with the content at its top must come from the scroll view's own pan (for example a small UIKit view in the content that adds a target to its enclosing `UIScrollView.panGestureRecognizer`), not from the content offset alone: a hard fling back to the top overshoots and must not close.
- **Panel form.** Deck form whenever the deck shows (its frame, top corners rounded, scrolls); floating form otherwise. The switch row grows from 44 to 58 pt as EXPERIENCE.md's table says; its label stays one line, because the tests read it.
- **Tests' clipboard.** Text goes in and comes out through the helper (`simctl`), which raises no prompt in the test runner. An empty clipboard is made by the test runner itself (`UIPasteboard.general.items = []`). iOS's alert is found through `XCUIApplication(bundleIdentifier: "com.apple.springboard")`; while it shows, the app's main thread waits inside the clipboard read, so query springboard, not the app.
- **Tests' other stand-ins.** "Stop the stand-in Mac" is `mac.dropConnection()`. The three-finger tap is `element("stream").tap(withNumberOfTaps: 1, numberOfTouches: 3)`. The stand-in answers Copy after a set delay (1 s) where a test reads "Copying…", and windows are anchored on `copyReplyTimes`, as the launcher's note test anchors on `openResultTimes`. If the simulator shows no software keyboard, the Type test notes that in an attachment and requires keyboard focus instead.
- **Repeating code.** The sheets each repeat their header and colours; keep repeating (three small views, no shared sheet type exists) rather than refactor them here.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, the new Wire, TextTransfer and MoreMenu tests among them.
- `xcodegen generate` -- expected: the project is written; `git status --short` shows no change to any `Info.plist` or `.entitlements`.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED (signed, as AGENTS.md requires; the app is not started).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator, runs no test).
- `python3 -m py_compile PhoneSimTests/fold-helper.py` -- expected: no output.
- `grep -c "Show controls" Phone/PhoneApp.swift PhoneSimTests/SimulatorCheckUITests.swift PhoneUITests/DeviceCheckUITests.swift` -- expected: 0 for each file.
- `grep -c "    func testMore" PhoneSimTests/SimulatorCheckUITests.swift` -- expected: at least 12.

**Manual checks (if no CLI):**
- The `testMore…` tests and the changed helpers run only on GitHub. Until a run there is read they are compiled, not passed: say so.
- Untested by anything, for the user to try: Copy on the real Mac; a real password manager's password staying on the Mac; the Mac typing pasted and typed text with emoji and line breaks; the items over Wi-Fi and over the cable; iOS's "Allow Paste" prompt and autocorrect on the real iPhone; how the panel, Type box and bubble look.

## Auto Run Result

- Status: built
- Summary: The More panel now has a fixed "More" header and ten tiles; Type, Copy and Paste work, and the other seven tiles show "off" until their own tickets wire them. Copy asks the Mac for its selected text with two new messages (codes 26 and 27); Paste and Type send text in the message dictation already uses (code 25), which the Mac types. With no deck, the round "…" button on the picture opens the panel floating over the picture. The Type box sits on the iPhone keyboard, and a status bubble says what a Copy or Paste did. Nothing has run on a simulator, a phone or the real Mac.
- Files changed:
  - `SidecarKit/Sources/SidecarKit/Wire.swift` — message codes 26 (Copy request) and 27 (the Mac's answer, `ClipboardText`).
  - `SidecarKit/Sources/SidecarKit/ClientSession.swift` — the phone's send and receive for those two.
  - `SidecarKit/Sources/SidecarKit/TextTransfer.swift` (new) — the 1 MB limit, the Mac's Copy rule, the phone's Copy wait, the Paste and Done rules, the bubble's messages, timing and sizes.
  - `SidecarKit/Sources/SidecarKit/MoreMenu.swift` (new) — the ten items, which are built and "off", wording, identifiers and the panel's and Type box's sizes.
  - `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `TextTransferTests.swift` (new), `MoreMenuTests.swift` (new) — the tests of all of the above.
  - `Host/HostController.swift` — the Mac presses ⌘C, watches its clipboard for up to 1.5 s and answers the phone that asked.
  - `Phone/MoreMenu.swift` (new) — the More menu's state and the overlay that keeps the panel and Type box when a session ends.
  - `Phone/MorePanel.swift` — rewritten: header, tiles, the scrolling deck form and the floating form.
  - `Phone/TypeBox.swift` (new), `Phone/StatusBubble.swift` (new) — the Type box and the status bubble.
  - `Phone/PhoneApp.swift` — wiring; the "…" button now opens the panel (`picture-more`, labelled "More").
  - `PhoneSimTests/SimulatorCheckUITests.swift` — fifteen new `testMore…` tests; every older test reaches the controls through `picture-more` and `more-connection`.
  - `PhoneSimTests/StandInMac.swift` — the stand-in Mac answers Copy as each test sets it.
  - `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` — set and read the simulator's clipboard.
  - `PhoneUITests/DeviceCheckUITests.swift` — the same change of route to the controls.
  - `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md` — where the parts are, what is tested, and steps 82 to 90 for the user to try.
- Review findings: 12 from the quick lens.
  - Patched (2, both low; medium 0, high 0): Paste no longer reads the clipboard once the Mac's picture has gone; the Apps tile uses the deck's Apps picture.
  - Deferred (3, all unverified): 1 MB of pasted or typed text typed by the Mac in one unpaced run; the Mac's Copy reading a clipboard that an app is still writing, a password's "secret" marker included; the bubble-replacement simulator test's narrow time windows.
  - Rejected (7): the Type box closing on a swipe from its header only (low; the field's own gestures, the app's other sheets, Cancel beside it, and a fix that cannot be tried here); a late answer taken for a newer Copy (low; needs two Copies within 3 s on a slow link, fix adds a field to two messages); the bubble under the floating panel's tap-catcher (low; needs the panel reopened within 2.5 s, fix reorders the screen's layers); the ⌘C test "proving nothing" (false: it compares the key list with the literal keys); no USB packet test (false: the cable carries the same framing as Wi-Fi, which is tested); the rewired test helpers never having run (false: no defect named, and it is stated below); the plan's unticked boxes (false: no code defect).
- Follow-up review recommendation: false. Patched this pass: high 0, medium 0, low 2.
- Verification (run by the parent session after the patches):
  - `cd SidecarKit && swift test` — 527 tests, 0 failures; each of the 14 matrix rows has a test that ran and passed.
  - `xcodegen generate` — project written; no `Info.plist` or `.entitlements` changed.
  - Mac app build (`SidecarHost`, signed, not started) — BUILD SUCCEEDED.
  - Phone app build (`SidecarPhone`) — BUILD SUCCEEDED.
  - Simulator tests, compile only (`SimulatorCheck`, build-for-testing) — TEST BUILD SUCCEEDED.
  - `python3 -m py_compile PhoneSimTests/fold-helper.py` (with `PYTHONPYCACHEPREFIX` set to a scratch folder) — no output.
  - `grep -c "Show controls"` — 0 in each of the three files. `grep -c "    func testMore"` — 15.
- Residual risks:
  - The fifteen `testMore…` simulator tests are compiled and have never run, and they changed how every older simulator test reaches the controls: a mistake in `openControls` or `scrollTheMorePanelToItsEnd` would fail most of GitHub's simulator check. It runs only on GitHub and was not waited for.
  - No screen has been looked at: how the panel, the Type box and the bubble look is unknown.
  - UNVERIFIED on the real Mac: pressing ⌘C, reading the clipboard, a password manager's password staying on the Mac (see the deferred item), the Mac typing pasted and typed text with emoji and line breaks, and all three over the cable.
  - UNVERIFIED: whether the simulator asks "Allow Paste" for text set by `simctl pbcopy`, and whether the test finds that question; the refused-paste test skips itself, saying so, when no question shows.
  - The Type box closes on a swipe down from its header, not from its text field; the design says "a swipe down on the box".
  - No operator actions are owed: nothing in this ticket needs a person outside the repository.
