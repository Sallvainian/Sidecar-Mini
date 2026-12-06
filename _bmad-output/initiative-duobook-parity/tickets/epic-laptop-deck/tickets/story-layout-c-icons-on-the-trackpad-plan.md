---
title: 'Layout C: icons on the trackpad'
type: feature
ticket: '4'
created: '2026-12-06'
status: done
baseline_revision: '722d78c5c0307cf252953ada5ee62c67a1661243'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/tickets/story-layout-c-icons-on-the-trackpad.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layouts-b-c.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png
  - _bmad-output/initiative-duobook-parity/mockups/layout-c-options.png
  - _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
  - _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
warnings: [oversized]
deferred:
  - summary: >-
      Layout C's five simulator tests have been compiled and never run, so everything they alone prove about layout C is unverified until GitHub runs the simulator check.
    evidence: |-
      By the ticket's Decision of 2026-12-05 no simulator test runs on this Mac. Unproven until then: how the icons are drawn and coloured (E01-REQ-07, -17), what reaches the stand-in Mac for a touch on an icon, on an off icon and on the trackpad (-08, -09, -16, -18, -24), the big trackpad swap (-10), the six keys and the Zoom pair on screen (-19, -23), picking, marking and keeping C (-27, -28, -29), labels and element frames (-35); that is the layout C path of Phone/DeckButtonRow.swift, Phone/SideButtonDeck.swift and Phone/InputDeck.swift. The rule that a touch which starts on the trackpad presses nothing it slides over rests on UIKit sending a touch to the view it started on; swift test cannot show that, only the simulator test can. The tests also rest on things reading cannot settle: the three already listed for layout B (AXe's points against the test's, reading AXe's picture from inside the test, the picture's framing), that AXe's one-second swipe is taken as a trackpad slide, that AXe's two-finger tap is taken as one right-click, and that UIKit scales each symbol into its 23-pt picture. Settled by the first run of the job "Phone app in the iPhone Duo simulator" that includes this change: the five tests named testLayoutC… pass, and the older tests still do.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift:1150
    severity: medium (unverified)
  - summary: >-
      AGENTS.md's "Tests cover" sentence does not mention the new touch rule for layout C.
    evidence: |-
      AGENTS.md line 27 lists "the laptop deck's sizes, buttons and extra keys (DeckLayout.swift)". This change adds SidecarKit/Sources/SidecarKit/DeckTouchRule.swift with 11 logic tests and edited only the simulator-check sentence on line 22. The workflow defers any review fix that edits an agent instruction file. Fix: add "the rule for which touches press an icon in layout C (DeckTouchRule.swift)" to that list.
    location: >-
      AGENTS.md:27
    severity: low
---

<intent-contract>

## Intent

**Traces:** E01-REQ-07, E01-REQ-08, E01-REQ-09, E01-REQ-10, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-23, E01-REQ-24, E01-REQ-27, E01-REQ-28, E01-REQ-29, E01-REQ-35, E01-REQ-36

**Problem:** The More panel draws layout C "off", so the deck never shows it. Nothing places the ten buttons as plain icons on a full-width trackpad, and no rule says which touches on that trackpad press an icon and which stay the trackpad's.

**Approach:** Add layout C's rectangles and its touch rule to SidecarKit and prove both with `swift test`. Draw C with the views layout B already uses: the keyboard (202 pt, rows of 46) above a 625-pt trackpad, with the buttons view on top drawing ten plain icons and taking only the touches that start on one. Make C selectable, and add simulator tests for C that GitHub runs.

## Boundaries & Constraints

**Always:**
- No new message; `Wire.swift`, `Wire.protocolVersion` and `Host/` stay untouched (the story binds no invariant).
- Layouts A and B look and behave exactly as now. Where their code is shared, their paths keep their present sums. Their checks change only where they assert that C is "off".
- Unchanged: the keyboard's keys, layers and latches; the trackpad's gestures (move, tap, two-finger tap, two-finger scroll, tap-then-drag); story 2's rules for the extra keys and the Zoom pair; the More panel's other rows.
- Sizes from EXPERIENCE.md, "Sizes on the iPhone Duo" and "Touch Targets"; colours and shapes from DESIGN.md. EXPERIENCE.md wins over a mockup picture, and the story's Decisions win over both.
- `.main` queue and `MainActor.assumeIsolated` for every timer in `Phone/`.
- Run `xcodegen generate` before the compile checks; never hand-edit `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`.

