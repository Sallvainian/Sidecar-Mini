---
type: epic
title: "Screen & Privacy: cover the Mac, lock screen on iPhone, share clipboard"
parent: "initiative-duobook-parity"
covers: ["CAP-10"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
  - _bmad-output/initiative-duobook-parity/duobook-mac-window.md
  - _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md
  - _bmad-output/initiative-duobook-parity/local/duobook-findings.md
companions: []
after: ["epic-mac-window"]
refined: true
risk: high
---

# Screen & Privacy: cover the Mac, lock screen on iPhone, share clipboard

## Description

Cover this Mac's screen keeps it dark while the phone controls it and locks the Mac after disconnecting; Show the lock screen on iPhone lets the user unlock from the phone; Share clipboard copies on one and pastes on the other. Each behaves as DuoBook's does on screen; background research is in local/screen-privacy-findings.md, kept off GitHub.

## Outcome

The user works from the phone without the Mac's screen showing to anyone nearby.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

The timings and limits below are this app's chosen values; these lines say what must hold.

- **E10-REQ-01 — Cover switch:** The Screen & Privacy page shall offer a "Cover this Mac's screen" switch that starts off.
- **E10-REQ-02 — Cover up:** WHILE the cover switch is on and a phone is connected, the Mac app shall black out every screen of the Mac.
- **E10-REQ-03 — Phone sees through:** WHILE the cover is up, the phone shall show and control the Mac picture as it does with the cover down.
- **E10-REQ-04 — Cover text:** WHILE the cover is up and a phone is connected, the cover shall read "In use from iPhone".
- **E10-REQ-05 — Pointer hidden:** WHILE the cover is up, the Mac app shall hide the pointer on the Mac's own screens.
- **E10-REQ-06 — Disconnect on purpose:** WHEN the user disconnects from the phone while the cover is up, the Mac app shall lock the Mac at once.
- **E10-REQ-07 — Connection lost:** IF the connection drops while the cover is up, THEN the Mac app shall lock the Mac after 60 s without the phone.
- **E10-REQ-08 — Countdown:** WHILE the Mac app waits to lock, the cover shall read "iPhone disconnected" and show the seconds left.
- **E10-REQ-09 — Phone back:** WHEN the phone reconnects before the lock, the Mac app shall cancel the lock and keep the cover up.
- **E10-REQ-10 — Uncover after lock:** WHEN macOS reports the Mac locked after the phone left, the Mac app shall take the cover down.
- **E10-REQ-11 — Lock failed:** IF macOS does not report the Mac locked within 5 s of a lock, THEN the Mac app shall take the cover down.
- **E10-REQ-12 — Used at the Mac, phone gone:** IF someone uses the Mac's physical keyboard or trackpad while covered with no phone connected, THEN the Mac app shall lock the Mac.
- **E10-REQ-13 — Used at the Mac, phone connected:** IF someone uses the Mac's physical keyboard or trackpad while covered and connected, THEN the Mac app shall show when it happened.
- **E10-REQ-14 — macOS prompt:** WHILE a macOS prompt is on screen, the Mac app shall lift the cover so the prompt can be answered at the Mac.
- **E10-REQ-15 — Screens change:** WHEN a screen is added or removed while covered, the Mac app shall cover every screen then present.
- **E10-REQ-16 — Cover switch off:** WHEN the user turns the cover switch off, the Mac app shall take the cover down at once.
- **E10-REQ-17 — Mac app hangs:** IF the Mac app's main work stops responding for 15 s while covered, THEN its separate watchdog shall lock the Mac and remove the cover.
- **E10-REQ-18 — Quit while covered:** WHEN the Mac app quits while the cover is up, the Mac app shall lock the Mac.
- **E10-REQ-19 — Lock screen switch:** The Screen & Privacy page shall offer a "Show the lock screen on iPhone" switch that starts on.
- **E10-REQ-20 — Lock screen shown:** WHILE the Mac is locked, a phone is connected and the lock screen switch is on, the phone shall show the Mac's lock screen.
- **E10-REQ-21 — Asleep display:** IF the Mac's display is asleep when the phone needs the lock screen, THEN the Mac app shall wake the display.
- **E10-REQ-22 — Password from the phone:** WHILE the phone shows the lock screen, the Mac shall accept a password and Return typed on the phone.
- **E10-REQ-23 — Back to live:** WHEN the Mac unlocks, the phone shall return to the live Mac picture.
- **E10-REQ-24 — Lock screen switch off:** WHILE the Mac is locked and the lock screen switch is off, the phone shall show a plain "Mac is locked" message with no picture.
- **E10-REQ-25 — Clipboard switch:** The Screen & Privacy page shall offer a "Share clipboard" switch that starts on.
- **E10-REQ-26 — Mac to phone:** WHILE the clipboard switch is on and a phone is connected, WHEN text is copied on the Mac, the phone's clipboard shall receive it.
- **E10-REQ-27 — Phone to Mac:** WHEN the user reopens the connected phone app after its clipboard changed, the phone app shall send that text to the Mac.
- **E10-REQ-28 — Text only:** Clipboard sharing shall carry plain text only.
- **E10-REQ-29 — Secrets stay:** IF text copied on the Mac is marked as a password manager's secret, THEN the Mac app shall not send it.
- **E10-REQ-30 — Size limit:** IF copied text exceeds 1,000,000 bytes, THEN the sending app shall not send it.
- **E10-REQ-31 — No echo:** WHEN clipboard text arrives from the other device, the receiving app shall not send that text back.
- **E10-REQ-32 — Clipboard switch off:** WHILE the clipboard switch is off, neither app shall send clipboard text on its own.
- **E10-REQ-33 — Settings kept:** The Mac app shall keep the Cover, lock screen and Share clipboard switches through a restart.
- **E10-REQ-34 — Simulator check:** The GitHub simulator check shall cover the phone's locked-Mac screens and clipboard text arriving from the Mac.
- **E10-REQ-35 — Unchanged phone clipboard:** IF the phone's clipboard has not changed since the phone app last sent it, THEN the phone app shall not read it.
- **E10-REQ-36 — Ignore when off:** IF the phone sends clipboard text on its own while the Share clipboard switch is off, THEN the Mac app shall ignore it.
- **E10-REQ-37 — Paste prompt tip:** The Screen & Privacy page shall show one line under the Share clipboard switch explaining the iPhone's "Paste from Other Apps: Allow" setting.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **Story 1** | Cover this Mac's screen: switch, black cover the phone sees through, lock on disconnect with countdown, every safety net; decisions proven by `swift test` and the GitHub simulator check; the real Mac's behaviour left for the user to try | E10-REQ-01 … E10-REQ-18, E10-REQ-33 | INV-1, INV-2, INV-3 | — |
| **Story 3** | Share clipboard both ways on epic-more-menu's clipboard message: Mac copies arrive on the phone, phone copies go when the user returns to the app, with the switch, secret and size filters and no echo | E10-REQ-25 … E10-REQ-37 | INV-1, INV-2 | — |
| **Story 2** | Lock screen on the phone: switch, lock screen picture, password typed on the phone, back to live, "Mac is locked" when off; reuses story 1's lock watching | E10-REQ-19 … E10-REQ-24, E10-REQ-33, E10-REQ-34 | INV-1, INV-2, INV-3 | — |

## Done when

- With Cover on, every Mac screen is black while the phone sees and controls everything; disconnecting from the phone locks the Mac at once, and pulling the connection locks it after 60 s.
- Typing on the Mac's own keyboard while it is covered and the phone is gone locks the Mac.
- With the lock screen setting on, a locked Mac shows its lock screen on the phone and unlocks with the password typed there.
- With Share clipboard on, text copied on the Mac pastes on the phone, and text copied on the phone pastes on the Mac after the user returns to the phone app; with it off, nothing crosses on its own.
- Each switch sits on the Screen & Privacy page and keeps its setting after the Mac app restarts.
- `swift test` covers the cover, lock and clipboard rules, and the GitHub simulator check covers the phone side.

## Boundaries

- Touch point: Share clipboard reuses the clipboard message epic-more-menu adds; owner: epic-more-menu.
- Touch point: the switches sit on the empty Screen & Privacy page epic-mac-window adds; owner: epic-mac-window.
- Non-goal: hiding notifications or individual windows.
- Non-goal: sharing images, files or rich text through the clipboard.
- Touch point: the "…" menu's Paste stays the manual way to send the phone's clipboard; owner: epic-more-menu.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-10) and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md, row Screen & Privacy
- research — _bmad-output/initiative-duobook-parity/local/screen-privacy-findings.md (DuoBook's cover, lock screen and clipboard rules; kept local)
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md

## Notes

- Decision (2026-12-05): Phone copies go to the Mac when the user returns to the phone app: the app checks the clipboard's change counter, which needs no permission, and only reads and sends the text when it changed, accepting iOS's paste prompt. The "…" menu's Paste stays the manual way.
- Decision (2026-12-05): The user can stop the paste prompt by setting "Paste from Other Apps" to Allow for Sidecar Mini in the iPhone's Settings app (UNVERIFIED wording on iOS 27); one line under the Share clipboard switch says so (E10-REQ-37).
- Decision (2026-12-05): A small new Mac-to-phone message tells the phone whether Share clipboard is on, with no forced update and no protocol version raise: the Mac also ignores clipboard text the phone sends on its own while the switch is off (E10-REQ-36), so an older phone does no harm.
- Decision (2026-12-05): IF iOS will not let the phone app set its clipboard in the background, THEN the phone puts the latest Mac text on its clipboard when the user opens the app.
- Decision (2026-12-05): With "Show the lock screen on iPhone" off, the phone shows a plain "Mac is locked" message with no picture.
- Decision (2026-12-05): The 5 s lock check, 15 s watchdog and 1,000,000-byte limit are this app's own values; notes on another app's internals stay in local/ only.
- Decision (2026-12-05): Build order Cover (story 1), then clipboard (story 3), then lock screen (story 2), one after another because all three change the same message handling on both apps; Cover goes first as the riskiest and builds the lock watching story 2 reuses.
- Decision (2026-12-05): Cover and lock screen wait only for the Mac window's Screen & Privacy page; only the clipboard story waits for epic-more-menu's story 1, which adds the clipboard message.
- Decision (2026-12-05): "Someone used this Mac" (E10-REQ-13) shows on the Screen & Privacy page beside the Cover switch.
- Decision (2026-12-05): One 60 s wait after a lost connection, since Sidecar Mini stays connected while the phone app is in the background.
- Decision (2026-12-05): The "…" menu's Copy and Paste keep working with Share clipboard off.
- Decision (2026-12-05): No epic PRD or UX design: the initiative's "behaving as DuoBook's do" settles behaviour at personal stakes; the Screen & Privacy page's look belongs to epic-mac-window's design pass.
- Assumption: UNVERIFIED that the phone picture keeps showing the pointer while the Mac's own pointer is hidden (E10-REQ-05), and that the cover stays out of the phone's picture in Mirror mode; no test can show either, so the user tries both after story 1 is built.
- Assumption: UNVERIFIED that the Mac accepts typed keys from the Mac app at the lock screen (E10-REQ-22) and that the lock screen can be captured; no test may lock the user's Mac, so the user tries both after story 2 is built.
- Assumption: Telling "disconnected on purpose" from "connection lost" (E10-REQ-06, E10-REQ-07) may need a new message; it then takes a new code (INV-1) and raises the protocol version if older builds break (INV-2).
- Decision (2026-12-05): No story in this epic needs a person; all three are hitl = false and proven by rule tests (`swift test`), the GitHub simulator check, and the device check on the real Mac and iPhone Duo (DeviceCheck/run.py with PhoneUITests, plus scripts on the Mac that read the lock state, screenshots, both clipboards and the Screen & Privacy switches). Stand-ins are named in each story: a script's key press for the Mac's own keyboard, a software-added screen for an external display, a firewall rule for the phone losing Wi-Fi, a "concealed" clipboard mark for a password manager, and the user's name read off the phone's screenshot for "shows the lock screen". Applies the initiative's 2026-12-05 Decision that no story needs a person (initiative-duobook-parity.md, Notes). Its real-iPhone part is replaced by the Decision below that no check uses the real iPhone, and its scripted Mac checks by the last Decision, that no test uses the user's Mac.
- Decision (2026-12-05): The USB cable stays plugged in for every device check. Only story 1's lost-connection checks need Wi-Fi: they turn on the Mac app's test-only "ignore the cable" setting and turn it off afterwards, and story 1 adds that setting unless a story built earlier already has. Stories 2 and 3 run over the cable unchanged. Applies the initiative's 2026-12-05 Decision on the cable (initiative-duobook-parity.md, Notes). Replaced by the Decision below; this epic adds no "ignore the cable" setting.
- Decision (2026-12-05): No check uses the real iPhone. The three stories' phone-side checks run on the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac, driven by the simulator test runner and AXe; the Mac-side scripts stay. They run on this Mac, not GitHub. Lost Wi-Fi is now simulated by freezing the simulator's phone app; the phone's clipboard is read and written with `xcrun simctl pbpaste`/`pbcopy` with the Simulator's own clipboard sync turned off; no cable check remains and no "ignore the cable" setting is added. Whether a real iPhone lets the app write its clipboard in the background stays UNVERIFIED. Applies the initiative's 2026-12-05 Decision that no check uses the real iPhone (initiative-duobook-parity.md, Notes). Replaced by the Decision below that no test uses the user's Mac.
- Decision (2026-12-05): No test uses the user's Mac. All three stories drop every local, simulator-on-this-Mac and scripted Mac check; the cover, lock screen and clipboard decisions and the switches' storage move into SidecarKit and are proven by `swift test`, the phone side by the GitHub simulator check against the stand-in Mac, plus the compile checks. What only the real Mac shows (the black cover, real locking and unlocking, the lock screen picture, the Mac's own keyboard, the Mac's clipboard, the Screen & Privacy page) is listed in each story under "Untested: the user tries this himself". hitl stays false. Applies the initiative's 2026-12-05 Decision that no test uses the user's Mac (initiative-duobook-parity.md, Notes).
