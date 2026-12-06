---
type: epic
title: "Mac app releases ship from GitHub with Check for Updates"
parent: "initiative-duobook-parity"
covers: ["CAP-12"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: []
refined: true
risk: high
---

# Mac app releases ship from GitHub with Check for Updates

## Description

release-please and a release build, set up like Pack-Manager, publish a signed, notarized universal Mac app as a DMG and a ZIP; Check for Updates in General finds and installs new releases.

## Outcome

The user installs and updates the Mac app from GitHub without macOS warnings.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

How Pack-Manager does each step is in its `.github/workflows/release-please.yml` and `release.yml` (References); these lines say what must hold.

- **E12-REQ-01 — Release pull request:** WHEN a feat: or fix: commit reaches main, the release workflow shall open or update one release pull request naming the next version.
- **E12-REQ-02 — Version and changelog:** The release pull request shall set the Mac app's version and add the release's feat: and fix: commits to CHANGELOG.md.
- **E12-REQ-03 — Quiet commits:** IF only chore:, docs:, ci:, refactor: or test: commits reached main since the last release, THEN the release workflow shall propose no release.
- **E12-REQ-04 — Tag and Release:** WHEN the release pull request merges, the release workflow shall create the version's tag and GitHub Release.
- **E12-REQ-05 — Stalled release:** IF a release pull request merges and no tag or GitHub Release follows, THEN the release workflow shall end its run as failed.
- **E12-REQ-06 — Build number:** The release build shall give each release a build number higher than every earlier release's.
- **E12-REQ-07 — DMG and ZIP:** WHEN a GitHub Release is created, the release build shall attach the Mac app to it as a DMG and a ZIP.
- **E12-REQ-08 — Universal app:** The release build shall produce a Mac app containing Apple silicon and Intel code.
- **E12-REQ-09 — Signed and notarized:** The release build shall sign the Mac app with Developer ID and notarize the app and the DMG.
- **E12-REQ-10 — Gatekeeper gate:** IF the built app or DMG fails the macOS Gatekeeper check, THEN the release build shall attach no files.
- **E12-REQ-11 — Test run:** WHEN the release build is started manually without a tag, the release build shall keep its files on the run and publish nothing.
- **E12-REQ-12 — Repair run:** WHEN the release build is started manually with an existing tag, the release build shall rebuild that tag's code and replace its files.
- **E12-REQ-13 — Update feed:** WHEN the release build attaches a release's files, the release build shall publish an update feed naming that release's ZIP and its update signature.
- **E12-REQ-14 — Feed check:** IF the published feed lacks the new version or its ZIP will not download, THEN the release build shall end its run as failed.
- **E12-REQ-15 — Check for Updates:** WHEN the user clicks Check for Updates on the General page, the Mac app shall read the update feed and offer any newer release.
- **E12-REQ-16 — Up to date:** IF the update feed holds no newer release, THEN the Mac app shall tell the user it is up to date.
- **E12-REQ-17 — Check fails:** IF the update feed cannot be reached, THEN the Mac app shall tell the user the check failed and keep running.
- **E12-REQ-18 — Install:** WHEN the user accepts an offered update, the Mac app shall install it and reopen at the new version.
- **E12-REQ-19 — Bad signature:** IF a downloaded update fails its update signature check, THEN the Mac app shall refuse to install it.
- **E12-REQ-20 — Permissions kept:** The Mac app shall keep its Screen Recording and Accessibility permissions through an update from one release to the next.
- **E12-REQ-21 — User merges:** The release workflow shall leave the release pull request open until the user or the build merges it.
- **E12-REQ-22 — Daily check:** WHILE the Mac app runs, the Mac app shall check the update feed once a day without being asked.
- **E12-REQ-23 — No permission prompt:** The Mac app shall never ask the user whether to check for updates automatically.
- **E12-REQ-24 — Daily offer:** WHEN a daily check finds a newer release, the Mac app shall offer it as Check for Updates does.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | A release the user merges puts a signed, notarized universal Mac app on GitHub as a DMG and a ZIP; test and repair runs; commit-prefix rule in AGENTS.md | E12-REQ-01, E12-REQ-02, E12-REQ-03, E12-REQ-04, E12-REQ-05, E12-REQ-06, E12-REQ-07, E12-REQ-08, E12-REQ-09, E12-REQ-10, E12-REQ-11, E12-REQ-12, E12-REQ-21 | — | — |
| **S2** | Each release also publishes a signed update feed; Check for Updates on the General page and a daily check find, check and install the next release | E12-REQ-13, E12-REQ-14, E12-REQ-15, E12-REQ-16, E12-REQ-17, E12-REQ-18, E12-REQ-19, E12-REQ-20, E12-REQ-22, E12-REQ-23, E12-REQ-24 | — | — |

## Done when

- Merging a release on GitHub attaches a DMG and a ZIP that Gatekeeper's check (spctl) accepts as notarized Developer ID on Apple silicon, in the release's GitHub job; the installed app serving the phone is untested, for the user to try.
- The released app contains both Apple silicon and Intel code (lipo -archs lists arm64 and x86_64); running it on Intel stays UNVERIFIED without an Intel Mac.
- Check for Updates in the General page finds the next release and installs it (untested; the user tries it).
- Screen Recording permission survives an update (untested; the user tries it).
- A feat: or fix: commit on main makes no release until the user or the build merges the release pull request.
- With no click, the app finds a newer release within a day of its publication and offers it, never having asked whether to check (the offer rule is a SidecarKit test and the daily setting is checked in the release job; the day itself is untested).

## Boundaries

- Non-goal: a PKG (decided 2026-12-05) and releasing the iPhone app or the Viewer.
- Touch point: commit messages switch to feat: / fix: style, which release-please reads.
- Touch point: the General page and its About section; owner: epic-mac-window, which leaves Check for Updates to this epic.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-12) and Notes
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release-please.yml and release.yml
- reference — github.com/Sallvainian/Pack-Manager, release-please-config.json and .release-please-manifest.json
- reference — sparkle-project.org/documentation/ (appcast, CFBundleVersion comparison, SUEnableAutomaticChecks)

