---
id: 1
type: story
title: "Type and point on layout A"
parent: epic-laptop-deck
covers: [E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-04, E01-REQ-05, E01-REQ-10, E01-REQ-11, E01-REQ-12, E01-REQ-13, E01-REQ-14, E01-REQ-15, E01-REQ-16, E01-REQ-17, E01-REQ-18, E01-REQ-26, E01-REQ-27, E01-REQ-29, E01-REQ-30, E01-REQ-31, E01-REQ-35, E01-REQ-36]
invariants: [INV-1]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/sizes-layout-a.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/button-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/fold-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/keyboard-hidden.png, _bmad-output/initiative-duobook-parity/mockups/final-layouts.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-a.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-b.png, _bmad-output/initiative-duobook-parity/mockups/previews/layout-c.png, DeviceCheck/run.py, DeviceCheck/probe.swift, PhoneUITests/DeviceCheckUITests.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift, .github/workflows/tests.yml]
after: []
refined: true
hitl: false
risk: medium
---

# Type and point on layout A

## Description

On the bent iPhone Duo, layout A gives the four-row keyboard, its button row, the Keyboard button's big trackpad, esc, tab, Emoji and the More panel with the layout picker; Extra keys and Zoom stay "off" until story 2. At the end the local simulator check on this Mac (the iPhone Duo simulator connected to the real Mac app) types on layout A while the Mac's recording window logs what arrives; no step needs a person.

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
- **E01-REQ-36 — Checks reach the controls:** WHILE the deck shows, the GitHub and local simulator checks shall reach Laptop layout and Disconnect through More, then "Connection and screen".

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
| E01-REQ-01, -02 | Laptop layout "Auto": AXe sets the hinge closed, open (180°) and to an angle inside the laptop range of SidecarKit's fold-angle rule (`axe hinge set <angle> --udid <UDID>`) | Deck and no floating … only at the laptop angle; no deck and the floating … when closed or open | Simulator check on GitHub, folded with AXe through `PhoneSimTests/fold-helper.py` |
| E01-REQ-12, -14 | Tap ⌘, then tab; hold esc 1 s | Mac side gets tab with ⌘, then ⌘ cleared; esc repeats | Simulator check (stand-in Mac) |
| E01-REQ-10, -11, -17 | Tap `deck-keyboard`; restart app; tap again | Big trackpad with Click and Right-click, button blue; still hidden after restart; keys back | Simulator check on GitHub |
| E01-REQ-16 | Tap Apps, Microphone, Displays, Zoom, Extra keys | Nothing reaches the Mac; nothing opens | Simulator check on GitHub |
| E01-REQ-26, -27, -30, -31 | Tap More; tap B; tap the picture; tap More, then "Connection and screen" | Panel with three pictures, A marked, B ignored; picture tap closes it with no click; controls panel opens | Simulator check on GitHub |
| Pairing (initiative Notes) | Local simulator check on this Mac: the iPhone Duo simulator's phone app launched with the real Mac app's key in `SIDECAR_TEST_MAC_KEY`, then the Mac tapped in the list | Within 30 s the Mac app's log names a Wi-Fi connection and a virtual display; the phone shows the Mac picture; every later row on this Mac depends on this one | Local simulator check on this Mac |
| E01-REQ-36 | Local simulator check on this Mac with the real Mac app open; Laptop layout "On", or the simulator folded to laptop with AXe | All its steps pass through `deck-keyboard` and More; a step skipped or failed for a missing Mac permission counts as failed | Local simulator check on this Mac (`DeviceCheck/run.py` driving `PhoneUITests` in the simulator, AXe through `fold-helper.py`) |
| E01-REQ-12, -14 | Simulator connected to the real Mac app: type "the quick brown fox" on layout A's keys; tap ⌘, then `key-⇥`; hold `key-esc` 1 s | The Mac's recording window (`DeviceCheck/probe.swift`) logs exactly those letters from the Mac app; tab (key code 48) with ⌘ alone, then the next key without ⌘; esc (key code 53) about 14 times, the second press 0.4–0.5 s after the first | Local simulator check on this Mac |
| E01-REQ-10 | Simulator connected to the real Mac app: tap `deck-keyboard`, slide right on the big trackpad, tap Click, tap `deck-keyboard` | The Mac's cursor moves at least 40 pt right; one click arrives; the keys come back | Local simulator check on this Mac |
| E01-REQ-31 | Simulator connected to the real Mac app: tap `deck-more`, then "Connection and screen" | Today's controls panel shows, with Laptop layout and Disconnect | Local simulator check on this Mac |
| E01-REQ-13 | Simulator connected to the real Mac app: tap `deck-emoji` | The recording window logs ⌃⌘Space (key code 49, ⌃ and ⌘ only) from the Mac app and lets that one key through; within 2 s a script reading the Mac's window list finds a new on-screen window of the emoji picker, then closes it with esc. If none appears, Emoji ships "off" (fallback) and the simulator check asserts it is off | Local simulator check on this Mac plus scripted check on the Mac |
| E01-REQ-05 | iPhone Duo simulator folded to laptop with AXe (`axe hinge set <angle> --udid <UDID>`) | The frames of the button row, each button, the four keyboard rows, a letter key and the small trackpad equal EXPERIENCE.md, Sizes on the iPhone Duo, within 1 pt, except that the trackpad is shorter by however much the bottom safe area exceeds 16 pt (the simulator keeps 34 pt, so 211.3 pt tall). A screenshot taken by AXe is kept as a record, not judged | Simulator check on GitHub and local simulator check on this mac (element frames read by the UI test) |

