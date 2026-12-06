---
id: 2
type: story
title: "Send photos, videos and files to the Mac's Downloads"
parent: epic-more-menu
covers: [E08-REQ-14, E08-REQ-15, E08-REQ-16, E08-REQ-17, E08-REQ-18, E08-REQ-22, E08-REQ-23, E08-REQ-25]
invariants: [INV-1, INV-2]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/ux-epic-more-menu.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/panel-pages.png, _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/send-card.png, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Tests/SidecarKitTests/WireTests.swift, Host/HostController.swift, Phone/PhoneApp.swift, Phone/InputDeck.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift, DeviceCheck/run.py]
after: [1]
refined: true
hitl: false
risk: medium
---

# Send photos, videos and files to the Mac's Downloads

## Description

The Send Photos & Videos or Files tile opens the Send page, which asks for photos and videos or for files, and the picked items go to the Mac, which saves each one in its Downloads folder while a send card shows progress and then the result item by item. No step needs a person: SidecarKit tests, the GitHub simulator check and a local check on this Mac (the iPhone Duo simulator connected to the real Mac app) prove it, and the local check answers the Mac's first Downloads permission prompt by script.

## Requirements

- **E08-REQ-25 — Send page:** WHEN the user taps Send Photos & Videos or Files, the More panel shall show the Send page with the rows "Photos & Videos" and "Files".
- **E08-REQ-25 — Page header:** The Send page shall show "‹ More", the title "Send to the Mac's Downloads" and "Done".
- **E08-REQ-25 — Back:** WHEN the user taps "‹ More", the More panel shall show the item grid.
- **E08-REQ-25 — Photo picker:** WHEN the user taps "Photos & Videos", the phone app shall close the panel and open the iPhone's photo picker for several items.
- **E08-REQ-25 — File picker:** WHEN the user taps "Files", the phone app shall close the panel and open the iPhone's file picker for several items.
- **E08-REQ-25 — Picker cancelled:** IF the user cancels a picker, THEN the phone app shall send nothing.
- **E08-REQ-14 — Send starts:** WHEN a picker closes with items, the phone app shall send each item to the Mac.
- **E08-REQ-14 — Original files:** The phone app shall send each photo or video as its original file.
- **E08-REQ-14 — Mac saves:** WHEN an item has fully arrived, the Mac app shall save it in its Downloads folder under the item's name.
- **E08-REQ-14 — Same name:** IF Downloads already holds a file with the item's name, THEN the Mac app shall save the item under the next free name.
- **E08-REQ-14 — Old file kept:** IF Downloads already holds a file with the item's name, THEN the Mac app shall leave that file unchanged.
- **E08-REQ-14 — Send tile off:** WHILE a send runs, the phone app shall show the Send Photos & Videos or Files tile "off".
- **E08-REQ-15 — Send card:** WHILE items are sending, the phone app shall show the send card's sending phase as EXPERIENCE.md, Send card, describes.
- **E08-REQ-15 — Progress:** The send card shall show progress as the bytes the Mac confirmed divided by the total bytes of all picked items.
- **E08-REQ-15 — Saving:** WHILE progress is 100 % and results have not arrived, the send card shall show "Saving on the Mac…".
- **E08-REQ-15 — Card place:** The send card shall sit at the bottom centre of the Mac picture with the size and place EXPERIENCE.md, Send card, gives.
- **E08-REQ-15 — Touches:** WHILE the send card shows, touches outside the card shall reach the Mac picture and the deck as before.
- **E08-REQ-15 — Card stays:** WHEN the deck goes away or comes back, the phone app shall keep the send card showing.
- **E08-REQ-16 — All saved:** WHEN the Mac reports every item saved, the send card shall show "Saved N items in Downloads" and each saved name.
- **E08-REQ-16 — All saved hides:** WHEN the all-saved card has shown for 6 s, the phone app shall hide it.
- **E08-REQ-16 — Some failed:** WHEN the Mac reports some items failed, the send card shall show "Saved K of N items" and each item marked saved or failed.
- **E08-REQ-16 — Renamed:** WHEN the Mac saved an item under a new name, the send card shall show the item as "<name> saved as <new name>".
- **E08-REQ-16 — Close:** WHEN the user taps Close on the send card, the phone app shall hide the card.
- **E08-REQ-16 — Long list:** WHILE the send card lists more than 6 items, the send card shall scroll its list and stay at most 240 pt tall.
- **E08-REQ-17 — Downloads refused:** IF macOS refuses the Mac app access to Downloads, THEN the Mac app shall report every item failed with the reason "refused".
- **E08-REQ-17 — Refused message:** WHEN the Mac reports "refused", the send card shall show "The Mac can't save to Downloads" and the help text of EXPERIENCE.md, Voice and Tone.
- **E08-REQ-18 — Connection lost:** IF the connection ends during a send, THEN the send card shall show "Connection lost" with the count saved.
- **E08-REQ-18 — Unfinished failed:** IF the connection ends during a send, THEN the send card shall mark every unfinished item failed.
- **E08-REQ-18 — No partial file:** IF an item does not fully arrive, THEN the Mac app shall leave no file for that item in Downloads.
- **E08-REQ-16 — No answer:** IF the Mac confirms nothing within 5 s of the start, THEN the send card shall show "The Mac didn't answer" with the update line.
- **E08-REQ-25 — Identifiers:** Each control of the Send page and send card shall carry the test identifier EXPERIENCE.md, Checks for every control, lists.
- **E08-REQ-22 — USB and Wi-Fi:** Each new send message shall pass unchanged through the USB packet format and the Wi-Fi framing.
- **E08-REQ-23 — Simulator check:** The GitHub simulator check shall cover the Send page, progress, each card phase and the "off" tile.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility): the send messages (item offer, item data, confirmation, per-item result) take the next free message codes when this story is built; existing codes and layouts stay. `INV-2` (Version gate): no `Wire.protocolVersion` raise; an older Mac app ignores the new codes and the card shows "The Mac didn't answer".
- Must not change: story 1's More panel, tiles and status bubble; the picture's gestures outside the card.
- Out of this story: a Cancel button while sending (deferred in the UX design); sending from the Mac to the phone (epic non-goal).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| INV-1, E08-REQ-22 | Encode and decode each send message, including a 1 MB data chunk and a result naming a renamed file | Each round-trips unchanged through the Wi-Fi framing and the USB packet format; earlier codes keep their numbers | SidecarKit test (`swift test`) |
| E08-REQ-14 (names) | Downloads holds "Report.pdf"; then "Report.pdf" and "Report 2.pdf"; a name with no extension | Next free names "Report 2.pdf", "Report 3.pdf", "Notes 2" | SidecarKit test |
| E08-REQ-15 | Items of 10, 20 and 70 bytes; confirmations of 10, 35, 100 bytes | Progress 10 %, 35 %, 100 % | SidecarKit test |
| E08-REQ-17, -18 (rules) | A save error "not permitted"; a connection end after item 1 of 3 | Every item failed with "refused"; item 1 saved, items 2 and 3 failed | SidecarKit test |
| E08-REQ-25 | Tap `more-send`; tap `send-back`; tap `more-send` again | `send-page` with `send-photos` and `send-files` and the header text; back shows the grid | GitHub simulator check (stand-in Mac) |
| E08-REQ-14, -15 | A test-only launch setting hands the app two known photos and one known PDF in place of the picker; tap `send-photos` | The stand-in Mac receives three items whose SHA-256 match the originals; `send-progress` values only rise and reach "100 %"; "Saving on the Mac…" shows before results; `more-send` reports not enabled while sending | GitHub simulator check |
| E08-REQ-16 | Stand-in replies all saved; then two saved and one failed; then one saved as "Report 2.pdf" | `send-summary` reads "Saved 3 items in Downloads", the card is present at 5 s and gone by 7 s; "Saved 2 of 3 items" with `send-item-3` labelled "<name>, failed" until `send-close`; "Report.pdf saved as Report 2.pdf" | GitHub simulator check |
| E08-REQ-16 (long list) | Seven items handed over | The list scrolls; the card's frame is at most 240 pt tall | GitHub simulator check |
| E08-REQ-17 | Stand-in replies "refused" | "The Mac can't save to Downloads" and the full help text | GitHub simulator check |
| E08-REQ-18 | Stand-in closes the connection after confirming item 1 of 3 | "Connection lost · saved 1 of 3 items"; items 2 and 3 labelled failed | GitHub simulator check |
| E08-REQ-16 (no answer) | Stand-in ignores the send messages | "The Mac didn't answer" absent at 4.5 s, present by 6.5 s | GitHub simulator check |
| E08-REQ-15 (card stays, touches) | Card showing; set Laptop layout "Off", then "On"; AXe taps the picture at an exact point outside the card (`axe tap -x <x> -y <y> --udid <UDID>`) | The card stays through both changes; the stand-in records a click at that point | GitHub simulator check |
| E08-REQ-14 (real Mac) | Local check: the test-only launch setting hands the app two photos and one PDF named with a run prefix ("sidecar-check-<run>-…"); the test taps `send-photos` | Each file appears in ~/Downloads with a SHA-256 equal to the original; the card lists the three names | Local check on this Mac: simulator test runner plus a Mac script built on `DeviceCheck/run.py` |
| E08-REQ-14 (same name, real Mac) | Send the PDF again | A new file with the next free name; the first file's SHA-256 and modification time unchanged; the card shows "saved as" | Local check on this Mac |
| E08-REQ-18 (real Mac) | Send a 200 MB file; at about 40 % the script ends the session from the Mac app; a second run force-quits the Mac app (`kill -9`) at about 40 %, then reopens it | Each time: no file for that item in ~/Downloads (no partial or hidden part-file with its name); the card shows "Connection lost" with the item failed | Local check on this Mac |
| E08-REQ-17 (real Mac) | The script starts the Mac app with a test-only save folder locked with `chmod 000`, then sends one file | The card shows "The Mac can't save to Downloads"; the locked folder stays empty | Local check on this Mac |

