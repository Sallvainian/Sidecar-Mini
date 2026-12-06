---
id: 1
type: story
title: "Open the Sidecar Mini window and change General settings"
parent: epic-mac-window
covers: [E09-REQ-01, E09-REQ-02, E09-REQ-03, E09-REQ-04, E09-REQ-05, E09-REQ-06, E09-REQ-11, E09-REQ-12, E09-REQ-13, E09-REQ-14, E09-REQ-15, E09-REQ-16, E09-REQ-17, E09-REQ-18, E09-REQ-19, E09-REQ-20, E09-REQ-21, E09-REQ-22, E09-REQ-23, E09-REQ-24, E09-REQ-25, E09-REQ-26, E09-REQ-28]
okrs: []
invariants: [INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/overview.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/general.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/other-pages.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/menu.png, _bmad-output/initiative-duobook-parity/duobook-mac-window.md, Host/HostApp.swift, Host/HostController.swift, SidecarKit/Sources/SidecarKit/Pairing.swift, Phone/PhoneApp.swift, PhoneSimTests/StandInMac.swift, DeviceCheck/run.py, DeviceCheck/probe.swift, project.yml]
after: []
refined: true
hitl: false
risk: medium
---

# Open the Sidecar Mini window and change General settings

## Description

The Mac app gets a window, opened from the menu or the Dock, with a five-page sidebar, an Overview with the ready banner and Same Wi-Fi tile, and a complete General page; Share sound moves from the menu to Screen & Privacy, and Away from Home stays a frame for epic-away-from-home. Every check is automated: SidecarKit tests, a new Mac UI test, scripted Mac checks, and the phone app in the iPhone Duo simulator connected to the real Mac app on this Mac.

## Requirements

Layout, sizes, colours and exact strings: [EXPERIENCE.md](../ux-epic-mac-window/EXPERIENCE.md) and [DESIGN.md](../ux-epic-mac-window/DESIGN.md); EXPERIENCE.md wins on conflict. Controls carry the identifiers in EXPERIENCE.md#test-identifiers.

**Opening the window**

- **E09-REQ-01 — Menu item:** The menu-bar menu shall show "Open Sidecar Mini…" as the first item under its status lines.
- **E09-REQ-01 — Open from menu:** WHEN the user chooses "Open Sidecar Mini…", the Mac app shall bring its window to the front.
- **E09-REQ-01 — First launch:** WHEN the Mac app launches for the first time ever, the Mac app shall open its window in front.
- **E09-REQ-01 — Hand launch, icon hidden:** WHEN the user launches the Mac app by hand while Show in menu bar is off, the Mac app shall open its window.
- **E09-REQ-01 — Login launch:** WHEN the Mac app launches at login, the Mac app shall keep its window closed.
- **E09-REQ-02 — Reopen:** WHEN macOS sends the reopen event (a Dock click or opening the app again), the Mac app shall bring its window forward.
- **E09-REQ-02 — One window:** WHILE the window is already open, the Mac app shall bring that window forward instead of opening a second one.
- **E09-REQ-03 — Close keeps running:** WHEN the user closes the window, the Mac app shall keep running and accepting iPhones.

**Sidebar and empty pages**

- **E09-REQ-03 — Sidebar order:** The window shall list Overview, iPhones, Away from Home, Screen & Privacy and General, in that order, in its sidebar.
- **E09-REQ-03 — Mac name:** The sidebar foot shall show the name `scutil --get ComputerName` reports.
- **E09-REQ-03 — Mac state:** The sidebar foot shall show the Mac state's words and dot from EXPERIENCE.md#mac-state.
- **E09-REQ-03 — Last page:** WHEN the window opens, the Mac app shall show the page viewed last, kept across restarts, or Overview the first time.
- **E09-REQ-03 — Away frame:** The Away from Home page shall show only its title and the line EXPERIENCE.md#away-from-home gives for story 1.
- **E09-REQ-04 — Share sound moved:** The Screen & Privacy page shall show the Share sound switch under Sharing, keeping epic-mac-sound's saved setting and behaviour.
- **E09-REQ-04 — Menu without the switch:** The menu-bar menu shall show no Share sound item.
- **E09-REQ-04 — Menu keeps the rest:** The menu-bar menu shall keep every other item it shows today.

