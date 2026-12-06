---
id: 4
type: story
title: "Layout C: icons on the trackpad"
parent: epic-laptop-deck
covers: [E01-REQ-07, E01-REQ-08, E01-REQ-09, E01-REQ-10, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-19, E01-REQ-23, E01-REQ-24, E01-REQ-27, E01-REQ-28, E01-REQ-29, E01-REQ-35, E01-REQ-36]
invariants: []
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layouts-b-c.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png, _bmad-output/initiative-duobook-parity/mockups/layout-c-options.png, _bmad-output/initiative-duobook-parity/mockups/final-layouts.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png, DeviceCheck/run.py, DeviceCheck/probe.swift, PhoneUITests/DeviceCheckUITests.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift]
after: [3]
refined: true
hitl: false
risk: medium
---

# Layout C: icons on the trackpad

## Description

Layout C becomes selectable in the More panel: the keyboard sits above a full-width trackpad with plain icons along its left and right edges that answer only a touch that starts on them, reusing layout B's placement of the desktop space, Extra keys and Zoom pop-out. Every check is automated; no step needs a person.

## Requirements

- **E01-REQ-07 — Order of parts:** In layout C, the deck shall show the keyboard above a trackpad 625 pt wide, with no buttons beside it.
- **E01-REQ-07 — Left icons:** Layout C's trackpad shall show esc, tab, Apps, Microphone and Keyboard as icons along its left edge, top to bottom.
- **E01-REQ-07 — Right icons:** Layout C's trackpad shall show Emoji, Displays, Zoom, Extra keys and More as icons along its right edge, top to bottom.
- **E01-REQ-07 — Plain icons:** In layout C, the deck shall draw each button as a plain icon with no box, as DESIGN.md, Components, gives.
- **E01-REQ-07 — Sizes:** The deck shall give each part of layout C the size in EXPERIENCE.md, Sizes on the iPhone Duo.
- **E01-REQ-08 — Icon touch:** WHEN a touch starts inside an icon's 44 × 44 pt touch area, the phone app shall treat that touch as a press of the icon.
- **E01-REQ-08 — Same action as A:** WHEN an icon is pressed, the phone app shall perform that button's action with the timing EXPERIENCE.md, Every deck button, gives.
- **E01-REQ-08 — Slide off an icon:** IF a finger slides off an icon that acts on lift before lifting, THEN the phone app shall take no action.
- **E01-REQ-09 — Trackpad keeps its touch:** IF a touch starts on layout C's trackpad outside every icon, THEN the phone app shall keep it a trackpad touch until it lifts.
- **E01-REQ-09 — No press when crossing:** WHILE a trackpad touch slides over an icon or the desktop space, the phone app shall not press anything there.
- **E01-REQ-09 — Crossing extra keys:** WHILE a trackpad touch slides over the open extra keys, the phone app shall not press them.
- **E01-REQ-10 — Big trackpad in C:** WHEN the user taps Keyboard in layout C, the deck shall show the big trackpad, with its icons, above Click and Right-click.
- **E01-REQ-16 — Unwired icons:** In layout C, the Apps, Microphone, Displays, zoom out and zoom in icons shall show "off" and ignore touches until their epics wire them.
- **E01-REQ-16 — Off icon swallows the touch:** IF a touch starts on an "off" icon, THEN the phone app shall send nothing for that touch.
- **E01-REQ-17 — On state in C:** WHILE a button's panel, pop-out or mode is active, layout C shall show its icon in system blue.
- **E01-REQ-18 — Desktop space in C:** The deck shall keep an empty desktop space at the top of layout C's trackpad, 8 pt down, centred, up to 513 pt wide.
- **E01-REQ-18 — Empty space is trackpad:** WHEN a touch starts in layout C's empty desktop space, the phone app shall treat it as a trackpad touch.
- **E01-REQ-19 — Extra keys in C:** WHEN the user taps Extra keys in layout C, the deck shall show the six keys in the trackpad's desktop space.
- **E01-REQ-23 — Zoom in C:** WHEN the user taps Zoom in layout C, the phone app shall open the zoom pair directly left of the magnifier icon, over the trackpad.
- **E01-REQ-24 — Trackpad touch closes Zoom:** WHEN a touch starts on layout C's trackpad outside the open pair and every icon, the phone app shall close the pair.
- **E01-REQ-24 — That touch still works:** WHEN a trackpad touch closes the Zoom pair in layout C, the phone app shall still deliver that touch to the trackpad.
- **E01-REQ-27 — C selectable:** The More panel shall show the C picture as selectable.
- **E01-REQ-27 — C marked:** WHILE layout C is current, the More panel shall mark the C picture with the blue outline and tick.
- **E01-REQ-28 — Pick C:** WHEN the user taps the C picture, the phone app shall switch the deck to layout C and close the More panel.
- **E01-REQ-29 — C kept:** The phone app shall still show layout C after the app restarts.
- **E01-REQ-35 — Labels and identifiers:** Each layout C icon shall carry the VoiceOver label and test identifier that EXPERIENCE.md, Accessibility Floor, lists, as in layout A.
- **E01-REQ-36 — Simulator check:** The GitHub simulator check shall cover layout C's parts, picking C, the icon touch rule, and Extra keys and Zoom in C.

