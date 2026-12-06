---
id: 1
type: story
title: "Cover this Mac's screen while the phone drives it"
parent: epic-screen-privacy
covers: [E10-REQ-01, E10-REQ-02, E10-REQ-03, E10-REQ-04, E10-REQ-05, E10-REQ-06, E10-REQ-07, E10-REQ-08, E10-REQ-09, E10-REQ-10, E10-REQ-11, E10-REQ-12, E10-REQ-13, E10-REQ-14, E10-REQ-15, E10-REQ-16, E10-REQ-17, E10-REQ-18, E10-REQ-33]
invariants: [INV-1, INV-2, INV-3]
context: [Host/HostController.swift, Host/ScreenCapture.swift, Host/Pipeline.swift, Host/InputInjector.swift, Host/CGVirtualDisplay.h, Phone/PhoneApp.swift, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Sources/SidecarKit/SessionRules.swift, _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md]
after: [epic-mac-window]
refined: true
hitl: false
risk: high
---

# Cover this Mac's screen while the phone drives it

## Description

With the Cover switch on, every Mac screen goes black while the phone still sees and controls everything, and the Mac locks when the phone leaves, with the safety nets the epic lists. It builds the lock watching and locking that story 2 (lock screen) reuses; no step needs a person: rule tests cover the timings, and the device check on the real Mac and iPhone Duo measures the cover, the locks and the safety nets with scripts.

## Requirements

- **E10-REQ-01 — Cover switch:** The Screen & Privacy page shall show a "Cover this Mac's screen" switch, off on first launch.
- **E10-REQ-02 — Cover up:** WHEN a phone connects while the cover switch is on, the Mac app shall black out every one of the Mac's own screens.
- **E10-REQ-02 — Switch on mid-session:** WHEN the user turns the cover switch on during a connection, the Mac app shall black out every one of the Mac's own screens.
- **E10-REQ-03 — Phone sees through:** WHILE the cover is up, the phone shall show the Mac's desktop, not the black cover.
- **E10-REQ-03 — Control unchanged:** WHILE the cover is up, the Mac shall act on taps, keys and trackpad moves from the phone.
- **E10-REQ-04 — Cover text:** WHILE the cover is up and a phone is connected, the cover shall read "In use from iPhone".
- **E10-REQ-05 — Pointer hidden:** WHILE the cover is up, the Mac app shall hide the pointer on the Mac's own screens.
- **E10-REQ-06 — Disconnect on purpose:** WHEN the user taps Disconnect on the phone while the cover is up, the Mac app shall lock the Mac at once.
- **E10-REQ-07 — Connection lost:** IF the connection drops while the cover is up, THEN the Mac app shall lock the Mac 60 s later.
- **E10-REQ-08 — Countdown:** WHILE the Mac app waits to lock, the cover shall read "iPhone disconnected" with the seconds left, updated each second.
- **E10-REQ-09 — Phone back:** WHEN the phone reconnects before the 60 s end, the Mac app shall cancel the lock.
- **E10-REQ-09 — Cover stays:** WHEN the phone reconnects before the 60 s end, the cover shall return to "In use from iPhone".
- **E10-REQ-10 — Uncover after lock:** WHEN macOS reports the Mac locked after the phone left, the Mac app shall take the cover down.
- **E10-REQ-11 — Lock failed:** IF macOS does not report the Mac locked within 5 s of a lock, THEN the Mac app shall take the cover down.
- **E10-REQ-12 — Used at the Mac, phone gone:** IF someone uses the Mac's physical keyboard or trackpad while covered with no phone connected, THEN the Mac app shall lock the Mac.
- **E10-REQ-13 — Used at the Mac, phone connected:** IF someone uses the Mac's physical keyboard or trackpad while covered and connected, THEN the Screen & Privacy page shall show the time it happened.
- **E10-REQ-13 — Phone input ignored:** The Mac app shall not count taps, keys or trackpad moves sent from the phone as use of the Mac.
- **E10-REQ-14 — macOS prompt:** WHILE a macOS prompt is on screen, the Mac app shall lift the cover.
- **E10-REQ-14 — Prompt gone:** WHEN the macOS prompt closes while the cover should be up, the Mac app shall put the cover back.
- **E10-REQ-15 — Screens change:** WHEN a screen is added or removed while covered, the Mac app shall black out every own screen then present.
- **E10-REQ-16 — Cover switch off:** WHEN the user turns the cover switch off, the Mac app shall take the cover down at once.
- **E10-REQ-16 — No lock when off:** WHILE the cover switch is off, the Mac app shall not lock the Mac when the phone leaves.
- **E10-REQ-17 — Mac app hangs:** IF the Mac app's main work stops responding for 15 s while covered, THEN its separate watchdog shall lock the Mac.
- **E10-REQ-17 — Uncover after hang:** WHEN the watchdog has locked the Mac, the watchdog shall take the cover down.
- **E10-REQ-18 — Quit while covered:** WHEN the Mac app quits while the cover is up, the Mac app shall lock the Mac.
- **E10-REQ-33 — Cover setting kept:** The Mac app shall keep the cover switch's setting through a restart.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Wire compatibility), `INV-2` (Version gate), `INV-3` (Private API)
- Must not change: what the phone shows and how it controls the Mac with the cover switch off.
- Must not change: today's Extend and Mirror choice.

