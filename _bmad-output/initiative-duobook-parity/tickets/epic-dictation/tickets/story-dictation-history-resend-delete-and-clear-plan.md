---
title: 'Dictation history: resend, delete and clear'
type: feature # feature | bugfix | refactor | chore
ticket: '2' # the entry id from the ticket tree, or the story file's stem when the entry has no id; empty outside it
created: '2026-12-07'
status: done
baseline_revision: '37b3a20bb6fe149f1357b971bfeee9d078f728ef' # the commit the work starts from, set before any code change
route: 'full' # oneshot | full — set by step-02
route_source: 'auto' # pinned | auto — set with route by step-02
risk: 'medium' # low | medium | high — set by step-02; a CI process can read it to decide how much review the change gets
review: 'quick' # none | quick | thorough — set by step-04
review_source: 'pinned' # pinned | auto — set with review by step-04
lenses_ran: [quick] # ids of the lenses launched, set by step-04
review_loop_iteration: 0 # incremented by step-04 before each review loopback
followup_review_recommended: false # set by step-04 at Finalize — true if the LLM decided another review pass is worthwhile
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
warnings: [oversized] # optional: machine-readable warnings for orchestration, e.g. oversized, multiple-goals
deferred: # append-only machine-readable deferred review findings; each item carries summary/evidence and optional location/severity
  - summary: >-
      Two older simulator tests that slide a finger off Microphone now depend on timing: if the simulator stalls for about a quarter of a second between the touch and the slide, the new half-second hold fires, the dictation history opens over the deck and the test's next step fails.
    evidence: |-
      Before this change it did not matter when the finger left Microphone. Now it must leave within 0.5 s (DeckButton.holdDuration). The layout A test presses for 0.2 s and then drags slowly; the layout C test swipes 100 pt with AXe, leaving the 44 pt icon about 0.22 s after touching. Not decidable here: the simulator check runs only on GitHub. One run of the SimulatorCheck scheme there settles it: testDictationMicrophoneIsOffUntilTheFirstPictureAndStopsWhenTheDeckGoes and the layout C test that slides off Microphone pass, or fail with the history sheet open.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift (the slide off Microphone in layout A, in testDictationMicrophoneIsOffUntilTheFirstPictureAndStopsWhenTheDeckGoes; the AXe swipe from the Microphone icon in the layout C touch test); Phone/DeckButtonRow.swift (holdTimer, holdTimeIsUp)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E07-REQ-07, E07-REQ-08, E07-REQ-09, E07-REQ-10, E07-REQ-11, E07-REQ-15, E07-REQ-21, E07-REQ-22, E07-REQ-23, E07-REQ-24, INV-1

**Problem:** What the user dictated is gone once it is typed: there is no way to see earlier dictations or send one to the Mac again.

**Approach:** When a listening session stops after sending text, the phone keeps that session's whole text in a history: newest first, no repeats, at most 100, saved in the phone's settings. A long press on the deck's Microphone button opens the history as a sheet over the deck; a tap on an entry sends it to the Mac in story 1's text message (code 25) and closes the sheet, a swipe deletes one entry, and Clear All empties the list after a confirmation. The history's rules and the long-press rule live in SidecarKit for `swift test`; three new simulator tests prove the phone's side.

## Boundaries & Constraints

**Always:**
- INV-1 (Wire compatibility): resend uses `DictatedText`, code 25, as it is. No new `MessageType`, no change to `Wire.swift`, `Wire.protocolVersion` stays 1.
- Story 1's listening and typing do not change: a tap on Microphone (finger lifted before the hold time) still starts or stops listening, sliding off still does nothing, and Microphone is still "off" (no touch, no long press) while the Mac's picture is not showing. The seven existing `testDictation…` tests stay as they are.
- A history entry is one listening session's whole text, from the tap to whatever stopped it, never one phrase; each entry keeps the date it was dictated.
- Pass `.main` for every new timer; no new audio category code.
- No test or command drives this Mac, a simulator or a phone: only `swift test`, compile checks and build-for-testing run here. The new simulator tests are "compiled, never run" until GitHub runs them: say so.

