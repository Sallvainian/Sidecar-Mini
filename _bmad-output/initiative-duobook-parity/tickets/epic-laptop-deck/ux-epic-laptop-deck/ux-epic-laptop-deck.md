---
title: "Laptop deck — epic UX design"
template: ux-epic
label: "Epic UX Design"
version: 1.1.0
category: ux-product
companions: [EXPERIENCE.md, DESIGN.md]
status: final
created: "2026-12-05"
updated: "2026-12-05"
sources:
  - ../epic-laptop-deck.md
  - ../../../initiative-duobook-parity.md
  - ../../../mockups/final-layouts.png
  - ../../../mockups/previews/
  - ../../../mockups/desktop-styles.png
  - ../../../mockups/layout-c-options.png
  - ../../../../../Phone/InputDeck.swift
  - ../../../../../Phone/KeyboardView.swift
  - ../../../../../Phone/TrackpadView.swift
  - ../../../../../Phone/PhoneApp.swift
  - ../../../../../SidecarKit/Sources/SidecarKit/Keyboard.swift
view: offer
mode: freeform
---

# Laptop deck — epic UX design

## Table of Contents

- [Context and inherited system](#context-and-inherited-system) — what is settled, where the rules live
- [Screens and IA](#screens-and-ia) — surfaces this epic adds
- [Flows and journeys](#flows-and-journeys) — pick a layout, extra keys, zoom, big trackpad, desktops
- [States and edge cases](#states-and-edge-cases) — folded, flat, bent, unwired buttons, desktops
- [Component and visual deltas](#component-and-visual-deltas) — sizes, touch targets, button states
- [Microcopy and accessibility](#microcopy-and-accessibility) — labels and test identifiers
- [Mockups and visual references](#mockups-and-visual-references) — the eight boards
- [System impact and deferred](#system-impact-and-deferred) — tests that change, later epics
- [Open questions](#open-questions) — decisions taken, assumptions left

## Context and inherited system

- Epic: [epic-laptop-deck.md](../epic-laptop-deck.md). Parent: [initiative-duobook-parity.md](../../../initiative-duobook-parity.md), laptop deck capability (CAP-1) and every dated Decision in its Notes, all settled.
- No initiative-wide `DESIGN.md` or `EXPERIENCE.md` exists. [DESIGN.md](DESIGN.md) records this epic's colours and sizes; colours come from today's code.
- [EXPERIENCE.md](EXPERIENCE.md) holds every rule. This file is the summary.
- Screen size measured from the iPhone Duo simulator: inner screen 669 × 951 pt, cover screen 466 × 678 pt.

## Screens and IA

Deck in layouts A, B and C; big trackpad (keyboard hidden); Zoom pop-out; Extra keys; More panel with the layout picker and the three-finger swipe switch; swipe feedback. Table: [EXPERIENCE.md#information-architecture](EXPERIENCE.md#information-architecture).

## Flows and journeys

Five flows in [EXPERIENCE.md#key-flows](EXPERIENCE.md#key-flows): pick a layout; copy and paste with Extra keys; magnify the picture; big trackpad for dragging; switch among 9 desktops.

## States and edge cases

[EXPERIENCE.md#state-patterns](EXPERIENCE.md#state-patterns). Main calls:

- The deck shows only when bent (or setting "On"). Folded and flat look as today.
- Buttons whose action belongs to a later epic show "off" (35% strength, ignore touches) until wired.
- The desktop strip: empty until the Mac reports; one desktop shows the pill alone; many desktops scroll with faded edges and keep the current one in view.
- The Zoom pop-out closes on any other touch and lets that touch through. Extra keys stay until their button is tapped again.

## Component and visual deltas

- Sizes per layout: [EXPERIENCE.md#sizes-on-the-iphone-duo](EXPERIENCE.md#sizes-on-the-iphone-duo).
- Touch targets: [EXPERIENCE.md#touch-targets](EXPERIENCE.md#touch-targets). Below Apple's 44 × 44: ↑/↓ keys (about 44 × 20 in A), desktop tiles (32 wide), A's round buttons (40 wide), A's extra keys (36 wide).
- Button states (normal, pressed, held, on, off): [EXPERIENCE.md#button-states](EXPERIENCE.md#button-states).
- Keyboard loses its top strip; arrows join the bottom row; letter keys go from about 90 pt tall today to 38 (A), 45 (B), 46 (C).

## Microcopy and accessibility

Labels, VoiceOver names and simulator-check identifiers: [EXPERIENCE.md#voice-and-tone](EXPERIENCE.md#voice-and-tone), [EXPERIENCE.md#accessibility-floor](EXPERIENCE.md#accessibility-floor).

## Mockups and visual references

Eight boards in [mockups/](mockups/), each with its HTML source; index at [EXPERIENCE.md#mockup-index](EXPERIENCE.md#mockup-index). EXPERIENCE.md wins on conflict.

![Layout A at real size](mockups/sizes-layout-a.png)

## System impact and deferred

- **Tests that change:** `PhoneSimTests/SimulatorCheckUITests.swift:146` and `PhoneUITests/DeviceCheckUITests.swift:75` tap `key-Trackpad`, and line 153 / 83 tap the "Keyboard" button above the big trackpad. Both go in this epic; the checks switch to `deck-keyboard`.
- **Later epics:** each wires its own slot — Apps (epic-app-launcher), Microphone (epic-dictation), Displays (epic-display-choice), zoom out/in (epic-picture-zoom), desktop tiles (epic-desktop-strip), more items in the More panel (epic-more-menu).
- **For epic-desktop-strip:** whether full-screen app spaces appear in the strip, and their label. Not decided here.
- **Slicing notes for the product owner:** story 1 is layout A end to end: the four-row keyboard without the "Trackpad" key, the button row, the Keyboard button and big trackpad, Emoji, esc and tab, Extra keys, the Zoom pop-out (actions left to epic-picture-zoom), the More panel with the layout picker (A only selectable until B and C exist), "Connection and screen", hiding the floating …, and the updated simulator and device checks. Layouts B and C follow layout A (originally after a typing check on A; superseded 2026-12-05: no story waits on a person). Which story carries the three-finger swipe is the product owner's call.
- **UNVERIFIED:** the bottom safe area on the iPhone Duo; that Emoji can open the Mac's emoji picker with the shortcut ⌃⌘Space sent from the phone.

## Open questions

Decided by the user on 2026-12-05:

1. **The two "…" buttons:** in laptop mode the floating … on the Mac picture hides. The More panel ends with a "Connection and screen" row that opens today's controls. Folded or flat, the floating … stays.
2. **Key size:** slice now. Layout A is story 1. The user types on it on the real iPhone Duo; B and C get detailed after that. If the keys feel small, take height from the trackpad first. Superseded (user, 2026-12-05): no story waits on a person, so B and C no longer wait for a typing check; all three layouts ship at these sizes, and the user can try them any time and ask for changes.
3. **Blue:** system blue for "on" buttons and the current desktop.

Assumptions still open (non-blocking, the user can change them at any time): the three-finger swipe setting starts off; Extra keys start closed when the app opens; Copy and Paste do not repeat when held.
