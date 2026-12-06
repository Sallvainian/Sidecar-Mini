---
id: 2
type: story
title: "Check for Updates installs the next release"
parent: epic-releases
covers: [E12-REQ-13, E12-REQ-14, E12-REQ-15, E12-REQ-16, E12-REQ-17, E12-REQ-18, E12-REQ-19, E12-REQ-20, E12-REQ-22, E12-REQ-23, E12-REQ-24]
okrs: []
invariants: []
context: [project.yml, Host/HostApp.swift, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md]
after: [1, epic-mac-window]
refined: true
hitl: false
risk: medium
---

# Check for Updates installs the next release

## Description

Story 1's release build also publishes a signed update feed, and the Mac app finds, checks and installs a newer release from the Check for Updates button on epic-mac-window's General page and from a daily check that never asks first. The build agent creates the update-signing key with fnox and gh, and a script on the Mac installs one release, updates it to the next and checks with the iPhone Duo simulator that the phone side still works.

## Requirements

- **E12-REQ-13 — Feed published:** WHEN the release build attaches a release's files, the release build shall publish an update feed naming that version and its ZIP.
- **E12-REQ-13 — Feed signed:** The update feed shall carry the ZIP's update signature made with the update-signing key.
- **E12-REQ-13 — One address:** The Mac app shall read the update feed from one fixed address that always serves the newest release's feed.
- **E12-REQ-14 — Feed check:** IF the published feed lacks the new version or its ZIP will not download, THEN the release build shall end its run as failed.
- **E12-REQ-15 — Button:** WHEN the user clicks Check for Updates on the General page, the Mac app shall read the update feed.
- **E12-REQ-15 — Offer:** WHEN a check finds a newer release, the Mac app shall show its version and offer to install it.
- **E12-REQ-16 — Up to date:** IF a check started by the button finds no newer release, THEN the Mac app shall tell the user it is up to date.
- **E12-REQ-17 — Check fails:** IF a check started by the button cannot reach the update feed, THEN the Mac app shall tell the user the check failed.
- **E12-REQ-17 — Keeps serving:** IF any check cannot reach the update feed, THEN the Mac app shall keep serving a connected phone.
- **E12-REQ-18 — Install:** WHEN the user accepts an offered update, the Mac app shall install it and reopen at the new version.
- **E12-REQ-19 — Bad signature:** IF a downloaded update fails its update signature check, THEN the Mac app shall refuse to install it.
- **E12-REQ-20 — Screen Recording kept:** WHEN the Mac app reopens after an update between releases, the Mac app shall capture the screen without a new permission request.
- **E12-REQ-20 — Accessibility kept:** WHEN the Mac app reopens after an update between releases, the Mac app shall move the pointer from the phone without a new permission request.
- **E12-REQ-22 — Daily check:** WHILE the Mac app runs, the Mac app shall check the update feed once every 24 hours without a click.
- **E12-REQ-23 — No permission prompt:** The Mac app shall never ask the user whether to check for updates automatically.
- **E12-REQ-24 — Daily offer:** WHEN a daily check finds a newer release, the Mac app shall offer it as the button does.

## Invariants & Boundaries