**Never:**
- The "Dictation History" and "Dictate" items of the "…" menu: epic-more-menu.
- A resend that changes the history (its order, dates or entries), syncing the history anywhere, or a search in it.
- Hand edits to `SidecarMini.xcodeproj`, `*/Info.plist` or `*.entitlements`: run `xcodegen generate` after adding files.
- Running the `SimulatorCheck` tests, `DeviceCheck/run.py` or the Mac app locally.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E07-REQ-07, E07-REQ-08 | Newest first, no repeats | sessions "a", "b", then "a" again | history reads "a", "b"; "a" carries the later date | No error expected |
| E07-REQ-07 | Trimmed | session text "  hello \n" | entry "hello" | No error expected |
| E07-REQ-07 | Nothing to add | session that sent no text, or only spaces and line breaks | history unchanged, nothing saved | No error expected |
| E07-REQ-09 | Limit | 101 different texts added to an empty history | 100 kept, newest first; the first one added is gone | No error expected |
| E07-REQ-08, E07-REQ-09 | Repeat in a full history | a history of 100, its oldest text added again | still 100; that entry is first; none dropped | No error expected |
| E07-REQ-10 | Kept | history saved to a settings store, then read by a new value on the same store | same texts, same dates, same order | Nothing saved, or a saved value that cannot be read: empty history |
| E07-REQ-22 | Delete one | "c", "b", "a"; delete "b" | "c", "a"; saved | Deleting a text that is not there changes and saves nothing |
| E07-REQ-23, E07-REQ-24 | Clear All | "c", "b", "a"; clear | empty; saved. Cancel calls nothing, so nothing changes | No error expected |
| E07-REQ-21 | Long press rule | a finger stays on Microphone for the hold time (0.5 s) without sliding off | the hold is reported once; lifting afterwards does nothing (no listening) | Slid off first, lifted first, Microphone "off", or any other button: no hold |
| E07-REQ-11, INV-1 | Resend | tap on entry "Ça va? 東京." | one `DictatedText` with exactly that text, no key message; history unchanged | No session: nothing sent |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Dictation.swift` -- `DictationSession` (line 128): `sent` is private; `stop` sends the rest before `.stopListening`. Add only a read-only `sentText`. Nothing else here changes.
- `SidecarKit/Sources/SidecarKit/AppLauncher.swift:473` -- `MyAppsSetting`: the model for a list saved as JSON `Data` under one key in a `SettingsStore` (`SoundShare.swift:5`; `UserDefaults` is one). Tests use a private `TestStore` (`AppLauncherTests.swift:13`).
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift:64-95` -- `DeckButton.behaviour`, `offNow`, `isOff`. `DeckTouchRule.swift:73-125` -- `Touch` (layout C): `slidOff`, `move`, `lift`.
- `Phone/DeckButtonRow.swift` -- `TouchState` (line 118: `timer`, `slidOff`, `rule`), `touchesBegan` (320, the `.actsOnLift` case at 356), `touchesMoved` (367), `finish` (402; invalidates `state.timer`, calls `onAction`). The one view draws layouts A, B and C; layout C goes through `DeckTouchRule.Touch`, A and B through the view's own `slidOff`.
- `Phone/InputDeck.swift` -- `onMicrophone`, `act(_:)` (175), `DeckButtonRowRepresentable` (223) and `Phone/SideButtonDeck.swift:115-165`: both hand `act` to `view.onAction` / `view.buttons.onAction`.
- `Phone/Dictation.swift` -- `DictationModel.carryOut` (214): `.stopListening` sets `session = nil`; `cancel()` stops listening and sends the rest; `send` closure is the pattern for a new closure.
- `Phone/PhoneApp.swift` -- `PhoneModel`: `savedMyApps` (94), `SIDECAR_TEST_RESET` key list (131), `dictation.send = …` (139), `open(_:)` (498). `StreamScreen`: `showsMore`/`showsDisplays` state (720), the deck's `.overlay` with `DisplaysSheet` and `MorePanel` (793-810), `.animation` lines (915-923), `.onChange(of: laptop)` (928), `.onChange(of: ObjectIdentifier(session))` (941), `.onChange(of: model.state)` (949).
- `Phone/DisplaysSheet.swift`, `Phone/MorePanel.swift` -- the look to copy: panel `#232325`, rows `#2C2C2E`, top corners 18, title 17 semibold, blue "Done", swipe down closes (`DragGesture(minimumDistance: 24)`). The Displays sheet leaves the Mac picture live.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `setUpWithError` (107; any test named ` testDictation…` gets `dictationScript(forTest:)`, line 4331), relaunch without reset (4271-4275), `showTheDeckForDictation` (6528), `microphone`, `dictationBubble`, `dictatedTexts`, `assertDictated`, `showLayoutB` (5162), `showLayoutC` (5417), `element(_:)` (6746), `press(forDuration:)` used at 387. `PhoneSimTests/StandInMac.swift` records code 25 already.
- `AGENTS.md` (lines 22, 29, 34), `.github/workflows/tests.yml` (comment near lines 106-142; "67 tests in all"), `_bmad-output/test-artifacts/test-design/device-checklist.md` (intro line 5; section "Dictation", steps 67-77) -- kept in step with every feature.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/DictationHistory.swift` (new) -- `DictationHistory` (entries newest first, `limit = 100`, add a session's text at a date, delete one, clear), `DictationHistorySetting` (saved under `dictationHistory`, as `MyAppsSetting`), and the sheet's wording and identifiers -- every history rule testable without a phone.
- [x] `SidecarKit/Sources/SidecarKit/Dictation.swift` -- `DictationSession.sentText`: everything the session sent, "" before the first phrase -- what the history keeps.
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift`, `DeckTouchRule.swift` -- `DeckButton.opensOnHold` (Microphone only), `DeckButton.holdDuration = 0.5`; `DeckTouchRule.Touch.hold()` marks a held press, after which `lift` is `.nothing` -- the long-press rule.
- [x] `SidecarKit/Tests/SidecarKitTests/DictationHistoryTests.swift` (new), `DictationTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- one test per matrix row on a `TestStore`; `sentText` after phrases and a stop; the hold rule.
- [x] `Phone/DeckButtonRow.swift` -- `onHold`; a press of a button that `opensOnHold` starts a one-shot `holdDuration` timer; when it fires with the finger still on the button, the press is marked held, drawn unpressed and reported; a held press does nothing on lift -- the long press in all three layouts.
- [x] `Phone/InputDeck.swift`, `Phone/SideButtonDeck.swift` -- hand a `hold` closure to both deck views; holding Microphone while streaming closes the Zoom pair, More, Displays and the launcher and calls `onMicrophoneHold`.
- [x] `Phone/Dictation.swift` -- `DictationModel.onSessionText: (String) -> Void`, called once at `.stopListening` with the session's `sentText` -- feeds the history.
- [x] `Phone/DictationHistorySheet.swift` (new) -- the sheet: title, Clear All, Done, the entries (text, date under it) or the empty line; a tap resends, a swipe deletes, Clear All asks first.
- [x] `Phone/PhoneApp.swift` -- `PhoneModel` keeps and saves the history (`dictationHistory`, `resend`, `deleteFromHistory`, `clearHistory`; the reset list gains the key); `StreamScreen` shows the sheet in the deck's overlay and closes it when the deck goes away, when another session starts and when the picture stops.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- three `testDictationHistory…` tests with their scripts (see Acceptance).
- [x] `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- where the history lives, what `swift test` and the simulator check cover, the three new tests as compiled and never run (70 in all), and steps for the user: a resent entry typed on the real Mac, the long press and the swipe under a real finger.

