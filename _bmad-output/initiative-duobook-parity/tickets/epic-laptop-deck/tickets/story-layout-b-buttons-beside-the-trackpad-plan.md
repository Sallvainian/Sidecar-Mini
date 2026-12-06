---
title: 'Layout B: buttons beside the trackpad'
type: feature
ticket: '3'
created: '2026-12-05'
status: done
baseline_revision: 'a696f19c7d90a430036cddd5bf81e41980355918'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/tickets/story-layout-b-buttons-beside-the-trackpad.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layouts-b-c.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png
  - _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
  - _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
warnings: [oversized]
deferred:
  - summary: >-
      Layout B's six simulator tests have been compiled and never run, so everything they alone prove about layout B is unverified until GitHub runs the simulator check.
    evidence: |-
      By the ticket's Decision of 2026-12-05 no simulator test runs on this Mac. Unproven until then: E01-REQ-10, -12, -13, -16, -17, -21, -24, -25, -27, -28, -29, -35 and the on-screen half of -06, -18, -19, -20, -23; that is all of Phone/SideButtonDeck.swift, the layout B path of Phone/DeckButtonRow.swift and the layout switch in Phone/InputDeck.swift. Three things the new tests rest on that reading cannot settle: whether AXe's tap points match the test's points once the simulator is turned (the test checks this first with a tap on key h); whether the test can read the picture AXe saves on the Mac's disk; whether that picture covers exactly the app's window. Settled by the first run of the job "Phone app in the iPhone Duo simulator" that includes this change: the six tests named testLayoutB… pass, and the older tests still do.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift:730
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E01-REQ-06, E01-REQ-10, E01-REQ-12, E01-REQ-13, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-20, E01-REQ-21, E01-REQ-23, E01-REQ-24, E01-REQ-25, E01-REQ-27, E01-REQ-28, E01-REQ-29, E01-REQ-35, E01-REQ-36

**Problem:** The More panel draws layout B "off", so the deck only ever shows layout A. Nothing places the ten buttons, the six extra keys, the desktops' room or the Zoom pair for a deck with the buttons beside the trackpad.

**Approach:** Add layout B's rectangles to SidecarKit beside layout A's and prove them with `swift test`. Draw B from them: the keyboard (198 pt, rows of 45) above a narrower trackpad with a column of five key-shaped buttons on each side, the extra keys and the Zoom pair on the trackpad. Make B selectable in the picker, keep C "off", and add simulator tests for B that GitHub runs.

## Boundaries & Constraints

**Always:**
- No new message; `Wire.swift`, `Wire.protocolVersion` and `Host/` stay untouched.
- Layout A looks and behaves exactly as now: its sizes, touch rules and every existing check. Where A's code is shared, A's path keeps its present sums.
- Unchanged: the keyboard's keys, layers and latches; the trackpad's gestures; story 2's rules for the extra keys (own shortcut only, a latch is kept) and for the Zoom pair (any touch outside closes it and still does its job); the More panel's other rows.
- Sizes from EXPERIENCE.md, "Sizes on the iPhone Duo" and "Touch Targets"; colours and shapes from DESIGN.md. EXPERIENCE.md wins over a mockup picture.
- `.main` queue and `MainActor.assumeIsolated` for every timer in `Phone/`.
- Run `xcodegen generate` after adding a source file; never hand-edit `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`.

**Never:**
- Nothing runs on the user's Mac beyond `swift test` and compile checks: no simulator boot or test run, no AXe command against a simulator, no `fold-helper.py`, no `DeviceCheck/run.py`, no launched app, no Mac app build.
- Story 1.4: layout C. Its picture stays "off"; no icon-on-trackpad code.
- epic-desktop-strip: the desktops' contents. Later epics: actions for Apps, Microphone, Displays, zoom out, zoom in.
- No change to `DeviceCheck/`, `PhoneUITests/`, `Phone/KeyboardView.swift`, `Phone/TrackpadView.swift` unless the build proves one is needed; say why in Implementation Notes if so.

## I/O & Edge-Case Matrix