## Verification

How the device check measures, used in the rows below. `DeviceCheck/run.py` drives the phone app on the real iPhone Duo through new `PhoneUITests` steps while scripts on the Mac measure:

- **Lock state:** a small Swift script reads macOS's session record (`CGSessionCopyCurrentDictionary`) and reports locked or unlocked, polled every 0.5 s.
- **Black screens:** `screencapture` of each of the Mac's own screens; a screen counts as black when at least 98% of its pixels are near black (the cover text is the rest).
- **Cover text:** the same screenshots read with Apple's text recognition (Vision).
- **Cover gone:** macOS's window list (`CGWindowListCopyWindowInfo`) shows no cover window from the Mac app.
- **Switches and the "used at the Mac" time:** read and changed through macOS's Accessibility interface, which the terminal running the check already needs for the typing steps.
- **Cable:** the USB cable stays plugged in for every step; steps that need Wi-Fi turn on the Mac app's test-only "ignore the cable" setting and turn it off afterwards. This story adds that setting (off in normal use) unless a story built earlier already has.
- **Unlocking between steps:** the script types the Mac's login password, read from fnox, into the lock screen with posted key events (see Notes).

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-01, 33 | Script saves the Mac app's settings (`defaults export`), clears them, opens the app; turns the switch on, quits, reopens; then restores the saved settings | Accessibility reads the switch off at first and on after reopening | Scripted check on the Mac |
| E10-REQ-02, 04 | Cover on, phone test connects | Every own Mac screen black within 2 s; text recognition reads "In use from iPhone" | Device check |
| E10-REQ-02 | Connected with the cover off; script turns the switch on | Every own Mac screen black within 2 s | Device check |
| E10-REQ-03 | Mirror mode, covered: script opens a window filled with a marker colour on the Mac's main screen; the phone test takes a screenshot | Phone screenshot contains the marker colour while the Mac screenshot is black | Device check |
| E10-REQ-03 | Covered: run.py's existing touch, key and trackpad steps | The recording window (`DeviceCheck/probe.swift`) logs the same taps, keys and moves as with the cover off | Device check |
| E10-REQ-05 | Covered: script moves the pointer onto the Mac's own screen; `screencapture -C` (which includes the pointer) | No pointer pixels on the black cover outside the text area | Device check |
| E10-REQ-06, 10 | Phone test taps Disconnect | Lock state turns locked within 2 s; the cover window is gone after the lock | Device check |
| E10-REQ-07, 08, 10 | Cable plugged in: script turns on the Mac app's test-only "ignore the cable" setting so the phone connects over Wi-Fi, then blocks the phone's address with a firewall rule (`pfctl`, run with sudo) so the connection drops silently; afterwards it removes the rule and turns the setting off | Text recognition reads "iPhone disconnected" and a number that falls by 1 between screenshots 1 s apart; locked 59 to 62 s after the drop; cover window gone after the lock | Device check |
| E10-REQ-09 | As above (setting on, over Wi-Fi), then the script removes the rule at about 30 s left and the phone test reconnects; the setting goes off at the end | Text recognition reads "In use from iPhone" again; still unlocked 70 s after the drop | Device check |
| E10-REQ-11 | Rule test: lock requested, no locked report for 5 s | Rules ask to take the cover down | `swift test` |
| E10-REQ-12 | During the countdown, a separate script posts a key press through the system's hardware event path, with none of the marks the Mac app puts on phone input | Locked within 2 s | Device check |
| E10-REQ-13 | Connected and covered: the script posts such a key press; then the phone test types on the phone | Accessibility reads the time of the script's key press on the page, within 2 s; the phone's typing leaves it unchanged | Device check |
| E10-REQ-14 | Covered: script opens a real macOS administrator password prompt (`osascript` "with administrator privileges"), then ends that script so the prompt closes | Text recognition finds the prompt's text and the screen is not black while it is open; black again within 2 s after it closes | Device check |
| E10-REQ-15 | Covered: a helper script adds a second screen through the same private display interface the app uses (`Host/CGVirtualDisplay.h`), then removes it | Every own screen present is black within 2 s of each change | Device check |
| E10-REQ-16 | Covered: script turns the switch off; then the phone test taps Disconnect | Mac screens not black within 1 s; still unlocked 70 s later | Device check |
| E10-REQ-17 | Rule test: no heartbeat for 15 s while covered | Rules ask to lock, then to take the cover down | `swift test` |
| E10-REQ-17 | Covered: script freezes the Mac app with `kill -STOP` | Locked within 16 s; cover window gone; the script then resumes the app with `kill -CONT` | Device check |
| E10-REQ-18 | Covered: script quits the Mac app (`osascript` quit) | Locked within 5 s | Device check |
| Risk | Covered: script force-quits the Mac app with `kill -9` | Within 20 s the Mac is locked or no cover window remains; never black and unlocked | Device check |
| E10-REQ-07, 09, 12 | Rule tests for each timing and state change | Expected lock and cover actions | `swift test` |

