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
hitl: true
risk: medium
---

# Check for Updates installs the next release

## Description

Story 1's release build also publishes a signed update feed, and the Mac app finds, checks and installs a newer release from the Check for Updates button on epic-mac-window's General page and from a daily check that never asks first. A person creates the update-signing key, then installs one release and updates it to the next on the Mac.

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
| E12-REQ-13, E12-REQ-14 | A release is published | The feed at its fixed address names that version and a ZIP that downloads; the run passes | Opening the address; GitHub Actions page |
| E12-REQ-14 | A feed naming the wrong version | The release build run fails | GitHub Actions page |
| E12-REQ-15, E12-REQ-18 | Release N installed, N+1 published, user clicks Check for Updates and accepts | The app offers N+1, installs it and reopens showing N+1 | General page, About version |
| E12-REQ-16 | Newest release installed, user clicks the button | The app says it is up to date | Mac screen |
| E12-REQ-17 | Wi-Fi off, user clicks the button | The app says the check failed; a phone on USB stays connected | Mac screen and phone |
| E12-REQ-19 | A feed entry whose signature does not match its ZIP | The app refuses to install it | Mac screen, in a test |
| E12-REQ-20 | After the update to N+1 | The phone shows the Mac screen and moves the pointer; macOS asks for nothing | Phone and Mac screens |
| E12-REQ-22, E12-REQ-23, E12-REQ-24 | Fresh install of N, opened twice, left running a day after N+1 appears | No question about automatic checks; N+1 is offered without a click | Mac screen |

Verify: With release N installed and Screen Recording allowed, the user merges release N+1, clicks Check for Updates, installs it, and the app reopens at N+1 still sharing its screen and moving the pointer from the phone; clicking again says it is up to date.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-releases/epic-releases.md, sections Requirements and Notes
- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md (the General page)
- reference — sparkle-project.org/documentation/ (appcast, CFBundleVersion comparison, SUEnableAutomaticChecks)
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release.yml, step "Verify published updater endpoint"

## Notes

- Person's steps: create the update-signing key pair, keep the private half in fnox and the repo's secrets; install release N; merge release N+1; update and check the phone.
- Assumption: A daily check that finds nothing newer or cannot reach the feed shows the user nothing (epic Notes).
- Assumption: An update found by the daily check is offered, not installed without the user (epic Notes).
- Assumption: UNVERIFIED that macOS asks for Screen Recording once more when moving from a copy built in Xcode to a released copy; this story's check goes from one release to the next (epic Notes).