## Notes

- Decision (2026-12-05): No auto-ship. The release pull request stays open and gathers changes; a release happens only when the user merges it on GitHub, because work lands on main half-finished across stories (user).
- Decision (2026-12-05): The Mac app checks for updates by itself once a day, plus the Check for Updates button; the setting is fixed, so Sparkle never asks on the second launch (user).
- Decision (2026-12-05): Two stories in build order: S1 a release the user merges puts a signed, notarized app on GitHub; S2 the update feed, Check for Updates and the daily check (user approved).
- Decision (2026-12-05): S1 starts now, since it uses nothing from the Mac window; only S2 waits on epic-mac-window, for the General page. The whole-epic gate is removed from this file; the initiative's tickets.toml now says only story 12.2 needs the General page (user).
- Decision (2026-12-05): S2 waits on S1, whose release build it extends with the update feed.
- Decision (2026-12-05): No story needs a person (initiative Notes, Decision "No story needs a person"). Both stories are hitl false; every check runs by gh, scripts on the Mac or the phone app on the simulator, and the build agent merges release pull requests with gh in the user's place. (user)
- Decision (2026-12-05): The build merges release pull requests and publishes real public releases (0.1.0 and the next) itself to prove the release and update flow; this updates the no-auto-ship Decision for testing, and the release workflow still never merges by itself (initiative Notes, user).
- Decision (2026-12-05): No check uses the real iPhone; this replaces the cable Decision (initiative Notes, Decision "no check uses the real iPhone", user). The phone side of both stories runs in the iPhone Duo simulator on this Mac, connected to the real Mac app and driven by the simulator test runner and AXe, on this Mac rather than GitHub. The USB checks and the "ignore the cable" setting are dropped; USB under the hardened runtime stays UNVERIFIED. Replaced by the next Decision.
- Decision (2026-12-05): No test uses the user's Mac (initiative Notes, Decision "no test uses the user's Mac", user; it replaces the simulator-on-this-Mac and scripted-Mac checks). Every check here is a SidecarKit swift test, a compile check, or a step in the release's GitHub job (signing, notarization and the release files); nothing drives the Mac app or connects the simulator to it. The rest is listed under "Untested: the user tries this himself". Story 2 moves what the app shows after a check into SidecarKit (UpdateRules) so swift test covers it.
- Assumption: No epic PRD and no architecture design: the initiative's Decisions, Pack-Manager's setup and Sparkle settle the behaviour, at personal-project stakes.
- Assumption: Only part of Pack-Manager's flow carries over (tag checkout, Gatekeeper check, test and repair runs, feed check); its self-merge and second release-please run are left out by the no-auto-ship Decision, and its Tauri build steps are rewritten for Xcode on the xcode-27 runner tests.yml uses.
- Assumption: UNVERIFIED that the Mac app still captures the screen, makes the virtual display, talks USB and injects input with the hardened runtime on; notarization needs it, and project.yml turns it off for SidecarHost (ENABLE_HARDENED_RUNTIME: NO).
- Assumption: The build number (CURRENT_PROJECT_VERSION, fixed at "1" in project.yml) rises with every release, because Sparkle compares it and not the displayed version (Sparkle docs).
- Assumption: The build agent adds the Developer ID certificate and App Store Connect API key to this repo's secrets with gh, keeping each value in fnox, under Pack-Manager's names (MAC_CSC_LINK, MAC_CSC_KEY_PASSWORD, APPLE_API_KEY, APPLE_API_KEY_ID, APPLE_API_ISSUER); Sidecar-Mini holds only CLAUDE_CODE_OAUTH_TOKEN today.
- Assumption: The build agent creates the update-signing key pair, keeping the private half in fnox and the repo secrets; the app carries the public half.
- Assumption: The build number sits in project.yml's shared settings, so raising it also raises the iPhone app's and the Viewer's; neither is released.
- Assumption: A daily check that finds nothing newer or cannot reach the feed shows the user nothing; only the button reports those.
- Assumption: An update found by the daily check is offered, not installed without the user.
- Assumption: The first release is forced to 0.1.0, because no commit on main uses feat: or fix: yet.
- Assumption: UNVERIFIED that macOS asks for Screen Recording again once when the user moves from a copy built in Xcode (Apple Development signature) to a released copy (Developer ID); the Done when check runs from one release to the next.
