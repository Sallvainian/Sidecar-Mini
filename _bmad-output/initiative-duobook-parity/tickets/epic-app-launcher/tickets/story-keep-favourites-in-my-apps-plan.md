---
title: 'Keep favourites in My Apps'
type: feature
ticket: '2'
created: '2026-12-07'
status: done
baseline_revision: '5f273e8e39c3fe3999f1d2fe02fd94f479bc93f7'
route: 'full'
route_source: 'auto'
risk: 'low'
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 1
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/tickets/story-keep-favourites-in-my-apps.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/epic-app-launcher.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/ux-epic-app-launcher.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-edit.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-edit.html
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-states.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - Phone/PhoneApp.swift
  - PhoneSimTests/StandInMac.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - AGENTS.md
warnings: [oversized]
deferred:
  - summary: >-
      Edit mode's touches in the running phone app are checked only by four simulator tests that are compiled and have never run.
    evidence: |-
      Maybe-false: reading the code cannot settle three things. (1) A tap on a minus badge reaches it through the clear view that lies over My Apps (ReorderSurface in Phone/LauncherSheet.swift). (2) The list stays still under a drag that begins on an app of My Apps, which rests on the list's scrolling waiting for that view's recognizer. (3) The test runner can tap myapp-remove-<name> while that view covers it.
      What settles it: a GitHub run of the SimulatorCheck scheme that passes testLauncherEditShowsABadgeOnEveryAppAndATapOnAnAppOpensNothing, testLauncherEditRemovesAddsAndDragsAppsInMyApps, testLauncherDoneAndEditEndEditModeAndAnEmptyMyAppsSaysHowToFillIt and testLauncherMyAppsIsKeptOverARestartAndHidesAnAppTheMacDoesNotList; on the iPhone, device-checklist.md step 65.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift:3857
    severity: high (unverified)
  - summary: >-
      While an app is dragged in My Apps, every movement of the finger works out the whole list again, All Apps included.
    evidence: |-
      Maybe-false: each movement sets held.location in Phone/LauncherSheet.swift, which runs sections(width:) again: the saved list is matched against the Mac's list, All Apps is sorted and every All Apps cell is made again, because the list lays out every app and not only those on screen. Whether that shows as the held app lagging behind the finger on a Mac with about 150 apps cannot be told without the iPhone.
      What settles it: device-checklist.md step 65 on the iPhone against the real Mac's list ("if the app stutters or lags behind the finger, write down which").
    location: >-
      Phone/LauncherSheet.swift:269
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E06-REQ-02, E06-REQ-03, E06-REQ-07, E06-REQ-11, E06-REQ-12, E06-REQ-15, E06-REQ-16, E06-REQ-17, E06-REQ-18, E06-REQ-19, E06-REQ-20, E06-REQ-21

**Problem:** The launcher sheet's My Apps is a fixed list of eight starting apps and its Edit button is drawn "off": the user cannot remove, add or reorder favourites, and the phone saves nothing.

**Approach:** My Apps becomes one saved list on the phone, starting as the eight apps. Edit switches the sheet to Edit mode: a minus badge removes an app, a plus badge adds one at the end, a grey tick marks an app already there, and a drag inside My Apps reorders. Each edit is saved at once. The list, its saved form, the badges, the hint lines and the place a finger is over are decided in `SidecarKit` and tested there; the sheet is proven by four new simulator tests against the stand-in Mac, run on GitHub only.

## Boundaries & Constraints

**Always:**
- With nothing saved, My Apps is exactly what story 1 shows: the starting apps the Mac has, in the starting order.
- The phone keeps one My Apps list for every Mac. An app the Mac does not list is hidden and stays in the saved list, in its place.
- Each edit is written to the phone's settings in the same call that makes it.
- Outside Edit mode, opening, search, messages, sizes and the "Couldn't open" note stay as story 1 built them.
- Every decision that can be a `SidecarKit` function is one, with a test.
- On this Mac only `swift test`, `xcodegen generate` and the compile commands under Verification run. No simulator is started; the simulator tests are compiled here and run only on GitHub.

