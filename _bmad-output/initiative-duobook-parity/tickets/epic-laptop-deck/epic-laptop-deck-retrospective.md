---
epic: epic-laptop-deck
date: 2026-12-06
verdict: rejected
criteria: declared
headless: true
---

# Retrospective: the laptop deck has three layouts with all of DuoBook's buttons

**Verdict: rejected (not accepted yet).** All four stories are built, all 214 logic tests pass and the project-wide rules held. But the epic's own finish line needs GitHub's simulator check to pass, and on the final code it failed 11 of its 28 tests. Layouts B and C have never been measured on a screen, and the extra keys' tests on layout A failed. This is a machine verdict from an unattended run; the user can override it. One all-green simulator run on the final code is what would change it.

Words used below:

- **Logic tests**: the automatic tests of the sums and rules (`swift test`). They need no phone, simulator or Mac app.
- **Simulator check**: the automatic test that runs the phone app in a pretend iPhone Duo on GitHub's computers, against a pretend Mac. It is the only automatic proof of what the app draws and sends.
- **The loop**: the unattended builder (bmad-loop) that built the four stories, one session each.
- **Ledger**: the list of known unfinished points, [deferred-work.md](../../deferred-work.md) (entries DW-1 to DW-7).

## Epic summary

Epic: [epic-laptop-deck.md](epic-laptop-deck.md), the first epic of the DuoBook plan. Four stories, all finished; none is still at "built" and none is unfinished.

| Story | What it built | Status | Commits | Range read |
| --- | --- | --- | --- | --- |
| 1.1 [Type and point on layout A](tickets/story-type-and-point-on-layout-a.md) | Four-row keyboard, button row, Keyboard button, esc, tab, Emoji, More panel with the layout picker | done | `dce7f3a`, follow-up `a62ab2d`, confirm `f3ec8df` | `55f0676..8eb92a7` |
| 1.2 [Extra keys, Zoom pop-out, three-finger swipe](tickets/story-extra-keys-the-zoom-pop-out-and-the-three-finger-swipe-on-la.md) | Six extra keys, the Zoom pair, the swipe and its switch, volume keys on the Mac | done | `62d88e5` | `8eb92a7..a696f19` |
| 1.3 [Layout B](tickets/story-layout-b-buttons-beside-the-trackpad.md) | Two columns of five key-shaped buttons beside the trackpad | done | `49a1450` | `a696f19..722d78c` |
| 1.4 [Layout C](tickets/story-layout-c-icons-on-the-trackpad.md) | Icons on the trackpad and the rule for which touches press them | done | `8b5aeaa` | `722d78c..1512921` (end inferred: the branch tip) |

- **Ranges.** Each plan records the commit its build started from; all four are on this branch's history. Each range runs to the next plan's start. Each range has one merge and it was measured.
- **Story 1.1's range also holds work that is not this epic's**: three commits that only changed planning files for all epics (`7bbd83f`, `f1ee50d`, `8eb92a7`). The analysis reads code paths only.
- **Size of the change** on code paths (`git diff --shortstat 55f0676..1512921`): 33 files, 6,685 lines added, 328 removed. Three picture files were added; their size is not in those numbers.
- **Coverage report** (`tickets.py trace`): 36 requirements declared, 0 uncovered, 0 pointing at nothing; three project-wide rules declared (INV-1 to INV-3); no OKRs, as the epic file says; all four plans linked. Clean.

### Evidence read

| Evidence | State |
| --- | --- |
| Epic file, four story files, four plans, the epic's notes log | Read |
| Design summary [ux-epic-laptop-deck.md](ux-epic-laptop-deck/ux-epic-laptop-deck.md), [EXPERIENCE.md](ux-epic-laptop-deck/EXPERIENCE.md), [DESIGN.md](ux-epic-laptop-deck/DESIGN.md) | Read |
| Mockup pictures | Not opened, except layout B's preview in both places |
| The loop's journals and notices for both runs (`.bmad-loop/runs/20261205-203627-ee1b`, `.bmad-loop/runs/20261205-221503-76fe`) | Read |
| The loop's raw session transcripts (`logs/*.log` in those folders) | Exist, not read. Process lessons below come from the journals and the plans |
| GitHub runs and pull request 2 | Read with `gh` on 2026-12-06 |
| Previous retrospective | None: this is the first epic, and no retrospective file exists in the tree |
| Ledger [deferred-work.md](../../deferred-work.md) | Read |

## Behavior verification

Nothing was run on the user's Mac app, a simulator or a phone, by the project's rule. What was observed:

