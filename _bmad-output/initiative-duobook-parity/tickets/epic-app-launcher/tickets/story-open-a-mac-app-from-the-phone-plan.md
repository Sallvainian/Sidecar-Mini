---
title: 'Open a Mac app from the phone'
type: feature
ticket: '1'
created: '2026-12-07'
status: done
baseline_revision: 'd2f360f18455cff72305485ca23bc5a1c1ef3b5c'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/tickets/story-open-a-mac-app-from-the-phone.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/epic-app-launcher.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/ux-epic-app-launcher.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-sheet.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-states.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - SidecarKit/Sources/SidecarKit/Wire.swift
  - SidecarKit/Tests/SidecarKitTests/WireTests.swift
  - Host/HostController.swift
  - Phone/PhoneApp.swift
  - Phone/InputDeck.swift
  - PhoneSimTests/StandInMac.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - AGENTS.md
warnings: [oversized]
deferred:
  - summary: >-
      The ten launcher simulator tests (testLauncher…) have never run, so the acceptance criteria tied to them are compiled, not passed.
    evidence: |-
      They run only in GitHub's simulator check against the stand-in Mac; no simulator may run on this Mac and this run pushes nothing. `build-for-testing` compiles them. Reading the result of GitHub's SimulatorCheck run on this change settles it.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E06-REQ-01, E06-REQ-02, E06-REQ-03, E06-REQ-04, E06-REQ-05, E06-REQ-06, E06-REQ-07, E06-REQ-08, E06-REQ-09, E06-REQ-10, E06-REQ-11, E06-REQ-13, E06-REQ-14, E06-REQ-15, E06-REQ-16, E06-REQ-22, E06-REQ-23, E06-REQ-24, E06-REQ-25, INV-1, INV-2, INV-3

**Problem:** The deck's Apps button is drawn "off" and does nothing: the phone has no way to list the Mac's apps or to start one.

**Approach:** Five new messages (codes 20 to 24) carry a request for the Mac's apps, the names, each icon, a request to open one app and the Mac's answer. The Apps button raises a launcher sheet over the deck (My Apps above All Apps, search); a tap closes the sheet and asks the Mac, which opens the app and puts its front window on the screen the phone shows. Every decision lives in `SidecarKit` and is tested there; the sheet is proven by the GitHub simulator check against the stand-in Mac; what only the real Mac shows is listed as untested.

## Boundaries & Constraints

**Always:**
- INV-1 (Wire compatibility): the launcher's messages take codes 20, 21, 22, 23 and 24, the next free ones; no existing code or layout changes.
- INV-2 (Version gate): `Wire.protocolVersion` stays 1; an older Mac app skips the new codes and the phone shows the no-answer message.
- INV-3 (Private API): opening apps and moving windows use public macOS API only (`NSWorkspace`, the Accessibility API, with the permission the Mac app already has).
- The Mac opens only an app that is in the list it last sent that phone.
- Callbacks into the phone's model and the Mac's controller arrive on the main queue, as every other message does.
- Nothing is run on this Mac except `swift test`, `xcodegen generate` and the compile commands under Verification. No simulator is started; the simulator tests are compiled here and run only on GitHub.

**Never:**
- Edit mode, badges, reorder, saved My Apps edits, the "Tap Edit to add apps here." hint and `launcher-my-apps-empty`: ticket 6.2. Edit is drawn "off" here.
- The "…" menu's Apps item: epic-more-menu.
- Changing the deck's other buttons, the More panel, the Displays sheet, the keyboard, the trackpad, connecting or pairing.
- Changing what the stand-in Mac does for today's 46 simulator tests: with `launcher` unset it answers the new messages with nothing.
- A `CODE_SIGNING_ALLOWED=NO` build of the Mac app; hand edits to `SidecarMini.xcodeproj`, `*/Info.plist` or `*/*.entitlements`.

## I/O & Edge-Case Matrix

