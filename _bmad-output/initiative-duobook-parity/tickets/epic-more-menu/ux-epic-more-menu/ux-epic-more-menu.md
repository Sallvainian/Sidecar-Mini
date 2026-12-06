---
title: "More menu — epic UX design"
template: ux-epic
label: "Epic UX Design"
version: 1.1.0
category: ux-product
companions: [EXPERIENCE.md, DESIGN.md]
status: final
created: "2026-12-05"
updated: "2026-12-05"
sources:
  - ../epic-more-menu.md
  - ../../../initiative-duobook-parity.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/ux-epic-laptop-deck.md
  - ../../epic-dictation/epic-dictation.md
  - ../../epic-display-choice/epic-display-choice.md
  - ../../epic-app-launcher/epic-app-launcher.md
  - ../../epic-screen-privacy/tickets/story-share-the-clipboard-both-ways.md
  - ../../../../../Phone/PhoneApp.swift
  - ../../../../../PhoneSimTests/SimulatorCheckUITests.swift
view: offer
mode: freeform
---

# More menu — epic UX design

## Table of Contents

- [Context and inherited system](#context-and-inherited-system) — what the deck settles, which files hold the rules
- [Screens and IA](#screens-and-ia) — panel, pages, Type box, send card, status bubble
- [Flows and journeys](#flows-and-journeys) — copy, paste, type, send, quality, folded Display
- [States and edge cases](#states-and-edge-cases) — not connected, unbuilt, refused, cut short, older Mac
- [Component and visual deltas](#component-and-visual-deltas) — tiles, bubble, card, new colours
- [Microcopy and accessibility](#microcopy-and-accessibility) — messages and test identifiers
- [Mockups and visual references](#mockups-and-visual-references) — six boards
- [System impact and deferred](#system-impact-and-deferred) — tests that change, slicing notes, later work
- [Open questions](#open-questions) — none open; the coordinator's four answers
- [Assumptions](#assumptions) — defaults taken on this run

## Context and inherited system

- Epic: [epic-more-menu.md](../epic-more-menu.md), with its Requirements (E08-REQ-01 to E08-REQ-25) and every dated Decision in its Notes, all settled. Parent: [initiative-duobook-parity.md](../../../initiative-duobook-parity.md), "…" menu capability (CAP-8).
- Inherited, read-only: the laptop deck's [EXPERIENCE.md](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md) and [DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md). The deck owns the More panel's size, the layout picker, the swipe switch and "Connection and screen"; the deck's file wins for them.
- [EXPERIENCE.md](EXPERIENCE.md) holds every rule of this epic. [DESIGN.md](DESIGN.md) is a small delta: three iOS system colours, the progress track and the new components' sizes.
- Checks follow the coordinator's rule for this run: no check uses the real iPhone. Each control is checked in the GitHub simulator check (stand-in Mac), the iPhone Duo simulator against the real Mac app on this Mac with scripts on the Mac, or SidecarKit tests.

## Screens and IA

New or changed surfaces: the More panel's item grid (laptop mode, and a proposed folded and flat version), the Quality page, the Send page, the send card, the Type box and the status bubble. The table with requirement coverage is in [EXPERIENCE.md#information-architecture](EXPERIENCE.md#information-architecture).

Main calls:

- Ten tiles, 5 per row, sit above "Layout" in the requirement's order. The panel keeps the deck's 637 × 459.5-pt size and scrolls about 200 pt under a fixed "More" header ([EXPERIENCE.md#more-panel](EXPERIENCE.md#more-panel)).
- Quality and Send open a page inside the panel; every other item closes the panel and acts.
- Non-UI requirements: the Mac sides of Secrets stay on the Mac (E08-REQ-11), Send to Downloads (E08-REQ-14), Quality (E08-REQ-19) and Ask Siri (E08-REQ-21) belong to the epic's stories 1 to 3; the phone shows their results.

## Flows and journeys

Six flows in [EXPERIENCE.md#key-flows](EXPERIENCE.md#key-flows): copy a sentence to the phone; paste a link from the phone; type with autocorrect; send photos to the Mac; save data with Quality; reach Display while folded. Each has a climax and a failure branch.

## States and edge cases

Matrix in [EXPERIENCE.md#state-patterns](EXPERIENCE.md#state-patterns). Main calls:

- Not connected: every tile is off except Dictation History and Quality; the header says "Not connected to the Mac".
- Unbuilt items (E08-REQ-07): Apps, Dictate, Dictation History and Display stay off until their epics land, and keep their places.
- Copy without text keeps the phone's clipboard and names the reason: nothing selected, a password, over 1 MB, or no answer.
- Paste never shows iOS's prompt for an empty clipboard; a refused prompt sends nothing and says so.
- Send: progress, then item-by-item results; refused, cut short and "the Mac didn't answer" each have their own message.
- An older Mac app: Copy and Send say the Mac didn't answer; the other items do nothing there, with no message.

## Component and visual deltas

- Item tile (113 × 70 pt), with normal, pressed, on (Dictate only), off and with-value (Quality) states: [EXPERIENCE.md#tile-states](EXPERIENCE.md#tile-states).
- Status bubble and send card on the Mac picture: [EXPERIENCE.md#status-bubble](EXPERIENCE.md#status-bubble), [EXPERIENCE.md#send-card](EXPERIENCE.md#send-card).
- Type box over the iPhone keyboard: [EXPERIENCE.md#type-box](EXPERIENCE.md#type-box).
- New colours: system green, red and orange, and a progress track. Sizes and radii: [DESIGN.md](DESIGN.md).

## Microcopy and accessibility

- Every message in one table: [EXPERIENCE.md#status-bubble](EXPERIENCE.md#status-bubble); voice: [EXPERIENCE.md#voice-and-tone](EXPERIENCE.md#voice-and-tone).
- VoiceOver labels and states: [EXPERIENCE.md#accessibility-floor](EXPERIENCE.md#accessibility-floor).
- Every control's identifier, what a check reads from it and where it runs: [EXPERIENCE.md#checks-for-every-control](EXPERIENCE.md#checks-for-every-control). New identifiers start with `more-`, `quality-`, `send-`, `type-` and `picture-more`.

## Mockups and visual references

Six boards in [mockups/](mockups/), each PNG with its HTML source; index at [EXPERIENCE.md#mockup-index](EXPERIENCE.md#mockup-index). EXPERIENCE.md wins where a board differs. Blue tags on the boards are the test identifiers.

![More panel in laptop mode](mockups/more-panel.png)

## System impact and deferred

- **Deck panel changes (owner: epic-laptop-deck's file, applied by this epic):** the panel title becomes "More" with "Layout" as a section title; the content scrolls; "Connection and screen" gets the identifier `more-connection`. Whichever of deck story 1 and this epic's story 1 is built second adds what is missing.
- **Tests that change (owner: this epic's stories, not epic-laptop-deck):** `PhoneSimTests/SimulatorCheckUITests.swift` reaches today's controls through the button labelled "Show controls" (line 15) for Disconnect and Laptop layout. The floating … now opens the More panel and its label becomes "More": those steps tap `picture-more`, then `more-connection`.
- **Shared pattern:** the status bubble can serve other epics' one-line messages, such as the launcher's "Couldn't open" (epic-app-launcher). Not imposed here.
- **For epic-dictation:** folded, the words bubble has no deck to sit above; this design puts it at the bottom of the Mac picture, with the status bubble above it.
- **For the product owner:** the stories' verify lines still name the device check on the real iPhone; under the coordinator's new rule they move to the simulator against the real Mac app. Suggested slicing: story 1 carries the grid, off states, the not-connected line, the folded and flat panel, Copy, Paste, Type and the status bubble; story 2 the Send page and card; story 3 the Quality page and the Ask Siri bubble; story 4 wires the four shortcut tiles.
- **Deferred:** a Cancel button on the send card; the iOS system paste button, which never shows "Allow Paste" but is greyed out when the clipboard is empty, so it cannot say "the clipboard is empty" (E08-REQ-13).

## Open questions

None open. Decided by the coordinator on 2026-12-05:

1. **Folded and flat:** folded or flat, the floating … on the Mac picture opens this menu, with "Connection and screen" as its last row. The three-finger tap still opens today's controls directly.
2. **USB (E08-REQ-22):** SidecarKit tests prove each new message fits the USB packet format; simulator checks run over the network. The full cable path is untested, as the initiative Decision on checks says.
3. **Copy reasons:** the Copy reply carries why no text came (nothing selected, a password, over 1 MB). Story 1 includes this field from the start, because epic-screen-privacy reuses the clipboard message as it is.
4. **Paste limit:** Paste refuses text over 1 MB, matching Copy.

## Assumptions

Defaults taken on this headless run, each low-stakes; the user can change any of them.

- "Built" is a fixed value per item in the app, set by the story that wires it (Unbuilt items).
- The send card has no Cancel button; "the Mac didn't answer" triggers after 5 s with no confirmation (Send card).
- A Live Photo sends its still picture only; photos and videos go as original files (Send page).
- The Type box keeps a cancelled draft in memory until the app quits (Type box).
- The phone waits 3 s for a Copy reply: the Mac's 1.5 s plus the trip (Copy).
- The Quality page stays open after a pick, as the Displays sheet does (Quality page).
- The "All saved" card hides after 6 s; every other result waits for Close (Send card).
- Ask Siri shows a bubble, because Siri can open on a Mac screen the phone does not show (Status bubble).
- UNVERIFIED: the iPhone keyboard's height on the inner screen; the box sits on top of it wherever it is. UNVERIFIED: that the simulator shows "Allow Paste" for text set by `xcrun simctl pbcopy`.
