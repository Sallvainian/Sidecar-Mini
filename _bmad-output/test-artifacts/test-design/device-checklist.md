# Device checklist: Sidecar Mini on a real Mac and iPhone

This is the hands-on check that no automated test can do: it needs the real Mac, the real iPhone and a person. It is the test plan's row P1-002 (15 scenarios) plus the device scenarios of rows P1-003, P2-004 and P2-007, from `test-design-qa.md`.

**Most of the phone's side runs on GitHub by itself.** The simulator check (`PhoneSimTests/`) runs on every change in the iPhone Duo simulator against a stand-in Mac: the phone's half of steps 2, 5, 6, 7, 8, 10, 11, 13a and 17, the phone's own listener for step 16, the "update this device" message, and the laptop deck (layout A's button row, four-row keyboard, esc, tab, the Keyboard button's big trackpad, the six extra keys and their shortcuts, the Zoom button's pair and what closes it, the buttons not built yet (Apps, Microphone, zoom out and zoom in), the More panel with its three-finger-swipe switch, and its sizes; layout B's keys beside the trackpad and its sizes, the gaps around a side key that count as that key, the empty desktop space on the trackpad, picking B in the More panel and still having it after a restart, and the extra keys and the Zoom pair on B's trackpad; layout C's icons on the trackpad and its sizes, the rule that a touch presses an icon only if it starts on it (a finger that starts on the trackpad and slides over an icon or the extra keys only moves the pointer), the icons not built yet sending nothing, the empty desktop space and a two-finger tap between the icons, picking C in the More panel and still having it after a restart, and the extra keys and the Zoom pair on C's trackpad; and the desktop strip: the desktops the stand-in Mac reports, in layout A's row and on the trackpad, scrolling, fading and keeping the current one in view, and a tap on a grey tile asking the stand-in Mac for that desktop while a tap on the blue one asks for nothing; and the Displays sheet: the Displays button opening it in all three layouts, its three choices, none drawn off, the three pictures the stand-in Mac sends, a tap on any of the three asking the stand-in Mac for that choice once, the blue outline following only the choice the stand-in Mac reports, All Displays included, and Done, a swipe down and the deck going away closing it; and, with the stand-in Mac reporting All Displays, a tap on the picture arriving as a touch at the same point of the picture, a swipe on the trackpad arriving as pointer moves, and the session going on when the stand-in Mac sends where each screen is in the picture; and the Mac's sound: the stand-in Mac sends a tone the way the Mac app sends sound, and the phone app measures what its own player hands to the output: the tone second by second, each beep within 90 ms before to 185 ms after the picture frame sent with it, the tone stopping within a second when the stand-in stops sending and returning within a second when it sends again, and the tone going on through a minute in the background, in the sound category the silent switch leaves alone and mixed with other apps). It does not perform the three-finger swipe itself: that is built and deliberately untested. It folds the simulator, taps it at exact points with one finger or two, swipes across it from one exact point to another and takes its picture with AXe, a tool that runs on the Mac beside the simulator (`PhoneSimTests/fold-helper.py`). It cannot see the Mac's side (the display, clicks landing, the picture, the Mac capturing its real sound, the Mac switching the phone's screen between a copy and an extra screen, the Mac drawing every one of its screens into the phone's picture and sending each tap to the screen under the finger, the Mac taking the Displays sheet's pictures), the USB cable or the real hinge sensor, and it hears nothing: no speaker is listened to, no silent switch is moved and no other app plays. So the steps below stay.

**Run the automated part first.** Steps 2, 7, 8, 10, 11, 13a, 16 and 17 need no hands, and neither do the laptop deck's steps A1 to A6 (tab with ⌘ and held esc, the Keyboard button's big trackpad and Click, More then "Connection and screen", Emoji, the deck's sizes, and putting Laptop layout back). The local simulator check runs them with no phone: the iPhone Duo simulator on the Mac plays the phone, connected over Wi-Fi to the real Mac app on the same Mac:

```bash
python3 DeviceCheck/run.py
```

