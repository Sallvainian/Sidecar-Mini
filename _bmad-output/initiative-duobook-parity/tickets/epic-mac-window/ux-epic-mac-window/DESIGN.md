---
name: Sidecar Mini Mac window
status: final
updated: 2026-12-05
sources:
  - ../epic-mac-window.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - EXPERIENCE.md
colors:
  state-ready: { light: "#34C759", dark: "#30D158" }
  state-busy: { light: "#007AFF", dark: "#0A84FF" }
  state-warn: { light: "#FF9500", dark: "#FF9F0A" }
  state-bad: { light: "#FF3B30", dark: "#FF453A" }
opacity:
  banner-tint: 0.12
radius:
  banner: 12
  tile: 10
sizes:
  window-default: "780 × 560"
  window-min: "680 × 480"
  sidebar: 200
  sidebar-range: "180–260"
  tile-height: 92
  tile-min-width: 220
  banner-icon: 36
  state-dot: 8
spacing:
  page-edge: 20
  tile-gap: 12
typography:
  banner-title: { size: 16, weight: bold }
  tile-value: { size: 20, weight: semibold }
  tile-title: { size: 12, weight: semibold }
---

# Mac window — design delta

The laptop deck's [DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md) covers the phone only, and no initiative-wide DESIGN.md exists. This file records what the Mac window adds. Everything not listed here is the Mac's own look: system sidebar, grouped rows, switches, buttons, fonts and the user's accent colour, in Light and Dark.

## Colors

- The four state colours are macOS's system green, blue, orange and red. Use the system colours in code; the hex pairs are for mockups and checks.
- `{colors.state-busy}` is the same system blue as the deck's `on` colour.
- The banner background is its state colour at `{opacity.banner-tint}`. The banner icon is a `{sizes.banner-icon}`-pt circle in the full state colour with a white symbol.
- Text colours, row backgrounds and separators come from the system and follow Light and Dark.

## Components

| Component | Shape | Size | Notes |
| --- | --- | --- | --- |
| Window | standard Mac window with a sidebar | `{sizes.window-default}` pt default, `{sizes.window-min}` pt minimum | Title "Sidecar Mini" |
| Sidebar | system sidebar | `{sizes.sidebar}` pt wide | Icon + label rows; foot with Mac name and state dot (`{sizes.state-dot}` pt) |
| Ready banner | rounded rectangle, `{radius.banner}` | full page width, height fits its text | Title `{typography.banner-title}` |
| Tile | rounded rectangle, `{radius.tile}`, row background with a hairline edge | at least `{sizes.tile-min-width}` pt wide, `{sizes.tile-height}` pt tall | Value `{typography.tile-value}`; › at top right when it opens a page |
| Settings row | system grouped row | system height | Title, grey caption, control on the right |
| Permission state | text with a ✓ or none | system | Allowed in `{colors.state-ready}`; Not allowed and restart in `{colors.state-warn}` |

## Do's and Don'ts

- Do use native controls; the window should look like a page of System Settings.
- Don't use colour alone for state; words always sit beside the dot or tint.
- Don't hard-code light or dark colours outside the state colours.
