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

release-please gathers feat: and fix: commits on main into one release pull request; when it is merged, a release build attaches a signed, notarized universal DMG and ZIP to the new GitHub Release, starting at 0.1.0, and story 2 later adds the update feed to this build. The build agent adds the signing secrets with gh and fnox, merges the first release pull request with gh, publishing the real 0.1.0, and proves the released app with scripted checks and the device check.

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
- Also changes: if no earlier story has added it, this story adds the Mac app's test-only "ignore the cable" setting, off in normal use (initiative Notes). UNVERIFIED that ignoring the cable on the Mac side alone is enough; the builder checks.
- Also changes: AGENTS.md tells agents to start each commit message with feat:, fix:, chore:, docs:, ci:, refactor: or test:, and says which ones make a release (epic Boundaries touch point).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E12-REQ-01, E12-REQ-21 | The build agent pushes two fix: commits to main, a minute apart | One open release pull request lists both; it is still open and unmerged an hour later | Scripted check with gh: gh pr list and gh pr view --json state,commits once the release workflow run ends, and again an hour later |
| E12-REQ-02 | The release pull request | Its diff changes the displayed version and adds both commit subjects to CHANGELOG.md | Scripted check: gh pr diff searched for the new version and both subjects |
| E12-REQ-03 | Only a docs: commit since the last release | No release pull request is opened | Scripted check: gh pr list once the release workflow run for that commit ends |
| E12-REQ-04, E12-REQ-07 | The build agent merges the release pull request with gh pr merge | Tag v plus the version and its GitHub Release exist, with a DMG and a ZIP named with the version | Scripted check: gh release view --json tagName,assets |
| E12-REQ-05 | The release workflow's stall check, run on the Mac with release-please's results set to "pull request merged, no tag, no Release" | It exits failed | Scripted check on the Mac. Stand-in: it runs the check's own logic; no real GitHub release is made to stall |
| E12-REQ-06 | Two releases in a row | The second app's build number (CFBundleVersion) is higher than the first's | Scripted check: gh release download both ZIPs; PlistBuddy reads each app's Info.plist |
| E12-REQ-08 | The released app | lipo -archs on its program lists arm64 and x86_64 | Scripted check on the Mac |
| E12-REQ-09, E12-REQ-10 | The DMG and the app inside it, downloaded with gh and given the quarantine flag a browser download adds | spctl accepts both with source "Notarized Developer ID"; xcrun stapler validate passes on each; codesign --verify --deep --strict passes on the app | Scripted check on the Mac. Stand-in for "opens with no security warning": these are the checks Gatekeeper runs before it decides to warn; the warning window itself is not watched |
| E12-REQ-10 | The release build's Gatekeeper step, run on the Mac against a copy of the released app with its signature removed (codesign --remove-signature) | The step exits failed; in the release workflow file the upload step comes after it, so a failure attaches nothing | Scripted check on the Mac. Stand-in: a known-bad copy instead of a real failed release |
| E12-REQ-11 | gh workflow run on the release build with no tag | The run's artifacts hold a DMG and a ZIP; gh release list is the same before and after | Scripted check with gh |
| E12-REQ-12 | gh workflow run on the release build with tag v0.1.0 | 0.1.0's DMG and ZIP carry newer upload times than before the run | Scripted check: gh release view --json assets, before and after |
| Released app still works over Wi-Fi (epic Notes: hardened runtime) | The 0.1.0 app copied from its DMG into Applications and opened; phone unlocked on the same Wi-Fi, cable plugged in; the script turns on the Mac app's test-only "ignore the cable" setting, runs the check, then turns it off | python3 DeviceCheck/run.py passes steps 2, 7, 8, 10, 11, 13a, 16 and 17; a skipped step counts as a failure | Device check on the real Mac and iPhone over Wi-Fi (Mac log, recording window on the phone's display, PhoneUITests) |
| Released app still works over USB (epic Notes: hardened runtime) | Same app, cable plugged in, the "ignore the cable" setting off; the script opens the phone app with devicectl | Within 30 s the Mac log names a USB connection and a virtual display, and the PhoneUITests still-streaming phase passes | Device check on the real Mac and iPhone over the cable |

Verify: After the build agent merges the first release pull request with gh, a script downloads 0.1.0's DMG from GitHub Releases, spctl accepts the DMG and the app as notarized Developer ID, lipo -archs lists arm64 and x86_64, and with that app installed and open, python3 DeviceCheck/run.py passes every step it runs over Wi-Fi (connect, tap, drag, typing, trackpad, disconnect, a stranger's connection, a minute in the background) with none skipped while the Mac app ignores the cable; then, with the setting off, the phone shows the picture over the cable.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-releases/epic-releases.md, sections Requirements and Notes
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release-please.yml (its self-merge and second release-please run are left out)
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release.yml (tag checkout, Gatekeeper check, test and repair runs)
- reference — github.com/Sallvainian/Pack-Manager, release-please-config.json and .release-please-manifest.json

## Notes

- Decision (2026-12-05): No step needs a person; hitl false, checks automated as above (initiative Notes, Decision "No story needs a person").
- Decision (2026-12-05): Risk high: notarization needs the hardened runtime, which can stop Mac features working for every later epic.
- Check beyond the criteria: before the first real release, the build agent starts the release build with gh workflow run and no tag, downloads that run's DMG and runs the same spctl, lipo and device checks on it.
- Build agent's one-time setup: export the Developer ID Application certificate, store it, its password and the App Store Connect API key, key ID and issuer in fnox, and set MAC_CSC_LINK, MAC_CSC_KEY_PASSWORD, APPLE_API_KEY, APPLE_API_KEY_ID and APPLE_API_ISSUER with gh secret set. The agent merges the release pull requests with gh.
- Decision (2026-12-05): The build merges release pull requests and publishes real public releases (0.1.0 and the next) itself; nothing waits on the user to merge (initiative Notes, user).
- Decision (2026-12-05): The cable stays plugged in for every device check; the Wi-Fi check turns on the Mac app's test-only "ignore the cable" setting and turns it off afterwards; the USB check uses the cable (initiative Notes).
- Device check preconditions: the phone is unlocked, on the Mac's Wi-Fi, with the cable plugged in; the terminal that runs the check has the Accessibility permission, or the typing and trackpad steps are skipped, which this story counts as a failure.
- Assumption: UNVERIFIED that the first Developer ID copy keeps the Screen Recording and Accessibility permissions given to the Xcode-built copy. macOS lets only a person grant them, so if it asks, the device check fails and the run reports it instead of passing.
- Assumption: UNVERIFIED that screen capture, the virtual display, USB and input injection still work with the hardened runtime on (epic Notes).
- Assumption: The first release is forced to 0.1.0 with a Release-As footer, because no commit on main uses feat: or fix: yet.
- Assumption: UNVERIFIED that the Tests workflow runs on a release pull request opened with GitHub's built-in token; Pack-Manager adds a RELEASE_PLEASE_TOKEN secret for that.
