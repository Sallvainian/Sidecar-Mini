---
title: 'Switch between Built-in and External Display from the phone'
type: feature
ticket: '1'
created: '2026-12-06'
status: done
baseline_revision: '51fe4fb94f01e2e6ab9943cdf079ad836ae44fc0'
route: 'full'
route_source: 'auto'
risk: 'medium'
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-duobook-parity/tickets/epic-display-choice/epic-display-choice.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/DESIGN.md
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg
  - Host/HostController.swift
  - Host/HostApp.swift
  - Host/Pipeline.swift
  - Host/ScreenCapture.swift
  - SidecarKit/Sources/SidecarKit/Wire.swift
  - Phone/PhoneApp.swift
  - Phone/InputDeck.swift
  - PhoneSimTests/SimulatorCheckUITests.swift
  - PhoneSimTests/StandInMac.swift
warnings: [oversized]
deferred:
  - summary: >-
      If macOS by itself stops the phone's display being a copy of the main display during a Built-in Display session, as it might when the phone is folded or turned, the Mac app saves External Display as the user's choice, and later connections and launches come up as an extra screen.
    evidence: |-
      Not shown to happen: no test may use the real Mac, and the code cannot say what macOS does to a copied display when that display changes size.
      By reading: once a second `refreshMirroring` asks macOS whether the phone's display mirrors another and hands the answer to `DisplayChoiceRule.found`, which saves
      a change found on a display that is streaming and has had the saved choice applied. A fold or a turn changes the size of the same display in place
      (`configure`, "resized in place"), the display stays streaming throughout, and nothing applies the saved choice again afterwards. A change macOS made by itself
      therefore looks the same as one the user made in System Settings. Before this ticket only a pick in the Mac menu was saved, so the copy came back with the next display.
      If true: the user picks Built-in Display, folds the phone, and from then on the phone is an extra screen until Built-in Display is picked again.
      What settles it: the last sentence of step 44 of `_bmad-output/test-artifacts/test-design/device-checklist.md`: fold or turn the phone during a Built-in Display
      session and see whether the phone still shows a copy and what the sheet outlines. If the copy is lost, the fix is to stop saving found changes while the display
      changes size and to apply the saved choice again once it has.
    location: >-
      Host/HostController.swift (refreshMirroring; the in-place resize branch of configure); SidecarKit/Sources/SidecarKit/DisplayChoice.swift (DisplayChoiceRule.found)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Traces:** E04-REQ-01, E04-REQ-02, E04-REQ-03, E04-REQ-04, E04-REQ-05, E04-REQ-06, E04-REQ-07, E04-REQ-08, E04-REQ-14, E04-REQ-15, E04-REQ-16, E04-REQ-17, E04-REQ-18, INV-1, INV-2, INV-3

**Problem:** The deck's Displays button is drawn "off", so only the Mac menu's "Use As" can switch the phone's screen between a mirror of the Mac's main display and an extra screen.

**Approach:** The Displays button opens a sheet over the deck with three pictured choices. A tap on Built-in Display or External Display asks the Mac, the Mac applies it and reports the choice it really has, and the sheet and the Mac menu both follow that report. The decisions live in SidecarKit so `swift test` proves them; the phone's side is proved by the GitHub simulator check against the stand-in Mac.

## Boundaries & Constraints

