---
id: 2
type: story
title: "See the iPhones that have connected and remove one from the list"
parent: epic-mac-window
covers: [E09-REQ-07, E09-REQ-08, E09-REQ-09, E09-REQ-10, E09-REQ-27]
okrs: []
invariants: [INV-1, INV-2]
context: [_bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/iphones.png, _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/overview.png, _bmad-output/initiative-duobook-parity/duobook-mac-window.md, Host/HostApp.swift, Host/HostController.swift, SidecarKit/Sources/SidecarKit/Wire.swift, SidecarKit/Package.swift, Phone/PhoneApp.swift, PhoneSimTests/StandInMac.swift, PhoneSimTests/SimulatorCheckUITests.swift]
after: [1]
refined: true
hitl: false
risk: low
---

# See the iPhones that have connected and remove one from the list

## Description

The iPhones page lists each iPhone that has connected, with its first and last connected times, and Remove takes one off the list while saying it does not stop that iPhone connecting; Overview gains the iPhones tile. The list's rules live in SidecarKit and are proven by `swift test`; nothing is tested on the user's Mac.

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

Only logic tests, compile checks and the GitHub simulator check; no test drives the Mac app or touches the user's Mac. The list, its order, dates, tile and Remove flow live in SidecarKit as plain rules the Mac app calls, taking a settings store and a clock from the caller, so tests hand in stand-ins.

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E09-REQ-08 rules | New name starts streaming; known name; same name from two iPhones; refused iPhone | Row added with both times; only last connected updated; one row; list unchanged | SidecarKit test |
| E09-REQ-08 row text | Fixed clock and fixed language and region; one row streaming | "First connected 3 Dec 2026 · Last connected Today at 14:02"; "Yesterday at 09:10"; full date beyond; "Connected now" for the streaming row | SidecarKit test |
| E09-REQ-08 order | Three rows with different last connected times | Newest first | SidecarKit test |
| E09-REQ-08 kept | List saved to a test store, read by a new instance | Same rows and times | SidecarKit test |
| E09-REQ-08 empty | Empty list | Empty-list text of EXPERIENCE.md#state-patterns; notice and add section still present | SidecarKit test |
| E09-REQ-08 name sent | GitHub simulator check: the phone app with a saved name connects to the stand-in Mac | The stand-in Mac receives that name in the phone's hello, the name the Mac lists | GitHub simulator check |
| E09-REQ-09 flow | Ask to remove "iPhone Duo", then cancel; ask again, then confirm | Confirmation title and text for that name; list unchanged; row gone | SidecarKit test |
| E09-REQ-09 streaming | Remove the row of the iPhone streaming now, with a stand-in session | Row gone; the stand-in session receives no call | SidecarKit test |
| E09-REQ-09 returns | Removed name starts streaming again | Row back, first connected that session | SidecarKit test |
| E09-REQ-07 tile | 0, 1 and 2 rows; tile chosen | "0" / "None yet", "1" / "iPhone has connected", "2" / "iPhones have connected"; the selected page becomes iPhones | SidecarKit test |
| E09-REQ-27, E09-REQ-10 | Page text | Remove notice and "Add another iPhone" text exactly as EXPERIENCE.md#iphones | SidecarKit test |
| INV-1, INV-2 | Message tests and the diff | WireTests pass; no existing message code or layout changed; Wire.protocolVersion unchanged | SidecarKit test + review of the diff |
| Build | Mac compile check (signed; never with CODE_SIGNING_ALLOWED=NO) and phone compile check | Both succeed | Compile checks |

Verify: `cd SidecarKit && swift test` passes with the tests above, both compile checks succeed, and the GitHub simulator check passes with the name-sent step.

### Untested: the user tries this himself

These need the real Mac app on the user's Mac, which no test may use:

- After an iPhone connects, it appears on the iPhones page with its times, and "Connected now" while it streams.
- The page looks like the mockup, including the empty list.
- Remove… shows the confirmation; Cancel keeps the row; Remove takes it off and the tile count drops.
- Removing the iPhone that streams now does not cut it off, and it comes back the next time it connects.
- Clicking the iPhones tile opens the iPhones page.
- The list is still there after the Mac app restarts.

## References

- parent — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/epic-mac-window.md, section Requirements
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/EXPERIENCE.md#iphones, #list-rules, #remove, #tiles, #state-patterns, #test-identifiers, #checks
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/DESIGN.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-mac-window/ux-epic-mac-window/mockups/iphones.png, overview.png
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md
- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Notes (no person; no test uses the user's Mac; GitHub simulator check)

## Notes

- Decision (2026-12-05): Refined from the final UX design (ux-epic-mac-window, EXPERIENCE.md wins on conflict) and the initiative's Decisions.
- Decision (2026-12-05, user via the UX pass): removing the iPhone that streams now is allowed; its session continues and it returns at its next session.
- Decision (2026-12-05): No test uses the user's Mac, per the initiative's Notes line "no test uses the user's Mac" (user; replaces the local simulator check and every scripted check on the Mac). Every Mac UI test, Mac script and simulator-to-real-Mac row is deleted. The list's decision logic moves into SidecarKit so `swift test` proves it; the Mac compile check proves the app builds; what only the real Mac shows is listed under "Untested: the user tries this himself". hitl stays false.
- Files to touch (kept here at the coordinator's request; the build plan decides details): a new SidecarKit file with the list rules, row text, order, tile and Remove flow, with its tests; Host/HostController.swift (record an iPhone when its session starts streaming); a new Host file for the iPhones page and the tile; PhoneSimTests (the name-sent step); run `xcodegen generate` after adding Host files.
- Moved into SidecarKit so it can be tested: the list and its rules, the row text, the tile, and the Remove confirm and cancel flow. Only showing them in the window stays in Host/, untested.
- Assumption: a removed iPhone that returns comes back as a new row, its first connected time being that session.
- Assumption: the list is saved in the Mac app's own settings.
