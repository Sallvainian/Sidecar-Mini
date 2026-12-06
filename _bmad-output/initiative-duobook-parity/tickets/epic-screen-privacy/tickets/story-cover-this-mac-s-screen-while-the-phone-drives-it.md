---
id: 1
type: story
title: "Cover this Mac's screen while the phone drives it"
parent: epic-screen-privacy
covers: [E10-REQ-01, E10-REQ-02, E10-REQ-03, E10-REQ-04, E10-REQ-05, E10-REQ-06, E10-REQ-07, E10-REQ-08, E10-REQ-09, E10-REQ-10, E10-REQ-11, E10-REQ-12, E10-REQ-13, E10-REQ-14, E10-REQ-15, E10-REQ-16, E10-REQ-17, E10-REQ-18, E10-REQ-33]
invariants: [INV-1, INV-2, INV-3]
context: [Host/HostController.swift, Host/ScreenCapture.swift, Host/Pipeline.swift, Host/InputInjector.swift, Host/CGVirtualDisplay.h, Phone/PhoneApp.swift, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Sources/SidecarKit/SessionRules.swift, PhoneSimTests/SimulatorCheckUITests.swift, PhoneSimTests/StandInMac.swift, _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md]
after: [epic-mac-window]
refined: true
hitl: false
risk: high
---

# Cover this Mac's screen while the phone drives it

## Description

With the Cover switch on, every Mac screen goes black while the phone still sees and controls everything, and the Mac locks when the phone leaves, with the safety nets the epic lists. It builds the lock watching and locking that story 2 (lock screen) reuses; its decisions live in SidecarKit and are proven by `swift test`, the phone's Disconnect by the GitHub simulator check, and what only the real Mac shows is left for the user to try.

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

Only logic tests run: no test touches the user's Mac. The cover, lock and watchdog decisions move into SidecarKit as one rules type (for example `CoverRules`, beside `SessionRules`): it takes events (phone connected, Disconnect message, connection lost, clock ticks, macOS's locked report, input with or without the Mac app's phone mark, a macOS prompt shown or closed, the list of screens, the switch, the watchdog's heartbeat, the app quitting) and returns actions (cover these screens, cover text, hide the pointer, lock now, take the cover down, record the used-at time). `Host/` only wires those actions to macOS. The switches' first-launch values and storage move into a small SidecarKit settings type, tested on a throwaway settings store.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E10-REQ-01, 33 | Settings type on an empty throwaway store; set Cover on; open a new settings object on the same store | Cover reads off at first and on after | `swift test` |
| E10-REQ-02 | Rules: switch on, phone connects, screens A and B; then, connected with the switch off, the switch turns on | "Cover A and B" both times | `swift test` |
| E10-REQ-04, 05 | Rules: cover up with a phone connected | Cover text "In use from iPhone"; hide the pointer | `swift test` |
| E10-REQ-06 | Rules: Disconnect message while covered | Lock now | `swift test` |
| E10-REQ-06 | Wire test: the new Disconnect message | Encodes and decodes to the same value; its code is new, no existing code reused | `swift test` |
| E10-REQ-06 | Phone test taps Disconnect | The stand-in Mac receives the Disconnect message before the connection closes | GitHub simulator check |
| E10-REQ-07, 08 | Rules: connection lost while covered; clock advanced 1 s at a time | Cover text "iPhone disconnected" with 60, 59, … each second; lock at 60 s and not before | `swift test` |
| E10-REQ-09 | Rules: as above, phone reconnects at 30 s left | Lock cancelled; text back to "In use from iPhone"; no lock at 60 s | `swift test` |
| E10-REQ-10, 11 | Rules: lock asked, then macOS's locked report; separately, no report for 5 s | Cover down both times; not at 4.9 s | `swift test` |
| E10-REQ-12 | Rules: input without the phone mark while covered and no phone connected | Lock now | `swift test` |
| E10-REQ-13 | Rules: unmarked input at time t while connected; then phone-marked input | Used-at time t; the marked input changes nothing | `swift test` |
| E10-REQ-13 | Input sorting test: event values carrying the Mac app's phone mark, and without it | Sorted as phone and as Mac | `swift test` |
| E10-REQ-14 | Rules: prompt shown while covered; then closed | Cover lifted; cover back | `swift test` |
| E10-REQ-15 | Rules: screens change from A to A and C, then to C | Cover every screen present each time | `swift test` |
| E10-REQ-16 | Rules: switch off while covered; then Disconnect, and separately connection lost | Cover down at once; no lock either way | `swift test` |
| E10-REQ-17 | Watchdog rules: no heartbeat for 15 s while covered, including the main app vanishing | Lock, then cover down; nothing at 14.9 s | `swift test` |
| E10-REQ-18 | Rules: app quitting while covered | Lock now | `swift test` |
| — | Compile check, Mac: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` | Builds with the new wiring | Compile check |
| — | Compile check, phone: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` | Builds | Compile check |

**Untested: the user tries this himself**

- The Mac's screens really going black, the cover text showing and the pointer hidden (E10-REQ-02, 04, 05).
- The phone still seeing and controlling the desktop under the cover, in Extend and Mirror, with its pointer showing (E10-REQ-03).
- macOS really locking and reporting the lock: on Disconnect, after 60 s, on quit, and the 5 s fallback (E10-REQ-06, 07, 10, 11, 18).
- The Mac's own keyboard and trackpad being noticed while phone input is not, and the time showing on the Screen & Privacy page (E10-REQ-12, 13).
- macOS prompts being noticed (E10-REQ-14) and external displays plugged in or out (E10-REQ-15).
- The separate watchdog really locking a frozen or force-quit Mac app (E10-REQ-17 and the risk case).
- The switch on the Screen & Privacy page and the setting surviving a real restart (E10-REQ-01, 33).

Verify: `cd SidecarKit && swift test` passes with the cover, lock, watchdog, input-sorting and settings rule tests and the Disconnect message test; the GitHub simulator check shows the phone's Disconnect reaching the stand-in Mac; both compile checks pass. What the real Mac shows and does is untested and left for the user to try.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-screen-privacy/epic-screen-privacy.md, sections Requirements and Notes
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md#cover-this-macs-screen
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): The Screen & Privacy page and its look come from epic-mac-window; this story adds the switch and the "used at the Mac" time to it.
- Assumption: UNVERIFIED that the phone picture keeps its pointer while the Mac's own pointer is hidden, and that the cover stays out of the phone's picture in Mirror mode; no test can show it, so the user tries it first, and the build stops and asks if he reports either failing.
- Decision (2026-12-05): Today the phone's Disconnect only closes the connection, so telling it from a lost connection needs a new message: it takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Risk high: a wrong build leaves the Mac unlocked and on show, or stuck black. Extra check beyond the criteria: the watchdog rule test includes the main app vanishing while covered and expects a lock before the cover comes down; a real force-quit stays untested.
- Decision (2026-12-05): The cover, lock and watchdog decisions and the switches' storage move into SidecarKit so `swift test` can prove them; `Host/` keeps only the macOS calls.
- Decision (2026-12-05): No test uses the user's Mac. Every local, simulator-on-this-Mac and scripted Mac check is deleted; the only checks are SidecarKit `swift test`, the compile checks and the GitHub simulator check (PhoneSimTests against the stand-in Mac, run by GitHub). Decision logic moves into SidecarKit so `swift test` can prove it, and what only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false. Applies the initiative's 2026-12-05 Decision that no test uses the user's Mac (initiative-duobook-parity.md, Notes), which replaces the real-iPhone, cable and local simulator check Decisions.
- Nothing in this story needs the phone's microphone, speaker or hinge sensor.

