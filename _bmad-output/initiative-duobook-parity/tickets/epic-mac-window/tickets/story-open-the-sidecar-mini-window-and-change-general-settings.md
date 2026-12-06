---
id: 1
type: story
title: "Open the Sidecar Mini window and change General settings"
parent: epic-mac-window
covers: [E09-REQ-01, E09-REQ-02, E09-REQ-03, E09-REQ-04, E09-REQ-05, E09-REQ-06, E09-REQ-11, E09-REQ-12, E09-REQ-13, E09-REQ-14, E09-REQ-15, E09-REQ-16, E09-REQ-17, E09-REQ-18, E09-REQ-19, E09-REQ-20, E09-REQ-21, E09-REQ-22, E09-REQ-23, E09-REQ-24, E09-REQ-25, E09-REQ-26, E09-REQ-28]
okrs: []
invariants: [INV-3]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/overview.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/general.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/other-pages.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/menu.png, _bmad-output/initiative-duobook-parity/duobook-mac-window.md, Host/HostApp.swift, Host/HostController.swift, SidecarKit/Sources/SidecarKit/Pairing.swift, SidecarKit/Package.swift, project.yml]
after: []
refined: true
hitl: false
risk: medium
---

# Open the Sidecar Mini window and change General settings

## Description

The Mac app gets a window, opened from the menu or the Dock, with a five-page sidebar, an Overview with the ready banner and Same Wi-Fi tile, and a complete General page; Share sound moves from the menu to Screen & Privacy, and Away from Home stays a frame for epic-away-from-home. Its decision logic lives in SidecarKit and is proven by `swift test`; the Mac compile check proves the app builds; nothing is tested on the user's Mac.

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
- Not here: the iPhones page and tile (story 2); Away from Home and Screen Cover tiles (their epics); Check for Updates (epic-releases).

## Verification

Only logic tests and compile checks; no test drives the Mac app or touches the user's Mac. To make that possible, the window's decisions live in SidecarKit as plain rules the Mac app calls, each taking its inputs (saved settings, permission answers, the network address list, a clock, the sleep-hold and login-item services) from the caller, so tests hand in stand-ins. The Mac app's own code only shows what those rules return.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E09-REQ-01 launch rule | First launch ever; hand launch with Show in menu bar off; hand launch with it on; launch at login | Open; open; closed; closed | SidecarKit test |
| E09-REQ-03 pages | Sidebar rule | Overview, iPhones, Away from Home, Screen & Privacy, General, in that order | SidecarKit test |
| E09-REQ-03 last page | Empty settings store; store after General is picked, read by a new instance | Overview; General | SidecarKit test |
| E09-REQ-03 Mac state | Listening with capture working; handshake; streaming to "iPhone Duo"; capture not allowed; allowed but refused until reopen; listening failed | Ready; Connecting…; Connected to iPhone Duo; Needs permission; Needs restart; Not ready, each with its dot colour | SidecarKit test |
| E09-REQ-05 banner | Each Mac state; Accessibility off; last attempt failed, then a new attempt | Title, text and button exactly as EXPERIENCE.md#ready-banner; Accessibility line added; failure line shown, then gone | SidecarKit test |
| E09-REQ-06, E09-REQ-22 address | Interface list with an IPv4 address on en0; list with none | Tile "192.168.1.20" / "Port 52020" and the same Network text; "Not on Wi-Fi" / "USB still works" | SidecarKit test |
| E09-REQ-28 tile order | Built tiles in any mix, test option on or off | Fixed order, unbuilt tiles left out with no gap, test tile last only when on | SidecarKit test |
| E09-REQ-04 Share sound | Flip the page's Share sound value in a test settings store | Writes the same setting epic-mac-sound reads; starts on | SidecarKit test |
| E09-REQ-11 sleep hold | Stand-in power service: switch on, off, on at launch with saved on, service refuses | One idle-system-sleep hold named "Sidecar Mini: Keep Mac awake" and no display-sleep hold; released; held at launch; switch back off with the refusal caption | SidecarKit test |
| E09-REQ-12, E09-REQ-18 defaults | Empty store; store with changed values, read by a new instance | Keep Mac awake off, menu bar on, Dock off; the changed values | SidecarKit test |
| E09-REQ-13, E09-REQ-14 login item | Stand-in login service: on, off; it reports enabled, not registered, waiting for approval; test clock steps 2 s | Register; unregister; switch on; off; off with the waiting caption and Open Login Items; re-read every 2 s | SidecarKit test |
| E09-REQ-15/16/17 icons | All four switch combinations; menu bar back on | Icon table of EXPERIENCE.md#where-it-appears, with Show in Dock on and locked while the menu bar is off; saved Dock choice restored | SidecarKit test |
| E09-REQ-19 rows | Allowed; not allowed; allowed but refused until reopen | "✓ Allowed"; "Not allowed" with Open System Settings and its pane; "Quit and reopen to finish" with Quit and Reopen | SidecarKit test |
| E09-REQ-19 test options | Launch arguments `-SidecarTestPermissions denied`, `restart`, `-SidecarTestTile YES`, none | Both not allowed; restart; test tile on; normal; the settings store is never written | SidecarKit test |
| E09-REQ-20 refresh | Stand-in permission reader changes its answer; test clock | New state shown within 2 s (checked every 1 s) | SidecarKit test |
| E09-REQ-21 files row | Files feature present or absent | Row present or absent | SidecarKit test |
| E09-REQ-22 version | Bundle values "0.1.0" and "12" | "0.1.0 (12)" | SidecarKit test |
| E09-REQ-23 diagnostics | Builder with app, macOS, permissions, session, displays and log lines; log unreadable; test clock after copying | Lines in the kinds and order of EXPERIENCE.md#diagnostics-text, each matching one kind; ends with "Log: unavailable"; button reads "Copied ✓" for 2 s | SidecarKit test |
| E09-REQ-24 no secrets | Builder given a planted key, password, typed text, clipboard text, screen bytes, Mac name and address | None appears in plain, base64 or hex form | SidecarKit test |
| E09-REQ-26 warning | Quit section text | Exact string from EXPERIENCE.md#quit | SidecarKit test |
| INV-3, build | `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` (signed; never with CODE_SIGNING_ALLOWED=NO) and the phone compile check | Both succeed; the diff declares no new private symbol | Compile checks + review of the diff |

