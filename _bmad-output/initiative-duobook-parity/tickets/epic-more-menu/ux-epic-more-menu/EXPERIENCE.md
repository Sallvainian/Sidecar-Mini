---
name: More menu
status: final
updated: 2026-12-05
sources:
  - ../epic-more-menu.md
  - ../../../initiative-duobook-parity.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.html
  - ../../epic-dictation/epic-dictation.md
  - ../../epic-display-choice/epic-display-choice.md
  - ../../epic-app-launcher/epic-app-launcher.md
  - ../../epic-screen-privacy/tickets/story-share-the-clipboard-both-ways.md
  - ../../../../../Phone/PhoneApp.swift
  - ../../../../../PhoneSimTests/SimulatorCheckUITests.swift
  - DESIGN.md
---

# More menu — Experience

This file says what each item of the More panel does, how it looks and how a check finds it. It adds to the laptop deck's [EXPERIENCE.md](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md), which still wins for the deck, the panel's size and the layout picker. The mockups in [mockups/](mockups/) show this file; this file wins where they differ.

## Foundation

- Same surfaces as the deck: the iPhone Duo's inner screen (669 × 951 pt) and its cover screen (466 × 678 pt). Dark only.
- The More panel keeps the deck's size in laptop mode: 637 × 459.5 pt over the deck ([deck: More panel and layout picker](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker)).
- This epic puts ten items above "Layout": Apps, Dictate, Type, Copy, Paste, Dictation History, Send Photos & Videos or Files, Display, Quality, Ask Siri (**Menu items, E08-REQ-01**).
- The panel keeps the layout picker, the three-finger swipe switch and the "Connection and screen" row (**Deck items kept, E08-REQ-02**).
- The menu's Copy and Paste move text between the phone and the Mac. The Extra keys' Copy and Paste stay ⌘C and ⌘V on the Mac (epic Decision).
- Checks: no check uses the real iPhone. Every control is checked in one of three places:
  - **Simulator check** — the iPhone Duo simulator against the stand-in Mac, on GitHub for every change.
  - **Simulator + Mac check** — the iPhone Duo simulator on this Mac, connected to the real Mac app; scripts on the Mac measure the result.
  - **SidecarKit tests** — `swift test` for message formats and rules.

## Information Architecture