Verify: On this Mac, the iPhone Duo simulator connected to the real Mac app (key handed over in `SIDECAR_TEST_MAC_KEY`, driven by `DeviceCheck/run.py`, the simulator test runner and AXe) sets Laptop layout to "On", types "the quick brown fox" on layout A and the Mac's recording window logs exactly those letters, logs tab with ⌘ after a ⌘ latch and repeated esc while esc is held, sees the big trackpad move the Mac's cursor, opens More, then "Connection and screen", and measures each part of layout A against EXPERIENCE.md, Sizes on the iPhone Duo, within 1 pt. Stand-in: matching sizes stands in for "the keys are big enough"; whether they feel big enough is not tested.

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
- The iPhone Duo simulator's bottom safe area is 34 pt (measured by the 1.1 build), so only its small trackpad is shorter (211.3 pt), as EXPERIENCE.md rules. The real phone's value is not checked: UNVERIFIED.
- Decision (2026-12-05): No step needs a person and there is no typing verdict; the local simulator check and the size measurements above replace them, and stories 3 and 4 no longer wait on this story's verdict (initiative Notes: no story may need a person).
- The earlier rule that keys which feel small take height from the small trackpad has no automated trigger: the keys ship at EXPERIENCE.md's sizes, and the rule stays for any later change the user asks for.
- The local simulator check's typing and click steps need the Accessibility permission for the terminal that runs it, granted once on the Mac; without it they report FAIL.
- The 1.1 build opened the emoji picker with a scripted ⌃⌘Space on the Mac (window owner "Emoji & Symbols"); that ⌃⌘Space sent from the phone app opens it is still UNVERIFIED until the local simulator check's Emoji step passes.
- Not automated: the deck appearing from the real hinge sensor when the phone is bent. The simulator checks fold the simulator with AXe as the stand-in.
- Decision (2026-12-05): This story moves the simulator check's folding from `PhoneSimTests/SimulatorHinge.swift` (private Apple interfaces) to AXe: `axe hinge set <angle> --udid <UDID>` (closed, open, tabletop or 0–180 degrees). Every fold in the simulator check switches, including today's folding test, and the GitHub simulator job installs AXe with `brew install cameroncooke/axe/axe` in `.github/workflows/tests.yml` (initiative Notes, Decision 2026-12-05).
- How the test and AXe take turns (built in 1.1): the test sends one line over the Mac's loopback to `PhoneSimTests/fold-helper.py`, which runs the AXe command and answers; no helper reachable is a failure.
- Decision (2026-12-05): Turning moves to AXe too: `axe rotate left|right --udid <UDID>` replaces `SimulatorHinge.orient`, and the check reads the orientation back with `axe displays --udid <UDID> --verbose`. Once nothing uses it, this story deletes `PhoneSimTests/SimulatorHinge.swift` and runs `xcodegen generate`, so the simulator check no longer relies on private Apple interfaces (coordinator, 2026-12-05).
- Tests that change: today both checks tap the "Trackpad" key and the "Keyboard" bar (4 lines in 2 files) and open the controls with the floating …; all of these move to `deck-keyboard` and More.
- The GitHub simulator check runs on GitHub, not on the user's Mac (user, 2026-12-05). The local simulator check runs on this Mac because it needs the real Mac app and its Screen Recording permission.
- Decision (2026-12-05): No check uses the real iPhone. Every device-check step of this story runs as the local simulator check: the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app on the same Mac, its phone app launched with the Mac app's key in `SIDECAR_TEST_MAC_KEY`, driven by the simulator test runner and AXe, with `DeviceCheck/run.py` and its recording window watching the Mac. The simulator has no USB cable; no step uses it (initiative Notes, Decision 2026-12-05: no check uses the real iPhone). UNVERIFIED that the simulator app connects to the real Mac app; this story proves it first.
- Follow-up build pass (story 1.1 was built for the real iPhone): (1) `DeviceCheck/run.py` targets the booted iPhone Duo simulator instead of a phone found with devicectl: build, install and launch there, start `fold-helper.py` for it, and launch the phone app with the real Mac app's key in `SIDECAR_TEST_MAC_KEY`; how the check gets that key from the Mac app is the builder's call, for example a test-only export. (2) `PhoneUITests/DeviceCheckUITests.swift` runs its phases (steps 2, 7, 8, 10, 11, A1 to A6, 16, 17, 13a) in that simulator; A5 (sizes) accepts the simulator's bottom safe area as in the E01-REQ-05 row. (3) Drop the cable half of step 13a and the cable and "unlock the phone" wording in `run.py` and the plan's operator steps. (4) Run the local simulator check once and settle the plan's deferred items: Emoji from the phone (A4) and the device-check steps never run. (5) GitHub still has to run the simulator job once (fold fully shut). `AGENTS.md` and the device checklist outside this folder still describe the real-phone check; the follow-up updates them.
- Risk medium: this replaces the keyboard the user types with every day.