Each row is a `SidecarKit` test (`swift test`).

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E06-REQ-22, E06-REQ-23 | Starting My Apps | A Mac list with all eight starting apps; the same without Google Chrome | Finder, Safari, Google Chrome, Mail, Messages, Notes, Calendar, Photos in that order; seven in order, no gap | A list with none of them gives an empty My Apps |
| E06-REQ-06 | All Apps order | Names "safari", "Calculator", "App Store" | App Store, Calculator, safari | Two apps with one name both stay, in the Mac's order |
| E06-REQ-07 | Search | The same three; text "CALC", "store", "zzz", "" | Calculator; App Store; none, with the line `No apps match “zzz”.`; all three | Text of spaces only counts as empty |
| E06-REQ-15 | Identifiers | Two apps named "Tool" | `allapp-Tool`, `allapp-Tool-2`; in My Apps `myapp-<name>` | No error expected |
| E06-REQ-04, E06-REQ-05, E06-REQ-08, E06-REQ-25, INV-1 | The five messages | Request for apps, app list (with and without a name, empty), icon, open request, open result | Each round-trips unchanged; codes 1 to 19 keep their numbers; code 25 decodes to nothing | An icon whose id is cut short throws `truncated`; one whose id is not UTF-8 throws `badValue`; an app list that is not JSON throws |
| E06-REQ-04, E06-REQ-13 | What the list area shows | No list 0.2 s, 0.3 s, 4.9 s and 5 s after asking; a list; an empty list; no list 0 s and 5 s after Try Again; a list after the 5 s | nothing; loading; loading; no answer; list; Mac empty; loading, then no answer; list | No error expected |
| E06-REQ-02, E06-REQ-13 | Wording | Mac name "Studio Mac"; no name | "Apps on Studio Mac", "Studio Mac sent no apps.", "Studio Mac has no apps in its Applications folders."; "Apps on Mac", "The Mac sent no apps.", "The Mac has no apps in its Applications folders." | An empty name counts as no name |
| E06-REQ-02 | Which name | A name in the app list; none there but the dialled key has one; a connection the Mac opened with one known key; with two known keys | The list's; the key's; that key's; none | No error expected |
| E06-REQ-25 | The note's time | A failure at 0 s; looked at 3.9 s and 4 s; a second failure at 2 s; a tap | Shown; gone; the second name until 6 s; gone at once | No error expected |
| E06-REQ-05 | Which apps the Mac lists | Entries found: apps in the three folders and their subfolders, Finder, a link to Safari, one app reached twice, "Creative Cloud Uninstaller" in a subfolder, an app inside an app, two apps named "Tool" | Finder once; the link once, as Safari; the app reached twice once; the uninstaller and the app inside an app skipped; both "Tool" kept | An uninstaller at a folder's top level stays |
| E06-REQ-05 | Sending order | A list of 3 apps; a second request in the same session; more waiting to be sent than `FrameDropper.backlogLimit` | All three names before the first icon; no icon sent twice; no icon while the backlog is over the limit | No error expected |
| E06-REQ-08 | Which apps may be opened | An id in the list last sent; an id not in it; any id before a list was sent | May open; may not; may not | The answer is "could not open" and nothing is opened |
| E06-REQ-09, E06-REQ-10 | Target screen | The phone shows its own display; All Displays with the pointer on screen 2; Mirror mode | The phone's display; screen 2; the main screen | All Displays with the pointer on no listed screen gives the phone's display |
| E06-REQ-09, E06-REQ-10 | Window placement | A window on the main screen; a window larger than the phone's display; a window already on it | Lands with its centre inside the phone's display; lands with its top-left corner at the display's top-left corner, size kept; stays where it is | No error expected |
| E06-REQ-25 | Open result | The open failed; opened and the window moved; opened and the window did not move | "could not open"; "opened"; "opened" | No error expected |
| E06-REQ-01 | Apps "off" | Picture not showing; picture showing; layout C, a touch that starts on Apps while "off" | Apps in the "off" set; not in it; the touch is swallowed and never becomes a trackpad touch | No error expected |

</intent-contract>

## Code Map

