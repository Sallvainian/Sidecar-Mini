---
id: 3
type: story
title: "Layout B: buttons beside the trackpad"
parent: epic-laptop-deck
covers: [E01-REQ-06, E01-REQ-10, E01-REQ-12, E01-REQ-13, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-20, E01-REQ-21, E01-REQ-23, E01-REQ-24, E01-REQ-25, E01-REQ-27, E01-REQ-28, E01-REQ-29, E01-REQ-35, E01-REQ-36]
invariants: []
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layouts-b-c.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png, _bmad-output/initiative-duobook-parity/mockups/final-layouts.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png, DeviceCheck/run.py, DeviceCheck/probe.swift, PhoneUITests/DeviceCheckUITests.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift]
after: [1, 2]
refined: true
hitl: false
risk: low
---

# Layout B: buttons beside the trackpad

## Description

Layout B becomes selectable in the More panel: the keyboard sits above a narrower trackpad with five key-shaped buttons in a column on each side, and the desktop space, Extra keys and Zoom pop-out move onto the trackpad. Layout C reuses that placement on the trackpad. Every check is automated; no step needs a person.

## Requirements

- **E01-REQ-06 — Order of parts:** In layout B, the deck shall show the keyboard above a bottom area holding the left column, the trackpad and the right column.
- **E01-REQ-06 — No button row:** In layout B, the deck shall show no button row above the keyboard.
- **E01-REQ-06 — Left column:** Layout B's left column shall hold esc, tab, Apps, Microphone and Keyboard, top to bottom.
- **E01-REQ-06 — Right column:** Layout B's right column shall hold Emoji, Displays, Zoom, Extra keys and More, top to bottom.
- **E01-REQ-06 — Key-shaped buttons:** In layout B, the deck shall draw every column button as a key, as DESIGN.md, Components, gives.
- **E01-REQ-06 — Sizes:** The deck shall give each part of layout B the size in EXPERIENCE.md, Sizes on the iPhone Duo.
- **E01-REQ-06 — Touch areas:** The deck shall give each layout B column button the touch area in EXPERIENCE.md, Touch Targets, including the gaps around it.
- **E01-REQ-10 — Big trackpad in B:** WHEN the user taps Keyboard in layout B, the deck shall show the big trackpad with Click and Right-click between the columns.
- **E01-REQ-10 — Columns stay:** WHILE the big trackpad shows in layout B, the deck shall keep both button columns where they were.
- **E01-REQ-12 — esc and tab in B:** WHEN a finger touches esc or tab in layout B, the phone app shall send that key with any latched or held modifier.
- **E01-REQ-13 — Emoji in B:** WHEN a finger lifts from Emoji in layout B, the phone app shall open the emoji picker on the Mac.
- **E01-REQ-13 — Emoji fallback in B:** IF story 1 shipped Emoji "off", THEN layout B shall show Emoji "off" too.
- **E01-REQ-16 — Unwired buttons in B:** In layout B, Apps, Microphone, Displays, zoom out and zoom in shall show "off" and ignore touches until their epics wire them.
- **E01-REQ-17 — On state in B:** WHILE a button's panel, pop-out or mode is active, layout B shall show that button's key in system blue.
- **E01-REQ-18 — Desktop space in B:** The deck shall keep an empty desktop space at the top of layout B's trackpad, 8 pt down, centred, up to 521 pt wide.
- **E01-REQ-18 — Empty space is trackpad:** WHEN a touch starts in layout B's empty desktop space, the phone app shall treat it as a trackpad touch.
- **E01-REQ-19 — Extra keys open in B:** WHEN the user taps Extra keys in layout B, the deck shall show the six keys in the trackpad's desktop space.
- **E01-REQ-19 — Extra keys close in B:** WHEN the user taps Extra keys while the six keys show in layout B, the deck shall hide them and restore the desktop space.
- **E01-REQ-20 — Extra keys act in B:** WHEN a finger touches an extra key in layout B, the phone app shall send that key's shortcut as story 2 does.
- **E01-REQ-21 — Kept across layouts:** WHEN the layout changes between A and B with the six keys showing, the phone app shall show them in the new layout's place.
- **E01-REQ-23 — Zoom in B:** WHEN the user taps Zoom in layout B, the phone app shall open the zoom pair left of the magnifier, over the trackpad's edge.
- **E01-REQ-24 — Trackpad touch closes Zoom:** WHEN a touch starts on layout B's trackpad outside the open pair, the phone app shall close the pair.
- **E01-REQ-24 — That touch still works:** WHEN a trackpad touch closes the Zoom pair in layout B, the phone app shall still deliver that touch to the trackpad.
- **E01-REQ-25 — Zoom closes on layout change:** WHEN the layout changes, the phone app shall close the Zoom pair.
- **E01-REQ-27 — B selectable:** The More panel shall show the B picture as selectable.
- **E01-REQ-27 — B marked:** WHILE layout B is current, the More panel shall mark the B picture with the blue outline and tick.
- **E01-REQ-27 — C not yet:** The More panel shall show the C picture "off" until story 4 makes it selectable.
- **E01-REQ-28 — Pick B:** WHEN the user taps the B picture, the phone app shall switch the deck to layout B.
- **E01-REQ-28 — Pick A:** WHEN the user taps the A picture while layout B shows, the phone app shall switch the deck to layout A.
- **E01-REQ-28 — Panel closes on pick:** WHEN the user taps a selectable layout picture, the phone app shall close the More panel.
- **E01-REQ-29 — B kept:** The phone app shall still show layout B after the app restarts.
- **E01-REQ-35 — Labels and identifiers:** Each layout B button shall carry the VoiceOver label and test identifier that EXPERIENCE.md, Accessibility Floor, lists, as in layout A.
- **E01-REQ-36 — Simulator check:** The GitHub simulator check shall cover layout B's parts, switching between A and B, and Extra keys and Zoom in B.