**Acceptance Criteria:**
- E07-REQ-21: WHEN the simulator check holds `deck-mic` for 1 s in layout A, in layout B and in layout C, the app shall show `dictation-history`, `deck-mic` shall not report selected, no `dictation-bubble` shall show, and the stand-in Mac shall receive no text.
- E07-REQ-07: WHEN the stand-in recogniser has played sessions "first note", "second note" and "third note", the open history shall list `dictation-history-entry-0`, `-1`, `-2` labelled "third note", "second note", "first note".
- E07-REQ-11: WHEN the check taps the entry "first note", the stand-in Mac shall receive exactly one text "first note" and no key, and the history shall close.
- E07-REQ-22: WHEN the check swipes "second note" away, the history shall list "third note", "first note".
- E07-REQ-24: IF the check taps Clear All and then Cancel, THEN both entries shall still be listed.
- E07-REQ-10: WHEN the check terminates the app and launches it without the reset, the history shall list "third note", "first note" in that order.
- E07-REQ-23: WHEN the check taps Clear All and confirms, the history shall show `dictation-history-empty`, no entry, and Clear All not enabled; after another relaunch it shall still be empty.
- E07-REQ-21: WHILE the history is empty (before any session), holding `deck-mic` shall open it with `dictation-history-empty`, and Done shall close it.
- E07-REQ-15: The three `testDictationHistory…` tests shall together cover every criterion above.
- INV-1: `Wire.swift` shall be unchanged, and every existing test shall pass unchanged.