| Check | Result | Source |
| --- | --- | --- |
| Logic tests at the branch tip | 214 tests, 0 failures | `cd SidecarKit && swift test`, run for this retrospective |
| GitHub "Tests and compile checks" on the same code | Passed | [run 47619295917](https://github.com/Sallvainian/Sidecar-Mini/actions/runs/47619295917), commit `40cce1f`, whose files are identical to the branch tip (same tree `9df3b56`) |
| GitHub simulator check on story 1.1's code | Passed once, after failing twice | Runs [47606314755](https://github.com/Sallvainian/Sidecar-Mini/actions/runs/47606314755) and [47607233848](https://github.com/Sallvainian/Sidecar-Mini/actions/runs/47607233848) failed; [47610171824](https://github.com/Sallvainian/Sidecar-Mini/actions/runs/47610171824) passed. See finding V-2 |
| GitHub simulator check on stories 1.2 and 1.2+1.3 | Never finished: both runs were cancelled by the next push | Runs 47612808527 (`5ec751a`) and 47615954393 (`0c5315a`) |
| GitHub simulator check on the final code (all four stories, 28 tests) | **Failed**: 28 tests ran, 17 passed, 11 failed. See finding V-1 | [run 47619295917](https://github.com/Sallvainian/Sidecar-Mini/actions/runs/47619295917) |

**Not exercised by anything automatic** (from the four stories' "Untested: the user tries this himself" lists):

- The real Mac typing, clicking and moving its pointer from each layout.
- Emoji opening the Mac's emoji picker from the phone. If it does not, Emoji is meant to ship "off" (ledger DW-2).
- The Mac's volume going up and down. The Mac app's own code for this has never run ([VolumeKey.swift](../../../../SidecarKit/Sources/SidecarKit/VolumeKey.swift) line 13).
- A Mac app undoing, redoing, copying and pasting from the extra keys.
- The three-finger swipe (built, untested on purpose).
- The deck appearing from the real hinge, and every size on the real iPhone Duo screen.
- The vibration, Reduce Motion, and how keys, side buttons and icons feel.

## Findings

Each finding has its source and what to do with this instance: **fix** (becomes an action item), **defer** (tracked, not urgent) or **accept** (recorded so later reviews stop raising it).

### Proof and the automatic checks

| ID | Finding | Source | Do |
| --- | --- | --- | --- |
| V-1 (blocking) | The simulator check on the final code failed 11 of 28 tests. Each test stops at its first failure. **(a)** Three layout A extra-keys tests: after a tap on Extra keys, its keys did not appear within 5 seconds (`testEachExtraKeySendsItsOwnShortcutAndKeepsALatch`, `testExtraKeysOpenInTheDesktopSpaceAndClose`, `testExtraKeysStayOpenUntilTheAppRestarts`). These ran before any fold step. **(b)** The More panel test: the panel's title was higher than the bottom of the Mac picture ("the panel covers the picture", 334.7 against 279.2). **(c)** One layout C test: the Apps icon's element was 16.9 pt tall, not 44. **(d)** The fold test: AXe could not open the hinge ("did not reach 180° before the timeout"). **(e)** Five layout B and C tests stopped at their first step, because after (d) AXe refused every hinge command ("The hinge could not be read or set"). So layout B's and C's sizes, B's touch areas, C's rule for touches, and the Keyboard button swap in B and C have never been measured. The cause of (a) to (c) is not established. The numbers in (b) and (c) fit an app window 669 pt tall, the unfolded phone turned sideways, which is the short-deck case of finding C-1; that reading is UNVERIFIED. | [run 47619295917](https://github.com/Sallvainian/Sidecar-Mini/actions/runs/47619295917), job log; [SimulatorCheckUITests.swift](../../../../PhoneSimTests/SimulatorCheckUITests.swift) lines 394, 479, 1534, 2524; [FoldHelper.swift](../../../../PhoneSimTests/FoldHelper.swift) line 126 | Fix, blocking (A2) |
| V-2 | The hinge step is unreliable on GitHub, and the check has given two answers for the same code. "hinge open" failed in 3 of the 4 runs that reached the fold test and worked in 1. At `f3ec8df` the check failed 2 of 13 tests (the same "panel covers the picture" as V-1b, and no answer from AXe in 30 seconds); at `8eb92a7` it passed; between those two commits no code file changed, only planning files. | Runs 47606314755, 47607233848, 47619295917 (failed) and 47610171824 (passed); `git diff --stat f3ec8df 8eb92a7` on code paths is empty | Fix (A2) |
| V-10 | One hinge failure takes six tests with it. After the first failed hinge command AXe blocks further ones until a marker file is deleted, so every later test that starts by opening the hinge fails at once. The "put the hinge back" step that stories 1.3 and 1.4 added to their own tests cannot help, because it is itself a hinge command. | V-1 (d) and (e): the error text names the marker file; [SimulatorCheckUITests.swift](../../../../PhoneSimTests/SimulatorCheckUITests.swift) lines 739, 1153, 2546-2563 | Fix (A2) |
| V-3 | Stories 1.2, 1.3 and 1.4 were marked done before any simulator test of theirs had run. The loop then published them one push at a time, and each push cancelled the run before it, so no result exists for 1.2 alone or for 1.2 with 1.3. | Journal `ticket-mark` entries for 1.2 to 1.4; plans' "Not run: every simulator test"; [tests.yml](../../../../.github/workflows/tests.yml) lines 15-17 (a new push cancels the running check) | Accept this instance; lesson P-1 |
| V-4 | Story 1.2's unrun simulator tests and the untried volume code have no ledger entry, while layouts B and C have one each (DW-5, DW-6). Three of story 1.2's four simulator tests then failed on their first GitHub run (V-1a), with nothing in the ledger pointing at them. | Plan 1.2 line 25 (`deferred: []`) and its line "Not run: every simulator test" | Fix (A4) |
| V-5 | Story 1.1 asked for a follow-up: the simulator check should type "the quick brown fox" and see it arrive in order. It types "h", "i" and ⌘C. The full sentence exists only in the check that drives the user's Mac, which nothing may run. | Story 1.1 Notes, "Follow-up build pass", item 2; [SimulatorCheckUITests.swift](../../../../PhoneSimTests/SimulatorCheckUITests.swift) lines 145-154; [DeviceCheckUITests.swift](../../../../PhoneUITests/DeviceCheckUITests.swift) lines 83-86 | Fix (A5) |
| V-6 | Five simulator tests can pass when the thing they name is broken: the "this is layout B" helper is also true in layout C (lines 1903-1907); the "plain icon, no box" check accepts layout B's grey box (lines 2438-2469); the "Zoom pair closes on a change" steps all begin with a tap that already closes it (lines 706-723, 1109-1135, 1500-1513); nothing types after the keyboard is hidden and shown again in B and C; the fold test does not reopen the simulator if it fails part-way (lines 1611-1694). | Review pass, each re-read in [SimulatorCheckUITests.swift](../../../../PhoneSimTests/SimulatorCheckUITests.swift) | Fix (A5) |
| V-7 | Rules in the requirements that no test pins: the switch for the swipe surviving a restart; the 0.45 s repeat delay (tests accept 5 to 30 repeats in a second); the blue "on" colour in layout A; held tab, Redo and the volume keys; a slide-off in layout B; all six extra keys in layout B (only Undo is sent); the Zoom pair closing when the deck goes away. | Requirement-by-requirement pass; e.g. lines 298, 556, 1013-1018 of the simulator tests | Defer (A5 list) |
| V-8 | The simulator keeps 34 pt free at the bottom of the screen, the design assumed 16. The deck there is 18 pt shorter, so the trackpad heights and the spacing of B's and C's buttons measured on GitHub are not the design's numbers; the tests allow for it. The real phone's value is unknown. | Plan 1.1 line 172; epic file line 128 (assumption marked UNVERIFIED) | Accept; the user checks on the phone |
| V-9 | The GitHub job's limit of 60 minutes was reasoned from "B added six tests and C five". The count went 13, 17, 23, 28, so story 1.2's four are not in that sum. The tool that folds the simulator (AXe) is installed at whatever version is newest; only 2.2.0 was ever tried. | [tests.yml](../../../../.github/workflows/tests.yml) lines 71-74 and 92-93 | Fix (A2) |

### Code

Reviewed with three lenses (hunting for defects, edge cases, and gaps in proof), weighted to the seams between stories. One medium finding, the rest low. Confirmed by reading and arithmetic; none was seen on a screen.

| ID | Finding | Source | Do |
| --- | --- | --- | --- |
| C-1 (medium) | The More panel needs about 440 pt of height and does not scroll. With Laptop layout set to "On" and the phone turned sideways or folded shut, the deck is about 320 pt tall, so the swipe switch and "Connection and screen" are cut off. The floating "…" button is hidden there, so Laptop layout, edge margin and Disconnect can only be reached by the hidden three-finger tap. Story 1.1 hid the floating button; story 1.2 added the switch row that used the last spare space. | [MorePanel.swift](../../../../Phone/MorePanel.swift) lines 20-63 and 89; [PhoneApp.swift](../../../../Phone/PhoneApp.swift) lines 425-426, 474, 505-511 | Fix (A3) |
| C-2 | In layout A on a deck 434 pt wide (phone folded shut, Laptop layout "On"), the six extra keys share 14 pt, about 2 pt each. The button turns blue and shows nothing usable. | [DeckLayout.swift](../../../../SidecarKit/Sources/SidecarKit/DeckLayout.swift) lines 290-306 | Fix with C-1 (A3) |
| C-3 | On an iPhone narrower than the Duo, layout A's row cuts off More, the fallback floating button opens only the old controls, and the layout picker cannot be reached at all. | [PhoneApp.swift](../../../../Phone/PhoneApp.swift) lines 425-426, 474; plan 1.3 "Left as it is" | Defer; question Q4 |
| C-4 | A key-like button (esc, tab, Undo, Redo, volume) keeps repeating after the finger slides off it, until the finger lifts. In layouts B and C the extra keys lie on the trackpad, and in C so do esc and tab, so a drag that starts on Undo sends ⌘Z 25 times a second. The requirement says "while a finger stays on" the key; the design text says "while the finger stays down". | [DeckButtonRow.swift](../../../../Phone/DeckButtonRow.swift) lines 279-296 and 358-373 | Question Q2 |
| C-5 | A held volume key takes one volume step 25 times a second, so it reaches full or zero in about a second. Built as the design says. | Plan 1.2 line 47; [InputInjector.swift](../../../../Host/InputInjector.swift) lines 72-82 | Question Q3 |
| C-6 | Volume keys sent to a Mac app built before story 1.2 do nothing, and nothing says so: the number that triggers "update this Mac" stayed at 1. | [Wire.swift](../../../../SidecarKit/Sources/SidecarKit/Wire.swift) line 13; plan 1.2 line 46 | Accept; proposed decision record D-1 |
| C-7 | With the six keys and the Zoom pair both open in layout A, the pair covers the right 7.5 pt of volume up. Both sizes are the design's own. | Plan 1.2, Review Triage Log | Accept |
| C-8 | Older than this epic and copied into the new views: keys are tied to the connection that existed when the view was made. If a new connection replaces the old one in place, esc, tab and the extra keys may keep sending to the closed one. Plausible, not run. | [InputDeck.swift](../../../../Phone/InputDeck.swift) lines 163-175; [SideButtonDeck.swift](../../../../Phone/SideButtonDeck.swift) lines 115-122 | Defer |
| C-9 | The Emoji button draws a solid face; the approved pictures draw an outline. | Ledger DW-4 (the symbol is now at [DeckButtonRow.swift](../../../../Phone/DeckButtonRow.swift) line 493) | Defer (already in the ledger) |

Checked and found clean: no message code or layout changed; modifier keys behave the same in all three layouts (extra keys, Emoji and the swipe send only their own shortcut; esc and tab use and clear a latched modifier); repeat timers stop on lift, on cancel and when Extra keys closes; sliding off Keyboard, Emoji, Zoom, Extra keys or More cancels in A, B and C; story 1.2's state (Extra keys open, Zoom pair open, swipe setting) reaches layouts B and C; the Zoom pair closes on an outside touch in every layout.

### Shape of the code across the four sessions

No session saw the whole. Measured across the range:

| ID | Finding | Source | Do |
| --- | --- | --- | --- |
| S-1 | The simulator test file grew from 314 lines to 2,635 (792 after story 1.1, 1,092 after 1.2, 1,815 after 1.3). One class holds 76 functions. The longest function before the epic was 47 lines; now four exceed 100. The three per-layout size checkers share most of their lines (B and C: 67 identical of about 110), the "is this blue" check exists twice with different limits, and pictures are kept three different ways. Five more epics will add tests to this file. | `git show <commit>:PhoneSimTests/SimulatorCheckUITests.swift \| wc -l`; lines 1804-1879, 1929-2041, 2202-2332, 2108-2142, 2473-2485 | Fix before the next epic adds to it (A5) |
| S-2 | The view named for layout A's button row now draws all three layouts and decides "what is under this finger" three ways: in the view for A, in the shared package for B, in a separate rule for C. Names no longer say what things are: `DeckButtonRowView` draws B and C, `SideButtonDeck` hosts C, `DeckLayoutB.Frames` describes C. | [DeckButtonRow.swift](../../../../Phone/DeckButtonRow.swift) lines 28-374, 195-210; [DeckLayout.swift](../../../../SidecarKit/Sources/SidecarKit/DeckLayout.swift) lines 409-418, 543; [DeckTouchRule.swift](../../../../SidecarKit/Sources/SidecarKit/DeckTouchRule.swift) lines 43-57 | Defer (A6) |
| S-3 | Plan 1.1 says there is one source for the sizes, so the test and the screen cannot drift apart. Two views still work sizes out themselves: the trackpad view repeats the package's sums (its comment says so), and the keyboard view uses its own gap of 6 while the package's keyboard-row function is called only by tests. | Plan 1.1 Design Notes, "One geometry source"; [TrackpadView.swift](../../../../Phone/TrackpadView.swift) lines 79-96; [KeyboardView.swift](../../../../Phone/KeyboardView.swift) lines 64-93 | Defer (A6) |
| S-4 | The same code written more than once across stories: the two repeat timers (keyboard and button row, a choice plan 1.1 records); the frames for B and C (39 identical lines of 76); the Zoom pair's place three times; the SwiftUI wrapper for the buttons view twice; the mirrored B and C logic tests. | [DeckLayout.swift](../../../../SidecarKit/Sources/SidecarKit/DeckLayout.swift) lines 425-512 against 550-639, and 316-326, 496-506, 623-633; [KeyboardView.swift](../../../../Phone/KeyboardView.swift) lines 184-198 against [DeckButtonRow.swift](../../../../Phone/DeckButtonRow.swift) lines 358-373 | Defer (A6) |
| S-5 | The shared package is still pure logic: nothing in it uses the app's screen code. Two new circular links appeared between app files, only because the swipe setting's name lives on the app's main model while the layout setting's name lives in the package. | [PhoneApp.swift](../../../../Phone/PhoneApp.swift) line 59; [DeckLayout.swift](../../../../SidecarKit/Sources/SidecarKit/DeckLayout.swift) line 184 | Accept; tidy with A6 |
| S-6 | Branches that cannot run today, kept as switches for later: `isAvailable` is always true, `emojiIsWired` is always true, the Zoom pair's "wired" side. | [DeckLayout.swift](../../../../SidecarKit/Sources/SidecarKit/DeckLayout.swift) lines 22, 151, 203 | Accept |

### Specification against what was built

All 36 requirements have code. The three project-wide rules held: the message format file is unchanged and the version number is still 1 (`git diff 55f0676..1512921 -- SidecarKit/Sources/SidecarKit/Wire.swift` is empty); the private-interface header is unchanged; the only change to the Mac app is 21 lines that use public calls ([InputInjector.swift](../../../../Host/InputInjector.swift) lines 72-97). Every VoiceOver label and test identifier the design lists is set, except the desktop tiles', which belong to a later epic.

| ID | Divergence | Source | Do |
| --- | --- | --- | --- |
| R-1 | The epic decided that no test uses the user's Mac. The check that does is still in the repository and still documented as a normal way to verify: `AGENTS.md` lines 21 and 23 tell an agent to run `python3 DeviceCheck/run.py`, which types and clicks on the Mac, and `project.yml` lines 76-78 attach its test target to the phone app's test action. A debug-only switch in the Viewer that prints the Mac's key exists only for that check. | Epic file line 132; `AGENTS.md` lines 21, 23; `project.yml` lines 76-78 and 122-128; `Viewer/ViewerApp.swift` lines 8-24 (added in `a62ab2d`) | Fix (A1); question Q1 |
| R-2 | Story 1.1's plan ends with "a human confirmed these external actions", which include running the check on the real phone and seeing the GitHub job pass. The ledger says that check never ran (DW-1), the decision that removed it came one commit later, and the GitHub simulator job on the confirming commit failed. The confirmation was used to unblock the loop, not because the actions happened. | Plan 1.1 lines 278-288; ledger DW-1; `f3ec8df`; run 47607233848 | Fix the record (A4); lesson P-2 |
| R-3 | Ledger entries DW-1 and DW-2 still ask for a run on the real phone that the epic ruled out. Three entries point at lines that have moved (DW-3, DW-4, DW-5). | Ledger; epic file lines 131-132 | Fix (A4) |
| R-4 | Requirement 13 says "open the emoji picker on the Mac"; the code sends the shortcut ⌃⌘Space and no check shows the picker opens from the phone. Requirement 20 says "the Mac shall perform that key's action"; the tests show the phone sends the shortcut. | Epic file lines 55 and 62; ledger DW-2; [VolumeKey.swift](../../../../SidecarKit/Sources/SidecarKit/VolumeKey.swift) line 13 | Accept; on the user's try-it list |
| R-5 | Numbers and rules where the design text and the code differ: big trackpads are 353.5, 399.5 and 399.5 pt tall, the text says 354, 400, 400 (inside the 1 pt allowance); the Zoom pair sits 4 pt from the magnifier in B and 2 pt in C, inside the trackpad, where the text says it covers the right edge; on a shorter deck B's and C's buttons move closer, where the text says only the trackpad shrinks; the bottom button of each column in B takes touches in 44 × 45.9 pt, the text says 44 × 52; "zoom out is off while not magnified" where both are always off; two paragraphs still call B and C provisional. | [EXPERIENCE.md](ux-epic-laptop-deck/EXPERIENCE.md) lines 27, 51, 55, 88, 100, 108, 165, 170; plans 1.3 and 1.4, Design Notes and Review Triage Logs | Reconcile the text (A4) |
| R-6 | The hands-on checklist still says it needs "the real Mac, the real iPhone and a person" and to run the Mac-driving check first; it names steps A1 to A6 that are not in its tables; it calls the Keyboard button "third from the left", true only in layout A. `AGENTS.md`'s list of what the tests cover leaves out the layout C touch rule (ledger DW-7). | `_bmad-output/test-artifacts/test-design/device-checklist.md` lines 3-13, 58; `AGENTS.md` line 27 | Fix (A1, A4) |
| R-7 | Added without a requirement, all small: a test-only switch that clears four saved settings at launch (simulator builds only); the floating "…" staying on a deck under 420 pt wide; extra touch margins around keys and buttons; rules for decks smaller than the Duo's. | [PhoneApp.swift](../../../../Phone/PhoneApp.swift) lines 73-77, 425-426; plan 1.1 "After review" | Accept |

### How the run went

| ID | Finding | Source | Do |
| --- | --- | --- | --- |
| P-1 | "Done" did not mean "proven". The loop marked 1.2 to 1.4 done on logic tests and compile checks alone, because their only other check runs on GitHub and nothing had been pushed. | Journal for run `20261205-221503-76fe`; plans 1.2 to 1.4, "Not run" | Lesson (A7) |
| P-2 | Story 1.1's plan required a person with the real phone. The loop parked the story, and the three stories behind it were skipped; the run ended with nothing done. The stories were then rewritten twice (no real phone, then no use of the Mac at all) and 1.1 was confirmed by hand. | First run's notice file and journal (`story-awaiting-operator`, `ticket-skipped … behind-parked`); epic file lines 129-132 | Lesson, already applied as the Decision "no test uses the user's Mac" |
| P-3 | The second-opinion review never ran for any story. It runs only when the build session recommends it. Story 1.1 recommended it, after patching a high-severity finding (the Mac-driving check typed without permission), but parking the story skipped it. Stories 1.2 to 1.4 did not recommend it. The commit subjects say "implemented and reviewed": the review was each build session's own. | Loop policy (`trigger = "recommended"`); plan 1.1 line 261; journals: `review-skipped-awaiting-operator`, `review-not-recommended` | Lesson (A7) |
| P-4 | Story 1.2's first session was stopped mid-build with about 1,200 lines uncommitted, and its plan still told the builder to use the Mac. The ticket was rewritten in between. The second session noticed, kept the code, removed the two Mac-check steps and followed the new ticket. | Plan 1.2, Plan Change Log and "How this run went" | Accept: the safeguard worked |
| P-5 | Three of four stories went past the loop's spending cap per story (2,000,000 weighted tokens): 1.1 used 3,732,028, 1.3 used 3,073,947, 1.4 used 3,174,493. The cap is advisory. Story 1.1 covered 21 requirements. | Both runs' notice files | Lesson (A7) |
| P-6 | Story 1.1's first session crashed after two minutes; the retry completed. | First run's journal | Accept |

## Previous-retro follow-through

Nothing to follow through on: this is the first epic in the plan's order, and no retrospective file exists for any earlier epic (searched `_bmad-output` for `*retrospective*`).

## Action items

All are proposals. Nothing was changed by this retrospective: no code, ticket, plan, story or ledger entry.

| ID | What | Owner | Kind |
| --- | --- | --- | --- |
| A1 | Stop the Mac-driving check from being run by accident. Rewrite `AGENTS.md` lines 21 and 23 so they no longer present `DeviceCheck/run.py` as a way to verify, add the layout C touch rule to line 27, and either delete `DeviceCheck/`, `PhoneUITests/`, the `SidecarPhoneUITests` target in `project.yml` and the Viewer's key-printing switch, or mark them "never run" (question Q1). Findings R-1, R-6. | The user decides Q1; the developer applies | Remediation and spec reconciliation |
| A2 (blocks acceptance) | Get one all-green simulator run on the final code, and make the check trustworthy. First find out, from the pictures and logs GitHub kept for run 47619295917, why the extra keys did not appear in layout A, why the More panel sat over the picture and why a layout C icon was 16.9 pt tall: each is either a fault in the app or a test that met the phone in a posture it did not expect. Then make the hinge step dependable: find why "hinge open" fails on GitHub, clear AXe's block after a failed hinge command so one failure does not take five more tests with it, install a fixed version of AXe, and set the job's limit from the measured length of a full run. Findings V-1, V-2, V-9, V-10. | Developer (a story in the normal build loop) | Remediation |
| A3 | Make the More panel usable on a short deck (scroll it or shrink the pictures) and keep a visible way to "Connection and screen" when Laptop layout is "On" with the phone sideways or folded shut; give the extra keys a usable size or keep them closed on a narrow deck. Findings C-1, C-2. | Developer (a small story) | Remediation |
| A4 | Correct the records: the "Operator Confirmation" note in story 1.1's plan; ledger entries DW-1 and DW-2 (reword to "the user tries this" or close), the moved line references, and an entry for story 1.2's failing tests and untried volume code (V-4); the hands-on checklist; the design text's numbers in finding R-5. | Product owner (Sofia) with the user; the ledger through the loop's sweep | Spec reconciliation |
| A5 | Before the next epic adds tests: split the simulator test file by layout with shared helpers for measuring, blue detection and pictures; fix the five weak tests in V-6; add the "quick brown fox" typing row (V-5); add the missing rows in V-7 that are cheap. | Developer (a story) | Remediation |
| A6 | Before later epics wire Apps, Microphone, Displays, Zoom and the desktops into the buttons view: rename the views and types that now serve all layouts, use one slide-off rule, and have the trackpad and keyboard views take their sizes from the shared package. Findings S-2 to S-5. | Developer (a story); the architect if the split is contested | Remediation |
| A7 | Change how the loop finishes a story: keep a story at "built" until GitHub's simulator job has run on its code, or publish once per epic so runs are not cancelled; run the second-opinion review for every medium- or high-risk story and never drop a recommended one when a story is parked; split a story that covers about twenty requirements, or raise the cap knowingly. Findings P-1, P-3, P-5, V-3. | The user, in the loop's policy file, with the product owner for story size | Process |

Seven action items. A2 is the one that blocks acceptance. A1 protects the user's Mac and should not wait for it.

## Decision records

A headless run only proposes. None was written.

| ID | Decision | Where it comes from | Proposed file |
| --- | --- | --- | --- |
| D-1 | Volume keys travel as ordinary key messages (codes 72 and 73); the Mac app turns each key-down into one press-and-release of a real volume key and ignores the phone's key-up; no new message, version number unchanged. Why, from the plan: a plain key event leaves the volume alone, a new message was not needed, and a press left without its release would run the volume to an end if the connection dropped. Cost: an older Mac app ignores the keys silently. Governs INV-1, INV-2, INV-3 and requirement 20. | Plan 1.2, Implementation Notes and Plan Change Log; commit `62d88e5` | `Host/adr-volume-keys-travel-as-key-messages.md` |
| D-2 | In layouts B and C one view lies over the whole deck and takes only the touches that start on a button, icon, extra key or the open Zoom pair; iOS then keeps each touch with the view it started on. The choice of owner is a pure rule in the shared package. Layout A keeps its separate stacked views. Why, from the plans: the overlaps had to be settled with certainty and no simulator could be run to try the alternative. Governs requirements 8 and 9. | Plan 1.3 Design Notes ("Why one UIKit view for B"); plan 1.4 Design Notes ("Why the overlay again"); commits `49a1450`, `8b5aeaa` | `Phone/adr-one-view-over-the-deck-owns-button-touches.md` |
| D-3 | Simulator tests fold, turn, touch and photograph the simulator by asking a small helper on the Mac's loopback network to run AXe, instead of using private Apple interfaces; a test that cannot reach the helper fails, it does not skip. Why, from the plan and the epic's notes: remove private interfaces from the tests, and a picture taken by the test itself is black on this simulator. Cost: a dependency on an outside tool. | Plan 1.1 Design Notes ("Fold turn-taking") and Implementation Notes ("Screenshots"); epic file line 134; commit `dce7f3a` | `PhoneSimTests/adr-axe-helper-drives-the-simulator.md` |

Considered and not proposed: "no test uses the user's Mac" (a working rule for agents; it belongs in `AGENTS.md`, action A1); copying the repeat timers instead of sharing them, and measuring layout C's 12 pt to the touch area (both easy to reverse).

## Acceptance verdict

**Machine verdict: rejected.** Criteria: declared (the epic file's Requirements, Invariants and `Done when`). No human decision was taken in this headless run; a human decision overrides this verdict.

No story is unfinished, so nothing forces a rejection on that ground.

| `Done when` line | Met? | Evidence |
| --- | --- | --- |
| 1. Each layout has the design's sizes within 1 pt, measured by the GitHub simulator check; the "…" menu switches between them showing the previews | **No** | Logic tests for all three layouts pass (214 of 214). On GitHub, layout A's sizes passed on the flat screen with Laptop layout "On"; the size tests at the laptop angle for A, B and C all failed at the hinge step, so B and C were never measured (V-1). Picking B and picking C in the menu, and keeping the choice after a restart, passed. The simulator's deck is shorter than the design's (V-8) |
| 2. No "Trackpad" key; Emoji, esc and tab reach the stand-in Mac in the simulator check | **Partly** | The keyboard-rows test passed. esc, tab and Emoji passed in layouts A and B. Layout C's test stopped earlier, on the icon's height (V-1c) |
| 3. The Keyboard button swaps keyboard and big trackpad in every layout | **Layout A only** | A's test passed. B's and C's swap is checked inside their size tests, which failed at the hinge step |
| 4. The six extra keys reach the stand-in Mac in the simulator check | **No** | Layout A's three extra-keys tests failed (V-1a); layout C's failed at the hinge step; layout B's passed but sends only Undo (V-7) |
| 5. The swipe and its setting are built, untested on purpose | Yes | [TrackpadView.swift](../../../../Phone/TrackpadView.swift) lines 108-111, 170-202; [MorePanel.swift](../../../../Phone/MorePanel.swift) lines 36-39 |
| 6. The simulator check covers each layout, the picker and the extra keys | Yes | 28 test functions in the simulator test file; the GitHub job ran all 28 |
| 7. `swift test` and the simulator check pass every row; nothing tests on the user's Mac; each story lists what the user tries; no story needs a person | **No** | Logic tests pass; the simulator check failed 11 of 28 (V-1). Each story has its "Untested" list and is marked as needing no person. The Mac-driving check is unused by the stories but still documented as runnable (R-1) |

Project-wide rules: all three held (see "Specification against what was built").

**Why rejected.** Lines 1, 4 and 7 of `Done when` are not met and lines 2 and 3 are met only in part, all for one reason: the GitHub simulator check does not pass on the final code (finding V-1, blocking). The rule for this verdict is that an epic which fails its own criteria, with no human decision, is recorded as not accepted.

**What this does not say.** It does not say the layouts are broken. Six of the eleven failures are the test tool failing to move the simulator's hinge, not the app. The other five may be faults in the app or tests that met the phone in an unexpected posture; nobody has looked yet. The logic tests prove the sizes and the touch rules as sums.

**What would change it.** An all-green simulator run on the final code (action A2). The rest of the findings are tracked items that would then make the verdict accepted-with-open-items: C-1 and C-2 (A3), the records (A4), the tests (A5), the code shape (A6) and the loop's settings (A7). A1 stands apart: it is about keeping agents off the user's Mac and is worth doing first.

**Effect on the next epics.** In the plan, two later epics are gated on this one (display choice and the More menu), and four more build on its buttons (desktop strip, picture zoom, app launcher, dictation). Whether to start any of them before A2 is done is the user's call; they all add tests to the same simulator check.

## Open questions

- **Q1.** Should the Mac-driving check (`DeviceCheck/`, `PhoneUITests/`) be deleted, or kept but marked "never run"? Story 1.1's notes leave this to the lead. Deleting it removes the risk in R-1 for good; keeping it keeps code nothing proves.
- **Q2.** Should esc, tab, Undo, Redo and the volume keys stop repeating when the finger slides off them (finding C-4)? The requirement and the design text read differently.
- **Q3.** Is a held volume key that runs to full or zero in about a second what is wanted (finding C-5)?
- **Q4.** Must the deck work on iPhones narrower than the iPhone Duo (finding C-3)? If not, C-3 is accepted as it stands.
- Only the real devices can answer: does Emoji open the picker from the phone, does the Mac's volume move, and what is the real iPhone Duo's free space at the bottom of the screen.

## Assumptions

Choices made without the user in this headless run:

- **Epic.** `epic-laptop-deck` from the invocation matched the epic of that name in the active plan; its folder is this file's folder.
- **Unfinished stories.** None; nothing to proceed over.
- **End of the last range.** Story 1.4's range ends at the branch tip `1512921`, inferred: no later work exists on the branch.
- **Which GitHub results count.** The published branch `feat/laptop-deck` at `40cce1f` holds exactly the same files as the branch tip, so its GitHub results are read as results for this epic's final code.
- **Reviews were delegated.** The code review, the requirement-by-requirement pass and the structure pass ran as three sub-sessions; every finding that an action item rests on was re-read in the code or the run before it was listed.
- **Not read.** The loop's raw session transcripts and most mockup pictures.
- **Nothing on the Mac.** The only thing run locally was `swift test`. No simulator, Mac app build or device check was run, by the project's rule.
- **Machine verdict** rendered on the evidence alone, with no human decision: rejected, because the epic's `Done when` names a passing GitHub simulator check and the run on the final code failed. No unfinished story forced it.
- **Waited for GitHub.** The simulator run on the final code was still going when the analysis ended; this run waited for it to finish and read its log before setting the verdict.
- **Cause of five failures left open.** Whether V-1 (a) to (c) are faults in the app or in the tests was not decided here; the retrospective does not run the simulator.
- **Proposed, not applied:** action items A1 to A7 and decision records D-1 to D-3.