Have the Mac app open and AXe installed (`brew install cameroncooke/axe/axe`). It starts the simulator if needed, hands the phone app the Mac app's key, takes about six minutes and prints Pass or Fail for each of those steps. It sets "Laptop layout" to On for the deck's steps and puts the old setting back, and folds the simulator to a laptop angle with AXe to measure the deck. The typing steps need the Accessibility permission for the terminal that runs it; without it they count as failed. The steps it cannot cover are 1, 3, 4, 5, 6, 9, 12, 13b, 14, 15, 18 and 19 to 51: they need a cable plugged or pulled, the real phone turned or folded, two fingers, the Mac's own menu, a permission switched off, for 19 to 26 real desktops, which only the real Mac has and which this check never adds, moves or switches, for 27 to 38 a person listening to the real Mac and the real phone, or, for 39 to 51, a person watching what the Mac does with the phone's screen, which this check never changes. Do step 15 last: resetting the key stops both Wi-Fi and the cable until iCloud delivers the new key to the phone.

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

## The Mac's sound

New on 2026-12-06, never run. With "Share sound" ticked in the Mac menu, the phone plays what the Mac is playing, and the Mac's own speakers go on playing it. No automated test has heard any of this: the tests that run on GitHub use a stand-in for the Mac and measure the sound inside the phone app, never at a speaker. For these steps have something with sound playing on the Mac, such as a song or a video, and the phone's volume turned up.

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 27 | Start a Wi-Fi session, then play something with sound on the Mac. | The phone plays the same sound, and the Mac's own speakers keep playing it as before: nothing on the Mac gets quieter or moves to another output. If macOS asks for a permission other than Screen Recording when the session starts, write down what it asks. If the phone stays silent, read the top line of the Mac menu (step 34) and write down the macOS version. | |
| 28 | While it plays, turn the Mac's volume down with its own keys, then mute the Mac, then turn it back up. | The Mac's own speakers follow its keys as always, and Sidecar Mini never changes the Mac's volume by itself. Write down what the phone does: gets quieter and goes silent with the Mac, or keeps playing at its own volume. Nobody has checked which of the two macOS does. | |
| 29 | Disconnect, connect with the cable (step 1), and play the sound again. | The phone plays the Mac's sound over the cable exactly as over Wi-Fi. | |
| 30 | Drag a video of someone speaking, or of something that makes a sharp sound you can see (a clap, a bouncing ball), onto the phone's display, and watch and listen on the phone. Then plug wired headphones into the phone, if you have any, and then connect Bluetooth headphones. | On the phone's speaker and on wired headphones the sound matches the picture: lips and voice together, no clap heard clearly before or after it is seen. On Bluetooth headphones write down what happens: headphones that take longer than about 0.15 s to play a sound stay silent on purpose, because their sound could only match if the picture waited for it. | |
| 31 | On a Mac where "Share sound" has never been clicked, open the Mac menu. (To get back to that state: quit Sidecar Mini, run the command below this table, and open it again.) | "Share sound" is in the menu and it is ticked. It is there with and without a session. | |
| 32 | During a session with sound playing, click "Share sound" in the Mac menu to untick it. Wait a few seconds and click it again. | Within about a second of the first click the phone goes silent; the picture and the Mac's own speakers go on. Within about a second of the second click the phone plays the sound again. | |
| 33 | Untick "Share sound", quit Sidecar Mini on the Mac, open it again, and connect. Tick it again afterwards. | "Share sound" is still unticked after the restart, and the phone stays silent until you tick it. | |
| 34 | Whenever the phone stays silent with "Share sound" ticked and sound playing on the Mac, read the top line of the Mac menu. | If the Mac could not capture its sound, the line reads "Streaming to {phone name} over … — this Mac can't capture its sound", and the picture keeps running. No way to cause this on purpose is known: write down when you see it, the macOS version and what was playing. | |
| 35 | Needs two builds, so skip it when both apps come from the same commit. (a) Put a phone app built before 2026-12-06 on the phone and connect it to this Mac app. (b) Connect this phone app to a Mac app built before 2026-12-06. | Both times: the picture, touch, keyboard and trackpad work as in steps 7 to 11, the session is not refused, and the phone is silent. | |
| 36 | During a session with sound playing, swipe up to the phone's home screen and wait one minute. Then open Sidecar Mini again. | The Mac's sound keeps playing on the phone the whole minute. When the app is back, the sound goes on without stopping and the picture is live, with no reconnecting. | |
| 37 | During a session with sound playing, set the phone to silent (the switch or button on its side, or Silent Mode in Control Centre). | The Mac's sound still plays on the phone. | |
| 38 | Start music or a podcast in another app on the phone, then open Sidecar Mini and connect with sound playing on the Mac. | Both are heard together. Neither stops or pauses the other, when the session starts, while it runs and when it ends. | |

```bash
defaults delete com.frankcottone.sidecarmini.host shareSound
```

