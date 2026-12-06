---
id: 2
type: story
title: "Keep favourites in My Apps"
parent: epic-app-launcher
covers: [E06-REQ-02, E06-REQ-03, E06-REQ-07, E06-REQ-11, E06-REQ-12, E06-REQ-15, E06-REQ-16, E06-REQ-17, E06-REQ-18, E06-REQ-19, E06-REQ-20, E06-REQ-21]
invariants: []
context: [_bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/epic-app-launcher.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/ux-epic-app-launcher.md, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-edit.png, _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-states.png, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, Phone/PhoneApp.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift]
after: [1]
refined: true
hitl: false
risk: low
---

# Keep favourites in My Apps

## Description

In the launcher sheet's Edit mode the user removes apps from My Apps, adds apps from All Apps and drags them into order, and the edits survive an app restart. SidecarKit tests and the GitHub simulator check prove it; no step needs a person or a real phone.

## Requirements

- **E06-REQ-02 — Edit button live:** WHEN the user taps Edit, the phone app shall start Edit mode.
- **E06-REQ-02 — Edit shows on:** WHILE Edit mode is on, the launcher sheet shall show the Edit button in system blue.
- **E06-REQ-17 — Edit badges:** WHEN the user taps Edit, the launcher sheet shall badge each My Apps app with a minus and each All Apps app with a plus.
- **E06-REQ-17 — Tick:** WHILE Edit mode is on, the launcher sheet shall mark each All Apps app already in My Apps with a grey tick.
- **E06-REQ-17 — Tick is no button:** IF the user taps a grey tick, THEN the phone app shall leave My Apps unchanged.
- **E06-REQ-18 — Remove:** WHEN the user taps a minus badge, the phone app shall remove that app from My Apps.
- **E06-REQ-19 — Add:** WHEN the user taps a plus badge, the phone app shall add that app to My Apps.
- **E06-REQ-19 — Added at the end:** WHEN the user taps a plus badge, the phone app shall place the app last in My Apps.
- **E06-REQ-03 — No opening in Edit mode:** WHILE Edit mode is on, the phone app shall ignore taps on an app's icon or name away from its badge.
- **E06-REQ-20 — Reorder:** WHEN the user drags an app within My Apps in Edit mode, the phone app shall move it to where the finger lifts.
- **E06-REQ-20 — Drop outside:** IF the finger lifts outside My Apps, THEN the phone app shall return the dragged app to its old place.
- **E06-REQ-20 — No drag while searching:** WHILE the search field holds text, the phone app shall ignore drags on My Apps apps.
- **E06-REQ-21 — End editing:** WHEN the user taps Done in Edit mode, the phone app shall end Edit mode.
- **E06-REQ-21 — Edit pill ends:** WHEN the user taps the Edit button in Edit mode, the phone app shall end Edit mode.
- **E06-REQ-11 — Close:** WHEN the user taps Done outside Edit mode or swipes the sheet down, the phone app shall close the launcher sheet.
- **E06-REQ-11 — Closing ends editing:** WHEN the launcher sheet closes in Edit mode, the phone app shall end Edit mode.
- **E06-REQ-07 — Search in Edit mode:** WHILE Edit mode is on and the search field holds text, the launcher sheet shall show only the apps whose names contain that text.
- **E06-REQ-12 — My Apps kept:** The phone app shall keep the user's My Apps edits when the phone app restarts.
- **E06-REQ-12 — Saved at once:** WHEN a My Apps edit happens, the phone app shall save the new My Apps list.
- **E06-REQ-12 — App left the Mac:** IF a saved My Apps app is missing from the Mac's list, THEN the launcher sheet shall hide that app.
- **E06-REQ-12 — Kept while hidden:** IF a hidden My Apps app returns to the Mac's list, THEN the launcher sheet shall show it in its saved place.
- **E06-REQ-03 — Empty My Apps:** IF My Apps holds no app outside Edit mode, THEN the launcher sheet shall show "Tap Edit to add apps here."
- **E06-REQ-03 — Empty in Edit mode:** IF My Apps holds no app in Edit mode, THEN the launcher sheet shall show "Tap + on an app below to add it here."
- **E06-REQ-15 — Badge labels:** Each badge and tick shall carry the VoiceOver label and test identifier that EXPERIENCE.md, Accessibility Floor, lists.
- **E06-REQ-16 — Simulator check:** The GitHub simulator check shall cover Edit mode, the badges, reorder, and My Apps after a relaunch of the phone app.

## Invariants & Boundaries