**Overview**

- **E09-REQ-05 — Banner:** The Overview banner shall show the title, text and button EXPERIENCE.md#ready-banner gives for the current Mac state.
- **E09-REQ-05 — Accessibility line:** WHILE Accessibility is not allowed, the banner shall add the Accessibility line and its Open System Settings button.
- **E09-REQ-05 — Last failure:** IF the last connection attempt failed, THEN the Ready banner shall show that status line under its text until the next attempt.
- **E09-REQ-06 — Same Wi-Fi tile:** The Same Wi-Fi tile shall show the address `ipconfig getifaddr en0` reports, with the caption "Port 52020".
- **E09-REQ-06 — No address:** IF the Mac has no address on its main network, THEN the Same Wi-Fi tile shall show "Not on Wi-Fi" and "USB still works".
- **E09-REQ-28 — Tile order:** Overview shall order its tiles Same Wi-Fi, Away from Home, Screen Cover, iPhones, test tile, leaving no gap for unbuilt tiles.
- **E09-REQ-28 — Test tile:** WHERE the Mac app is launched with `-SidecarTestTile YES`, Overview shall show the test tile after the built tiles.

**General: This Mac**

- **E09-REQ-11 — Sleep hold:** WHILE Keep Mac awake is on, the Mac app shall hold a prevent-idle-system-sleep assertion named "Sidecar Mini: Keep Mac awake".
- **E09-REQ-11 — Display may sleep:** The Mac app shall hold no display-sleep assertion for Keep Mac awake.
- **E09-REQ-11 — Hold refused:** IF macOS refuses the sleep hold, THEN the General page shall return the switch to off and show "macOS didn't allow this. Try again."
- **E09-REQ-12 — Awake default:** The Mac app shall show Keep Mac awake off until the user turns it on.
- **E09-REQ-12 — Awake kept:** The Mac app shall keep the Keep Mac awake choice across restarts.
- **E09-REQ-13 — Login item on:** WHEN the user turns Open at login on, the Mac app shall register itself as a macOS login item.
- **E09-REQ-13 — Login item off:** WHEN the user turns Open at login off, the Mac app shall remove its macOS login item.
- **E09-REQ-14 — Reported state:** The Open at login switch shall show the state macOS reports, read when the window opens, comes forward, and every 2 s while open.
- **E09-REQ-14 — Approval needed:** IF macOS waits for approval of the login item, THEN the row shall show the waiting caption and an Open Login Items button.

**General: Where it appears**

- **E09-REQ-15 — No menu-bar icon:** WHILE Show in menu bar is off, the Mac app shall show no menu-bar icon.
- **E09-REQ-16 — Dock icon:** WHILE Show in Dock is on or Show in menu bar is off, the Mac app shall show a Dock icon.
- **E09-REQ-16 — No Dock icon:** WHILE Show in menu bar is on and Show in Dock is off, the Mac app shall show no Dock icon.
- **E09-REQ-17 — Dock locked:** WHILE Show in menu bar is off, the General page shall show Show in Dock on and greyed out, with its caption.
- **E09-REQ-17 — Dock restored:** WHEN Show in menu bar is turned back on, the Mac app shall restore the saved Show in Dock choice.
- **E09-REQ-17 — Window stays:** WHEN either switch changes, the Mac app shall keep its window open and in front.
- **E09-REQ-18 — Placement defaults:** The Mac app shall start with Show in menu bar on and Show in Dock off.
- **E09-REQ-18 — Placement kept:** The Mac app shall keep both placement choices across restarts.

**General: Permissions**

- **E09-REQ-19 — Permission rows:** The General page shall show Screen Recording and Accessibility rows, each reading "✓ Allowed" or "Not allowed".
- **E09-REQ-19 — Settings button:** WHILE a permission is not allowed, its row shall show an Open System Settings button that opens that permission's Privacy & Security pane.
- **E09-REQ-19 — Restart needed:** WHILE macOS refuses capture until the app reopens, the Screen Recording row shall read "Quit and reopen to finish" with a Quit and Reopen button.
- **E09-REQ-20 — Permission refresh:** WHEN a permission changes in System Settings, the General page shall show the new state within 2 s.
- **E09-REQ-21 — Files row:** WHERE the Mac app receives files from the iPhone, the General page shall show the Files from your iPhone row.
- **E09-REQ-21 — No files row:** WHERE the Mac app does not yet receive files, the General page shall show no Files from your iPhone row.