## Invariants & Boundaries

- Binding invariants: none; this story adds no message and changes nothing on the Mac (`INV-1` untouched).
- Must not change: layouts A and B, their sizes and their checks (stories 1 to 3).
- Must not change: the trackpad's gestures outside the icons (move, tap, two-finger tap, two-finger scroll, tap-then-drag).
- Must not change: the keyboard's keys, layers and latches; in layout C only the row height changes.
- Out of this story: the desktops' contents (epic-desktop-strip); the actions of Apps, Microphone, Displays, zoom out and zoom in (later epics).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-08, -09, -16, -18 | Touch paths given to the touch rule: starts inside an icon's area; starts 1 pt outside and crosses an icon; starts in the empty desktop space; starts on an off icon; crosses the open extra keys | Icon; trackpad for the whole path; trackpad; swallowed; trackpad for the whole path | SidecarKit test (`swift test`) of the touch rule |
| E01-REQ-07, -18 | iPhone Duo simulator folded to laptop with AXe (`axe hinge set <angle> --udid <UDID>`); tap `deck-more`, then `layout-c` | Keyboard 202 pt tall with rows of 46; trackpad 625 × 243.5; five icons per side, evenly spaced, each with a 44 × 44 touch area and a 23-pt picture, the touch areas 12 pt in from the trackpad's left and right edges; empty desktop space up to 513 wide, 8 pt down; all within 1 pt | Simulator check on GitHub (element frames) |
| E01-REQ-08 (edge) | AXe taps at exact points (`axe tap -x … -y … --udid <UDID>`) 2 pt inside and 2 pt outside the esc icon's touch area | Inside: the stand-in Mac gets esc; outside: it gets a click and no esc | Simulator check on GitHub, taps by AXe |
| E01-REQ-09 (crossing) | AXe swipe (`axe swipe --start-x … --start-y … --end-x … --end-y … --udid <UDID>`) starting on the trackpad 10 pt right of the left icons' touch areas and sliding left across the esc icon | The stand-in Mac gets pointer moves only: no esc, no click | Simulator check on GitHub, swipe by AXe |
| E01-REQ-09 (extra keys) | Extra keys open; AXe swipe starting in the trackpad's middle and sliding up across the six keys | The stand-in Mac gets pointer moves only: no shortcut | Simulator check on GitHub, swipe by AXe |
| E01-REQ-16 (off icon) | AXe tap at the Apps icon's centre; AXe swipe starting on the Apps icon and sliding 100 pt into the trackpad | Nothing reaches the stand-in Mac: no click, no pointer move | Simulator check on GitHub, taps by AXe |
| E01-REQ-18 (empty space) | AXe tap at the centre of C's empty desktop space | The stand-in Mac gets one click | Simulator check on GitHub, tap by AXe |
| E01-REQ-09 (two fingers) | AXe two-finger tap (`axe gesture two-finger-tap -x … -y … --x2 … --y2 … --udid <UDID>`) in the trackpad's middle, between the icon columns | The stand-in Mac gets one right-click | Simulator check on GitHub, tap by AXe |
| E01-REQ-08 (slide off) | AXe swipe from the More icon's centre to 40 pt right of it, then lift | The More panel does not open | Simulator check on GitHub, swipe by AXe |
| E01-REQ-10, -16, -17 | In C: tap `deck-apps`, `deck-mic`, `deck-displays`; tap `deck-keyboard`; tap it again | Nothing reaches the stand-in Mac for the off icons; trackpad 625 × 400 with the icons, Click and Right-click below; Keyboard reports selected and a screenshot sample of its icon reads system blue (#0A84FF); keys back | Simulator check on GitHub |
| E01-REQ-19, -23, -24 | In C: tap `deck-extra`; tap `deck-extra`; tap `deck-zoom`; slide one finger on the trackpad's middle | Six keys at the trackpad's top in place of the desktop space, then gone; pair 88 × 38 directly left of the magnifier icon; the slide closes the pair and the stand-in Mac gets pointer moves | Simulator check on GitHub |
| E01-REQ-27, -28, -29 | Open More; tap `layout-c`; open More; restart the app | C selectable; deck in C, panel closed; C marked with outline and tick; still C after restart | Simulator check on GitHub |
| E01-REQ-35 | In C, read each icon's accessibility label and identifier | Each matches EXPERIENCE.md, Accessibility Floor | Simulator check on GitHub |
| E01-REQ-08, -09 (real Mac) | iPhone Duo simulator on this Mac, connected to the real Mac app, folded with AXe: pick C; the same AXe edge taps and crossing swipe | The Mac's recording window logs esc (key code 53) only for the inside tap, a click for the outside tap, and only cursor moves for the swipe | Local simulator check on this Mac (simulator test runner and AXe, `DeviceCheck/run.py` watching the Mac) |

Verify: The simulator check folds the simulator with AXe and picks layout C; each part measures as EXPERIENCE.md, Sizes on the iPhone Duo, gives within 1 pt; AXe taps just inside an icon's touch area press it and just outside give a trackpad click; an AXe swipe that starts on the trackpad and crosses an icon sends only cursor moves. On this Mac, the simulator connected to the real Mac app repeats the edge taps and the crossing swipe, and the Mac's recording window logs the same results.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/epic-laptop-deck.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#sizes-on-the-iphone-duo
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#touch-targets
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#trackpad
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#button-states
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#zoom-pop-out
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#extra-keys
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, sections Colors and Components
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layouts-b-c.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/popouts.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png
- design — _bmad-output/initiative-duobook-parity/mockups/layout-c-options.png, option 3
- design — _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png

## Notes

- Decision (2026-12-05): Detailed now, with no wait for a typing verdict on layout A; every check is automated (initiative Notes: no story may need a person; layouts B and C no longer wait).
- Decision (2026-12-05): Covers widened by the product owner with E01-REQ-16, -17, -24, -27, -28 and -29, because layout C becomes selectable and draws every button as an icon with its own states.
- Decision (2026-12-05): No check uses the real iPhone. What the device check did on the real phone now runs as the local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac, driven by the simulator test runner and AXe, with `DeviceCheck/run.py` and its recording window watching the Mac. It runs on this Mac, not GitHub, because it needs the real Mac app and its Screen Recording permission. The simulator has no USB cable, so no check uses the cable or the "ignore the cable" setting; Wi-Fi carries the same messages (initiative Notes, Decision 2026-12-05: no check uses the real iPhone).
- Decision (2026-12-05): Pairing in the local simulator check: the simulator has no iCloud Keychain, so the check launches the phone app with the real Mac app's key in `SIDECAR_TEST_MAC_KEY`, the simulator-only launch key the phone app already accepts (`Phone/PhoneApp.swift`, used today by `PhoneSimTests/StandInMac.swift`). How the check gets that key from the Mac app is the builder's call, for example a test-only export from the Mac app. UNVERIFIED that the simulator app then connects to the real Mac app on the same Mac; if no earlier story has proven it, this story proves it first (initiative Notes).
- Not checked on a real phone: how the icons and the touch rule feel under a real finger; AXe's synthetic touches stand in.
- Folding and exact touches: the simulator is folded with AXe as story 1 sets up; taps, two-finger taps and swipes at exact points use AXe on the simulator, taking turns with the UI test the way story 1 settles.
- Files to touch (the build confirms): `Phone/TrackpadView.swift` (icons on the trackpad and the touch rule), `Phone/InputDeck.swift` (C's arrangement), `Phone/KeyboardView.swift` (46-pt rows in C), a new SidecarKit file for the touch rule with its test under `SidecarKit/Tests`, `PhoneSimTests/SimulatorCheckUITests.swift`, `PhoneUITests/DeviceCheckUITests.swift`, `DeviceCheck/run.py`. Run `xcodegen generate` if an app source file is added.
- Decision (2026-12-05): The 12 pt in EXPERIENCE.md, Sizes (layout C), runs from the trackpad's edge to the icon's 44 × 44 touch area (coordinator for the user, 2026-12-05).
- Decision (2026-12-05): A touch that starts on an "off" icon is swallowed: it does nothing and never becomes a trackpad touch (coordinator for the user, 2026-12-05).
- Decision (2026-12-05): A trackpad touch already moving passes over the open extra keys without pressing them, as over icons and the desktop space (coordinator for the user, 2026-12-05).
- Decision (2026-12-05): While the desktop space is empty (before epic-desktop-strip), a touch that starts in it is an ordinary trackpad touch (coordinator for the user, 2026-12-05).
- Risk medium: the touch rule decides whether a drag on the trackpad presses buttons by accident, which the user would feel on every drag.
