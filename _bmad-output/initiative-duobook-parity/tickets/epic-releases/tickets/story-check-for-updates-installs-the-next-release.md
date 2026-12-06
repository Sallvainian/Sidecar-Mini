---
id: 2
type: story
title: "Check for Updates installs the next release"
parent: epic-releases
covers: [E12-REQ-13, E12-REQ-14, E12-REQ-15, E12-REQ-16, E12-REQ-17, E12-REQ-18, E12-REQ-19, E12-REQ-20, E12-REQ-22, E12-REQ-23, E12-REQ-24]
okrs: []
invariants: []
context: [project.yml, Host/HostApp.swift, SidecarKit/Package.swift, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md]
after: [1, epic-mac-window]
refined: true
hitl: false
risk: medium
---

# Check for Updates installs the next release

## Description

Story 1's release build also publishes a signed update feed, and the Mac app finds, checks and installs a newer release from the Check for Updates button on epic-mac-window's General page and from a daily check that never asks first. The build agent creates the update-signing key with fnox and gh, and the release's GitHub job checks the feed it publishes.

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
- Also changes: what the app shows after each check (button or daily; newer, none newer, unreachable) is a small rule in SidecarKit, UpdateRules, so swift test covers it; the Mac app calls it from Sparkle's results (initiative Notes, Decision "no test uses the user's Mac").

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E12-REQ-13, E12-REQ-14 | A release is published | The job fetches the feed from its fixed address and fails unless it names the new version and its ZIP downloads | GitHub release job step (the feed check itself) |
| E12-REQ-13 | The published feed's entry | The ZIP's update signature verifies against the public key the app carries, or the job fails | GitHub release job step (signing) |
| E12-REQ-14 | In a manual run with no tag, the feed check pointed at a saved feed that names the wrong version | The feed check rejects it | GitHub release job step. Stand-in: a known-bad feed instead of a real broken release |
| E12-REQ-22, E12-REQ-23 | The built app's Info.plist | Automatic checks on, an interval of 86400 seconds, the feed address and the public key are set, or the job fails | GitHub release job step |
| E12-REQ-15, E12-REQ-16, E12-REQ-17 | The update rule in SidecarKit, given a check started by the button with each outcome: newer release, none newer, feed unreachable | Offer that version; say up to date; say the check failed | swift test (UpdateRules) |
| E12-REQ-24, E12-REQ-17 | The same rule given a daily check with each outcome | Offer the newer release as the button does; show nothing when none is newer or the feed is unreachable | swift test (UpdateRules) |
| Sparkle added | The Mac app with Sparkle and the General page's Check for Updates | The Mac compile check passes | Compile check |

Verify: swift test passes the UpdateRules cases (button: offer, up to date, failed; daily: offer or nothing); when the build agent merges release N+1 with gh, the release's GitHub job passes only if the feed at its fixed address names N+1, its ZIP downloads and its signature verifies with the app's public key, and the built app's Info.plist turns on a check every 86400 seconds; the Mac compile check passes.

Untested: the user tries this himself:
- E12-REQ-15, E12-REQ-18: with release N installed, clicking Check for Updates offers N+1, installs it and reopens at N+1; clicking again says it is up to date.
- E12-REQ-17: with the Mac offline, the button says the check failed and a connected phone keeps its picture.
- E12-REQ-19: an update whose signature does not match is refused (Sparkle's own check; not something to try by hand without a doctored feed).
- E12-REQ-20: after the update, the phone still shows the screen and moves the pointer with no new macOS permission request.
- E12-REQ-22, E12-REQ-23, E12-REQ-24: the app never asks whether to check automatically, and offers a newer release within a day without a click.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-releases/epic-releases.md, sections Requirements and Notes
- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md (the General page)
- reference — sparkle-project.org/documentation/ (appcast, CFBundleVersion comparison, SUEnableAutomaticChecks)
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release.yml, step "Verify published updater endpoint"

## Notes

- Decision (2026-12-05): No step needs a person; hitl false, checks automated as above (initiative Notes, Decision "No story needs a person").
- Build agent's one-time setup: create the update-signing key pair, keep the private half in fnox and set it as a repo secret with gh secret set; the app carries the public half. The agent merges release N+1's pull request with gh and publishes it as a real public release; nothing waits on the user (initiative Notes, user).
- Decision (2026-12-05): No test uses the user's Mac (initiative Notes, Decision "no test uses the user's Mac", user; it replaces the simulator-on-this-Mac and scripted-Mac checks). Every check here is a SidecarKit swift test, a compile check, or a step in the release's GitHub job (signing, notarization and the release files); nothing drives the Mac app or connects the simulator to it. The rest is listed under "Untested: the user tries this himself".
- Assumption: A daily check that finds nothing newer or cannot reach the feed shows the user nothing (epic Notes).
- Assumption: An update found by the daily check is offered, not installed without the user (epic Notes).
- Assumption: UNVERIFIED that macOS asks for Screen Recording once more when moving from a copy built in Xcode to a released copy; this story's check goes from one release to the next (epic Notes).
