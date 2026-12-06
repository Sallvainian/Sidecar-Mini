---
id: 2
type: story
title: "See the iPhones that have connected and remove one from the list"
parent: epic-mac-window
covers: [E09-REQ-07, E09-REQ-08, E09-REQ-09, E09-REQ-10, E09-REQ-27]
okrs: []
invariants: [INV-1, INV-2]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/iphones.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/overview.png, _bmad-output/initiative-duobook-parity/duobook-mac-window.md, Host/HostApp.swift, Host/HostController.swift, SidecarKit/Sources/SidecarKit/Wire.swift, Phone/PhoneApp.swift, PhoneSimTests/StandInMac.swift, DeviceCheck/run.py, project.yml]
after: [1]
refined: true
hitl: false
risk: low
---

# See the iPhones that have connected and remove one from the list

## Description

The iPhones page lists each iPhone that has connected, with its first and last connected times, and Remove takes one off the list while saying it does not stop that iPhone connecting; Overview gains the iPhones tile. Every check is automated: SidecarKit tests, the Mac UI test from story 1, and two iPhone Duo simulators on this Mac connected to the real Mac app.

## Requirements

Layout and exact strings: [EXPERIENCE.md#iphones](../ux-epic-mac-window/EXPERIENCE.md#iphones) and [mockups/iphones.png](../ux-epic-mac-window/mockups/iphones.png); EXPERIENCE.md wins on conflict. Controls carry the identifiers in EXPERIENCE.md#test-identifiers.

**The list**

- **E09-REQ-08 — Added on streaming:** WHEN a session with an iPhone starts streaming, the Mac app shall add that iPhone to the list under the name it reports.
- **E09-REQ-08 — Refused not added:** IF the Mac app refuses an iPhone, THEN the Mac app shall leave the list unchanged.
- **E09-REQ-08 — Known name:** WHEN a listed name starts a new session, the Mac app shall update only that row's last connected time.
- **E09-REQ-08 — Same name, one row:** The Mac app shall show two iPhones that report the same name as one row.
- **E09-REQ-08 — Intro:** The iPhones page shall start with the line "iPhones that have connected to this Mac."
- **E09-REQ-08 — Row:** Each row shall show the reported name, "First connected ⟨date⟩ · Last connected ⟨date and time⟩", and a Remove… button.
- **E09-REQ-08 — Connected now:** WHILE an iPhone streams, its row shall show "Connected now" in green in place of its last connected time.
- **E09-REQ-08 — Order:** The iPhones page shall sort rows by last connected time, newest first.
- **E09-REQ-08 — Dates:** The iPhones page shall format dates in the Mac's language and region, using "Today at" and "Yesterday at" for recent times.
- **E09-REQ-08 — Kept:** The Mac app shall keep the list across restarts.
- **E09-REQ-08 — Empty:** IF no iPhone has connected, THEN the iPhones page shall show the empty-list text from EXPERIENCE.md#state-patterns.

**Remove**

- **E09-REQ-09 — Ask first:** WHEN the user clicks Remove… on a row, the Mac app shall show the confirmation from EXPERIENCE.md#remove for that name.
- **E09-REQ-09 — Remove:** WHEN the user confirms Remove, the Mac app shall take that row off the list.
- **E09-REQ-09 — Cancel:** IF the user cancels the confirmation, THEN the Mac app shall leave the list unchanged.
- **E09-REQ-09 — Streaming iPhone:** WHEN the user removes the iPhone streaming now, the Mac app shall keep its session running.
- **E09-REQ-09 — Comes back:** WHEN a removed iPhone's next session starts streaming, the Mac app shall add it to the list again.
- **E09-REQ-27 — Remove notice:** The iPhones page shall always show the Remove notice from EXPERIENCE.md#iphones under the list.
- **E09-REQ-10 — How to add:** The iPhones page shall show the "Add another iPhone" section with the text from EXPERIENCE.md#iphones.

**iPhones tile**

- **E09-REQ-07 — Count:** The iPhones tile shall show the number of rows on the iPhones page.
- **E09-REQ-07 — Caption:** The iPhones tile shall show "iPhone has connected" for 1, "iPhones have connected" for more, and "None yet" for 0.
- **E09-REQ-07 — Place:** Overview shall place the iPhones tile in its slot of the fixed tile order from story 1.
- **E09-REQ-07 — Opens page:** WHEN the user clicks the iPhones tile, or presses Space or Return on it, the Mac app shall show the iPhones page.

## Invariants & Boundaries

- Binding invariants: `INV-1` (wire compatibility), `INV-2` (version gate)
- Must not change: the hello message; the list comes from the device name it already carries, with no new message code and Wire.protocolVersion unchanged.
- Must not change: who can connect. Remove changes only the list; the shared key and the Mac's acceptance of iPhones stay as they are.
- Not here: per-iPhone pairing (epic non-goal).

## Verification

"Mac UI test" and "Mac script" are the ones story 1 adds. "Local simulator check" is the phone app in iPhone Duo simulators on this Mac, connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe, each holding the real Mac app's key through `SIDECAR_TEST_MAC_KEY`; it runs here, not on GitHub. Two simulators stand in for two iPhones: "iPhone Duo" and a clone named "Test iPhone". Before launch the script sets each one's phone name in the phone app's saved name setting, so the names differ whatever iOS reports. The Mac script saves the iPhones list first and restores it at the end.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E09-REQ-08 rules | New name; known name; same name twice; refused session; Remove; removed name connects again | Adds a row with both times; updates last connected only; one row; no change; row gone; row back | SidecarKit test |
| E09-REQ-08 order, dates | Fixed clock and fixed language and region | Newest first; "Today at 14:02", "Yesterday at 09:10", full date beyond | SidecarKit test |
| E09-REQ-08 empty | Script clears the list; open the iPhones page | `iphones-empty` text; `tile-iphones-count` reads 0 with "None yet"; notice and add section still shown | Mac UI test |
| E09-REQ-08 live | "iPhone Duo" connects and streams, disconnects; "Test iPhone" connects and streams | Rows `iphone-row-iPhone Duo` and `iphone-row-Test iPhone`, Test iPhone first with "Connected now"; first-connected dates equal today | Local simulator check + Mac UI test |
| E09-REQ-08 kept | Quit and relaunch the Mac app | Both rows still there with the same first-connected dates | Mac script + Mac UI test |
| E09-REQ-07 | Two rows; click `tile-iphones` | Tile reads 2, "iPhones have connected"; `page-iphones` shows | Mac UI test |
| E09-REQ-09 cancel | Click `iphone-remove-iPhone Duo`, then `iphones-remove-cancel` | Confirmation shows the name; both rows stay | Mac UI test |
| E09-REQ-09 remove | Click `iphone-remove-iPhone Duo`, then `iphones-remove-confirm` | One row left; tile reads 1, "iPhone has connected" | Mac UI test |
| E09-REQ-09 streaming | Remove "Test iPhone" while it streams | Row gone; the Mac app's log keeps reporting frames sent to it | Local simulator check + Mac script |
| E09-REQ-09 returns | "iPhone Duo" connects again | Mac log shows it streaming; its row is back | Local simulator check + Mac UI test |
| E09-REQ-27, E09-REQ-10 | iPhones page with rows and empty | `iphones-remove-notice` and `iphones-how-to-add` read the exact strings | Mac UI test |
| INV-1, INV-2 | `git diff` of the change | No existing message code or layout in Wire.swift changed; Wire.protocolVersion unchanged; `swift test` message tests pass | Review of the diff + SidecarKit test |

Verify: `cd SidecarKit && swift test` passes, and the Mac script with the two simulators prints a pass for every row above on this Mac, then restores the saved iPhones list.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md#iphones, #list-rules, #remove, #tiles, #state-patterns, #test-identifiers, #checks
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/iphones.png, overview.png
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Notes (no person; no real iPhone; `SIDECAR_TEST_MAC_KEY`)

## Notes

- Decision (2026-12-05): Refined from the final UX design (ux-epic-mac-window, EXPERIENCE.md wins on conflict) and the initiative's Decisions: no person, no real iPhone, simulators hold the real Mac app's key through `SIDECAR_TEST_MAC_KEY`.
- Decision (2026-12-05, user via the UX pass): removing the iPhone that streams now is allowed; its session continues and it returns at its next session.
- Decision (2026-12-05): two simulators with different names stand in for two iPhones (EXPERIENCE.md#checks), replacing the earlier renaming of one phone.
- Files to touch (kept here at the coordinator's request; the build plan decides details): Host/HostController.swift (record an iPhone when its session starts streaming); a new Host file for the iPhones page and the tile; a new SidecarKit file with tests for the list rules, order, dates and tile caption; the Mac UI test folder and Mac script from story 1; the local-only simulator test from story 1.
- Assumption: a removed iPhone that returns comes back as a new row, its first connected time being that session.
- Assumption: the list is saved in the Mac app's own settings, so the Mac script can save and restore it around the run.
- Assumption: the script sets each simulator's phone name through the phone app's saved name setting before launch; UNVERIFIED that iOS in the simulator reports distinct device names on its own.
- UNVERIFIED: that two simulators can connect in turn to the real Mac app on the same Mac; story 1 proves one simulator connects.
