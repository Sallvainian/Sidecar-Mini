---
name: Mac window
status: final
updated: 2026-12-05
sources:
  - ../epic-mac-window.md
  - ../tickets/tickets.toml
  - ../../../initiative-duobook-parity.md
  - ../../../duobook-mac-window.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - ../../epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - ../../epic-mac-sound/epic-mac-sound.md
  - ../../epic-screen-privacy/epic-screen-privacy.md
  - ../../epic-away-from-home/epic-away-from-home.md
  - ../../epic-releases/epic-releases.md
  - DESIGN.md
  - ../../../../../Host/HostApp.swift
  - ../../../../../Host/HostController.swift
  - ../../../../../PhoneSimTests/StandInMac.swift
---

# Mac window — Experience

The Mac window is where the user manages Sidecar Mini on the Mac. This file says what every page and control does. The pictures in [mockups/](mockups/) show it; this file wins where they differ.

## Foundation

- One window, titled "Sidecar Mini", on the Mac. A sidebar on the left lists five pages. The page shows on the right.
- The window is a standard Mac settings window: native sidebar, native switches and buttons, grouped rows. It follows the Mac's Light or Dark appearance. This differs from the phone's laptop deck, which is dark only ([laptop deck EXPERIENCE.md](../../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#foundation)).
- The menu-bar menu stays. It gains "Open Sidecar Mini…" and loses only the switches that move to the window (today: Share sound).
- Every control has a test identifier (see [Accessibility floor](#accessibility-floor)). Every rule here is checkable by the Mac UI test, a scripted Mac check, or the iPhone Duo simulator connected to the real Mac app (see [Checks](#checks)). No check uses the real iPhone.

## Information Architecture

| Surface | Reached from | Purpose | Covers |
| --- | --- | --- | --- |
| Window, sidebar | "Open Sidecar Mini…" in the menu-bar menu; Dock icon; opening the app again | Holds the five pages; the foot shows the Mac's name and state | E09-REQ-01, E09-REQ-02, E09-REQ-03 |
| Overview | Sidebar | Ready banner and tiles | E09-REQ-05, E09-REQ-06, E09-REQ-07, E09-REQ-28 |
| iPhones | Sidebar; iPhones tile | iPhones that have connected; Remove | E09-REQ-08, E09-REQ-09, E09-REQ-10, E09-REQ-27 |
| Remove confirmation | Remove… on an iPhone row | Asks before taking an iPhone off the list | E09-REQ-09 |
| Away from Home | Sidebar | Frame only; epic-away-from-home fills it | E09-REQ-03 |
| Screen & Privacy | Sidebar | Share sound now; epic-screen-privacy adds its switches | E09-REQ-04 |
| General | Sidebar | This Mac, Where it appears, Permissions, About, Quit | E09-REQ-11 to E09-REQ-26 |
| Menu-bar menu | Menu-bar icon | Today's items plus "Open Sidecar Mini…" | E09-REQ-01, E09-REQ-04 |

Non-UI parts: the idle-sleep hold behind Keep Mac awake, the macOS login item behind Open at login, and the Dock and menu-bar icon rule. The build plan decides how; this file says what the user and the checks see.

→ [mockups/overview.png](mockups/overview.png), [mockups/menu.png](mockups/menu.png)

## Window and Sidebar

### Opening and closing

- "Open Sidecar Mini…" is the first item under the status lines in the menu-bar menu. Choosing it opens the window and brings Sidecar Mini to the front.
- A click on the Dock icon opens the window and brings it to the front. Opening the app again from Finder or Launchpad does the same. Both send macOS's reopen event.
- If the window is already open behind other windows, both routes bring it to the front. No second window opens.
- The window opens at launch in two cases: the first launch ever, and a launch the user starts by hand (Finder, Launchpad, Spotlight, `open`) while Show in menu bar is off. A launch at login never opens the window. Otherwise the window stays closed at launch (user, 2026-12-05).
- The window opens on the page the user viewed last, kept across restarts. The first time, it opens on Overview.
- ⌘W or the red close button closes the window. Sidecar Mini keeps running and iPhones can still connect.

### Size

- Default 780 × 560 pt. Minimum 680 × 480 pt. The window remembers its size and place.
- Sidebar 200 pt wide (the user can drag it between 180 and 260 pt).
- A page taller than the window scrolls. The sidebar does not scroll with it.

### Sidebar

- Rows in this order, each with an icon: Overview, iPhones, Away from Home, Screen & Privacy, General (E09-REQ-03).
- Click a row, or use the up and down arrow keys, to show its page.
- The foot shows the Mac's name and a coloured dot with the Mac's state. The name is the one in System Settings › General › Sharing (the same text as `scutil --get ComputerName`).

### Mac state

One state drives the sidebar foot and the Overview banner. Colours: [DESIGN.md](DESIGN.md#colors).

| Mac state | When | Sidebar foot | Dot |
| --- | --- | --- | --- |
| Ready | Listening on port 52020 and Screen Recording works | Ready | green |
| Connecting | A connection is in its handshake or display setup | Connecting… | blue |
| Connected | A session streams to an iPhone | Connected to ⟨iPhone name⟩ | blue |
| Needs permission | Screen Recording is not allowed | Needs permission | orange |
| Needs restart | Screen Recording is allowed but macOS refused capture until the app reopens | Needs restart | orange |
| Not ready | The Mac app cannot listen for iPhones (port in use, network error) | Not ready | red |

Accessibility missing does not change the state. It adds one line to the banner (see [Ready banner](#ready-banner)).

## Overview

→ [mockups/overview.png](mockups/overview.png)

### Ready banner

The banner sits at the top of Overview, full width (E09-REQ-05).

| Mac state | Title | Text | Button |
| --- | --- | --- | --- |
| Ready | Ready for your iPhone | Open Sidecar Mini on your iPhone. It finds "⟨Mac name⟩" over USB or the same Wi-Fi when both use the same Apple Account with iCloud Keychain on. | — |
| Connecting | Connecting to ⟨iPhone name⟩… | The Mac app's status line, for example "Connecting over Wi-Fi…" | — |
| Connected | Connected to ⟨iPhone name⟩ | Connection and picture size, for example "Over USB · 669 × 951 pt · 60 fps" | — |
| Needs permission | Allow Screen Recording | Sidecar Mini needs Screen Recording to show this Mac on your iPhone. | Open System Settings |
| Needs restart | Quit and reopen Sidecar Mini | macOS starts Screen Recording for Sidecar Mini after it reopens. | Quit and Reopen |
| Not ready | Can't accept iPhones | The Mac app's status line, for example "Couldn't listen on port 52020" | — |

- While Accessibility is not allowed, the banner adds the line "Touches and keys from your iPhone need Accessibility." with an Open System Settings button.
- When the last connection attempt failed (for example "iPhone Duo doesn't trust this Mac yet — check iCloud Keychain is on for both"), the Ready banner adds that status line under its text until the next attempt.
- Open System Settings opens the matching Privacy & Security pane, as the General page's buttons do.
- Quit and Reopen quits Sidecar Mini and starts it again.

### Tiles

- Tiles sit in a grid under the banner: two columns at the default width, more when the window is wider (each tile at least 220 pt wide).
- Fixed order: Same Wi-Fi, Away from Home, Screen Cover, iPhones, then any test tile. A tile that is not built yet leaves no gap (E09-REQ-28).
- This epic owns Same Wi-Fi (story 1) and iPhones (story 2). epic-away-from-home adds Away from Home; epic-screen-privacy adds Screen Cover.
- Each tile shows an icon, a title, one large value and one small caption.
- A tile with a page behind it shows a › and acts as a button: click, or Space or Return when focused, opens that page. Hover darkens the tile slightly.

| Tile | Value | Caption | Opens | Owner |
| --- | --- | --- | --- | --- |
| Same Wi-Fi | The Mac's IPv4 address on its main network, for example 192.168.1.20 | Port 52020 | — (address is selectable text) | this epic, story 1 (E09-REQ-06) |
| Same Wi-Fi, no address | Not on Wi-Fi | USB still works | — | this epic, story 1 |
| iPhones | Number of entries on the iPhones page | "iPhone has connected" / "iPhones have connected"; 0 shows "None yet" | iPhones page | this epic, story 2 (E09-REQ-07) |
| Away from Home | Tailscale on / Tailscale off | The Mac's Tailscale address when on | Away from Home page | epic-away-from-home (E11-REQ-10) |
| Screen Cover | On / Off | Covers this Mac while connected | Screen & Privacy page | epic-screen-privacy |
| Test tile | Test | Shown only with `-SidecarTestTile YES` | — | this epic, story 1 (checks E09-REQ-28) |

The address is the one `ipconfig getifaddr` reports for the Mac's main network interface (en0 on this Mac). The tile and the General page's Network row always show the same address.

## iPhones

→ [mockups/iphones.png](mockups/iphones.png)

- The page starts with the line "iPhones that have connected to this Mac."
- One row per iPhone: an iPhone icon, the name it reports, "First connected ⟨date⟩ · Last connected ⟨date and time⟩", and a Remove… button (E09-REQ-08).
- The iPhone streaming now shows "Connected now" in green in place of its last connected time.
- Rows sort by last connected, newest first.
- Dates follow the Mac's language and region settings. First connected shows the date ("3 Dec 2026"). Last connected shows "Today at 14:02", "Yesterday at 09:10", or the date and time.
- Under the list, always: "Remove takes an iPhone off this list. It does not stop that iPhone connecting, and it comes back the next time it connects." (E09-REQ-27)
- Then a section "Add another iPhone": "Sign the iPhone into the same Apple Account as this Mac and turn on iCloud Keychain. Then open Sidecar Mini on it." (E09-REQ-10)

### List rules

- The Mac app adds an iPhone when a session with it starts streaming. An iPhone that the Mac refuses (wrong key, other version) is not added.
- The Mac app tells iPhones apart by the name each reports. Two iPhones with the same name share one row (epic assumption).
- A known name updates only its last connected time.
- The list survives restarts. It has no size limit.

### Remove

- Remove… opens a confirmation over the window: title "Remove "⟨name⟩" from the list?", text "It can still connect while it uses your Apple Account with iCloud Keychain on, and it comes back the next time it connects.", buttons Remove (red) and Cancel.
- Remove takes the row off the list. The iPhones tile count drops by one (E09-REQ-09).
- Cancel, Escape or a click outside closes the confirmation and changes nothing.
- Removing the iPhone that streams now is allowed. Its session continues. Its row returns when its next session starts (user, 2026-12-05).

## Away from Home

→ [mockups/other-pages.png](mockups/other-pages.png)

- Story 1: the page shows its title and one line, "Reach this Mac from another network through Tailscale." Nothing else.
- epic-away-from-home adds a "Tailscale" section under that line: a row "Tailscale on this Mac" with "Connected" (green) or "Not connected" (orange), and while connected a row "This Mac's Tailscale address" with the address as selectable text. The pictured copy is a suggestion that epic may refine.

## Screen & Privacy

→ [mockups/other-pages.png](mockups/other-pages.png)

- Story 1: the page shows its title, the line "What your iPhone shares, and what this Mac shows while your iPhone is connected.", and a "Sharing" section with the Share sound switch (E09-REQ-04).
- Share sound: caption "Plays this Mac's sound on your iPhone too. The Mac keeps playing." It keeps epic-mac-sound's behaviour and saved setting: on by default, change takes effect within 1 s, kept across restarts.
- The Share sound switch leaves the menu-bar menu in the same change.
- epic-screen-privacy adds a "Privacy" section above Sharing (Cover this Mac's screen; the "Someone used this Mac's keyboard or trackpad at ⟨time⟩." line beside it; Show the lock screen on iPhone) and adds Share clipboard with its one-line tip under Share sound. The pictured copy is a suggestion that epic may refine.

## General

→ [mockups/general.png](mockups/general.png)

Five sections, top to bottom. Each row has a title, an optional grey caption, and its control on the right.

### This Mac

- **Keep Mac awake** — switch, off by default, kept across restarts (E09-REQ-12). Caption: "Stops this Mac sleeping when idle, so your iPhone can reach it. The display can still turn off, and closing the lid still puts the Mac to sleep."
  - On: the Mac app holds macOS's "prevent idle system sleep" assertion, named "Sidecar Mini: Keep Mac awake". It holds no display-sleep assertion (E09-REQ-11).
  - The hold applies whether or not an iPhone is connected. It starts at launch when the switch is on and ends at off or quit.
  - If macOS refuses the hold, the switch returns to off and the caption reads "macOS didn't allow this. Try again."
- **Open at login** — switch (E09-REQ-13). Caption: "Starts Sidecar Mini when you log in."
  - The switch shows what macOS reports for Sidecar Mini's login item, not a saved copy (E09-REQ-14). The Mac app reads it when the window opens, when it comes to the front, and every 2 s while it is open.
  - macOS waits for approval: the switch shows off; the caption reads "Waiting for you to allow Sidecar Mini in System Settings › General › Login Items."; an Open Login Items button opens that pane.
  - macOS refuses: the switch returns to off; the caption reads "macOS didn't add Sidecar Mini. Try again, or add it in System Settings › General › Login Items."

### Where it appears

- **Show in menu bar** — switch, on by default, kept across restarts (E09-REQ-18).
- **Show in Dock** — switch, off by default, kept across restarts (E09-REQ-18).

| Show in menu bar | Show in Dock (saved) | Menu-bar icon | Dock icon | Show in Dock switch shows |
| --- | --- | --- | --- | --- |
| on | off | yes | no | off, can change |
| on | on | yes | yes | on, can change |
| off | either | no | yes | on, greyed out |

- The table covers E09-REQ-15, E09-REQ-16 and E09-REQ-17.
- While Show in menu bar is off, the Show in Dock caption reads "Stays on while the menu bar icon is off, so you can always open Sidecar Mini."
- Turning Show in menu bar back on restores the saved Show in Dock choice.
- Each change applies at once. The window stays open and in front, even when the Dock icon goes.

### Permissions

| Row | Caption | Allowed | Not allowed |
| --- | --- | --- | --- |
| Screen Recording | Shows this Mac on your iPhone. | ✓ Allowed (green) | Not allowed (orange) + Open System Settings |
| Accessibility | Lets touches and keys from your iPhone control this Mac. | ✓ Allowed | Not allowed + Open System Settings |
| Files from your iPhone | Saves photos, videos and files from your iPhone in Downloads. | ✓ Allowed | Not allowed + Open System Settings |

- E09-REQ-19 covers the first two rows. Open System Settings opens Privacy & Security at that permission's pane and brings System Settings to the front.
- Screen Recording has one more state: allowed, but macOS refuses capture until the app reopens. The row then reads "Quit and reopen to finish" (orange) with a Quit and Reopen button.
- The Mac app checks the permissions every 1 s while the window is open, so a change made in System Settings shows within 2 s (E09-REQ-20).
- "Files from your iPhone" exists only once the Mac app receives files (E09-REQ-21). Whichever of epic-more-menu and this epic ships second adds it.

### About

- **Version** — the app's version and build, for example "0.1.0 (12)", equal to the built app's CFBundleShortVersionString and CFBundleVersion (E09-REQ-22).
- **Network** — the same address as the Same Wi-Fi tile, or "Not on Wi-Fi" (E09-REQ-22).
- **Diagnostics** — caption "Copies app and macOS versions, permissions, connection, displays and recent log lines. Never passwords, keys or screen contents."; button Copy Diagnostics (E09-REQ-23).
  - Click: the Mac app puts the text in [Diagnostics text](#diagnostics-text) on the clipboard. The button reads "Copied ✓" for 2 s.
- **Check for Updates…** — not in this epic. epic-releases adds the row at the end of About (E12-REQ-15).

### Quit

- A last section on its own: the text "Your iPhone can't connect to this Mac while Sidecar Mini is closed." (E09-REQ-26) and a Quit Sidecar Mini button.
- Click: Sidecar Mini quits at once, with no confirmation, as the menu's Quit does (E09-REQ-25). The process ends within 2 s.

## Diagnostics Text

Plain text, one item per line, in this order. Every line is one of these kinds:

| Kind | Example |
| --- | --- |
| App | `Sidecar Mini 0.1.0 (12)` |
| macOS | `macOS 27.3 (27D60)` — same as `sw_vers` |
| Permission | `Screen Recording: allowed`, `Accessibility: not allowed`, `Files from your iPhone: allowed` (once that row exists) |
| Session | `Session: none` or `Session: streaming to iPhone Duo over USB, 2007×2853 px, 60 fps` |
| Display | `Display: 1512×982 pt, main, built-in`, `Display: 669×951 pt, Sidecar Mini` — one line per display |
| Log header | `Log: last 100 lines` or `Log: unavailable` |
| Log line | `2026-12-05 14:02:11 listening on port 52020` — the Mac app's own log, newest last, at most 100 lines from the last 30 minutes |

The text never contains (E09-REQ-24):
- the Wi-Fi security key, or any part of it, in any encoding;
- a password, or any typed key or dictated text;
- clipboard text;
- pixels or a picture of any screen.

## State Patterns

| State | Surface | What the user sees |
| --- | --- | --- |
| First launch ever | Window | Window opens on Overview; banner shows Needs permission until Screen Recording is allowed |
| Window closed | App | Sidecar Mini keeps running; menu-bar icon or Dock icon reopens the window |
| Not on any network | Same Wi-Fi tile, Network row | "Not on Wi-Fi" / "USB still works" |
| Port in use | Banner, sidebar foot | "Can't accept iPhones" with the status line; foot "Not ready" in red |
| Permission missing | Banner, Permissions rows | Orange row with Open System Settings; banner as in [Ready banner](#ready-banner) |
| Permission granted in System Settings | Permissions rows, banner | Row turns ✓ Allowed within 2 s; banner follows |
| Screen Recording waits for restart | Row, banner | "Quit and reopen to finish" with Quit and Reopen |
| Login item waits for approval | Open at login row | Switch off, caption and Open Login Items button |
| No iPhone yet | iPhones page, tile | Empty-list text "No iPhone has connected yet. Open Sidecar Mini on an iPhone that uses your Apple Account."; tile "0" / "None yet"; notice and add line still show |
| iPhone streaming now | iPhones row | "Connected now" in green |
| Later epic not built | Overview, Away from Home, Screen & Privacy, About | Its tile, section or row is absent, with no gap and no placeholder |
| Show in menu bar off | Window, Dock | No menu-bar icon; Dock icon; Show in Dock on and greyed out |
| Copy Diagnostics, log unreadable | Clipboard | All other lines, then "Log: unavailable" |
| Loading | Every page | No loading state: every value is local and shows at once |

→ [mockups/general.png](mockups/general.png), [mockups/iphones.png](mockups/iphones.png)

## Key Flows

### Flow 1 — First run (the user, just installed Sidecar Mini)

1. The user opens Sidecar Mini. The window opens on Overview: "Allow Screen Recording", foot "Needs permission".
2. They click Open System Settings and turn on Screen Recording.
3. They come back. Within 2 s the banner reads "Quit and reopen Sidecar Mini" (or "Ready for your iPhone" when macOS applies the grant at once).
4. They click Quit and Reopen.
5. **Climax:** "Ready for your iPhone" with the Mac's name and the Same Wi-Fi address. They open the app on the iPhone and the banner turns to "Connected to iPhone Duo".

Failure: they close System Settings without allowing. The row and banner stay orange; nothing else blocks the window.

### Flow 2 — Hide the menu-bar icon (the user, tidying the menu bar)

1. From the menu-bar icon they choose "Open Sidecar Mini…". The window opens in front.
2. On General they turn Show in menu bar off. The icon leaves the menu bar; a Dock icon appears; Show in Dock reads on and greys out.
3. They close the window. Later they click the Dock icon.
4. **Climax:** the window opens in front, on General.

### Flow 3 — Keep the Mac reachable (the user, before leaving the Mac at home)

1. On General they turn on Keep Mac awake and Open at login.
2. The Mac's display turns off after its usual time; the Mac itself stays awake.
3. **Climax:** the iPhone connects hours later. After a restart, Sidecar Mini starts at login with both switches still on.

Failure: macOS asks to approve the login item. The row says so and Open Login Items takes them there.

### Flow 4 — Tidy the iPhones list (the user, after testing on a borrowed name)

1. On Overview the iPhones tile reads 2. They click it. The iPhones page opens.
2. They click Remove… on "Test iPhone". The confirmation explains it can still connect.
3. They click Remove.
4. **Climax:** one row remains; the tile reads 1; the notice under the list still says Remove does not stop an iPhone connecting.

Failure: they click Cancel. Both rows stay.

### Flow 5 — Send diagnostics (the user, reporting a problem)

1. On General they click Copy Diagnostics. The button reads "Copied ✓".
2. They paste into a message.
3. **Climax:** the text lists versions, permissions, session, displays and recent log lines, and nothing private.

## Voice and Tone

| Do | Don't |
| --- | --- |
| "Ready for your iPhone" | "Host service online" |
| "Remove takes an iPhone off this list. It does not stop that iPhone connecting." | "Unpair device" |
| "Not allowed" + Open System Settings | "Permission denied (TCC)" |
| "Keep Mac awake" | "Prevent idle system sleep" |
| "Your iPhone can't connect to this Mac while Sidecar Mini is closed." | "Are you sure?" |
| "Copied ✓" | "Diagnostics successfully copied to the pasteboard!" |

- Address the user as "you", the phone as "your iPhone", the computer as "this Mac".
- Name System Settings panes with "›", as macOS does.

## Accessibility Floor

- Every control is a native Mac control, so keyboard focus, Tab order, VoiceOver and Full Keyboard Access work as in System Settings.
- Tab order inside a page runs top to bottom, then left to right.
- VoiceOver labels: tiles read their title, value and caption, then "opens the iPhones page" (or their page) when they are buttons. iPhone rows read the name and both dates. Remove… reads "Remove ⟨name⟩".
- The state dot is never the only signal: the state's words sit beside it.
- Contrast and text size: system defaults (personal project; no formal target).

### Test identifiers

Mac UI tests find controls by these accessibility identifiers. iPhone names go into identifiers verbatim.

| Area | Identifiers |
| --- | --- |
| Menu-bar menu | `menu-open-window` ("Open Sidecar Mini…") |
| Window | `window-main` |
| Sidebar | `sidebar-overview`, `sidebar-iphones`, `sidebar-away`, `sidebar-privacy`, `sidebar-general`, `sidebar-mac-name`, `sidebar-mac-state` |
| Pages | `page-overview`, `page-iphones`, `page-away`, `page-privacy`, `page-general` |
| Banner | `overview-banner`, `overview-banner-title`, `overview-banner-text`, `overview-banner-button`, `overview-banner-accessibility` |
| Tiles | `tile-wifi`, `tile-wifi-address`, `tile-wifi-port`, `tile-iphones`, `tile-iphones-count`, `tile-away` (epic-away-from-home), `tile-cover` (epic-screen-privacy), `tile-test` |
| iPhones | `iphones-list`, `iphones-empty`, `iphone-row-⟨name⟩`, `iphone-first-⟨name⟩`, `iphone-last-⟨name⟩`, `iphone-remove-⟨name⟩`, `iphones-remove-confirm`, `iphones-remove-cancel`, `iphones-remove-notice`, `iphones-how-to-add` |
| Screen & Privacy | `privacy-share-sound`; for epic-screen-privacy: `privacy-cover`, `privacy-used-at-mac`, `privacy-lock-screen`, `privacy-share-clipboard`, `privacy-clipboard-tip` |
| Away from Home | `away-intro`; for epic-away-from-home: `away-tailscale-state`, `away-tailscale-address` |
| General | `general-keep-awake`, `general-keep-awake-note`, `general-open-at-login`, `general-login-note`, `general-open-login-items`, `general-menu-bar`, `general-dock`, `general-dock-note` |
| Permissions | `perm-screen-recording`, `perm-screen-recording-state`, `perm-screen-recording-open`, `perm-screen-recording-reopen`, `perm-accessibility`, `perm-accessibility-state`, `perm-accessibility-open`, `perm-files`, `perm-files-state`, `perm-files-open` |
| About | `about-version`, `about-network`, `about-copy-diagnostics`; for epic-releases: `about-check-updates` |
| Quit | `general-quit`, `general-quit-warning` |

## Checks

How each part is proven with no person and no real iPhone. "Mac UI test" means a new UI test target for the Mac app, run by a script with xcodebuild on this Mac. "Simulator" means the iPhone Duo simulator running the phone app, connected to the real Mac app on this Mac.

| Part | Check |
| --- | --- |
| Window at launch | With fresh settings, a launch opens the window in front; with Show in menu bar off, a launch by `open` opens it; a launch at login opens no window (the builder picks a scripted stand-in for a login launch, UNVERIFIED) |
| Open from menu, from Dock | Mac UI test clicks the menu-bar icon and `menu-open-window`; a script reopens the running app with `open` (the same reopen event a Dock click sends) |
| Sidebar, Mac name | Mac UI test reads the five rows in order; `sidebar-mac-name` equals `scutil --get ComputerName` |
| Banner states | Mac UI test reads `overview-banner-title` for Ready, Connected (simulator connected), Needs permission (`-SidecarTestPermissions denied`) and Needs restart (`-SidecarTestPermissions restart`) |
| Same Wi-Fi tile, Network row | Both equal `ipconfig getifaddr en0`; port reads 52020 |
| Tiles from later epics | `-SidecarTestTile YES` shows `tile-test` after the built tiles |
| Share sound moved | Mac UI test finds `privacy-share-sound` and no Share sound item in the menu |
| Keep Mac awake | `pmset -g assertions` lists "Sidecar Mini: Keep Mac awake" as PreventUserIdleSystemSleep while on, with no display-sleep assertion; none while off; the choice survives a relaunch |
| Open at login | `sudo sfltool dumpbtm` lists the app enabled while on; turning it off in System Settings › General › Login Items (driven by the UI test) flips `general-open-at-login` within 2 s |
| Menu bar and Dock | Mac UI test finds no status item while Show in menu bar is off; `lsappinfo` reports a Foreground (Dock) app; `general-dock` is on and disabled; both survive a relaunch |
| Permissions, allowed | Rows read Allowed while the simulator shows a non-blank Mac picture and a tap in the simulator moves the Mac's pointer |
| Permissions, not allowed | Under `-SidecarTestPermissions denied` each row shows its button; clicking it brings System Settings to the front |
| Permission refresh | SidecarKit test with a test clock: a changed answer shows within 2 s |
| Version | `about-version` equals the built Info.plist |
| Copy Diagnostics | `pbpaste` holds every kind in [Diagnostics text](#diagnostics-text), each line matches one kind; a SidecarKit test plants a key, a password and screen bytes and finds none in the text |
| Quit | `pgrep` finds no process within 2 s; the script reopens the app |
| iPhones list and Remove | Two iPhone Duo simulator devices with different names (for example "iPhone Duo" and "Test iPhone") connect in turn; the Mac UI test finds both rows, the tile at 2, confirms Remove on one, finds 1; that simulator connects again and its row returns |
| List rules | SidecarKit tests: new name adds, known name updates last connected, Remove drops, removed name returns, tile count equals list length |

### How the simulator connects

The simulator has no iCloud Keychain, so it never receives the Mac's key by itself. The check hands the phone app in the simulator the real Mac app's own key through `SIDECAR_TEST_MAC_KEY`, the route the simulator check already uses for its stand-in Mac ([StandInMac.swift](../../../../../PhoneSimTests/StandInMac.swift)). The Mac app accepts that key as its own and accepts no second key (user, 2026-12-05).

### Test launch options

Launch arguments only. The Mac app never saves them, and normal launches never use them.

| Option | Effect |
| --- | --- |
| `-SidecarTestPermissions denied` | Screen Recording and Accessibility report Not allowed |
| `-SidecarTestPermissions restart` | Screen Recording reports "Quit and reopen to finish" |
| `-SidecarTestTile YES` | Overview shows the test tile |

## Mockup Index

| File | Shows | Linked from |
| --- | --- | --- |
| [overview.png](mockups/overview.png) | Overview after story 1 and 2, with later tiles, dark appearance, every banner state | [Overview](#overview), [Information Architecture](#information-architecture) |
| [iphones.png](mockups/iphones.png) | iPhones list, Remove confirmation, empty list | [iPhones](#iphones), [State Patterns](#state-patterns) |
| [general.png](mockups/general.png) | Whole General page; menu bar off; permissions not allowed; login approval; Copied; restart needed | [General](#general), [State Patterns](#state-patterns) |
| [other-pages.png](mockups/other-pages.png) | Screen & Privacy and Away from Home, story 1 and filled | [Away from Home](#away-from-home), [Screen & Privacy](#screen--privacy) |
| [menu.png](mockups/menu.png) | Menu-bar menu before and after story 1 | [Information Architecture](#information-architecture) |

Each PNG has its HTML source beside it.
