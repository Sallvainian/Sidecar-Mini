---
id: 1
type: story
title: "A release the user merges puts a signed, notarized Mac app on GitHub"
parent: epic-releases
covers: [E12-REQ-01, E12-REQ-02, E12-REQ-03, E12-REQ-04, E12-REQ-05, E12-REQ-06, E12-REQ-07, E12-REQ-08, E12-REQ-09, E12-REQ-10, E12-REQ-11, E12-REQ-12, E12-REQ-21]
okrs: []
invariants: []
context: [project.yml, .github/workflows/tests.yml, AGENTS.md]
after: []
refined: true
hitl: false
risk: high
---

# A release the user merges puts a signed, notarized Mac app on GitHub

## Description

release-please gathers feat: and fix: commits on main into one release pull request; when it is merged, a release build attaches a signed, notarized universal DMG and ZIP to the new GitHub Release, starting at 0.1.0, and story 2 later adds the update feed to this build. The build agent adds the signing secrets with gh and fnox, merges the first release pull request with gh, publishing the real 0.1.0, and the release's GitHub job checks the files it publishes.

## Requirements

- **E12-REQ-01 — Gathers changes:** WHEN a feat: or fix: commit reaches main, the release workflow shall add it to the open release pull request.
- **E12-REQ-01 — One pull request:** IF no release pull request is open, THEN the release workflow shall open one naming the next version.
- **E12-REQ-21 — Never merges itself:** The release workflow shall leave the release pull request open until the user or the build merges it.
- **E12-REQ-02 — Version:** The release pull request shall set the Mac app's displayed version to the version it names.
- **E12-REQ-02 — Changelog:** The release pull request shall list in CHANGELOG.md each feat: and fix: commit since the last release.
- **E12-REQ-03 — Quiet commits:** IF only chore:, docs:, ci:, refactor: or test: commits reached main since the last release, THEN the release workflow shall open no release pull request.
- **E12-REQ-04 — Tag and Release:** WHEN the release pull request is merged, the release workflow shall create the tag v plus the version and its GitHub Release.
- **E12-REQ-05 — Stalled release:** IF a merged release pull request produces no tag or GitHub Release, THEN the release workflow shall end its run as failed.
- **E12-REQ-06 — Build number:** The release build shall give each release a build number higher than every earlier release's.
- **E12-REQ-07 — Built from the tag:** The release build shall build the Mac app from the code at the release's tag.
- **E12-REQ-07 — DMG and ZIP:** WHEN a GitHub Release is created, the release build shall attach a DMG and a ZIP of the Mac app, each named with the version.
- **E12-REQ-08 — Universal app:** The released Mac app shall contain arm64 and x86_64 code.
- **E12-REQ-09 — Developer ID:** The release build shall sign the Mac app with the Developer ID Application certificate of team W778837A9L.
- **E12-REQ-09 — Notarized:** The release build shall notarize the Mac app and the DMG and staple the result to each.
- **E12-REQ-10 — Gatekeeper gate:** IF Gatekeeper rejects the built app or DMG, THEN the release build shall end as failed without attaching any file.
- **E12-REQ-11 — Test run:** WHEN the release build is started manually without a tag, the release build shall keep the DMG and ZIP on that run only.
- **E12-REQ-12 — Repair run:** WHEN the release build is started manually with an existing tag, the release build shall rebuild that tag's files and replace them.

## Invariants & Boundaries