**General: About and Quit**

- **E09-REQ-22 — Version:** The About section shall show the version and build equal to the built app's CFBundleShortVersionString and CFBundleVersion.
- **E09-REQ-22 — Network:** The About section's Network row shall show the same text as the Same Wi-Fi tile's value.
- **E09-REQ-23 — Copy Diagnostics:** WHEN the user clicks Copy Diagnostics, the Mac app shall put the diagnostics text on the clipboard.
- **E09-REQ-23 — Line kinds:** The diagnostics text shall hold only the line kinds of EXPERIENCE.md#diagnostics-text, in that order.
- **E09-REQ-23 — Copied:** WHEN the diagnostics are copied, the button shall read "Copied ✓" for 2 s.
- **E09-REQ-23 — Log unreadable:** IF the Mac app cannot read its log, THEN the diagnostics text shall end with "Log: unavailable".
- **E09-REQ-24 — No key:** The diagnostics text shall contain no part of the Wi-Fi security key in any encoding.
- **E09-REQ-24 — No typed text:** The diagnostics text shall contain no password, typed key, dictated text or clipboard text.
- **E09-REQ-24 — No pictures:** The diagnostics text shall contain no screen pixels or pictures.
- **E09-REQ-24 — No name or address:** The diagnostics text shall leave out the Mac's name and network address.
- **E09-REQ-25 — Quit:** WHEN the user clicks Quit Sidecar Mini, the Mac app shall end its process within 2 s without asking.
- **E09-REQ-26 — Quit warning:** The Quit section shall show "Your iPhone can't connect to this Mac while Sidecar Mini is closed."

**Test launch options**

- **E09-REQ-19 — Denied option:** WHERE the Mac app is launched with `-SidecarTestPermissions denied`, the Mac app shall report Screen Recording and Accessibility as not allowed.
- **E09-REQ-19 — Restart option:** WHERE the Mac app is launched with `-SidecarTestPermissions restart`, the Mac app shall report Screen Recording as waiting for a reopen.
- **E09-REQ-19 — Options never saved:** The Mac app shall apply a test launch option only to the launch that carries it.

## Invariants & Boundaries

- Binding invariants: `INV-3` (private API: the window, sleep hold, login item and Dock rule use public macOS API only)
- Must not change: today's menu items other than Share sound (Connect to a phone, Use As, Arrange Displays…, Allow Screen Recording…, Allow Accessibility…, Disconnect, Reset Wi-Fi Security Key, Quit).
- Must not change: any message code or layout in Wire.swift; this story adds no message.
- Must not change: the Mac app accepts only its own key; the simulator connects with that key, never a second one.
- Not here: the iPhones page and tile (story 2); Away from Home and Screen Cover tiles (their epics); Check for Updates (epic-releases).

## Verification

