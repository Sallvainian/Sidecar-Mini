---
name: App launcher
status: final
updated: 2026-12-05
sources:
  - ../epic-app-launcher.md
  - ../../../initiative-duobook-parity.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - DESIGN.md
  - ../../../../../Phone/PhoneApp.swift
  - ../../../../../PhoneSimTests/StandInMac.swift
---

# App launcher — Experience

The launcher is a sheet that lists the Mac's apps on the phone. A tap opens the app on the Mac. This file says what every part of the sheet does. It inherits the laptop deck's rules ([deck EXPERIENCE.md](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md)); where the two differ on the deck itself, the deck file wins. The mockups in [mockups/](mockups/) show the sheet; this file wins where they differ.

## Foundation

- Surface: the iPhone Duo's inner screen, 669 × 951 pt, with the deck showing (bent like a laptop, or Laptop layout "On"). Sizes measured by the laptop deck design.
- Dark only, as the deck.
- The sheet sits exactly over the deck: 637 × 459.5 pt, 16 pt from the sides and the bottom. It is the same frame as the deck's More panel. The Mac picture stays visible above it.
- One panel at a time: the launcher and the More panel never show together.
- Sizes, colours and type: [DESIGN.md](DESIGN.md) (new values only) and the [deck DESIGN.md](../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md) (everything else).
- How it is checked: every control has a simulator-check identifier (see [Accessibility Floor](#accessibility-floor)). No check uses the real iPhone. Checks run on the iPhone Duo simulator, either against the stand-in Mac (the GitHub simulator check) or connected to the real Mac app on this Mac, with scripted Mac checks reading where windows land ([Checks](#checks)).

## Information Architecture

| Surface | Reached from | Purpose | Covers |
| --- | --- | --- | --- |
| Launcher sheet | Apps button in the deck; the More panel's Apps item (epic-more-menu) | Find and open a Mac app | E06-REQ-01, E06-REQ-02, E06-REQ-03, E06-REQ-06, E06-REQ-22, E06-REQ-23 |
| Search (sheet at full height) | Tapping "Search apps" | Narrow both sections by name | E06-REQ-07 |
| Edit mode | Edit button | Remove, add and reorder My Apps | E06-REQ-17, E06-REQ-18, E06-REQ-19, E06-REQ-20, E06-REQ-21, E06-REQ-12 |
| Waiting, no-answer, empty and no-match messages | The list area of the sheet | Say why no apps show | E06-REQ-04, E06-REQ-13 |
| "Couldn't open" note | The Mac answers that it could not open the app | Say the open failed | E06-REQ-25 |

Not on the phone's screen: the Mac app finds the apps (E06-REQ-05), opens a closed app on the screen the phone shows (E06-REQ-09) and brings an open app's front window there (E06-REQ-10). Story 1 builds them; [Checks](#checks) measures them.

### Which apps the Mac lists

The Mac app and the counting script in [Checks](#checks) use this one rule (user, 2026-12-05):

1. The Mac app looks in /Applications, /System/Applications and ~/Applications, with all their subfolders. It does not look inside an app.
2. The Mac app also lists Finder, which is in none of those folders.
3. The Mac app treats an alias or link as the app it points to. Example: Safari in /Applications is a link to the real Safari.
4. The Mac app lists each app once, even when several places lead to it.
5. The Mac app skips an app in a subfolder when the app's name contains "uninstall", ignoring upper and lower case. Example: "Creative Cloud Uninstaller" in a subfolder of /Applications.
6. Two different apps with the same name both stay on the list.

→ [mockups/launcher-sheet.png](mockups/launcher-sheet.png)

## Layout and Sizes

All values in points (pt), measured from the sheet's top-left corner. → [mockups/launcher-sheet.png](mockups/launcher-sheet.png)

| Part | Position and size | Detail |
| --- | --- | --- |
| Grabber | 36 × 5, centred, 6 from the top | Shows the sheet can be swiped down |
| Edit | 64 × 36 pill, 16 from the left, 16 from the top | Touch area 64 × 44 |
| Title | Centred, at most 437 wide, same line as Edit | "Apps on" and the Mac's name; a longer name ends with "…" |
| Done | 72 × 36 pill, 16 from the right | Touch area 72 × 44 |
| Search apps | 605 × 36, 16 from the left, 64 from the top | Magnifier, placeholder, and a clear button (×) while it holds text |
| List | From 112 to the sheet's bottom, scrolls up and down | My Apps, then 8 pt, then All Apps |
| Section title | 28 tall, 16 from the left | "My Apps", "All Apps" |
| App | Cell 86.4 × 96, 7 cells per row | Icon 52 × 52, 6 from the cell top; name below, up to 2 lines, ends with "…" |

- A Mac with 154 apps (this Mac, 2026-12-05) gives All Apps 22 rows.
- While the search field has focus, the sheet grows to the top of the screen, 60 pt from the top edge, and the iPhone keyboard shows below the list. (Default: 60 pt clears the status bar on the iPhone Duo simulator; the builder measures it.)

## Touch Targets

| Target | Touch area | Meets 44 × 44? |
| --- | --- | --- |
| App | Whole cell, 86 × 96 | Yes |
| Edit / Done | 64 × 44 / 72 × 44 | Yes |
| Search field | 605 × 44 (gaps included) | Yes |
| Minus, plus badge | 44 × 44, centred on the 22-pt badge | Yes |
| Clear button (×) | 44 × 36 | Height 8 pt short |
| Try Again | about 110 × 44 | Yes |
| "Couldn't open" note | Its own 40-pt-tall capsule plus 4 pt around | Yes |

## Component Patterns

### Opening and closing the sheet

- Tap Apps: the sheet rises over the deck in 0.25 s. The Apps button shows "on" under the sheet, per the deck's button states.
- The sheet opens at the top of the list, outside Edit mode, with the search field empty.
- Opening the sheet closes the Zoom pop-out and the More panel. Extra keys stay as they are.
- Done (outside Edit mode) closes the sheet in 0.25 s.
- A swipe down on the sheet closes it, in or out of Edit mode.
- A tap on the Mac picture closes the sheet. That tap does not click the Mac. (Same rule as the More panel.)
- The sheet closes at once when the deck goes away, when the connection ends, or when an app is tapped outside Edit mode.
- Closing ends Edit mode and clears the search field. Edits are already saved.

### Title

- The title reads "Apps on" and the Mac's name, for example "Apps on Sallvain's MacBook Pro".
- IF the phone does not know the Mac's name, THEN the title reads "Apps on Mac". (Default: the name comes from the Mac with the app list or with the connection; the builder picks the source.)

### App

- An app shows its Mac icon above its name.
- Names arrive before icons. Until its icon arrives, an app shows a grey square (`{colors.icon-placeholder}`) in the icon's place. The icon fades in over 0.15 s.
- Outside Edit mode, a touch on an app gives a light vibration and darkens the icon to 60%. The app acts when the finger lifts. If the finger slides off the cell first, nothing happens. (Deck rule for buttons.)
- An app whose icon has not arrived still opens.
- Two apps with the same name both show, in the order of their place on the Mac.

### My Apps

- My Apps starts with Finder, Safari, Google Chrome, Mail, Messages, Notes, Calendar and Photos, in that order (E06-REQ-22).
- The phone leaves out each starting app that the Mac did not list (E06-REQ-23).
- An app the user added that the Mac no longer lists hides from My Apps. The phone keeps it in its saved list. It returns if the Mac lists it again. (Default.)
- The phone keeps one My Apps list for every Mac. Each Mac's sheet shows the apps in that list that the Mac has. (Default.)
- IF My Apps holds no app, THEN the section keeps its title and shows "Tap Edit to add apps here."

### All Apps

- All Apps lists every app the Mac sent, A to Z by name, ignoring upper and lower case (E06-REQ-06).
- All Apps also lists the apps that are in My Apps.

### Search

- Tap "Search apps": the sheet grows to full height in 0.25 s and the iPhone keyboard shows.
- Each typed letter narrows both sections at once. An app stays when its name contains the text, ignoring upper and lower case (E06-REQ-07).
- A section with no matching app hides, title included.
- IF no app in either section matches, THEN the list shows "No apps match “<text>”."
- The clear button (×) empties the field and every app returns. The keyboard stays.
- The keyboard's Search key, or scrolling the list, hides the keyboard. The text stays. The sheet returns to the deck's size.
- A tap on an app while searching opens it, as outside search.
- Search works the same in Edit mode.

### Tap to open

1. The user taps an app outside Edit mode.
2. The phone sends the open request to the Mac (E06-REQ-08).
3. The sheet closes in 0.25 s (E06-REQ-24).
4. The Mac opens the app, or brings its front window forward, on the screen the phone shows (E06-REQ-09, E06-REQ-10).

- In All Displays (epic-display-choice), the app opens on the screen the Mac pointer is on. In Mirror mode it opens on the Mac's main screen, which the phone shows.
- The phone shows nothing when the open works. The user sees the app on the Mac picture.
- IF the Mac opens the app but cannot move its window, THEN the phone shows nothing. (Default: only a failure to open counts as "could not open".)

### "Couldn't open" note

- IF the Mac answers that it could not open the app, THEN the phone shows "Couldn't open" and the app's name, for example "Couldn't open Broken App" (E06-REQ-25).
- The note is a capsule (`{colors.popout}` with `{colors.popout-edge}`, 40 pt tall), centred, its bottom 12 pt above the fold line, over the Mac picture. An orange "!" circle (`{colors.warning}`) leads the text.
- The note shows for 4 s. A tap on it hides it at once. Touches anywhere else go through to what is under them.
- A second failure replaces the note and restarts the 4 s.
- VoiceOver reads the note out when it appears.
- Nothing else changes: the deck, the picture and My Apps stay as they were.

### Edit mode

- Tap Edit: Edit mode starts. The Edit pill turns "on" (`{colors.on}` background, white text).
- Each My Apps app gets a red minus badge (`{colors.badge-remove}`) on the icon's top-left corner (E06-REQ-17).
- Each All Apps app that is not in My Apps gets a green plus badge (`{colors.badge-add}`) (E06-REQ-17).
- Each All Apps app that is already in My Apps gets a grey tick (`{colors.badge-added}`). The tick is not a button. (Settles the epic's parked question.)
- Tap a minus: the app leaves My Apps in 0.2 s (E06-REQ-18). Its All Apps copy changes from a tick to a plus.
- Tap a plus: the app joins the end of My Apps in 0.2 s (E06-REQ-19). Its badge changes to a tick. Adding never makes a second copy.
- A tap on an app's icon or name, away from its badge, does nothing in Edit mode.
- Each badge tap gives a light vibration.
- The phone saves each change at once (E06-REQ-12).
- Tap Done, or tap the blue Edit pill again: Edit mode ends, the badges go and the sheet stays open (E06-REQ-21). A second Done closes the sheet.
- Icons do not wobble in Edit mode. A wobble never stops, which keeps the simulator check waiting for the screen to settle.
- IF My Apps holds no app in Edit mode, THEN a dashed area in My Apps says "Tap + on an app below to add it here."

### Reorder

- In Edit mode, a finger that presses a My Apps app and moves picks the app up. A pause before moving also works.
- The picked-up app grows 10% and casts a shadow. It follows the finger.
- The other My Apps apps slide aside in 0.2 s to show where it will land.
- The app lands at the place where the finger lifts (E06-REQ-20). The phone saves the new order at once.
- IF the finger lifts outside My Apps, THEN the app returns to its old place.
- A drag that starts on a My Apps app moves the app. It does not scroll the list. A drag that starts anywhere else scrolls the list.
- WHILE the search field holds text, dragging does nothing. Badges still work.
- A light vibration marks the pick-up.

## State Patterns

| State | Surface | Treatment |
| --- | --- | --- |
| Not connected | Deck | Apps button "off" (35%, ignores touches). (Default.) |
| Connection ends while the sheet is open | Sheet | The sheet closes; today's connection panel takes over. (Default.) |
| Waiting, under 0.3 s | List | Empty list area. No spinner, so a fast Mac never flashes one |
| Waiting, 0.3 s to 5 s | List | Spinner and "Loading apps…". Edit and search are "off" |
| No answer in 5 s | List | "<Mac name> sent no apps." Below it: "Its Sidecar Mini may need an update." and a Try Again button (E06-REQ-13) |
| Try Again | List | Asks the Mac again. The spinner shows at once and a new 5 s wait starts |
| Answer after the 5 s message | List | The list replaces the message |
| The Mac sends an empty list | List | "<Mac name> has no apps in its Applications folders." No Try Again |
| Icons still arriving | Each app | Grey square in the icon's place; the app opens normally |
| An icon never arrives | Each app | Grey square stays |
| Search matches nothing | List | "No apps match “<text>”." |
| My Apps empty | My Apps | Title and "Tap Edit to add apps here." (dashed area in Edit mode) |
| A starting app is not installed | My Apps | Left out, no gap |
| A saved app left the Mac | My Apps | Hidden, kept in the saved list |
| Open request fails | Mac picture | "Couldn't open <name>" note for 4 s |
| Deck goes away (fold, flat, Laptop layout "Off") | Sheet | Closes at once (E06-REQ-14). Edits kept; search cleared |
| Older Mac app | List | Ignores the request; the 5 s rule shows the no-answer message |
| Reduce Motion on | Sheet, icons | The sheet appears and goes without sliding; icons appear without fading. A dragged app still follows the finger |

Keyframes of one opening, within the sheet:

| Key | What shows | Ends when |
| --- | --- | --- |
| K0 Opened | Header and search; empty list area | List arrives (go to K2) or 0.3 s pass |
| K1 Waiting | Spinner, "Loading apps…" | List arrives (K2) or 5 s from opening (K3) |
| K2 Filled | My Apps and All Apps, grey squares for icons not yet in | Icons arrive one by one |
| K3 No answer | Message and Try Again | Try Again (K1) or a late list (K2) |

→ [mockups/launcher-states.png](mockups/launcher-states.png), [mockups/launcher-edit.png](mockups/launcher-edit.png)

## Key Flows

### Flow 1 — Open Calculator (the user, mid-task on the bent phone)

1. The user taps Apps in the deck. The sheet rises over the deck.
2. My Apps shows the starting apps the Mac has; All Apps fills in below.
3. They tap "Search apps" and type "calc". The sheet grows to full height; only Calculator remains.
4. They tap Calculator. The sheet closes.
5. **Climax:** Calculator is the front app, with its window on the screen the phone shows, visible in the Mac picture.

Failure: the Mac cannot open the app. The sheet has closed; "Couldn't open Calculator" shows over the picture for 4 s. Nothing else changes.

### Flow 2 — Bring an open app forward (the user, Calculator's window is on the Mac's own screen)

1. They tap Apps, then Calculator.
2. **Climax:** Calculator's front window moves onto the screen the phone shows and comes to the front.

### Flow 3 — Make My Apps their own (the user, first week)

1. They tap Edit. Minus badges show on My Apps, plus badges and ticks on All Apps.
2. They tap Notes' minus. Notes leaves My Apps; its All Apps tick becomes a plus.
3. They tap Books' plus. Books joins the end of My Apps.
4. They press Photos and drag it to the first place.
5. They tap Done. The badges go; the sheet stays open.
6. **Climax:** next time the app starts, My Apps shows the same apps in the same order.

Failure: they swipe the sheet down mid-edit. The sheet closes; every change made so far is kept.

### Flow 4 — The Mac does not answer (the user, Mac app not yet updated)

1. They tap Apps. After 0.3 s, "Loading apps…" shows.
2. At 5 s: "Sallvain's MacBook Pro sent no apps." with Try Again.
3. They update the Mac app and tap Try Again.
4. **Climax:** the list fills in.

## Voice and Tone

| Do | Don't |
| --- | --- |
| "Apps on Sallvain's MacBook Pro" | "Launch an application" |
| "Search apps" | "Filter" |
| "Couldn't open Broken App" | "Error: launch failed (code -10810)" |
| "Sallvain's MacBook Pro sent no apps." | "Request timed out" |
| "Its Sidecar Mini may need an update." | "Protocol mismatch" |
| "No apps match “xyz”." | "0 results" |
| "Tap Edit to add apps here." | "Your favourites list is empty!" |
| "Tap + on an app below to add it here." | "Drag apps here" (there is no drag from All Apps) |

"Couldn't open" uses a straight apostrophe, as the epic writes it. Quotes around search text are curly.

## Accessibility Floor

- VoiceOver label of each app: its name only, in both sections and in Edit mode (E06-REQ-15).
- Badges: "Remove <name> from My Apps", "Add <name> to My Apps". The tick reads "<name> is in My Apps" and is not a button.
- Edit reports "selected" while Edit mode is on.
- The "Couldn't open" note and the no-answer message are read out when they appear.
- Contrast and Dynamic Type: no formal target (personal project), as the deck.

Simulator-check identifiers (`<name>` is the app's name as the Mac sends it; a second app with the same name adds `-2`):

| Control or text | Identifier |
| --- | --- |
| Apps button (deck, existing) | `deck-apps` |
| Sheet | `launcher-sheet` |
| Title | `launcher-title` |
| Edit | `launcher-edit` |
| Done | `launcher-done` |
| Search field | `launcher-search` |
| Clear button | `launcher-search-clear` |
| My Apps title / All Apps title | `launcher-my-apps` / `launcher-all-apps` |
| App in My Apps | `myapp-<name>` |
| App in All Apps | `allapp-<name>` |
| Minus badge | `myapp-remove-<name>` |
| Plus badge | `allapp-add-<name>` |
| Tick | `allapp-added-<name>` |
| "Loading apps…" | `launcher-loading` |
| No-answer message | `launcher-no-answer` |
| Try Again | `launcher-retry` |
| Empty-list message | `launcher-mac-empty` |
| No-match message | `launcher-no-match` |
| My Apps hint / dashed area | `launcher-my-apps-empty` |
| "Couldn't open" note | `launcher-couldnt-open` |
| Mac picture (existing, for the tap that closes) | `stream` |

## Checks

No check uses the real iPhone. Each rule above is checked by one of these.

| What | How |
| --- | --- |
| Starting My Apps rule, A-to-Z order, search matching, My Apps add/remove/move, saved form, message encoding | SidecarKit tests |
| Sheet, header, sections, search, labels, every message and timing, tap sends an open request and closes the sheet, Edit mode badges and ticks, reorder, Done twice, swipe down, tap on picture, deck going away (fold with AXe), My Apps after relaunch | GitHub simulator check against the stand-in Mac. The stand-in answers with a set list, sends icons late, stays silent, sends an empty list, or answers "could not open", as each test asks |
| The Mac's app list matches [Which apps the Mac lists](#which-apps-the-mac-lists); the app opens, or comes forward, on the screen the phone shows; a placeholder app gives "Couldn't open" | iPhone Duo simulator connected to the real Mac app on this Mac, with Laptop layout "On". A script counts the apps by the same rule (Finder counted once), reads the front app and its front window's centre with CGWindowListCopyWindowInfo, and checks the centre lies inside the display the Mac app made for the simulator |

- Reorder in the simulator: `press(forDuration:thenDragTo:)` on `myapp-Photos`, since a pause before moving also picks the app up.
- Swipe down: a swipe on `launcher-sheet` from the grabber.
- Note: that the Mac app makes its virtual display for a simulator that connects to it is UNVERIFIED here. The initiative's first story proves it; the window-placement step depends on it.

## Mockup Index

| File | Shows | Linked from |
| --- | --- | --- |
| [launcher-sheet.png](mockups/launcher-sheet.png) | The sheet at real size with measurements; searching at full height; after a tap | Information Architecture, Layout and Sizes |
| [launcher-states.png](mockups/launcher-states.png) | Waiting, no answer, empty Mac, icons arriving, no match, My Apps empty, "Couldn't open" | State Patterns |
| [launcher-edit.png](mockups/launcher-edit.png) | Edit mode, dragging, My Apps empty in Edit mode, after Done | State Patterns, Edit mode |

Each PNG has its HTML source beside it. App icons in the mockups are stand-ins; the phone shows each Mac app's own icon.
