---
name: Laptop deck
status: final
updated: 2026-12-05
sources:
  - ../epic-laptop-deck.md
  - ../../../initiative-duobook-parity.md
  - DESIGN.md
  - ../../../mockups/final-layouts.png
  - ../../../mockups/previews/
  - ../../../mockups/desktop-styles.png
  - ../../../mockups/layout-c-options.png
  - ../../../../../Phone/InputDeck.swift
  - ../../../../../Phone/KeyboardView.swift
  - ../../../../../Phone/TrackpadView.swift
  - ../../../../../Phone/PhoneApp.swift
  - ../../../../../SidecarKit/Sources/SidecarKit/Keyboard.swift
---

# Laptop deck — Experience

The deck is the bottom half of the iPhone Duo's open screen when the phone is bent like a laptop. This file says what every part of it does. The mockups in [mockups/](mockups/) show it; this file wins where they differ. The approved pictures ([final-layouts.png](../../../mockups/final-layouts.png) and the others listed in `sources`) stay settled; this file fills in what they leave out.

## Foundation

- One surface: the iPhone Duo's inner screen, 669 × 951 pt (2007 × 2853 pixels, scale 3), held tall with the fold across the middle. Measured from the iPhone Duo simulator (`xcrun simctl io … enumerate`).
- The cover screen (folded) is 466 × 678 pt. It never shows the deck.
- Dark only, as today (`InputDeck` forces dark mode).
- Three layouts: **A · Button row** (default), **B · Side buttons**, **C · Icons on the trackpad**. The user picks one in the More panel.
- The deck replaces today's keyboard strip (esc, tab, arrows, "Trackpad") and today's "Keyboard" bar above the big trackpad.
- In laptop mode the floating … button on the Mac picture hides; the deck's More button replaces it (user, 2026-12-05).

## Information Architecture

| Surface | Reached from | Purpose | Covers (epic "Done when") |
| --- | --- | --- | --- |
| Deck, layout A, B or C | Bending the phone (setting "Auto") or setting "On" | Keyboard, trackpad, buttons and desktops at once | Each layout matches final-layouts.png |
| Big trackpad (keyboard hidden) | Keyboard button | Trackpad takes the keys' room | Keyboard button swaps keyboard and big trackpad |
| Zoom pop-out | Zoom (magnifier) button | Zoom out / zoom in pair | Zoom magnifier's pop-out (actions: epic-picture-zoom) |
| Extra keys | Extra keys button | Undo, Redo, Copy, Paste, volume down, volume up | Extra keys act on the Mac |
| More panel | More (…) button | Layout picker, three-finger swipe setting | "…" menu switches layouts with preview pictures |
| Today's controls panel | "Connection and screen" row in the More panel (laptop mode); floating … button (folded or flat) | Status, Laptop layout Auto/On/Off, edge margin, Hide, Disconnect — unchanged | — |
| Three-finger swipe feedback | Three fingers sliding left or right on the trackpad | Undo / Redo on the Mac | Optional three-finger swipe |

Non-UI parts of this epic: sending Emoji, esc, tab and the extra keys to the Mac uses the existing key messages; the architecture or build plan decides the codes.

→ [mockups/sizes-layout-a.png](mockups/sizes-layout-a.png), [mockups/sizes-layouts-b-c.png](mockups/sizes-layouts-b-c.png)

## Sizes on the iPhone Duo

The picture sits above the fold line (475.5 pt from the top), 16 pt from the edges, as today. The deck sits below it: 637 pt wide, 16 pt from each side and from the bottom, so 459.5 pt tall. UNVERIFIED: the phone's bottom safe area. If it is more than 16 pt, the deck is shorter by the difference and only the trackpad shrinks.

Keyboard columns: 10 units across 637 pt, 63.1 pt per unit, 6-pt gaps, so a letter key is 58 pt wide in every layout. Bottom row units: 123 1.1 · ⌃ 0.85 · ⌥ 0.85 · ⌘ 0.95 · space 2.9 · return 1.35 · ← 0.65 · ↑↓ 0.7 (two half-height keys) · → 0.65. Rows above it stay as today (letters; a-row centred with half-unit spaces; ⇧ 1.5 and ⌫ 1.5).