Verify: `cd SidecarKit && swift test` passes with the tests above, and both compile checks succeed.

### Untested: the user tries this himself

These need the real Mac app on the user's Mac, which no test may use:

- "Open Sidecar Mini…" in the menu-bar menu opens the window in front; the menu no longer shows Share sound and keeps its other items.
- Clicking the Dock icon, or opening the app again, brings the one window forward; closing it leaves the app running.
- The window opens by itself on the first launch and on a hand launch with the menu-bar icon off, and not at login.
- The window, sidebar, banner and tiles look like the mockups, in Light and Dark.
- Keep Mac awake really stops idle sleep while the display still turns off.
- Open at login really starts the app at login, and a change in System Settings › Login Items shows on the switch.
- The menu-bar and Dock icons really appear and disappear with the switches.
- The permission rows match what System Settings shows, and their buttons open the right pane.
- Copy Diagnostics really fills the clipboard.
- Quit Sidecar Mini really closes the app.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md#window-and-sidebar, #overview, #screen--privacy, #away-from-home, #general, #diagnostics-text, #state-patterns, #test-identifiers, #checks
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/overview.png, general.png, other-pages.png, menu.png
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Notes (no person; no test uses the user's Mac)

## Notes

- Decision (2026-12-05): Refined from the final UX design (ux-epic-mac-window, EXPERIENCE.md wins on conflict) and the initiative's Decisions.
- Decision (2026-12-05, user via the UX pass): the window opens on the first launch ever and on a hand launch while Show in menu bar is off, never at login.
- Decision (2026-12-05): No test uses the user's Mac, per the initiative's Notes line "no test uses the user's Mac" (user; replaces the local simulator check and every scripted check on the Mac). Every Mac UI test, Mac script and simulator-to-real-Mac row is deleted. The window's decision logic moves into SidecarKit so `swift test` proves it; the Mac compile check proves the app builds; what only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false.
- Files to touch (kept here at the coordinator's request; the build plan decides details): new SidecarKit files holding the window's rules (launch rule, pages and last page, Mac state, banner, tiles and address, icon rule, settings defaults, sleep-hold and login-item controllers behind replaceable services, permission refresh, test launch options, version text, diagnostics text) with their tests; Host/HostApp.swift (window scene, menu item, reopen and launch handling, Dock and menu-bar switching); Host/HostController.swift (feeding the rules and acting on them); new Host files for the window and its pages; run `xcodegen generate` after adding Host files.
- Assumption: the test launch options stay, as EXPERIENCE.md#test-launch-options defines them, though no test on the Mac uses them now; the user can use them to see the not-allowed and restart states.
- Moved into SidecarKit so it can be tested: every decision listed in Files to touch. Only the calls to macOS (window, menu, Dock, sleep hold, login item, permission questions, clipboard, quit) stay in Host/, untested.
