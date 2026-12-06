---
type: epic
title: "The Mac app has a window with Overview, iPhones and General"
parent: "initiative-duobook-parity"
covers: ["CAP-9"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-mac-sound"]
refined: true
risk: medium
---

# The Mac app has a window with Overview, iPhones and General

## Description

A window with a sidebar like DuoBook's (duobook-mac-window.md): Overview, iPhones (the iPhones that have connected, with Remove taking one off the list), and General with Keep Mac awake, Open at login, Show in menu bar, Show in Dock, Permissions, About with Copy Diagnostics, and Quit; it takes over the switches earlier epics put in the menu, and adds empty Screen & Privacy and Away from Home pages that epic-screen-privacy and epic-away-from-home fill.

## Outcome

The user manages Sidecar Mini on the Mac from a window instead of only a menu.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

- **E09-REQ-01 — Open from the menu:** WHEN the user chooses "Open Sidecar Mini…" in the menu-bar menu, the Mac app shall bring its window to the front.
- **E09-REQ-02 — Open from the Dock:** WHEN the user clicks the Mac app's Dock icon, the Mac app shall bring its window to the front.
- **E09-REQ-03 — Sidebar:** The window shall list Overview, iPhones, Away from Home, Screen & Privacy and General in a sidebar, with the Mac's name and state at its foot.
- **E09-REQ-04 — Menu switches move:** The Mac app shall show each switch earlier epics put in the menu-bar menu on its window page, Share sound on Screen & Privacy.
- **E09-REQ-05 — Ready banner:** The Overview page shall show whether the Mac is ready for an iPhone, with the Mac's name and how to connect.
- **E09-REQ-06 — Same Wi-Fi tile:** The Overview page shall show a Same Wi-Fi tile with the Mac's network address and port.
- **E09-REQ-07 — iPhones tile:** The Overview page shall show an iPhones tile with the number of iPhones on the iPhones page, and open that page when clicked.
- **E09-REQ-08 — iPhones list:** The iPhones page shall list each iPhone that has connected, with its name, the date it first connected and when it last connected.
- **E09-REQ-09 — Remove an iPhone:** WHEN the user confirms Remove for an iPhone, the Mac app shall take that iPhone off the iPhones list.
- **E09-REQ-10 — How to add:** The iPhones page shall say that another iPhone is added by signing it into the same Apple Account with iCloud Keychain on.
- **E09-REQ-11 — Keep Mac awake:** WHILE Keep Mac awake is on, the Mac app shall stop the Mac sleeping when idle, while the display may still turn off.
- **E09-REQ-12 — Awake default:** The Mac app shall keep Keep Mac awake off until the user turns it on, and keep the choice across restarts.
- **E09-REQ-13 — Open at login:** WHILE Open at login is on, the Mac app shall start when the user logs in.
- **E09-REQ-14 — Login state:** The Open at login switch shall show the state macOS reports, including a change made in System Settings.
- **E09-REQ-15 — Menu bar icon:** WHILE Show in menu bar is off, the Mac app shall show no menu-bar icon.
- **E09-REQ-16 — Dock icon:** WHILE Show in Dock is on or Show in menu bar is off, the Mac app shall show a Dock icon.
- **E09-REQ-17 — Dock stays:** WHILE Show in menu bar is off, the General page shall show Show in Dock as on and unchangeable.
- **E09-REQ-18 — Placement defaults:** The Mac app shall start with Show in menu bar on and Show in Dock off, and keep both choices across restarts.
- **E09-REQ-19 — Permissions:** The General page shall show Screen Recording and Accessibility as allowed or not, each with a button to its System Settings pane when not allowed.
- **E09-REQ-20 — Permission refresh:** WHEN a permission changes in System Settings, the General page shall show the new state within 2 seconds.
- **E09-REQ-21 — Files permission:** WHERE the Mac app receives files from the iPhone, the General page shall show whether it may save to Downloads.
- **E09-REQ-22 — About:** The General page shall show the app version and the Mac's network address.
- **E09-REQ-23 — Copy Diagnostics:** WHEN the user clicks Copy Diagnostics, the Mac app shall put the app and macOS versions, permissions, session, displays and recent log on the clipboard.
- **E09-REQ-24 — No secrets:** The diagnostics text shall contain no Wi-Fi security key, password or screen contents.
- **E09-REQ-25 — Quit:** WHEN the user clicks Quit Sidecar Mini on the General page, the Mac app shall quit.
- **E09-REQ-26 — Quit warning:** The General page shall say beside Quit that the iPhone cannot connect while the Mac app is closed.
- **E09-REQ-27 — Remove notice:** The iPhones page shall say that Remove takes an iPhone off the list and does not stop it connecting.
- **E09-REQ-28 — Tiles from later epics:** The Overview page shall show the tiles later epics add beside its own tiles.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | The window opens from the menu or Dock with its sidebar; Overview shows the ready banner and Same Wi-Fi tile; General is complete; menu switches move in | E09-REQ-01, E09-REQ-02, E09-REQ-03, E09-REQ-04, E09-REQ-05, E09-REQ-06, E09-REQ-11, E09-REQ-12, E09-REQ-13, E09-REQ-14, E09-REQ-15, E09-REQ-16, E09-REQ-17, E09-REQ-18, E09-REQ-19, E09-REQ-20, E09-REQ-21, E09-REQ-22, E09-REQ-23, E09-REQ-24, E09-REQ-25, E09-REQ-26, E09-REQ-28 | INV-3 | — |
| **S2** | The iPhones page lists the iPhones that have connected and Remove takes one off the list; Overview gains the iPhones tile | E09-REQ-07, E09-REQ-08, E09-REQ-09, E09-REQ-10, E09-REQ-27 | INV-1, INV-2 | — |

## Done when

- Overview, iPhones and General show the items duobook-mac-window.md lists for them, with working controls, except the tiles and rows later epics add.
- Overview shows the ready banner and the Same Wi-Fi and iPhones tiles, and a tile added by a later epic appears beside them.
- Removing an iPhone takes it off the list, and the page says this does not stop it connecting.
- Copy Diagnostics puts a summary on the clipboard with no passwords or screen contents.
- The Share sound switch appears under Screen & Privacy.

## Boundaries

- Non-goal: Check for Updates, owned by epic-releases.
- Non-goal: router forwarding, relay server and iCloud lookup from DuoBook's window (initiative Boundaries).
- Non-goal: pairing each iPhone so Remove blocks one phone (user, 2026-12-05); a possible future epic.
- Touch point: Away from Home tile on Overview; owner: epic-away-from-home.
- Touch point: Screen Cover tile on Overview; owner: epic-screen-privacy.
- Touch point: "Files from your iPhone" permission row on General; owner: whichever of epic-more-menu and this epic is built second.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-9) and Notes
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md

