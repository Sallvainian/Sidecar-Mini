---
name: Sidecar Mini laptop deck
status: final
updated: 2026-12-05
sources:
  - ../epic-laptop-deck.md
  - ../../../initiative-duobook-parity.md
  - ../../../../../Phone/KeyboardView.swift
  - ../../../../../Phone/TrackpadView.swift
colors:
  deck: "#1A1A1A"
  key-character: "#5C5C5C"
  key-function: "#383838"
  key-pressed: "#949494"
  trackpad: "#333333"
  click-button: "#474747"
  click-button-pressed: "#737373"
  on: "#0A84FF"
  desktop-tile: "#4A4B52"
  desktop-tile-bar: "rgba(255,255,255,0.55)"
  desktop-current-pill: "rgba(255,255,255,0.20)"
  icon-on-trackpad: "rgba(255,255,255,0.55)"
  icon-pressed-halo: "rgba(255,255,255,0.14)"
  popout: "#2A2A2E"
  popout-edge: "#5A5A60"
  panel: "#232325"
  panel-row: "#2C2C2E"
opacity:
  off: 0.35
radius:
  key: 8
  round-button: 18
  trackpad: 14
  click-button: 12
  desktop-tile: 4
  popout: 19
  panel-top: 18
spacing:
  key-gap: 6
  deck-edge: 16
typography:
  key-character: { size: "min(50% of key height, 22)", weight: regular }
  key-function: { size: 15-18, weight: medium }
  desktop-label: { size: 14, weight: semibold }
  desktop-label-row-a: { size: 12.5, weight: semibold }
  panel-title: { size: 17, weight: semibold }
  panel-row: { size: 16, weight: regular }
---

# Laptop deck — design delta

No initiative-wide `DESIGN.md` exists, so this file records the deck's look for this epic only. Colours come from today's code (`Phone/KeyboardView.swift`, `Phone/TrackpadView.swift`); the rest come from the approved mockups. Sizes in points (pt): 1 pt = 3 pixels on the iPhone Duo.

## Colors

- `{colors.deck}`, `{colors.key-character}`, `{colors.key-function}`, `{colors.key-pressed}`, `{colors.trackpad}` and the click-button pair are today's values, unchanged.
- `{colors.on}` is iOS's dark-mode system blue, which a latched ⌘ or ⇧ uses today. Every "on" or "open" button and the current desktop tile use it. Decided (user, 2026-12-05): system blue for both, replacing the #5865F2 the approved mockups drew for the current desktop.
- Layout C's icons use `{colors.icon-on-trackpad}`; pressed adds `{colors.icon-pressed-halo}` as a 40-pt circle behind the icon.

## Components

| Component | Shape | Size (visible) |
| --- | --- | --- |
| Letter key | rounded rectangle, `{radius.key}` | 58 pt wide; 38 (A), 45 (B), 46 (C) pt tall |
| Round button (A) | circle, `{colors.key-function}` | 36 pt |
| Side button (B) | key shape, `{colors.key-function}` | 44 × 40 pt |
| Icon (C) | icon only, no box | 23-pt picture |
| esc / tab (A) | key shape | 46 × 34 pt |
| Extra key | key shape | 32 × 34 pt (A row), 44 × 36 pt (on trackpad) |
| Desktop tile | mini screen with a 3-pt bar on top | 26 × 18 pt |
| Current desktop | blue tile plus "Desktop N" in a pill | about 104–118 pt wide, 26 pt tall |
| Zoom pop-out | capsule, `{colors.popout}` with `{colors.popout-edge}` | 88 × 38 pt |
| More panel | sheet over the deck, `{colors.panel}` | 637 × 459.5 pt |