| Surface | Reached from | Purpose | Covers |
| --- | --- | --- | --- |
| More panel, laptop mode | Deck's More button (`deck-more`) | Ten items, then Layout, swipe switch, Connection and screen | E08-REQ-01, E08-REQ-02, E08-REQ-07 |
| More panel, folded or flat | Floating … button on the Mac picture (`picture-more`) | Ten items, then Connection and screen | E08-REQ-01 ([Folded and flat](#folded-and-flat)) |
| Quality page | Quality tile | Pick Automatic, High, Balanced or Data saver | E08-REQ-19, E08-REQ-20 |
| Send page | Send Photos & Videos or Files tile | Ask photos and videos or files | E08-REQ-25 |
| iPhone photo picker / file picker | Send page rows | Pick several items (system screens) | E08-REQ-14 |
| Send card | A started send | Progress, then the result item by item | E08-REQ-15, E08-REQ-16, E08-REQ-17, E08-REQ-18 |
| Type box | Type tile | Text box with the iPhone's own keyboard | E08-REQ-08, E08-REQ-24 |
| Status bubble | Copy, Paste, Ask Siri | Says what happened on the Mac | E08-REQ-09, E08-REQ-10, E08-REQ-12, E08-REQ-13, E08-REQ-21 |
| Launcher, dictation, history, Displays sheet | Apps, Dictate, Dictation History, Display tiles | Shortcuts to other epics' screens | E08-REQ-03, E08-REQ-04, E08-REQ-05, E08-REQ-06 |
| Today's controls panel | "Connection and screen" row | Unchanged | E08-REQ-02 |

Non-UI requirements and where they live:

- **Secrets stay on the Mac (E08-REQ-11)**, **Send to Downloads (E08-REQ-14)**, **Quality (E08-REQ-19)** and **Ask Siri (E08-REQ-21)** happen on the Mac. The phone shows only their results, as below. Story 1, 2 and 3 of the epic build the Mac side.
- **USB and Wi-Fi (E08-REQ-22)**: every item looks and acts the same over both. SidecarKit tests prove each new message fits the USB packet format; simulator checks run over the network; the full cable path is untested (coordinator, 2026-12-05).
- **Simulator check (E08-REQ-23)**: [Checks for every control](#checks-for-every-control).

→ [mockups/more-panel.png](mockups/more-panel.png)

## More panel

![More panel in laptop mode](mockups/more-panel.png)

### Layout of the panel (laptop mode)

Top to bottom, 20 pt in from each side:

| Part | Height (pt) | Detail |
| --- | --- | --- |
| Header | 48 | "More" on the left, "Done" on the right. It stays fixed; the rest scrolls under it |
| Item grid | 148 | 5 tiles per row, 2 rows. Tile 113 × 70, 8-pt gaps |
| Gap | 16 | |
| "Layout" | 26 | Section title, 15 pt semibold |
| Layout pictures | 283 | Unchanged from the deck: 182 × 259 pictures and their labels |
| Gap | 12 | |
| Three-finger swipe switch | 58 | Unchanged |
| Gap | 8 | |
| Connection and screen | 44 | Unchanged; last row |
| Bottom space | 16 | |

- The content is 659 pt tall, so it scrolls by about 200 pt. When the panel opens, it shows the top: all ten items and the upper part of the layout pictures.
- The header title changes from "Layout" (deck) to "More", because the panel now holds more than layouts.
- Swipe down closes the panel only when the content is at the top, or when the swipe starts on the header. Otherwise a swipe scrolls.
- All other deck rules stay: Done, a tap on the Mac picture, or a swipe down close the panel with no change; a tap on the picture does not click the Mac.

### Item order

Row 1: Apps · Dictate · Type · Copy · Paste. Row 2: Dictation History · Send Photos & Videos or Files · Display · Quality · Ask Siri. This is the order of the requirement (E08-REQ-01).

### What a tap on each item does

A tile acts when the finger lifts, as deck buttons do. If the finger slides off first, nothing happens.

| Item | Tap | Panel |
| --- | --- | --- |
| Apps | Opens the app launcher of epic-app-launcher (**Apps, E08-REQ-03**). The deck's Apps button turns on | Closes |
| Dictate | Starts dictation exactly as the Microphone button does (**Dictate, E08-REQ-04**). Tap while listening stops it | Closes |
| Type | Opens the [Type box](#type-box) | Closes |
| Copy | Asks the Mac for its selected text. See [Copy and Paste](#copy-and-paste) | Closes |
| Paste | Sends the phone's clipboard text to the Mac. See [Copy and Paste](#copy-and-paste) | Closes |
| Dictation History | Opens the history of epic-dictation (**Dictation History, E08-REQ-05**), as a long press on the Microphone button does | Closes |
| Send Photos & Videos or Files | Opens the [Send page](#send-page) | Stays; shows the page |
| Display | Opens the Displays sheet of epic-display-choice (**Display, E08-REQ-06**). The deck's Displays button turns on | Closes |
| Quality | Opens the [Quality page](#quality-page) | Stays; shows the page |
| Ask Siri | The Mac starts Siri (**Ask Siri, E08-REQ-21**). A [status bubble](#status-bubble) confirms the request | Closes |

### Tile states

| State | When | Look |
| --- | --- | --- |
| Normal | At rest | `{colors.panel-row}` (deck) rounded tile, radius `{radius.tile}`, white icon and name |
| Pressed | Finger down | Background `{colors.key-pressed}` (deck) |
| On | Dictate only, while dictation listens | Background `{colors.on}` (deck) |
| Off | See below | `{opacity.off}` (deck); no vibration; a tap does nothing and sends nothing |
| With value | Quality only | Second line under the name shows the current choice, for example "Automatic" |

A tile is off when one of these is true:

- Its owning epic is not built (**Unbuilt items, E08-REQ-07**): Apps (epic-app-launcher), Dictate and Dictation History (epic-dictation), Display (epic-display-choice).
- The phone is not connected. Every tile is off then, except Dictation History and Quality. The header shows "Not connected to the Mac" under "More".
- A send runs: Send Photos & Videos or Files is off until the send card shows its result.

A finger touching a tile that is not off gives a light vibration, as deck buttons do.

### Unbuilt items

- An unbuilt item shows off and ignores taps. It keeps its place, so the grid does not move when its epic lands.
- [ASSUMPTION: "built" is a fixed value in the app for each item, set by the story that wires it; there is no run-time check.]

## Folded and flat

![Folded and flat](mockups/folded-flat.png)

Folded, open flat or held sideways, the deck and its More button do not show. Decided (coordinator, 2026-12-05):

- The floating … button on the Mac picture opens the **same More panel**, not today's controls panel. Its VoiceOver label changes from "Show controls" to "More".
- The panel floats 16 pt from the screen's sides and bottom, all corners rounded.
- It shows the ten items and "Connection and screen". It leaves out Layout and the swipe switch, because the deck is not on screen.
- Cover screen (466 pt wide): 4 tiles per row, 3 rows, tiles 80 pt tall so a three-line name fits. Inner screen: 5 per row, as in laptop mode.
- "Connection and screen" opens today's controls panel, as in laptop mode. The three-finger tap on the picture still opens today's controls directly.
- Every item acts as in laptop mode. Apps, Dictation History and Display open their sheets over the Mac picture. Dictate shows epic-dictation's words bubble at the bottom of the picture.

## Quality page

![Quality and Send pages](mockups/panel-pages.png)

- A tap on the Quality tile slides the Quality page in from the right (0.25 s). The header shows "‹ More" on the left, "Quality" in the middle and "Done" on the right.
- Four rows, each 58 pt tall, with a one-line description:

| Choice | Description |
| --- | --- |
| Automatic | Changes with the connection |
| High | Sharpest picture, uses the most data |
| Balanced | A little softer, uses less data |
| Data saver | Softest picture, uses the least data |

- The current choice has a blue tick. Automatic is the first choice after install (epic Decision).
- A tap on a row moves the tick and sends the choice to the Mac at once (**Quality, E08-REQ-19**). The page stays open, so the user sees the picture change above it.
- The phone keeps the choice through restarts and sends it at the start of every connection (**Quality kept, E08-REQ-20**). Under the rows: "This iPhone keeps the choice and uses it on every connection."
- While not connected, a tap still moves the tick and saves the choice; the phone sends it on the next connection.
- "‹ More" goes back to the item grid. Done closes the panel.

## Send page

- A tap on Send Photos & Videos or Files slides the Send page in (**Send asks which kind, E08-REQ-25**). Header: "‹ More", "Send to the Mac's Downloads", "Done".
- Two rows: "Photos & Videos" (opens the iPhone's photo picker) and "Files" (opens the iPhone's file picker). Both pickers allow several items.
- Under the rows: "The Mac saves each item in its Downloads folder. If a file with the same name is already there, the Mac keeps it and saves the new one under a new name."
- A tap on a row closes the panel and opens the picker. Cancel in the picker sends nothing and shows nothing.
- After the picker closes with items, the send starts and the [Send card](#send-card) shows.
- The phone sends each photo or video as its original file, not a converted copy, so the Mac's file matches byte for byte. [ASSUMPTION: a Live Photo sends its still picture only.]
- Checks cannot drive the system pickers. A test-only launch setting hands the app known files in place of the picker (as the epic's story 2 describes).

## Send card

![Send card](mockups/send-card.png)

- The card sits at the bottom centre of the Mac picture, 12 pt above the picture's lower edge, 420 pt wide (less on the cover screen: the picture's width minus 32). It covers part of the Mac's Dock; touches on the card belong to the card, all other touches reach the Mac and the deck.
- It shows in laptop mode, folded and flat. It stays when the deck goes away or comes back.

| Phase | Shows | Hides |
| --- | --- | --- |
| Sending | "Sending N items to the Mac's Downloads", a progress bar, the percentage, "Item 1 of 3 · 14.2 MB of 40.6 MB" (**Send progress, E08-REQ-15**) | When the send ends |
| Saving | At 100 %: "Saving on the Mac…" until the Mac reports each item | When results arrive |
| All saved | Green tick, "Saved N items in Downloads", each item by the name the Mac saved it under | After 6 s, or on Close |
| Some failed | "Saved 2 of 3 items", each item with a tick or a red cross and "failed" (**Send result, E08-REQ-16**) | On Close |
| Downloads refused | "The Mac can't save to Downloads" and how to allow it (**Downloads refused, E08-REQ-17**) | On Close |
| Connection lost | "Connection lost · saved 1 of 3 items"; each unfinished item shows "failed" (**Send cut short, E08-REQ-18**) | On Close |
| No answer | "The Mac didn't answer" and "Update Sidecar Mini on the Mac, then send again." | On Close |

- Progress is the bytes the Mac confirmed divided by the total bytes of all picked items.
- A renamed copy shows as "Report.pdf saved as Report 2.pdf".
- "No answer": the Mac confirms nothing within 5 s of the start. This covers an older Mac app that does not know the send messages. [ASSUMPTION: 5 s.]
- A failed item leaves no part-file in Downloads (epic Decision); the card has nothing to clean up.
- The list scrolls inside the card after 6 items; the card is at most 240 pt tall.
- [ASSUMPTION: no Cancel button while sending; see deferred items in [ux-epic-more-menu.md](ux-epic-more-menu.md#system-impact-and-deferred).]

## Type box

![Type box](mockups/type-box.png)

- A tap on Type closes the panel and opens the Type box with the iPhone's own keyboard up and the cursor in the text field (**Type, E08-REQ-08**). Autocorrect, emoji and the keyboard's own dictation work, because this is the iPhone's keyboard.
- The box sits directly on top of the iPhone keyboard, 16 pt from the screen's sides. Header: "Cancel" on the left, "Type for the Mac" in the middle, "Done" on the right.
- Laptop mode: a dark cover hides the deck between the box and the keyboard; the deck ignores touches while the box is open. Folded or flat: the box sits over the Mac picture.
- The text field holds several lines. It grows to 5 lines, then scrolls. Return on the iPhone keyboard starts a new line.
- Nothing goes to the Mac while the user types.
- Done sends the whole text in one message and closes the box (**Type sends on Done, E08-REQ-24**). Each line break arrives on the Mac as a Return press (epic Decision). The draft is then cleared.
- Done is off while the field is empty, while the phone is not connected, and while the text is over 1 MB. Under the field, one line says why when it is not empty: "Not connected to the Mac. Your text stays here until it reconnects." or "More than 1 MB of text."
- Cancel, or a swipe down on the box, closes it and sends nothing. The phone keeps the draft until the app quits, and the next Type opens with it. [ASSUMPTION: keep the draft in memory only.]
- The connection can drop while the box is open: the box stays, the text stays, Done turns off.
- No status bubble after Done: the text appearing on the Mac is the feedback.

## Copy and Paste

### Copy (E08-REQ-09, E08-REQ-10)

1. The user selects text on the Mac, opens More and taps Copy.
2. The panel closes. The status bubble shows "Copying…".
3. The Mac presses ⌘C and waits up to 1.5 s for its clipboard to change (epic Decision).
4. The Mac replies with the text, or with no text and a reason.
5. With text: the phone puts it on its clipboard and the bubble shows "Copied “<first line>”", cut to fit one line.
6. Without text: the phone keeps its clipboard and the bubble says nothing was copied, with the reason:

| Reason | Bubble |
| --- | --- |
| The Mac's clipboard did not change in 1.5 s | Nothing copied: select text on the Mac first |
| The text is marked as a password manager secret (**Secrets stay on the Mac, E08-REQ-11**) | Nothing copied: passwords stay on the Mac |
| The text is over 1 MB | Nothing copied: more than 1 MB of text |
| No reply within 3 s of the tap, or the connection ends | Nothing copied: the Mac didn't answer |

The Mac's reply carries the reason (coordinator, 2026-12-05).

### Paste (E08-REQ-12, E08-REQ-13)

1. The user opens More and taps Paste. The panel closes.
2. iOS can ask "Allow Paste" first. That prompt belongs to iOS.
3. The phone sends its clipboard text to the Mac in one message; the Mac types it where its cursor is. Line breaks arrive as Return presses.
4. The bubble shows "Pasted on the Mac".

| Case | The phone sends | Bubble |
| --- | --- | --- |
| Clipboard holds text | The text | Pasted on the Mac |
| Clipboard holds no text (empty, or only a picture) | Nothing | Nothing to paste: the iPhone's clipboard is empty |
| The user taps Don't Allow on iOS's prompt | Nothing | Nothing pasted: paste wasn't allowed |
| Text over 1 MB | Nothing | Nothing pasted: more than 1 MB of text |

- The phone checks whether the clipboard holds text before it reads it, so an empty clipboard never shows iOS's prompt.
- The 1 MB limit also applies to Paste, to match Copy (coordinator, 2026-12-05).
- Copy and Paste work with the Share clipboard switch of epic-screen-privacy on or off.

## Status bubble

![Status bubbles](mockups/status-bubbles.png)

- A capsule at the bottom centre of the Mac picture, 12 pt above the picture's lower edge, 36 pt tall, at most 420 pt wide.
- It shows for 2.5 s. A tap hides it sooner. A new message replaces the current one. "Copying…" stays until the Mac answers or 3 s pass.
- If the send card shows, the bubble sits 8 pt above the card. If epic-dictation's words bubble shows, the status bubble sits 8 pt above it.
- Messages, all in one place:

| Item | Message |
| --- | --- |
| Copy | Copying… · Copied “<first line>” · Nothing copied: select text on the Mac first · Nothing copied: passwords stay on the Mac · Nothing copied: more than 1 MB of text · Nothing copied: the Mac didn't answer |
| Paste | Pasted on the Mac · Nothing to paste: the iPhone's clipboard is empty · Nothing pasted: paste wasn't allowed · Nothing pasted: more than 1 MB of text |
| Ask Siri | Asked the Mac to start Siri. Speak to the Mac. |

- Ask Siri gets a bubble because Siri can open on a Mac screen the phone does not show, and Siri listens through the Mac's microphone.
- Apps, Dictate, Type, Dictation History, Display and Quality show no bubble: what they open is the feedback.

## State Patterns

| State | Surface | Treatment |
| --- | --- | --- |
| Panel opens before the phone is connected | More panel | Header shows "Not connected to the Mac". All tiles off except Dictation History and Quality |
| Connection drops while the panel is open | More panel | Tiles turn off at once; the panel stays open |
| Connection comes back | More panel | Tiles turn back on; a saved Quality choice is sent |
| Owning epic not built | Apps, Dictate, Dictation History, Display tiles | Off; tap sends nothing |
| Dictation listening | Dictate tile | On (blue). Tap stops listening |
| Copy waiting | Status bubble | "Copying…" up to 3 s |
| Nothing selected, secret, too much text, no answer | Status bubble | The Copy reasons above; the phone's clipboard stays as it was |
| Clipboard empty, paste refused, too much text | Status bubble | The Paste cases above; nothing sent |
| iOS "Allow Paste" prompt | System alert | Belongs to iOS. Allow continues; Don't Allow shows "paste wasn't allowed" |
| Send running | Send tile, Send card | Tile off; card shows progress |
| First send ever: macOS asks the Mac user about Downloads | Send card | Shows "Saving on the Mac…" at 100 % until macOS gets an answer, then the result |
| Downloads refused | Send card | Refused message; every item failed |
| Connection ends mid-send | Send card | "Connection lost"; every unfinished item failed |
| Older Mac app without the new messages | Copy, Send | Copy: "the Mac didn't answer". Send: "The Mac didn't answer". Paste, Type, Quality and Ask Siri do nothing on that Mac, with no message |
| Type box open, connection drops | Type box | Box and text stay; Done off with the reason |
| Deck goes away (phone unbent) | Panel, Type box, Send card, bubble | Panel closes (deck rule). Type box, send card and bubble stay |
| Panel open when the phone folds | Panel | Closes; the floating … opens the folded panel |

## Key Flows

### Flow 1 — Copy a sentence to the phone (the user, replying to an email on the phone)

1. On the Mac picture, the user selects a sentence with the trackpad.
2. They tap More, then Copy. The panel closes; "Copying…" shows.
3. **Climax:** "Copied “Bring the quarterly numbers”" shows. The sentence is on the phone's clipboard, ready to paste in Mail.

Failure: nothing was selected — "Nothing copied: select text on the Mac first" shows and the phone's clipboard keeps what it had.

### Flow 2 — Paste a link from the phone (the user, sending a link from Messages to a Mac document)

1. The user copies a link in Messages and returns to Sidecar Mini.
2. They place the Mac's cursor in the document and tap More, then Paste.
3. iOS asks "Allow Paste"; they tap Allow.
4. **Climax:** the link appears in the document; "Pasted on the Mac" shows.

Failure: they tap Don't Allow — "Nothing pasted: paste wasn't allowed" shows and nothing reaches the Mac.

### Flow 3 — Type with autocorrect (the user, writing a longer note with emoji)

1. They tap More, then Type. The box opens with the iPhone keyboard.
2. They type two lines with an emoji; autocorrect fixes a word. Nothing reaches the Mac yet.
3. They tap Done.
4. **Climax:** the box closes and both lines appear on the Mac at once, with a Return between them.

Failure: the connection drops while typing — Done turns off with "Not connected to the Mac. Your text stays here until it reconnects."; when it reconnects, Done turns on again.

### Flow 4 — Send photos to the Mac (the user, moving three holiday photos)

1. They tap More, then Send Photos & Videos or Files. The Send page shows.
2. They tap Photos & Videos, pick three photos and tap Add.
3. The send card shows "Sending 3 items to the Mac's Downloads" and the bar rises.
4. **Climax:** "Saved 3 items in Downloads" lists the three names. The card hides after 6 s.

Failure: the cable is pulled part-way — "Connection lost · saved 1 of 3 items" lists two items as failed; Downloads holds only the finished photo.

### Flow 5 — Save data on a hotel Wi-Fi (the user, away from home)

1. They tap More, then Quality. The Quality page shows Automatic ticked.
2. They tap Data saver. The tick moves; the picture above becomes softer.
3. **Climax:** the next day the app starts on Data saver and uses it from the first frame.

### Flow 6 — Reach Display while folded (the user, phone folded in one hand)

1. They tap the floating … on the Mac picture. The More panel shows.
2. They tap Display. The panel closes and the Displays sheet opens.
3. **Climax:** they pick Built-in Display without unfolding the phone.

## Voice and Tone

| Do | Don't |
| --- | --- |
| "More" | "Actions menu" |
| "Copied “Bring the quarterly numbers”" | "Clipboard synced successfully!" |
| "Nothing copied: select text on the Mac first" | "Error: empty selection" |
| "Nothing to paste: the iPhone's clipboard is empty" | "Pasteboard has no string" |
| "Saved 2 of 3 items" | "Partial transfer failure" |
| "The Mac can't save to Downloads" | "Permission error (TCC)" |
| "Type for the Mac" | "Remote text input" |
| "Data saver" | "Low bitrate mode" |

Downloads refused text, in full: "On the Mac, open System Settings › Privacy & Security › Files & Folders, and turn on Downloads Folder for Sidecar Mini. Then send again. Nothing was saved."

## Accessibility Floor

- VoiceOver labels: "Apps", "Dictate", "Type", "Copy", "Paste", "Dictation History", "Send Photos & Videos or Files", "Display", "Quality" (value: the current choice), "Ask Siri", "Connection and screen", "Done", "More" (the floating …).
- An off tile reports as not enabled (dimmed). The Dictate tile reports selected while listening. The ticked Quality row reports selected.
- The status bubble's text is announced when it appears.
- Reduce Motion: pages and the panel appear without sliding (deck rule).
- Contrast and Dynamic Type: no formal target (personal project), as in the deck.

## Checks for every control

Identifiers are accessibility identifiers. The deck's identifiers (`deck-more`, `layout-a`, `layout-b`, `layout-c`, `swipe-setting`) stay.

| Control | Identifier | What the check reads | Where |
| --- | --- | --- | --- |
| More panel | `more-panel` | Exists after a tap on `deck-more` or `picture-more` | Simulator check |
| Done | `more-done` | Panel gone after tap | Simulator check |
| "Not connected" line | `more-offline` | Exists while the stand-in Mac is stopped | Simulator check |
| Apps tile | `more-apps` | Launcher sheet exists; off before epic-app-launcher | Simulator check |
| Dictate tile | `more-dictate` | `deck-mic` selected after tap (stand-in recogniser); off before epic-dictation | Simulator check |
| Type tile | `more-type` | `type-box` exists | Simulator check |
| Copy tile | `more-copy` | `more-status` label; simulator clipboard (`xcrun simctl pbpaste`) holds the Mac's text | Simulator check; Simulator + Mac check with TextEdit text selected on the phone's display |
| Paste tile | `more-paste` | Text set by `xcrun simctl pbcopy` reaches the stand-in Mac / the Mac's recording window; `more-status` label | Simulator check; Simulator + Mac check |
| Dictation History tile | `more-history` | History sheet exists; off before epic-dictation | Simulator check |
| Send tile | `more-send` | `send-page` exists; off while a send runs | Simulator check |
| Display tile | `more-display` | Displays sheet exists; off before epic-display-choice | Simulator check |
| Quality tile | `more-quality` | `quality-page` exists; tile value equals the choice | Simulator check |
| Ask Siri tile | `more-siri` | Stand-in Mac gets the request; a Siri window on the Mac within 3 s (CGWindowList) | Simulator check; Simulator + Mac check |
| Connection and screen | `more-connection` | Today's controls panel shows | Simulator check |
| Floating … | `picture-more` | Folded (AXe hinge) or Laptop layout Off: panel opens | Simulator check |
| Quality page | `quality-page`, `quality-back`, `quality-automatic`, `quality-high`, `quality-balanced`, `quality-datasaver` | Ticked row is selected; stand-in Mac gets the choice; still selected after relaunch; the real Mac logs encoder settings and fewer bytes for Data saver | Simulator check; Simulator + Mac check |
| Send page | `send-page`, `send-back`, `send-photos`, `send-files` | Rows exist; a row tap opens the picker (or the test-only file hand-over) | Simulator check |
| Send card | `send-card`, `send-progress` (value "35 %"), `send-summary`, `send-item-1` … `send-item-N` (label "<name>, saved" / "<name>, saved as <new name>" / "<name>, failed"), `send-close` | Progress rises to 100 %; summary and item labels match the stand-in's replies; on the real Mac, SHA-256 of each Downloads file matches | Simulator check; Simulator + Mac check |
| Type box | `type-box`, `type-field`, `type-cancel`, `type-done` | Nothing reaches the Mac before Done; one message with the field's text after it; Done not enabled when empty or offline | Simulator check; Simulator + Mac check |
| Status bubble | `more-status` (label = the message) | Exact message text from the tables above | Simulator check |

Stand-ins, said plainly:

- The system photo and file pickers are replaced by a test-only launch setting that hands the app known files; photos come from `xcrun simctl addmedia`.
- iOS's "Allow Paste" prompt is answered by the test through the system alert, when it appears. UNVERIFIED that the simulator shows the prompt for text set by `xcrun simctl pbcopy`.
- Autocorrect is not tested; the text the field holds at Done is.
- How soft the picture looks is not tested; the encoder settings and the bytes sent are.

## Mockup Index

| File | Shows | Linked from |
| --- | --- | --- |
| [more-panel.png](mockups/more-panel.png) | Panel open, scrolled to the end, unbuilt items off, tile states | More panel |
| [folded-flat.png](mockups/folded-flat.png) | Floating … and the panel on the cover screen and the flat inner screen | Folded and flat |
| [panel-pages.png](mockups/panel-pages.png) | Quality page and Send page | Quality page, Send page |
| [type-box.png](mockups/type-box.png) | Type box in laptop mode, not connected, folded | Type box |
| [send-card.png](mockups/send-card.png) | Send card in place and all six phases | Send card |
| [status-bubbles.png](mockups/status-bubbles.png) | Status bubble in place and every message | Status bubble |

Each PNG has its HTML source beside it. The iPhone keyboard in type-box.png is drawn roughly; the real one is iOS's.