- `refs/attempt-preserve-dirty/20261207-002551-383e-d2f360f1-1` -- an earlier attempt's changes to the 16 tracked files below, unverified. Its new files were lost, so its call sites name types that do not exist yet. Read with `git diff d2f360f18455cff72305485ca23bc5a1c1ef3b5c <ref> -- <path>`.
- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` ends at 19; add 20 to 24 with `MacApp`, `AppList`, `AppIcon`, `AppOpenRequest`, `AppOpenResult` (in the ref). Never renumber.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- add `onAppList`, `onAppIcon`, `onAppOpenResult` (main queue), `sendAppListRequest()`, `send(AppOpenRequest)` (in the ref).
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift`, `DeckTouchRule.swift` -- `DeckButton.behaviour` makes Apps `.actsOnLift`; `DeckButton.offNow(isStreaming:)` and `isOff(offNow:)`; `DeckTouchRule` takes `offNow` (in the ref).
- `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- NEW, lost. The phone's decisions: starting apps, the two sections' cells and identifiers, search, wording, `ListArea` and `listArea(apps:sinceAsking:askedAgain:)`, `changeTimes`, `macName(...)`, `name(forID:)`, `couldntOpen(name:)`, `iconReading(hasIcon:)`, `AppLauncherNote`, `LauncherSheetLayout`. The ref's `Phone/PhoneApp.swift` and `PhoneSimTests/SimulatorCheckUITests.swift` show every call.
- `SidecarKit/Sources/SidecarKit/AppLauncherMacRules.swift` -- NEW, lost. The Mac's decisions: `folders`, `listed(_:)`, `targetScreen(...)`, `targetArea(...)`, `placement`, `Outcome`, `result(for:outcome:)`, and `AppListSendRule` (`listSent`, `waiting`, `next(unsentBytes:)`, `mayOpen`). The ref's `Host/HostController.swift` shows every call.
- `SidecarKit/Sources/SidecarKit/FrameDropper.swift` -- `backlogLimit`, the limit the icon rule reuses, as `SoundShare.swift` does.
- `Host/HostController.swift` -- `handle(_:from:)` near line 560 routes messages; `client.pendingBytes`, `pipeline.displayID`, `pipeline.allDisplaysLayout`, `hostName`, `isStreaming` and `InputInjector.isTrusted(prompt:)` all exist. The ref adds `sendAppList`, `sendAppIcons`, `openApp`, `resetLauncher`.
- `Host/AppLauncher.swift` -- NEW, lost: `MacAppLauncher` (`findApps`, `iconPNG(forAppAt:)`, `open(appAt:)`, `bringFrontWindow(of:onto:)`).
- `Phone/PhoneApp.swift` -- `PhoneModel` keeps per-session state beside `displayChoice`; `StreamScreen.fullScreen` holds the deck, its overlays and the tap catcher for the More panel (lines 531 to 571). The ref adds the launcher's state, the sheet, the catcher and the note.
- `Phone/InputDeck.swift`, `Phone/DeckButtonRow.swift`, `Phone/SideButtonDeck.swift` -- `act(_:)` and `onButtons`; the ref wires `.apps`, `showsLauncher`, `isStreaming` and `offNow` through all three layouts.
- `Phone/DisplaysSheet.swift`, `Phone/MorePanel.swift` -- the look to copy: panel colour `#232325`, row colour `#2C2C2E`, 18-pt top corners, swipe down with `DragGesture(minimumDistance: 24)`. Read-only.
- `Phone/LauncherSheet.swift` -- NEW, lost: `LauncherSheet` and `LauncherNoteView`.
- `PhoneSimTests/StandInMac.swift` -- the ref adds `launcher` (`LauncherAnswers`), `twentyApps`, `sendAppList`, `sendIcons`, `holdsFirstPicture`, `sendFirstPicture`, `dropConnection`, `init(keyHasName:)`.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- the ref adds ten `testLauncher…` tests and their helpers, and takes Apps out of the "not built yet" lists of four older tests. `FoldHelper.tap` makes AXe's exact-point tap.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- extended in the ref.
- `AGENTS.md`, `.github/workflows/tests.yml` -- the ref describes the launcher; make each sentence true of what is built.
- `_bmad-output/test-artifacts/test-design/device-checklist.md` -- hands-on steps end at 58; the launcher's untested behaviour goes here.

## Tasks & Acceptance

