---
id: 1
type: story
title: "Open a Mac app from the phone"
parent: epic-app-launcher
covers: [E06-REQ-01, E06-REQ-02, E06-REQ-03, E06-REQ-04, E06-REQ-05, E06-REQ-06, E06-REQ-07, E06-REQ-08, E06-REQ-09, E06-REQ-10, E06-REQ-11, E06-REQ-13, E06-REQ-14, E06-REQ-15, E06-REQ-16, E06-REQ-22, E06-REQ-23, E06-REQ-24, E06-REQ-25]
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/epic-app-launcher.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/ux-epic-app-launcher.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-sheet.png, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Tests/SidecarKitTests/WireTests.swift, Host/HostController.swift, Phone/PhoneApp.swift, Phone/InputDeck.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift]
after: ["1.1"]
refined: true
hitl: false
risk: medium
---

# Open a Mac app from the phone

## Description

The deck's Apps button opens the launcher sheet with the starting My Apps and every Mac app, searchable, and a tap opens that app, or brings it forward, on the screen the phone shows. No step needs a person and no test uses the user's Mac: SidecarKit tests and the GitHub simulator check prove the logic, and what only the real Mac shows is listed as untested.

## Requirements

- **E06-REQ-01 — Apps button:** WHEN the user taps Apps in the deck, the phone app shall open the launcher sheet over the deck.
- **E06-REQ-01 — Off while not connected:** WHILE the phone is not connected to a Mac, the phone app shall show the Apps button "off" and ignore touches on it.
- **E06-REQ-01 — One panel:** WHEN the launcher sheet opens, the phone app shall close the More panel.
- **E06-REQ-02 — Sheet header:** The launcher sheet shall show the title "Apps on" with the Mac's name, an Edit button, a Done button and a "Search apps" field.
- **E06-REQ-02 — Name unknown:** IF the phone does not know the Mac's name, THEN the launcher sheet shall show the title "Apps on Mac".
- **E06-REQ-03 — Two sections:** The launcher sheet shall show My Apps above All Apps, each as a grid of app icons with the app name below.
- **E06-REQ-03 — Sizes:** The launcher sheet shall give its frame, header, search field and app cells the sizes in EXPERIENCE.md, Layout and Sizes.
- **E06-REQ-04 — Fresh list:** WHEN the launcher sheet opens, the phone app shall ask the Mac for its current list of apps.
- **E06-REQ-04 — Loading:** WHILE the Mac has not answered 0.3 s after opening, the launcher sheet shall show "Loading apps…".
- **E06-REQ-05 — Mac sends apps:** WHEN the phone asks for apps, the Mac app shall send every app in its Applications folders with its name and icon.
- **E06-REQ-05 — Which apps:** The Mac app shall pick its apps by the rule in EXPERIENCE.md, Which apps the Mac lists, Finder included.
- **E06-REQ-05 — Names first:** The Mac app shall send every app's name before it sends any icon.
- **E06-REQ-05 — Icon placeholder:** WHILE an app's icon has not arrived, the launcher sheet shall show a grey square in the icon's place.
- **E06-REQ-06 — All Apps order:** The launcher sheet shall list All Apps in alphabetical order of app name.
- **E06-REQ-07 — Search:** WHILE the search field holds text, the launcher sheet shall show only the apps whose names contain that text.
- **E06-REQ-07 — No match:** IF no app in either section matches the search text, THEN the launcher sheet shall show "No apps match “<text>”."
- **E06-REQ-07 — Full height:** WHILE the search field has focus, the launcher sheet shall reach 60 pt from the top of the screen.
- **E06-REQ-08 — Tap to open:** WHEN the user taps an app outside Edit mode, the phone app shall ask the Mac to open that app.
- **E06-REQ-09 — Opens on the phone's screen:** WHEN the phone asks for an app that is not running, the Mac app shall open it on the screen the phone shows.
- **E06-REQ-10 — Comes forward:** WHEN the phone asks for an already running app, the Mac app shall bring its front window forward on the screen the phone shows.
- **E06-REQ-11 — Close:** WHEN the user taps Done outside Edit mode or swipes the sheet down, the phone app shall close the launcher sheet.
- **E06-REQ-11 — Picture tap:** IF the user taps the Mac picture while the launcher sheet is open, THEN the phone app shall close the sheet without sending a click.
- **E06-REQ-13 — No answer:** IF the Mac sends no app list within 5 s of the sheet opening, THEN the launcher sheet shall say the Mac sent no apps.
- **E06-REQ-13 — Try Again:** WHEN the user taps Try Again, the phone app shall send a new request for apps with a new 5 s wait.
- **E06-REQ-13 — Late answer:** WHEN an app list arrives after the no-answer message, the launcher sheet shall replace the message with the list.
- **E06-REQ-13 — Empty list:** IF the Mac sends an empty app list, THEN the launcher sheet shall show "<Mac name> has no apps in its Applications folders."
- **E06-REQ-14 — Deck goes away:** WHEN the deck goes away, the phone app shall close the launcher sheet.
- **E06-REQ-14 — Connection ends:** WHEN the connection to the Mac ends, the phone app shall close the launcher sheet.
- **E06-REQ-15 — Accessibility:** Each app in the launcher sheet shall carry its app name as its VoiceOver label.
- **E06-REQ-15 — Identifiers:** Each launcher control and message shall carry the test identifier that EXPERIENCE.md, Accessibility Floor, lists.
- **E06-REQ-16 — Simulator check:** The GitHub simulator check shall cover the sheet, search, My Apps after a restart, and a tap reaching the stand-in Mac.
- **E06-REQ-16 — Mac rules tested:** SidecarKit tests shall cover the app-list rule, the message order, the target screen, the window placement and the open result.
- **E06-REQ-22 — Starting apps:** The launcher sheet shall start My Apps with Finder, Safari, Google Chrome, Mail, Messages, Notes, Calendar and Photos, in that order.
- **E06-REQ-23 — Starting app missing:** IF a starting app is not installed on the Mac, THEN the launcher sheet shall leave it out of My Apps.
- **E06-REQ-24 — Close after tap:** WHEN the user taps an app outside Edit mode, the phone app shall close the launcher sheet.
- **E06-REQ-25 — Could not open:** IF the Mac cannot open the tapped app, THEN the phone app shall show "Couldn't open" followed by the app's name.
- **E06-REQ-25 — Note time:** WHEN the "Couldn't open" note has shown for 4 s, the phone app shall hide it.
- **E06-REQ-25 — Note tap:** WHEN the user taps the "Couldn't open" note, the phone app shall hide it.
- **E06-REQ-25 — Window not moved:** IF the Mac opens the app but cannot move its window, THEN the phone app shall show no message.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility): the launcher's messages take new message codes, the next free ones when this story is built; no existing code or layout changes. `INV-2` (Version gate): no `Wire.protocolVersion` raise; an older Mac app ignores the new messages and E06-REQ-13 shows. `INV-3` (Private API): opening and moving windows uses public macOS API with the Accessibility permission the Mac app already has; any private selector is declared as `Host/CGVirtualDisplay.h` describes.
- Must not change: the deck's other buttons, the More panel, the keyboard and trackpad, and today's connection and pairing behaviour.
- Must not change: the stand-in Mac's existing behaviour for today's simulator tests; the launcher answers are added to it.
- Out of this story: Edit mode, badges, reorder and saved My Apps edits (story 2). The Edit button shows "off" until story 2 wires it. The "…" menu's Apps item (epic-more-menu). All Displays placement (epic-display-choice).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E06-REQ-22, -23 | Starting-apps rule given a Mac list with and without Google Chrome | The eight in order; without Chrome, seven in order, no gap | SidecarKit test (`swift test`) |
| E06-REQ-06, -07 | Names "safari", "Calculator", "App Store"; search "CALC", "store", "zzz" | All Apps A to Z ignoring case; "CALC" keeps Calculator; "store" keeps App Store; "zzz" keeps none | SidecarKit test |
| E06-REQ-04, -05, -08, -25, INV-1 | Encode and decode the app-list request, app list, icon, open request and open result | Each round-trips unchanged; codes 1 to 10 keep their numbers; an unknown code still decodes to nothing | SidecarKit test (`WireTests`) |
| E06-REQ-01 | Not connected; then connected; tap `deck-apps` with the More panel open | Apps "off" and nothing opens; once connected `launcher-sheet` appears and the More panel is gone | GitHub simulator check (stand-in Mac) |
| E06-REQ-02, -03 | Stand-in Mac sends its name and a set list of 20 apps | `launcher-title` reads "Apps on <name>"; `launcher-edit`, `launcher-done`, `launcher-search`; `launcher-my-apps` above `launcher-all-apps` | GitHub simulator check |
| E06-REQ-02 | Stand-in Mac sends no name | Title "Apps on Mac" | GitHub simulator check |
| E06-REQ-03 | Laptop layout "On" | Frames of the sheet, Edit, Done, search field and an app cell equal EXPERIENCE.md, Layout and Sizes, within 1 pt (read from the UI test's element frames) | GitHub simulator check |
| E06-REQ-04 | Stand-in answers at once; stand-in waits 2 s | At once: `launcher-loading` never appears; 2 s: `launcher-loading` shows, then the list | GitHub simulator check |
| E06-REQ-05 | Stand-in sends names, then icons 2 s later | Every `allapp-<name>` exists before any icon arrives; tapping one before its icon still sends the open request | GitHub simulator check |
| E06-REQ-22, -23 | Stand-in list holds seven of the eight starting apps (no Google Chrome) | My Apps holds the seven in order, `myapp-Google Chrome` absent | GitHub simulator check |
| E06-REQ-06 | Stand-in list sent out of order | `allapp-*` cells appear A to Z | GitHub simulator check |
| E06-REQ-07 | Type "calc"; type "zzz"; tap `launcher-search-clear` | Only Calculator in each section; `launcher-no-match` reads "No apps match “zzz”."; every app back; sheet top 60 pt from the screen top while focused (UNVERIFIED value, builder measures) | GitHub simulator check |
| E06-REQ-08, -24 | Tap `allapp-Calculator` | The stand-in Mac records one open request naming Calculator; `launcher-sheet` is gone | GitHub simulator check |
| E06-REQ-11 | Tap `launcher-done`; reopen and swipe down from the grabber (AXe `axe swipe` or the UI test); reopen and tap the picture at an exact point above the sheet with AXe (`axe tap -x <x> -y <y> --udid <UDID>`) | The sheet closes each time; the stand-in Mac records no pointer message from the picture tap | GitHub simulator check |
| E06-REQ-13 | Stand-in stays silent; then answers after Try Again; stand-in answers 7 s late | `launcher-no-answer` absent at 4.5 s, present by 6.5 s; `launcher-retry` sends a second request and the list fills; the late list replaces the message | GitHub simulator check |
| E06-REQ-13 | Stand-in sends an empty list | `launcher-mac-empty` shows; no `launcher-retry` (EXPERIENCE.md, State Patterns) | GitHub simulator check |
| E06-REQ-14 | Sheet open; AXe opens the simulator flat (`axe hinge set 180 --udid <UDID>`) with Laptop layout "Auto"; reopen with Laptop layout "On", set it "Off"; reopen, stand-in closes the connection | `launcher-sheet` is gone each time | GitHub simulator check, folded with AXe |
| E06-REQ-15 | Every app cell | Its label equals the app name; every identifier in EXPERIENCE.md, Accessibility Floor, for this story is found | GitHub simulator check |
| E06-REQ-25 | Stand-in answers "could not open" for Broken App | `launcher-couldnt-open` reads "Couldn't open Broken App"; present at 3 s, gone by 5.5 s; a second run: a tap on it hides it at once | GitHub simulator check |
| E06-REQ-25 | Stand-in answers "opened, window not moved" | No `launcher-couldnt-open` within 5 s | GitHub simulator check |
| E06-REQ-05 | App-list rule (moved into SidecarKit) given made-up found entries: apps in the three folders and their subfolders, Finder, a link to Safari, one app reached twice, "Creative Cloud Uninstaller" in a subfolder, an app inside an app, two apps named "Tool" | Finder listed once; the link listed once as Safari; the app reached twice listed once; the uninstaller and the app inside an app skipped; both "Tool" apps kept | SidecarKit test |
| E06-REQ-05 | Sending order (moved into SidecarKit) for a list of 3 apps | All three names come before the first icon | SidecarKit test |
| E06-REQ-09, -10 | Target-screen choice (moved into SidecarKit): the phone shows its own display; All Displays with the pointer on screen 2; Mirror mode | The phone's display; screen 2; the main screen | SidecarKit test |
| E06-REQ-09, -10 | Window placement (moved into SidecarKit): a window on the main screen; a window larger than the phone's display; a window already on it | The first lands with its centre inside the phone's display; the second lands with its top-left corner at the display's top-left corner; the third stays where it is | SidecarKit test |
| E06-REQ-25 | Open-result choice (moved into SidecarKit): the open failed; it opened and the window moved; it opened but the window did not move | "could not open" answer; "opened" answer; "opened" answer, so the phone shows nothing | SidecarKit test |

Verify: The GitHub simulator check passes every launcher case above against the stand-in Mac: the sheet opens from `deck-apps`, search "calc" leaves only Calculator, a tap sends one open request and closes the sheet, the no-answer, empty-list and "Couldn't open" messages appear on time, and the sheet closes when AXe opens the simulator flat. SidecarKit tests pass for the starting apps, order, search, the new messages, and the Mac-side rules moved into SidecarKit (which apps, sending order, target screen, window placement, open result). Nothing runs on the user's Mac; what only the real Mac shows is listed under Untested.

## Untested: the user tries this himself

No test may use the user's Mac (initiative Notes, Decision of 2026-12-05), so these are tried by the user when the work is done:

- The Mac app finds every app in the real Applications folders and sends its real icon (E06-REQ-05).
- A tapped app that is not running really opens on the screen the phone shows (E06-REQ-09).
- A tapped app that is running really brings its front window onto the phone's screen and to the front (E06-REQ-10).
- An app that really fails to open on the Mac gives "Couldn't open" and its name on the phone (E06-REQ-25).
- The Mac app can move another app's window with the permissions it has (INV-3); the compile check only shows the code builds.
- How the sheet looks and feels on the real iPhone Duo with a live Mac picture.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/epic-app-launcher.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#information-architecture
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#which-apps-the-mac-lists
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#layout-and-sizes
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#component-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#checks
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-sheet.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-states.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md

## Notes

- Decision (2026-12-05): hitl = false; no test uses the user's Mac or the real iPhone. The only checks are SidecarKit tests, the compile checks and the GitHub simulator check against the stand-in Mac; every local and Mac-side check row is deleted, and the Mac-side decisions move into SidecarKit so they can be tested (initiative Notes, Decision of 2026-12-05 that replaces every local check).
- Decision (2026-12-05): The simulator check folds with AXe (`axe hinge set <angle> --udid <UDID>`) and makes exact-point taps with AXe (`axe tap -x <x> -y <y> --udid <UDID>`); laptop deck story 1.1 makes the switch away from `PhoneSimTests/SimulatorHinge.swift` (initiative Notes).
- Assumption: UNVERIFIED that the Mac app can move an open app's front window onto the phone's display with its Accessibility permission alone; if it needs private API, INV-3 applies.
- Defaults taken by the product owner (low stakes): timing windows are 4.5 s / 6.5 s for the 5 s message and 3 s / 5.5 s for the 4 s note; the Edit button shows "off" until story 2; a window larger than the phone's display is placed at the display's top-left corner and keeps its size.
- Files to touch (expected): `SidecarKit/Sources/SidecarKit/Wire.swift` and a new launcher rules file in SidecarKit with its tests, holding the app-list rule, the sending order, the target-screen choice, the window placement and the open-result choice; `Host/HostController.swift` and a new Mac file that scans the folders, sends icons and opens and moves apps by calling those rules; `Phone/PhoneApp.swift`, `Phone/InputDeck.swift` (wire `deck-apps`) and a new launcher sheet file; `PhoneSimTests/StandInMac.swift` and `PhoneSimTests/SimulatorCheckUITests.swift`. Run `xcodegen generate` after adding files.
- The real hinge sensor is not used: AXe bending the simulator stands in for it. No step uses the USB cable, microphone or speaker.
- Risk medium: window placement on another display is the epic's riskiest part, and the Mac app gains the power to open apps.
