---
type: epic
title: "The desktop strip shows and switches the phone screen's desktops"
parent: "initiative-duobook-parity"
covers: ["CAP-3"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
after: []
refined: true
risk: high
status: done
---

# The desktop strip shows and switches the phone screen's desktops

## Description

The strip lists the desktops of the screen the phone shows, marks the current one, and switches desktop when one is tapped (local/duobook-findings.md: private CGSCopyManagedDisplaySpaces, then Control-Left/Right).

## Outcome

The user sees and changes the Mac desktop shown on the phone with one tap.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

Tile sizes, colours, fades and labels live in the laptop deck's [EXPERIENCE.md](../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#desktop-strip) and [DESIGN.md](../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md); these lines say what must hold.

- **E02-REQ-01 — Desktops reported:** WHILE a phone is connected, the Mac shall send it the desktops of the screen the phone shows, in order, with the current one marked.
- **E02-REQ-02 — Changes reported:** WHEN a desktop on that screen is added, removed, moved or made current, the Mac shall send the phone the new list within 1 s.
- **E02-REQ-03 — Mirrored screen:** WHILE the phone mirrors another display, the Mac shall report the desktops of the display it mirrors.
- **E02-REQ-04 — Shared desktops:** WHILE "Displays have separate Spaces" is off, the Mac shall report the one desktop list that all screens share.
- **E02-REQ-05 — Full-screen apps left out:** The strip shall show no tile for a full-screen app space.
- **E02-REQ-06 — Tiles:** WHEN the phone receives the desktops, the deck shall show one tile per desktop in the desktop strip, in the Mac's order.
- **E02-REQ-07 — Current desktop:** The strip shall show the current desktop as a blue tile with "Desktop N" in a pill.
- **E02-REQ-08 — Other desktops:** The strip shall show every other desktop as a grey tile with no number.
- **E02-REQ-09 — Full-screen app current:** WHILE a full-screen app is current on the phone's screen, the strip shall show every desktop as a grey tile with no pill.
- **E02-REQ-10 — One desktop:** WHILE the screen has one desktop and it is current, the strip shall show the current pill alone.
- **E02-REQ-11 — Overflow:** WHILE the tiles do not fit, the strip shall scroll sideways and fade its hidden side.
- **E02-REQ-12 — Current kept in view:** WHEN the current desktop changes, the strip shall scroll to keep the current desktop in view.
- **E02-REQ-13 — Strip slide:** WHEN a finger that started on the strip slides sideways, the phone app shall scroll the strip without moving the Mac's pointer.
- **E02-REQ-14 — Missing private function:** IF a private Apple function the strip needs is missing at runtime, THEN the Mac shall send no desktops and keep the connection.
- **E02-REQ-15 — Switch:** WHEN the user taps a grey tile, the Mac shall show that desktop on the phone's screen within 1 s.
- **E02-REQ-16 — Current pill:** WHEN the user taps the current pill, the phone app shall send nothing to the Mac.
- **E02-REQ-17 — Failed switch:** IF the Mac does not reach the tapped desktop, THEN the strip shall keep marking the desktop the Mac reports as current.
- **E02-REQ-18 — Accessibility:** Each tile shall carry the VoiceOver label and test identifier that EXPERIENCE.md, Accessibility Floor, lists.
- **E02-REQ-19 — Simulator check:** The GitHub simulator check shall cover the strip showing the stand-in Mac's desktops and a tile tap.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | See the phone screen's desktops in the strip: the Mac reads and reports them, the phone draws the tiles in layout A's slot and on the trackpad; SidecarKit tests and the GitHub simulator check prove it | E02-REQ-01, E02-REQ-02, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-09, E02-REQ-10, E02-REQ-11, E02-REQ-12, E02-REQ-13, E02-REQ-14, E02-REQ-18, E02-REQ-19 | INV-1, INV-2, INV-3 | — |
| **S2** | Tap a tile to switch desktop, with the failed-switch rule and the tap in the simulator check | E02-REQ-15, E02-REQ-16, E02-REQ-17, E02-REQ-19 | INV-1, INV-2 | — |

## Done when

- The strip shows as many tiles as the phone screen has desktops, styled as mockups/desktop-styles.png option 3, with the current one labelled.
- With a full-screen app showing on the phone's screen, every tile is grey and none is labelled.
- Tapping a tile shows that desktop on the phone within a second.
- Adding, removing or switching desktops on the Mac updates the strip.
- Private Apple functions used are confirmed present at runtime (INV-3).
- The GitHub simulator check covers the strip and a tile tap.
- Every check runs without a person and without the user's Mac: SidecarKit tests and the GitHub simulator check. What only the real Mac shows (reading and switching its desktops, the 1 s on the real Mac, the private functions being present) is listed as untested in each story, for the user to try.

## Boundaries

- Touch point: the desktop strip slot in every layout comes from epic-laptop-deck: layout A's from stories 1.1 and 1.2, B's and C's from 1.3 and 1.4. Each space works with or without tiles, so no ordering link joins them; owner: epic-laptop-deck.
- Non-goal: full-screen app spaces, which the user did not ask for.
- Touch point: All Displays, which changes which screen "the phone's screen" is; owner: epic-display-choice.

## References

- design — _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png (option 3)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, sections Desktop strip, State Patterns, Key Flows (Flow 5), Accessibility Floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png (1, 4, 9 and 16 desktops, and not reported)
- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-3) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md

## Notes

