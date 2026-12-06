---
title: "See the phone screen's desktops in the strip"
type: feature
ticket: '1'
created: '2026-12-06'
status: done
baseline_revision: '3aaf70b7b60341eb00b8fcb72dcb33f3f6b3f008'
route: 'full'
route_source: 'auto'
risk: 'high'
review: 'thorough'
review_source: 'pinned'
lenses_ran: [blind-hunter, edge-case-hunter, verification-gap, intent-alignment]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-desktop-strip/tickets/story-see-the-phone-screen-s-desktops-in-the-strip.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/mockups/desktop-strip.png
  - _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
warnings: [oversized]
deferred:
  - summary: >-
      The simulator tests for the desktop strip (four tests, plus the checks the review added to them) compile but have never run; GitHub runs them when this work is pushed.
    evidence: |-
      No simulator test may run on the user's Mac, and this run does not push. Unproven until the first GitHub run of the job "Phone app in the iPhone Duo simulator":
      the tray (an identifier on a view that is not an accessibility element) and tiles scrolled out of the tray are in the screen snapshot; the grey and pill readings hold within 10 and 14;
      AXe's 140-pt slide scrolls the strip at least 40 pt; a second connection to the stand-in Mac inside one test works; the job still fits its 90-minute limit with 32 tests.
      What settles it: that job passing, or its failure messages.
    location: >-
      PhoneSimTests/SimulatorCheckUITests.swift (MARK: Desktop strip)
    severity: medium (unverified)
  - summary: >-
      No test runs a session the Mac opens (USB cable, or "Connect to phone" in the Mac's menu), so the strip on that path is unchecked.
    evidence: |-
      Pre-existing: the stand-in Mac only listens and cannot dial the phone, so no feature is tested over a Mac-opened session. This change adds code on that path
      (Phone/PhoneApp.swift: the list of a waiting connection is kept in the session and copied when it becomes the session on screen). The session's own handling is now
      tested over localhost (RefusalDeliveryTests.testAClientSessionHandsOnEachDesktopListTheHostSends); the phone app's hand-over is not.
    location: >-
      Phone/PhoneApp.swift (accept, incomingStateChanged); PhoneSimTests/StandInMac.swift
    severity: medium
  - summary: >-
      Nothing tests that a phone that reconnects is sent the unchanged desktop list again; the reset lives in the Mac app, which no test builds.
    evidence: |-
      Pre-existing limit: no test target builds Host/. `desktopRule = DesktopSendRule()` in HostController.promote is the only thing that makes a second session get the list
      when nothing changed on the Mac. If it were lost, the strip would stay empty after a reconnect until a desktop changed. For the user to try on the real Mac: disconnect and connect again, the strip fills again.
    location: >-
      Host/HostController.swift (promote, sendDesktopsIfChanged)
    severity: medium
  - summary: >-
      AGENTS.md's Policy line names Host/CGVirtualDisplay.h as the private Apple API; Host/DesktopReader.swift now uses two more private functions, looked up by name with no header.
    evidence: |-
      The Policy line reads "The Mac host uses private Apple API (`Host/CGVirtualDisplay.h`) ... Declare only selectors confirmed present at runtime, as that header describes."
      A reader of Policy alone would not learn of the second place or its different rule (lookup by name at each use). The fix edits an agent-context file, so it is left for the user.
    location: >-
      AGENTS.md (Policy)
    severity: low
---

<intent-contract>

## Intent

**Traces:** E02-REQ-01, E02-REQ-02, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-09, E02-REQ-10, E02-REQ-11, E02-REQ-12, E02-REQ-13, E02-REQ-14, E02-REQ-18, E02-REQ-19, INV-1, INV-2, INV-3

**Problem:** The deck keeps an empty space for the Mac's desktops. The Mac never tells the phone which desktops the phone's screen has, and the phone has nothing to draw them with.

**Approach:** Add one new message, the desktop list (code 11), sent by the Mac. The Mac's three decisions go into SidecarKit so `swift test` proves them: which desktops belong to the phone's screen, when to send a new list, and what to do when a private Apple function is missing. The Mac app only reads macOS and calls them. The phone draws the list as one scrolling strip, in the space each layout already keeps, and the GitHub simulator check proves it against the stand-in Mac.

## Boundaries & Constraints

**Always:**
- INV-1: the desktop list is a new `MessageType` code, 11, the next free number. No existing code or message layout changes.
- INV-2: `Wire.protocolVersion` stays 1. Both apps skip codes they do not know, so an old phone with a new Mac, or the reverse, connects with an empty strip.
- INV-3: no private Apple function is declared. The Mac app looks each one up by name when it needs it (`dlsym`) and calls it only if every one was found. `Host/CGVirtualDisplay.h` is untouched.
- Until a list arrives the strip's space stays empty, nothing else moves, and a tap there is still a trackpad click in layouts B and C (E01-REQ-18). Every existing simulator test passes unchanged.
- A touch that starts on the trackpad outside the strip stays a trackpad touch.
- Sizes, colours and labels from DESIGN.md, EXPERIENCE.md ("Desktop strip", "Accessibility Floor") and `mockups/desktop-strip.html`; EXPERIENCE.md wins over a picture, the story's Decisions over both.
- `.main` queue and `MainActor.assumeIsolated` for every timer and observer in `Host/` and `Phone/`.
- Run `xcodegen generate` after adding a source file; never hand-edit `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`.

**Never:**
- Nothing uses the user's Mac beyond `swift test` and the compile checks: no simulator boot or test run, no AXe, no `fold-helper.py`, no `DeviceCheck/run.py`, no launched app, no script that reads or changes the Mac's desktops, pointer, keys or settings.
- Story 2.2 (tap a tile to switch): no desktop request message, no tile tap action, no Control-arrow keys. Until then grey tiles are drawn "off" and ignore taps; the strip still scrolls.
- epic-display-choice: which screen is "the phone's screen" in All Displays.
- No tile for a full-screen app space, and no name or number on a grey tile.
- No change to `DeckLayoutA/B/C.frames`: the strip is placed inside the rooms they already give.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E02-REQ-01 | Two screens | macOS describes the phone's screen (4 desktops, the 2nd current) and the built-in screen (3 desktops, another current) | List rule: the phone screen's 4 ids in order, current = the 2nd; nothing from the built-in screen | Phone's screen not in a description of several screens: no list |
| E02-REQ-02 | Changes | Last list sent, then a desktop added, moved, removed, another made current, and no change | Send rule: a new list for each of the four, nothing for the unchanged one; checked every 0.5 s on a test clock, each change is sent within 1 s | No list readable: nothing sent, last list kept |
| E02-REQ-03 | Mirroring | The phone's display mirrors the main display, which has its own entry | The main display's desktops | No error expected |
| E02-REQ-04 | Shared desktops | One entry named "Main" ("Displays have separate Spaces" off) | That one list | No error expected |
| E02-REQ-05, E02-REQ-09 | Full-screen app | A space of type 4 in the list; then that space current | No entry for it; then no desktop marked current | Space with no id: skipped |
| E02-REQ-14 | Missing function | `CGSCopyManagedDisplaySpaces` or `CGSMainConnectionID` not found | Nothing sent, the function is never called, the rule can only answer "send" or "nothing"; with both found later, the list is sent | No crash, session untouched |
| INV-1 | Message | A desktop list with and without a current desktop | Encodes as code 11 and decodes to the same value; codes 1 to 10 unchanged; an unknown code still decodes to nil | Bad JSON: decode throws, as for hello |
| E02-REQ-06 | Tray place | 4 desktops in A's 217-pt slot; on a trackpad room 26 pt tall | Tray 32 pt tall, centred in the slot; on the trackpad its top is the room's top (8 pt below the pad's), centred sideways | Room narrower than the current pill plus padding: no strip |
| E02-REQ-11, E02-REQ-12 | Overflow | 16 desktops, the 14th current, then the 3rd | Content wider than the tray; the scroll position puts the pill fully inside the tray and clear of a faded edge; edges fade only where tiles hide | Position clamped to the scroll range |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` (codes 1-10), `Message`, `encoded()`, `decode` (nil for unknown codes). JSON payloads for `hello` and `refused` are the pattern to follow.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `handle(_:)` runs on the session's own queue; `onStateChange` is delivered with `DispatchQueue.main.async`. Unknown messages fall to `case .message: break`.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `DeckLayoutA.Frames.desktops` (the row's slot, or the top of the trackpad while Extra keys are open), `DeckLayoutB/C.Frames.desktops` (nil while Extra keys are open). `ZoomButton.isWired` is the pattern for an "off until wired" switch. Read-only.
- `Host/HostController.swift` -- `timers` (repeating, `.main`, `MainActor.assumeIsolated`), `promote` (new client), `handle` `.closed`, `streaming(...)` (display ready), `pipeline?.displayID`, `pipeline.client`, `CGDisplayMirrorsDisplay` already used in `refreshMirroring`.
- `Phone/PhoneApp.swift` -- `PhoneModel.begin`, `accept` / `incomingStateChanged` (a Mac-opened connection becomes the session only after its handshake), `stateChanged` (session ends); `StreamScreen` builds `InputDeck`.
- `Phone/InputDeck.swift` -- `rowLayout` places the row, keyboard and trackpad from `DeckLayoutA.frames`; `extraKeysShow`; the three representables.
- `Phone/DeckButtonRow.swift` -- `DeckButtonRowView`: layout A's row takes every touch inside it; `zoomPair` is the last subview and its capsule overlaps the slot's right 8 pt; `touchMargin` 3.
- `Phone/TrackpadView.swift` -- `TrackpadUIView`: gestures sit on `pad`, so a view added beside `pad` gets its own touches.
- `Phone/SideButtonDeck.swift` -- `SideButtonDeckView.layoutSubviews` asks `DeckLayoutB/C.frames` without `extraKeysOpen`; `buttons` lies over the trackpad and passes through every touch not on a button.
- `PhoneSimTests/StandInMac.swift` -- records what the phone sends; sends one empty video frame after hello. Has no way to send anything else yet.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- helpers to reuse: `connect`, `chooseLaptopLayout`, `unfoldWithTheFoldAcross`, `openExtraKeys`, `deckOnScreen`, `showLayoutB`, `showLayoutC`, `deckBOnScreen`, `deckCOnScreen`, `element`, `waitUntil`, `inputMessages`, `trackpadMoves`, `FoldHelper.screenshot`, `Picture`, `pixels(of:in:screen:turn:)`, `bluePixels`. `testExtraKeysOpenInTheDesktopSpaceAndClose` shows the posture set-up for a 637-pt deck.
- `/Users/sallvain/Projects/DuoBook/reconstructed/Sources/DuoKit/Protocol/MacControl.swift` lines 238-305 -- evidence only, never copied: the keys macOS uses in its description of desktops ("Display Identifier", "Spaces", "Current Space", "ManagedSpaceID" or "id64", "type" 0 = desktop, 4 = full-screen app).

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `MessageType.desktops = 11` (host → client, JSON), `struct DesktopList: Codable, Equatable, Sendable { ids: [UInt64]; current: UInt64? }` with `currentNumber: Int?` (1-based place of `current` in `ids`, nil when absent), `Message.desktops`, encode and decode -- the tracer bullet's first layer (INV-1).
- [x] `SidecarKit/Sources/SidecarKit/DesktopRules.swift` (new) -- `DesktopSource` (three closures the Mac app fills in: is a named function present, macOS's description, the phone display's identifier and the one it mirrors); `DesktopFunctions.required` and `missing(in:)`; `DesktopListRule.list(from:screen:mirrors:)`; `DesktopSendRule` (`checkEvery = 0.5`, `lastSent`, `check(_:) -> DesktopList?`) -- the Mac's decisions, testable without a Mac.
- [x] `SidecarKit/Sources/SidecarKit/DesktopStripLayout.swift` (new) -- `DesktopStrip`: the design's numbers, `tilesAreWired = false`, `identifier(number:)`, `label(number:isCurrent:)`, `pillText(number:)`, `frames(list:room:labelWidth:)` (tray, each tile or the pill, content width; nil when the room is too narrow or the list empty), `offset(showing:from:viewport:content:)`, `fades(offset:viewport:content:)` -- one source of sizes for the view and the tests.
- [x] `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `DesktopRulesTests.swift` (new), `DesktopStripLayoutTests.swift` (new) -- one test per matrix row, with the descriptions written out in macOS's shape.
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- on `.desktops`, hop to the main queue, set `public private(set) var desktops` and call `onDesktops`.
- [x] `Host/DesktopReader.swift` (new) -- builds the `DesktopSource` for a display id: `dlsym` for the two names, the call through C function pointers, `CGDisplayCreateUUIDFromDisplayID`, `CGDisplayMirrorsDisplay`.
- [x] `Host/HostController.swift` -- a `DesktopSendRule`; check it every `checkEvery` on a `.main` timer, on `NSWorkspace.activeSpaceDidChangeNotification`, and when streaming starts; send `.desktops`; start afresh for each new client.
- [x] `Phone/DesktopStripView.swift` (new) -- the strip: tray, grey tiles, blue tile in a pill, sideways scroll, 26-pt edge fades, keep-in-view, labels and identifiers.
- [x] `Phone/PhoneApp.swift`, `Phone/InputDeck.swift`, `Phone/DeckButtonRow.swift`, `Phone/TrackpadView.swift`, `Phone/SideButtonDeck.swift` -- carry the list from the session to the deck; host the strip in A's row, and on the trackpad in A with Extra keys open and in B and C.
- [x] `PhoneSimTests/StandInMac.swift` -- `send(_:)` to the connected phone.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift` -- four tests (see Design Notes).
- [x] `AGENTS.md`, `.github/workflows/tests.yml` -- one phrase each on what the tests now cover.

**Acceptance Criteria:**
- E02-REQ-01: WHEN the stand-in Mac sends 4 desktops with the 2nd current, the simulator check shall find `desktop-1` to `desktop-4` left to right inside layout A's desktop slot.
- E02-REQ-18: WHEN that list shows, `desktop-2` shall be labelled "Desktop 2, current" and each other tile "Desktop N".
- E02-REQ-07: WHEN that list shows, pixels inside `desktop-2`'s tile shall read system blue and its pill shall hold the text "Desktop 2".
- E02-REQ-08: WHEN that list shows, the pixel at the centre of each other tile shall read DESIGN.md's tile grey at the "off" strength over the tray, with no brighter text pixels in the tile.
- E02-REQ-02: WHEN the stand-in Mac sends 5 desktops, then the current one at another place, then 4, then another current, the strip shall show each in turn.
- E02-REQ-09: WHEN the list has no current desktop, every tile shall be 26 pt wide and none shall read blue or be labelled current.
- E02-REQ-10: WHEN the list is one desktop and it is current, the strip shall show `desktop-1` as a pill and no other tile.
- E02-REQ-06: WHILE Extra keys are open in layout A, the tiles shall lie at the top of the trackpad, 8 pt below its top edge.
- E02-REQ-11: WHILE 16 desktops show in A's row, a sideways slide on the strip shall change which tiles lie inside it.
- E02-REQ-11: WHILE tiles are hidden past an edge, a tile pixel inside that edge's 26 pt shall be darker than the same pixel of a tile mid-strip.
- E02-REQ-12: WHEN the current desktop changes from 14 to 3, `desktop-14` and then `desktop-3` shall lie inside the strip's frame.
- E02-REQ-13: WHILE a finger that started on the strip slides, the stand-in Mac shall record no pointer, scroll, click or key message.
- E02-REQ-19: The four new tests shall be part of `SimulatorCheckUITests`, which the GitHub job "Phone app in the iPhone Duo simulator" runs.
- INV-2: `Wire.protocolVersion` shall equal 1 after this change.
- INV-3: `git diff` shall show no change to `Host/CGVirtualDisplay.h` and no `@_silgen_name` or extern declaration of a private function.

## Implementation Notes

- **Files touched.** SidecarKit: `Wire.swift` (code 11, `DesktopList`), `DesktopRules.swift` (new), `DesktopStripLayout.swift` (new), `ClientSession.swift`; tests `WireTests.swift`, `DesktopRulesTests.swift` (new), `DesktopStripLayoutTests.swift` (new), `RefusalTests.swift`. Mac app: `Host/DesktopReader.swift` (new), `Host/HostController.swift`. Phone app: `Phone/DesktopStripView.swift` (new), `DeckButtonRow.swift`, `InputDeck.swift`, `PhoneApp.swift`, `SideButtonDeck.swift`, `TrackpadView.swift`. Simulator check: `PhoneSimTests/StandInMac.swift`, `SimulatorCheckUITests.swift`. Documents: `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md`.
- **Decision: the test descriptions are written by hand.** The story says "recorded description". Recording one means running a script that reads the desktops of the user's Mac, which the story's own Decision ("no test uses the user's Mac") rules out. The descriptions follow the key names seen in the user's DuoBook reconstruction. The test file and `AGENTS.md` say they are not recordings.
- **Decision: the strip shows in layouts B and C too** (see Design Notes). `SideButtonDeckView` now passes `extraKeysOpen` to `DeckLayoutB/C.frames`, so the room is nil while the six extra keys have it. `DeckLayoutA/B/C.frames` themselves are unchanged.
- **Decision: where the "new phone gets the list again" rule lives.** `HostController.promote` makes a new `DesktopSendRule` for each client. It is Mac-app code, so it is untested (see `deferred`).
- **Changed at review: the shared-desktops fallback is narrower than Design Notes, "List rule", says.** The code first used the only described screen whatever its name. It now does so only when that entry is named "Main", as matrix row E02-REQ-04 words it. A lone entry under another screen's identifier gives no list, so the phone is never sent the built-in screen's desktops while its own display is not described yet.
- **Surprise: a desktop list the phone cannot decode ends the session**, as a bad hello does (`FramedConnection` closes on any decode error). Matrix row INV-1 asks for the throw. The Mac cannot produce such a list today.
- **Review diff.** The plan file was left out of the diff the reviewers read, so the blind reviewers did not see the change's own account of itself.
- **Note left for story 2 (ref 2.2)** with `tickets.py note`: grey tiles are off while `DesktopStrip.tilesAreWired` is false and the strip tests assert that; the phone keeps its last list while the Mac can read none, so the Mac must check a requested desktop against its current list.
- **Changed at the second review (2026-12-06).** Four small things, no behaviour change: one more check in `DesktopRulesTests.swift` ("Main" beside another screen gives no list); two comments in `SidecarKit/Sources/SidecarKit/DeckLayout.swift` that still called the desktops unbuilt; the hands-on checklist (a crash symptom in step 19, and a new step 23: reconnect, the cable, turning the phone); and nine lines at the end of the layout B and C simulator test, which go back to layout A and find the tiles in its row.
- **Review diff, second review.** As before, the plan file was left out of the diff the reviewers read. So was `_bmad-output/initiative-duobook-parity/deferred-work.md`, which the orchestrator keeps.
- **Not run on this Mac, by the user's rule:** every simulator test. Compiled only.

## Plan Change Log

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 32 findings — high 0, medium 9, low 17, false 4, maybe-false 2
- findings:
  - `[medium]` `[patch]` Blind 1: the "only one screen described" fallback takes any lone entry, so the phone can be sent the built-in screen's desktops while its own display is not described yet — true by reading `DesktopListRule.list`; whether macOS ever answers so is unverified. Fixed: the fallback applies only to an entry named "Main" (matrix row E02-REQ-04); tests `testALoneEntryForAnotherScreenGivesNoList`, `testNothingIsSentUntilThePhoneScreenIsDescribed`.
  - `[low]` `[patch]` Blind 2: a desktop list the phone cannot decode ends the session, and the `DesktopList` comment gives the wrong reason for "optional fields only" — the close is real (`FramedConnection.receiveBody`) and is what matrix row INV-1 asks ("decode throws, as for hello"); the Mac cannot produce such a list. Fixed: the comment now gives the true reason. No code change.
  - `[low]` `[reject]` Blind 3: nothing is logged when the Mac sends no list, and the Viewer ignores the message — true, and met only if the Mac side fails on the real Mac. The story asks for neither; a log needs new branches in Mac-app code no test runs. Reported to the user as a possible follow-up.
  - `[low]` `[patch]` Blind 4: the hands-on checklist does not mention the strip — true. Fixed: the strip is in the list of what the simulator check covers, and the story's four Untested items are steps 19 to 22.
  - `[low]` `[defer]` Blind 5: `AGENTS.md` Policy names only `Host/CGVirtualDisplay.h` as private API — true; the fix edits an agent-context file, so it is in `deferred`.
  - `[low]` `[patch]` Blind 6: finding a function by name does not prove its arguments — true in principle, for any private function. Fixed: the file comment of `Host/DesktopReader.swift` says so and marks it UNVERIFIED.
  - `[low]` `[reject]` Blind 7: the half-second timer runs for the app's life, repeats four name lookups and never removes its observer — true. Outside a session the tick stops at its first `guard`; in one it costs four lookups and one window-server call twice a second (unmeasured). The controller and its other timers also live as long as the app. Caching adds state for no shown gain.
  - `[maybe-false]` `[defer]` Blind 8: the four simulator tests never ran and rest on unproven assumptions (the tray in the snapshot, off-screen tiles reported, colour tolerances, the 90-minute limit) — cannot be settled here: no simulator test may run on this Mac. Settled by the first GitHub run. In `deferred`, medium (unverified).
  - `[medium]` `[patch]` Blind 9: no test for the list being cleared or handed over between sessions, none for `ClientSession`, and only four desktops on the trackpad — true. Fixed: localhost test `testAClientSessionHandsOnEachDesktopListTheHostSends`; the row test reconnects and finds the space empty; the extra-keys test scrolls 24 desktops on the trackpad. Same root cause as Gap 1 and Gap 6.
  - `[low]` `[reject]` Blind 10: the "within 1 s" test holds by construction — partly true: it pins `checkEvery` at 0.5 and that the rule sends on the first check after each change; its comment already says the clock is the test's own. The real timer is Mac-app code, and the story lists "updates the strip within 1 s" under Untested.
  - `[low]` `[reject]` Blind 11: a stale list is never withdrawn — true, and matrix row E02-REQ-02 asks for it ("nothing sent, last list kept"). The format is not closed: an empty list already hides the strip. A note for story 2 (ref 2.2) says the Mac must check a requested desktop against its current list.
  - `[low]` `[reject]` Blind 12: a new list can move the strip under a dragging finger, and a narrow room shows no strip — the first is true and rare (see Edge 3). The second is matrix row E02-REQ-06 ("room narrower than the pill plus padding: no strip"); the rooms that exist are 217 pt and wider, or 14 pt.
  - `[medium]` `[patch]` Edge 1: lone-entry fallback — same defect and fix as Blind 1.
  - `[low]` `[reject]` Edge 2: a list that grows past the tray while the current number stays can leave the pill partly under the right fade — true: four desktops with the fourth current, then a fifth added, puts 15 pt of the pill under the fade until the current desktop changes. It never leaves the tray. Scrolling on every longer list would move the strip from where the user left it, which the scroll test forbids; the fix needs new state.
  - `[low]` `[reject]` Edge 3: a new current desktop arriving mid-drag scrolls the strip under the finger — true; it needs a desktop switch on the Mac while a finger is sliding the strip. The fix adds guards and two delegate callbacks.
  - `[low]` `[reject]` Edge 4: on a trackpad under 40 pt tall the 32-pt tray would overhang it — needs a deck 238 to 270 pt tall in layout A (about 220 to 252 in B and C). The decks computed are 459.5 and 300 pt (trackpads 229.5 and 70 pt), and 217 pt sideways, where the trackpad has no height and the tray falls below the screen. No posture found gives the overhang; other iPhone models are unverified.
  - `[low]` `[patch]` Edge 5: `stripOnScreen()` turned a failed screen reading into "no strip", so the empty-space checks could pass unread — true. Fixed: it returns nil on a failed reading; the empty checks fail on nil, polling loops pass over it, `settledStrip` fails if every reading failed.
  - `[medium]` `[patch]` Gap 1: no test runs a session the Mac opens, so the strip could be empty over USB unnoticed — trusted as filed. Fixed in part: the session's own handling has a localhost test. The stand-in Mac cannot dial the phone (true for every feature, before this change); that part is in `deferred`.
  - `[medium]` `[defer]` Gap 2: "each new phone gets the list again" is one line in `HostController.promote`, untested — trusted as filed. No test target builds `Host/` (a limit `AGENTS.md` states), and a `newPhone()` in SidecarKit would add public surface without proving the Mac app calls it. In `deferred`, with a step for the user.
  - `[low]` `[patch]` Gap 3: no shorter list is sent to a scrolled strip — trusted as filed. Fixed: the scroll test ends by sending four desktops with the same one current and finds every tile inside the tray.
  - `[low]` `[reject]` Gap 4: no test touches the open Zoom pair where it lies over the strip's last 8 pt — trusted as filed. Read instead: `DeckButtonRowView.hitTest` keeps the touch whenever `target(at:)` names the pair, and `target(at:)` names it for any x inside the open pair. An AXe tap 3 pt inside a capsule edge would be a new fragile check for an 8-pt overlap.
  - `[medium]` `[patch]` Gap 5: the strip is never shown with the keyboard hidden, so the second `layOutStrip()` call is unchecked — trusted as filed. Fixed: the B-and-C test hides the keys in layout C, checks the tray 8 pt below the big trackpad's top, sends a new list and puts the keys back.
  - `[medium]` `[patch]` Gap 6: nothing checks the strip is empty again in a new session — trusted as filed. Fixed: the row test disconnects, connects again and finds no tray and no tiles before the stand-in Mac sends anything.
  - `[medium]` `[patch]` Gap, other finding: lone-entry fallback — same defect and fix as Blind 1.
  - `[maybe-false]` `[defer]` Intent 1: the phone-side proof exists as code, not as a result — same as Blind 8.
  - `[false]` `[reject]` Intent 2: "recorded" descriptions became hand-written ones — one reading only: a recording needs a script that reads the user's Mac, which the story's Decision of 2026-12-05 rules out, and the story lists "the Mac app reads the real desktops" as Untested. The tests say they are not recordings.
  - `[low]` `[reject]` Intent 3: the 1 s promise sits in untested Mac code — same as Blind 10.
  - `[medium]` `[patch]` Intent 4: lone-entry fallback — same defect and fix as Blind 1.
  - `[low]` `[patch]` Intent 5: "the strip scrolls and the Mac gets nothing" was shown together only in layout A's row, where no touch moves the pointer anyway — true. Fixed: the extra-keys test slides a 24-desktop strip on the trackpad and finds the tiles moved and nothing sent.
  - `[false]` `[reject]` Intent 6: "connection kept" is argued, not observed — the story's table gives the check method: "`swift test` of the missing-function check". The rule answers only "a list" or "nothing", and the Mac app does nothing with "nothing".
  - `[false]` `[reject]` Intent 7: tiles in layouts B and C go beyond E02-REQ-06 — the epic's own E02-REQ-06 says "in the desktop strip" with no layout, and its Boundaries give the strip a slot "in every layout". No bad outcome named.
  - `[false]` `[reject]` Intent 8: grey is checked dimmed, not plain — the story's Decision of 2026-12-05 says the tiles show "off" until story 2; "off" is 0.35.

### 2026-12-06 — Review pass (follow-up)
- verdicts: 43 findings — high 0, medium 6, low 23, false 10, maybe-false 4
- findings:
  - `[low]` `[patch]` Blind 1: nothing switches the private calls off, so a macOS release that kept a function's name and changed its arguments would crash the Mac app — carried: first pass, Blind 6. `Host/DesktopReader.swift` still says so in its file comment and marks it UNVERIFIED. The hands-on checklist now names the symptom (see Blind 14).
  - `[low]` `[reject]` Blind 2: nothing is logged when the Mac sends no list — carried: first pass, Blind 3. `sendDesktopsIfChanged` still has no log line.
  - `[low]` `[reject]` Blind 3: the phone keeps a list the Mac can no longer read — carried: first pass, Blind 11. Matrix row E02-REQ-02 asks for it ("nothing sent, last list kept").
  - `[medium]` `[patch]` Blind 4, first part: an entry named "Main" beside other screens gives no list, and no test says so — true: every test description with "Main" had one entry. Fixed with Gap 4: `testNoListWhenThePhoneScreenIsNotAmongSeveral` now checks "Main" beside the built-in screen, in both orders, gives no list. Whether macOS ever answers so is UNVERIFIED; checklist step 21 covers mirroring and shared desktops on the real Mac.
  - `[low]` `[reject]` Blind 4, second part: if macOS gives no identifier for the mirrored display, the rule uses the phone's own entry — true by reading `DesktopReader.source` (`mirrors` becomes nil). It needs macOS to refuse an identifier for a display that is on and being mirrored, which nothing shows can happen. The fix is a new branch for that state. Same as Edge 1.
  - `[low]` `[reject]` Blind 5: on the folded front screen layout A never shows the strip — carried: first pass, Blind 12, second half. Matrix row E02-REQ-06: "room narrower than the current pill plus padding: no strip"; that room is 14 pt.
  - `[low]` `[patch]` Blind 6: a desktop list the phone cannot decode ends the session — carried: first pass, Blind 2. Matrix row INV-1 asks for the throw; `Wire.swift` still gives that reason.
  - `[low]` `[patch]` Blind 7, first part: every simulator test sends the list after the deck is on screen, while the real Mac sends it as streaming starts — partly true. Layouts B and C are made after the list arrived (the B-and-C test switches to them), and the trackpad has the list before it has room (the extra-keys test). Layout A's row never was. By reading it works: SwiftUI calls `updateUIView` after `makeUIView`, and that sets `desktops`. Fixed: the B-and-C test ends by choosing layout A and finds the tray in the row's space with the three desktops' labels.
  - `[medium]` `[patch]` Blind 7, second part: the hand-over of a waiting connection's list has no test — carried: first pass, Gap 1. Fixed in part then; the rest is in `deferred`.
  - `[low]` `[reject]` Blind 8: the touch rule for the Zoom pair over the strip's last 8 pt has no test — carried: first pass, Gap 4. `DeckButtonRowView.hitTest` still reads as that row describes.
  - `[low]` `[reject]` Blind 9: "a slide that starts beside the strip stays a trackpad touch" is checked in layout A only — true: the extra-keys test slides from beside the tray over the tiles in layout A; the B-and-C test only taps beside the tray. One view (`TrackpadUIView` with its strip) draws all three, and UIKit keeps a touch with the view it started on. Another AXe slide in a test that has never run is more than a direct correction.
  - `[maybe-false]` `[defer]` Blind 10: no GitHub run with the four tests exists; the 90-minute limit and the retry cap were sized for 28 tests — carried: first pass, Blind 8. Already in `deferred`.
  - `[low]` `[reject]` Blind 11: the Mac looks the two functions up and rebuilds the identifiers every half second — carried: first pass, Blind 7.
  - `[low]` `[defer]` Blind 12: `AGENTS.md` Policy names one place with private Apple API — carried: first pass, Blind 5. Already in `deferred`.
  - `[false]` `[reject]` Blind 13: the story says "recorded" descriptions and the tests use hand-written ones — carried: first pass, Intent 2.
  - `[low]` `[patch]` Blind 14: checklist steps 19 to 22 have no step for reconnecting, the cable, turning the phone, or the Mac app quitting as the session starts — true by reading the four steps. Fixed: step 19 names the quit and asks for the macOS version; new step 23 covers reconnecting over Wi-Fi, connecting with the cable and turning the phone, each with unchanged desktops. The line listing what the local simulator check cannot cover now says 19 to 23.
  - `[low]` `[reject]` Blind 15a: the desktop-list delivery test sits in `RefusalDeliveryTests` — true. It uses that class's private `startHost`; moving it means copying the helper or widening it.
  - `[false]` `[reject]` Blind 15b: `DesktopSource.description` reuses Swift's name for "this value as text" — `DesktopSource` does not conform to `CustomStringConvertible`, so nothing reads the closure as text; no caller is named that goes wrong.
  - `[low]` `[reject]` Blind 15c: `spaceObserver` is stored and never removed — carried: first pass, Blind 7. The controller lives as long as the app.
  - `[low]` `[reject]` Blind 15d: the phone sets no limit on how many desktops a list holds — true. The list comes only from a Mac that holds the shared key, and that Mac sends what macOS has; a limit is a guard for a list nothing can send.
  - `[low]` `[reject]` Edge 1: mirrored display with no identifier — same as Blind 4, second part.
  - `[low]` `[reject]` Edge 2: a new current desktop arriving mid-drag scrolls the strip under the finger — carried: first pass, Edge 3.
  - `[low]` `[reject]` Edge 3: if the tray gets narrower while it shows and the current number stays, the pill can end up outside it — true by reading `DesktopStripView.layOut` (only a list that got shorter moves the strip). It needs the deck to change width while more tiles show than fit, such as closing the phone from the 637-pt deck to the 434-pt one with a long list, and it lasts until the current desktop changes or the user scrolls. The fix is a new branch; same family as first pass, Edge 2.
  - `[low]` `[reject]` Edge 4: a two-finger scroll or tap with one finger on the trackpad's strip reaches the pad as one finger — true: the strip takes the touches that start on it. EXPERIENCE.md, "Desktop strip": "A finger that starts on the strip ... does not move the cursor", so each finger goes by where it started. The fix is a multi-touch guard in `hitTest` the design does not ask for. Reported to the user as something to watch on the 70-pt trackpad.
  - `[low]` `[reject]` Edge 5: on a trackpad under 40 pt tall the tray overhangs it — carried: first pass, Edge 4.
  - `[false]` `[reject]` Edge 6: the plan's Execution list does not name every file changed — about the plan file, with no defect in the code. Implementation Notes, "Files touched", names each file the reviewer lists, and the first triage log says why each was added.
  - `[medium]` `[patch]` Gap 1: no test runs a session the Mac opens — carried: first pass, Gap 1. Fixed in part then; the rest is in `deferred`.
  - `[low]` `[reject]` Gap 2: the Zoom pair's claim on touches over the strip's right end is never exercised — carried: first pass, Gap 4.
  - `[medium]` `[defer]` Gap 3: a phone that connects a second time gets the list only because of an untested reset in the Mac app — carried: first pass, Gap 2. Already in `deferred`. The hands-on step it asked for is now checklist step 23 (see Blind 14).
  - `[medium]` `[patch]` Gap 4: the "exactly one screen, named Main" limit on the shared-desktops fallback is not pinned — trusted as filed. Fixed: see Blind 4, first part.
  - `[low]` `[patch]` Gap, other finding 1: `DeckLayout.swift` still says the desktops' place is "empty until they are built" — true, at two comments (`DeckLayoutA.Frames.desktops` and the B and C `Frames.desktops`). Fixed: both now say "empty until the Mac reports them".
  - `[maybe-false]` `[defer]` Gap, other finding 2: the 90-minute limit was sized from a 28-test run — carried: first pass, Blind 8. Already in `deferred`.
  - `[low]` `[reject]` Intent 1: the 1-second limit lives in the Mac app's timer, and the test's "within 1 s" holds by construction — carried: first pass, Blind 10.
  - `[medium]` `[defer]` Intent 2: "when the phone connects" rests on the send at stream start and the per-phone reset, both in the Mac app — carried: first pass, Gap 2. Already in `deferred`.
  - `[false]` `[reject]` Intent 3: "connection kept" is argued, not observed — carried: first pass, Intent 6.
  - `[false]` `[reject]` Intent 4: the missing-function test feeds the rule its own yes or no; the real lookup is not exercised — the story's table gives the check method ("`swift test` of the missing-function check") and lists "the private Apple functions it needs are present on this macOS" under Untested.
  - `[maybe-false]` `[reject]` Intent 5: mirroring, shared desktops and the built-in-screen case rest on three things nobody has seen on a real Mac (which display counts as mirrored, that the display's identifier text equals macOS's "Display Identifier", that the shared list is named "Main") — cannot be settled without the real Mac; if wrong, the strip is empty or shows another screen's desktops. Out of scope by the story's own words: its Untested list gives each to the user, and checklist steps 19, 21 and 22 are where they are tried. In Residual risks.
  - `[false]` `[reject]` Intent 6: the change touches more than the story names (tiles in layouts B and C, `AGENTS.md`, a workflow comment, the checklist, a note in story 2) — carried for B and C: first pass, Intent 7. For the rest no bad outcome is named; the note in story 2 is the one the workflow asks for.
  - `[false]` `[reject]` Intent 7: "recorded description" read as hand-written — carried: first pass, Intent 2.
  - `[false]` `[reject]` Intent 8: INV-3's "confirmed present at runtime" read as a lookup by the running app, not a check on a real Mac beforehand — the story asks for what happens "IF a private Apple function the strip needs is missing at runtime" (E02-REQ-14) and lists "present on this macOS (INV-3)" under Untested, so only the runtime reading fits.
  - `[false]` `[reject]` Intent 9: grey tiles are checked dimmed, not plain — carried: first pass, Intent 8.
  - `[maybe-false]` `[defer]` Intent 10: "the GitHub simulator check proves" read as "the tests are in the suite GitHub runs" — carried: first pass, Intent 1. Already in `deferred`.
  - `[false]` `[reject]` Intent 11: the plan file has an uncommitted change that is not in the diff — about the plan file, with no defect in the code. The plan is left out of the reviewers' diff on purpose; the change was its missing result section, written again by this pass.

## Design Notes

**Why layouts B and C too.** The story's checks name layout A, but E01-REQ-18 keeps the space empty "in each layout until the Mac reports its desktops", the epic's Boundaries say each layout's space "works with or without tiles", and no later ticket would fill B's and C's. So the same strip view fills the room every layout already has; only layout A is measured in detail.

**Wire.** `{"ids":[11,12,13,14],"current":12}`. Desktop N is `ids[N-1]`; the ids are macOS's own, so a moved desktop changes the list even when the same place stays current. Later stories may add optional fields only.

**List rule.** Pick the entry whose "Display Identifier" equals the mirrored display's identifier if the phone mirrors one, else the phone's own (case ignored); if none matches and macOS describes exactly one screen, take that one (shared desktops); otherwise no list. A desktop is a space of type 0 or with no type. `current` is "Current Space"'s id when it is one of the desktops, else nil.

**Send rule.** No clock inside: the Mac app calls `check` every `checkEvery` (0.5 s) and at once when macOS announces a new active space; `check` returns the list only when it differs from `lastSent`. The test steps a test clock by `checkEvery`.

**Strip numbers** (from `desktop-strip.html`): tray 32 tall, corner 16, white 6 % with a 1-pt white 9 % edge, 6-pt padding and 6-pt gaps; tile 26 × 18, corner 4, #4A4B52 with a 1-pt white 12 % edge and a 3-pt white 55 % bar on top; pill 26 tall, corner 13, white 20 %, 4 pt before its tile, 6 pt to the label, 9 pt after; its tile `.systemBlue` with a white bar and no edge; label white semibold, 12.5 pt in A's row and 14 pt on the trackpad; fade 26 pt. Grey tiles are drawn at 0.35 while `tilesAreWired` is false; the pill never is.

**Where the strip lives.** Layout A's row: a subview of `DeckButtonRowView`, under the Zoom pair, as tall as the row view, hidden while Extra keys are open. On the trackpad (A with Extra keys, B, C): a subview of `TrackpadUIView` beside `pad`, from the pad's top to the tray's bottom, so UIKit gives it the touches that start on it and the pad's gestures never see them. Its frame is only as wide as the tray, so the rest of the room stays trackpad.

**Scrolling.** A `UIScrollView`. It moves to keep the pill in view when the current desktop's number changes or the strip first shows, and leaves the user's position alone otherwise.

**Simulator tests.** Each starts like `testExtraKeysOpenInTheDesktopSpaceAndClose` (ping, unfold with the fold across, connect, Laptop layout "On"), so the deck is 637 pt wide. (1) row: empty first, then 4 with the 2nd current, labels, order, frames, colours from AXe's picture, then 5, the same current id at another place, 4, a new current, none current, one desktop. (2) overflow: 16 with the 14th current, then the 3rd, a slide, the fade, nothing sent. (3) Extra keys: tiles at the top of the trackpad, a slide on them sends nothing, a slide below them still moves the pointer. (4) B and C: tiles inside each room, gone while Extra keys are open.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new wire, desktop-rule and strip-layout tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `git diff --stat 3aaf70b -- Host/CGVirtualDisplay.h && grep -rn "silgen_name" Host SidecarKit/Sources` -- expected: both empty.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, signed, in this folder's own build location. It compiles only; the result is never opened.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.

**Manual checks (if no CLI):**
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run.
- Untested, for the user to try on the real Mac: the two private functions are present on this macOS and their answer has the shape the list rule expects; the phone display's identifier matches macOS's "Display Identifier"; adding, moving, removing or switching a desktop reaches the strip within 1 s; mirroring, shared desktops and a full-screen app give the right tiles.

## Auto Run Result

Status: built

**Summary.** The Mac can now tell the phone which desktops the phone's screen has (a new message, code 11), and the phone draws them as a strip of tiles: grey tiles, and a blue tile with "Desktop N" for the current one. The strip sits in layout A's row, moves to the top of the trackpad while the six extra keys are open, and sits at the top of the trackpad in layouts B and C. It scrolls, fades at an edge that hides tiles, and keeps the current desktop in view. Tiles ignore taps until story 2. The Mac's three decisions (which desktops are the phone's, when to send, what to do when a private Apple function is missing) are in SidecarKit and tested. `Wire.protocolVersion` is still 1. This was the second review of the finished work: it changed no behaviour and added one test check, one simulator test step, two comment corrections and one hands-on checklist step.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Wire.swift` — message code 11 and `DesktopList`.
- `SidecarKit/Sources/SidecarKit/DesktopRules.swift` (new) — the Mac's list rule, send rule and missing-function check.
- `SidecarKit/Sources/SidecarKit/DesktopStripLayout.swift` (new) — the strip's sizes, places, scrolling and fades.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` — hands a received list to the phone app.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` — two comments only (second review).
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `DesktopRulesTests.swift` (new), `DesktopStripLayoutTests.swift` (new), `RefusalTests.swift` — the logic tests.
- `Host/DesktopReader.swift` (new) — asks macOS for its desktops through two private functions looked up by name.
- `Host/HostController.swift` — checks every half second and on macOS's notice, and sends a changed list.
- `Phone/DesktopStripView.swift` (new) — draws the strip.
- `Phone/PhoneApp.swift`, `InputDeck.swift`, `DeckButtonRow.swift`, `TrackpadView.swift`, `SideButtonDeck.swift` — carry the list to the deck and place the strip.
- `PhoneSimTests/StandInMac.swift`, `SimulatorCheckUITests.swift` — the stand-in Mac can send a list; four new simulator tests (32 in all).
- `AGENTS.md`, `.github/workflows/tests.yml`, `_bmad-output/test-artifacts/test-design/device-checklist.md` — what the tests cover; hands-on steps 19 to 23.
- `_bmad-output/initiative-duobook-parity/tickets/epic-desktop-strip/tickets/story-tap-a-tile-to-switch-desktop.md` — one note for story 2, added with `tickets.py note`.

**Review findings, this pass** (follow-up, thorough: four reviewers, 43 findings; every row is in the Review Triage Log). 25 of the 43 repeat a finding the first pass already settled and keep its outcome; 18 are new.
- Patches applied: 4 entries, from 5 findings — 1 medium, 3 low, 0 high.
  - medium: a test now pins that an entry named "Main" beside another screen gives no list.
  - low: the layout B and C simulator test ends in layout A and finds the tiles in a row made after the list arrived; two comments in `DeckLayout.swift` no longer call the desktops unbuilt; the checklist names the "Mac app quits" symptom and has step 23 (reconnect, the cable, turning the phone).
- Deferred: nothing new. The four items already in `deferred` stand unchanged.
- Rejected, new this pass, each with its reason in the log: a mirrored display that has no identifier (twice); the "slide from beside the strip" check in layouts B and C; the delivery test's class; the name `DesktopSource.description`; no limit on the list's length; the pill left outside a tray that got narrower; a two-finger gesture with one finger on the strip; the plan's task list not naming every file; the missing-function test not exercising the real lookup; the three facts about macOS nobody has seen (the story gives them to the user); the reading of "confirmed present at runtime"; the plan file's uncommitted change.
- Rejected, repeated from the first pass: no log line when the Mac sends nothing; the stale list kept; no strip on the folded front screen; the Zoom pair over the strip's last 8 pt (twice); the half-second timer's cost; the observer never removed; a new list mid-drag; a trackpad under 40 pt; the "within 1 s" test; hand-written descriptions (twice); "connection kept" checked by the rule; tiles in B and C; grey checked at the "off" strength.

**Review findings, first pass** (32 findings): 9 entries patched (3 medium, 6 low), 4 deferred, 14 rejected; the rows are under "2026-12-06 — Review pass".

**Follow-up review recommendation: false.** Patched this pass: 0 high, 1 medium, 3 low. On a follow-up pass only a patched high would ask for another review; there was none, and none of the four changes alters what either app does.

**Verification performed** (on the patched code).
- `cd SidecarKit && swift test` — 244 tests, 0 failures.
- `xcodegen generate` — project generated; no tracked `Info.plist` or entitlements file changed.
- `git diff --stat 3aaf70b -- Host/CGVirtualDisplay.h` and `grep -rn "silgen_name" Host SidecarKit/Sources` — both empty (INV-3). `Wire.protocolVersion` reads 1 (INV-2).
- Phone app compile (`SidecarPhone`, unsigned) — BUILD SUCCEEDED.
- Mac app compile (`SidecarHost`, in this folder's own build location, never opened) — BUILD SUCCEEDED.
- Simulator tests compile (`SimulatorCheck`, `build-for-testing`) — TEST BUILD SUCCEEDED. Nothing was run.

**Residual risks.**
- The simulator tests are compiled and not run, including the nine lines this pass added. GitHub runs them when this is pushed.
- How the strip looks is UNVERIFIED: nobody has seen it on a screen.
- Everything on the real Mac is UNVERIFIED: that the two private functions are there and take the arguments written (if a macOS release changed them, the Mac app would quit as a session starts), that macOS's answer has the shape the rule reads, that the phone display's identifier matches macOS's "Display Identifier", that shared desktops come as one entry named "Main", that a change reaches the phone within 1 s, and mirroring and a full-screen app. The hands-on checklist has them as steps 19 to 23.
- If the strip stays empty on the real Mac, nothing in the Mac app says why.
- A two-finger scroll or two-finger tap with one finger on the strip, where the strip lies on the trackpad, reaches the Mac as a one-finger move or click. This follows the design's rule that a finger belongs to what it started on; it may be noticed on the short trackpad of layouts B and C.
- The Mac app asks macOS for its desktops twice a second during a session; the cost is unmeasured.
- All execution tasks are done; none is left unticked.
