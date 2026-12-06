---
id: 1
type: story
title: "Type and point on layout A"
parent: epic-laptop-deck
covers: [E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-04, E01-REQ-05, E01-REQ-10, E01-REQ-11, E01-REQ-12, E01-REQ-13, E01-REQ-14, E01-REQ-15, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-26, E01-REQ-27, E01-REQ-29, E01-REQ-30, E01-REQ-31, E01-REQ-35, E01-REQ-36]
invariants: [INV-1]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layout-a.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/fold-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png, _bmad-output/initiative-duobook-parity/mockups/final-layouts.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-a.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png]
after: []
refined: true
hitl: true
risk: medium
---

# Type and point on layout A

## Description

On the bent iPhone Duo, layout A gives the four-row keyboard, its button row, the Keyboard button's big trackpad, esc, tab, Emoji and the More panel with the layout picker; Extra keys and Zoom stay "off" until story 2. At the end the user runs the device check and types on layout A on the real phone to judge the key size.

## Requirements

- **E01-REQ-01 — Deck appears:** WHILE the phone is bent like a laptop or Laptop layout is "On", the phone app shall show layout A's deck below the fold.
- **E01-REQ-01 — No deck folded or flat:** IF the phone is folded, open flat or held sideways with Laptop layout on "Auto", THEN the phone app shall show no deck.
- **E01-REQ-02 — Floating … hides:** WHILE the deck shows, the phone app shall hide the floating … button on the Mac picture.
- **E01-REQ-02 — Floating … stays:** WHILE no deck shows, the phone app shall show the floating … button as today.
- **E01-REQ-03 — Default layout:** WHEN no layout has been picked, the phone app shall show layout A.
- **E01-REQ-04 — Four rows:** The keyboard shall show four rows in the letters, 123 and #+= layers.
- **E01-REQ-04 — Arrows in the bottom row:** The keyboard's bottom row shall end with the ←, ↑, ↓ and → keys, with ↑ above ↓.
- **E01-REQ-04 — No Trackpad key:** The keyboard shall have no "Trackpad" key.
- **E01-REQ-05 — Order of parts:** In layout A, the deck shall show the button row, the keyboard and the small trackpad, from top to bottom.
- **E01-REQ-05 — Button row order:** Layout A's button row shall hold Apps, Microphone, Keyboard, esc, tab, the desktop space, Emoji, Displays, Zoom, Extra keys and More, left to right.
- **E01-REQ-05 — Sizes:** The deck shall give each part of layout A the size in EXPERIENCE.md, Sizes on the iPhone Duo.
- **E01-REQ-10 — Hide the keys:** WHEN the user taps the Keyboard button, the deck shall swap the keyboard and small trackpad for the big trackpad with Click and Right-click.
- **E01-REQ-10 — Show the keys:** WHEN the user taps the Keyboard button while the big trackpad shows, the deck shall bring the keyboard and small trackpad back.
- **E01-REQ-10 — Small trackpad:** The small trackpad shall show no Click button, no Right-click button and no hint line.
- **E01-REQ-11 — Keyboard choice kept:** The phone app shall keep the keyboard-hidden choice when the deck goes away and when the app restarts.
- **E01-REQ-12 — esc and tab send:** WHEN a finger touches esc or tab, the phone app shall send that key to the Mac with any latched or held modifier.
- **E01-REQ-12 — Latch clears:** WHEN the finger lifts from esc or tab, the phone app shall clear a latched modifier that is not locked.
- **E01-REQ-13 — Emoji:** WHEN a finger lifts from the Emoji button, the phone app shall open the emoji picker on the Mac.
- **E01-REQ-13 — Emoji fallback:** IF the Mac's emoji picker does not open from the phone, THEN the Emoji button shall show "off" until a later fix.
- **E01-REQ-14 — esc and tab repeat:** WHILE a finger stays on esc or tab, the phone app shall repeat that key after 0.45 s, 25 times a second.
- **E01-REQ-15 — Slide off:** IF a finger slides off the Keyboard, Emoji or More button before lifting, THEN the phone app shall take no action.
- **E01-REQ-16 — Unwired buttons:** The Apps, Microphone, Displays, Zoom and Extra keys buttons shall show "off" at 35% strength and ignore touches.
- **E01-REQ-16 — Vibration:** WHEN a finger touches a deck button that is not off, the phone shall give a light vibration.
- **E01-REQ-17 — Keyboard button on:** WHILE the big trackpad shows, the phone app shall show the Keyboard button in system blue.
- **E01-REQ-17 — More button on:** WHILE the More panel is open, the phone app shall show the More button in system blue.
- **E01-REQ-18 — Desktop space:** The button row shall keep the desktop space empty.
- **E01-REQ-26 — More panel opens:** WHEN the user taps More, the phone app shall raise the More panel over the deck, leaving the Mac picture visible.
- **E01-REQ-26 — Reduce Motion:** WHILE Reduce Motion is on, the phone app shall show the deck and the More panel without sliding.
- **E01-REQ-27 — Layout pictures:** The More panel shall show the three preview pictures labelled "A · Button row", "B · Side buttons" and "C · Icons on trackpad".
- **E01-REQ-27 — Current layout marked:** The More panel shall mark layout A with a blue outline and a tick.
- **E01-REQ-27 — B and C not yet:** The More panel shall show the B and C pictures "off" until stories 3 and 4 make them selectable.
- **E01-REQ-29 — Layout saved:** The phone app shall save the current layout so it is still shown after the app restarts.
- **E01-REQ-30 — Close without change:** WHEN the user taps Done, taps the Mac picture or swipes down, the phone app shall close the More panel.
- **E01-REQ-30 — No click through:** IF the user taps the Mac picture while the More panel is open, THEN the phone app shall send no click to the Mac.
- **E01-REQ-30 — Panel closes with the deck:** WHEN the deck goes away, the phone app shall close the More panel.
- **E01-REQ-31 — Connection and screen:** WHEN the user taps "Connection and screen", the phone app shall open today's controls panel with its contents unchanged.
- **E01-REQ-35 — Labels and identifiers:** Each layout A button shall carry the VoiceOver label and test identifier that EXPERIENCE.md, Accessibility Floor, lists.
- **E01-REQ-36 — Simulator check:** The GitHub simulator check shall cover layout A's keys, esc, tab, the Keyboard button swap and the More panel.
- **E01-REQ-36 — Checks reach the controls:** WHILE the deck shows, the simulator and device checks shall reach Laptop layout and Disconnect through More, then "Connection and screen".

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility): esc, tab and Emoji use the existing key message; this story adds no message type.
- Must not change: the trackpad's gestures (move, tap, two-finger tap, two-finger scroll, tap-then-drag).
- Must not change: holding the space bar turns the keyboard into a trackpad until the finger lifts.
- Must not change: letter keys, ⇧, ⌃, ⌥, ⌘ (tap to latch, double-tap to lock), and the 123 and #+= layers' keys.
- Must not change: the folded and flat screens, and today's controls panel (status, Laptop layout Auto/On/Off, edge margin, Hide, Disconnect).
- Out of this story: Extra keys, the Zoom pop-out and the swipe switch (story 2); layouts B and C (stories 3 and 4); the actions of Apps, Microphone, Displays and the desktops (later epics).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-04 | Each layer (letters, 123, #+=) | 4 rows, each 10 units wide; no "Trackpad" key; bottom row ends ← ↑ ↓ → | SidecarKit test (`swift test`) |
| E01-REQ-01, -02, -03, -05 | Laptop layout "On", fresh install | Layout A's button row, keys and small trackpad show; no floating … | Simulator check on GitHub |
| E01-REQ-01, -02 | Laptop layout "Off" | No deck; floating … shows | Simulator check on GitHub |
| E01-REQ-12, -14 | Tap ⌘, then tab; hold esc 1 s | Mac side gets tab with ⌘, then ⌘ cleared; esc repeats | Simulator check (stand-in Mac) |
| E01-REQ-10, -11, -17 | Tap `deck-keyboard`; restart app; tap again | Big trackpad with Click and Right-click, button blue; still hidden after restart; keys back | Simulator check on GitHub |
| E01-REQ-16 | Tap Apps, Microphone, Displays, Zoom, Extra keys | Nothing reaches the Mac; nothing opens | Simulator check on GitHub |
| E01-REQ-26, -27, -30, -31 | Tap More; tap B; tap the picture; tap More, then "Connection and screen" | Panel with three pictures, A marked, B ignored; picture tap closes it with no click; controls panel opens | Simulator check on GitHub |
| E01-REQ-36 | Device check with the Mac app open and the phone unlocked | All its steps pass through `deck-keyboard` and More | Device check, run by the user |
| E01-REQ-13 | Tap Emoji with a text field focused on the Mac | The Mac's emoji picker opens; if not, Emoji shows "off" (fallback) | The user, real Mac and phone |
| E01-REQ-05 | Bend the real iPhone Duo | Deck matches mockups/sizes-layout-a.png | The user, side by side with the picture |

Verify: On the real iPhone Duo bent like a laptop, the user types a sentence into a Mac app, taps esc and tab, swaps to the big trackpad and back, opens More, then "Connection and screen", and says whether the keys are big enough.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/epic-laptop-deck.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#sizes-on-the-iphone-duo
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#every-deck-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#keyboard
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#keyboard-button
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layout-a.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png
- design — _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/layout-a.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png
- design — _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#trackpad

## Notes

- Decision (2026-12-05): IF ⌃⌘Space sent from the phone does not open the Mac's emoji picker, THEN Emoji ships "off" and the picker moves to a later fix; the story is not held up (user).
- Assumption: Emoji opens the picker by sending ⌃⌘Space as an ordinary key press. UNVERIFIED.
- Assumption: The iPhone Duo's bottom safe area is at most 16 pt; if more, only the trackpad gets shorter. UNVERIFIED.
- Person's steps (hitl): 1) run the device check on the real phone and Mac; 2) type on layout A and give a verdict on key size. If the keys feel small, they take height from the small trackpad before this story is closed; the buttons keep their sizes (user, 2026-12-05). The verdict goes into the epic's Notes as a dated Decision, and stories 3 and 4 are detailed after it.
- Tests that change: today both checks tap the "Trackpad" key and the "Keyboard" bar (4 lines in 2 files) and open the controls with the floating …; all of these move to `deck-keyboard` and More.
- The simulator check runs on GitHub, not on the user's Mac (user, 2026-12-05).
- Risk medium: this replaces the keyboard the user types with every day.