- Decision (2026-12-05): No epic PRD and no new UX run: the initiative's Decisions and the laptop deck's EXPERIENCE.md settle the strip, at personal-project stakes.
- Decision (2026-12-05): When a full-screen app is current on the phone's screen, every tile is grey with no pill; the strip never shows a desktop as current when none is (user).
- Decision (2026-12-05): A tile tap may move the Mac's pointer onto the phone's screen, the screen the user works on (user).
- Decision (2026-12-05): Two stories: S1 see the phone screen's desktops in the strip; S2 tap a tile to switch (user approved). One story was offered and declined.
- Decision (2026-12-05): S1 starts once layout A's stories 1.1 and 1.2 of epic-laptop-deck are done, not the whole epic; layouts B and C then place the existing strip (user approved).
- Decision (2026-12-05): No `Wire.protocolVersion` raise (INV-2): both apps skip message codes they do not know, so a new Mac with an old phone, or the reverse, connects with an empty strip.
- Decision (2026-12-05): New message codes take the next free number when built (initiative Decision on codes in build order).
- Decision (2026-12-05): No story needs a person: stories 1 and 2 are hitl false and every check is automated (SidecarKit tests, the simulator check, the device check with scripted Mac set-up). Sampled pixel colours stand in for how the strip looks, a wallpaper colour per desktop stands in for seeing which desktop the phone shows, and a SidecarKit test stands in for "Displays have separate Spaces" off, which needs logging out (initiative Notes, Decision 2026-12-05 "No story needs a person").
- Decision (2026-12-05): No check uses the real iPhone: the device-check rows of stories 1 and 2 now run as the Mac-connected simulator check, the iPhone Duo simulator on this Mac connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe, with the same Mac-side scripts; they run on this Mac, not GitHub. No check in this epic needs the USB cable, the microphone, the speaker or the hinge sensor (initiative Notes, Decision 2026-12-05 "no check uses the real iPhone").
- Decision (2026-12-05): No test uses the user's Mac: stories 1 and 2 drop every scripted Mac check and the simulator connected to the real Mac app; the Mac's list, send, missing-function and switch-plan rules move into SidecarKit for `swift test`, the phone side stays in the GitHub simulator check, and each story lists what is untested for the user to try. hitl stays false, refined stays true (initiative Notes, Decision 2026-12-05 "no test uses the user's Mac"; replaces the two Decisions above on how checks run, including the wallpaper-colour and device-check parts; the sampled-pixel stand-in for tile colours stays).
- Assumption: UNVERIFIED that in All Displays the strip should show the desktops of the screen the pointer is on.
- Assumption: With "Displays have separate Spaces" off, all screens share one desktop list and the strip shows it (user confirmed 2026-12-05).
- Assumption: The Control-Left and Control-Right desktop shortcuts are on, as macOS ships them (user confirmed 2026-12-05).
- Assumption: UNVERIFIED that 1 s is the right figure for the strip to follow a change on the Mac; it is the product owner's number, not from a source.
- Assumption: UNVERIFIED that Control-Left and Control-Right switch the desktop of the screen the pointer is on.
- Decision (2026-12-06): Closed as done (user, via the coordinator), after the closure check on pull request 3, branch `feat/desktop-strip`, commit `7a98afd`. No retrospective was run: the user does not want one. Two independent reads of the code found all 19 requirements built and none contradicted, and INV-1, INV-2 and INV-3 holding: the new messages took codes 11 and 12 with nothing old changed, the builds from before this epic skip a code they do not know, and the Mac app looks its two private functions up by name each time and sends nothing when one is missing. On `7a98afd` GitHub run 47712124092 passed the logic tests and the compile checks (264 of 264 logic tests on `6361885`, run 47706241523; `7a98afd` changes tests only). The five simulator tests for the strip and the tile tap passed in both finished simulator runs, 47694607678 on `798e3c9` and 47706241523 on `6361885`. Every `Done when` line holds on that evidence, with what only the real Mac shows left for the user to try, as the last line allows.
- Decision (2026-12-06): The simulator check does not hold up closing this epic (user, relayed by the coordinator, in the user's words: "No, we're not waiting for that. It shouldn't be that long.", "If it's unrelated to the app, we move forward.", "No, we're not waiting 50 minutes ever."). This sets aside the bar the laptop deck epic closed on, the check passing three times in a row. What the check showed when the epic closed: it has not passed in full on any commit of pull request 3. On `798e3c9` it passed 32 of 33, failing one layout C test where the tool AXe refused a tap. On `6361885` it passed 32 of 33, failing `testExtraKeysOpenInTheDesktopSpaceAndClose`: a second tap on Extra keys did not hide its keys within 5 s. That run's log shows the simulator not answering (AXe could take no picture in three asks, and the test's own reads of the screen took seconds); the phone app's code is the same as on `798e3c9`, where that test passed. Whether the tap reached the app late or not at all is not known. On `7a98afd`, which gives a test another go after such a stall, the check was still running. Its result is read when it lands; a failure that is or may be the app's is fixed in the next pull request (the coordinator's reading of the user's words).
- Not blocking, left as follow-ups (2026-12-06): two tile taps within a second may leave the Mac on a third desktop, which only a real Mac shows and which is not yet in a story's Untested list or the device checklist; a touch that only stops a gliding strip may count as a tap (DW-12); a tile vibrates when the finger lifts, where EXPERIENCE.md has a button vibrate when the finger touches; a phone that reconnects, or a session the Mac opens over the cable, getting the list is checked only by device-checklist step 23 (DW-9, DW-10); AGENTS.md's private API policy names only `Host/CGVirtualDisplay.h`, not `Host/DesktopReader.swift` and its look-up-each-time rule (DW-11); DW-8 in the deferred-work ledger still says the strip's simulator tests have never run. The SidecarKit tests read hand-written copies of macOS's answer, so the strip staying empty on the real Mac is the first thing to try (device-checklist steps 19 to 26).