**Never:**
- Nothing runs on the user's Mac beyond `swift test` and compile checks: no simulator boot or test run, no AXe command against a simulator, no `fold-helper.py`, no `DeviceCheck/run.py`, no launched app, no Mac app build.
- epic-desktop-strip: the desktops' contents. Later epics: actions for Apps, Microphone, Displays, zoom out, zoom in.
- No change to `DeviceCheck/`, `PhoneUITests/`, `Phone/KeyboardView.swift`, `Phone/TrackpadView.swift`, `Phone/PhoneApp.swift` unless the build proves one is needed; say why in Implementation Notes if so.
- No three-finger-swipe test (epic Decision 2026-12-05).

## I/O & Edge-Case Matrix

Deck coordinates, origin at the deck's top-left. "Duo" is a 637 × 459.5 pt deck.

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01-REQ-07 | Parts, keys showing | Duo, layout C | No button row, nothing beside the trackpad. Keyboard (0, 6, 637, 202), rows of 46 with 6-pt gaps. Trackpad (6, 216, 625, 243.5) | No error expected |
| E01-REQ-07 | Icons | Duo | Ten 44 × 44 touch areas: left at x 18, right at x 575 (12 pt in from the trackpad's edges), tops 224.75, 270.25, 315.75, 361.25, 406.75. Left: esc, tab, Apps, Microphone, Keyboard. Right: Emoji, Displays, Zoom, Extra keys, More. Each a 23 × 23 picture centred in its area, no box, white at 55% | No error expected |
| E01-REQ-07, -18 | Shorter deck | 637 × 441.5 | Keyboard unchanged; trackpad (6, 216, 625, 225.5); touch areas still 44 × 44, tops 218.75 + 44·n | Trackpad under 220 pt tall: the five areas share its height evenly, each under 44. No negative size at 300 × 100 |
| E01-REQ-10 | Keys hidden | Duo, `deckMode` trackpad | Trackpad (6, 6, 625, 399.5); Click (6, 411.5, 309.5, 48), Right-click (321.5, 411.5, 309.5, 48); icon tops 30.35, 107.05, 183.75, 260.45, 337.15; Keyboard icon blue, selected, label "Show keyboard" | No error expected |
| E01-REQ-08 | Icon touch | A touch starts inside an icon's 44 × 44 area | A press of that icon with layout A's timing: esc and tab go down at the touch and repeat after 0.45 s; Keyboard, Emoji, Zoom, Extra keys and More act on lift. Vibration; icon full white on a 40-pt circle of white at 14% | No error expected |
| E01-REQ-08 | Slide off | Finger leaves the area of an icon that acts on lift, then lifts | No action, even if it slid back first | No error expected |
| E01-REQ-09 | Trackpad touch | A touch starts on the trackpad 1 pt outside an icon's area and slides across the icon, the desktop space or the open extra keys | The trackpad's for its whole path: pointer moves only, nothing pressed | No error expected |
| E01-REQ-16 | Off icon | A touch starts on Apps, Microphone or Displays, or on the open Zoom pair; it may slide into the trackpad | Icon at 35% strength, no vibration; nothing sent for that touch: no key, no click, no pointer move | No error expected |
| E01-REQ-17 | On state | Keys hidden, Zoom pair open, extra keys showing, More panel open | That icon is system blue (#0A84FF) and reports selected | No error expected |
| E01-REQ-18 | Desktop space | Extra keys closed | Empty room (62, trackpad top + 8, 513, 26), centred between the icon columns. A touch that starts in it is a trackpad touch: a tap clicks | Narrower trackpad: the room is the trackpad's width less 112 |
| E01-REQ-19 | Extra keys | Tap `deck-extra` | Six 44 × 36 keys at x 171.5 + 50·n, 8 pt below the trackpad's top, in place of the desktop room; touch area 50 × 44 each; each sends its own shortcut as in A and B; a second tap hides them | Room under 300 pt: the six places shrink evenly |
| E01-REQ-23 | Zoom pair | Tap `deck-zoom` | 88 × 38 capsule at (485, 318.75): right edge 2 pt left of the magnifier's touch area, centred on it, over the trackpad. Keys hidden: same rule from the icon's new place | No error expected |
| E01-REQ-24 | Outside touch | Pair open; a finger starts on the trackpad outside the pair and every icon and slides | Pair closes and the pointer moves arrive | No error expected |
| E01-REQ-27, -28, -29 | Picker | Open More; tap C; reopen; restart | C selectable; panel closes, deck in C; C has the outline and tick; still C after restart | Saved value this build does not know: layout A |
| E01-REQ-35 | Names | Layout C | Same identifiers and VoiceOver labels as A for the ten icons, six keys and zoom pair; an icon's element frame is its 44 × 44 touch area | No error expected |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `DeckButton`, `ExtraKey`, `ZoomButton`, `DeckTarget`, `DeckLayoutChoice` (`isAvailable` is `self != .c`, line 202; `shown(_:)` 206), `DeckLayoutA` (constants to reuse: `keyGap`, `trackpadInset` 6, `clickButtonHeight` 48, `clickButtonGap` 6, `zoomPairSize`, `desktopsOnTrackpadInset` 8, `desktopsOnTrackpadHeight` 26, `keyboardRow(_:height:)`), `DeckLayoutB` (352–510). `DeckLayoutB.Frames` (380) already has every part C needs: `keyboard`, `trackpadArea`, `trackpad`, `clickButtons`, `buttons`, `touchAreas`, `desktops`, `extraKeys`, `extraKeyTouchAreas`, `zoomPair`, and `target(at:zoomPairOpen:)` (406: open pair first, then extra keys, then buttons). Do not edit `DeckLayoutA` or `DeckLayoutB.frames`.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift` -- B's tests are the style to copy. `testSavedLayout` asserts which layouts are available and what `shown("c")` gives; both change.
- `Phone/DeckButtonRow.swift` -- `DeckButtonRowView(modifiers:layout:)`: draws the ten buttons, six extra keys and Zoom capsule and tracks every touch. Layout B branches: `asKeys` (91), `sideFrames` (113), `layoutSubviews` (119), `target(at:)` (167), `point(inside:with:)` (180). `touchesBegan` (197) already sends nothing for an off button or the Zoom pair, `touchesMoved` (227) marks a slide off, `sawTouchDown` (188) closes the open pair for any touch not on the pair or Zoom. `DeckButtonView` (338) draws a circle, a key, or with `fillsFrame` a key filling its frame; its colours are in `updateAppearance` (414), symbols at 15 pt. `ExtraKeyView` with `fillsFrame` is B's 44 × 36 key, right for C too.
- `Phone/SideButtonDeck.swift` -- `SideButtonDeckView`: keyboard, trackpad and the buttons view on top, placed from `DeckLayoutB.frames`; hard-codes `layout: .b` (44) and `DeckLayoutB.frames` (76). Its SwiftUI wrapper `SideButtonDeck`.
- `Phone/InputDeck.swift` -- `body` shows `SideButtonDeck` for `.b` (55), else layout A; closes the Zoom pair on a layout change (74).
- `Phone/KeyboardView.swift` -- sizes its rows from its bounds less `touchMargin` (top 3, bottom 4): a 202-pt keyboard gives rows of 46 with no change.
- `Phone/TrackpadView.swift` -- insets its pad 6 pt from its own edges and adds the click buttons with `showsButtons`: given (0, 216, 637, 243.5) it draws C's pad with no change. Its gesture recognisers are on `pad`, so a touch the buttons view takes never reaches them.
- `Phone/MorePanel.swift` -- comments at 16–18 say C cannot be shown; `.disabled(!choice.isAvailable)` needs no change.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- B's tests (740–1150) and helpers are the model: `showLayoutB` (1415), `chooseDeckLayout` (1407), `deckBOnScreen` (1433), `checkLayoutBFrames` (1452), `checkLayoutBExtraKeys` (1569), `checkLayoutBZoomPair` (1603), `shareOfSystemBlue` (1631), `Picture` (1779), `keys`, `keyDowns`, `inputMessages`, `clicks`, `trackpadMoves`, `element`, `waitUntil`, `requireAppAngle`, `unfoldWithTheFoldAcross`. Asserts that C is "off": `testTheMorePanel` (about 415–422) and `testLayoutBIsChosenInTheMorePanelAndSurvivesARestart` (858).
- `PhoneSimTests/fold-helper.py` (`axe_arguments`, 45) and `PhoneSimTests/FoldHelper.swift` (`tap`, 45) -- one line in, one AXe command, one line back. AXe 2.2.0, read from its help on 2026-12-06: `axe swipe --start-x <x> --start-y <y> --end-x <x> --end-y <y>` (1 s, a touch sample at least every 20 ms) and `axe gesture two-finger-tap -x <x> -y <y> --x2 <x> --y2 <y>`; points, decimals allowed.
- `.github/workflows/tests.yml` -- job `simulator`, comment at 62–68, `timeout-minutes: 40` (70), AXe comment at 85. `AGENTS.md` line 22 and `_bmad-output/test-artifacts/test-design/device-checklist.md` lines 5, 26 and 42 say the simulator check covers layouts A and B.
- Known from stories 1 and 3: the iPhone Duo simulator keeps 34 pt under the deck, so the deck there is about 441.3 pt tall and C's trackpad about 225.3; a screenshot the test takes itself is black, AXe's is not; B's AXe tests first tap `key-h` to prove AXe's points match the test's.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- add `DeckLayoutC` (`leftIcons`, `rightIcons`, its sizes as named constants, `typealias Frames = DeckLayoutB.Frames`, `frames(deck:keyboardHidden:extraKeysOpen:)`), where `touchAreas` are the 44 × 44 areas and `buttons` the 23 × 23 pictures; make C available; correct the comments that call C "off" -- one tested source for the matrix (E01-REQ-07, -10, -18, -19, -23, -27).
- [x] `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` -- new: the pure rule for a touch on layout C. From where a touch starts it says who owns it until it lifts: a press of an icon or extra key, swallowed (an off icon, the open Zoom pair), the trackpad, or not on the trackpad at all. It also says whether a finger is still on its icon, and what lifting does -- E01-REQ-08, -09, -16, -18.
- [x] `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift`, `SidecarKit/Tests/SidecarKitTests/DeckTouchRuleTests.swift` -- every Duo number in the matrix, keys hidden, the shorter and the too-small deck, the six keys, the Zoom pair; the touch paths of the story's first Verification row plus slide off and the open pair; update the availability and `shown("c")` asserts -- story Verification rows 1 and 2.
- [x] `Phone/DeckButtonRow.swift` -- let the view be created for layout C: frames from `DeckLayoutC.frames`, each icon's view on its touch area with the picture drawn plain at 23 pt (normal, pressed with halo, on, off), extra keys and pair as in B. For C it asks `DeckTouchRule` whether it takes a touch, what the touch presses and whether the finger is still on its icon. A's and B's paths keep their present code -- E01-REQ-07, -08, -09, -16, -17, -35.
- [x] `Phone/SideButtonDeck.swift` -- take the layout (B or C) and place the three parts from that layout's frames -- E01-REQ-07, -10.
- [x] `Phone/InputDeck.swift`, `Phone/MorePanel.swift` -- show that view for C as for B; fix the comments that say C cannot be shown -- E01-REQ-27, -28.
- [x] `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` -- lines `swipe <x1> <y1> <x2> <y2>` and `two-finger-tap <x1> <y1> <x2> <y2>` with the same number check as `tap`, and `FoldHelper.swipe(from:to:)`, `FoldHelper.twoFingerTap(_:_:)` -- story rows on exact touches.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- the two "C is off" blocks become "C is selectable". New tests for C, one per group of story rows: sizes at the laptop angle, keys hidden, off icons and the blue sample; exact AXe touches (2 pt inside and outside esc, the crossing swipe, Apps tap and swipe, the empty desktop space, the two-finger tap, sliding off More); the picker with restart; extra keys and the Zoom pair, with the swipe across the six keys; names, labels and esc, tab, Emoji -- E01-REQ-36.
- [x] `.github/workflows/tests.yml`, `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md` -- say the simulator check covers layouts A, B and C and that AXe also swipes and two-finger taps; raise the simulator job's limit from 40 to 60 minutes -- E01-REQ-36.

**Acceptance Criteria:**
- E01-REQ-36: WHEN `cd SidecarKit && swift test` runs, the deck-layout and touch-rule tests shall prove every Duo number and every touch path in the matrix.
- E01-REQ-36: The simulator check shall hold a test for each story Verification row for layout C, each asserting through element frames, the stand-in Mac's messages or an AXe picture, and shall compile with `build-for-testing`.
- E01-REQ-07: WHEN the simulator test measures layout C at the laptop angle, it shall require each part within 1 pt of `DeckLayoutC.frames` for the deck it reads from the screen, and of the Duo numbers with only the trackpad and the icons' spacing shorter when the phone keeps more than 16 pt under the deck.
- E01-REQ-07: WHEN the simulator test samples AXe's picture at one symbol icon, it shall require nothing brighter than the trackpad in the icon's touch area outside the middle 27 × 27 pt, and something brighter inside it.
- E01-REQ-17: WHEN the simulator test hides the keys in C, it shall require system blue inside the Keyboard icon's middle 23 × 23 pt in AXe's picture, and none before the tap.
- E01-REQ-08: WHEN the helper is not running, a test that needs an AXe touch or picture shall fail, not skip.

## Implementation Notes

Implemented 2026-12-06. Every task above is done. What ran on this Mac: `swift test` (214 tests, 0 failures; 19 of them new: 8 for layout C's rectangles, 11 for the touch rule), `xcodegen generate`, the phone compile check (BUILD SUCCEEDED), the simulator check's `build-for-testing` (TEST BUILD SUCCEEDED) and `python3 -m py_compile PhoneSimTests/fold-helper.py`. No simulator test ran, no simulator was started and no AXe command touched a simulator; AXe was only asked for its own help text (`axe swipe --help`, `axe gesture --help`, version 2.2.0), which confirmed the two command lines in the Code Map.

**Files outside the "no change unless the build proves it" list.** None of them changed: `Phone/KeyboardView.swift`, `Phone/TrackpadView.swift`, `Phone/PhoneApp.swift`, `DeviceCheck/` and `PhoneUITests/` are untouched, and so are `Wire.swift` and `Host/`.

**What was built.**
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift`: `DeckLayoutC` with `leftIcons`, `rightIcons`, its sizes as named constants and `frames(deck:keyboardHidden:extraKeysOpen:)`, which returns layout B's `Frames`. `touchAreas` holds each icon's 44 × 44 area and `buttons` its 23 × 23 picture. `DeckLayoutChoice.isAvailable` is true for all three layouts. `DeckLayoutA` and `DeckLayoutB.frames` are unchanged; only the comments on the shared `Frames` fields now say what each holds in layout C.
- `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` (new): `owner(ofTouchStartingAt:in:zoomPairOpen:)` gives one of four owners (a press, swallowed, the trackpad, not on the trackpad); `fingerIsOn` says whether a finger is still on its icon; `Touch` carries one touch from start to lift, remembers a slide off for good, and `lift(cancelled:)` says what lifting does.
- `Phone/DeckButtonRow.swift`: the view can be made for layout C. Each icon's view is its touch area, so its element frame is 44 × 44. The picture is drawn into the 23 × 23 rectangle from `DeckLayoutC.frames` and scaled to fit it, with no box: white at 55% at rest, full white on a 40-pt circle of white at 14% while pressed, system blue while on, the whole icon at 35% when off. For C the view asks `DeckTouchRule` which touches it takes, what a touch presses, whether the finger slid off and what lifting does. `DeckButtonView`'s `fillsFrame` flag became a three-way `Style` (row, key, icon); layout A's and B's branches hold the same statements as before.
- `Phone/SideButtonDeck.swift`, `Phone/InputDeck.swift`: the deck view takes the layout (B or C) and places its three parts from that layout's frames. `InputDeck` shows it for B and C and gives each layout its own view with `.id(layout)`, because the UIKit view keeps the layout it was made with; without it a switch from B to C would have kept B's view.
- `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift`: the lines `swipe <x1> <y1> <x2> <y2>` and `two-finger-tap <x1> <y1> <x2> <y2>`, with the same number check as `tap`, and `FoldHelper.swipe(from:to:)` and `FoldHelper.twoFingerTap(_:_:)`.
- `PhoneSimTests/SimulatorCheckUITests.swift`: the two "C is off" blocks now assert that the C picture is selectable and not marked. Five new tests: `testLayoutCHasTheDesignSizesAtTheLaptopAngle`, `testLayoutCIconsTakeOnlyTheTouchesThatStartOnThem`, `testLayoutCIsChosenInTheMorePanelAndSurvivesARestart`, `testLayoutCExtraKeysAndZoomPairShowOnTheTrackpad`, `testLayoutCIconsCarryTheSameNamesAndEscTabEmojiWork`. The three that need an AXe touch or picture start with `FoldHelper.ask("ping")`, which throws without the helper, so they fail and do not skip.
- `.github/workflows/tests.yml` (limit 40 to 60 minutes), `AGENTS.md`, `device-checklist.md`: say the simulator check covers layouts A, B and C and that AXe also swipes and two-finger taps. The 27 minutes in the workflow comment was read from GitHub: the "Tests" run of commit 8eb92a7 ran from 04:50:39 to 05:17:23 UTC on 2026-12-06 and passed.

**Choices made while building.**
- esc has no symbol, so in layout C its picture is the word "esc" (15 pt, semibold, as the mockup's source draws it), shrunk when needed to stay inside the 23-pt rectangle.
- A touch that starts on the open Zoom pair is swallowed, like a touch on an off icon, because zoom out and zoom in are off. A touch on the magnifier next to the open pair is still a press of the magnifier.
- Whether a finger "is still on its icon" is decided by that icon's own 44 × 44 area alone, as the matrix words it.
- AXe's picture may be turned against the app (layout B's blue check already allows for this). The new picture checks first find the quarter turn under which the magnifier's touch area reads bare trackpad around a brighter middle, fail if none does, and read the Keyboard icon's blue under that same turn. "Blue inside the middle 23 × 23 pt" is at least 30 blue pixels of the 4,761 there; "none before the tap" is exactly 0.
- `deckIsLayoutB` (unchanged) is also true in layout C, where esc and Apps are in one column too. The new tests use a separate `deckIsLayoutC`, which also requires esc to lie on the trackpad.

**Not verified, and why.**
- Nobody has seen layout C on a screen. The five simulator tests compile and have never run; GitHub runs them when this work is pushed. Until then everything in `Phone/` for layout C is unproven on a device or simulator: how the icons look, that UIKit scales each symbol to fit the 23-pt rectangle, the pressed circle, the blue, and the touches.
- The new tests rest on the same three things layout B's tests rest on, none of which has been seen to work yet (deferred-work DW-5): that AXe's points match the test's once the simulator is turned, that the test can read the picture AXe saves, and that the picture covers exactly the app's window. They add two more: that AXe's one-second swipe is taken by the trackpad as a slide (pointer moves, no click), and that AXe's two-finger tap is taken as the trackpad's two-finger tap (one right-click, no left click).
- The simulator job's new 60-minute limit is an estimate; no run with layout B's and C's tests exists yet.

**Matrix audit (main session, 2026-12-06).** Every row of the matrix has a `swift test` that ran and passed for the part of it that is a sum or a rule: all Duo numbers, keys hidden, the shorter and the too-small deck, the desktop space, the six keys, the Zoom pair's place, who owns a touch from where it starts (icon, off icon, trackpad, crossing an icon or the open extra keys, the open pair), sliding off, and that C can be picked and is drawn when saved. The on-screen half of each row is covered by a simulator test that compiles and has not run, by the ticket's own Decision that only GitHub runs them: plain icons and their colours (E01-REQ-07, -17), what reaches the stand-in Mac (-08, -09, -16, -18, -24), the big trackpad swap (-10), the six keys and the pair on screen (-19, -23), picking, marking and keeping C (-27, -28, -29), and labels and element frames (-35). The workflow's audit asks for every covering test to have run; that cannot be met on this Mac without breaking that Decision, so the run goes on and says so in its result, as story 3 did.

## Plan Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 4 findings — high 0, medium 0, low 3, false 1, maybe-false 0
- findings:
  - `[low]` `[reject]` The logic tests' "crossing" checks cannot fail: a touch's owner is fixed when the touch is made, so asserting that it is still the trackpad's after sliding over an icon or the extra keys is true by construction; `Lift.keyUp` and `Touch.sendsNothing` are asserted but not read by the phone app — confirmed at `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` (`owner` is a `let`; `move` returns at once for a trackpad touch) and `Phone/DeckButtonRow.swift` (`finish` asks the rule only for `.action`). Not fixed: the start-point checks are the ones that decide the owner and they can fail; that a touch stays with the view it started on is UIKit's doing, which only the simulator test can show, and that test exists. Making the logic test able to fail there means remodelling UIKit's touch delivery inside the package, far more than a correction. A later change that broke it would be caught by GitHub's simulator run, not by `swift test`. Listed under residual risks, and the unrun simulator tests are recorded under `deferred`.
  - `[low]` `[patch]` The plain-icon picture check sampled only the magnifier, a roughly square symbol that fits its 23-pt picture whether or not symbols are scaled, while the wide symbols were not sampled — confirmed at `PhoneSimTests/SimulatorCheckUITests.swift`, `testLayoutCHasTheDesignSizesAtTheLaptopAngle`. Fixed in the main session (a message to the implementing subagent would be answered in the background, which this workflow forbids): the same check now also runs on the Keyboard icon, a wide symbol, in the picture taken with the keys showing, where that icon is at rest.
  - `[false]` `[reject]` A pressed icon that is "on" stays blue instead of turning full white — the design's state table has one row per state and says nothing about a finger on a button that is on; layouts A and B, built and reviewed from the same table, already keep "on" while pressed (`DeckButtonView.updateAppearance`), and C does the same and still shows the press with its circle. The matrix row cited describes a press of an icon at rest.
  - `[low]` `[defer]` AGENTS.md's "Tests cover" sentence does not mention the new touch rule — confirmed at `AGENTS.md` line 27. Deferred, not fixed: the workflow defers any review fix that edits an agent instruction file. Recorded under `deferred`.

## Design Notes

- **One rule for the icons' places.** The mockups' sources (`sizes-layouts-b-c.html`, `keyboard-hidden.html`) give the same sum for both trackpad heights: leave 8 pt free at the trackpad's top and bottom, split the rest into five equal bands, centre a 44 × 44 area in each. So with the keys hidden the icons spread over the big trackpad, as `keyboard-hidden.png` draws them; unlike B's columns, they are on the trackpad and move with it. When the bands would be under 44 pt (trackpad under 236), the free strips shrink first: `strip = min(8, max(0, (height − 220) / 2))`. That keeps 44 × 44 on the simulator's shorter deck.
- **12 pt is to the touch area** (story Decision). The mockup puts the area 6 pt from the trackpad's edge; the Decision wins. It also makes the desktop room exactly the space between the columns: 625 − 2 × 56 = 513.
- **Zoom pair's place.** `popouts.html` draws the capsule 2 pt left of the icon's touch area. Used as drawn, shifted with the area: (485, 318.75) on the Duo.
- **Keep repeating or consolidate?** Consolidate. C returns `DeckLayoutB.Frames`, so `DeckButtonRowView` and `SideButtonDeckView` pick the frames by layout and share B's placing code. No third copy of the touch tracking or the repeat timers.
- **Why the overlay again.** UIKit decides which view gets a touch once, when the finger first touches, and keeps sending it there until it lifts. The buttons view over the deck claims a touch only where the rule says an icon, extra key, off icon or open pair is. So a touch that starts on the trackpad can never press an icon it slides over, and `Phone/TrackpadView.swift` needs no change. `DeckTouchRule` states the same thing as a pure function, so `swift test` proves the choice of owner; the simulator test proves UIKit's part.
- **Swallowed touches.** An off icon's touch goes to the buttons view, which sends nothing; the trackpad's recognisers never see it.
- **Element frames.** In C an icon's element frame is its 44 × 44 touch area, which is what the story measures. The 23-pt picture has no element: `swift test` proves its rectangle and the simulator test samples AXe's picture around it.
- **`isAvailable` stays**, true for every layout: the More panel and `shown(_:)` still read it, and removing it is outside this story.
- **Job limit.** The run of 8eb92a7 on `main` (before layout B's six tests) took 27 minutes in all. C adds about five more tests, one with a fold, so 40 minutes is too close.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new layout C and touch-rule tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `git status --porcelain -- SidecarKit/Sources/SidecarKit/Wire.swift Host DeviceCheck PhoneUITests` -- expected: empty.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.
- `python3 -m py_compile PhoneSimTests/fold-helper.py` -- expected: no output.

**Limits:**
- Nothing uses the user's Mac or a phone (ticket Decision 2026-12-05). Never run a simulator test, boot or drive a simulator, run `axe` against one, start `fold-helper.py`, run `DeviceCheck/run.py` or `osascript`, launch a built app, or build the Mac app.
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run, and do not describe how layout C looks: nobody has seen it.

## Auto Run Result

Status: built

**Summary.** Layout C can now be picked in the More panel. The keyboard is taller (202 pt, rows of 46) and sits above a trackpad as wide as layout A's. The ten buttons are plain icons drawn on that trackpad, five along its left edge (esc, tab, Apps, Microphone, Keyboard) and five along its right (Emoji, Displays, Zoom, Extra keys, More). A touch presses an icon only if it starts on the icon's 44 × 44 pt area; a touch that starts anywhere else on the trackpad stays a trackpad touch until the finger lifts, whatever it slides over. A touch that starts on an icon not built yet (Apps, Microphone, Displays) does nothing at all. The room for the desktops, the six extra keys and the Zoom pair are on the trackpad between the icons. The Keyboard icon swaps the keys for the big trackpad, where the icons spread over its height. The choice is saved and survives a restart. No message was added and nothing on the Mac changed.

**Nobody has seen layout C on a screen.** Its sizes and its touch rule are proven by the logic tests. Everything about how it draws and behaves in the app waits for GitHub's simulator run.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` — layout C's sizes and places; layout C switched on.
- `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` (new) — the rule for who a touch on layout C belongs to.
- `SidecarKit/Tests/SidecarKitTests/DeckLayoutTests.swift`, `SidecarKit/Tests/SidecarKitTests/DeckTouchRuleTests.swift` (new) — 19 new tests for the two files above.
- `Phone/DeckButtonRow.swift` — the buttons view can now also draw layout C: plain icons with their four looks, taking only the touches the rule gives it.
- `Phone/SideButtonDeck.swift`, `Phone/InputDeck.swift` — layout B's deck view now also serves layout C; each layout gets a view of its own.
- `Phone/MorePanel.swift` — comments only.
- `PhoneSimTests/fold-helper.py`, `PhoneSimTests/FoldHelper.swift` — a swipe and a two-finger tap at exact points, through AXe.
- `PhoneSimTests/SimulatorCheckUITests.swift` — five new simulator tests for layout C; the two places that expected C to be "off" now expect it to be selectable.
- `.github/workflows/tests.yml` — the simulator job's limit raised from 40 to 60 minutes; comments.
- `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md` — the sentences this change made stale.

**Review.** One quick review, 4 findings: 1 patched (low), 2 deferred entries recorded (one from a finding, low; one for the unrun simulator tests, medium if anything in them fails), 2 rejected. Patched counts by verdict: high 0, medium 0, low 1. Rejected:
- The logic tests cannot fail on "a trackpad touch stays a trackpad touch while it slides": true, and inherent, because that part is UIKit's behaviour; the simulator test covers it.
- A pressed icon that is "on" stays blue: the design does not define that combination, and layouts A and B already behave the same way.

**Follow-up review recommended: false.** No high finding; one low finding patched, in a test.

**Verification performed.**
- `cd SidecarKit && swift test` — 214 tests, 0 failures, before and after the review fix.
- `xcodegen generate` — no `Info.plist` or entitlements file changed.
- `Wire.swift`, `Host/`, `DeviceCheck/`, `PhoneUITests/` — identical to the committed files.
- Phone app compile — BUILD SUCCEEDED.
- Simulator tests compile (`build-for-testing`) — TEST BUILD SUCCEEDED.
- `python3 -m py_compile PhoneSimTests/fold-helper.py` — no output.
- Not run: every simulator test, the Mac app build (no file under `Host/` changed), anything on a simulator, the Mac or a phone.

**Residual risks.**
- Layout C's five simulator tests have never run, and layout B's six have not either. A failure shows first on GitHub; see `deferred`.
- The workflow's check that every row of the plan's table has a test that ran is not met for the rows only a simulator can show; `## Implementation Notes` lists them.
- `swift test` proves who owns a touch from where it starts. That the owner keeps it while the finger slides is UIKit's behaviour and is proven only by the simulator test.
- With the keys hidden the icons spread over the big trackpad, as `keyboard-hidden.png` draws them. That picture's caption says the buttons "stay where they are"; the picture and the mockup's own sums were followed.
- The icons' touch areas are 12 pt in from the trackpad's edge, by the ticket's Decision; the mockup pictures draw them 6 pt in.
- On the simulator the deck is about 18 pt shorter than the design, so the icons' touch areas there touch each other with no gap.
- The 60-minute limit for GitHub's simulator job is an estimate; no run with layout B's and C's tests exists yet.
- `DeviceCheck/run.py` and `PhoneUITests/` still assume layout A; nothing may run them.
- `AGENTS.md`'s "Tests cover" sentence does not yet mention the touch rule; see `deferred`.
- Untested, as the ticket lists: the real Mac receiving the icons' keys and the pointer from layout C; layout C's sizes on the real iPhone Duo; how the icons and the touch rule feel under a finger.
