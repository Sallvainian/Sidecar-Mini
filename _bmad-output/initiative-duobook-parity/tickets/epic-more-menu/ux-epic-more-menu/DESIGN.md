---
name: Sidecar Mini more menu
status: final
updated: 2026-12-05
sources:
  - ../epic-more-menu.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
colors:
  success: "#30D158"
  failure: "#FF453A"
  warning: "#FF9F0A"
  progress-track: "#48484A"
radius:
  tile: 12
  bubble: 18
  card: 16
typography:
  tile-label: { size: 12.5, weight: semibold, lines: "2 (3 on the cover screen)" }
  tile-value: { size: 11.5, weight: medium }
  bubble: { size: 15, weight: regular }
  card-title: { size: 15, weight: semibold }
  card-item: { size: 14, weight: regular }
---

# More menu — design delta

The laptop deck's [DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md) stays the parent: its colours, the `on` blue, the `off` opacity, the panel and pop-out colours. This file adds only what the More menu needs on top. Sizes in points (pt).

## Colors

- `{colors.success}` and `{colors.failure}` are iOS's dark-mode system green and red. They mark a saved item (tick) and a failed one (cross) in the send card and the status bubble.
- `{colors.warning}` is iOS's dark-mode system orange, for the one-line reasons under the Type box and the "Not connected to the Mac" line.
- `{colors.progress-track}` is the empty part of the send progress bar; the filled part is the deck's `on` blue.
- Tiles use the deck's `panel-row` colour; the status bubble and send card use the deck's `popout` colour with its `popout-edge` outline.

## Components

| Component | Shape | Size (visible) |
| --- | --- | --- |
| Item tile | rounded rectangle, `{radius.tile}`, deck `panel-row` colour; 24-pt icon above the name | 113 × 70 pt (laptop, flat); about 94 × 80 pt (cover screen) |
| Panel page row | deck row style, radius 12 | 597 × 58 pt (Quality), 597 × 66 pt (Send) |
| Status bubble | capsule, `{radius.bubble}`, 16-pt icon left of the text | 36 pt tall, at most 420 pt wide |
| Send card | `{radius.card}`, 12/14-pt padding, 6-pt progress bar | 420 pt wide, at most 240 pt tall |
| Type box | `{radius.card}`; 44-pt header; text field 17 pt | screen width minus 32 pt; 2 to 5 lines of text |

Suggested SF Symbols (the builder confirms each exists on iOS 17): Apps `square.grid.3x3.fill`, Dictate `mic.fill`, Type `character.cursor.ibeam`, Copy `doc.on.doc`, Paste `doc.on.clipboard`, Dictation History `clock.arrow.circlepath`, Send `square.and.arrow.up`, Display `rectangle.on.rectangle`, Quality `slider.horizontal.3`, Ask Siri `waveform.circle`. Apps, Dictate and Display use the same pictures as the deck's buttons.