## Notes

- Decision (2026-12-05): No pairing (option A). The iPhones page lists iPhones that have connected; Remove only takes one off the list and says so, because one shared key per Mac reaches every iPhone on the Apple Account (Pairing.swift). Per-iPhone pairing is a non-goal; the user may revisit.
- Decision (2026-12-05): The epic keeps waiting on epic-mac-sound; the user left the order because the build loop handles it.
- Decision (2026-12-05): Each later epic adds its own Overview tile; this epic gives them a place beside its own tiles (E09-REQ-28).
- Decision (2026-12-05): Whichever of epic-more-menu and this epic is built second adds the "Files from your iPhone" permission row.
- Decision (2026-12-05): Two stories, with General inside story 1; story 2 waits on story 1 because the iPhones tile sits on story 1's Overview.
- Decision (2026-12-05): A UX design pass for the window (Sally, ux-epic) comes before the stories are detailed.
- Decision (2026-12-05): Today's menu items (Connect to a phone, Use As, Arrange Displays…, Disconnect, Reset Wi-Fi Security Key, Quit) stay in the menu; the menu gains "Open Sidecar Mini…".
- Decision (2026-12-05): Keep Mac awake behaves as DuoBook's: idle sleep is stopped, the display still turns off, and closing the lid still sleeps the Mac.
- Decision (2026-12-05): The Away from Home and Screen & Privacy pages exist from story 1 and hold only what their own epics, or switches moved from the menu, put there.
- Decision (2026-12-05): Copy Diagnostics lists the same kinds of lines as DuoBook's (app and macOS versions, permissions, session, displays, recent log).
- Assumption: The Mac tells iPhones apart by the name each reports (ScreenInfo.deviceName), so two iPhones with the same name share one entry.
- Assumption: A removed iPhone returns to the list the next time it connects.
- Decision (2026-12-05): Both stories are hitl = false and proven by automated checks only, per the initiative's Notes line "No story needs a person" (user). Each Verify uses SidecarKit tests, a new Mac UI test target run by script on the real Mac, scripted Mac checks (pmset, sfltool, lsappinfo, pbpaste, pgrep) and DeviceCheck/run.py with PhoneUITests. Stand-ins, said plainly: reopening the running app with `open` stands in for a Dock click; renaming the one real iPhone stands in for a second iPhone; allowed permission rows are checked against capture and clicks working, and not-allowed rows under a test launch option, because granting a permission back needs a person.
- Decision (2026-12-05): No check uses the real iPhone, per the initiative's Notes line "no check uses the real iPhone" (user; replaces the cable Decision). The phone side of both stories runs in the iPhone Duo simulator on this Mac, connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe, on this Mac rather than GitHub; the Mac-side scripts stay. Renaming the simulator phone now stands in for a second iPhone. Neither story used the USB cable, the cable-ignoring setting, the microphone, speaker or hinge, so nothing is dropped. UNVERIFIED that the simulator app can connect to the real Mac app; the first story that needs it proves it.
- Decision (2026-12-05): No test uses the user's Mac, per the initiative's Notes line "no test uses the user's Mac" (user; replaces the local simulator check and every scripted check on the Mac). Both stories lose every Mac UI test, Mac script and simulator-to-real-Mac row. The window's decision logic moves into SidecarKit so `swift test` proves it; the Mac compile check proves the app builds; what only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false.
