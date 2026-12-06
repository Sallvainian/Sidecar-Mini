# Device checklist: Sidecar Mini on a real Mac and iPhone

This is the hands-on check that no automated test can do: it needs the real Mac, the real iPhone and a person. It is the test plan's row P1-002 (15 scenarios) plus the device scenarios of rows P1-003, P2-004 and P2-007, from `test-design-qa.md`.

**Most of the phone's side runs on GitHub by itself.** The simulator check (`PhoneSimTests/`) runs on every change in the iPhone Duo simulator against a stand-in Mac: the phone's half of steps 2, 5, 6, 7, 8, 10, 11, 13a and 17, the phone's own listener for step 16, the "update this device" message, and the laptop deck (layout A's button row, four-row keyboard, esc, tab, the Keyboard button's big trackpad, the six extra keys and their shortcuts, the Zoom button's pair and what closes it, the buttons not built yet (Apps, Microphone, Displays, zoom out and zoom in), the More panel with its three-finger-swipe switch, and its sizes; layout B's keys beside the trackpad and its sizes, the gaps around a side key that count as that key, the empty desktop space on the trackpad, picking B in the More panel and still having it after a restart, and the extra keys and the Zoom pair on B's trackpad; layout C's icons on the trackpad and its sizes, the rule that a touch presses an icon only if it starts on it (a finger that starts on the trackpad and slides over an icon or the extra keys only moves the pointer), the icons not built yet sending nothing, the empty desktop space and a two-finger tap between the icons, picking C in the More panel and still having it after a restart, and the extra keys and the Zoom pair on C's trackpad; and the desktop strip: the desktops the stand-in Mac reports, in layout A's row and on the trackpad, scrolling, fading and keeping the current one in view, and a tap on a grey tile asking the stand-in Mac for that desktop while a tap on the blue one asks for nothing). It does not perform the three-finger swipe itself: that is built and deliberately untested. It folds the simulator, taps it at exact points with one finger or two, swipes across it from one exact point to another and takes its picture with AXe, a tool that runs on the Mac beside the simulator (`PhoneSimTests/fold-helper.py`). It cannot see the Mac's side (the display, clicks landing, the picture), the USB cable or the real hinge sensor, so the steps below stay.

**Run the automated part first.** Steps 2, 7, 8, 10, 11, 13a, 16 and 17 need no hands, and neither do the laptop deck's steps A1 to A6 (tab with ⌘ and held esc, the Keyboard button's big trackpad and Click, More then "Connection and screen", Emoji, the deck's sizes, and putting Laptop layout back). The local simulator check runs them with no phone: the iPhone Duo simulator on the Mac plays the phone, connected over Wi-Fi to the real Mac app on the same Mac:

```bash
python3 DeviceCheck/run.py
```

Have the Mac app open and AXe installed (`brew install cameroncooke/axe/axe`). It starts the simulator if needed, hands the phone app the Mac app's key, takes about six minutes and prints Pass or Fail for each of those steps. It sets "Laptop layout" to On for the deck's steps and puts the old setting back, and folds the simulator to a laptop angle with AXe to measure the deck. The typing steps need the Accessibility permission for the terminal that runs it; without it they count as failed. The steps it cannot cover are 1, 3, 4, 5, 6, 9, 12, 13b, 14, 15, 18 and 19 to 26: they need a cable plugged or pulled, the real phone turned or folded, two fingers, the Mac's own menu, a permission switched off, or, for 19 to 26, real desktops, which only the real Mac has and which this check never adds, moves or switches. Do step 15 last: resetting the key stops both Wi-Fi and the cable until iCloud delivers the new key to the phone.

**How to use it:** copy this file to `device-checklist-YYYY-MM-DD.md`, write Pass or Fail (and what you saw) in the Result column, and keep the copy. One filled-in copy per release is the evidence the plan asks for.

**Status:** first run on 2026-12-04; see `device-checklist-2026-12-04.md`. Since that run the picture has a round "…" button on its right edge that opens the phone controls, and the controls have a "Hide" button; the three-finger tap still works.

## Before you start

- [ ] The Mac app and the iPhone app are built from the same commit and installed. Commit: ______
- [ ] On the Mac, Screen Recording and Accessibility are allowed for Sidecar Mini (System Settings → Privacy & Security).
- [ ] Both devices use the same Apple Account with iCloud Keychain on, and are on the same Wi-Fi.
- macOS version: ______ iOS version: ______ iPhone model: ______ Date: ______

