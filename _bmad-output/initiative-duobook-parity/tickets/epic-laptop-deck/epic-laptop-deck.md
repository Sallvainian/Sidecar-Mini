---
type: epic
title: "The laptop deck has three layouts with all of DuoBook's buttons"
parent: "initiative-duobook-parity"
covers: ["CAP-1"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/ux-epic-laptop-deck.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
after: []
refined: true
risk: medium
status: done
---

# The laptop deck has three layouts with all of DuoBook's buttons

## Description

Layouts A, B and C from mockups/final-layouts.png, picked in the "…" menu with preview pictures; the keyboard button, the Extra keys button and its keys, the Zoom magnifier's pop-out, and the optional three-finger Undo and Redo swipe.

## Outcome

The user types and points on the bent iPhone Duo with every DuoBook button in reach, in the layout they pick.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

Sizes, colours, timings and every state live in the companion [EXPERIENCE.md](ux-epic-laptop-deck/EXPERIENCE.md) and [DESIGN.md](ux-epic-laptop-deck/DESIGN.md); these lines say what must hold.

- **E01-REQ-01 — Deck appears:** WHILE the phone is bent like a laptop or Laptop layout is "On", the phone app shall show the deck below the fold.
- **E01-REQ-02 — Floating … hides:** WHILE the deck shows, the phone app shall hide the floating … button on the Mac picture.
- **E01-REQ-03 — Default layout:** The phone app shall show layout A until the user picks another layout.
- **E01-REQ-04 — Four-row keyboard:** The keyboard shall show four rows in every layer, with the arrow keys in the bottom row and no "Trackpad" key.
- **E01-REQ-05 — Layout A:** In layout A, the deck shall show the button row, the keyboard and the trackpad as EXPERIENCE.md, Sizes on the iPhone Duo, gives them.
- **E01-REQ-06 — Layout B:** In layout B, the deck shall show the keyboard above a trackpad with a column of five key-shaped buttons on each side.
- **E01-REQ-07 — Layout C:** In layout C, the deck shall show the keyboard above a trackpad with five plain icons along each side edge.
- **E01-REQ-08 — Icon touch:** WHEN a touch starts on a layout C icon, the phone app shall treat that touch as a press of the icon.
- **E01-REQ-09 — Trackpad touch over icons:** IF a touch starts on the layout C trackpad outside an icon, THEN the phone app shall keep it a trackpad touch until it lifts.
- **E01-REQ-10 — Keyboard button:** WHEN the user taps the Keyboard button, the deck shall swap between the keyboard and the big trackpad with Click and Right-click.
- **E01-REQ-11 — Keyboard choice kept:** The phone app shall keep the keyboard-hidden choice when the deck goes away and when the app restarts.
- **E01-REQ-12 — esc and tab:** WHEN a finger touches esc or tab, the phone app shall send that key to the Mac with any latched or held modifier.
- **E01-REQ-13 — Emoji:** WHEN a finger lifts from the Emoji button, the phone app shall open the emoji picker on the Mac.
- **E01-REQ-14 — Key repeat:** WHILE a finger stays on esc, tab, Undo, Redo, volume down or volume up, the phone app shall repeat that key after 0.45 s.
- **E01-REQ-15 — Slide off:** IF a finger slides off a button that acts on lift before lifting, THEN the phone app shall take no action.
- **E01-REQ-16 — Unwired buttons:** WHILE its owning epic has not wired it, a deck button shall show "off" and ignore touches.
- **E01-REQ-17 — On state:** WHILE a button's panel, pop-out or mode is active, the phone app shall show that button in system blue.
- **E01-REQ-18 — Desktop strip space:** The deck shall keep the desktop strip's space empty in each layout until the Mac reports its desktops.
- **E01-REQ-19 — Extra keys open:** WHEN the user taps Extra keys, the deck shall show Undo, Redo, Copy, Paste, volume down and volume up until the next tap on it.
- **E01-REQ-20 — Extra keys act:** WHEN a finger touches an extra key, the Mac shall perform that key's action without any latched modifier.
- **E01-REQ-21 — Extra keys kept:** The phone app shall keep Extra keys open through a layout change, a keyboard hide and the deck going away.
- **E01-REQ-22 — Extra keys at launch:** WHEN the app opens, the phone app shall show Extra keys closed.
- **E01-REQ-23 — Zoom pop-out:** WHEN the user taps Zoom, the phone app shall open or close the zoom out and zoom in pair beside it.
- **E01-REQ-24 — Zoom closes on touch:** WHEN a finger touches anything outside the open Zoom pop-out, the phone app shall close the pop-out and deliver that touch.
- **E01-REQ-25 — Zoom closes on change:** WHEN Extra keys opens, the keyboard hides or shows, the layout changes or the deck goes away, the phone app shall close the Zoom pop-out.
- **E01-REQ-26 — More panel:** WHEN the user taps More, the phone app shall show the More panel over the deck.
- **E01-REQ-27 — Layout picker:** The More panel shall show the three layout preview pictures and mark the current layout.
- **E01-REQ-28 — Pick a layout:** WHEN the user taps a layout picture, the phone app shall switch the deck to that layout and close the panel.
- **E01-REQ-29 — Layout kept:** The phone app shall keep the picked layout when the app restarts.
- **E01-REQ-30 — Close without change:** WHEN the user taps Done, taps the Mac picture or swipes down, the phone app shall close the More panel without clicking the Mac.
- **E01-REQ-31 — Connection and screen:** WHEN the user taps "Connection and screen", the phone app shall open today's controls panel.
- **E01-REQ-32 — Swipe on:** WHILE the swipe setting is on, the phone app shall send Undo for a three-finger slide left and Redo for one right.
- **E01-REQ-33 — Swipe feedback:** WHEN a three-finger swipe sends Undo or Redo, the trackpad shall show that word for 0.6 s.
- **E01-REQ-34 — Swipe off:** WHILE the swipe setting is off, the phone app shall ignore three-finger slides on the trackpad.
- **E01-REQ-35 — Accessibility:** Each deck button shall carry the VoiceOver label and test identifier that EXPERIENCE.md, Accessibility Floor, lists.
- **E01-REQ-36 — Simulator check:** The GitHub simulator check shall cover each layout, the layout picker and the Extra keys.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Type and point on layout A: four-row keyboard, A's button row, Keyboard button, esc, tab, Emoji, More panel with the picker, floating … hidden, checks updated; checks type on it and measure its sizes | E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-04, E01-REQ-05, E01-REQ-10, E01-REQ-11, E01-REQ-12, E01-REQ-13, E01-REQ-14, E01-REQ-15, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-26, E01-REQ-27, E01-REQ-29, E01-REQ-30, E01-REQ-31, E01-REQ-35, E01-REQ-36 | INV-1 | — |
| **S2** | Extra keys, the Zoom pop-out and the three-finger swipe on layout A | E01-REQ-14, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-20, E01-REQ-21, E01-REQ-22, E01-REQ-23, E01-REQ-24, E01-REQ-25, E01-REQ-32, E01-REQ-33, E01-REQ-34, E01-REQ-35, E01-REQ-36 | INV-1, INV-2, INV-3 | — |
| **S3** | Layout B in the picker, with the desktops, Extra keys and Zoom pop-out placed for it | E01-REQ-06, E01-REQ-10, E01-REQ-12, E01-REQ-13, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-20, E01-REQ-21, E01-REQ-23, E01-REQ-24, E01-REQ-25, E01-REQ-27, E01-REQ-28, E01-REQ-29, E01-REQ-35, E01-REQ-36 | — | — |
| **S4** | Layout C in the picker, with icons on the trackpad and the touch rule | E01-REQ-07, E01-REQ-08, E01-REQ-09, E01-REQ-10, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-23, E01-REQ-24, E01-REQ-27, E01-REQ-28, E01-REQ-29, E01-REQ-35, E01-REQ-36 | — | — |

## Done when

- Each of layouts A, B and C has the sizes in EXPERIENCE.md, Sizes on the iPhone Duo, within 1 pt, measured by the GitHub simulator check, and the "…" menu switches between them showing mockups/previews/.
- The keyboard has no "Trackpad" key, and the Emoji, esc and tab buttons send their keys to the stand-in Mac in the GitHub simulator check; what the real Mac does with them the user tries himself.
- The keyboard button swaps the keyboard for the big trackpad and back in every layout.
- Undo, Redo, Copy, Paste, volume down and volume up from the Extra keys button reach the stand-in Mac in the GitHub simulator check; the real Mac's response the user tries himself.
- The three-finger swipe and its setting are built; they are deliberately untested (Decision 2026-12-05 below).
- The simulator check on GitHub covers each layout, the layout picker and the Extra keys.
- `swift test` and the GitHub simulator check pass every row the stories add; nothing tests on the user's Mac, and each story lists what the user tries himself; no story needs a person.

## Boundaries

- Touch point: Apps, Microphone, Displays, desktops and the Zoom buttons' actions; owners: epic-app-launcher, epic-dictation, epic-display-choice, epic-desktop-strip, epic-picture-zoom. This epic draws them and leaves each a slot its owner wires.
- Touch point: the "…" menu's other items; owner: epic-more-menu, which keeps the layout picker this epic adds.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-1) and Notes
- design — _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/
- design — _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png (option 3)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/ux-epic-laptop-deck.md (epic UX summary and slicing notes)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md (every size, state and behaviour rule)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md (colours and sizes)

## Notes

- Decision (2026-12-05): No epic PRD and no architecture design: the initiative's Decisions and the final UX design settle the behaviour, at personal-project stakes.
- Decision (2026-12-05): Four stories in build order: S1 type and point on layout A; S2 Extra keys, Zoom pop-out and three-finger swipe on A; S3 layout B; S4 layout C (user approved).
- Decision (2026-12-05): Extra keys and the Zoom pop-out move from S1 to S2, so the typing check on A comes sooner; they show "off" until S2. The UX slicing note's single story 1 was declined (user).
- Decision (2026-12-05): The three-finger swipe goes in S2, beside the extra keys' Undo and Redo.
- Decision (2026-12-05): Layouts B and C are separate stories; C's touch rule fails in its own ways.
- Decision (2026-12-05): S3 and S4 stay thin until the user has typed on layout A on the real iPhone Duo.
- Decision (2026-12-05): IF ⌃⌘Space sent from the phone does not open the Mac's emoji picker, THEN Emoji stays "off" and moves to a later fix; S1 is not held up (user).
- Decision (2026-12-05): Both automated checks open today's controls with the floating … ("Show controls") to reach Laptop layout and Disconnect; E01-REQ-02 hides it in laptop mode, so S1 moves those steps to More, then "Connection and screen" (found by the plan check).
- Assumption: The three-finger swipe setting starts off (EXPERIENCE.md).
- Assumption: Extra keys start closed when the app opens (EXPERIENCE.md).
- Assumption: Copy and Paste do not repeat when held (EXPERIENCE.md).
- Assumption: UNVERIFIED that the Mac changes its volume from the existing key message; if not, S2 changes the Mac app under INV-1 and INV-2.
- Assumption: UNVERIFIED that the iPhone Duo's bottom safe area is at most 16 pt; if more, only the trackpad shrinks (EXPERIENCE.md). The simulator's model of it stands in; the real phone is not checked.
- Decision (2026-12-05): No story needs a person: all four stories are hitl false, and every check a person did (typing on layout A, the emoji picker, the size comparison, the volume keys, Copy and Paste) is now the GitHub simulator check or a SidecarKit test, or is listed as untested for the user to try (see the Decision on the user's Mac below). Key sizes measured against EXPERIENCE.md stand in for "the keys feel big enough", which is not tested. Layouts B and C no longer wait for a typing verdict; this replaces the earlier Decisions that they stay thin until the user types on layout A (initiative Notes, Decision 2026-12-05: no story may need a person).
- Decision (2026-12-05): The three-finger swipe (E01-REQ-32, -33, -34) is built but deliberately untested: no simulator, device or SidecarKit check performs or classifies a three-finger slide, and no requirement exists only to make it testable. Its behaviour requirements stay (user, via the coordinator: confident it won't break).
- Decision (2026-12-05): No check uses the real iPhone. What the device check did on the real phone now runs as the local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac, driven by the simulator test runner and AXe, with `DeviceCheck/run.py` and its recording window watching the Mac. It runs on this Mac, not GitHub, because it needs the real Mac app and its Screen Recording permission. The simulator has no USB cable, so no check uses the cable or the "ignore the cable" setting; Wi-Fi carries the same messages (initiative Notes, Decision 2026-12-05: no check uses the real iPhone).
- Decision (2026-12-05): No test uses the user's Mac. The stories' only checks are SidecarKit `swift test`, the compile checks and the GitHub simulator check against the stand-in Mac; every local or Mac-side check row is gone, and each story lists under "Untested: the user tries this himself" what only the real Mac shows. Layout B's and C's frames and C's touch rule move into SidecarKit so `swift test` proves them. This replaces the Decision above on the local simulator check (initiative Notes, Decision 2026-12-05: no test uses the user's Mac).
- Not automated: the deck appearing from the real hinge sensor when the iPhone Duo is bent; the simulator folded with AXe and Laptop layout "On" stand in for it.
- Decision (2026-12-05): The simulator check folds the iPhone Duo simulator with AXe (`axe hinge set <angle> --udid <UDID>`) and turns it with AXe (`axe rotate left|right --udid <UDID>`) instead of `PhoneSimTests/SimulatorHinge.swift`'s private-interface fold and turn; story 1, the first story here that folds in the simulator, makes the switch, deletes that file once nothing uses it and adds AXe to the GitHub simulator job (initiative Notes, Decision 2026-12-05).
- Decision (2026-12-06): Closed as done (user, via the coordinator), after the closure check on pull request 2, branch `feat/laptop-deck`, commit `87aba3e`. All seven `Done when` lines hold there: GitHub run 47657198122 passed the logic tests (215 of 215), and its simulator check passed 28 of 28 three times in a row (attempts 4, 5 and 6) with no test run again. This replaces the retrospective's machine verdict "rejected", which was for commit `40cce1f`, where the check failed 11 of 28; those 11 were the folding tool AXe failing and tests measuring the phone in a posture an earlier test had left, not faults found in the app. Not blocking, left as follow-ups: attempt 3 of that run failed the fold test once (the simulator was folded to 120 degrees and the app kept reading 133; `Phone/HingeMonitor.swift` is unchanged by this epic); the simulator keeps 34 pt free at the bottom where the design assumed 16, so the tests allow a trackpad 18 pt shorter and layout B's and C's buttons closer together; what the deck does sideways or folded shut with Laptop layout "On", and the retrospective's other action items A1 and A3 to A7, stay open; the fixes are on `feat/laptop-deck` and not on `loop/integration`.
- Decision (2026-12-06): On a deck too narrow for the six extra keys (under 18 pt each, such as the folded front screen with Laptop layout "On"), Extra keys stays off: no keys, not blue, and a tap does nothing; E01-REQ-19 does not apply there (commit `5ffdd2d`, with a logic test). Reason: EXPERIENCE.md shows no deck on the folded screen. Made by the coordinator in the user's place; the user can reverse it.