Layout A is final. Layouts B and C are provisional: the user types on layout A on the real phone (story 1) before B and C are detailed. If the keys feel small, they get taller by taking height from the trackpad first; the buttons keep their sizes (user, 2026-12-05). Superseded (user, 2026-12-05): no story waits on a person, so B and C no longer wait for a typing check; all three layouts ship at these sizes, and the user can try them any time and ask for changes.

**Layout A** (top to bottom inside the deck)

| Part | Height | Detail |
| --- | --- | --- |
| Gap | 6 | |
| Button row | 40 | Slots left to right: Apps 40 · Microphone 40 · Keyboard 40 · esc 50 · tab 50 · desktop strip 217 · Emoji 40 · Displays 40 · Zoom 40 · Extra keys 40 · More 40 (= 637) |
| Gap | 6 | |
| Keyboard | 170 | 4 rows of 38 with 6-pt gaps |
| Gap | 8 | |
| Trackpad | 229.5 | 625 wide, 6 pt in from each side |

**Layout B**

| Part | Height | Detail |
| --- | --- | --- |
| Gap | 6 | |
| Keyboard | 198 | 4 rows of 45 |
| Gap | 8 | |
| Bottom area | 247.5 | Left column 44 · gap 6 · trackpad 537 · gap 6 · right column 44. Five 44 × 40 buttons per column, about 12 pt apart. Left: esc, tab, Apps, Microphone, Keyboard. Right: Emoji, Displays, Zoom, Extra keys, More |

**Layout C**

| Part | Height | Detail |
| --- | --- | --- |
| Gap | 6 | |
| Keyboard | 202 | 4 rows of 46 |
| Gap | 8 | |
| Trackpad | 243.5 | 625 wide. Icons 12 pt in from the left and right edges, five per side, evenly spaced, same order as B |

**Desktop strip:** at the top of the trackpad, 8 pt down, centred: up to 521 pt wide (B), 513 (C), 609 (A with Extra keys open). In A's row it uses the 217-pt slot.