Verify: On this Mac, the local check hands the real Mac app's key to the phone app in the iPhone Duo simulator through `SIDECAR_TEST_MAC_KEY`, sends two photos and a PDF, and finds each in ~/Downloads with matching SHA-256; a second send of the PDF lands under the next free name with the first file unchanged; a 200 MB send ended part-way, once by the Mac ending the session and once by force-quitting the Mac app, leaves no file for that item while the card says "Connection lost". The script deletes its "sidecar-check-" files afterwards. The GitHub simulator check passes every row above against the stand-in Mac. Stand-ins, said plainly: the system pickers are replaced by a test-only launch setting that hands the app known files, because checks cannot drive them; macOS's own Downloads refusal is replaced by a locked test folder, because a script cannot switch that permission off; a pulled cable or lost Wi-Fi is replaced by the Mac ending the session or being force-quit; the USB cable path is untested beyond the packet-format test.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/epic-more-menu.md, sections Requirements and Notes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#send-page
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#send-card
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#voice-and-tone
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md#checks-for-every-control
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/panel-pages.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/mockups/send-card.png

## Notes

- Decision (2026-12-05): hitl = false; no check uses the real iPhone. Checks against the real Mac app run on this Mac with the phone app in the iPhone Duo simulator, connected over Wi-Fi and given the real Mac app's key through `SIDECAR_TEST_MAC_KEY`; how the check gets the key from the Mac app is the builder's call, for example a test-only export (initiative Notes, Decision of 2026-12-05 "no check uses the real iPhone").
- Decision (2026-12-05): The simulator check folds with AXe (`axe hinge set <angle> --udid <UDID>`) and makes exact-point taps with AXe (`axe tap -x <x> -y <y> --udid <UDID>`); laptop deck story 1.1 makes the switch away from `PhoneSimTests/SimulatorHinge.swift` (initiative Notes).
- One-time setup: the first save to Downloads makes macOS ask whether Sidecar Mini may use the Downloads folder. The local check answers that prompt through System Events. UNVERIFIED that macOS accepts a scripted click there; if it does not, the real-Mac Downloads rows report SKIP, never PASS, and the report says one click on this Mac is needed once.
- Defaults taken by the product owner (low stakes): files from the checks carry a "sidecar-check-<run>-" prefix and the script deletes them afterwards, so the user's Downloads keeps nothing from a run; the 200 MB test file is made by the script; the next free name follows the Finder pattern "Report 2.pdf", "Report 3.pdf"; a Live Photo sends its still picture only and the 5 s "no answer" wait, both from the UX design's assumptions; timing windows 4.5 s / 6.5 s for the 5 s wait and 5 s / 7 s for the 6 s hide.
- Not checked: the system pickers themselves, including Cancel in a picker, because checks cannot drive them (UX design); the test-only launch setting stands in.
- Files to touch (expected): `SidecarKit/Sources/SidecarKit/Wire.swift` and a new send rules file in SidecarKit with tests; `Host/HostController.swift` and a new Mac file that receives items, writes each to a temporary file and moves it into Downloads only when complete; `Phone/PhoneApp.swift` and new files for the Send page and send card; `PhoneSimTests/StandInMac.swift` and `PhoneSimTests/SimulatorCheckUITests.swift`; `DeviceCheck/run.py` for the local check. Run `xcodegen generate` after adding files.
- No real-phone-only hardware is used.
- Risk medium: it writes files into the user's Downloads folder and touches a macOS privacy permission.