## The Displays sheet

New on 2026-12-06, never run. In the laptop layout the deck's Displays button raises a sheet over the deck. The button is the second one to the right of the desktop strip in layout A, after Emoji, and the second from the top on the right of the trackpad in layouts B and C. The sheet has three choices, each a small picture with its name under it: All Displays, Built-in Display and External Display. Built-in Display makes the phone show a copy of the Mac's main screen; External Display makes it a separate extra screen again. These are the same two choices as "Mirror of Main Display" and "Extended Display" under "Use As" in the Mac menu (step 12), and the sheet and the menu should always agree. All Displays shows every Mac screen at once in the phone's picture; its steps are in the next section. The tests that run on GitHub use a stand-in for the Mac: no automated test has seen the real Mac switch the phone's screen, take the sheet's pictures or report its choice.

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 39 | During a session with the phone bent like a laptop, tap the Displays button. | The sheet slides up over the deck and the Mac's picture stays visible above it. One of the three choices has a blue outline, and it is the one the Mac menu shows under "Use As". All three are drawn alike, none faint. Within about two seconds the choices show pictures: Built-in Display the Mac's main screen, External Display what the phone's screen shows, All Displays every Mac screen together, placed as in System Settings → Displays → Arrange, with black only where the screens leave a gap. While Built-in Display is outlined the phone's screen is a copy of the main screen and has no place of its own in that picture, so on a Mac with no other monitor it then looks like Built-in Display's picture. Move a window on the Mac: the pictures follow within about two seconds. If a picture stays empty, write down which one and which choice was outlined. | |
| 40 | Tap External Display if it is not outlined, wait, then tap Built-in Display. Then tap External Display. | After the tap on Built-in Display, within two seconds: the phone shows a copy of the Mac's main screen and the blue outline is on Built-in Display. After the tap on External Display, within two seconds: the phone is a separate extra screen again and the outline is on External Display. The sheet stays open through both. If the outline does not move, or jumps back, write down what the phone's screen showed. | |
| 41 | With the sheet open, open the Mac menu after each tap of step 40. | Under "Use As" the tick is on "Mirror of Main Display" after Built-in Display and on "Extended Display" after External Display. | |
| 42 | With the sheet open, choose the other of "Extended Display" and "Mirror of Main Display" under "Use As" in the Mac menu. Then, in System Settings → Displays on the Mac, switch the Sidecar Mini display between mirroring and extending. | Each time, within two seconds: the phone's screen changes and the blue outline in the sheet moves to the matching choice, with nobody touching the phone. | |
| 43 | Tap Done. Open the sheet again and swipe it down. Open it once more and open the phone flat. | Done closes the sheet and so does the swipe; opening the phone flat takes the sheet away with the deck. None of them changes what the phone's screen shows. | |
| 44 | Choose Built-in Display in the sheet. Disconnect and connect again. Then quit Sidecar Mini on the Mac, open it again and connect. Afterwards choose External Display and do both again. | Each time the phone's screen comes back the way it was left: a copy of the Mac's main screen after Built-in Display, an extra screen after External Display. The sheet outlines that choice and the Mac menu shows it. Also fold or turn the phone during a Built-in Display session and write down whether the phone still shows a copy afterwards and what the sheet outlines. | |

## All Displays

New on 2026-12-06, never run. All Displays makes the phone show every screen of the Mac at once in its one picture: the Mac's own screen, any monitor, and the phone's own extra screen, placed side by side the way System Settings → Displays → Arrange shows them, each whole and smaller, with black around and between them. The phone's screen stays an extra screen of the Mac while this is on. A tap on the picture clicks the Mac screen under the finger. Everything the Mac does here is untested: drawing the picture, following a monitor that comes or goes, and sending each tap to the right screen have only been compiled, never run. The tests that run on GitHub prove the arithmetic (where each screen goes, which screen a tap lands on) and the phone's side against a stand-in Mac.

Start each step in a session with the phone bent like a laptop. Steps 45 to 47 and 49 to 51 need no monitor.