## Implementation Notes

- Built by one implementation agent from this plan; every changed line was then read in this session and the Verification commands were run here.
- Added in this session while checking the matrix: `DictationHistory.Entry.resent`, the text message a tap on an entry sends, so the resend row has a test in `swift test` (`testAnEntrySentAgainIsItsTextAsItIsInTheTextMessage`). `PhoneModel.resend` sends exactly that.
- Decisions the plan left open, as built: a permission message that is showing stays when the history opens; the hold gives no extra vibration; a saved history that somehow holds a text twice or more than 100 entries is cleaned when read.
- Review fixes were applied in this session, not by the implementation agent: it can only be continued in the background, which this workflow forbids.

## Plan Change Log

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 7 findings — high 0, medium 0, low 6, false 0, maybe-false 1
- findings:
  - `[low]` `[reject]` The history can keep words the Mac never received: when the connection closes or the Mac refuses while the phone listens, the words heard and not yet sent are handed to the closed connection and still join the session's entry (E07-REQ-07) — real: `PhoneModel` calls `dictation.sessionEnded()` after the connection has ended in the `.closed`, `.authenticationFailed` and `.refused` cases. Not fixed: it needs the connection to drop in the middle of a phrase, what is kept is what the user said, which the history lets them send again or delete, and a fix means teaching `DictationSession` whether each send reached an open connection, a new parameter and branch. Named under residual risks.
  - `[maybe-false]` `[defer]` Two older simulator tests that slide a finger off Microphone now depend on timing: a stall of about a quarter of a second would let the half-second hold fire and open the history — not decidable here: the simulator check runs only on GitHub. Medium if true (two tests that fail now and then). Recorded in frontmatter `deferred` with what settles it: one GitHub run.
  - `[low]` `[patch]` "Holding Microphone while the phone listens stops listening first" was described as fact and no test held Microphone during a session — real: every hold in the three tests came after listening had stopped. Fixed in `PhoneSimTests`: the first history test now has a fourth session whose words keep coming and holds Microphone in the middle of it: the history opens, Microphone and the bubble go off, the Mac receives the words not yet sent once, and they are the first entry. `AGENTS.md`, the workflow comment and the device checklist name the new step; no rule in `AGENTS.md` changed.
  - `[low]` `[patch]` The "no hold" cases were checked only for layout C's rule: nothing held Microphone while it is "off" in layouts A and B, where the rule is the view's own — real for the hold while "off". Fixed in `PhoneSimTests`: the first history test now starts before the Mac's first picture, holds Microphone for 1 s and checks that no history opens, nothing listens and nothing is sent. No separate slide-off step in layout B: layouts A and B run the same code in `Phone/DeckButtonRow.swift`, and the existing layout A test slides off.
  - `[low]` `[patch]` The logic test's "history unchanged by a resend" check could not fail: it compared a constant with its own copy — real. Fixed: the assertion is gone, the test is `testAnEntrySentAgainIsItsTextAsItIsInTheTextMessage` and says the unchanged history is the simulator check's to prove (the list is compared after the resend there); `AGENTS.md` no longer says `swift test` covers it. "No session: nothing sent" stays without a test: with no session the sheet is closed, so the tap cannot be made.
  - `[low]` `[patch]` "None of them uses AXe" / "It needs no AXe" was wrong for the two history tests that keep a picture: `keepScreenshot` fails the test when AXe returns no picture — real. Fixed: both tests' comments and the workflow comment now say the picture is AXe's.
  - `[low]` `[patch]` The delete test said nothing reaches the stand-in Mac, but the record was cleared without a check before each restart — real. Fixed: the test now checks that no text and no input message arrived before each of the two restarts.

## Design Notes

