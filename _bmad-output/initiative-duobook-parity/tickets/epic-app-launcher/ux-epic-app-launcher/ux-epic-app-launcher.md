---
title: "App launcher — epic UX design"
template: ux-epic
label: "Epic UX Design"
version: 1.1.0
category: ux-product
companions: [EXPERIENCE.md, DESIGN.md]
status: final
created: "2026-12-05"
updated: "2026-12-05"
sources:
  - ../epic-app-launcher.md
  - ../../../initiative-duobook-parity.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/mockups/layout-picker.png
  - ../../../local/inputs/IMG_0191.jpg
  - ../../../../../Phone/PhoneApp.swift
  - ../../../../../PhoneSimTests/StandInMac.swift
  - ../../../../../SidecarKit/Sources/SidecarKit/Wire.swift
view: offer
mode: freeform
---

# App launcher — epic UX design

## Table of Contents

- [Context and inherited system](#context-and-inherited-system) — what is settled, where the rules live
- [Screens and IA](#screens-and-ia) — the sheet, search, Edit mode, messages
- [Flows and journeys](#flows-and-journeys) — open an app, bring one forward, edit My Apps, no answer
- [States and edge cases](#states-and-edge-cases) — waiting, no answer, failures, deck going away
- [Component and visual deltas](#component-and-visual-deltas) — sizes, badges, new colours
- [Microcopy and accessibility](#microcopy-and-accessibility) — wording and simulator-check identifiers
- [Mockups and visual references](#mockups-and-visual-references) — three boards
- [System impact and deferred](#system-impact-and-deferred) — Mac app list rule, checks, other epics
- [Decisions](#decisions) — answers from the user
- [Defaults](#defaults) — smaller calls, confirmed

## Context and inherited system

- Epic: [epic-app-launcher.md](../epic-app-launcher.md); every dated Decision in its Notes is settled. Parent: [initiative-duobook-parity.md](../../../initiative-duobook-parity.md), app launcher capability (CAP-6).
- Inherits the laptop deck design read-only: [deck EXPERIENCE.md](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md) (wins on the deck) and [deck DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md).
- [EXPERIENCE.md](EXPERIENCE.md) holds every rule; this file is the summary. [DESIGN.md](DESIGN.md) holds only the new colours and sizes (badges, icon placeholder, warning orange).
- Model: the user's photo of DuoBook's sheet (kept local, off GitHub): title with the Mac's name, Edit, Done, search, My Apps over All Apps, seven icons per row.
- No check uses the real iPhone: every rule is checked on the iPhone Duo simulator or by scripted Mac checks ([EXPERIENCE.md#checks](EXPERIENCE.md#checks)).

## Screens and IA

One new surface, the launcher sheet, sitting exactly over the deck like the More panel, with the Mac picture visible above. Search grows it to full height so the iPhone keyboard fits below. Edit mode, four list messages and a "Couldn't open" note complete it. Table with requirement coverage: [EXPERIENCE.md#information-architecture](EXPERIENCE.md#information-architecture). Mac-side requirements (E06-REQ-05, E06-REQ-09, E06-REQ-10) have no phone screen; [EXPERIENCE.md#checks](EXPERIENCE.md#checks) measures them.

## Flows and journeys

Four flows in [EXPERIENCE.md#key-flows](EXPERIENCE.md#key-flows): open Calculator through search (fails to the "Couldn't open" note); bring an open app forward; make My Apps their own (remove, add, drag, Done, kept after restart); the Mac does not answer (Try Again).

## States and edge cases

[EXPERIENCE.md#state-patterns](EXPERIENCE.md#state-patterns). Main calls:

- No spinner in the first 0.3 s; "Loading apps…" after that; at 5 s "<Mac name> sent no apps." with Try Again.
- Names arrive before icons; a grey square holds each icon's place, and the app opens anyway.
- "Couldn't open <name>": a capsule over the bottom of the Mac picture for 4 s, after the sheet has closed.
- The sheet closes when the deck goes away, when the connection ends, or after an app is tapped. Edits are saved as they happen.
- Empty My Apps, an empty list from the Mac and a search with no match each get one plain line.

## Component and visual deltas

- Layout and sizes: [EXPERIENCE.md#layout-and-sizes](EXPERIENCE.md#layout-and-sizes). Seven 86.4-pt columns, 52-pt icons, names on up to two lines.
- Touch targets: [EXPERIENCE.md#touch-targets](EXPERIENCE.md#touch-targets). All meet 44 × 44 except the search clear button (44 × 36).
- Edit mode: red minus on My Apps, green plus on All Apps apps not yet in My Apps, grey tick on those already there (settles the epic's parked question). No wobble: it would keep the simulator check waiting. [EXPERIENCE.md#edit-mode](EXPERIENCE.md#edit-mode), [EXPERIENCE.md#reorder](EXPERIENCE.md#reorder).
- New colours and sizes: [DESIGN.md](DESIGN.md).

## Microcopy and accessibility

Wording: [EXPERIENCE.md#voice-and-tone](EXPERIENCE.md#voice-and-tone). Each app's VoiceOver label is its name (E06-REQ-15). Every control and message has a simulator-check identifier (`launcher-*`, `myapp-<name>`, `allapp-<name>`, badge identifiers): [EXPERIENCE.md#accessibility-floor](EXPERIENCE.md#accessibility-floor).

## Mockups and visual references

Three boards in [mockups/](mockups/), each with its HTML source; index at [EXPERIENCE.md#mockup-index](EXPERIENCE.md#mockup-index). EXPERIENCE.md wins on conflict. Icons are stand-ins.

![The launcher sheet at real size, searching, and after a tap](mockups/launcher-sheet.png)

## System impact and deferred

- **Deck:** none beyond wiring the Apps button, which the deck leaves to this epic. The launcher reuses the More panel's frame, colours and closing rules.
- **New shared pattern:** the "Couldn't open" note is the first short message shown over the Mac picture. Later epics with short failures (dictation, file sending) could reuse it; no parent design system exists to adopt it.
- **Mac side, for story 1:** which apps the Mac lists, including Finder, aliases, one entry per app and skipped uninstallers, is one rule for the Mac app and the counting script: [EXPERIENCE.md#which-apps-the-mac-lists](EXPERIENCE.md#which-apps-the-mac-lists).
- **For epic-more-menu:** the sheet closes when the deck goes away (E06-REQ-14), so it exists only with the deck showing. The "…" menu's own design pass decides whether its Apps item shows when the phone is folded or flat.
- **Checks:** every check runs on the iPhone Duo simulator (against the stand-in Mac, or connected to the real Mac app) or as a scripted Mac check. Note: that the Mac app makes its virtual display for a simulator connection is UNVERIFIED here; the initiative's first story proves it.
- **Deferred:** VoiceOver actions to reorder My Apps without dragging; a letter index for long lists.

## Decisions

Answered by the user on 2026-12-05:

1. **Finder:** the Mac app also lists Finder, and the app-count check adds one.
2. **Story checks:** the product owner has rewritten both stories for the simulator setup.
3. **More menu's Apps item outside laptop mode:** left to the "…" menu's design pass (note above).
4. **App list rule:** aliases count as the app they point to, each app is listed once, and uninstallers in subfolders are skipped.
5. **Defaults:** every default below stands.

## Defaults

Defaults taken on this run, confirmed by the user on 2026-12-05.

- Tap on the Mac picture closes the sheet without clicking the Mac, as the More panel does.
- Try Again on the no-answer message; no Try Again on an empty list.
- Spinner only after 0.3 s; Edit and search off while waiting.
- Search raises the sheet to full height, 60 pt from the screen's top, with the iPhone keyboard below (60 pt UNVERIFIED on the simulator).
- Tapping the blue Edit pill also ends Edit mode, as Done does.
- An added app joins the end of My Apps; dragging is off while search holds text; a drop outside My Apps puts the app back.
- Apps button off while not connected; the sheet closes when the connection ends.
- One My Apps list for every Mac; an app that leaves the Mac hides but stays saved.
- Title "Apps on Mac" when the phone does not know the Mac's name; the builder picks where the name comes from (the app list or the connection).
- A window that opens but cannot be moved shows no message.
- The "Couldn't open" note lasts 4 s; a tap hides it.