- Binding invariants: none; this story changes no message between the Mac and the phone.
- Must not change: the Tests workflow's checks, the iPhone app and the Viewer, which are not released.
- Also changes: AGENTS.md tells agents to start each commit message with feat:, fix:, chore:, docs:, ci:, refactor: or test:, and says which ones make a release (epic Boundaries touch point).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E12-REQ-02, E12-REQ-07 | The build from a release's tag | The built app's displayed version (CFBundleShortVersionString) equals the tag's version, or the job fails | GitHub release job step |
| E12-REQ-04, E12-REQ-07 | A merged release pull request | After uploading, the job reads the Release back and fails unless tag v plus the version, a DMG and a ZIP named with the version are there | GitHub release job step |
| E12-REQ-06 | Any release after the first | The job downloads the previous release's ZIP and fails unless the new app's build number (CFBundleVersion) is higher | GitHub release job step |
| E12-REQ-08 | The built app | lipo -archs on its program lists arm64 and x86_64, or the job fails | GitHub release job step |
| E12-REQ-09, E12-REQ-10 | The built app and DMG, given the quarantine flag a browser download adds, on GitHub's Mac runner | codesign --verify --deep --strict passes; xcrun stapler validate passes on each; spctl accepts both with source "Notarized Developer ID"; otherwise the job fails before any upload | GitHub release job step (signing and notarization). Stand-in for "opens with no security warning": the checks Gatekeeper runs before it decides to warn |
| E12-REQ-10 | In a manual run with no tag, a copy of the built app with its signature removed (codesign --remove-signature) | The Gatekeeper step rejects the copy; the job file runs that step before the upload step | GitHub release job step (signing). Stand-in: a known-bad copy instead of a real failed release |
| E12-REQ-11 | The build agent starts the release build with gh workflow run and no tag | The job's last step checks the DMG and ZIP were kept as run artifacts and no Release changed | GitHub release job step |
| E12-REQ-12 | The build agent starts the release build with gh workflow run and tag v0.1.0 | The job's last step checks 0.1.0's DMG and ZIP carry upload times later than the run's start | GitHub release job step |
| Hardened runtime (epic Notes) | project.yml with the hardened runtime on for SidecarHost | The Mac compile check passes | Compile check |

Verify: When the build agent merges the first release pull request with gh, the release's GitHub job builds 0.1.0 from the tag and passes only if the app reads 0.1.0, lipo lists arm64 and x86_64, codesign, stapler and spctl accept the app and the DMG as notarized Developer ID, and the Release holds a DMG and a ZIP named with 0.1.0; the Mac compile check passes with the hardened runtime on.

Untested: the user tries this himself:
- E12-REQ-01, E12-REQ-21: feat: and fix: commits gather in one open release pull request that stays open until it is merged (seen on GitHub's pull requests page).
- E12-REQ-02: the release pull request adds the release's feat: and fix: commits to CHANGELOG.md.
- E12-REQ-03: a docs:-only change opens no release pull request.
- E12-REQ-05: a merged release pull request with no tag ends the run as failed (shows only if GitHub misbehaves; hard to try on purpose).
- The released app on the Mac: the DMG opens with no warning, and the phone shows the extra display, taps, types and moves the pointer over Wi-Fi and the USB cable with the hardened runtime on.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-releases/epic-releases.md, sections Requirements and Notes
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release-please.yml (its self-merge and second release-please run are left out)
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release.yml (tag checkout, Gatekeeper check, test and repair runs)
- reference — github.com/Sallvainian/Pack-Manager, release-please-config.json and .release-please-manifest.json

## Notes

- Decision (2026-12-05): No step needs a person; hitl false, checks automated as above (initiative Notes, Decision "No story needs a person").
- Decision (2026-12-05): Risk high: notarization needs the hardened runtime, which can stop Mac features working for every later epic.
- Check beyond the criteria: before the first real release, the build agent starts the release build with gh workflow run and no tag, so the GitHub job runs its signing, notarization and lipo checks once before anything is published.
- Build agent's one-time setup: export the Developer ID Application certificate, store it, its password and the App Store Connect API key, key ID and issuer in fnox, and set MAC_CSC_LINK, MAC_CSC_KEY_PASSWORD, APPLE_API_KEY, APPLE_API_KEY_ID and APPLE_API_ISSUER with gh secret set. The agent merges the release pull requests with gh.
- Decision (2026-12-05): The build merges release pull requests and publishes real public releases (0.1.0 and the next) itself; nothing waits on the user to merge (initiative Notes, user).
- Decision (2026-12-05): No test uses the user's Mac (initiative Notes, Decision "no test uses the user's Mac", user; it replaces the simulator-on-this-Mac and scripted-Mac checks). Every check here is a SidecarKit swift test, a compile check, or a step in the release's GitHub job (signing, notarization and the release files); nothing drives the Mac app or connects the simulator to it. The rest is listed under "Untested: the user tries this himself".
- Assumption: UNVERIFIED that the first Developer ID copy keeps the Screen Recording and Accessibility permissions given to the Xcode-built copy. macOS lets only a person grant them, so if it asks, the user grants them when he tries the released app.
- Assumption: UNVERIFIED that screen capture, the virtual display, USB and input injection still work with the hardened runtime on (epic Notes).
- Assumption: The first release is forced to 0.1.0 with a Release-As footer, because no commit on main uses feat: or fix: yet.
- Assumption: UNVERIFIED that the Tests workflow runs on a release pull request opened with GitHub's built-in token; Pack-Manager adds a RELEASE_PLEASE_TOKEN secret for that.