- Binding invariants: none beyond the epic's; this story adds no message and touches no Mac code.
- Must not change: story 1's opening, search, messages and the "Couldn't open" note outside Edit mode.
- Must not change: the starting My Apps of a phone that has never been edited (E06-REQ-22, E06-REQ-23).
- Out of this story: VoiceOver actions to reorder without dragging, and a letter index (deferred by the UX design).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E06-REQ-18, -19, -20 | My Apps model: remove Notes; add Books; move Photos to place 1; add Books again | Books last, Photos first, Notes gone; adding Books twice leaves one copy | SidecarKit test (`swift test`) |
| E06-REQ-12 | Save the list, read it back; read it against a Mac list missing Books, then with Books back | Same apps in the same order; Books hidden, then shown in its saved place | SidecarKit test |
| E06-REQ-02, -17, -15 | Tap `launcher-edit` with the stand-in Mac's set list | `launcher-edit` reports selected; `myapp-remove-<name>` on every My Apps app; `allapp-add-<name>` on apps not in My Apps; `allapp-added-<name>` on the rest; labels as EXPERIENCE.md, Accessibility Floor | GitHub simulator check |
| E06-REQ-17 | Tap `allapp-added-Safari` | My Apps unchanged | GitHub simulator check |
| E06-REQ-18, -19 | Tap `myapp-remove-Notes`, then `allapp-add-Books` | `myapp-Notes` gone and `allapp-add-Notes` appears; `myapp-Books` is the last My Apps cell and `allapp-added-Books` appears | GitHub simulator check |
| E06-REQ-03 | In Edit mode, AXe taps the centre of `myapp-Safari`'s icon at an exact point away from the badge (`axe tap -x <x> -y <y> --udid <UDID>`) | The stand-in Mac records no open request; the sheet stays | GitHub simulator check |
| E06-REQ-20 | `press(forDuration:thenDragTo:)` from `myapp-Photos` to the first My Apps cell; drag `myapp-Mail` into All Apps; type "a" in search and drag `myapp-Safari` | Photos is first; Mail back in its old place; Safari does not move | GitHub simulator check |
| E06-REQ-07 | In Edit mode type "calc" | Only matching apps show in each section, with their badges | GitHub simulator check |
| E06-REQ-21, -11 | Tap `launcher-done` in Edit mode; tap Edit then the Edit pill; tap `launcher-done` again; reopen, tap Edit, swipe the sheet down from the grabber | Badges gone, sheet open; Edit pill ends Edit mode; second Done closes the sheet; the swipe closes it and the next opening is outside Edit mode with the edits kept | GitHub simulator check |
| E06-REQ-12, -16 | After the edits above, the test terminates and relaunches the phone app, reconnects to the stand-in Mac and opens the sheet | My Apps lists the same apps in the same order as before the relaunch, read from the `myapp-*` cells left to right | GitHub simulator check |
| E06-REQ-12 | Stand-in Mac's next list leaves out Books | `myapp-Books` absent; with Books back in a later list, it returns in its saved place | GitHub simulator check |
| E06-REQ-03 | Remove every My Apps app | `launcher-my-apps-empty` reads "Tap + on an app below to add it here."; after Done, "Tap Edit to add apps here." | GitHub simulator check |

Verify: The GitHub simulator check, against the stand-in Mac, taps Edit, removes Notes, adds Books, drags Photos to the first place, taps Done, relaunches the phone app and passes only when My Apps shows the same apps in the same order; SidecarKit tests pass for the My Apps list and its saved form. No step needs a person or the real iPhone.

## Untested: the user tries this himself

No test may use the user's Mac (initiative Notes, Decision of 2026-12-05):

- Whether dragging an app feels smooth on the real iPhone Duo; the simulator check measures only where the app lands.
- That My Apps edits made on the real phone against the real Mac's app list survive a restart; the simulator check proves it against the stand-in Mac.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/epic-app-launcher.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#my-apps
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#edit-mode
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#reorder
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md#checks
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/mockups/launcher-edit.png

## Notes

- Decision (2026-12-05): hitl = false; proven by SidecarKit tests and the GitHub simulator check only; exact-point taps use AXe (initiative Notes, Decisions of 2026-12-05).
- Decision (2026-12-05): No test uses the user's Mac; this story already had no local or Mac-side check, so only the Untested list is added (initiative Notes, Decision of 2026-12-05 that replaces every local check).
- Decision (2026-12-05): An All Apps app already in My Apps shows a grey tick, not a plus (UX design, settles the epic's parked question).
- Defaults taken by the product owner (low stakes): Books, Notes, Photos, Mail and Safari are the test apps, as in EXPERIENCE.md's flow; the drag uses `press(forDuration:thenDragTo:)` as EXPERIENCE.md, Checks, says, with `axe drag` as the builder's fallback.
- Files to touch (expected): the launcher sheet file story 1 adds on the phone, the SidecarKit launcher rules file and its tests, `Phone/PhoneApp.swift` for saving, and `PhoneSimTests/SimulatorCheckUITests.swift` plus `PhoneSimTests/StandInMac.swift`. Run `xcodegen generate` if a file is added.
