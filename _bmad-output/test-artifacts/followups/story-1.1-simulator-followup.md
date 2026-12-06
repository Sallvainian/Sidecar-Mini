---
title: 'Type and point on layout A: follow-up pass (local simulator check)'
ticket: '1'
created: '2026-12-05'
base_revision: 'f1ee50d'
---

# Follow-up pass: the local check runs in the iPhone Duo simulator

The plan beside this file stays as the loop left it; this file records the follow-up pass the story's Notes ask for.

## What changed

- `DeviceCheck/run.py` targets the iPhone Duo simulator (`--simulator`, default "iPhone Duo", started if not running) instead of a phone found with devicectl: it builds, installs and launches the phone app there with `simctl`, starts `PhoneSimTests/fold-helper.py` for it, and launches the app with the real Mac app's key in `SIDECAR_TEST_MAC_KEY`. Cable and "unlock the phone" wording is gone; step 13a has no cable half. Step A6 now prints PASS as well as FAIL.
- Key hand-over: `Viewer/ViewerApp.swift` gained `-exportKey <hostID>` (debug builds only), which prints that Mac's key as JSON and quits. The Viewer already holds the shared Keychain group; `run.py` reads the Mac app's ID with `defaults read com.frankcottone.sidecarmini.host hostID`. `Host/` is unchanged, so the Mac app in use did not need a rebuild or restart.
- `PhoneUITests/DeviceCheckUITests.swift`: AXe takes every screenshot through the fold helper (a picture taken inside the simulator is black); the size phase (A5) folds the simulator to 90 degrees with AXe before measuring. `project.yml` adds `PhoneSimTests/FoldHelper.swift` to `SidecarPhoneUITests`.
- `AGENTS.md`, `_bmad-output/test-artifacts/test-design/device-checklist.md`, the comment in `Phone/PhoneApp.swift`: describe the local simulator check instead of the real-phone check.

## Decisions

- Emoji ships on (`DeckButton.emojiIsWired` stays `true`): control-command-space sent from the phone app opened the Mac's emoji picker ("Emoji & Symbols") in 7 of 8 tries (3 full runs plus 6 repeated Emoji phases, one of them the miss in run 2). The fallback is not triggered.
- The key the check hands over stays in the simulator's Keychain afterwards.

## Verification (2026-12-05, this Mac, macOS 27.3, simulator iOS 27.2, AXe 2.2.0)

- Connection proven first: the simulator's phone app listed "Sallvain's MacBook Pro"; a tap gave, in the Mac app's log, "Wi-Fi connection from 169.254.61.6" and "virtual display 27 1910x2756 px" within 1.3 s, and the phone showed the Mac's picture.
- `python3 DeviceCheck/run.py`: run 1 13 of 13 PASS (A6 did not print on pass then); run 2 12 PASS, 2 FAIL (A1: second esc 0.53 s after the first, limit 0.40 to 0.50; A4: no picker window within 2 s); run 3 14 of 14 PASS.
- Repeated phases after run 2: esc gap 0.491 to 0.493 s in 5 of 5; Emoji picker opened 5 of 5.
- `swift test` 176 tests, 0 failures. Compile: phone (generic iOS), `SimulatorCheck` build-for-testing, Viewer Debug and Release: all succeeded.

## Open

- A1's esc timing is measured on the Mac, after the network: it lands at about 0.49 s, so a 40 ms delay fails the 0.40 to 0.50 s window (run 2). The phone's own 0.45 s is checked exactly by the GitHub simulator check.
- Why the picker did not open once (run 2) is not known.
- The GitHub job "Phone app in the iPhone Duo simulator" has not run this change (nothing pushed); folding fully shut there is still the step to watch.
