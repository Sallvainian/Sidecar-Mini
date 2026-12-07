---
type: epic
title: "Zoom in and zoom out magnify the picture on the phone"
parent: "initiative-duobook-parity"
covers: ["CAP-5"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
  - _bmad-output/initiative-duobook-parity/local/duobook-findings.md
companions:
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
after: []
refined: true
risk: medium
status: done
---

# Zoom in and zoom out magnify the picture on the phone

## Description

The magnifier's zoom in and zoom out step the picture through 1x, 1.5x, 2x, 3x and 4x on the phone, as DuoBook does (local/duobook-findings.md); the Mac does not change. While zoomed, taps land under the finger and the picture follows the Mac pointer.

## Outcome

The user enlarges small Mac text on the phone without changing the Mac.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

"Off" is the dim, touch-ignoring button state that EXPERIENCE.md, Button states, defines. "The view" is the part of the magnified picture the phone shows.

- **E05-REQ-01 — Zoom levels:** The phone app shall show the Mac picture at one of five zoom levels: 1x, 1.5x, 2x, 3x or 4x.
- **E05-REQ-02 — Zoom in:** WHEN the user taps zoom in below 4x, the phone app shall magnify the picture to the next higher level.
- **E05-REQ-03 — Zoom out:** WHEN the user taps zoom out above 1x, the phone app shall shrink the picture to the next lower level.
- **E05-REQ-04 — Zoom out off:** WHILE the picture is at 1x, the phone app shall show zoom out "off".
- **E05-REQ-05 — Zoom in off:** WHILE the picture is at 4x, the phone app shall show zoom in "off".
- **E05-REQ-06 — Mac unchanged:** The phone app shall zoom without changing any Mac display's size, resolution or contents.
- **E05-REQ-07 — No overscroll:** WHILE zoomed, the phone app shall keep the view inside the picture's edges.
- **E05-REQ-08 — Touches land:** WHILE zoomed, WHEN a finger taps, drags or scrolls on the picture, the phone app shall send the Mac the point under that finger.
- **E05-REQ-09 — Trackpad speed:** WHILE zoomed, the trackpad shall move the Mac pointer the same distance per finger movement as at 1x.
- **E05-REQ-10 — Deck goes away:** WHEN the deck goes away, the phone app shall return the picture to 1x.
- **E05-REQ-11 — Reconnect:** WHEN the phone connects to the Mac, the phone app shall show the picture at 1x.
- **E05-REQ-12 — Display choice:** WHEN the display choice changes, the phone app shall return the picture to 1x.
- **E05-REQ-13 — Mac reports pointer:** WHEN the Mac pointer moves while a phone is connected, the Mac app shall send that phone the pointer's position in the picture it shows.
- **E05-REQ-14 — Pointer in view on zoom:** WHEN the zoom level changes, the phone app shall place the view so the Mac pointer is inside it.
- **E05-REQ-15 — Follow pointer:** WHILE zoomed, WHEN the Mac pointer moves outside the view, the phone app shall move the view to bring the pointer inside it.
- **E05-REQ-16 — Pointer elsewhere:** IF the Mac pointer is outside the picture the phone shows, THEN the phone app shall keep the view where it is.
- **E05-REQ-17 — Accessibility:** Zoom out and zoom in shall carry the VoiceOver labels and test identifiers that EXPERIENCE.md, Accessibility Floor, lists.
- **E05-REQ-18 — Simulator check:** The GitHub simulator check shall cover each zoom step, both "off" states, a tap while zoomed and following the pointer.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Zoom in and out with touches landing right: the five levels, both "off" states, the view kept inside the picture, taps and drags under the finger, trackpad speed unchanged, back to 1x on the three triggers. Phone app only | E05-REQ-01, E05-REQ-02, E05-REQ-03, E05-REQ-04, E05-REQ-05, E05-REQ-06, E05-REQ-07, E05-REQ-08, E05-REQ-09, E05-REQ-10, E05-REQ-11, E05-REQ-12, E05-REQ-17, E05-REQ-18 | — | — |
| **S2** | The zoomed picture follows the Mac pointer: the Mac sends its pointer position in a new message, the phone keeps the pointer in view, proven by SidecarKit tests and the GitHub simulator check; the real Mac app sending positions is untested | E05-REQ-13, E05-REQ-14, E05-REQ-15, E05-REQ-16, E05-REQ-18 | INV-1, INV-2, INV-3 | — |

## Done when

- Each press steps the zoom one level between 1x and 4x; zoom out is "off" at 1x and zoom in is "off" at 4x.
- Taps on the zoomed picture land on the spot under the finger, and the trackpad moves the pointer at its usual speed.
- The zoomed picture follows the pointer so it never leaves the view.
- Laying the phone flat or folding it, reconnecting, or changing the display choice brings the picture back to 1x.
- The GitHub simulator check covers zoom and passes.

## Boundaries

- Touch point: the Zoom magnifier and its pop-out come from epic-laptop-deck, which draws them and leaves this epic to wire zoom out and zoom in.
- Touch point: tap positions on the Mac and the display choice come from epic-display-choice.
- Non-goal: changing the Mac display's resolution.
- Non-goal: pinch to zoom on the picture or the trackpad; only the buttons were asked for (user, 2026-12-05).
- Non-goal: a slower trackpad while zoomed (user, 2026-12-05; may revisit after trying it).

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-5) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md (zoom steps; kept local)
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, sections Zoom pop-out, Button states, State Patterns and Accessibility Floor
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md

