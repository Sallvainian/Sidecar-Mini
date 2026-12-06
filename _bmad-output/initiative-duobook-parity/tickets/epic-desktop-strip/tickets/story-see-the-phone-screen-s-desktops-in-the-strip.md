---
id: 1
type: story
title: "See the phone screen's desktops in the strip"
parent: epic-desktop-strip
covers: [E02-REQ-01, E02-REQ-02, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-09, E02-REQ-10, E02-REQ-11, E02-REQ-12, E02-REQ-13, E02-REQ-14, E02-REQ-18, E02-REQ-19]
okrs: []
invariants: [INV-1, INV-2, INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png, _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png]
after: ['1.1', '1.2']
refined: true
hitl: false
risk: high
---

# See the phone screen's desktops in the strip

## Description

The Mac reports the desktops of the screen the phone shows, and the strip draws them in the slot laptop deck stories 1.1 and 1.2 leave, marks the current one and follows every change. Story 2 switches desktops from this list. No person checks it: the simulator check proves the phone's drawing against a stand-in Mac, and the Mac-connected simulator check (the iPhone Duo simulator on this Mac, connected to the real Mac app) proves the Mac's reading against desktops a script sets up, because the stand-in Mac has no real desktops.

## Requirements

- **E02-REQ-01 — Desktops reported:** WHEN the phone connects, the Mac shall send it the desktops of the phone's screen, in order, with the current one marked.
- **E02-REQ-02 — Changes reported:** WHEN a desktop on the phone's screen is added, removed, moved or made current, the Mac shall send the new list within 1 s.
- **E02-REQ-03 — Mirrored screen:** WHILE the phone mirrors another display, the Mac shall report the desktops of the display it mirrors.
- **E02-REQ-04 — Shared desktops:** WHILE "Displays have separate Spaces" is off, the Mac shall report the one desktop list that all screens share.
- **E02-REQ-05 — Full-screen apps left out:** The strip shall show no tile for a full-screen app space.
- **E02-REQ-06 — Tiles in A's row:** WHEN the phone receives the desktops, the deck shall show one tile per desktop, in the Mac's order, in layout A's desktop strip slot.
- **E02-REQ-06 — Tiles on the trackpad:** WHILE Extra keys are open in layout A, the deck shall show the tiles at the top of the trackpad.
- **E02-REQ-07 — Current desktop:** The strip shall show the current desktop as a blue tile with "Desktop N" in a pill.
- **E02-REQ-08 — Other desktops:** The strip shall show every other desktop as a grey tile with no number.
- **E02-REQ-09 — Full-screen app current:** WHILE a full-screen app is current on the phone's screen, the strip shall show every desktop as a grey tile with no pill.
- **E02-REQ-10 — One desktop:** WHILE the phone's screen has one desktop and it is current, the strip shall show the current pill alone.
- **E02-REQ-11 — Overflow scroll:** WHILE the tiles do not fit, the strip shall scroll sideways.
- **E02-REQ-11 — Overflow fade:** WHILE tiles are hidden past an edge of the strip, the strip shall fade that edge.
- **E02-REQ-12 — Current kept in view:** WHEN the current desktop changes, the strip shall scroll to keep the current desktop in view.
- **E02-REQ-13 — Strip slide:** WHEN a finger that started on the strip slides sideways, the phone app shall scroll the strip.
- **E02-REQ-13 — Pointer still:** WHILE a finger that started on the strip moves, the phone app shall send no pointer movement to the Mac.
- **E02-REQ-14 — Missing private function:** IF a private Apple function the strip needs is missing at runtime, THEN the Mac shall send no desktops.
- **E02-REQ-14 — Connection kept:** IF a private Apple function the strip needs is missing at runtime, THEN the Mac shall keep the phone connected.
- **E02-REQ-18 — Spoken labels:** Each tile shall carry the VoiceOver label "Desktop N", with ", current" added for the current desktop.
- **E02-REQ-18 — Test names:** Each tile shall carry the test identifier `desktop-N`, where N is the desktop's number.
- **E02-REQ-19 — Strip in the simulator check:** The GitHub simulator check shall confirm the tiles and the current pill match a desktop list the stand-in Mac sends.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility: the desktop list is a new message code), `INV-2` (Version gate: no raise; see the epic's Notes), `INV-3` (Private API: only functions confirmed present at runtime).
- Must not change: the strip's space stays empty, and nothing else moves, until the Mac reports its desktops (E01-REQ-18).
- Must not change: every existing message code and layout.
- Must not change: a touch that starts on the trackpad outside the strip stays a trackpad touch.
- Must not change: the Mac-connected simulator check leaves the Mac's desktops and wallpapers as it found them.

## Verification

Every check runs without a person, and none uses the real iPhone. "Mac-connected simulator check" means the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app on the same Mac: the simulator test runner and AXe tap and read the phone app and take screenshots, while a script sets up the Mac and reads the Mac app's log. It runs on this Mac, not on GitHub, because it needs the real Mac app and its Screen Recording permission. "Simulator check" means `PhoneSimTests` against the stand-in Mac, run by GitHub on every change.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-01, 06, 07, 08 | The script makes 4 desktops on the phone's screen (Mission Control, through System Events), gives each its own plain-colour wallpaper, and makes desktop 2 current (Control-arrow presses with the pointer on the phone's screen) | The simulator test finds exactly `desktop-1` to `desktop-4` in A's row, in order; `desktop-2` is labelled "Desktop 2, current", the others "Desktop N"; the count matches macOS's own Spaces record for that display | Mac-connected simulator check |
| E02-REQ-07, 08 (colours) | Stand-in Mac sends 4 desktops, desktop 2 current | Pixels sampled from a screenshot inside each tile: desktop 2 is iOS system blue with a pill, the others the dark grey DESIGN.md gives, with no text. Stand-in for "looks right": it checks colour and place, not taste | Simulator check |
| E02-REQ-02 | The script adds a desktop, moves it to another place (scripted mouse drag in Mission Control), removes it, then presses Control-Right | The Mac app's log shows a new desktop list sent within 1 s of each scripted change (time stamps compared); the simulator test sees 5 tiles, the new order, 4 tiles, then the current label move | Mac-connected simulator check |
| E02-REQ-03 | A small Swift script on the Mac mirrors the phone's display onto the main display; the Mac app follows it as it follows the same change made in System Settings | The tiles the simulator test reads match the main display's desktops in macOS's Spaces record | Mac-connected simulator check |
| E02-REQ-03, 04, 05 (rule) | Recorded descriptions of a Mac's desktops: one list per screen; a mirrored display; one shared list ("Displays have separate Spaces" off); a list holding a full-screen app | The rule that picks the list, kept in SidecarKit, returns the phone screen's list, the mirrored display's list, the shared list, and leaves the full-screen app out | `swift test` |
| E02-REQ-04 (real Mac) | Stand-in only: turning "Displays have separate Spaces" off takes logging out, which would end the run | The SidecarKit test of the rule above stands in; the real Mac with the setting off is not checked | `swift test` (stand-in) |
| E02-REQ-05, 09 | The script moves a TextEdit window onto the phone's screen and makes it full screen (System Events) | The simulator test finds the same tiles as before, and none labelled current | Mac-connected simulator check |
| E02-REQ-06 | Extra keys opened in layout A | Tiles move to the top of the trackpad | Simulator check |
| E02-REQ-10 | Stand-in Mac sends one desktop, current | Only the "Desktop 1" pill shows | Simulator check |
| E02-REQ-11, 12 | Stand-in Mac sends 16 desktops, desktop 14 current, then makes desktop 3 current | `desktop-14`, then `desktop-3`, lies inside the strip's frame; a swipe scrolls the strip; screenshot pixels at the hidden edge are darker than the same tile colour mid-strip (the fade) | Simulator check |
| E02-REQ-13 | The test slides a finger that starts on the strip | The strip's visible tiles change; the stand-in Mac records no pointer movement during the slide | Simulator check |
| E02-REQ-14 | Private function reported missing | No tiles; the phone stays connected | `swift test` of the Mac's check, kept in SidecarKit, with the function reported missing |
| E02-REQ-18 | Stand-in Mac sends 4 desktops, desktop 2 current | Labels "Desktop 3" and "Desktop 2, current"; identifiers `desktop-1` to `desktop-4` | Simulator check |
| E02-REQ-19 | Stand-in Mac sends 4 desktops, desktop 2 current | Check finds `desktop-1` to `desktop-4` with desktop 2 current | Simulator check on GitHub |
| INV-1 | New desktop-list message | SidecarKit tests encode and decode it; existing codes unchanged | `swift test` |
| INV-3 | The Mac app starts | Its log names each private function the strip uses as found at runtime; the step fails if one is missing | Mac-connected simulator check |
| Beyond the criteria (high risk) | The script puts the Mac's built-in screen on a different desktop from the phone's screen | The tiles match the phone's screen in macOS's Spaces record, and a screenshot of the Mac picture in the simulator shows the current tile's wallpaper colour | Mac-connected simulator check |

Verify: The Mac-connected simulator check makes 4 desktops on the phone's screen by script and finds 4 tiles with "Desktop 2, current"; a desktop added by script adds a tile, and a scripted Control-Right moves the current label, each sent within 1 s by the Mac's log.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-desktop-strip/epic-desktop-strip.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#desktop-strip
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#state-patterns
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#accessibility-floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#sizes-on-the-iphone-duo
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png
- design — _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png (option 3)
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Desktops

## Notes

- Check beyond the criteria (high risk): with the Mac's built-in screen on a different desktop from the phone's screen, the strip shows the phone screen's desktops, not the built-in screen's.
- Decision (2026-12-05): Until story 2, the tiles show "off" and ignore taps, as EXPERIENCE.md (Every deck button, State Patterns) gives for unwired tiles; the strip still scrolls (E02-REQ-13) (user).
- Decision (2026-12-05): Laptop deck stories 1.3 and 1.4 place the strip's space in layouts B and C; it works with or without tiles, so no ordering link (user; epic Boundaries).
- Decision (2026-12-05): No person checks this story; hitl is false and every check above is automated (initiative Notes, Decision 2026-12-05 "No story needs a person"). Colours are checked by sampled pixels as a stand-in for how the strip looks, and "Displays have separate Spaces" off by a SidecarKit test as a stand-in, because changing it needs logging out.
- Assumption: The terminal running the check already has the Accessibility permission the existing typing steps need; the scripted Mission Control, Control-arrow and full-screen steps need it too.
- Assumption: UNVERIFIED that System Events can add, move and remove desktops in Mission Control and set a wallpaper per desktop on this macOS; if not, the build uses another scripted route and says which.
- Assumption: UNVERIFIED that macOS's Spaces record (the com.apple.spaces settings) updates within the run's waits; the wallpaper colour seen in the simulator is the second witness.
- Decision (2026-12-05): No check uses the real iPhone: every check that ran on it now runs as the Mac-connected simulator check; the Mac-side scripts stay, and no check here needs the USB cable (initiative Notes, Decision 2026-12-05 "no check uses the real iPhone"). Nothing in this story needs a part only a real phone has.
- Assumption: UNVERIFIED that the simulator app can pair with and connect to the real Mac app on the same Mac; the first story that needs it proves it (initiative Notes).