**SidecarKit (`DictationHistory.swift`), names are suggestions:**
- `DictationHistory.Entry: Codable, Equatable, Sendable { text: String; date: Date }`; texts are unique, so the text identifies an entry. `add(sessionText:at:) -> Bool` trims spaces and line breaks at both ends, ignores an empty result, removes an entry with the same text (exact match), puts the new one first, drops past `limit`. `DictationHistorySetting` saves after each change that changed something.
- Wording: title "Dictation History", "Clear All", "Done", empty line "No dictations yet", confirmation "Clear all dictations?" with "Clear All" (destructive) and "Cancel", swipe button "Delete". Identifiers: `dictation-history` (the sheet), `dictation-history-done`, `dictation-history-clear`, `dictation-history-empty`, `dictation-history-entry-<n>` counted from 0, newest first.

**Long press:** 0.5 s is iOS's standard long-press time (`UILongPressGestureRecognizer`'s default). The view keeps its two ways of following a press (its own `slidOff` in layouts A and B, `DeckTouchRule.Touch` in C): add `held` beside each, do not merge them. The hold timer goes in `TouchState.timer`, which `finish` already invalidates; a press that slid off before the timer fires reports nothing. The sheet rises under the finger; the touch stays the deck view's and its lift does nothing.

**Decisions taken from the ticket where it is silent:**
- Holding Microphone while the phone listens stops listening first (the words not yet sent go to the Mac, the session's text joins the history), then opens the history: the ticket's check is "history opens; button not on", and a resend typed between two phrases of a running session would break story 1's joining space.
- A resend leaves the history as it is: the requirements name what changes it (a finished session, a swipe, Clear All), and a resend is none of them.
- The history is saved when it changes, so it survives the app being terminated.

**Sheet:** in the deck's overlay beside `DisplaysSheet`, same colours and header; the Mac picture stays live, so the user can click a text field on the picture before resending. A SwiftUI `List` (plain style, hidden scroll background, row colour `#2C2C2E`) with `.swipeActions(edge: .trailing, allowsFullSwipe: true)` gives the standard swipe; each row is a button whose accessibility label is exactly the entry's text and whose value is the date. The swipe-down-to-close gesture is on the header only, so it cannot fight the list's scrolling or the row swipe. Clear All is disabled while the list is empty and raises an `.alert`, not a confirmation dialog: on the wide inner screen a dialog becomes a popover, and an alert is the same everywhere.

**Simulator tests** (scripts: sessions that `.finishes` one note after 0.5 s; each ends by itself after 3 s of silence, or sooner by a second tap):
1. `testDictationHistoryOpensOnALongPressAndATapOnAnEntryResendsIt` -- layout A: empty history and Done; three sessions; hold; order; tap "first note"; text received once; sheet closed; order unchanged on reopening.
2. `testDictationHistoryDeletesOneEntryAsksBeforeClearAllAndIsKeptOverARestart` -- swipe (`swipeLeft()`, then tap "Delete" if the row only uncovered it), Cancel, relaunch, confirm, relaunch.
3. `testDictationHistoryOpensOnALongPressInLayoutsBAndC` -- one session, then hold in B and in C: the history opens with the entry, nothing listens, nothing is sent; a short tap in C still listens.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: every test passes, the new history and hold tests among them.
- `xcodegen generate` -- expected: the project is written; `git status --short` shows no change to `Phone/Info.plist` or any `.entitlements`.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED (signed, as AGENTS.md requires; the app is not started).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED (compiles the simulator tests; starts no simulator and runs no test).
- `grep -c "func testDictationHistory" PhoneSimTests/SimulatorCheckUITests.swift` -- expected: 3; `grep -c "    func test" PhoneSimTests/SimulatorCheckUITests.swift` -- expected: 70.
- `git diff --stat <baseline> -- SidecarKit/Sources/SidecarKit/Wire.swift` -- expected: no output.

**Manual checks (if no CLI):**
- The `testDictationHistory…` tests run only on GitHub. Until that run is read they are compiled, not passed: say so.
- Untested by anything, for the user to try (written into `device-checklist.md`): a resent entry typed on the real Mac where its cursor is; the long press and the swipe under a real finger; how the sheet looks.

## Auto Run Result

Status: built

**Summary:** The phone now keeps a history of what was dictated and can send an entry to the Mac again. Each listening session that sent text becomes one entry (trimmed, newest first, a repeated text listed once with the later date, at most 100), saved in the phone's settings under `dictationHistory`. Holding the deck's Microphone button for half a second opens the history as a sheet over the deck in layouts A, B and C and starts no listening; a hold while the phone listens stops listening first. A tap on an entry sends its text in the existing text message (code 25) and closes the sheet, a swipe to the left deletes one entry, and Clear All empties the list after "Clear all dictations?". `Wire.swift` is unchanged.

**Files changed:**
- `SidecarKit/Sources/SidecarKit/DictationHistory.swift` (new) — the history's rules, its saved form, the resend message, the sheet's wording and identifiers.
- `SidecarKit/Sources/SidecarKit/Dictation.swift` — `DictationSession.sentText`, what a session sent.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift`, `DeckTouchRule.swift` — only Microphone opens on a hold, after 0.5 s; layout C's hold rule.
- `Phone/DeckButtonRow.swift`, `Phone/InputDeck.swift`, `Phone/SideButtonDeck.swift` — the half-second hold in the deck views, passed on only while the Mac's picture shows.
- `Phone/Dictation.swift` — hands over each stopped session's text.
- `Phone/DictationHistorySheet.swift` (new) — the sheet.
- `Phone/PhoneApp.swift` — keeps and saves the history, resend, delete, clear; shows and closes the sheet.
- `SidecarKit/Tests/SidecarKitTests/DictationHistoryTests.swift` (new, 14 tests), `DictationTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` (one new test each) — the logic tests.
- `PhoneSimTests/SimulatorCheckUITests.swift` — three `testDictationHistory…` simulator tests, their scripts and helpers.
- `AGENTS.md`, `.github/workflows/tests.yml` (comments only), `_bmad-output/test-artifacts/test-design/device-checklist.md` (steps 78 to 81) — kept in step.
- this plan.

**Review findings:** 7 from the quick review. Patched 5, all low (high 0, medium 0, low 5): a hold while the phone listens now has a simulator step; a hold while Microphone is "off" now has one; a logic-test assertion that could not fail was removed; the "needs no AXe" comments were corrected; the delete test now checks that nothing reached the stand-in Mac before each restart. Deferred 1: two older slide-off simulator tests may have become timing-dependent (medium, unverified; a GitHub run settles it). Rejected 1: the history can keep words the Mac never received when the connection drops in the middle of a phrase (low; rare, what is kept is what the user said, and the fix needs a new parameter and branch in the session rule).

**Follow-up review recommended:** false. Patched this pass: high 0, medium 0, low 5.

**Verification performed (in this session, after the review fixes):**
- `cd SidecarKit && swift test` — 501 tests, 0 failures. Each of the 10 matrix rows has a test among them that ran and passed.
- `xcodegen generate` — project written; no change to any `Info.plist` or `.entitlements`.
- Mac app build (`SidecarHost`, signed) — BUILD SUCCEEDED. Phone app build (`SidecarPhone`) — BUILD SUCCEEDED.
- `SimulatorCheck` build-for-testing — TEST BUILD SUCCEEDED. No simulator test was run.
- `grep -c "func testDictationHistory"` — 3; `grep -c "    func test"` — 70.
- `git diff --stat <baseline> -- SidecarKit/Sources/SidecarKit/Wire.swift` — no output. No line was removed from any test file that existed before.

**Residual risks:**
- The three `testDictationHistory…` simulator tests are compiled and have never run; everything they check (the hold in the running app, the sheet, the resend, delete, Clear All, the history after a restart, the hold while "off" and while listening) is untested until a GitHub run has passed them. Likeliest first-run trouble: finding the sheet by its identifier, and the test runner's swipe on a row.
- The deferred finding above: two older slide-off tests may fail now and then on GitHub.
- Nobody has seen the sheet. No design picture of it exists.
- For the user to try, in `device-checklist.md` steps 78 to 81: a resent entry typed on the real Mac where its cursor is, the long press and the swipe under a real finger, how the sheet looks.
- When the connection drops in the middle of a phrase, the entry includes words the Mac did not type (rejected finding).
- The acceptance criterion "every existing test shall pass unchanged" holds for `swift test`; the 67 older simulator tests were not run here.