**Execution:**
- [x] the 16 files that `git diff --name-only d2f360f18455cff72305485ca23bc5a1c1ef3b5c refs/attempt-preserve-dirty/20261207-002551-383e-d2f360f1-1` lists -- restore them with `git checkout refs/attempt-preserve-dirty/20261207-002551-383e-d2f360f1-1 -- <those paths>`, then read every restored hunk against this plan and change what does not meet it -- a head start, not a verdict.
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift`, `ClientSession.swift` -- codes 20 to 24 and the session's callbacks and sends -- INV-1.
- [x] `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- write the phone's decisions named in the Code Map -- the sheet decides nothing itself.
- [x] `SidecarKit/Sources/SidecarKit/AppLauncherMacRules.swift` -- write the Mac's decisions and `AppListSendRule` -- the story moves them here so they can be tested.
- [x] `SidecarKit/Tests/SidecarKitTests/AppLauncherTests.swift`, `AppLauncherMacRulesTests.swift`, `WireTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- one test or more for every matrix row -- E06-REQ-16.
- [x] `Host/AppLauncher.swift`, `Host/HostController.swift` -- scan the folders, draw icons, open an app, move and raise its front window, by calling the rules -- compiled only; mark each `UNVERIFIED on a real Mac`.
- [x] `Phone/LauncherSheet.swift`, `Phone/PhoneApp.swift`, `Phone/InputDeck.swift`, `Phone/DeckButtonRow.swift`, `Phone/SideButtonDeck.swift` -- the sheet, the note, the Apps button and their state.
- [x] `PhoneSimTests/StandInMac.swift`, `PhoneSimTests/SimulatorCheckUITests.swift` -- the launcher answers and the ten tests; make the picture tap of the closing test with `FoldHelper.tap` -- the story names AXe for it.
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- where the launcher lives, what is covered, what is untested; a checklist section with the six things the story leaves for the user to try.
- [x] `project.yml` -- run `xcodegen generate` after adding the three new app files; change the file only if a build needs it.

**Acceptance Criteria** (each is a `testLauncher…` simulator test against the stand-in Mac unless it says otherwise):
- E06-REQ-01: WHEN the user taps `deck-apps` while the Mac's picture shows, the phone app shall show `launcher-sheet` over the deck and report `deck-apps` selected.
- E06-REQ-01: WHILE the stand-in Mac holds back its first picture, the phone app shall report `deck-apps` not enabled and open nothing and send nothing for a tap on it.
- E06-REQ-01: WHEN the launcher sheet opens, the phone app shall close the More panel and the Zoom pair. The More panel covers the Apps button, so the test shows the Zoom pair closing, a tap at Apps' place under the open More panel opening nothing, and the two never on screen together.
- E06-REQ-02: The launcher sheet shall show `launcher-title` reading "Apps on" and the stand-in Mac's name, `launcher-edit` (not enabled), `launcher-done` and `launcher-search` with the placeholder "Search apps".
- E06-REQ-02: IF neither the key nor the app list carries a name, THEN `launcher-title` shall read "Apps on Mac".
- E06-REQ-03: The launcher sheet shall show `launcher-my-apps` above `launcher-all-apps`, each a grid of seven cells a row with the app's name under its icon.
- E06-REQ-03: The sheet, Edit, Done, the search field and an app cell shall have the frames of EXPERIENCE.md, Layout and Sizes, within 1 pt on the unfolded simulator; the sheet may be shorter by what the simulator's home bar takes beyond 16 pt.
- E06-REQ-04: WHEN the launcher sheet opens, the phone app shall send the stand-in Mac one request for its apps.
- E06-REQ-04: WHILE the stand-in Mac has not answered 0.3 s after opening, the sheet shall show `launcher-loading` reading "Loading apps…" with search and Edit not enabled; with a Mac that answers at once it shall not appear.
- E06-REQ-05: WHEN the phone asks for apps, the Mac app shall send every listed app's name in one message before any icon. Proven here by the matrix's app-list and sending-order rows and by the Mac app compiling; the real scan is the user's to try.
- E06-REQ-05: WHILE an app's icon has not arrived, its cell shall show the grey square and still send an open request when tapped.
- E06-REQ-06: The sheet shall list `allapp-*` cells A to Z for a list sent out of order.
- E06-REQ-07: WHILE the search field holds "calc", the sheet shall show only Calculator and hide a section with no match, title included.
- E06-REQ-07: IF no app matches "zzz", THEN `launcher-no-match` shall read `No apps match “zzz”.`; WHEN `launcher-search-clear` is tapped, every app shall return.
- E06-REQ-07: WHILE the search field has focus, the sheet's top shall be 60 pt from the top of the screen, within 1 pt.
- E06-REQ-08, E06-REQ-24: WHEN the user taps `allapp-Calculator`, the phone app shall send one open request naming Calculator and close the sheet.
- E06-REQ-09, E06-REQ-10: WHEN the phone asks for an app, the Mac app shall open it or bring it forward and put its front window on the target screen. Proven here by the matrix's target-screen and placement rows and by the Mac app compiling; the real opening is the user's to try (story, Untested).
- E06-REQ-11: WHEN the user taps `launcher-done` or swipes down from the grabber, the phone app shall close the sheet.
- E06-REQ-11: IF AXe taps the Mac picture while the sheet is open, THEN the phone app shall close the sheet and the stand-in Mac shall record no pointer message.
- E06-REQ-13: IF the stand-in Mac stays silent, THEN `launcher-no-answer` shall be absent 4.5 s after the request and present by 6.5 s, with `launcher-retry`.
- E06-REQ-13: WHEN the user taps `launcher-retry`, the phone app shall send a second request and show the list that answers it.
- E06-REQ-13: WHEN a list arrives 7 s after the request, the sheet shall replace the no-answer message with the list.
- E06-REQ-13: IF the stand-in Mac sends an empty list, THEN the sheet shall show `launcher-mac-empty` and no `launcher-retry`.
- E06-REQ-14: WHEN AXe opens the simulator flat with Laptop layout "Auto", WHEN Laptop layout is set "Off", and WHEN the stand-in Mac drops the connection, the phone app shall close the sheet.
- E06-REQ-15: Each app cell's label shall equal its app name, and every identifier EXPERIENCE.md lists for this story shall be found: `deck-apps`, `launcher-sheet`, `-title`, `-edit`, `-done`, `-search`, `-search-clear`, `-my-apps`, `-all-apps`, `-loading`, `-no-answer`, `-retry`, `-mac-empty`, `-no-match`, `-couldnt-open`, `myapp-<name>`, `allapp-<name>`.
- E06-REQ-16: The simulator check shall hold the ten launcher tests and `swift test` shall hold a test for every matrix row. My Apps after a restart belongs to ticket 6.2: this ticket saves nothing.
- E06-REQ-22, E06-REQ-23: WHEN the stand-in list holds seven of the eight starting apps, My Apps shall hold those seven in order with `myapp-Google Chrome` absent.
- E06-REQ-25: IF the stand-in Mac answers "could not open" for Broken App, THEN `launcher-couldnt-open` shall read "Couldn't open Broken App", be present 3 s after the answer and gone by 5.5 s.
- E06-REQ-25: WHEN the user taps the note, the phone app shall hide it at once and send the Mac nothing.
- E06-REQ-25: IF the stand-in Mac answers "opened", THEN no note shall show in the 5 s after the answer.
- INV-2: `Wire.protocolVersion` shall equal 1 (`swift test`).

## Implementation Notes

- **What the earlier attempt gave.** Its ref held changes to 16 tracked files only; the files it had added (`Host/AppLauncher.swift`, `Phone/LauncherSheet.swift`, the two `SidecarKit` launcher files and their two test files) were not in it. The 16 were restored and read against this plan; the six lost files were written new, to the names the restored call sites use.
- **Changed from the earlier attempt.** Icons are drawn on the main thread, one at a time, the task giving way after each (`sendAppIcons`); it drew them on another thread. The picture tap of the closing test is made by AXe (`FoldHelper.tap`), after `requireAXePointsMatchTheTests`; it was an XCUITest tap. An icon id too long for its 16-bit length is cut between letters, so what is sent still reads as an icon. Closing the sheet takes the keyboard from the search field (`LauncherSheet.endSearch`).
- **Decisions made while building.** A swipe down closes the sheet when it starts on the header (the grabber included) or on one of the messages; on the list it scrolls the list. Finding, moving and raising another app's window runs off the main thread, each question to that app given 1 s, because the other app may be slow to answer. The open request is refused with "could not open" while no display of the phone's is streaming. `StreamScreen` takes the sheet's top from `LauncherSheetLayout.sheetTop`, the function the logic test checks, in place of the same arithmetic written out a second time.
- **Verified here, by the orchestrating session, on 2026-12-07.** `swift test`: 447 tests, 0 failures. `xcodegen generate`: project written, no tracked file changed. `SidecarHost` (signed), `SidecarViewer`, `SidecarPhone`: BUILD SUCCEEDED. `SimulatorCheck` `build-for-testing`: TEST BUILD SUCCEEDED. `grep -c "func testLauncher"`: 10.
- **Matrix audit.** Each of the 16 rows has a passing `SidecarKit` test with the row's own inputs: starting My Apps (`testMyAppsStartsWithTheEightStartingAppsInOrder`, `testAStartingAppTheMacDoesNotHaveIsLeftOut`); All Apps order and identifiers (`testAllAppsIsInAlphabeticalOrderIgnoringCase`, `testTwoAppsWithOneNameBothStayInTheMacsOrder`, `testTheSectionsNamesAndIdentifiers`); search (`testSearchKeepsTheAppsWhoseNamesContainTheText`, `testSearchNarrowsBothSectionsAndSaysWhenNothingMatches`); the five messages (the six launcher tests in `WireTests`, with codes 1 to 19 and code 25 in the two older tests); list area (`testWhatTheListAreaShowsWhileTheMacHasNotAnswered`); wording (`testTheWordingNamesTheMacOrSaysMac`); which name (`testWhichNameTheMacHas`); the note's time (`testTheCouldntOpenNoteShowsForFourSeconds`); which apps the Mac lists (`testWhichOfTheEntriesFoundAreListed`, `testAnUninstallerIsSkippedOnlyInASubfolder`, `testAnAppsNameAndWhatIsNoApp`); sending order (`testEveryNameGoesBeforeTheFirstIcon`, `testNoIconIsSentTwiceInASession`, `testNoIconGoesWhileTheBacklogIsOverTheLimit`); which apps may be opened (`testOnlyAnAppInTheListLastSentMayBeOpened`); target screen (`testWhichScreenAnAppGoesTo`, `testTheTargetAreaIsTheScreensFreePart`); window placement (`testWhereAWindowGoes`); open result (`testTheAnswerToAnOpenRequest`); Apps "off" (`testAppsIsOffJustNowWhileNotStreaming` in `DeckLayoutTests`, `testATouchThatStartsOnAppsWhileItIsOffJustNowIsSwallowed` in `DeckTouchRuleTests`).
- **Not proven.** The ten `testLauncher…` simulator tests are compiled and have never run: they run only on GitHub, and this run does not wait for that. Everything in `Host/AppLauncher.swift` and the launcher part of `Host/HostController.swift` is compiled and UNVERIFIED on a real Mac. No screenshot of the sheet was taken: no simulator runs on this Mac.
- **For ticket 6.2.** Edit is drawn and "off" (`launcher-edit`, in `Phone/LauncherSheet.swift`). My Apps with no app shows its title and nothing under it. Which apps My Apps holds is `AppLauncher.myApps(in:)`, from the fixed list `AppLauncher.startingApps`; nothing is saved.

## Plan Change Log

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 9 findings — high 0, medium 1, low 5, false 2, maybe-false 1
- findings:
  - `[medium]` `[patch]` The Mac ignores a request for its app list while the phone's display is being set up or rebuilt, so the phone says "… sent no apps. Its Sidecar Mini may need an update." of a Mac that is current — confirmed: `sendAppList` in `Host/HostController.swift` began with `guard isStreaming, let pipeline, …`, and `isStreaming` is false from the moment a display is rebuilt and, at a session's start, until after `applySavedDisplayChoice()`, while the phone already has a picture. Fixed: the list needs no display, so the guard now asks only for the client.
  - `[low]` `[patch]` `device-checklist.md` line 5 still listed "the buttons not built yet (Apps and Microphone)" — confirmed by reading the line. Fixed: "the button not built yet (Microphone)".
  - `[false]` `[reject]` A swipe down on the app list does not close the sheet (E06-REQ-11) — the design gives the list its own scrolling ("scrolls up and down", EXPERIENCE.md line 64; "A drag that starts anywhere else scrolls the list", line 175) and names the closing swipe as "a swipe on `launcher-sheet` from the grabber" (line 308), which is also the story's check for E06-REQ-11. A swipe down that starts on the header, the grabber included, or on a message closes the sheet (`closeSwipe` in `Phone/LauncherSheet.swift`); on the list it scrolls, as the design says.
  - `[low]` `[reject]` On a Mac set to another language My Apps loses the starting apps macOS shows under translated names — real by reading (`AppLauncher.myApps` compares with eight English names; the Mac sends `FileManager.displayName`), UNVERIFIED on such a Mac. Not fixed: the app is built for one owner's own devices (the team ID is hard-coded), so it is unlikely to be met, and the fix is a new field in the app list (each app's bundle identifier) and matching by it, not a direct correction.
  - `[low]` `[patch]` The 1-second limit on questions to another app held only for the app, not for its window — confirmed in Apple's `AXUIElement.h`, line 390: a limit set on one accessibility object is "only for that object". Fixed: `bringFrontWindow` sets the same limit on the window before asking it anything.
  - `[low]` `[reject]` Icons are held back only at the limit above which pictures are dropped, so one icon can tip the backlog over — real and negligible: an icon is one PNG of at most 180 pixels a side against a limit of 1,500,000 bytes, and the limit is the one the intent's matrix row names. Not fixed: a second, lower limit is new behaviour, not a correction.
  - `[low]` `[patch]` While the launcher's search field has the iPhone keyboard, the keyboard's height counts as bottom inset for the whole deck, so the deck is laid out in a smaller room and the sheet ends at the keyboard's top — confirmed by reading: `StreamScreen`'s outer reader stayed inside the whole safe area, the keyboard's part included, and `deckInsets` took its bottom inset. UNVERIFIED at runtime: no simulator runs on this Mac. Fixed: the outer reader ignores the keyboard's part of the safe area (`.ignoresSafeArea(.keyboard)`), so the deck keeps its size and the sheet runs on behind the keyboard, as the Design Notes say.
  - `[maybe-false]` `[defer]` None of the acceptance criteria tied to a `testLauncher…` simulator test has been shown to pass — true that they have never run; whether any fails cannot be told here. GitHub's simulator check on this change settles it. Deferred, medium (unverified).
  - `[false]` `[reject]` The reviewer's note that it did not read the laptop deck's EXPERIENCE.md in full — names no defect in the change.
- The four patches were applied by the orchestrating session: the implementing subagent can only be resumed in the background, which this workflow does not allow.

## Design Notes

- **An app's id is its real place on the Mac**, every link followed (`/System/Applications/Calculator.app`). Two apps with one name stay apart, and the Mac checks an id it is asked to open against the list it sent.
- **The Mac's name** for the title: the app list's `hostName`, else the name in the key the session was dialled with, else, for a connection the Mac opened, the name of the only key the phone knows. An empty name is no name. The key's name is what lets "… sent no apps." name an older Mac that never answers.
- **Icons**: PNG, at most 180 pixels a side, one message each, each once a session, held back while more than `FrameDropper.backlogLimit` waits to be sent, so the picture keeps moving. The phone keeps them for the session; the list itself starts empty at every opening.
- **Icons are drawn on the main actor, one at a time**, with the task giving way between two, not on another thread: AppKit's icon call is not promised safe elsewhere.
- **The sheet is not in the deck's overlay**, where the More panel is, because it grows above the deck while searching. Its sides and bottom are the deck's; its top is the fold line, or 60 pt (`LauncherSheetLayout.searchingTop`) while the field has focus. The screen hides the status bar, so 60 pt is free; it cannot be measured here because no simulator runs on this Mac.
- **`launcher-search` is the text field itself**, 605 × 36, so the test reads its frame, placeholder and enabled state from one element and types into it. A UIKit text field with the magnifier and the clear button inside it gives that; a SwiftUI field padded to make room for them would report a narrower frame.
- **While searching**, the list keeps a bottom inset the height of the iPhone keyboard, the Search key and scrolling the list give up focus, and the text stays.
- **My Apps with no app** keeps its title and shows nothing under it; ticket 6.2 adds the hint.
- **Simulator builds** write "icon" or "no icon" into each cell's accessibility value (`AppLauncher.iconReading`), as `ZoomReading` does for the zoom, so the test can tell an icon from the grey square.
- **Window placement**: a window whose centre is in the target area stays; one that fits is centred in it; one wider or taller than it goes to its top-left corner and keeps its size. The area is the screen's part free of the menu bar and the Dock.
- **Windows are found and moved through the Accessibility API** (`AXUIElement`: focused or first window, `kAXPositionAttribute`, `kAXRaiseAction`), polled for up to 3 s because a newly opened app has no window at once. Without the permission the app still opens and the answer is "opened".
- **Existing repetition** (`PhoneModel` clears per-session state in three places; four older tests list the "not built yet" buttons): keep repeating; consolidating is not this ticket's.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, the new launcher, wire, deck and touch-rule tests among them.
- `xcodegen generate` -- expected: the project is written; `git status` shows no tracked `Info.plist` or entitlements file changed.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED (signed, as AGENTS.md requires; the app is not started).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarViewer -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator and runs no test).
- `grep -c "func testLauncher" PhoneSimTests/SimulatorCheckUITests.swift` -- expected: 10.

**Manual checks (if no CLI):**
- The ten launcher simulator tests run only on GitHub. Until that run is read they are compiled, not passed: say so.
- Untested by anything, for the user to try (the story's list, written into `device-checklist.md`): the Mac finding every real app and sending its real icon; a closed app opening on the phone's screen; an open app's window coming there and forward; a real failure giving "Couldn't open"; the Mac app moving another app's window with the permission it has; how the sheet looks and feels on the iPhone Duo.

## Auto Run Result

Status: built

**Summary.** The deck's Apps button now raises a launcher sheet over the deck: the Mac's apps in two sections, My Apps above All Apps, with a search field. A tap on an app asks the Mac to open it or bring it forward and to put its front window on the screen the phone shows; when the Mac cannot open it, the phone shows "Couldn't open" and the app's name for 4 seconds. Five new message codes, 20 to 24, carry the request for apps, the names, each icon, the open request and the Mac's answer. Edit is drawn and "off": changing My Apps is ticket 6.2.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Wire.swift` — message codes 20 to 24.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` — the phone's callbacks and sends for those messages.
- `SidecarKit/Sources/SidecarKit/AppLauncher.swift` (new) — the phone's decisions: the two sections, the search, identifiers, wording, what the list area shows, the note's 4 seconds, the sheet's sizes.
- `SidecarKit/Sources/SidecarKit/AppLauncherMacRules.swift` (new) — the Mac's decisions: which apps are listed, which icon goes next, which apps may be opened, which screen and where on it a window goes, the answer.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift`, `DeckTouchRule.swift` — Apps acts on lift and is "off" while no picture shows.
- `SidecarKit/Tests/SidecarKitTests/AppLauncherTests.swift`, `AppLauncherMacRulesTests.swift` (new), `WireTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` — the logic tests.
- `Host/AppLauncher.swift` (new) — asks macOS for the apps, an icon, to open an app, and finds, moves and raises its window.
- `Host/HostController.swift` — answers the launcher's messages (`sendAppList`, `sendAppIcons`, `openApp`).
- `Phone/LauncherSheet.swift` (new) — the sheet, its search field and the "Couldn't open" note.
- `Phone/PhoneApp.swift` — the launcher's state, the sheet and the note on the stream screen.
- `Phone/InputDeck.swift`, `Phone/DeckButtonRow.swift`, `Phone/SideButtonDeck.swift` — the Apps button.
- `PhoneSimTests/StandInMac.swift`, `PhoneSimTests/SimulatorCheckUITests.swift` — the stand-in Mac's launcher answers and ten `testLauncher…` tests.
- `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` — where the launcher lives, what is covered, and six hands-on steps (59 to 64).
- this plan.

