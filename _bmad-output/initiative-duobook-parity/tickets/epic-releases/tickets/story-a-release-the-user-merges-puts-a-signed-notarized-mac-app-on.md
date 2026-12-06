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
hitl: true
risk: high
---

# A release the user merges puts a signed, notarized Mac app on GitHub

## Description

release-please gathers feat: and fix: commits on main into one release pull request; when the user merges it, a release build attaches a signed, notarized universal DMG and ZIP to the new GitHub Release, starting at 0.1.0, and story 2 later adds the update feed to this build. A person adds the signing secrets to the repo, merges the first release pull request, and opens the DMG on the Mac.

## Requirements

- **E12-REQ-01 — Gathers changes:** WHEN a feat: or fix: commit reaches main, the release workflow shall add it to the open release pull request.
- **E12-REQ-01 — One pull request:** IF no release pull request is open, THEN the release workflow shall open one naming the next version.
- **E12-REQ-21 — Never merges itself:** The release workflow shall leave the release pull request open until the user merges it.
- **E12-REQ-02 — Version:** The release pull request shall set the Mac app's displayed version to the version it names.
- **E12-REQ-02 — Changelog:** The release pull request shall list in CHANGELOG.md each feat: and fix: commit since the last release.
- **E12-REQ-03 — Quiet commits:** IF only chore:, docs:, ci:, refactor: or test: commits reached main since the last release, THEN the release workflow shall open no release pull request.
- **E12-REQ-04 — Tag and Release:** WHEN the user merges the release pull request, the release workflow shall create the tag v plus the version and its GitHub Release.
- **E12-REQ-05 — Stalled release:** IF a merged release pull request produces no tag or GitHub Release, THEN the release workflow shall end its run as failed.
- **E12-REQ-06 — Build number:** The release build shall give each release a build number higher than every earlier release's.
- **E12-REQ-07 — Built from the tag:** The release build shall build the Mac app from the code at the release's tag.
- **E12-REQ-07 — DMG and ZIP:** WHEN a GitHub Release is created, the release build shall attach a DMG and a ZIP of the Mac app, each named with the version.
- **E12-REQ-08 — Universal app:** The released Mac app shall contain arm64 and x86_64 code.
- **E12-REQ-09 — Developer ID:** The release build shall sign the Mac app with the Developer ID Application certificate of team W778837A9L.
- **E12-REQ-09 — Notarized:** The release build shall notarize the Mac app and the DMG and staple the result to each.
- **E12-REQ-10 — Gatekeeper gate:** IF Gatekeeper rejects the built app or DMG, THEN the release build shall end as failed without attaching any file.
- **E12-REQ-11 — Test run:** WHEN a person runs the release build by hand without a tag, the release build shall keep the DMG and ZIP on that run only.
- **E12-REQ-12 — Repair run:** WHEN a person runs the release build by hand with an existing tag, the release build shall rebuild that tag's files and replace them.

## Invariants & Boundaries

- Binding invariants: none; this story changes no message between the Mac and the phone.
- Must not change: the Tests workflow's checks, the iPhone app and the Viewer, which are not released.
- Also changes: AGENTS.md tells agents to start each commit message with feat:, fix:, chore:, docs:, ci:, refactor: or test:, and says which ones make a release (epic Boundaries touch point).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E12-REQ-01, E12-REQ-21 | Two fix: commits pushed to main, a minute apart | One open release pull request lists both; it is still open an hour later | GitHub pull requests page |
| E12-REQ-02 | The release pull request | It changes the displayed version and adds both commits to CHANGELOG.md | Pull request's changed files |
| E12-REQ-03 | Only a docs: commit since the last release | No release pull request is opened | GitHub pull requests page |
| E12-REQ-04, E12-REQ-07 | The user merges the release pull request | Tag and GitHub Release for the version exist, with a DMG and a ZIP named with it | GitHub Releases page |
| E12-REQ-05 | A merged release pull request with no tag created | The release workflow run shows failed | GitHub Actions page |
| E12-REQ-06 | Two releases in a row | The second app's build number is higher than the first's | Get Info on each app, or its Info.plist |
| E12-REQ-08 | The released app | lipo -archs on its program lists arm64 and x86_64 | Terminal on the Mac |
| E12-REQ-09, E12-REQ-10 | The downloaded DMG and app | Both open on the Apple silicon Mac with no security warning; spctl accepts both | Opening them by hand; spctl in Terminal |
| E12-REQ-10 | A build with the signing secrets removed (test run) | The run fails and attaches nothing | GitHub Actions page |
| E12-REQ-11 | Hand run with no tag | DMG and ZIP appear on the run; no release changes | GitHub Actions and Releases pages |
| E12-REQ-12 | Hand run with the 0.1.0 tag | 0.1.0's DMG and ZIP are replaced | GitHub Releases page, file dates |

Verify: The user merges the first release pull request, downloads 0.1.0's DMG from GitHub Releases, opens the app with no security warning, and the phone shows the extra display, moves the pointer and types over both Wi-Fi and the USB cable.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-releases/epic-releases.md, sections Requirements and Notes
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release-please.yml (its self-merge and second release-please run are left out)
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release.yml (tag checkout, Gatekeeper check, test and repair runs)
- reference — github.com/Sallvainian/Pack-Manager, release-please-config.json and .release-please-manifest.json

## Notes

- Decision (2026-12-05): Risk high: notarization needs the hardened runtime, which can stop Mac features working for every later epic.
- Check beyond the criteria: before the first real release, the user runs the release build by hand with no tag, opens that DMG, and tries the phone over Wi-Fi and USB.
- Person's steps: add MAC_CSC_LINK, MAC_CSC_KEY_PASSWORD, APPLE_API_KEY, APPLE_API_KEY_ID and APPLE_API_ISSUER to the repo's secrets (store any new value in fnox); merge the first release pull request; open the DMG and try the phone.
- Assumption: UNVERIFIED that screen capture, the virtual display, USB and input injection still work with the hardened runtime on (epic Notes).
- Assumption: The first release is forced to 0.1.0 with a Release-As footer, because no commit on main uses feat: or fix: yet.
- Assumption: UNVERIFIED that the Tests workflow runs on a release pull request opened with GitHub's built-in token; Pack-Manager adds a RELEASE_PLEASE_TOKEN secret for that.