| # | Do this | You should see | Result |
| - | ------- | -------------- | ------ |
| 45 | Open System Settings → Displays → Arrange on the Mac, to compare. On the phone tap the Displays button, then All Displays. | Within two seconds: the phone's picture shows every Mac screen, the phone's own included, side by side as in Arrange, each whole with none cut off and black around them; the blue outline is on All Displays; the sheet stays open. In System Settings the Sidecar Mini display is still a separate screen, not a mirror. Move a window on the Mac's main screen: it moves in the picture too, smoothly. If sound was playing on the phone it goes on. If the picture freezes, stays as it was, stutters, or the outline jumps back to the old choice, write down which, and how many screens the Mac has. | |
| 46 | Close the sheet. In the picture, tap something that shows a click (a Finder window's title, a Dock icon) in the middle of each screen. Then tap just inside the edge where two screens meet, once on each side of it. Then tap the black beside or between the screens. Last, press on a window's title on one screen, drag into the black and let go there. | Each tap clicks the screen under the finger at that spot. The two taps by the shared edge each land on their own screen. A tap on the black does nothing: nothing is clicked and the Mac's pointer does not move. The dragged window stops at the edge of the screens and is dropped when the finger lifts; the Mac is not left dragging it. If a tap lands on the wrong screen or beside the spot, write down which screen and roughly how far off. | |
| 47 | Slide a finger across the deck's trackpad, far enough to cross from one screen to the next. Put the pointer over a long page (a web page, a Finder list) and slide two fingers up and down on the trackpad. Tap the black in the picture once and slide two fingers on the trackpad again. Then slide two fingers on the picture itself, once over that page and once over the black. Last, lift the fingers and, without moving the pointer first, slide two fingers on the trackpad once more. | The Mac's pointer moves from one screen onto another, and the picture shows it cross. Two fingers on the trackpad scroll the page each time, also straight after the tap on the black. Two fingers on the picture over the page scroll it; two fingers over the black scroll nothing. The last two fingers on the trackpad scroll the page again, with no pointer move needed; if they do not until the pointer is moved, write that down. | |
| 48 | Needs a monitor. With All Displays showing, plug a monitor into the Mac. Wait, then unplug it. If you can, plug it in once more and drag it to the left of or above the main screen in System Settings → Displays → Arrange, then tap the middle of each screen in the picture. | Within two seconds of each: the picture changes to show the monitor too, then to show the screens without it, each time all of them whole. A tap after each change still clicks the screen under the finger, also with the monitor on the left or above. | |
| 49 | Open the Mac menu and look under "Use As". With the phone's sheet open, choose "Extended Display" there, then "All Displays". Then tap Built-in Display in the sheet, and then All Displays in the sheet. Last, with All Displays showing, turn mirroring on for the Sidecar Mini display in System Settings → Displays. | "Use As" lists "Extended Display", "Mirror of Main Display" and "All Displays". Each pick in the menu moves the sheet's blue outline within two seconds and changes the phone's picture, with nobody touching the phone. Each pick in the sheet puts the menu's tick on the matching item. After mirroring is turned on in System Settings the phone shows a copy of the main screen and the outline is on Built-in Display. | |
| 50 | Choose All Displays. Disconnect and connect again. Then quit Sidecar Mini on the Mac, open it again and connect. Also turn or fold the phone during All Displays. | Each time All Displays comes back by itself: the picture shows every screen, the sheet outlines All Displays and the Mac menu ticks it. After turning or folding, the picture still shows every screen, whole, in the picture's new shape; write down if it does not. | |
| 51 | A choice saved before this change. Quit Sidecar Mini on the Mac and run the two commands under this table in Terminal: they put the Mac app's setting back to what an older build with Mirror switched on left behind. Open Sidecar Mini and connect, and look at the phone, the sheet and the Mac menu. Then, a second check: tap All Displays in the sheet, leave the sheet open and move a window on the Mac. | First: the phone shows a copy of the Mac's main screen, the sheet outlines Built-in Display and the Mac menu ticks "Mirror of Main Display". Second: with the sheet open during All Displays, the small picture over "All Displays" shows every screen together and follows the window within about two seconds, as the other two small pictures do. | |

```bash
defaults delete com.frankcottone.sidecarmini.host displayChoice
defaults write com.frankcottone.sidecarmini.host mirror -bool true
```

Nothing needs putting back afterwards: the next choice picked in the sheet or the Mac menu is saved over this.

## Not on this page

- **Delay between Mac and phone** (row P2-005): a separate measurement with a millisecond clock and a camera, described in `test-design-qa.md`.
- **The "update this device" message** for mismatched versions: it cannot appear while both apps come from the same commit, because both carry the same format number. Checking it needs one app built specially with a different number.
- **A stranger's connection to the phone's own listener** (row P1-003, scenario 3): needs the phone's network address and port, which change per session.