## Notes

- Decision (2026-12-05): No epic PRD or architecture design: the initiative's Decisions, the laptop deck's UX and the user's answers settle the behaviour at personal-project stakes.
- Decision (2026-12-05): The picture returns to 1x by itself only when the deck goes away (phone laid flat or folded), on reconnect, and when the display choice changes (user).
- Decision (2026-12-05): At 4x zoom in is "off", the same as zoom out at 1x (user).
- Decision (2026-12-05): Pinch to zoom is out; only the buttons were asked for (user).
- Decision (2026-12-05): Trackpad speed stays the same while zoomed; the user may revisit after trying it (user).
- Decision (2026-12-05): Two stories: S1 zoom with touches landing right; S2 the picture follows the Mac pointer (user approved).
- Decision (2026-12-05): The pointer-position message takes a new `MessageType` code under INV-1, the next free code when S2 is built (user).
- Decision (2026-12-05): Story 1 waits only on the laptop deck's story 2 (the Zoom pop-out) and the display-choice epic's story 1 (the display choice), not on either whole epic; story 2 waits on story 1 because both change the same zoom code (user).
- Decision (2026-12-05): Story 2 may be built at the same time as the desktop-strip and Mac-sound epics, which also add messages; whichever lands later takes the next free message code (user).
- Decision (2026-12-05): `Wire.protocolVersion` stays 1: older builds skip a message type they do not know, so a phone paired with an older Mac zooms without following the pointer (user confirmed).
- Decision (2026-12-05): Until S2, a zoom step keeps the centre of the view where it was (user confirmed).
- Decision (2026-12-05): No story needs a person (initiative Notes, Decision of 2026-12-05, "No story needs a person"). S2 is hitl = false; its check on the real Mac and iPhone becomes a zoom phase of the device check (`DeviceCheck/run.py` and `PhoneUITests/`), a scripted pointer move stands in for the Mac's own mouse, and a SidecarKit decoder test stands in for running an older phone build. S1 was already fully automated.
- Decision (2026-12-05): No check uses the real iPhone (initiative Notes, Decision of 2026-12-05, "no check uses the real iPhone"). S2's device-check rows run instead as a local simulator check: the iPhone Duo simulator on this Mac, connected to the real Mac app, driven by the simulator test runner and AXe, with the Mac side checked by scripts. No story here uses the USB cable. S1's fold uses AXe's simulated hinge; the real hinge sensor stays UNVERIFIED.
- Decision (2026-12-05): No test uses the user's Mac (initiative Notes, Decision of 2026-12-05, "no test uses the user's Mac"; it replaces the local simulator check). Only SidecarKit `swift test`, compile checks and the GitHub simulator check remain. S2's Mac-side rows are deleted; its pointer-position maths moves into SidecarKit for `swift test`, and the real Mac app sending positions is listed under Untested. S1 already used only the GitHub simulator check and SidecarKit tests.
- Closure check (2026-12-07): done, with no fix required first. Checked on the loop's branch at `2f63547`, the same files as pull request 6 (`feat/picture-zoom`, `8e8a439`). Two separate reads of the code, one of the zoom steps and touches and one of following the pointer, each followed every requirement from the tap to its effect and to the test that proves it: all 18 requirements have code behind them, and the three invariants hold (`Wire.swift` only gained lines, 39 added and none removed, the one new message code being 19, and a logic test shows a build that knows codes up to 18 reading past it; `Wire.protocolVersion` is still 1; `Host/CGVirtualDisplay.h` is unchanged and the Mac reads its pointer with a public macOS call). Nothing was built that Boundaries rules out: no pinch, no slower trackpad, no zoom code on the Mac's display. Requirements less than fully shown. E05-REQ-18: the six zoom tests are written, check real things and are run by the GitHub workflow, and have never run to the end (next Decision). E05-REQ-13: the Mac app reading its pointer and sending its position is compiled and untested, as the Decision of 2026-12-05 above says it would be. E05-REQ-08: a two-finger scroll on the zoomed picture is proven by a logic test of the arithmetic only; tap, drag and two-finger tap are also in a simulator test. E05-REQ-10: the simulator test lays the phone flat; folding it shut runs the same line of code and has no test. E05-REQ-11: reconnecting through Disconnect is tested; a connection the Mac starts over a live session is not (DW-27). The logic tests pass: 412 run with 0 failures, on this branch and in the short job of GitHub run 47761169009 on `8e8a439`, where the Mac app, the viewer and the phone app also compile. The Claude review, run 47761169176 on `8e8a439`, found "no blocking issues". `Done when` lines 1 to 4 hold in the code and the logic tests; how the magnified picture looks, and all of it on the real Mac and phone, is untested and is the user's own tries (device-checklist steps 52 to 58). No retrospective was written: the owner does not want one run.
- Decision (2026-12-07): The simulator check does not hold up closing this epic, by the owner's decision of 2026-12-06 recorded in epic-mac-sound's Notes ("No, we're not waiting 50 minutes ever." and "If it's unrelated to the app, we move forward."). What the check showed when the epic closed: no run with the zoom tests has finished, so `Done when` line 5's "and passes" and E05-REQ-18 are not shown. The run on story 1's commit `ea69b3d` (the simulator job of run 47756671852) was cancelled after 37 minutes when story 2's commit was pushed; the run on `8e8a439` (the simulator job of run 47761169009) was still building the app when the epic closed. Its result is read when it lands: a failure that is or may be the app's is fixed in the next pull request. Two failures would not be the app's zoom but the tests' own way of looking: both pointer-following tests failing at their first reading means the test runner does not hand back the value the app writes on the picture, and the reading has to move to an invisible view (DW-28); `testZoomLeavesTheTrackpadsSpeedAsItWas` failing its 10% limit by a little is timing on GitHub's machine (DW-26).
- Not blocking, left as follow-ups (2026-12-07): the deferred-work ledger lists DW-25 to DW-30 as open. UNVERIFIED and first to try by hand: with Built-in Display chosen, the Mac works out the pointer's place against its main screen while a touch is placed against the phone's own display, so if macOS gives the two different sizes the zoomed picture could settle beside the pointer (DW-29, checklist step 57). If the Mac starts a connection while a session is live, the picture keeps listening to the old session: the zoom returns to 1x, and the picture, its touches and the following stay with the stopped session (DW-27 and DW-30, a fault older than this epic). With Laptop layout set to "On" the deck never goes away, so laying the phone flat or folding it does not return the picture to 1x; that is E05-REQ-10 as written, and the zoom buttons stay in reach. A two-finger scroll on the zoomed picture moves what is under the fingers as far as at 1x in the Mac's own measure, which on the phone looks up to four times as far; nothing asks for otherwise. That the picture stands still under a dragging finger is compiled and untested. Zoom out and zoom in looking faint when "off" is checked only through what VoiceOver is told, not in a picture. `EXPERIENCE.md` of epic-laptop-deck still lists zoom out and zoom in as "off" until a later epic (lines 120 and 211).
