# Device checklist: Sidecar Mini on a real Mac and iPhone

This is the hands-on check that no automated test can do: it needs the real Mac, the real iPhone and a person. It is the test plan's row P1-002 (15 scenarios) plus the device scenarios of rows P1-003, P2-004 and P2-007, from `test-design-qa.md`.

**How to use it:** copy this file to `device-checklist-YYYY-MM-DD.md`, write Pass or Fail (and what you saw) in the Result column, and keep the copy. One filled-in copy per release is the evidence the plan asks for.

**Status:** no step here has been run yet. Button and menu names are copied from the source code and have not been compared with the real screens. If a name differs, write what the screen says in the Result column.

## Before you start

- [x] The Mac app and the iPhone app are built from the same commit and installed. Commit: `0140b9a` (app code last changed in `7d48e68`); both built and the phone app installed on 2026-12-04 at 02:08.
- [ ] On the Mac, Screen Recording and Accessibility are allowed for Sidecar Mini (System Settings → Privacy & Security).
- [ ] Both devices use the same Apple Account with iCloud Keychain on, and are on the same Wi-Fi.
- macOS version: 27.3 (26C5056a) iOS version: 27.3 (24C5058a) iPhone model: iPhone Duo (iPhone19,4) Date: 2026-12-04

"Mac menu" below means the Sidecar Mini icon in the Mac's menu bar. "Phone controls" means the panel in the phone app with "Laptop layout" and "Disconnect"; while a picture is showing, a three-finger tap shows or hides it.

## Connecting

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 1 | Open Sidecar Mini on the phone, then plug the phone into the Mac with a cable. | The phone shows the Mac's screen. The top line of the Mac menu reads "Streaming to {phone name} over USB". | Pass. Owner confirmed both. Mac log: USB connection 02:08:25, virtual display created, streaming over USB. |
| 2 | Disconnect and unplug. In the phone app, tap your Mac under "Macs on this Wi-Fi". | The phone shows the Mac's screen. The top line of the Mac menu ends "over Wi-Fi". | Pass after a fix made during the run (see notes). Failed on the first and third tries with "Can't connect yet". |
| 3 | Disconnect. With the phone app open, choose "Connect to {phone name}" in the Mac menu. | The phone shows the Mac's screen. | Pass. Mac log 14:56:29: connection made from the Mac to "iPhone", display created. |

