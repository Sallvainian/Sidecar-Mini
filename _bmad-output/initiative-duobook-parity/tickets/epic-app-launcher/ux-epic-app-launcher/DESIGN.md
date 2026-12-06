---
name: Sidecar Mini app launcher
status: final
updated: 2026-12-05
inherits: ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
sources:
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - ../epic-app-launcher.md
colors:
  badge-remove: "#FF453A"
  badge-add: "#30D158"
  badge-added: "#636366"
  warning: "#FF9F0A"
  icon-placeholder: "#383838"
  text-secondary: "rgba(235,235,245,0.60)"
  app-name: "rgba(255,255,255,0.85)"
radius:
  app-icon: 12
  search-field: 10
  header-pill: 18
  badge: 11
  note: 20
size:
  app-icon: 52
  app-cell-width: 86.4
  app-cell-height: 96
  badge: 22
  header-pill-height: 36
  search-height: 36
  note-height: 40
typography:
  section-title: { size: 20, weight: semibold }
  app-name: { size: 12, weight: regular, line-height: 15, max-lines: 2 }
  search: { size: 17, weight: regular }
  header-button: { size: 17, weight: regular }
  message: { size: 17, weight: regular }
  message-detail: { size: 14, weight: regular }
  note: { size: 15, weight: regular }
---

# App launcher — design delta

This file holds only the values the launcher adds. Everything else comes from the laptop deck's [DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md), read-only: the sheet's colour is its `panel` colour, the search field and the Edit and Done pills use its `panel-row` colour, the title uses its `panel-title` type, Edit's "on" look uses its `on` blue, and the "Couldn't open" note uses its `popout` and `popout-edge` colours and its `panel-top` corner radius for the sheet. Sizes are in points (pt).

## Colors

- `{colors.badge-remove}`, `{colors.badge-add}` and `{colors.badge-added}` are iOS's dark-mode red, green and grey, so the badges read as the iPhone's own Home Screen editing marks.
- `{colors.warning}` is iOS's dark-mode orange, used only for the "!" in the "Couldn't open" note.
- `{colors.icon-placeholder}` equals the deck's function-key grey, so a missing icon looks like an unlit key.
- `{colors.text-secondary}` is iOS's secondary label colour: the search placeholder, hints and message details.
- `{colors.app-name}` keeps app names a step quieter than section titles.

## Components

| Component | Shape | Size (visible) |
| --- | --- | --- |
| Launcher sheet | deck `panel` colour, top corners `panel-top` | 637 × 459.5; full height while searching |
| Edit / Done pill | capsule, deck `panel-row` colour, blue text | 64 × 36 / 72 × 36 |
| Search field | rounded rectangle, `{radius.search-field}` | 605 × 36 |
| App icon | the Mac's own icon, unmasked; placeholder `{colors.icon-placeholder}`, `{radius.app-icon}` | 52 × 52 in an 86.4 × 96 cell |
| Badge | circle, white minus, plus or tick | 22, on the icon's top-left corner |
| "Couldn't open" note | capsule, deck `popout` with `popout-edge` | 40 tall, as wide as its text |