**Never:**
- A new or changed message, `Wire.swift`, or any file in `Host/`.
- VoiceOver actions to reorder without dragging; a letter index (deferred by the UX design).
- Wobbling icons; dragging an app from All Apps into My Apps.
- The "…" menu's Apps item: epic-more-menu.
- Hand edits to `SidecarMini.xcodeproj`, `*/Info.plist` or `*/*.entitlements`.

## I/O & Edge-Case Matrix

Each row is a `SidecarKit` test (`swift test`).

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E06-REQ-18, E06-REQ-19, E06-REQ-20 | Edits | The starting list on a Mac with the eight apps and Books: remove Notes; add Books; move Photos to the first place; add Books again | Photos first, Books last, Notes gone, one Books | Removing an app that is not in My Apps changes nothing; a place past the end means the last place |
| E06-REQ-12 | Saved form | Save an edited list to the test's own store and read it back; a store with nothing saved; a store holding bytes that are no list; a saved list with no app | The same apps in the same order; the starting list; the starting list; an empty My Apps, not the starting list | No error expected |
| E06-REQ-12 | App left the Mac | A list with Books in the middle, shown for a Mac without Books, then with Books; Photos moved first while Books is hidden | Books hidden with no gap; Books back between the same two apps; after the move Books is still in its saved place | No error expected |
| E06-REQ-12 | One list for every Mac | Safari added on a Mac that has it at one path, shown for a Mac that has it at another; two apps named "Tool", the second added | Safari shows on both; only the second Tool is in My Apps | An entry whose path the Mac lacks takes the first app of its name that no other entry shows |
| E06-REQ-17, E06-REQ-15 | Badges | Edit mode on, Safari in My Apps, Books not, two apps named "Tool" not in My Apps; Edit mode off | `myapp-remove-Safari` "Remove Safari from My Apps", a button; `allapp-add-Books` "Add Books to My Apps", a button; `allapp-added-Safari` "Safari is in My Apps", no button; `allapp-add-Tool` and `allapp-add-Tool-2`; no badge at all | Each cell's own label stays the app's name |
| E06-REQ-07, E06-REQ-20 | Search in Edit mode | Edit mode on with "calc", with "  " and with no text | Only the apps whose names contain "calc", each with its badge and its unchanged identifier, reorder off; with spaces or no text every app, reorder on | Outside Edit mode reorder is off |
| E06-REQ-03 | Empty My Apps | No My Apps app on this Mac: outside Edit mode; in Edit mode; with search text; one app in My Apps | "Tap Edit to add apps here."; "Tap + on an app below to add it here."; no hint; no hint | No error expected |
| E06-REQ-20 | Place under a finger | A 637-pt sheet, eight My Apps apps; points in the first cell, in the eighth, in the empty room right of the eighth, above the grid, below it, left of the 16-pt inset | 0; 7; 7; none; none; none | No apps gives none everywhere |
| E06-REQ-02 | Edit "off" | Each list area | Edit takes touches only while the list shows | No error expected |

</intent-contract>

## Code Map