- Binding invariants: none; this story changes no message between the Mac and the phone.
- Must not change: the General page's other items, owned by epic-mac-window; story 1's DMG, signing and Gatekeeper gate.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E12-REQ-13, E12-REQ-14 | A release is published | The feed at its fixed address names the version gh release view reports and a ZIP that downloads; the release build run passed | Scripted check: curl the feed and the ZIP; gh run view |
| E12-REQ-14 | The release build's feed check, run on the Mac against a feed naming the wrong version | It exits failed | Scripted check on the Mac. Stand-in: it runs the check's own logic; no real release is broken |
| E12-REQ-15, E12-REQ-18 | Release N copied from its DMG into Applications by the logged-in user, N+1 published; the script clicks Check for Updates on the General page, then the install button | The app offers N+1, installs it and reopens; the installed app's CFBundleShortVersionString reads N+1 and a new process of it is running | Scripted check on the Mac: clicks and reads the app's windows through macOS accessibility (osascript), PlistBuddy, pgrep |
| E12-REQ-16 | Newest release installed; the script clicks the button | The window's text says the app is up to date | Scripted check on the Mac: osascript reads the window |
| E12-REQ-17 | A copy of the app whose feed address points at a port on the Mac where nothing answers; the iPhone Duo simulator connected to it; the script clicks the button | The window's text says the check failed; the simulator phone check's still-streaming step then passes | Scripted check plus simulator phone check on this Mac. Stand-in for turning Wi-Fi off, which would also cut the build agent's own connection |
| E12-REQ-19 | A copy of the app whose feed is served from the Mac itself and names N+1's ZIP with a signature that does not match it; the script clicks the button and accepts | The app shows an install error and the installed version still reads N | Scripted check on the Mac: local web server, osascript, PlistBuddy |
| E12-REQ-20 | Right after the update to N+1, with no click anywhere; the iPhone Duo simulator on this Mac | The simulator phone check passes connect, tap, drag, typing, trackpad and a stranger's connection, with no step skipped | Simulator phone check on this Mac (simulator UI tests with AXe, Mac log, recording window). Stand-in for "macOS asks for nothing": capture and pointer movement only work unattended when both permissions carried over |
| E12-REQ-22, E12-REQ-23, E12-REQ-24 | Fresh install of N (its saved settings deleted with defaults delete), opened, quit and opened again; then, with N+1 published, the saved last-check time set 25 hours back with defaults write and the app opened a third time | No window about automatic checks after the first or second launch; the built Info.plist turns automatic checks on every 86400 seconds; within five minutes of the third launch N+1 is offered with no click | Scripted check on the Mac: osascript lists the app's windows; PlistBuddy. Stand-in: moving the last-check time back stands in for a day passing |

Verify: With release N installed and its Screen Recording allowed, the build agent merges release N+1 with gh; a script clicks Check for Updates through macOS accessibility, accepts the offer, and finds N+1 installed and running; the simulator phone check on this Mac then passes with none skipped; clicking the button again shows the app is up to date.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-releases/epic-releases.md, sections Requirements and Notes
- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md (the General page)
- reference — sparkle-project.org/documentation/ (appcast, CFBundleVersion comparison, SUEnableAutomaticChecks)
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release.yml, step "Verify published updater endpoint"

## Notes

- Decision (2026-12-05): No step needs a person; hitl false, checks automated as above (initiative Notes, Decision "No story needs a person").
- Build agent's one-time setup: create the update-signing key pair, keep the private half in fnox and set it as a repo secret with gh secret set; the app carries the public half. The agent merges release N+1's pull request with gh and publishes it as a real public release; nothing waits on the user (initiative Notes, user).
- Script preconditions: the terminal that runs the scripted checks and the simulator phone check has the Accessibility permission (clicking the button and the typing steps both need it); the iPhone Duo simulator (iOS 27.2) is installed on this Mac.
- Decision (2026-12-05): No check uses the real iPhone (initiative Notes, Decision "no check uses the real iPhone", user; it replaces the cable Decision). The phone side runs as the simulator phone check (the iPhone Duo simulator on this Mac runs the phone app's UI tests through the simulator test runner, with AXe for taps and typing, connected over the network to the real Sidecar Mini app on the same Mac; a script reads the Mac app's log and a recording window on the phone's display, as DeviceCheck/run.py does); these checks run on this Mac, not GitHub. The cable checks and the "ignore the cable" setting are dropped.
- Assumption: Release N is installed by the logged-in user, so installing N+1 asks for no administrator password.
- Assumption: A daily check that finds nothing newer or cannot reach the feed shows the user nothing (epic Notes).
- Assumption: An update found by the daily check is offered, not installed without the user (epic Notes).
- Assumption: UNVERIFIED that macOS asks for Screen Recording once more when moving from a copy built in Xcode to a released copy; this story's check goes from one release to the next (epic Notes).