Deck coordinates, origin at the deck's top-left. "Duo" is a 637 × 459.5 pt deck.

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01-REQ-06 | Parts, keys showing | Duo, layout B | No button row. Keyboard (0, 6, 637, 198), rows of 45 with 6-pt gaps. Bottom area y 212 to 459.5: left column x 0–44, trackpad (50, 212, 537, 247.5), right column x 593–637 | No error expected |
| E01-REQ-06 | Columns | Duo | Five 44 × 40 buttons per column, tops 212, 263.875, 315.75, 367.625, 419.5. Left: esc, tab, Apps, Microphone, Keyboard. Right: Emoji, Displays, Zoom, Extra keys, More. Each drawn as a key (radius 8, `key-function` colour) filling its 44 × 40 | No error expected |
| E01-REQ-06 | Touch areas | Duo | Each button's area is its column's 44 pt wide and reaches half-way into the gap to its neighbour; esc and Emoji reach 6 pt up into the 8-pt gap under the keyboard; Keyboard and More end at the deck's bottom. So 44 × 51.9 for the middle three | A touch in the area with a finger on no button's drawn key still counts for that button |
| E01-REQ-06, -18 | Shorter deck | 637 × 441.5 | Keyboard unchanged; buttons still 44 × 40, first at 212, last ending at the deck's bottom, gaps 7.375; trackpad (50, 212, 537, 229.5) | A bottom area under 200 pt: buttons share it evenly with no gaps. No negative size at 300 × 100 |
| E01-REQ-10 | Keys hidden | Duo, `deckMode` trackpad | Trackpad (50, 6, 537, 399.5); Click (50, 411.5, 265.5, 48) and Right-click (321.5, 411.5, 265.5, 48); every column button exactly where it was; Keyboard blue, selected, label "Show keyboard" | No error expected |
| E01-REQ-12 | esc, tab | ⌘ latched, touch `key-⇥` | tab down with ⌘ on touch, latch used up on lift; esc repeats when held, as in A | No error expected |
| E01-REQ-13 | Emoji | Lift from `deck-emoji` | Space down and up with ⌃⌘ only; "off" instead when `DeckButton.emojiIsWired` is false | No error expected |
| E01-REQ-16 | Unwired | Touch Apps, Microphone, Displays, zoom out, zoom in | 35% strength, no vibration, nothing sent, nothing opens | No error expected |
| E01-REQ-17 | On state | Keys hidden, Zoom pair open, extra keys showing, More panel open | That button's key is system blue (#0A84FF) and reports selected | No error expected |
| E01-REQ-18 | Desktop space | Extra keys closed | Empty room (58, trackpad top + 8, 521, 26), centred on the trackpad. A touch that starts in it is a trackpad touch: a tap clicks | Narrower trackpad: the room is the trackpad's width less 16 |
| E01-REQ-19, -20 | Extra keys | Tap `deck-extra` | Six 44 × 36 keys at x 171.5 + 50·n, 8 pt below the trackpad's top, in place of the desktop room; touch area 50 × 44 each; each sends its own shortcut as in A; second tap hides them | Room under 300 pt: the six places shrink evenly |
| E01-REQ-21 | Across layouts | Six keys showing, pick A, pick B | Shown in A's row, then on B's trackpad | No error expected |
| E01-REQ-23 | Zoom pair | Tap `deck-zoom` | 88 × 38 capsule at (501, 316.75): right edge 4 pt left of the magnifier, centred on it, over the trackpad's right edge; same place with the keys hidden | No error expected |
| E01-REQ-24 | Outside touch | Pair open, finger slides on the trackpad | Pair closes and the pointer moves arrive | No error expected |
| E01-REQ-25 | Layout change | Pair open, layout changes | Pair closed | No error expected |
| E01-REQ-27, -28, -29 | Picker | Open More; tap C; tap B; reopen; restart; tap A | C "off" and ignored; B: panel closes, deck in B; B has the outline and tick; still B after restart; A back and panel closed | Saved value not shown by this build ("c", unknown): layout A |
| E01-REQ-35 | Names | Layout B | Same identifiers and VoiceOver labels as A for the ten buttons, six keys and zoom pair; an element's frame is its drawn key | No error expected |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `DeckButton` (identifier, label, behaviour, `hasOnState`), `ExtraKey`, `ZoomButton`, `DeckLayoutChoice` (`isAvailable` is `self == .a`, line 193; `saved(_:)`), `DeckLayoutA` (`frames(deck:keyboardHidden:extraKeysOpen:)`, `ClickButtons`, `ZoomPair`, `keyboardRow(_:height:)` already takes a height, `keyGap`, `trackpadInset` 6, `clickButtonHeight` 48, `clickButtonGap` 6, `zoomPairSize`, `desktopsOnTrackpadInset` 8, `desktopsOnTrackpadHeight` 26). Reuse these from B; do not edit `DeckLayoutA`.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift` -- layout A's tests, the style to copy. `testSavedLayout` asserts `filter(\.isAvailable) == [.a]`.
- `Phone/DeckButtonRow.swift` -- `DeckButtonRowView`: one view that draws all ten buttons, the six extra keys and the Zoom capsule and tracks every touch (`target(at:)`, `touchesBegan/Moved/Ended`, `press` with the two repeat timers, `releaseExtraKeys`, `sawTouchDown` fed by the window-wide `TouchDownObserver`). `layoutSubviews` (99) places everything from `DeckLayoutA.frames`; `DeckButtonView.layoutSubviews` (352) and `ExtraKeyView.layoutSubviews` (421) draw A's shapes inside each place. This is the touch code B must reuse, not copy.
- `Phone/InputDeck.swift` -- `InputDeck.body`: a SwiftUI `ZStack` of three UIKit views placed from `DeckLayoutA.frames`; `onButtons`, `act`, `zoomPairOpen` (closed by `.onChange` of `mode` and of `extraKeysOpen`), `ModifierHolder`, the three representables. It never reads the saved layout.
- `Phone/KeyboardView.swift` -- `KeyboardUIView` sizes its rows from its own bounds less `touchMargin` (top 3, bottom 4), so a 198-pt keyboard gives rows of 45 with no change. Its `init` takes over `modifiers.onChange`.
- `Phone/TrackpadView.swift` -- `TrackpadUIView` insets its pad 6 pt from its own left and right edges and, with `showsButtons`, puts Click and Right-click 6 pt below. Given the frame x 44, width 549 it draws B's 537-pt pad and both click buttons between the columns with no change.
- `Phone/MorePanel.swift` -- `picture(_:)` already saves the choice and closes; `current` (18) folds an unavailable saved layout to A; `.disabled(!choice.isAvailable)`.
- `Phone/PhoneApp.swift` -- hosts `InputDeck` and the panel (439–457); `SIDECAR_TEST_RESET` already clears `deckLayout` (74). `rowFits` (425) keeps the floating … on a phone too narrow for A's row; leave it.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- helpers to reuse: `connect`, `chooseLaptopLayout`, `openControls`, `element`, `waitUntil`, `waitUntilGone`, `keys`, `keyDowns`, `inputMessages`, `clicks`, `trackpadMoves`, `keepScreenshot`, `unfoldWithTheFoldAcross`, `requireAppAngle`, `checkLayoutAFrames` (908, the model for B's: deck read from the screen, 15–35 pt kept under it, only the trackpad shorter). `testTheMorePanel` (415–422) taps `layout-b` expecting it "off". The restart pattern is at 359–364.
- `PhoneSimTests/fold-helper.py` (`axe_arguments`, 45) and `PhoneSimTests/FoldHelper.swift` -- one line in, one AXe command, one line back; `screenshot` answers with the picture's absolute path on the Mac. No `tap` yet. AXe 2.2.0: `axe tap -x <x> -y <y> --udid <UDID>`, points.
- Known from story 1: the iPhone Duo simulator keeps 34 pt under the deck, so the deck there is about 441.3 pt tall; a screenshot the test takes itself is black, AXe's is not.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- add `DeckLayoutB` with `leftColumn`, `rightColumn` and `frames(deck:keyboardHidden:extraKeysOpen:)` returning keyboard, `trackpadArea` (what the trackpad view fills), trackpad, click buttons, each button's drawn frame and touch area, `desktops` (nil while the keys show), each extra key's drawn frame and touch area, and the zoom pair; add `Frames.target(at:zoomPairOpen:)`, which says what a point in the deck is on (a button, an extra key, the open Zoom pair, or nothing, which leaves the touch to the trackpad or keyboard beneath); make B available (`isAvailable`: not C); add `DeckLayoutChoice.shown(_:)` (the saved layout, or A when it is not available) -- one tested source for the matrix.
- [x] `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift` -- B's frames for the Duo, keys hidden, the shorter deck, a too-small deck, touch areas, extra keys, zoom pair, `shown(_:)`, and `target(at:zoomPairOpen:)` for the points the story names (5 pt above and below esc's key give esc; the middle of the empty desktop room gives nothing; with the six keys showing the same point gives a key; a point on the open pair gives the pair and the same point gives nothing once it is closed); update the `isAvailable` assert to `[.a, .b]` -- story Verification row 1.
- [x] `Phone/DeckButtonRow.swift` -- let `DeckButtonRowView` be created for layout B: place its subviews from `DeckLayoutB.frames` over the whole deck, draw each button and extra key as a key filling its frame, find a touch's target with `DeckLayoutB.Frames.target(at:zoomPairOpen:)`, and answer `point(inside:with:)` true only on a target so every other touch falls through to the view beneath. Layout A's path keeps its present code -- reuse of the touch rules (E01-REQ-12 to -17, -19, -20, -23, -24).
- [x] `Phone/SideButtonDeck.swift` -- new: one UIKit view for layout B holding the keyboard (made when the keys show, removed when hidden), the trackpad and, on top, the buttons view, all placed from `DeckLayoutB.frames`; its SwiftUI wrapper; then `xcodegen generate` -- E01-REQ-06, -10, -18.
- [x] `Phone/InputDeck.swift` -- read the saved layout (`DeckLayoutChoice.shown`); show the new view for B and today's `ZStack` for A; close the Zoom pair when the layout changes -- E01-REQ-21, -25, -28.
- [x] `Phone/MorePanel.swift` -- use `DeckLayoutChoice.shown`; fix the comments that say only A is built -- E01-REQ-27.
- [x] `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` -- a `tap <x> <y>` line that runs `axe tap -x <x> -y <y>`, and `FoldHelper.tap(_:)` -- story rows on exact taps.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- `testTheMorePanel`: the "off and ignored" block moves from B to C. Six new tests, one per group of story rows: sizes at the laptop angle with keys hidden and the blue sample; exact AXe taps (touch areas, empty desktop space); the picker with restart; esc, tab, Emoji and the unwired buttons; extra keys in B and across layouts; the Zoom pair in B -- E01-REQ-36.
- [x] `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md`, `.github/workflows/tests.yml` (comments only) -- say the simulator check covers layouts A and B and that AXe also taps exact points.