"Mac menu" below means the Sidecar Mini icon in the Mac's menu bar. "Phone controls" means the panel in the phone app with "Laptop layout" and "Disconnect"; while a picture is showing, a three-finger tap shows or hides it. In the laptop layout the round "…" button on the picture is hidden: tap the deck's own "…" button, then "Connection and screen". In layout A it is at the right end of the row above the keyboard; in layout B it is the bottom key of the column to the right of the trackpad; in layout C it is the bottom icon at the trackpad's right edge.

## Connecting

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 1 | Open Sidecar Mini on the phone, then plug the phone into the Mac with a cable. | The phone shows the Mac's screen. The top line of the Mac menu reads "Streaming to {phone name} over USB". | |
| 2 | Disconnect and unplug. In the phone app, tap your Mac under "Macs on this Wi-Fi". | The phone shows the Mac's screen. The top line of the Mac menu ends "over Wi-Fi". | |
| 3 | Disconnect. With the phone app open, choose "Connect to {phone name}" in the Mac menu. | The phone shows the Mac's screen. | |

## Screen shape

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 4 | During a session, turn the phone sideways and back. | The picture refits to the new shape and the session carries on. (The plan also expects the Mac's log to say "resized in place"; the command to watch for it is below the table.) | |
| 5 | Fold the phone, then unfold it. | The picture refits to the screen now in use. | |
| 6 | Set "Laptop layout" to Auto in the phone controls. Hold the phone upright and bend it to about a right angle, like a small laptop. | The screen splits: the Mac's picture on the upper half; on the lower half a four-row keyboard, a small trackpad and the deck's buttons: in a row above the keyboard in layout A, which a fresh install shows, in a column on each side of the trackpad in layout B, or as icons along the left and right edges of the trackpad itself in layout C. Flattening it brings back the full picture. | |

To watch the Mac's log for step 4, run this in Terminal before turning the phone:

```bash
log stream --predicate 'eventMessage CONTAINS "resized in place"'
```

## Touch, keyboard and trackpad

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 7 | Tap a button or icon in the Mac's picture. | The Mac clicks the thing under your finger. | |
| 8 | Put a finger on a window's title bar and drag. | The window moves with your finger and stops when you lift it. | |
| 9 | Drag with two fingers over a long page, then tap once with two fingers. | The page scrolls. The two-finger tap opens the right-click menu. | |
| 10 | In the laptop layout, type a few words into a text field with the on-screen keyboard. Select them and press ⌘ then C. | The words appear on the Mac. Pasting somewhere else shows they were copied. | |
| 11 | Move a finger on the small trackpad under the keys. Then tap the keyboard button in the row above the keys (third from the left) and move a finger on the big trackpad. | The Mac's own cursor moves, and it can cross from the phone's display onto the Mac's other screen. The keyboard button hides the keys for a big trackpad with "Click" and "Right-click", and turns blue; tapping it again brings the keys back. | |

## Display mode

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 12 | In the Mac menu under "Use As", choose "Mirror of Main Display", then "Extended Display". | Mirror: the phone shows a copy of the Mac's main screen. Extended: the phone is a separate extra screen again. | |

## Ending a session

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 13a | Connected by cable, press "Disconnect" in the phone controls. Leave the cable in for 10 seconds. | The extra display disappears from the Mac and does not come back by itself. "Connect over USB Again" in the phone app reconnects. | |
| 13b | Connected by cable, choose "Disconnect" in the Mac menu. Leave the cable in for 10 seconds. Then unplug and plug in again. | The session ends and does not come back by itself. After plugging in again it reconnects. (New on 2026-12-04, never run.) | |
| 14 | Start dragging a window from the phone and, with your finger still down, pull the cable out. Then move the Mac's own mouse without pressing anything. | The window stays where it was left. The Mac does not act as if a button were held down: nothing drags or gets selected. (New on 2026-12-04, never run.) | |
| 15 | During a Wi-Fi session, choose "Reset Wi-Fi Security Key" in the Mac menu. | The session ends. | |

## Checks for the fixes of 2026-12-04

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 16 | During a Wi-Fi session, run the command below this table in Terminal on the Mac. It knocks on the Mac app's network door without the secret key, the way a stranger's device on the Wi-Fi could. (Row P1-003.) | The picture on the phone keeps running. Before the fix, this ended the session. | |
| 17 | During a session, swipe up to the phone's home screen, wait one minute, and open Sidecar Mini again. (Row P2-004.) | The picture is still live, with no reconnecting. | |
| 18 | During a session, turn off Screen Recording for Sidecar Mini in System Settings → Privacy & Security on the Mac. (Row P2-007.) | The top line of the Mac menu stops saying "Streaming" and says "Screen capture stopped: …". If macOS asks to quit the app instead, write that down. | |

```bash
nc -vz 127.0.0.1 52020
```

## Desktop strip

New on 2026-12-06, never run. The strip is the tray of small tiles in the laptop layout: in layout A between tab and Emoji in the row above the keyboard, in layouts B and C at the top of the trackpad. Use the phone as an extended display unless a step says otherwise.

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 19 | During a session in the laptop layout, open Mission Control on the Mac and count the desktops in the bar at the top of the phone's display. Then look at the strip on the phone. | One tile for each of those desktops, in the same order. The desktop the phone's display shows is a blue tile with "Desktop N" beside it; the others are grey. If the strip's space stays empty, the Mac app could not read the desktops on this macOS: write down the macOS version. If the Mac app quits as the session starts, macOS no longer answers the way the app asks: write down the macOS version too. | |
| 20 | In Mission Control, on the phone's display: add a desktop, drag a desktop to another place in the bar, remove a desktop, then click another desktop to switch to it. Watch the strip after each. | Within about a second of each: one tile more, the tiles in the new order, one tile fewer, the blue tile on the desktop you switched to. | |
| 21 | Three cases, one at a time. (a) In the Mac menu under "Use As", choose "Mirror of Main Display". (b) Back on "Extended Display", make an app on the phone's display full screen. (c) Turn off "Displays have separate Spaces" in System Settings → Desktop & Dock (macOS asks you to log out), then connect again. | (a) The strip shows the main display's desktops, with the main display's current one blue. (b) The full-screen app gets no tile, and while it is in front no tile is blue. (c) The strip shows the one list of desktops that all screens share. | |
| 22 | With the phone as an extended display, switch the Mac's built-in screen to another desktop and leave the phone's display on the one it shows. | The strip does not change: it still shows the phone display's desktops with the same one blue, not the built-in screen's. | |
| 23 | Three cases, one at a time, without adding, moving or switching a desktop on the Mac. (a) Disconnect, then connect again over Wi-Fi. (b) Disconnect, then connect with the cable. (c) During a session in the laptop layout, turn the phone sideways and back, as in step 4. | After each, the strip shows the same tiles as before, with the same one blue. An empty strip after (a) or (b) means the Mac app did not send its list to the new session. | |

### Tapping a tile

New on 2026-12-06, never run. A tap on a grey tile makes the Mac press its own shortcut for "one desktop to the left or right" (Control with the left or right arrow key) as often as that desktop is places away, after moving the Mac's pointer onto the phone's display if it is elsewhere. Before step 24, check in System Settings → Keyboard → Keyboard Shortcuts → Mission Control that the two shortcuts for moving one desktop to the left and to the right are ticked and set to Control with the left and right arrow keys (macOS has called them "Move left a space" and "Move right a space"; not checked on this macOS), and have at least four desktops on the phone's display.

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 24 | During a session in the laptop layout, tap a grey tile next to the blue one. Then tap a grey tile three or more places away. Then make an app on the phone's display full screen and, while it is in front, tap a grey tile. Last, tap the blue tile. | After each of the first three taps, within about a second: the phone's picture shows that desktop and the blue tile with "Desktop N" is on the tile you tapped. The Mac's other screen stays on its own desktop. The tap on the blue tile does nothing. If the Mac ends up one or more desktops short of or past the tile, write down which tiles and whether a full-screen app lay between them. | |
| 25 | In System Settings → Keyboard → Keyboard Shortcuts → Mission Control, untick those two shortcuts. Then tap a grey tile. Tick both again afterwards. | The Mac stays on its desktop, and the strip keeps the blue tile on the desktop the Mac is really on: it does not jump to the tile you tapped. Nothing else happens on the phone, and nothing happens on the Mac: the Mac app reads from macOS's settings that the shortcut is off and sends no key, so the pointer does not jump and a text cursor in the app in front does not move. If either does happen, the Mac app did not see that the shortcuts are off: note it. | |
| 26 | With the two shortcuts ticked again, during a session, press Control with the right arrow key, then Control with the left arrow key, on the Mac's own keyboard: once with the pointer on the Mac's built-in screen and once with it on the phone's display. | Each press switches the desktop of the screen the pointer is on, one to the right and back, exactly as with Sidecar Mini closed. On the phone's display the blue tile follows. | |

## Not on this page

- **Delay between Mac and phone** (row P2-005): a separate measurement with a millisecond clock and a camera, described in `test-design-qa.md`.
- **The "update this device" message** for mismatched versions: it cannot appear while both apps come from the same commit, because both carry the same format number. Checking it needs one app built specially with a different number.
- **A stranger's connection to the phone's own listener** (row P1-003, scenario 3): needs the phone's network address and port, which change per session.