"Mac UI test" is a new UI test target for the Mac app, run by a script with xcodebuild on this Mac; it finds controls by the identifiers in EXPERIENCE.md#test-identifiers. "Mac script" is a new script beside DeviceCheck/run.py that runs the Mac UI test and the shell measurements around it. "Local simulator check (this Mac)" is the phone app in the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe, holding the real Mac app's key through `SIDECAR_TEST_MAC_KEY`; it runs here, not on GitHub, because it needs the real Mac app and its Screen Recording permission. The Mac script saves the Mac app's settings first and restores them at the end, and reopens the app if a step closed it.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E09-REQ-01 menu | Click the menu-bar icon, then `menu-open-window` | `window-main` exists and Sidecar Mini is the front app | Mac UI test |
| E09-REQ-01 launch | Settings cleared, launch with `open`; then Show in menu bar off, quit, launch with `open` | Window open in front both times | Mac script + Mac UI test |
| E09-REQ-01 login | A launch standing in for a launch at login (builder names it in the plan) | No window opens | Mac script (stand-in, UNVERIFIED) |
| E09-REQ-02 | Window behind another app; `open` the running app (the reopen event a Dock click sends) | Same single window comes to the front; window count stays 1 | Mac script + Mac UI test (stand-in for a Dock click) |
| E09-REQ-03 sidebar | Window open | Rows `sidebar-overview` … `sidebar-general` in order; `sidebar-mac-name` equals `scutil --get ComputerName`; `sidebar-mac-state` reads Ready | Mac UI test |
| E09-REQ-03 last page | Pick General, quit, relaunch, open window | Window opens on `page-general` | Mac UI test |
| E09-REQ-03 close | ⌘W | `pgrep` still finds the app; the Mac app's log still shows it listening on 52020 | Mac script |
| E09-REQ-03 away | Click `sidebar-away` | `away-intro` with the story 1 line, nothing else on the page | Mac UI test |
| E09-REQ-04 | Open Screen & Privacy; open the menu | `privacy-share-sound` present with the saved value; flipping it changes the setting epic-mac-sound reads; no Share sound item in the menu; the other menu items present | Mac UI test |
| E09-REQ-05 Ready | App listening, no phone | `overview-banner-title` reads "Ready for your iPhone" | Mac UI test |
| E09-REQ-05 Connected | Simulator connects | Banner reads "Connected to ⟨simulator's phone name⟩"; foot reads "Connected to …" | Local simulator check (this Mac) + Mac UI test |
| E09-REQ-05 states | Launch with `-SidecarTestPermissions denied`, then `restart` | "Allow Screen Recording" with Open System Settings, plus the Accessibility line; then "Quit and reopen Sidecar Mini" with Quit and Reopen | Mac UI test |
| E09-REQ-06 | Window open | `tile-wifi-address` equals `ipconfig getifaddr en0`; `tile-wifi-port` reads Port 52020 | Mac UI test + Mac script |
| E09-REQ-06 no address | Pure rule with no address given | "Not on Wi-Fi" / "USB still works" | SidecarKit test |
| E09-REQ-28 | Launch with `-SidecarTestTile YES` | `tile-test` is the last tile, directly after `tile-wifi` with no gap | Mac UI test; tile-order rule also a SidecarKit test |
| E09-REQ-11 | Turn `general-keep-awake` on, then off | On: `pmset -g assertions` lists "Sidecar Mini: Keep Mac awake" as PreventUserIdleSystemSleep and no display-sleep assertion from Sidecar Mini; off: none | Mac script |
| E09-REQ-12 | Fresh settings; turn on; quit; relaunch | Off at first; on after relaunch, and the assertion is back | Mac script + Mac UI test; defaults also a SidecarKit test |
| E09-REQ-13 | Turn `general-open-at-login` on, then off | `sudo sfltool dumpbtm` lists Sidecar Mini enabled, then not | Mac script |
| E09-REQ-14 | With it on, the Mac UI test turns it off in System Settings › General › Login Items | `general-open-at-login` reads off within 2 s | Mac UI test driving System Settings |
| E09-REQ-15/16/17 | Turn `general-menu-bar` off; then on | Off: no status item for the app; `lsappinfo info` reports a Foreground app; `general-dock` on and disabled; window still in front. On: saved Dock choice back | Mac UI test + Mac script; the icon rule table also a SidecarKit test |
| E09-REQ-18 | Fresh settings; change both; relaunch | Menu bar on, Dock off at first; the changed values after relaunch | Mac UI test; defaults also a SidecarKit test |
| E09-REQ-19 allowed | Simulator connected | Both rows read "✓ Allowed" while the simulator's screenshot of the picture is not one flat colour and an AXe tap at an exact point (`axe tap -x … -y … --udid …`) moves the Mac pointer onto the matching point of the phone's display, read by probe.swift | Local simulator check (this Mac) + Mac UI test (stand-in for macOS's own answer) |
| E09-REQ-19 not allowed | Launch with `-SidecarTestPermissions denied`; click `perm-screen-recording-open` | Both rows "Not allowed" with buttons; System Settings becomes the front app | Mac UI test |
| E09-REQ-19 restart | Launch with `-SidecarTestPermissions restart` | Row reads "Quit and reopen to finish" with `perm-screen-recording-reopen` | Mac UI test |
| E09-REQ-20 | A test permission reader changes its answer under a test clock | The shown state changes within 2 s | SidecarKit test |
| E09-REQ-21 | Files feature absent; present (if epic-more-menu shipped first) | No `perm-files` row; or the row shows with its state | Mac UI test |
| E09-REQ-22 | Window open | `about-version` equals the built Info.plist's two version keys (`defaults read`); `about-network` equals `tile-wifi-address` | Mac UI test + Mac script |
| E09-REQ-23 | Click `about-copy-diagnostics` | Button reads "Copied ✓"; `pbpaste` holds every line kind in order and every line matches one kind; app line equals the built version; macOS line matches `sw_vers` | Mac UI test + Mac script |
| E09-REQ-23 log | Pure builder with no log | Text ends with "Log: unavailable" | SidecarKit test |
| E09-REQ-24 | Builder given a planted key, password, typed text, clipboard text, screen bytes, Mac name and address | None of them appears, in plain, base64 or hex form | SidecarKit test |
| E09-REQ-24 live | Live `pbpaste` text | Contains neither `scutil --get ComputerName` nor the `ipconfig getifaddr en0` address | Mac script |
| E09-REQ-25/26 | Read `general-quit-warning`; click `general-quit` | Warning text exact; `pgrep` finds no process within 2 s; script reopens the app | Mac UI test + Mac script |
| INV-3 | Build | No new private symbol declared in Host/CGVirtualDisplay.h or elsewhere | Review of the diff |

Verify: `cd SidecarKit && swift test` passes, the Mac script prints a pass for every row above on this Mac, and the Mac app's settings and login item are back to what they were before the run.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md#window-and-sidebar, #overview, #screen--privacy, #away-from-home, #general, #diagnostics-text, #state-patterns, #test-identifiers, #checks
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/overview.png, general.png, other-pages.png, menu.png
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Notes (no person; no real iPhone; `SIDECAR_TEST_MAC_KEY`; AXe)

## Notes

- Decision (2026-12-05): Refined from the final UX design (ux-epic-mac-window, EXPERIENCE.md wins on conflict) and the initiative's Decisions: no person, no real iPhone, the simulator holds the real Mac app's key through `SIDECAR_TEST_MAC_KEY`, exact-point taps with AXe.
- Decision (2026-12-05, user via the UX pass): the window opens on the first launch ever and on a hand launch while Show in menu bar is off, never at login.
- Files to touch (kept here at the coordinator's request; the build plan decides details): Host/HostApp.swift (window scene, menu item, reopen and launch handling, Dock and menu-bar switching); Host/HostController.swift (Mac state, permissions every 1 s, sleep hold, login item, diagnostics); new Host files for the window and its pages; new SidecarKit files with tests for the pure rules (icon rule, defaults, tile order, permission refresh timing, diagnostics text); project.yml (new Mac UI test target and its scheme; run `xcodegen generate`); a new Mac UI test folder; a new Mac script beside DeviceCheck/run.py; a local-only test for the simulator side (in PhoneSimTests, skipped on GitHub).
- Assumption: the Mac app gives the check its own key through a test-only launch option that writes the key as JSON to a file the script names (owner-only, deleted after the run); if an earlier story already added such an export, this story reuses it.
- Assumption: the simulator side is a local-only test that GitHub skips because no real Mac app runs there.
- Assumption: the Mac script lives beside DeviceCheck/run.py and reuses its helpers.
- UNVERIFIED: that a Mac UI test can open the menu-bar menu and find `menu-open-window` by identifier (it may need the item's title).
- UNVERIFIED: a scripted stand-in for a launch at login; the builder names it in the plan and says what it does not prove.
- UNVERIFIED: that the phone app in the simulator connects to the real Mac app on the same Mac (initiative Notes); this story proves it if no earlier story has.
- Not tested for real: a permission switched off and back on in System Settings, because granting it back needs a person; E09-REQ-20 is proven by the SidecarKit test with a test clock, and the not-allowed rows by `-SidecarTestPermissions`.
- Fragile: the Login Items step drives System Settings, which a macOS update can rearrange.
- The Mac UI test quits and reopens Sidecar Mini; run it when nothing streams to the user's phone. Running Mac UI tests unattended needs macOS's test automation mode turned on once (`sudo automationmodetool enable-automationmode-without-authentication`); the build agent does that.