**Review findings.** One review pass, Quick lens, 9 findings.
- Patches applied: 4 (medium 1, low 3). The Mac now answers a request for its apps also while the phone's display is being set up; the 1-second limit on questions to another app now holds for its window too; the iPhone keyboard no longer counts as part of the deck's bottom inset; the checklist no longer calls Apps unbuilt.
- Deferred: 1. The ten launcher simulator tests have never run.
- Rejected: 4. A swipe down on the list not closing the sheet: the design gives the list its own scrolling and names the closing swipe as one from the grabber, which closes it. My Apps on a Mac set to another language: unlikely on the owner's own devices, and the fix is a new field in the app list. Icons held back only at the picture's own limit: negligible, and the limit is the one the intent names. The reviewer's note about one file it did not read in full: no defect.
- Follow-up review recommended: false (patched: high 0, medium 1, low 3).

**Verification performed**, on 2026-12-07, after the last patch:
- `cd SidecarKit && swift test` — 447 tests, 0 failures.
- `xcodegen generate` — project written; no `Info.plist`, entitlements file or `project.yml` changed.
- `SidecarHost` build, signed — BUILD SUCCEEDED.
- `SidecarViewer` build — BUILD SUCCEEDED.
- `SidecarPhone` build for a generic iPhone — BUILD SUCCEEDED.
- `SimulatorCheck` `build-for-testing` — TEST BUILD SUCCEEDED; no simulator started, no test run.
- `grep -c "func testLauncher" PhoneSimTests/SimulatorCheckUITests.swift` — 10.
- Each of the 16 matrix rows has a passing `SidecarKit` test (Implementation Notes, "Matrix audit").

**Residual risks.**
- The ten launcher simulator tests are compiled, not passed. They run only on GitHub, and nothing was pushed by this run.
- The Mac's side (finding the apps, drawing icons, opening an app, moving and raising its window) is compiled and UNVERIFIED on a real Mac; checklist steps 59 to 63 are the user's to try.
- No picture of the sheet was taken: how it looks, the 60-pt top while searching and how the iPhone keyboard sits over it are unseen. The keyboard patch above was made by reading, not by running. Checklist step 64.
- My Apps starts from eight English app names; on a Mac set to another language some would be missing.
