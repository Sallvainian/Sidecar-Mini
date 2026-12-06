---
title: "Mac window — epic UX design"
template: ux-epic
label: "Epic UX Design"
version: 1.1.0
category: ux-product
companions: [EXPERIENCE.md, DESIGN.md]
status: final
created: "2026-12-05"
updated: "2026-12-05"
sources:
  - ../epic-mac-window.md
  - ../tickets/tickets.toml
  - ../../../initiative-duobook-parity.md
  - ../../../duobook-mac-window.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - ../../epic-mac-sound/epic-mac-sound.md
  - ../../epic-screen-privacy/epic-screen-privacy.md
  - ../../epic-away-from-home/epic-away-from-home.md
  - ../../epic-releases/epic-releases.md
  - ../../../../../Host/HostApp.swift
  - ../../../../../Host/HostController.swift
  - ../../../../../PhoneSimTests/StandInMac.swift
view: offer
mode: freeform
---

# Mac window — epic UX design

## Table of Contents

- [Context and inherited system](#context-and-inherited-system) — what is settled, where the rules live
- [Screens and IA](#screens-and-ia) — the window, five pages, the menu change
- [Flows and journeys](#flows-and-journeys) — first run, hide the icon, keep awake, tidy iPhones, diagnostics
- [States and edge cases](#states-and-edge-cases) — Mac state, permissions, empty list, later epics
- [Component and visual deltas](#component-and-visual-deltas) — banner, tiles, native rows
- [Microcopy and accessibility](#microcopy-and-accessibility) — copy and test identifiers
- [Mockups and visual references](#mockups-and-visual-references) — five boards
- [System impact and deferred](#system-impact-and-deferred) — checks, later epics, story text to update
- [Open questions](#open-questions) — what the user or builder decides
- [Assumptions](#assumptions) — defaults taken in this run

## Context and inherited system

- Epic: [epic-mac-window.md](../epic-mac-window.md), with its dated Decisions in Notes, all settled. Parent: [initiative-duobook-parity.md](../../../initiative-duobook-parity.md), the Mac window capability (CAP-9). DuoBook's window, page by page: [duobook-mac-window.md](../../../duobook-mac-window.md).
- Inherited: the laptop deck's [EXPERIENCE.md](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md) and [DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md). They cover the phone. The Mac window takes their voice, their system blue and their identifier style, and otherwise uses the Mac's native look.
- [EXPERIENCE.md](EXPERIENCE.md) holds every rule. [DESIGN.md](DESIGN.md) is a small delta: state colours, banner and tile sizes. This file is the summary.

## Screens and IA

Window with a sidebar (Overview, iPhones, Away from Home, Screen & Privacy, General; Mac name and state at the foot); Remove confirmation; "Open Sidecar Mini…" in the menu-bar menu. Table: [EXPERIENCE.md#information-architecture](EXPERIENCE.md#information-architecture).

## Flows and journeys

Five flows in [EXPERIENCE.md#key-flows](EXPERIENCE.md#key-flows): first run to Ready; hide the menu-bar icon and reopen from the Dock; keep the Mac reachable; tidy the iPhones list; copy diagnostics.

## States and edge cases

[EXPERIENCE.md#state-patterns](EXPERIENCE.md#state-patterns). Main calls:

- One Mac state (Ready, Connecting, Connected, Needs permission, Needs restart, Not ready) drives both the sidebar foot and the Overview banner.
- A tile, section or row from a later epic is simply absent until that epic ships: no gap, no placeholder.
- Permissions refresh every second while the window is open, so a change shows within 2 s.
- Show in menu bar off forces the Dock icon on and greys out Show in Dock.

## Component and visual deltas

- Native Mac controls throughout; Light and Dark follow the Mac.
- New: the Ready banner and the Overview tiles. Sizes and colours: [DESIGN.md](DESIGN.md#components).
- Behaviour of every row: [EXPERIENCE.md#general](EXPERIENCE.md#general), [EXPERIENCE.md#overview](EXPERIENCE.md#overview), [EXPERIENCE.md#iphones](EXPERIENCE.md#iphones).

## Microcopy and accessibility

Copy: [EXPERIENCE.md#voice-and-tone](EXPERIENCE.md#voice-and-tone) and the exact strings in each page section. Test identifiers for every control: [EXPERIENCE.md#test-identifiers](EXPERIENCE.md#test-identifiers). How each part is checked without a person or a real iPhone: [EXPERIENCE.md#checks](EXPERIENCE.md#checks).

## Mockups and visual references

Five boards in [mockups/](mockups/), each with its HTML source; index at [EXPERIENCE.md#mockup-index](EXPERIENCE.md#mockup-index). EXPERIENCE.md wins on conflict.

![Overview states](mockups/overview.png)

## System impact and deferred

- **Story text to update (for the product owner):** both stories' Verify in [tickets.toml](../tickets/tickets.toml) use DeviceCheck/run.py with the real iPhone (story 1 for "permissions allowed", story 2 for two iPhones). The coordinator's rule of 2026-12-05 bans the real iPhone in checks. [EXPERIENCE.md#checks](EXPERIENCE.md#checks) gives the replacement: the iPhone Duo simulator connected to the real Mac app, and two simulator devices with different names in place of renaming the phone. Not edited here.
- **Simulator key:** the simulator cannot get the Mac's key through iCloud Keychain. The check hands the phone app the real Mac app's own key through `SIDECAR_TEST_MAC_KEY`; the Mac accepts no second key (user, 2026-12-05).
- **For later epics:** epic-away-from-home and epic-screen-privacy get a page frame, a tile slot and a suggested layout ([mockups/other-pages.png](mockups/other-pages.png)); epic-releases gets the last row of About; the "Files from your iPhone" row goes to whichever of epic-more-menu and this epic ships second.
- **Slicing notes:** story 1 is the window, sidebar, Overview with banner and Same Wi-Fi tile, both empty frames, Share sound moved, General complete and the menu item. Story 2 is the iPhones page and tile. This matches the epic's matrix.
- **Parent design system:** none exists. If one is made later, the Mac state colours and the tile and banner shapes are candidates to move up.
- **UNVERIFIED:** that a Mac UI test can open a MenuBarExtra menu and find `menu-open-window` by identifier (it may need the title); that the phone app in the simulator reports the simulator's device name as its iPhone name; that the Mac app can tell a launch at login from a launch by hand, and how a script can stand in for a launch at login.

## Open questions

None open. Decided by the user on 2026-12-05:

1. **Window at launch:** the window opens on the first launch ever and on any launch the user starts by hand while Show in menu bar is off, never on a launch at login.
2. **Removing the iPhone that streams now:** allowed; its session continues and it returns at its next session.
3. **Simulator key:** the check hands the simulator the real Mac app's own key through `SIDECAR_TEST_MAC_KEY`; no second key.
4. **Story checks:** the product owner rewrites both stories' Verify for the simulator.

## Assumptions

The user let these defaults stand on 2026-12-05.

- The window opens on the page viewed last (EXPERIENCE.md, Window and Sidebar).
- "Allow Screen Recording…" and "Allow Accessibility…" stay in the menu-bar menu: the epic's list of items that stay does not name them, and they are not switches.
- Keep Mac awake holds idle-sleep off whether or not an iPhone is connected.
- Diagnostics leave out the Mac's name and network address; the epic's list does not name them.
- No confirmation before Quit, matching the menu's Quit.