**Acceptance Criteria:**
- E01-REQ-36: WHEN `cd SidecarKit && swift test` runs, the deck-layout tests shall prove every Duo number in the matrix exactly and the shorter deck's.
- E01-REQ-36: The simulator check shall hold a test for each story Verification row for layout B, each asserting through element frames, the stand-in Mac's messages or an AXe picture, and shall compile with `build-for-testing`.
- E01-REQ-06: WHEN the simulator test measures layout B at the laptop angle, it shall require each part within 1 pt of `DeckLayoutB.frames` for the deck it reads from the screen, and of the Duo numbers with only the trackpad and the columns' gaps shorter when the phone keeps more than 16 pt under the deck.
- E01-REQ-17: WHEN the simulator test hides the keys in B, it shall require the Keyboard key's place to read system blue in AXe's picture and not before the tap.
- E01-REQ-06: WHEN the helper is not running, a test that needs an AXe tap or picture shall fail, not skip.

## Implementation Notes

- **Built by one implementing subagent, then read line by line in the main session** against the diff from `a696f19`. The main session reflowed two comments (`PhoneSimTests/fold-helper.py`, `Phone/DeckButtonRow.swift`) and changed no code.
- **Files touched.** `SidecarKit/Sources/SidecarKit/DeckLayout.swift` (`DeckLayoutB`, `DeckTarget`, `DeckLayoutChoice.shown`, B available), `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift` (11 new tests), `Phone/DeckButtonRow.swift` (layout B path), `Phone/SideButtonDeck.swift` (new), `Phone/InputDeck.swift`, `Phone/MorePanel.swift`, `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` (`tap`), `PhoneSimTests/SimulatorCheckUITests.swift` (six new tests, `testTheMorePanel`'s "off" block moved to C), and one sentence or comment each in `AGENTS.md`, `device-checklist.md`, `.github/workflows/tests.yml`.
- **Not needed after all:** `Phone/KeyboardView.swift` and `Phone/TrackpadView.swift`, which the ticket listed "the build confirms". The keyboard sizes its rows from the 198 pt it is given, and the trackpad view draws the 537-pt pad and both click buttons from the 549-pt frame it is given. `Phone/PhoneApp.swift`, `Wire.swift`, `Host/`, `DeviceCheck/` and `PhoneUITests/` are untouched.
- **Layout A's code.** In `Phone/InputDeck.swift` A's three views moved, unchanged, into a function (`rowLayout`). In `Phone/DeckButtonRow.swift` A's sums are as before; its private `Target` type is now the shared `DeckTarget`, with the same three cases.
- **Blue sample.** Red may read up to 75 instead of 10, in case AXe saves the picture in the screen's wider colour range; green and blue stay near #0A84FF. The key's grey fails on blue either way.
- **AXe takes decimal points.** `axe tap -x 12.5 -y 20.25` against a made-up simulator ID parsed the numbers and stopped at "no simulator has that UDID". No simulator was touched.
- **Left as it is:** `rowFits` in `Phone/PhoneApp.swift` keeps the floating … on a phone too narrow for layout A's row, whatever the layout. In B on such a phone both the floating … and the More key would show. Both iPhone Duo screens are wide enough, so nothing changes there.
- **Matrix audit.** `swift test` ran and passed for the rows that are sums or rules: every Duo number, the shorter and the too-small deck, touch areas, the desktops' room, the six keys' places, the Zoom pair's place, what a touch is on (`testLayoutBTouchTargets`), which layouts are available and what a saved value draws, and the buttons' names and behaviours (story 1's tests). For the rest the covering test is a simulator test that compiles and has not run, by the ticket's own rule that GitHub runs them: keys drawn as keys and system blue (E01-REQ-06, -17), what reaches the stand-in Mac (-12, -13, -16, -20, -24), the six keys following the layout (-21), the pair closed after a layout change (-25), and picking, marking and keeping B (-27, -28, -29). The workflow's audit asks for every covering test to have run; that cannot be met on this Mac without breaking the ticket's Decision of 2026-12-05, so the run goes on and says so in its result.
- **E01-REQ-25 is not separately provable.** Any touch outside the open pair closes it, and that includes the tap on More that leads to a layout change. The line in `InputDeck` that closes the pair on a layout change is there; the simulator test can only show the pair is closed afterwards.

## Plan Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 5 findings — high 0, medium 0, low 3, false 1, maybe-false 1
- findings:
  - `[low]` `[reject]` The bottom button of each column (Keyboard, More) takes touches in 44 × 45.9 pt, not the 44 × 52 of EXPERIENCE.md's table; 44 × 43.7 on the simulator's shorter deck — confirmed at `SidecarKit/Sources/SidecarKit/DeckLayout.swift` (the last button's area ends at its drawn bottom edge, which is the deck's bottom). Not fixed: the missing 6 pt lie below the deck, in the margin the phone keeps free at the screen's bottom, where the deck's view takes no touches; reaching there means moving the deck's edge in `Phone/PhoneApp.swift` for every layout, not a correction here. The key itself is drawn 44 × 40 and its area reaches half-way up to the key above. Listed under residual risks.
  - `[maybe-false]` `[defer]` None of layout B's simulator tests has run, so the requirements they alone prove are unproven — whether any of them fails cannot be told on this Mac; the reviewer traced each against the app code and found no step that must fail. If one does, layout B is wrong where the user would see it: medium. Settled by the first GitHub simulator run with this change. Recorded under `deferred`.
  - `[low]` `[reject]` The local check that drives the user's Mac (`PhoneUITests/DeviceCheckUITests.swift:133`) assumes layout A and never clears the saved layout, so with B saved in that simulator its size and More-panel steps would report failures — confirmed: that file asserts `layout-a` is selected and sends no reset. Not fixed: nothing may run that check since the Decision of 2026-12-05, B is saved there only if a person picks it by hand (every simulator test starts from a reset), and the fix is new steps in a check that cannot be tried. Listed under residual risks.
  - `[low]` `[patch]` Two passages of the hands-on checklist described only layout A: "the '…' button at the right end of the row above the keyboard" and step 6's "a row of buttons, a four-row keyboard and a small trackpad" — confirmed at `_bmad-output/test-artifacts/test-design/device-checklist.md` lines 26 and 42. Fixed in the main session (a message to the implementing subagent would have been answered in the background, which this workflow forbids): both now say where the buttons are in layout A and in layout B.
  - `[false]` `[reject]` The staged copies of three files were behind the working folder, so a commit from the staged copies would miss reviewed text — the finalising step stages the whole working folder before it commits and then requires a clean tree, so no commit is made from those older copies.

## Design Notes

- **Why one UIKit view for B.** In B the extra keys and the Zoom pair lie on the trackpad, and the columns' touch areas reach 6 pt above the bottom area into the keyboard's margin. One buttons view over the whole deck that claims only its targets settles every overlap by UIKit's own hit-testing, which is certain. Stacking a see-through UIKit view over another in SwiftUI is not certain, and no simulator may be run here to find out. A keeps its SwiftUI stack.
- **Keep repeating or consolidate?** Consolidate: `DeckButtonRowView` gains a layout instead of B getting a third copy of the repeat timers and touch rules. `KeyboardUIView.press` stays its own copy, as story 1 decided.
- **What a touch is on is decided in SidecarKit.** No simulator test may run on this Mac, so the rule that picks a touch's target in B is a pure function `swift test` proves; the view only asks it. That covers the story's rows on touch areas, the empty desktop room, the extra keys' places and the Zoom pair locally. What stays for GitHub alone: drawing, the picker, the restart, and what reaches the stand-in Mac.
- **Frames versus touch areas.** In B an element's frame is the key as drawn (the story measures 44 × 40 and 44 × 36 from element frames), so the larger touch areas are separate rectangles from SidecarKit. In A the frame stays the whole place, as today.
- **Columns when the keys are hidden.** `keyboard-hidden.png` spreads the buttons up the whole side; its own caption, EXPERIENCE.md and the story (E01-REQ-10, "Columns stay") say they stay. They stay.
- **Zoom pair's place.** `popouts.html` puts the capsule at left 501, so its right edge is 4 pt short of the magnifier (589 against 593). Used as drawn, centred on the magnifier's middle.
- **Shorter deck.** EXPERIENCE.md: only the trackpad gives way. The columns stand beside it, so the buttons keep 44 × 40 and close up. On the simulator (about 441 pt) the gaps are about 7.3 pt, so the test's tap "5 pt below esc" is placed at `min(5, gap / 2 − 1)` below esc: 5 pt on the real design, still inside esc's half of the gap on the simulator.
- **AXe taps.** The test first AXe-taps the middle of `key-h` and expects h, so a mismatch between AXe's points and the test's frames fails with that message, not as a wrong touch area.
- **Blue sample.** The test loads AXe's PNG from the path the helper returns (a simulator process reads the Mac's files), draws it into an sRGB bitmap and samples a grid inside the Keyboard key's frame, away from the icon. The picture may be turned against the app, so the frame is mapped under each quarter turn and one must read mostly blue after the tap and not before.
- **Desktop room has no element.** The test ties it to the measured trackpad (8 pt in, 8 pt down, 521 wide on the Duo), taps its centre with AXe for one click, and measures the six keys that take its place.
- **Each fold test puts the hinge back** to "open" in a teardown block, so later tests start flat.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new layout B tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `git status --porcelain -- SidecarKit/Sources/SidecarKit/Wire.swift Host DeviceCheck PhoneUITests` -- expected: empty.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.
- `python3 -m py_compile PhoneSimTests/fold-helper.py` -- expected: no output.

**Limits:**
- Nothing uses the user's Mac or a phone (ticket Decision 2026-12-05). Never run a simulator test, boot or drive a simulator, run `axe` against one, start `fold-helper.py`, run `DeviceCheck/run.py` or `osascript`, launch a built app, or build the Mac app.
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run, and do not describe how layout B looks: nobody has seen it.

## Auto Run Result

Status: built

**Summary.** Layout B can now be picked in the More panel. It has no button row: the keyboard is taller (198 pt, rows of 45) and sits above a narrower trackpad with a column of five key-shaped buttons on each side (left: esc, tab, Apps, Microphone, Keyboard; right: Emoji, Displays, Zoom, Extra keys, More). The room for the desktops, the six extra keys and the Zoom pair are on the trackpad. The Keyboard key swaps the keys for the big trackpad with Click and Right-click between the columns, and the columns stay put. The choice is saved and survives a restart; layout C still shows "off". No message was added and nothing on the Mac changed.

**Nobody has seen layout B on a screen.** Its sizes and touch rules are proven by the logic tests. Everything about how it draws and behaves in the app waits for GitHub's simulator run.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` — layout B's sizes and places, the rule for what a touch lands on, layout B switched on, and one shared rule for which layout a saved value draws.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift` — 11 new tests for the above.
- `Phone/DeckButtonRow.swift` — the buttons view can now also draw layout B: keys in two columns, extra keys and the Zoom pair on the trackpad, taking only the touches that land on one of them.
- `Phone/SideButtonDeck.swift` (new) — layout B's deck: keyboard, trackpad and the buttons view in one piece.
- `Phone/InputDeck.swift` — shows layout A or B from the saved choice; closes the Zoom pair when the layout changes.
- `Phone/MorePanel.swift` — uses the shared rule; comments.
- `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` — a tap at an exact point, through AXe.
- `PhoneSimTests/SimulatorCheckUITests.swift` — six new simulator tests for layout B; the More panel test's "off and ignored" part now uses C.
- `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md`, `.github/workflows/tests.yml` (comments only) — the sentences this change made stale.

**Review.** One quick review, 5 findings: 1 patched (low), 1 deferred (unverified, medium if true), 3 rejected. Patched counts by verdict: high 0, medium 0, low 1. Rejected:
- Keyboard and More take touches in 44 × 45.9 pt, not 44 × 52: the missing strip is below the deck's bottom edge, and reaching it means moving that edge for every layout.
- The local check that drives the Mac assumes layout A: nothing may run that check, and it would only go wrong after a person picks B in that simulator.
- Staged copies behind the working folder: the commit is made from the whole working folder.

**Follow-up review recommended: false.** No high finding, and one low finding patched, in a document.

**Verification performed.**
- `cd SidecarKit && swift test` — 195 tests, 0 failures, before and after the review fix.
- `xcodegen generate` — no `Info.plist` or entitlements file changed.
- `Wire.swift`, `Host/`, `DeviceCheck/`, `PhoneUITests/` — identical to the committed files.
- Phone app compile — BUILD SUCCEEDED.
- Simulator tests compile (`build-for-testing`) — TEST BUILD SUCCEEDED.
- `python3 -m py_compile PhoneSimTests/fold-helper.py` — no output.
- Not run: every simulator test, the Mac app build (no file under `Host/` changed), anything on a simulator, the Mac or a phone.

**Residual risks.**
- Layout B's six simulator tests have never run. A failure shows first on GitHub; see `deferred`. The three shakiest points: AXe's tap points against the test's, reading AXe's picture from inside the test, and the picture's framing.
- The workflow's check that every row of the plan's table has a test that ran is not met for the rows only a simulator can show; `## Implementation Notes` lists them.
- With the keys hidden the columns stay in the lower part, as the ticket says. `keyboard-hidden.png` draws them spread up the whole side; its caption says they stay.
- The Zoom pair sits 4 pt left of the magnifier, as `popouts.html` draws it, not touching it as in layout A.
- On the simulator the deck is about 18 pt shorter than the design, so the column buttons sit about 7 pt apart, not 12, and the test's tap "5 pt below esc" lands about 2.7 pt below it there.
- Keyboard and More take touches 6 pt less far down than the design's table.
- `DeviceCheck/run.py` and `PhoneUITests/` still assume layout A.
- The six more tests, two of which fold the simulator, go into a GitHub job limited to 40 minutes; the limit was not changed.
- Untested, as the ticket lists: the real Mac receiving esc, tab, Emoji, the extra keys and the pointer from layout B; layout B's sizes on the real iPhone Duo; how the side buttons feel under a finger.