**Always:**
- INV-1: each new message takes a new `MessageType` code (14 to 17); codes 1 to 13 and their layouts stay byte for byte.
- INV-2: `Wire.protocolVersion` stays 1 (epic Decision 2026-12-05): both apps skip codes they do not know, so a mismatched pair connects with the sheet unmarked.
- INV-3: no new private Apple API. Mirroring uses the public calls already in `applyMirroring`; sheet pictures use public ScreenCaptureKit.
- The phone never marks a choice by itself: the outline follows only what the Mac reports (as the desktop strip's pill does).
- The Mac's current choice is what macOS says after each change, never what was asked for.
- Every connection, listener and timer in `Host/` and `Phone/` uses `.main`.
- Verification uses only `swift test`, compile checks and the GitHub simulator check. Nothing opens the Mac app, a simulator or a device on this Mac.

**Never:**
- Ticket 4.2's work: picking All Displays, the every-screen picture, taps and the trackpad across screens, All Displays in the Mac menu.
- A way to open the sheet while the phone is folded or flat (epic-more-menu adds it).
- Changes to the Arrange Displays window, to how the phone's screen is sized, or hand edits to `SidecarMini.xcodeproj`, `*/Info.plist`, `*.entitlements`.
- `CODE_SIGNING_ALLOWED=NO` on the Mac compile check.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E04-REQ-05, E04-REQ-07, E04-REQ-08 | Pick applied | current External, pick Built-in, macOS then reports the phone's display mirroring the main one (and the reverse) | current choice = the pick | No error expected |
| E04-REQ-16 | Pick not applied | current External, pick Built-in, macOS still reports no mirroring, or no display exists | current choice stays External and is reported again | No retry; logged |
| E04-REQ-02 | All Displays reaches the Mac | pick = All Displays | previous choice kept and reported | Ignored |
| E04-REQ-14 | Change from outside the app | phone's display found mirroring main / not | Built-in Display / External Display | No error expected |
| E04-REQ-14 | Mac menu item | each choice | Built-in ↔ "Mirror of Main Display", External ↔ "Extended Display", both ways | All Displays has no item yet |
| E04-REQ-15 | Saved choice | saved Built-in, External, none, or text this build does not know; old "mirror" setting true or false | the saved choice; none or unknown → Built-in when "mirror" is true, else External | Unknown text counts as none |
| E04-REQ-03 | Picture timing, fake clock | sheet opened at t, closed later | due at once on opening, then never more than 2 s apart; none once closed | No error expected |
| INV-1, E04-REQ-03, E04-REQ-14 | New messages | each of codes 14 to 17 | encodes and decodes back unchanged; a decoder without the code skips it; codes 1 to 13 unchanged | A malformed payload throws, as its neighbours do |

</intent-contract>

## Code Map

- `SidecarKit/Sources/SidecarKit/Wire.swift` -- `MessageType` (13 is the last code), `Message`, `encoded()`, `decode` (unknown code → nil). `DesktopList`/`DesktopRequest` are the model for a JSON message and its doc comment; `SoundFrame` for a binary one with a fixed, undeclared format.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- `desktops`/`onDesktops` (main queue) and `send(_: DesktopRequest)`: copy this shape for the choice, the pictures and the two requests.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift:64` -- `DeckButton.behaviour`: `.displays` is `.off`; make it `.actsOnLift`. `hasOnState` is already true for it.
- `SidecarKit/Sources/SidecarKit/SoundShare.swift`, `DesktopRules.swift` (`DesktopSendRule`) -- style for a small rule with a store or clock passed in.
- `SidecarKit/Tests/SidecarKitTests/WireTests.swift` -- `testTheDesktopRequestIsCode12AndRoundTrips`, `testABuildWithoutSoundReadsPastSoundMessages`, `testCodes1To10AreUnchangedAndTheVersionIsStill1`: models for the new wire tests. `DeckLayoutTests.swift:136` and `DeckTouchRuleTests.swift:165` list Displays as off.
- `Host/HostController.swift` -- `prefersMirroring` (saved as "mirror"), `setMirroring`, `applyMirroring`, `refreshMirroring` (1 s timer; `isMirroring` goes false when the pipeline is nil), `configure` (`if prefersMirroring { applyMirroring() }` after the display is up), `streaming()` (where the desktop list is first sent), `handle` (message switch), `promote` (new client → new `desktopRule`), `tearDown`.
- `Host/HostApp.swift:34` -- the "Use As" picker, bound to `isMirroring`/`setMirroring`.
- `Host/ScreenCapture.swift` -- `findDisplay` shows how an `SCDisplay` is looked up. Do not touch the running stream.
- `Phone/PhoneApp.swift` -- `PhoneModel.desktops` and where it is set and cleared (`accept`, `begin`, `incomingStateChanged`, `stateChanged`); `StreamScreen.showsMore`, the `MorePanel` overlay on `InputDeck`, `.onChange(of: laptop)`.
- `Phone/MorePanel.swift` -- the model for the sheet: title row with Done, three pictures with a 3-pt system-blue outline, `.isSelected`, swipe-down gesture, panel colour.
- `Phone/InputDeck.swift` -- `showsMore` binding, `onButtons(...)`, `act(_:)`; layouts B and C get both through `SideButtonDeck`, so no change there.
- `PhoneSimTests/StandInMac.swift` -- records every message (`messages`), `send(_:)` sends any message.
- `PhoneSimTests/SimulatorCheckUITests.swift` -- `testTheMorePanel` (model), `showTheDeckUprightForTheStrip`, `desktopRequests`, `waitUntil`, `keepScreenshot` + `Picture(path:)` + `shareOfSystemBlue`/`turnOfPicture`/`colour(in:at:screen:turn:)` (a picture the test takes itself is black; colours come from AXe's picture). Lines ~286, ~1074, ~1283 list Displays as a button "not built yet".
- `_bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg` -- kept local, absent from this worktree; readable at `/Users/sallvain/Projects/Sidecar-Mini/_bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg`.

## Tasks & Acceptance

**Execution:**
- [x] `SidecarKit/Sources/SidecarKit/Wire.swift` -- add `DisplayChoice` and codes 14 to 17 as in Design Notes, with doc comments in the file's style -- the four new messages.
- [x] `SidecarKit/Sources/SidecarKit/DisplayChoice.swift` (new) -- `DisplayChoiceRule` (after a pick, from an outside change, menu item both ways, saved choice) and `DisplayPictureRule` (open/closed and when pictures are due, clock passed in) -- every decision testable without a Mac.
- [x] `SidecarKit/Sources/SidecarKit/ClientSession.swift` -- hold and report the Mac's choice and each sheet picture on the main queue; send a pick and the pictures on/off request -- the phone's link.
- [x] `SidecarKit/Sources/SidecarKit/DeckLayout.swift` -- `.displays` acts on lift -- the button is wired.
- [x] `SidecarKit/Tests/SidecarKitTests/WireTests.swift`, `DisplayChoiceTests.swift` (new), `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` -- one test per matrix row; off buttons are now Apps and Microphone only -- proof.
- [x] `Host/DisplayPictures.swift` (new) -- one small JPEG of a display, by `SCScreenshotManager.captureImage(contentFilter:configuration:)` (macOS 14+) -- the sheet's pictures.
- [x] `Host/HostController.swift` -- one published current choice driven by `DisplayChoiceRule`; apply a pick from the phone or the menu, read macOS back, save, tell the phone; tell the phone on connect and on each change `refreshMirroring` finds; start and stop sheet pictures on the phone's request by `DisplayPictureRule`; a new client starts with pictures off -- the Mac's side.
- [x] `Host/HostApp.swift` -- "Use As" shows and sets the choice through the rule's menu mapping; names unchanged -- sheet and menu agree.
- [x] `Phone/DisplaysSheet.swift` (new) -- the sheet, per Design Notes -- E04-REQ-02, -04, -17.
- [x] `Phone/PhoneApp.swift`, `Phone/InputDeck.swift` -- model keeps the choice and pictures like `desktops`; Displays button opens the sheet and shows "on"; opening asks for pictures, any closing asks to stop them; the sheet closes when the deck goes -- E04-REQ-01, -03, -05, -06.
- [x] `PhoneSimTests/SimulatorCheckUITests.swift`, `PhoneSimTests/StandInMac.swift` -- tests under `// MARK: - Displays sheet` for every "Simulator check" row of the story's Verification table; fix the three "not built yet" lists -- E04-REQ-18.
- [x] `AGENTS.md`, `.github/workflows/tests.yml` (comments only), `_bmad-output/test-artifacts/test-design/device-checklist.md` -- what is now tested, what is untested, and hands-on steps for the story's "the user tries this himself" list -- keeps the project's own record true.
- [x] `project.yml` -- leave unchanged and run `xcodegen generate` -- the generated project lists the new source files.

**Acceptance Criteria:**

Each is proved by the simulator check against the stand-in Mac unless it says otherwise. What the real Mac does with these messages is the matrix above (logic tests) plus the user's own try.
- E04-REQ-01: WHEN the user taps the Displays button, the phone app shall open the Displays sheet.
- E04-REQ-01: WHILE the Displays sheet is open, the Displays button shall show system blue.
- E04-REQ-17: WHILE the Displays sheet is open, the Displays button shall report itself selected to VoiceOver.
- E04-REQ-02: The Displays sheet shall show All Displays, Built-in Display and External Display, in that order, each with its name under a picture.
- E04-REQ-02: The Displays sheet shall show All Displays "off".
- E04-REQ-02: WHEN the user taps the "off" All Displays choice, the phone app shall send the Mac nothing.
- E04-REQ-03: WHEN the Displays sheet opens, the phone app shall ask the Mac to start sheet pictures.
- E04-REQ-03: WHEN the Displays sheet closes, the phone app shall ask the Mac to stop sheet pictures.
- E04-REQ-03: WHILE the Mac has sent a picture for Built-in Display and one for External Display, each of the three choices shall show a picture.
- E04-REQ-04: The Displays sheet shall outline in system blue the choice the Mac last reported.
- E04-REQ-04: IF the Mac has not reported a choice, THEN the Displays sheet shall outline no choice.
- E04-REQ-05: WHEN the user taps Built-in Display or External Display, the phone app shall send the Mac that pick once.
- E04-REQ-05: WHEN the user taps a choice, the phone app shall keep the Displays sheet open.
- E04-REQ-06: WHEN the user taps Done, the phone app shall close the Displays sheet.
- E04-REQ-06: WHEN the user swipes the sheet down, the phone app shall close the Displays sheet.
- E04-REQ-06: WHEN the Displays sheet closes, the phone app shall send the Mac no pick.
- E04-REQ-14: WHEN the Mac reported Built-in Display before the sheet opens, the Displays sheet shall outline Built-in Display on opening.
- E04-REQ-14: WHEN the Mac reports another choice while the sheet is open, the Displays sheet shall outline that choice within two seconds.
- E04-REQ-16: IF the Mac reports the previous choice after a pick, THEN the Displays sheet shall keep outlining the previous choice.
- E04-REQ-17: Each sheet choice shall carry a VoiceOver label with its name.
- E04-REQ-17: The outlined choice shall report itself selected to VoiceOver.
- E04-REQ-17: The sheet choices shall carry the test identifiers `displays-all`, `displays-builtin` and `displays-external`.
- E04-REQ-18: The simulator check shall open the sheet with the Displays button and find all three choices.
- E04-REQ-18: The simulator check shall tap Built-in Display, then External Display, and confirm the stand-in Mac received each pick.
- E04-REQ-18: The simulator check shall confirm the sheet outlines the choice the stand-in Mac reports.
- INV-2: `Wire.protocolVersion` shall read 1 (by `grep`).

## Implementation Notes

Implemented 2026-12-06. Nothing is committed.

**What was verified, and how**
- `cd SidecarKit && swift test`: 352 tests, 0 failures. New: `DisplayChoiceTests.swift` (one test per matrix row, the sheet's sizes and the picture size) and seven tests in `WireTests.swift` for codes 14 to 17.
- `xcodegen generate`: project generated; `git status --porcelain -- '*/Info.plist' '*.entitlements'` prints nothing.
- `grep -n "protocolVersion = 1" SidecarKit/Sources/SidecarKit/Wire.swift`: one line (line 13).
- Compile checks: SidecarPhone (unsigned), SidecarHost and SidecarViewer (signed, team W778837A9L, in this worktree's own DerivedData folder, never opened) all BUILD SUCCEEDED; SimulatorCheck `build-for-testing` TEST BUILD SUCCEEDED.
- The simulator tests are compiled and have not run: they run on GitHub when this is pushed. Nothing in `Host/` has run.

**Decisions made while building**
- The sheet covers the whole deck, as `MorePanel` does and as IMG_0192 shows, so the Displays button lies under it while it is open. Its system blue therefore cannot be read from a picture. The simulator check proves the button "on" through the selected state it reports, which the same line of `DeckButtonView.updateAppearance` sets together with the blue, exactly as for the More button. See the Plan Change Log.
- `DisplaysSheetLayout` (the sheet's sizes) and `DisplayPicture.size(forWidth:height:)` (the 480-pixel rule) were added to SidecarKit beside the two rules, so the app and the simulator check use one set of numbers and `swift test` covers them. `DisplayChoiceSendRule` holds "tell the phone when the choice differs from the last one sent, and always after its own pick".
- The Mac does not ask macOS to change mirroring when macOS already reports the wanted state, so picking the current choice does not make the displays reconfigure.
- After a pick from the phone the Mac reports its choice even with no display to apply it to; every other report waits until the display is streaming, as the desktop list does.
- While the phone's display is a copy of the main display and macOS offers no picture of the copy, External Display's picture is the main display's picture.
- The sheet also closes when another session takes the place of the one it was opened in. A choice text this build does not know (from a later build) is a decoding error, which ends the session, as the Design Notes' "decodes it strictly" implies.
- Simulator check: two new tests under `// MARK: - Displays sheet`; the fold test now also checks that the sheet closes with the deck and asks the Mac to stop its pictures; the layout B and layout C tests open and close the sheet where they used to check Displays was off; the layout A zoom test checks a tap on the Zoom pair does not open the sheet under it. 39 tests in all (`grep -c "    func test"`).

**Untested, for the user to try** (steps 39 to 44 of `device-checklist.md`): everything the real Mac does. In particular: whether macOS reports the new mirroring state at once after the change (if it lags, the phone is first told the old choice and the look a second later corrects it); whether macOS offers a picture of a display that is a copy; whether folding or turning the phone during a Built-in Display session keeps the copy (if macOS drops it, the Mac app takes that for a change made elsewhere and saves External Display); what taking two pictures a second costs while the sheet is open.

## Plan Change Log

- 2026-12-06: Acceptance criterion "WHILE the Displays sheet is open, the Displays button shall show system blue" is proved by the button reporting itself selected, not by reading blue from a picture. Trigger: the sheet covers the deck (Design Notes: "A SwiftUI overlay on the deck, as `MorePanel` is"), so the button is not visible while the sheet is open. No code was left out: the button is told it is on and draws blue under the sheet.
- 2026-12-06: Added to SidecarKit beyond the task list: `DisplaysSheetLayout`, `DisplayPicture.size(forWidth:height:)`, `DisplayChoiceSendRule`. Trigger: the plan's "The decisions live in SidecarKit so `swift test` proves them".

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 4 findings — high 0, medium 0, low 3, false 0, maybe-false 1
- findings:
  - `[maybe-false]` `[defer]` A copy of the main display that macOS drops without being asked, as it might when the phone is folded or turned and its display changes size in place, is saved as the user's choice (E04-REQ-15) — the code does save any change found on a streaming display that had the saved choice applied (`refreshMirroring` → `DisplayChoiceRule.found`), and nothing applies the saved choice again after an in-place resize. Whether macOS ever drops the copy by itself cannot be told from the code, and no test may use the real Mac. Settled by the last sentence of checklist step 44. If true it is medium: one tap on Built-in Display puts it right, but the choice is lost for later sessions until then. Its fix adds a rule method and guards a state not shown to happen, so it is no patch. Deferred as medium (unverified).
  - `[low]` `[reject]` While Built-in Display is chosen, the External Display picture is the same as the Built-in Display picture (the reviewer cites the epic's E04-REQ-02, "a picture of what it shows", and IMG_0192) — real: the phone's display is then a copy of the main display, and `takeDisplayPicturesIfDue` sends its picture, or the main display's, under External Display. The intent itself sets this: this story's E04-REQ-03 names the pictures as "the main display and the phone's screen", and its E04-REQ-02 asks for "its name under a picture". Rejected as the story's own choice; named under residual risks so the user can judge it on the real phone.
  - `[low]` `[reject]` Sheet pictures are sent without the check that holds back video and sound when the link is backed up — real: `takeDisplayPicturesIfDue` never looks at `client.pendingBytes`, where `Pipeline` holds back past `FrameDropper.backlogLimit`. It needs a link that is already stalled while the sheet is open, and the pictures are two small JPEGs a second: unlikely in everyday use, and the fix adds a guard. Not fixed.
  - `[low]` `[patch]` `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` still listed Displays among the icons "a later change wires" — real, a stale comment. Fixed: the comment now names Apps and Microphone only. Applied in the main session: re-engaging the implementing agent would have meant waiting on a notification, which this unattended run cannot do.

## Design Notes

**Wire (INV-1).** `DisplayChoice: String` with raw values `all`, `builtIn`, `external`.
- 14 `displayChoice`, Mac → phone, JSON `{"choice":"builtIn"}`.
- 15 `displayChoiceRequest`, phone → Mac, JSON `{"choice":"external"}`.
- 16 `displayPicturesRequest`, phone → Mac, JSON `{"on":true}`.
- 17 `displayPicture`, Mac → phone, `[u8 which][JPEG bytes]`, which = 0 all, 1 builtIn, 2 external.
A build that knows a code decodes it strictly, as `DesktopRequest` is; later versions add only optional fields.

**One truth on the Mac.** A pick (sheet or menu) is applied, then the phone display's mirroring is read back and `DisplayChoiceRule` names the current choice: that is published, saved and sent. A change `refreshMirroring` finds counts as the last choice too (the epic's E04-REQ-14 calls it "the choice changes"), but is saved only while streaming and after the saved choice was applied to that display; otherwise a new display, extended until then, or a torn-down one would overwrite the saved choice. Save under a new key; read the old "mirror" only as the fallback. Send the phone the choice whenever it differs from the last one sent to this client.

**Pictures.** `DisplayPictureRule.interval` = 1 s. Built-in's picture is the main display, External's is the phone's display, each a JPEG at most 480 px on its longer side. No capture starts while one is running. This story sends none tagged `all`; the All Displays tile draws the other two side by side, as in IMG_0192.

**Sheet.** A SwiftUI overlay on the deck, as `MorePanel` is: title "Displays", Done, three tiles, the outlined one with `MorePanel`'s 3-pt system-blue border. All Displays at 0.35 opacity and disabled. It closes on Done, a swipe down, the deck going away and the session ending; touches on the Mac picture go to the Mac as always.

**Simulator proof of colour and pictures.** The stand-in Mac sends plain-colour JPEGs (say red for Built-in, green for External); the test reads tile and outline colours from AXe's picture with the existing helpers.

## Verification

**Commands:**
- `cd SidecarKit && swift test` -- expected: all pass, including the new Wire, choice-rule and picture-timing tests.
- `xcodegen generate && git status --porcelain -- '*/Info.plist' '*.entitlements'` -- expected: project generated, no tracked file changed.
- `grep -n "protocolVersion = 1" SidecarKit/Sources/SidecarKit/Wire.swift` -- expected: one line.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarPhone -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` -- expected: BUILD SUCCEEDED.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarHost -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, signed, in this folder's own build location. It compiles only; the result is never opened.
- `xcodebuild -project SidecarMini.xcodeproj -scheme SidecarViewer -destination 'platform=macOS' build` -- expected: BUILD SUCCEEDED, signed, never opened (it shares `ClientSession`).
- `xcodebuild -project SidecarMini.xcodeproj -scheme SimulatorCheck -destination 'generic/platform=iOS Simulator' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= build-for-testing` -- expected: TEST BUILD SUCCEEDED. It compiles the simulator tests and runs nothing.

**Manual checks (if no CLI):**
- The simulator tests run on GitHub when this work is pushed. Report them as compiled and not run.
- Untested, for the user to try on the real Mac: the phone's screen really switches to a mirror and back within 2 s; the sheet's pictures show the main display and the phone's screen and keep up; the Mac menu's "Use As" follows a pick, and a change in the menu or System Settings moves the outline within 2 s; the choice is applied again after a reconnect and a Mac app restart; the sheet in laptop pose on the real hinge.

## Auto Run Result

Status: built

**Summary.** The deck's Displays button now opens a sheet over the deck with three pictured choices: All Displays (faint, not yet available), Built-in Display and External Display. A tap on Built-in Display or External Display asks the Mac for it (new message, code 15). The Mac asks macOS to make the phone's screen a copy of the main display or an extra screen, then asks macOS what the phone's display is really doing, and that answer is the choice: shown in the Mac menu's "Use As", saved for the next connection and launch, and sent to the phone (code 14). The sheet's blue outline follows only what the Mac reports, so a pick that did not work leaves the outline where it was. While the sheet is open the phone asks for pictures (code 16) and the Mac sends two small ones about once a second (code 17); closing the sheet, by Done, a swipe down, the deck going away or the session changing, asks the Mac to stop. `Wire.protocolVersion` is still 1.

**Files changed.**
- `SidecarKit/Sources/SidecarKit/Wire.swift` — the three choices and message codes 14 to 17.
- `SidecarKit/Sources/SidecarKit/DisplayChoice.swift` (new) — the decisions: the choice after a pick, after a change made elsewhere and after a restart; the matching "Use As" item; when the phone is told; when pictures are due and how large they are; the sheet's sizes.
- `SidecarKit/Sources/SidecarKit/ClientSession.swift` — receives the choice and the pictures, sends a pick and the pictures on/off request.
- `SidecarKit/Sources/SidecarKit/DeckLayout.swift` — Displays is no longer an "off" button.
- `SidecarKit/Sources/SidecarKit/DeckTouchRule.swift` — one comment corrected (review).
- `SidecarKit/Tests/SidecarKitTests/DisplayChoiceTests.swift` (new), `WireTests.swift`, `DeckLayoutTests.swift`, `DeckTouchRuleTests.swift` — the logic tests.
- `Host/HostController.swift` — one current choice for the menu and the phone; applies a pick, reads macOS back, saves, tells the phone; sheet pictures on request.
- `Host/HostApp.swift` — "Use As" shows and sets that same choice; its two names are unchanged.
- `Host/DisplayPictures.swift` (new) — takes one small picture of a display with macOS's public screenshot call.
- `Phone/DisplaysSheet.swift` (new) — the sheet.
- `Phone/PhoneApp.swift`, `Phone/InputDeck.swift` — keep the Mac's choice and pictures, open and close the sheet, ask for pictures and for them to stop.
- `PhoneSimTests/SimulatorCheckUITests.swift`, `PhoneSimTests/StandInMac.swift` — two new simulator tests for the sheet (39 in all); the fold test, the layout A, B and C tests and one Zoom test now expect a working Displays button.
- `AGENTS.md`, `.github/workflows/tests.yml` (comments only), `_bmad-output/test-artifacts/test-design/device-checklist.md` — what is tested and untested; hands-on steps 39 to 44.

**Review findings** (quick: one reviewer, 4 findings; every row is in the Review Triage Log).
- Patches applied: 1 — 0 high, 0 medium, 1 low: a comment that still called Displays a button not built yet.
- Deferred: 1 — if macOS by itself drops the copy when the phone is folded or turned, External Display would be saved as the user's choice (medium, unverified; checklist step 44 settles it).
- Rejected: 2.
  - While Built-in Display is chosen, External Display's picture is the same as Built-in Display's: real, but it is what this story asks for (pictures of "the main display and the phone's screen").
  - Sheet pictures skip the hold-back that video and sound obey on a backed-up link: real, but it takes a stalled link with the sheet open, and the fix adds a guard.

**Follow-up review recommendation: false.** Patched this pass: 0 high, 0 medium, 1 low. A first pass asks for another review after a patched high or two patched mediums.

**Verification performed** (on the patched code).
- `cd SidecarKit && swift test` — 352 tests, 0 failures. Every row of the case table has a test that ran and passed.
- `xcodegen generate` — project generated; no tracked `Info.plist`, entitlements file or `project.yml` changed.
- `grep -n "protocolVersion = 1" SidecarKit/Sources/SidecarKit/Wire.swift` — one line (INV-2).
- Phone app compile (`SidecarPhone`, unsigned) — BUILD SUCCEEDED.
- Mac app compile (`SidecarHost`, signed, in this folder's own build location, never opened) — BUILD SUCCEEDED.
- Viewer compile (`SidecarViewer`, signed, never opened) — BUILD SUCCEEDED.
- Simulator tests compile (`SimulatorCheck`, `build-for-testing`) — TEST BUILD SUCCEEDED. Nothing was run.

**Residual risks.**
- The simulator tests are compiled and not run: the two new ones and the five changed ones. GitHub runs them when this is pushed. The acceptance criteria that name the simulator check are met in code only until then. One of them, the Displays button showing blue while the sheet is open, is checked through the "selected" state the button reports, because the sheet covers the button.
- Everything on the real Mac is UNVERIFIED, for the user to try with checklist steps 39 to 44: that the phone's screen really switches within 2 s, that the pictures show and keep up, that the Mac menu and System Settings move the outline, and that the choice comes back after a reconnect and a restart.
- The deferred item above: folding or turning the phone during a Built-in Display session may lose the choice.
- While Built-in Display is chosen, the Built-in Display and External Display pictures look the same. DuoBook's sheet shows a different picture under External Display.
- A later build that sends a choice name this build does not know ends the session (the plan's strict decoding).
- Observation, not changed: `_bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md` (lines 120 and 211) still lists Displays among the buttons drawn "off" until a later epic.