What these checks do not prove, said plainly: a real finger on the Mac's keyboard (E10-REQ-12, 13) is replaced by a script's key press through the hardware event path; a real cable to an external display (E10-REQ-15) by a second screen added in software; the phone's Wi-Fi switch or a pulled cable (E10-REQ-07) by a firewall rule that drops a Wi-Fi connection the same silent way, with the cable left plugged in and ignored.

Verify: The device check turns Cover on and connects the phone: every Mac screen measures black while the phone's screenshot shows the Mac picture; the phone test taps Disconnect and the Mac's session reads locked within 2 s.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#cover-this-macs-screen
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): The Screen & Privacy page and its look come from epic-mac-window; this story adds the switch and the "used at the Mac" time to it.
- Assumption: UNVERIFIED that the phone picture keeps its pointer while the Mac's own pointer is hidden, and that the cover stays out of the phone's picture in Mirror mode. The device check's first steps measure both (phone screenshot over a marker window shows the pointer and no black); stop and ask if either fails.
- Assumption: UNVERIFIED that key presses posted on the Mac reach the lock screen. The device check needs this to unlock the Mac between its lock steps, so its first scripted step locks the Mac, types the password from fnox and reads the session state; stop and ask if it stays locked. Story 2 relies on the same path.
- Assumption: The Mac's login password is stored in fnox for the device check, never printed or logged; the build agent sets up the fnox entry, but the password value has to come from the Mac's owner once.
- Decision (2026-12-05): Today the phone's Disconnect only closes the connection, so telling it from a lost connection needs a new message: it takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Risk high: a wrong build leaves the Mac unlocked and on show, or stuck black. Extra check beyond the criteria: the "Risk" row above force-quits the Mac app with `kill -9` and measures that the Mac ends up locked or uncovered, never black and unlocked.
- Decision (2026-12-05): No step of this story needs a person (hitl = false). Every check is a rule test or a scripted measurement in the device check, with the stand-ins named under Verification, per the initiative's 2026-12-05 Decision that no story needs a person.
- Decision (2026-12-05): The USB cable stays plugged in for every device check; the lost-connection rows turn on the test-only "ignore the cable" setting so the connection runs over Wi-Fi, then turn it off. Applies the initiative's 2026-12-05 Decision on the cable (initiative-duobook-parity.md, Notes). UNVERIFIED that ignoring the cable on the Mac side alone is enough; the builder checks.