## Screen shape

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 4 | During a session, turn the phone sideways and back. | The picture refits to the new shape and the session carries on. (The plan also expects the Mac's log to say "resized in place"; the command to watch for it is below the table.) | Pass. Mac log 14:56:39: "resized in place to 2780x1934" in 212 ms. |
| 5 | Fold the phone, then unfold it. | The picture refits to the screen now in use. | Pass. Mac log 14:56:45: resized to 1326x1962 (outer screen), then back to 2780x1934 at 14:56:50. |
| 6 | Set "Laptop layout" to Auto in the phone controls. Hold the phone upright and bend it to about a right angle, like a small laptop. | The screen splits: the Mac's picture on the upper half, a keyboard on the lower half. Flattening it brings back the full picture. | Pass. Mac log 14:57:19: resized to 1934x1390, half the screen's height. |

To watch the Mac's log for step 4, run this in Terminal before turning the phone:

```bash
log stream --predicate 'eventMessage CONTAINS "resized in place"'
```

## Touch, keyboard and trackpad

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 7 | Tap a button or icon in the Mac's picture. | The Mac clicks the thing under your finger. | Pass (automated, 15:39). Touched (0.25, 0.30) of the picture; the Mac clicked at (0.250, 0.300). |
| 8 | Put a finger on a window's title bar and drag. | The window moves with your finger and stops when you lift it. | Pass (automated). Pressed at (0.316, 0.460), 40 drag moves, released at (0.600, 0.600); the finger went from (0.30, 0.45) to (0.60, 0.60). Checked against a recording window, not a real app window. |
| 9 | Drag with two fingers over a long page, then tap once with two fingers. | The page scrolls. The two-finger tap opens the right-click menu. | |
| 10 | In the laptop layout, type a few words into a text field with the on-screen keyboard. Select them and press ⌘ then C. | The words appear on the Mac. Pasting somewhere else shows they were copied. | Pass (automated). The Mac received the letters "hi" and command-C. Whether an app then copies was not checked. |
| 11 | Press the "Trackpad" key on the on-screen keyboard and move a finger on the trackpad. | The Mac's own cursor moves, and it can cross from the phone's display onto the Mac's other screen. The "Keyboard" button brings the keyboard back. | Pass (automated). A swipe to the right moved the Mac's cursor 562 points right; the Keyboard button brought the keys back. Crossing onto the Mac's other screen was not checked. |

## Display mode

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 12 | In the Mac menu under "Use As", choose "Mirror of Main Display", then "Extended Display". | Mirror: the phone shows a copy of the Mac's main screen. Extended: the phone is a separate extra screen again. | |

## Ending a session

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 13a | Connected by cable, press "Disconnect" in the phone controls. Leave the cable in for 10 seconds. | The extra display disappears from the Mac and does not come back by itself. "Connect over USB Again" in the phone app reconnects. | Pass. Stayed disconnected with the cable in; the button reconnected earlier in the run (Mac log 02:13). After unplugging, the button now goes back to the "Plug into your Mac…" text by itself. |
| 13b | Connected by cable, choose "Disconnect" in the Mac menu. Leave the cable in for 10 seconds. Then unplug and plug in again. | The session ends and does not come back by itself. After plugging in again it reconnects. (New on 2026-12-04, never run.) | |
| 14 | Start dragging a window from the phone and, with your finger still down, pull the cable out. Then move the Mac's own mouse without pressing anything. | The window stays where it was left. The Mac does not act as if a button were held down: nothing drags or gets selected. (New on 2026-12-04, never run.) | |
| 15 | During a Wi-Fi session, choose "Reset Wi-Fi Security Key" in the Mac menu. | The session ends. | |

## Checks for the fixes of 2026-12-04

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 16 | During a Wi-Fi session, run the command below this table in Terminal on the Mac. It knocks on the Mac app's network door without the secret key, the way a stranger's device on the Wi-Fi could. (Row P1-003.) | The picture on the phone keeps running. Before the fix, this ended the session. | Pass (automated). The connection arrived, the session did not end, the phone still showed the picture. |
| 17 | During a session, swipe up to the phone's home screen, wait one minute, and open Sidecar Mini again. (Row P2-004.) | The picture is still live, with no reconnecting. | Pass (automated). One minute off screen; the Mac's log shows no session end. |
| 18 | During a session, turn off Screen Recording for Sidecar Mini in System Settings → Privacy & Security on the Mac. (Row P2-007.) | The top line of the Mac menu stops saying "Streaming" and says "Screen capture stopped: …". If macOS asks to quit the app instead, write that down. | |

```bash
nc -vz 127.0.0.1 52020
```

## Not on this page

- **Delay between Mac and phone** (row P2-005): a separate measurement with a millisecond clock and a camera, described in `test-design-qa.md`.
- **The "update this device" message** for mismatched versions: it cannot appear while both apps come from the same commit, because both carry the same format number. Checking it needs one app built specially with a different number.
- **A stranger's connection to the phone's own listener** (row P1-003, scenario 3): needs the phone's network address and port, which change per session.

## Notes from this run

- Step 2: the three-finger tap did open the phone controls. The owner finds the gesture a poor way to reach them and wants a visible button instead. Not a failure of the step; recorded as a change to make after this run.
- Step 2, first try: **Fail.** Phone-side Disconnect ended the session (Mac log 02:12:11). Tapping the Mac under "Macs on this Wi-Fi" gave the alert "Can't connect yet" about not having the Mac's key. The Mac's log shows no Wi-Fi connection arriving, so the phone gave up before dialling. The cable connection uses the same key and works, so the key is on the phone; the phone failed to match it to the Mac it found. Cause under investigation.
- Step 13a, partly seen early: after Disconnect on the phone with the cable in, "Connect over USB Again" appears and works (Mac log: USB sessions at 02:13:04 and 02:13:23). Owner's finding: after the cable is unplugged the button stays; it should go back to the "Plug into your Mac…" text by itself when the cable is removed. Recorded as a change to make.
- Step 2, second try (app freshly opened, cable out): **Pass.** Owner confirmed the phone shows the Mac's screen and the Mac menu's top line ends "over Wi-Fi". Mac log: Wi-Fi connection 02:22:01, virtual display created. So the Wi-Fi failure of the first try is intermittent. This try ran on a build with one extra diagnostic line in the "Can't connect yet" message; no other difference.
- Step 2, third try (cable in, Disconnect, cable out, tap the Mac): **Fail, cause found.** Photo from the owner at 02:40 shows the alert with the diagnostic line "check A: Mac ID missing, keys on this iPhone: 1". The Mac's entry in the phone's list had arrived without the Mac's ID, and the phone used that ID as the only way to choose a key, so it refused before dialling. Also seen on the way: plugging the cable in during the Wi-Fi session moved the session to USB in about half a second with no visible break (Mac log 02:37:07).
- Changes made during the run (phone app, 02:43): when the list entry has no ID the phone now tries each key it holds, and the handshake decides (`Trust.candidateKeys`, 5 new tests); a round "…" button on the picture's right edge opens the controls, and the panel has a "Hide" button; "Connect over USB Again" goes back to "Plug into your Mac…" by itself when the cable is unplugged. The Mac app was not rebuilt or restarted. Steps run before 02:43 used the earlier phone build.
- Re-check on the changed phone build: the owner ran cable in, "…" button, Disconnect, 10 seconds with the cable in, cable out, tap the Mac. All five did what they should: the button opened the controls, the session stayed disconnected with the cable in, the USB button reset itself on unplugging, and Wi-Fi connected.
- Steps 3 to 6 were run at about 14:56 on the same day, on the changed phone build. The Mac app had been running since 02:08.
- From 15:00 the steps that need no hands were run by `DeviceCheck/run.py`, which drives the phone app and checks what the Mac received. Final run at 15:39: 8 of 8 passed (steps 2, 7, 8, 10, 11, 13a without the cable, 16, 17). For this the phone app gained names the test can find things by (no visible change) and the Mac app was restarted at 15:39.
- Still to do by hand: 9, 12, 13b, 14, 18, and 15 last.