## Invariants & Boundaries

- Binding invariants: none; this story adds no message and changes nothing on the Mac (`INV-1` untouched).
- Must not change: layout A, its sizes and its checks (stories 1 and 2).
- Must not change: the keyboard's keys, layers and latches; in layout B only the row height changes.
- Must not change: the trackpad's gestures (move, tap, two-finger tap, two-finger scroll, tap-then-drag).
- Must not change: the Extra keys and Zoom rules from story 2, and the More panel's other rows.
- Out of this story: layout C (story 4); the desktops' contents (epic-desktop-strip); the actions of Apps, Microphone, Displays, zoom out and zoom in (later epics).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-06, -18 | iPhone Duo simulator folded to laptop with AXe (`axe hinge set <angle> --udid <UDID>`); tap `deck-more`, then `layout-b` | No button row; keyboard 198 pt tall with rows of 45; bottom area 247.5 pt: left column 44, gap 6, trackpad 537, gap 6, right column 44; five 44 × 40 buttons per column in the listed order; empty desktop space up to 521 wide, 8 pt below the trackpad's top; all within 1 pt (element frames read by the UI test) | Simulator check on GitHub |
| E01-REQ-06 (touch areas) | AXe taps at exact points (`axe tap -x … -y … --udid <UDID>`) in the gap 5 pt above and 5 pt below esc's visible key | Each tap reaches the stand-in Mac as esc | Simulator check on GitHub, taps by AXe |
| E01-REQ-18 (empty space) | AXe tap at the centre of B's empty desktop space (`axe tap -x … -y … --udid <UDID>`) | The stand-in Mac gets one click | Simulator check on GitHub, tap by AXe |
| E01-REQ-27, -28, -29 | Open More; tap `layout-c`; tap `layout-b`; open More again; restart the app; open More, tap `layout-a` | C is off and ignored; B selected, panel closed, deck in B; B marked with outline and tick; still B after restart; A back | Simulator check on GitHub |
| E01-REQ-10, -17 | In B: tap `deck-keyboard`; tap it again | Trackpad 537 × 400 with Click and Right-click 48 pt tall, 6 pt below; column frames unchanged; Keyboard reports selected and a screenshot sample of its key reads system blue (#0A84FF); then the keys come back | Simulator check on GitHub |
| E01-REQ-12, -13, -16 | In B: tap ⌘, then `key-⇥`; tap `deck-emoji`; tap `deck-apps`, `deck-mic`, `deck-displays` | Stand-in Mac gets tab with ⌘; ⌃⌘Space for Emoji, or nothing if story 1 shipped Emoji "off"; nothing for the off buttons | Simulator check on GitHub (stand-in Mac) |
| E01-REQ-19, -20, -21, -17 | In B: tap `deck-extra`; tap `extra-undo`; switch to A in More; switch back to B; tap `deck-extra` | Six keys at the trackpad's top in place of the desktop space, each 44 × 36 within 1 pt; Extra keys reports selected; stand-in Mac gets ⌘Z; in A the keys sit in the row; back in B on the trackpad; then hidden and the desktop space back | Simulator check on GitHub |
| E01-REQ-23, -24, -25 | In B: tap `deck-zoom`; slide one finger on the trackpad's left half; tap `deck-zoom`; switch layout in More | Pair 88 × 38 directly left of the magnifier, over the trackpad's right edge; Zoom reports selected; the slide closes the pair and the stand-in Mac gets pointer moves; the layout change closes it | Simulator check on GitHub |
| E01-REQ-35 | In B, read each button's accessibility label and identifier | Each matches EXPERIENCE.md, Accessibility Floor | Simulator check on GitHub |
| E01-REQ-12 (real Mac) | iPhone Duo simulator on this Mac, connected to the real Mac app, folded with AXe: pick B; tap `key-esc` and `key-⇥`; slide right on B's trackpad | The Mac's recording window logs esc (key code 53) and tab (key code 48) from the Mac app; the Mac's cursor moves at least 40 pt right | Local simulator check on this Mac (simulator test runner and AXe, `DeviceCheck/run.py` watching the Mac) |

Verify: The simulator check folds the iPhone Duo simulator with AXe, picks layout B in the More panel and measures each part against EXPERIENCE.md, Sizes on the iPhone Duo, within 1 pt; esc, tab, Extra keys and Zoom act from their new places; B is still chosen after a restart. On this Mac, the simulator connected to the real Mac app sends esc and tab from B's column and the Mac's recording window logs them.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/epic-laptop-deck.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#sizes-on-the-iphone-duo
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#touch-targets
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#button-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#keyboard-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#extra-keys
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, section Components
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layouts-b-c.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png
- design — _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png

## Notes

- Decision (2026-12-05): Detailed now, with no wait for a typing verdict on layout A; every check is automated (initiative Notes: no story may need a person; layouts B and C no longer wait).
- Decision (2026-12-05): Covers widened by the product owner with E01-REQ-12, -13, -16, -17, -20 and -24, because layout B draws those buttons and pop-outs in new places and they need checking there.
- Decision (2026-12-05): No check uses the real iPhone. What the device check did on the real phone now runs as the local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac, driven by the simulator test runner and AXe, with `DeviceCheck/run.py` and its recording window watching the Mac. It runs on this Mac, not GitHub, because it needs the real Mac app and its Screen Recording permission. The simulator has no USB cable, so no check uses the cable or the "ignore the cable" setting; Wi-Fi carries the same messages (initiative Notes, Decision 2026-12-05: no check uses the real iPhone).
- Decision (2026-12-05): Pairing in the local simulator check: the simulator has no iCloud Keychain, so the check launches the phone app with the real Mac app's key in `SIDECAR_TEST_MAC_KEY`, the simulator-only launch key the phone app already accepts (`Phone/PhoneApp.swift`, used today by `PhoneSimTests/StandInMac.swift`). How the check gets that key from the Mac app is the builder's call, for example a test-only export from the Mac app. UNVERIFIED that the simulator app then connects to the real Mac app on the same Mac; if no earlier story has proven it, this story proves it first (initiative Notes).
- Not checked on a real phone: the iPhone Duo's real bottom safe area; the simulator's model of it stands in. UNVERIFIED that they match.
- Folding and exact taps: the simulator is folded with AXe as story 1 sets up; taps at exact points use AXe (`axe tap -x … -y …`) on the simulator, taking turns with the UI test the way story 1 settles.
- Files to touch (the build confirms): `Phone/InputDeck.swift` (the layout choice and B's arrangement), `Phone/KeyboardView.swift` (45-pt rows in B), `Phone/TrackpadView.swift` (desktop space, Extra keys and the Zoom pair on the trackpad), `PhoneSimTests/SimulatorCheckUITests.swift`, `PhoneUITests/DeviceCheckUITests.swift`, `DeviceCheck/run.py`.
- Decision (2026-12-05): While the desktop space is empty (before epic-desktop-strip), a touch that starts in it is an ordinary trackpad touch (coordinator for the user, 2026-12-05).
- Risk low: layout B reuses story 1 and 2's buttons and rules; a wrong placement shows at once and changes nothing on the Mac.