- `refs/attempt-keep/20261207-002551-383e-6.2-1` -- the first attempt at this plan, as reviewed: the eight files `git diff --name-only 5f273e8e39c3fe3999f1d2fe02fd94f479bc93f7 refs/attempt-keep/20261207-002551-383e-6.2-1` lists besides this plan. Its logic tests passed and it compiled; its simulator tests never ran. The Plan Change Log says what in it must change and what must stay.
- `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- `startingApps`, `myApps(in:)` (line 65), `cells(of:in:search:)`, `Cell`, `Sections`, `sections(in:search:)`, `Identifier`, `ListArea.searchIsOn`, `LauncherSheetLayout` (`cellFrame(at:sheetWidth:)`, `rows(for:)`, `iconSide`, `iconTop`). Add the saved list and the Edit-mode decisions here; keep every existing call compiling by giving new parameters defaults.
- `SidecarKit/Sources/SidecarKit/SoundShare.swift` -- `SettingsStore` (lines 5 to 10): the protocol `UserDefaults` already meets. Reuse it for the saved list, as `ShareSoundSetting` does.
- `SidecarKit/Tests/SidecarKitTests/AppLauncherTests.swift` -- story 1's tests; `DisplayChoiceTests.swift` line 10 shows a `TestStore`.
- `Phone/LauncherSheet.swift` -- `LauncherSheet`: `header(width:)` draws Edit disabled at 35% (lines 115 to 118) and Done calling `onClose`; `pill(...)`; `list(...)` and `section(...)` lay cells in rows of `HStack`s inside a `ScrollView`; `AppCellStyle` darkens and vibrates on press; `closeSwipe` is on the header and the messages only. `@State search` dies with the sheet, which is how a closing clears it.
- `Phone/PhoneApp.swift` -- `PhoneModel.init` clears saved settings under `SIDECAR_TEST_RESET` (lines 119 to 123), before anything reads them; `launcherApps` is the open sheet's list; `StreamScreen` builds `LauncherSheet(...)` at line 783 and removes it when `showsLauncher` turns false.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- launcher tests at lines 3057 to 3832, helpers at 5403 to 5507 (`showTheDeckForTheLauncher`, `openTheLauncher`, `closeTheLauncher`, `appsInTheLauncher`, `waitForApps`, `inReadingOrder`, `tapApp`). `appsInTheLauncher` takes every identifier that starts `myapp-` or `allapp-`, so it would count badges as apps. Line 3188 asserts Edit not enabled with the list showing. The restart pattern is at lines 451 to 456: `app.terminate()`, `app.launchEnvironment = mac.launchEnvironment` (no reset), `app.launch()`, `connect()`. `showTheDeckUprightForTheStrip`, `requireAXePointsMatchTheTests` and `FoldHelper.tap` are how the sizes test (line 3258) makes an exact-point tap.
- `PhoneSimTests/StandInMac.swift` -- `launcher` may be set again while connected, so "the next list leaves out Books" needs no new code: set a list without Books and open the sheet again. Change this file only if a test needs more.
- `AGENTS.md`, `.github/workflows/tests.yml` (comment at lines 86 to 113), `_bmad-output/test-artifacts/test-design/device-checklist.md` (line 5, the Launcher section at 182, steps end at 64) -- each says Edit is "off" and counts ten launcher tests, 56 in all.

## Tasks & Acceptance

**Execution:**
- [x] the eight files of the first attempt -- restore them with `git checkout refs/attempt-keep/20261207-002551-383e-6.2-1 -- <those paths>` (never this plan), then read every restored hunk against this plan and its Plan Change Log and change what does not meet them -- a head start, not a verdict.
- [x] `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- add the My Apps list (entries of a name and an optional path; which apps it shows for a Mac's list; remove, add, move; read from and save to a `SettingsStore`), the badge of each cell with its identifier, label and whether it is a button, the two hint lines and when one shows, when reorder is on, `ListArea.editIsOn`, and in `LauncherSheetLayout` the badge's frame and touch area in a cell, the dashed area's size, the place under a finger, what a touch on My Apps does in Edit mode (Design Notes, "One rule for a touch") and whether a tap on an app opens it -- the sheet decides nothing itself.
- [x] `SidecarKit/Tests/SidecarKitTests/AppLauncherTests.swift` -- one test or more for every matrix row, with the row's own inputs, and for the touch rule: a touch that begins on the icon's middle, inside the minus badge's square, in the strip of that square that lies on the cell above, and off every cell, each lifted at once and each moved 4 pt or more -- E06-REQ-16.
- [x] `Phone/PhoneApp.swift` -- `PhoneModel` reads the list after the test reset, publishes it, and offers remove, add and move that save at once; the reset also clears the list's key; `StreamScreen` hands the list and the three edits to the sheet.
- [x] `Phone/LauncherSheet.swift` -- Edit live with its "on" look and selected trait; Done ends Edit mode first; badges and the tick; cells that do nothing in Edit mode; drag to reorder inside My Apps with the picked-up look and the others sliding aside, the touch on My Apps handled by the one rule; the two hints; 0.2 s changes in Edit mode only, none with Reduce Motion -- EXPERIENCE.md, Edit mode and Reorder.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- four new `testLauncher…` tests covering the Acceptance Criteria; `appsInTheLauncher` leaves the three badge kinds out; line 3188 expects Edit enabled and not selected; the test that restarts the app waits until the stand-in Mac has seen the session end before it clears the stand-in's record -- E06-REQ-16.
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- make each sentence true: Edit mode and where its decisions live, fourteen launcher tests (60 in all) and what the four new ones cover, and two new hands-on steps, 65 and 66, for the story's Untested list. Say of the drag only what a test shows; what is compiled and has never run is called that.

**Acceptance Criteria** (each is checked by a `testLauncher…` simulator test against the stand-in Mac's twenty apps, where My Apps starts as Finder, Safari, Mail, Messages, Notes, Calendar, Photos):
- E06-REQ-02: WHILE the list shows outside Edit mode, `launcher-edit` shall be enabled and not selected.
- E06-REQ-02: WHEN the user taps `launcher-edit`, the phone app shall start Edit mode and `launcher-edit` shall report selected.
- E06-REQ-17, E06-REQ-15: WHILE Edit mode is on, the sheet shall show `myapp-remove-<name>` labelled "Remove <name> from My Apps" for each of the seven My Apps apps, `allapp-add-<name>` labelled "Add <name> to My Apps" for each of the thirteen All Apps apps not in My Apps, and `allapp-added-<name>` labelled "<name> is in My Apps" for the other seven, with each app cell's label still its name.
- E06-REQ-17: IF the user taps `allapp-added-Safari`, THEN the `myapp-*` cells shall stay the same seven in the same order.
- E06-REQ-03: IF AXe taps the centre of `myapp-Safari`'s icon in Edit mode, a point the test shows to lie outside `myapp-remove-Safari`'s frame, THEN the stand-in Mac shall record no open request, the sheet shall stay and My Apps shall be unchanged.
- E06-REQ-18: WHEN the user taps `myapp-remove-Notes`, `myapp-Notes` shall go and `allapp-add-Notes` shall take the place of `allapp-added-Notes`.
- E06-REQ-19: WHEN the user taps `allapp-add-Books`, `myapp-Books` shall be the last My Apps cell and `allapp-added-Books` shall take the place of `allapp-add-Books`.
- E06-REQ-20: WHEN `myapp-Photos` is pressed at a point of its icon that lies inside `myapp-remove-Photos`'s frame and dragged to the first My Apps cell, Photos shall be first with the other apps in their old order, and still in My Apps.
- E06-REQ-20: WHEN a finger that begins on the middle of a My Apps cell drags 120 pt straight up and lifts, `launcher-all-apps` shall be where it was before the drag, within 1 pt, and My Apps shall be unchanged. The test first shows that the same drag begun on an All Apps cell does move `launcher-all-apps`, and scrolls back.
- E06-REQ-20: IF the finger that drags `myapp-Mail` lifts over an All Apps cell, THEN Mail shall be in its old place.
- E06-REQ-20: WHILE the search field holds "a", a drag from `myapp-Safari` to another My Apps cell shall leave the order unchanged, also after the field is cleared.
- E06-REQ-07: WHILE Edit mode is on and the search field holds "calc", the sheet shall show only the apps whose names contain "calc", each with its badge.
- E06-REQ-21: WHEN the user taps `launcher-done` in Edit mode, the badges shall go, `launcher-edit` shall report not selected and the sheet shall stay open.
- E06-REQ-21: WHEN the user taps `launcher-edit` in Edit mode, the same shall hold.
- E06-REQ-11: WHEN the user taps `launcher-done` outside Edit mode, the sheet shall close.
- E06-REQ-11: WHEN the user swipes down from the grabber in Edit mode, the sheet shall close, and the next opening shall show no badge and the edited My Apps.
- E06-REQ-12: WHEN the test removes Notes, adds Books, drags Photos first, taps Done, terminates the app with the sheet still open and launches it again without the reset, My Apps shall read Photos, Finder, Safari, Mail, Messages, Calendar, Books from the `myapp-*` cells left to right.
- E06-REQ-12: IF the stand-in Mac's next list leaves out Books, THEN `myapp-Books` shall be absent with the other six in order; WHEN a later list holds Books again, `myapp-Books` shall be last again.
- E06-REQ-03: IF every My Apps app is removed in Edit mode, THEN `launcher-my-apps-empty` shall read "Tap + on an app below to add it here."; WHEN Done ends Edit mode, it shall read "Tap Edit to add apps here."
- E06-REQ-16: `grep -c "func testLauncher" PhoneSimTests/SimulatorCheckUITests.swift` shall give 14.

## Implementation Notes

- Two attempts. The first was reviewed and put back (Plan Change Log); the second restored its eight files from `refs/attempt-keep/20261207-002551-383e-6.2-1` and changed what the review found.
- The touch on My Apps in Edit mode is one rule, `LauncherSheetLayout.myAppsTouch`, with `myAppsMinus` for which minus a point is on. The clear view that carries it out (`ReorderSurface`) lies over the cells and over their minus badges; the badge buttons stay underneath for VoiceOver and for the strips of their touch squares that lie off every cell.
- Two functions beyond the tasks' list, both tested: `Sections.myAppsSlide` (My Apps' cells slide in Edit mode only) and `AppLauncher.tapOpensApp`.
- A touch that moved 4 pt and lifted with no move event in between is picked up and let go one main-queue turn later, so the sheet knows of the held app before the drop.
- The restart test waits up to 15 s for the stand-in Mac to record the old session's end before it clears the record. A killed app closes its connection, which `FramedConnection` reports as closed.
- `PhoneSimTests/StandInMac.swift`, `Wire.swift` and everything in `Host/` are unchanged. No note was left for a later ticket.
- Surprise: none in the logic. Nothing of Edit mode has run in a simulator: this Mac runs no simulator by the user's standing rule, and the four new tests run on GitHub.

## Plan Change Log

### 2026-12-07 — after review pass 1
- **Triggering findings:** a drag that began inside a minus badge's 44 × 44 square, which covers about a quarter of the icon, went to the badge button and scrolled the list or did nothing, where EXPERIENCE.md says a drag that starts on a My Apps app moves the app and does not scroll the list. This plan's Design Notes had said "(not its badge)". Also: no test showed that the list stands still under such a drag while `AGENTS.md` stated it as fact; My Apps' cells slid for 0.2 s outside Edit mode when the search narrowed them; two decisions sat in the sheet with no `SidecarKit` function (a tap on an app opening nothing in Edit mode, and when a touch picks an app up).
- **Amended:** Design Notes ("Badge place", the new "One rule for a touch", "Reorder", "My Apps' cells slide only in Edit mode"); Tasks (restore the first attempt, the touch rule and its tests, the restart test's wait, the wording of the three documents); Acceptance Criteria (the Photos drag begins under its minus badge; a drag straight up leaves the list where it was).
- **Known-bad state avoided:** badge buttons drawn over the drag surface in My Apps; an animation on My Apps' cells that runs outside Edit mode; `AGENTS.md` saying a touch on a My Apps app "never scrolls the list" with no test behind it; the restart test clearing the stand-in Mac's record before the old session's end is recorded, then asserting that no session ended.
- **KEEP:** everything else in `refs/attempt-keep/20261207-002551-383e-6.2-1`. In particular `MyApps` and `MyAppsSetting` (entries, path before name, hidden entries keeping their slots, saved by each edit) with their tests; `Badge`, `Sections.myAppsHint`, `reorderIsOn`, `ListArea.editIsOn`, `doneClosesSheet`; `badgeFrame`, `badgeTouchFrame`, `emptyFrame`, `cell(at:)`, `myAppsPlace(at:)`; `PhoneModel`'s three edits and the reset of the `myApps` key; in the sheet the Edit pill, All Apps left in rows, My Apps' cells placed one by one, `ReorderSurface` as a UIKit view whose press recognizer the list's pan must wait for, the held app's look and the dashed square; the four simulator tests and their helpers (`partsOfTheLauncher`, `waitForBadges`, `waitForMyApps`, `startEditing`, `drag`, `showInTheLauncher`); checklist steps 65 and 66.

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 5 findings — high 0, medium 2, low 2, false 1, maybe-false 0
- findings:
  - `[medium]` `[bad_plan]` A drag that begins on the top-left part of a My Apps icon goes to the minus badge's button, which is drawn over the drag surface, and scrolls the list instead of moving the app (E06-REQ-20) — real: in `Phone/LauncherSheet.swift` the badges had `zIndex` 2 over the surface's 1, and `badgeTouchFrame` covers x −2 to 42, y −13 to 31 of a cell whose icon spans 17.2 to 69.2 by 6 to 58. This plan's Design Notes said "(not its badge)", so the plan caused it. Amendment: Design Notes "One rule for a touch on My Apps", the touch-rule task and its tests, and the Photos drag beginning under its minus badge.
  - `[medium]` `[bad_plan]` `AGENTS.md` says a touch that begins on a My Apps app never scrolls the list, and no test shows it: the drags in the simulator tests run along one row or start with the list at its top — real: read in the attempt's tests; the "drop outside" criterion passed whether or not Mail was picked up. Amendment: a new criterion (a drag straight up leaves `launcher-all-apps` where it was, after the same drag on an All Apps cell is shown to move it) and the documents' task saying only what a test shows.
  - `[low]` `[bad_plan]` My Apps' cells slide for 0.2 s outside Edit mode when the search narrows them, where story 1's changed place at once — real: `.animation(isHeld ? nil : change, value: index)` ran in every mode. Amendment: Design Notes "My Apps' cells slide only in Edit mode" and the sheet's task.
  - `[low]` `[bad_plan]` Two decisions sit in the sheet with no `SidecarKit` function or test: a tap on an app opening nothing in Edit mode, and when a touch picks an app up — real: `if !isEditing { onOpen(…) }` and `ReorderSurface.Coordinator.pressed` held them, against this plan's "Always" line; a later change to either would have no logic test to fail. Amendment: the `AppLauncher.swift` task names both, and the tests' task lists the touches to try.
  - `[false]` `[reject]` The plan holds no record that verification ran: tasks unticked, Implementation Notes empty — names no defect in the code. Verification ran in this session before the review: `swift test` 458 passed, the three builds succeeded, the count was 14; ticks and the result are written at Finalize.
- the first attempt is kept as `refs/attempt-keep/20261207-002551-383e-6.2-1` (commit cb0359b); the code was put back to the baseline before the second attempt.

### 2026-12-07 — Review pass
- verdicts: 4 findings — high 0, medium 0, low 1, false 1, maybe-false 2
- findings:
  - `[maybe-false]` `[defer]` Every acceptance criterion rests on four simulator tests that have never run; three things cannot be confirmed by reading: a tap reaching a minus through the clear view over My Apps, the list standing still under a drag that begins on an app of My Apps, and the test runner tapping a minus under that view — could not tell: UIKit sends a touch to the topmost view that says the point is its own and the list's pan is made to wait for that view's recognizer, which is the usual behaviour, and nothing here ran it. What settles it: a GitHub run of `SimulatorCheck` passing the four Edit-mode tests, and checklist step 65. Deferred as high (unverified).
  - `[false]` `[reject]` The plan holds no logic-test result for the second attempt — names no defect in the code. `swift test` ran in this session on the second attempt: 460 tests, 0 failures, the two new ones (`testATouchOnMyAppsPicksTheAppUpOrTapsAMinus`, `testATapOnAnAppOpensItOnlyOutsideEditMode`) among them; the result is under Auto Run Result.
  - `[low]` `[reject]` Decisions still in the sheet: when a held app is put back, the order shown while an app is held, where the held app is drawn, the icon's place in a cell written out inline, and the pick-up-and-drop in one go — real as far as it goes: each spot calls a tested `SidecarKit` function (`myAppsPlace`, `moved`, `cellFrame`, `myAppsTouch`) or draws what it returns, and holds no threshold or wording of its own. Not worth fixing: a developer changing these lines changes drawing, and moving two-line compositions into `SidecarKit` adds public functions that decide nothing.
  - `[maybe-false]` `[defer]` Every finger movement during a drag works out the whole list again, about 300 views on a Mac with 154 apps — the recomputation is real (`held.location` → `sections(width:)` → sort and cells of All Apps); whether it shows as lag could not be told without the iPhone. What settles it: checklist step 65 against the real Mac's list. Deferred as medium (unverified).

## Design Notes

- **A saved entry is an app's name and, when the user added it, its path on the Mac.** The eight starting entries have a name only. For a Mac's list an entry shows the app at its path; failing that, the first app of its name, in the Mac's order, that no other entry shows. Paths are matched for every entry before names, so a name never takes an app another entry owns. This keeps one list working on two Macs (Safari sits at different paths) and keeps two apps named "Tool" apart.
- **Hidden entries keep their slots.** A move permutes only the entries that show; an entry the Mac lacks stays where it was. The first edit saves all eight starting entries with the edit applied, Google Chrome included on a Mac without it, so it appears in its place if that Mac gets it.
- **Saved form:** the entries as JSON `Data` under the settings key `myApps`. No value, or one that does not decode, is "never edited".
- **Badge place:** the mockup's `.bdg` is 22 × 22 at 9, −2 in an 86.4-pt cell: 8.2 left of and 8 above the icon's corner. Its touch area is 44 × 44 around the same centre. The centre of the icon is then about 1 pt outside that area both ways, which the AXe tap relies on. The badge is a sibling of the cell, not a child, so it is its own element with its own label and frame.
- **The tick** is an element with a label and no button trait and takes no touch.
- **One rule for a touch on My Apps while apps can be dragged** (a `SidecarKit` function with tests; the sheet only carries it out): a touch that begins on a cell of My Apps and moves 4 pt picks that cell's app up, wherever on the cell it began, the part under a minus badge's 44 × 44 square included. One that lifts before that is a tap: on the minus whose square holds the point where it began, which removes that app, and on nothing otherwise. So the minus keeps its 44 × 44 and a drag that starts on the icon's top-left quarter still moves the app instead of scrolling the list. The surface that takes these touches lies over My Apps' badges; the badge buttons stay underneath for VoiceOver and for the strip of a square that lies off every cell. While the search field holds text there is no surface and each minus is a plain button, as in All Apps.
- **Reorder:** the touch must win over the list's scrolling, and the list must not scroll while an app is held. While held, the cells are drawn in the order the drop would give (`move` on a copy), from `myAppsPlace`; with no place under the finger they are drawn in the old order and the drop changes nothing. Cells placed by `cellFrame` rather than in row stacks slide between rows; story 1's frames must not move by a point.
- **My Apps' cells slide only in Edit mode.** Outside it they change place at once, as story 1's did, also while the search narrows them.
- **Dashed area:** 605 × 72 with a 12-pt corner at 6 pt under the title, text 15 pt in the secondary colour; outside Edit mode the same text style, left-aligned at 16 pt.
- **Edit mode lives in the sheet's own state**, like the search text, so every way of closing ends it.
- **Test identifiers can collide** for an app literally named "remove-…", "add-…" or "added-…". None of the twenty is; left as it is.
- **Existing repetition** (`PhoneModel` clears per-session state in three places): My Apps is not per-session and joins none of them.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, the new My Apps tests among them.
- `xcodegen generate` -- expected: the project is written; `git status` shows no tracked `Info.plist` or entitlements file changed.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED (signed, as AGENTS.md requires; the app is not started).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator and runs no test).
- `grep -c "func testLauncher" PhoneSimTests/SimulatorCheckUITests.swift` -- expected: 14.

**Manual checks (if no CLI):**
- The four new simulator tests run only on GitHub. Until that run is read they are compiled, not passed: say so.
- Untested by anything, for the user to try (written into `device-checklist.md`): whether dragging feels smooth on the iPhone Duo, and that edits made against the real Mac's list survive a restart.

## Auto Run Result

- Status: built
- **Summary:** The launcher sheet's Edit button now works. In Edit mode each app in My Apps has a red minus that takes it out, each app in All Apps a green plus that adds it at the end or a grey tick when it is there already, and an app in My Apps is dragged to another place. A tap on an app opens nothing in Edit mode; Done, or Edit again, ends it with the sheet open. My Apps is one list for every Mac, saved on the phone with each edit and read back after a restart; an app the Mac does not list is hidden and keeps its place. An emptied My Apps says how to fill it.
- **Files changed:**
  - `SidecarKit/Sources/SidecarKit/AppLauncher.swift` -- the My Apps list (`MyApps`, `MyAppsSetting`), badges, hints, when dragging is on, and in `LauncherSheetLayout` the badge's place and touch area, the place under a finger and the one rule for a touch on My Apps.
  - `SidecarKit/Tests/SidecarKitTests/AppLauncherTests.swift` -- thirteen new logic tests: every matrix row, the touch rule and the tap rule.
  - `Phone/PhoneApp.swift` -- the phone's model reads, publishes and saves My Apps and hands the three edits to the sheet.
  - `Phone/LauncherSheet.swift` -- Edit mode: the Edit pill, badges, the clear view that takes touches on My Apps, the held app's look, the hints.
  - `PhoneSimTests/SimulatorCheckUITests.swift` -- four new simulator tests of Edit mode and their helpers; the header test expects Edit enabled.
  - `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- Edit mode described, fourteen launcher tests (60 in all), hands-on steps 65 and 66.
- **Review findings:** two passes of the quick review, nine findings in all.
  - Pass 1 (5 findings): four were this plan's fault and sent the code back for a second attempt (a drag that began under a minus badge scrolled the list; no test showed the list stands still; My Apps' cells slid outside Edit mode; two decisions sat in the sheet). One rejected: "the plan records no verification" names no defect in the code.
  - Pass 2 (4 findings): patches applied 0; deferred 2 (Edit mode's touches unproven until the simulator tests run, high unverified; the whole list worked out again on each finger movement, medium unverified); rejected 2 ("no logic-test result recorded for the second attempt": it ran, 460 passed; "decisions still in the sheet": each spot only calls a tested function or draws, and moving them adds functions that decide nothing).
- **Follow-up review recommendation:** false. Patched this pass: high 0, medium 0, low 0.
- **Verification performed** (on the second attempt, in this session):
  - `cd SidecarKit && swift test` -- 460 tests, 0 failures.
  - `xcodegen generate` -- project written; no tracked `Info.plist` or entitlements file changed.
  - `xcodebuild … -scheme SidecarHost -destination 'platform=macOS' build` -- BUILD SUCCEEDED (signed; the app was not started).
  - `xcodebuild … -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- BUILD SUCCEEDED.
  - `xcodebuild … -scheme SimulatorCheck … build-for-testing` -- TEST BUILD SUCCEEDED; no simulator was started and no simulator test ran.
  - `grep -c "func testLauncher" PhoneSimTests/SimulatorCheckUITests.swift` -- 14.
  - Matrix test audit: each of the nine matrix rows has a `SidecarKit` test that ran and passed.
- **Residual risks:**
  - The four simulator tests of Edit mode are compiled and have never run. Every acceptance criterion is checked only by them, so the criteria are UNVERIFIED until a GitHub run of `SimulatorCheck` passes them. No unfinished task remains.
  - Untested by anything: how dragging feels and looks on the iPhone Duo, and edits made against the real Mac's list surviving a restart (checklist steps 65 and 66).
  - The straight-up drag in the reorder test ends about 12 pt from the screen's edge with the simulator on its side; it could prove flaky.
  - `refs/attempt-keep/20261207-002551-383e-6.2-1` holds the first attempt. It is on no branch and can be removed with `git update-ref -d refs/attempt-keep/20261207-002551-383e-6.2-1`.