**Keyboard hidden:** the keys go; the trackpad grows into their room. Click and Right-click (48 pt tall, today's style) sit 6 pt below it. Trackpad: A 625 × 354, B 537 × 400, C 625 × 400 pt.

## Touch Targets

Apple suggests at least 44 × 44 pt for anything tapped. A target includes the gaps around it: a gap belongs to the nearest target, as the keyboard does today (up to 12 pt away).

| Target | Touch area | Meets 44 × 44? |
| --- | --- | --- |
| Letter key, A / B / C | about 63 × 44 / 63 × 51 / 63 × 52 | Yes |
| ↑ or ↓ key (each) | about 44 × 20 (A), 44 × 24 (B, C) | **No — smallest on the deck** |
| Round button (A) | 40 × 46 | Width 4 pt short |
| esc / tab (A) | 50 × 46 | Yes |
| Side button (B) | 44 × 52 | Yes |
| Icon (C) | 44 × 44 | Yes |
| Desktop tile | 32 × 46 (A row), 32 × 40 (trackpad) | **No** |
| Extra key in A's row | 36 × 46 | Width 8 pt short |
| Extra key on the trackpad (B, C, A) | 50 × 44 | Yes |
| Zoom out / zoom in | 40 × 40 | Slightly short |
| Layout picture in the More panel | 182 × 285 | Yes |

Today's letter keys are about 58 × 90 pt because the keyboard fills the whole half. In every approved layout they become 38–46 pt tall, close to the iPhone's own keyboard. Decided (user, 2026-12-05): layout A is story 1, and the user types on it on the real iPhone Duo before B and C are detailed. If the keys feel small, they grow by taking height from the trackpad first. Superseded (user, 2026-12-05): no story waits on a person, so B and C no longer wait for a typing check; all three layouts ship at these sizes, and the user can try them any time and ask for changes.

## Component Patterns

### Every deck button

- The phone gives a light vibration when a finger touches a button that is not off, as the keys do today.
- A button that acts like a key (esc, tab, Undo, Redo, volume down, volume up) acts when the finger touches it. It repeats after 0.45 s, 25 times a second, while the finger stays down.
- Copy and Paste act when the finger touches them. They do not repeat.
- Every other button acts when the finger lifts. If the finger slides off the button first, nothing happens.
- esc and tab use a latched or held ⌘, ⌥, ⌃ or ⇧, then clear the latch, as letter keys do. Example: tap ⌘, then tab, to switch apps.
- The extra keys send only their own shortcut (Undo ⌘Z, Redo ⇧⌘Z, Copy ⌘C, Paste ⌘V, volume keys). They ignore and keep a latched modifier.
- A button whose action belongs to a later epic shows "off" until that epic wires it: Apps, Microphone, Displays, zoom out, zoom in, desktop tiles.

### Button states

| State | When | Look (A / B / C) |
| --- | --- | --- |
| Normal | at rest | A: `{colors.key-function}` circle. B: key. C: icon at `{colors.icon-on-trackpad}` |
| Pressed | finger down | A, B: background `{colors.key-pressed}`. C: icon full white with `{colors.icon-pressed-halo}` circle |
| Held | finger stays down | Same look as pressed. Key-like buttons repeat; others wait for the lift |
| On / open | its panel, pop-out or mode is active | A, B: background `{colors.on}`. C: icon `{colors.on}` |
| Off | not available | `{opacity.off}`; no vibration; ignores touches |

Which buttons have "on": Apps (list open), Microphone (listening), Keyboard (keyboard hidden), Displays (sheet open), Zoom (pop-out open), Extra keys (keys shown), More (panel open). esc, tab and Emoji have no "on". → [mockups/button-states.png](mockups/button-states.png)

### Keyboard

- Four rows: today's three letter rows plus a bottom row that now holds the arrow keys (see Sizes). The top strip and its "Trackpad" key go.
- The 123 and #+= layers keep the same four-row shape.
- Holding the space bar still turns the keyboard into a trackpad until the finger lifts.

### Keyboard button

- Tap: hide the keys and show the big trackpad. The button turns on (blue).
- Tap again: bring the keys back. The button turns normal.
- The choice is kept when the deck goes away and when the app restarts, as today's `deckMode` is.

### Trackpad

- Gestures stay as today: one finger moves, tap clicks, two-finger tap right-clicks, two fingers scroll, tap-then-drag drags.
- The small trackpad (keys showing) has no Click or Right-click buttons. The big trackpad keeps them.
- Today's hint line "Tap to click · two fingers to scroll or right-click" goes.
- Layout C: a touch that starts on an icon belongs to the icon. A touch that starts elsewhere stays a trackpad touch, even when it slides over an icon or the desktop strip.

### Desktop strip

- Shows the phone screen's desktops in order. The current one is a blue tile with "Desktop N" in a pill; the others are grey tiles.
- Tap a grey tile: the Mac goes to that desktop (wired by epic-desktop-strip). The current pill is not a button.
- One desktop: the pill shows alone.
- More desktops than fit: the strip scrolls sideways, the hidden side fades over 26 pt, and the strip scrolls to keep the current desktop in view after each switch.
- A finger that starts on the strip and slides sideways scrolls the strip. It does not move the cursor.
- Before the Mac reports its desktops, the strip's space stays empty and nothing else moves.
- → [mockups/desktop-strip.png](mockups/desktop-strip.png)

### Zoom pop-out

- Tap Zoom: an 88 × 38-pt capsule with zoom out and zoom in opens directly to the left of the magnifier. In A it covers Emoji and Displays. In B and C it covers the trackpad's right edge.
- Tap zoom out or zoom in: one zoom step (wired by epic-picture-zoom). The pop-out stays open.
- Tap Zoom again: the pop-out closes.
- Touch anything else: the pop-out closes and that touch still does its job (a key types, the trackpad moves).
- The pop-out also closes when Extra keys opens, when the keyboard is hidden or shown, when the layout changes, and when the deck goes away.
- Zoom out is off while the picture is not magnified.

### Extra keys

- Tap Extra keys: six keys show — Undo, Redo, Copy, Paste, volume down, volume up.
  - A: in the desktop strip's slot in the row (36-pt slots); the desktops move to the top of the trackpad.
  - B and C: in place of the desktops at the top of the trackpad (50-pt slots).
- The keys stay until the user taps Extra keys again. Other touches do not close them.
- They stay open through a layout change, hiding the keyboard, or the deck going away. They start closed when the app opens. [ASSUMPTION]
- → [mockups/popouts.png](mockups/popouts.png)

### More panel and layout picker

- Tap More: a panel rises over the deck in 0.25 s. The Mac picture stays visible above it.
- The panel shows "Layout" with three pictures from [mockups/previews/](../../../mockups/previews/), 182 × 259 pt each, labelled "A · Button row", "B · Side buttons", "C · Icons on trackpad". The current one has a 3-pt blue outline and a tick.
- Tap a picture: the deck switches to that layout at once and the panel closes. The choice is kept when the app restarts. A is the default.
- Below the pictures: the switch "Three-finger swipe for Undo and Redo", off by default. [ASSUMPTION: off by default]
- Last row: "Connection and screen" opens today's controls panel (status, Laptop layout Auto/On/Off, edge margin, Hide, Disconnect), unchanged.
- "Done", a tap on the Mac picture, or a swipe down closes the panel with no change. A tap on the picture does not click the Mac.
- epic-more-menu adds its items (Apps, Dictate, Type …) to this panel later and keeps the layout picker.
- → [mockups/layout-picker.png](mockups/layout-picker.png)

### Three-finger swipe

- With the switch on: three fingers sliding left on either trackpad send Undo; sliding right send Redo.
- "Undo" or "Redo" with its arrow shows in the middle of the trackpad for 0.6 s, with a light vibration.
- With the switch off: three fingers do nothing, as today.

## State Patterns

| State | Surface | Treatment |
| --- | --- | --- |
| Folded shut | Cover screen | No deck. Mac picture fills the screen; today's … button opens today's controls |
| Open flat or held sideways | Inner screen | No deck (setting "Auto"). Same as today |
| Bent like a laptop | Inner screen | Deck slides up in 0.25 s in the saved layout. The floating … button hides; More → "Connection and screen" reaches today's controls |
| Deck goes away | Any | Zoom pop-out and More panel close. Layout, keyboard hidden and Extra keys open are kept |
| Not connected yet / connecting | Deck | Deck shows as today; today's controls panel covers the picture. Keys and buttons send nothing until connected |
| Connection lost | Deck | Deck stays; today's reconnect behaviour applies |
| Desktops not reported | Desktop strip | Empty space, no placeholder |
| One desktop | Desktop strip | Current pill only |
| More desktops than fit | Desktop strip | Scrolls, edges fade, current kept in view |
| Later epic not built yet | Apps, Microphone, Displays, zoom out/in, desktop tiles | Off |
| Picture not magnified | Zoom out | Off |

→ [mockups/fold-states.png](mockups/fold-states.png), [mockups/keyboard-hidden.png](mockups/keyboard-hidden.png)

## Key Flows

### Flow 1 — Pick a layout (the user, first evening with the new deck)

1. The user bends the phone. Layout A slides up.
2. They tap More. The panel rises over the deck.
3. They see three pictures; A has the blue outline.
4. They tap C.
5. **Climax:** the panel closes and the deck shows layout C with the buttons drawn on the trackpad. Next time the app opens, C is still there.

Failure: they tap Done or the picture instead — the panel closes and A stays.

### Flow 2 — Copy and paste with Extra keys (the user, editing a document)

1. They tap Extra keys. The six keys replace the desktops in A's row; the desktops move onto the trackpad.
2. They select text with tap-then-drag on the trackpad. The extra keys stay open.
3. They tap Copy, move the cursor, tap Paste.
4. **Climax:** the text appears on the Mac; the keys are still there for the next paste.
5. They tap Extra keys again; the desktops return to the row.

### Flow 3 — Magnify the picture (the user, reading small text)

1. They tap Zoom. The zoom pair opens to its left, covering Emoji and Displays.
2. They tap zoom in twice. The pair stays open.
3. They start typing. The pair closes and the first key press still types.
4. **Climax:** the picture stays magnified; the row looks as before.

Failure: before epic-picture-zoom is built, zoom out and zoom in are off; the pair still opens and closes.

### Flow 4 — Big trackpad for drawing (the user, dragging in a design app)

1. They tap the Keyboard button. The keys go; the trackpad fills their room with Click and Right-click below. The button is blue.
2. They hold Click with one finger and drag with another.
3. They tap the Keyboard button again. **Climax:** the keys come back exactly where they were.

### Flow 5 — Switch desktops (the user, with 9 desktops)

1. In A's row they see Desktop 6 with tiles either side; the edges fade.
2. They slide the strip sideways to find desktop 9 and tap it (after epic-desktop-strip).
3. **Climax:** the pill moves to "Desktop 9" and the strip scrolls to keep it in view.

## Voice and Tone

| Do | Don't |
| --- | --- |
| "Layout" | "Choose your experience" |
| "A · Button row" | "Classic mode" |
| "Three-finger swipe for Undo and Redo" | "Enable gesture shortcuts" |
| "Undo" / "Redo" (swipe feedback) | "Undo performed!" |
| "Desktop 2" | "Space 2" |

## Accessibility Floor

- VoiceOver labels: "Apps", "Dictate", "Hide keyboard" / "Show keyboard", "Escape", "Tab", "Emoji", "Displays", "Zoom", "Zoom out", "Zoom in", "Extra keys", "Undo", "Redo", "Copy", "Paste", "Volume down", "Volume up", "More", "Desktop 3", "Desktop 2, current". Buttons with an "on" state report it as selected.
- Accessibility identifiers for the simulator check: `deck-apps`, `deck-mic`, `deck-keyboard`, `key-esc`, `key-⇥`, `deck-emoji`, `deck-displays`, `deck-zoom`, `deck-zoom-out`, `deck-zoom-in`, `deck-extra`, `extra-undo`, `extra-redo`, `extra-copy`, `extra-paste`, `extra-volume-down`, `extra-volume-up`, `deck-more`, `layout-a`, `layout-b`, `layout-c`, `swipe-setting`, `desktop-N`. Keys keep today's `key-<label>` and the trackpad keeps `trackpad-pad`.
- Reduce Motion: the panel and deck appear without sliding.
- Contrast and Dynamic Type: no formal target (personal project). Key labels keep today's sizing rule.

## Mockup Index

| File | Shows | Linked from |
| --- | --- | --- |
| [sizes-layout-a.png](mockups/sizes-layout-a.png) | Layout A at real size with measurements | Sizes, Touch Targets |
| [sizes-layouts-b-c.png](mockups/sizes-layouts-b-c.png) | B and C at real size | Sizes |
| [button-states.png](mockups/button-states.png) | Every button in every state; A/B/C styles | Button states |
| [popouts.png](mockups/popouts.png) | Zoom and Extra keys open in A, B, C; swipe feedback; close rules | Zoom pop-out, Extra keys |
| [layout-picker.png](mockups/layout-picker.png) | More panel with the picker, and the result | More panel |
| [desktop-strip.png](mockups/desktop-strip.png) | 1, 4, 9, 16 desktops and "not reported" | Desktop strip |
| [fold-states.png](mockups/fold-states.png) | Folded, flat, bent, keyboard hidden | State Patterns |
| [keyboard-hidden.png](mockups/keyboard-hidden.png) | Big trackpad in A, B, C | Keyboard button |

Each PNG has its HTML source beside it.
