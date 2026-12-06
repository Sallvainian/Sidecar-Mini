<!-- bmad:context -->
<!-- Verified 2026-12-03 against 07a4f83. Managed by bmad-project-context; edits inside this block are replaced on refresh. Keep anything you want preserved outside the markers. -->

## Sidecar Mini

Turns an iPhone into an extra Mac display over USB or encrypted Wi-Fi. Swift: a Mac menu-bar app (`Host/`), an iPhone app (`Phone/`), a Mac test viewer (`Viewer/`) and a shared package (`SidecarKit/`). The Xcode project is generated from `project.yml` by XcodeGen. Planning documents live in `_bmad-output/`.

## Policy

- Never hand-edit `SidecarMini.xcodeproj`, `*/Info.plist` or `*/*.entitlements` — change `project.yml` and run `xcodegen generate`, which rewrites all of them.
- The Mac host uses private Apple API (`Host/CGVirtualDisplay.h`), which rules out the Mac App Store. Declare only selectors confirmed present at runtime, as that header describes.

## Where things are

- Message format shared by all three apps: `SidecarKit/Sources/SidecarKit/Wire.swift`
- Trust between devices (shared Keychain key, TLS): `SidecarKit/Sources/SidecarKit/Pairing.swift`
- Mac side: `Host/HostController.swift`. Phone side: `Phone/PhoneApp.swift`.

## Running and verifying

- Run tests with `cd SidecarKit && swift test`. These run without a simulator or devices; the repo root has no `Package.swift`. The Xcode project has two test targets, both described below: `SidecarPhoneSimTests` (the simulator check) and `SidecarPhoneUITests` (the local simulator check).
- Simulator check, no devices needed: the `SimulatorCheck` scheme runs `PhoneSimTests/` in the iPhone Duo simulator against a stand-in Mac. It covers the phone app's side of the checklist, including folding, the laptop deck (layouts A, B and C) and its desktop strip, including that a tap on a tile asks the stand-in Mac for that desktop, and GitHub runs it on every change. Command: `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.2' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= test`. Prefer letting GitHub run it: it keeps the simulator busy on this Mac for several minutes. It folds and turns the simulator, taps it at exact points with one finger or two, swipes across it from one exact point to another and takes its picture with AXe (`brew install cameroncooke/axe/axe`), which runs on the Mac: start `python3 PhoneSimTests/fold-helper.py --udid <simulator UDID>` before the check, or the tests that fold or touch exact points fail. The tests ask that helper for each fold, tap, swipe and picture (`PhoneSimTests/FoldHelper.swift`). To run only some tests, add `-only-testing:SidecarPhoneSimTests/SimulatorCheckUITests/<test name>`.
- Local simulator check, needs this Mac with the Mac app open, no phone: `python3 DeviceCheck/run.py`. It runs the phone app in the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app, drives it (`PhoneUITests/`) and checks what the Mac received. The simulator has no iCloud Keychain, so it builds the Viewer and has it print the Mac app's key (`-exportKey`, debug builds only), then launches the phone app with that key in `SIDECAR_TEST_MAC_KEY`; the key stays in the simulator's Keychain. It starts `PhoneSimTests/fold-helper.py` itself (needs AXe). It covers 8 steps of `_bmad-output/test-artifacts/test-design/device-checklist.md` and the laptop deck's steps A1 to A6 (Laptop layout "On"; the size step folds the simulator to a laptop angle with AXe); that file says which steps it cannot cover. Its typing steps need the Accessibility permission for the terminal that runs it and count as failed without it.
- Run `xcodegen generate` after adding, removing or renaming a source file; the gitignored `.xcodeproj` lists files one by one.
- Compile check, Mac: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build`. Never add `CODE_SIGNING_ALLOWED=NO` to this one on a Mac where the app is in use: it replaces the signed app with an unsigned one, and macOS then refuses it Screen Recording until it is rebuilt signed and restarted.
- Compile check, phone, no device needed: `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build`
- Tests cover the message format, key codes and keyboard layout, the key check in the encrypted handshake (over localhost), and the calculation and decision logic in `SidecarKit`: display sizing, frame dropping, pointer and click maths, display snapping, USB packet format, session rules, trackpad acceleration, the fold-angle rule, modifier keys, the laptop deck's sizes, buttons and extra keys (`DeckLayout.swift`), the numbers the Mac app posts for a volume key (`VolumeKey.swift`), which desktops belong to the phone's screen and when the Mac sends them (`DesktopRules.swift`, on hand-written copies of macOS's answer), how the Mac plans going to a desktop the phone asked for (`DesktopSwitch.swift`: which way, how many Control-arrow presses and when) and the desktop strip's sizes, scrolling and which tile a tap means (`DesktopStripLayout.swift`). Screen capture, the virtual display, USB, input, reading the desktops from macOS (`Host/DesktopReader.swift`) and switching desktops with the planned presses need the real Mac and phone, and so does the code in `Host/` that calls that logic: say they are untested instead of claiming they work. The phone app's side, including the hinge layout, is covered by the simulator check above; the real hinge sensor and how the split looks with a live picture still need the iPhone Duo.
- The Viewer connects on launch when started with `--args -connect <address>`, for trying the Mac side without a phone.
- Minimum OS is macOS 14 / iOS 17, declared in both `project.yml` and `SidecarKit/Package.swift`. Change both together and guard newer API with `#available`.

## Conventions that differ from defaults

- Never renumber or reuse a `MessageType` code or change an existing message's layout in `Wire.swift` — add a new code. The Mac refuses a phone whose `protocolVersion` differs: it names the device to update on its status line (`SessionRules.versionRefusal`) and sends the phone a `refused` message (code 10) so the phone can say why. That is the one message two mismatched builds exchange, so every version must keep decoding it: only add optional fields to `Refusal`. `Wire.protocolVersion` is a number set by hand (1 today), not the app's version, so the check does nothing until someone raises it: raise it in the same change as anything that stops an older build working with a newer one.
- Bonjour service names are in `Wire.swift` and under `NSBonjourServices` in `project.yml`. Change both, or discovery finds nothing.
- `Pairing.swift` hard-codes team ID `W778837A9L` in the Keychain group. Keep it equal to `DEVELOPMENT_TEAM` and `keychain-access-groups` in `project.yml`, or every connection is refused.
- Pass `.main` as the queue for every connection, listener and timer in `Host/` and `Phone/`. Callbacks use `MainActor.assumeIsolated`, which crashes on any other queue.
- The phone stays connected in the background only with all three: `UIBackgroundModes: [audio]` in `project.yml`, `Phone/BackgroundAudio.swift`, and its start/stop calls in `Phone/PhoneApp.swift`. Remove none of them.

<!-- /bmad:context -->
