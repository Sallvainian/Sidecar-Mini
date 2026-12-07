---
type: epic
title: "The phone opens Mac apps from a launcher"
parent: "initiative-duobook-parity"
covers: ["CAP-6"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0191.jpg
  - _bmad-output/initiative-duobook-parity/local/duobook-findings.md
companions:
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/ux-epic-app-launcher.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/DESIGN.md
after: []
refined: true
risk: medium
status: done
---

# The phone opens Mac apps from a launcher

## Description

The Apps button opens a sheet listing the Mac's apps with icons, a search field, an editable My Apps section and All Apps; tapping an app opens it on the screen the phone shows. DuoBook's sheet, as the user's photo local/inputs/IMG_0191.jpg shows it, is the model.

## Outcome

The user starts any Mac app from the phone.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

Look and feel (sizes, badges, animation, the "Couldn't open" message's place and timing) come from the UX design pass this epic gets before its stories are detailed; these lines say what must hold.

- **E06-REQ-01 — Apps button:** WHEN the user taps Apps in the deck, the phone app shall open the launcher sheet over the deck.
- **E06-REQ-02 — Sheet header:** The launcher sheet shall show the title "Apps on" with the Mac's name, an Edit button, a Done button and a "Search apps" field.
- **E06-REQ-03 — Two sections:** The launcher sheet shall show My Apps above All Apps, each as a grid of app icons with the app name below.
- **E06-REQ-04 — Fresh list:** WHEN the launcher sheet opens, the phone app shall ask the Mac for its current list of apps.
- **E06-REQ-05 — Mac sends apps:** WHEN the phone asks for apps, the Mac app shall send every app in its Applications folders with its name and icon.
- **E06-REQ-06 — All Apps order:** The launcher sheet shall list All Apps in alphabetical order of app name.
- **E06-REQ-07 — Search:** WHILE the search field holds text, the launcher sheet shall show only the apps whose names contain that text.
- **E06-REQ-08 — Tap to open:** WHEN the user taps an app outside Edit mode, the phone app shall ask the Mac to open that app.
- **E06-REQ-09 — Opens on the phone's screen:** WHEN the phone asks for an app that is not running, the Mac app shall open it on the screen the phone shows.
- **E06-REQ-10 — Comes forward:** WHEN the phone asks for an already running app, the Mac app shall bring its front window forward on the screen the phone shows.
- **E06-REQ-11 — Close:** WHEN the user taps Done outside Edit mode or swipes the sheet down, the phone app shall close the launcher sheet.
- **E06-REQ-12 — My Apps kept:** The phone app shall keep the user's My Apps edits when the phone app restarts.
- **E06-REQ-13 — No answer:** IF the Mac sends no app list within 5 s of the sheet opening, THEN the launcher sheet shall say the Mac sent no apps.
- **E06-REQ-14 — Deck goes away:** WHEN the deck goes away, the phone app shall close the launcher sheet.
- **E06-REQ-15 — Accessibility:** Each app in the launcher sheet shall carry its app name as its VoiceOver label.
- **E06-REQ-16 — Simulator check:** The GitHub simulator check shall cover the sheet, search, My Apps after a restart, and a tap reaching the stand-in Mac.
- **E06-REQ-17 — Edit badges:** WHEN the user taps Edit, the launcher sheet shall badge each My Apps app with a minus and each All Apps app with a plus.
- **E06-REQ-18 — Remove:** WHEN the user taps a minus badge, the phone app shall remove that app from My Apps.
- **E06-REQ-19 — Add:** WHEN the user taps a plus badge, the phone app shall add that app to My Apps.
- **E06-REQ-20 — Reorder:** WHEN the user drags an app within My Apps in Edit mode, the phone app shall move it to where the finger lifts.
- **E06-REQ-21 — End editing:** WHEN the user taps Done in Edit mode, the phone app shall end Edit mode.
- **E06-REQ-22 — Starting apps:** The launcher sheet shall start My Apps with Finder, Safari, Google Chrome, Mail, Messages, Notes, Calendar and Photos, in that order.
- **E06-REQ-23 — Starting app missing:** IF a starting app is not installed on the Mac, THEN the launcher sheet shall leave it out of My Apps.
- **E06-REQ-24 — Close after tap:** WHEN the user taps an app outside Edit mode, the phone app shall close the launcher sheet.
- **E06-REQ-25 — Could not open:** IF the Mac cannot open the tapped app, THEN the phone app shall show "Couldn't open" followed by the app's name.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Open a Mac app from the phone: Apps button, the sheet with the starting My Apps and All Apps from the Mac, search, a tap that opens the app on the phone's screen, the no-answer and couldn't-open messages, checks updated; the Mac-side rules (which apps, target screen, window placement, open result) moved into SidecarKit and tested there; real opening on the Mac left for the user to try | E06-REQ-01, E06-REQ-02, E06-REQ-03, E06-REQ-04, E06-REQ-05, E06-REQ-06, E06-REQ-07, E06-REQ-08, E06-REQ-09, E06-REQ-10, E06-REQ-11, E06-REQ-13, E06-REQ-14, E06-REQ-15, E06-REQ-16, E06-REQ-22, E06-REQ-23, E06-REQ-24, E06-REQ-25 | INV-1, INV-2, INV-3 | — |
| **S2** | Keep favourites in My Apps: Edit mode with minus and plus badges, dragging to reorder, Done ends editing, edits kept after a restart | E06-REQ-02, E06-REQ-03, E06-REQ-07, E06-REQ-11, E06-REQ-12, E06-REQ-15, E06-REQ-16, E06-REQ-17, E06-REQ-18, E06-REQ-19, E06-REQ-20, E06-REQ-21 | — | — |

## Done when

- The sheet lists every app in the Mac's Applications folders with its icon.
- Search narrows the list as the user types.
- My Apps keeps the user's edits after the app restarts.
- A tapped app opens, or comes forward, on the screen the phone shows; SidecarKit tests prove the target screen and window placement, and the user tries the real opening himself.
- The GitHub simulator check covers the sheet, search, My Apps and a tap that reaches the stand-in Mac, and passes.

## Boundaries

- Touch point: the Apps button comes from epic-laptop-deck, which draws it and leaves this epic to wire its action.
- Touch point: the "…" menu's Apps item; owner: epic-more-menu, which opens this sheet.
- Non-goal: quitting or hiding apps.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-6) and Notes
- input — _bmad-output/initiative-duobook-parity/local/inputs/IMG_0191.jpg (DuoBook's launcher sheet on the iPhone Duo; kept off GitHub)
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md, row Apps
- design — _bmad-output/initiative-duobook-parity/tickets/epic-app-launcher/ux-epic-app-launcher/EXPERIENCE.md (wins on conflict), DESIGN.md and mockups/
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, section State Patterns (the deck's Apps button, its "on" state and when panels close)

## Notes

- Decision (2026-12-05): No epic PRD: the initiative's Decisions, the DuoBook photo and the user's answers below settle the behaviour, at personal-project stakes.
- Decision (2026-12-05): A UX design pass (Sally, ux-epic) comes before the stories are detailed, because the user's look-and-feel bar is high; the two story entries stay thin until it finishes.
- Decision (2026-12-05): Edit mode: a minus badge removes an app from My Apps, dragging reorders it, apps in All Apps show a plus badge to add them, and Done ends editing (user).
- Decision (2026-12-05): My Apps starts with Finder, Safari, Google Chrome, Mail, Messages, Notes, Calendar and Photos, skipping any not installed on the Mac (user).
- Decision (2026-12-05): The sheet closes after the user taps an app, so the user sees it open (user).
- Decision (2026-12-05): An app that fails to open shows "Couldn't open <name>" on the phone; nothing else changes (user).
- Decision (2026-12-05): "Applications folders" means /Applications, /System/Applications and ~/Applications, with their subfolders such as Utilities (user confirmed).
- Decision (2026-12-05): All Apps is in alphabetical order and also lists apps in My Apps; search matches any part of a name, ignoring upper and lower case, in both sections (user confirmed).
- Decision (2026-12-05): My Apps is saved on the phone; the sheet closes when the deck goes away, as the More panel does (user confirmed).
- Decision (2026-12-05): No `Wire.protocolVersion` raise under INV-2: an older Mac ignores the new messages (`Message.decode` returns nil for unknown types), and E06-REQ-13 tells the user (user confirmed).
- Decision (2026-12-05): Two stories in build order: S1 open a Mac app from the phone; S2 keep favourites in My Apps (user approved). S1 goes first because window placement is the riskiest part; S2 has its own failure modes and is phone-only.
- Decision (2026-12-05): S1 starts once the laptop deck's story 1.1 is done, not the whole deck epic: story 1.1 draws the Apps button greyed out for this epic to wire (user).
- Decision (2026-12-05): While the phone shows All Displays (epic-display-choice), an app opened from the launcher opens on the screen the Mac pointer is on; in today's Mirror mode it opens on the Mac's main screen, which the phone shows (user).
- Assumption: Icons travel as 180-pixel pictures, as DuoBook's do, after the names, so the Mac picture keeps moving while they load.
- Decision (2026-12-05): No story needs a person, applying the initiative's Decision of 2026-12-05 ("No story needs a person; every story is hitl = false and is proven by automated checks only"): story 1 is now hitl = false like story 2, and both are proven only by SidecarKit tests, the GitHub simulator check and the device check on the real Mac and iPhone. Measurable stand-ins: Laptop layout On replaces bending the real phone; the app being the front app with its front window inside the phone's display replaces "the user sees it open"; a placeholder app with no program inside replaces an app that fails to open.
- Decision (2026-12-05): The simulator check folds the iPhone Duo simulator with AXe (axe hinge set <angle> --udid <UDID>) instead of PhoneSimTests/SimulatorHinge.swift, following the initiative's Decision of 2026-12-05; story 1's fold check names AXe and inherits the switch from laptop deck story 1.1; story 2 does not fold.
- Decision (2026-12-05): No check uses the real iPhone, applying the initiative's Decision of 2026-12-05 that replaces the real-iPhone part of the no-person Decision and the cable Decision: story 1's real-Mac checks run on this Mac, not GitHub, with the phone app in the iPhone Duo simulator connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe, and measured by the same Mac-side scripts (window position, app count, placeholder app). AXe bending the simulator replaces the real hinge sensor; no step uses the cable, microphone or speaker. UNVERIFIED that the simulator app can pair with the real Mac app; story 1 proves it. hitl stays false.
- Decision (2026-12-05): The epic's UX design (ux-epic-app-launcher) is final and adopted; its EXPERIENCE.md wins on conflict. It settles the parked plus-badge question (an All Apps app already in My Apps shows a grey tick) and confirms that Done in Edit mode leaves the sheet open and a tap in Edit mode does not open the app.
- Decision (2026-12-05): Both stories are Refined Stories (story files in tickets/), hitl = false.
- Decision (2026-12-05): No test uses the user's Mac, applying the initiative's Decision of 2026-12-05 that replaces every local check: story 1's local check rows are deleted; the Mac-side decisions (which apps, sending order, target screen, window placement, open result) move into SidecarKit and are proven by swift tests; the app really opening, coming forward or failing on the Mac is listed in story 1 as untested for the user to try. Story 2 had no local check. The only checks are SidecarKit tests, the compile checks and the GitHub simulator check. hitl stays false.
- Assumption: UNVERIFIED that the Mac app can place a newly opened app on the phone's screen and move an open app's front window there with its Accessibility permission; if it needs private API, INV-3 applies.
- Closure check (2026-12-07): done, with no fix required first. Checked on the loop's branch at `f59f947`, the same files as pull request 7 (`feat/app-launcher`, `9a08f63`). Two separate reads of the code, one of opening an app (story 1) and one of Edit mode (story 2), each followed every requirement from the touch or the incoming message to its effect and to the test that proves it: all 25 requirements have code behind them, every dated Decision above that fixes behaviour is followed, and the three invariants hold (`Wire.swift` only gained lines, 130 added and none removed, the new message codes being 20 to 24, and a logic test shows a build that knows codes up to 19 reading past them; `Wire.protocolVersion` is still 1; `Host/CGVirtualDisplay.h` is unchanged, and the Mac finds, opens and moves apps with macOS's public calls, moving a window through the Accessibility permission, which settles the Assumption above as far as reading can: no private API is used, and whether the move works is still untried). The Mac opens only an app in the list it last sent that phone. Nothing was built that Boundaries rules out: nothing quits or hides an app, and the "…" menu's Apps item is not built. Requirements less than fully shown. E06-REQ-16: the fourteen launcher tests of the simulator check are written, check real things and are run by the GitHub workflow, and have never run to the end (next Decision). E06-REQ-05, E06-REQ-09, E06-REQ-10 and the Mac's side of E06-REQ-25: the Mac app looking through its Applications folders, drawing icons, opening an app and moving its window is compiled and untested, as the Decision of 2026-12-05 above ("No test uses the user's Mac") says it would be; the rules behind them (which entries are listed, names before icons, which screen, where the window goes, the answer to an open request) are proven by logic tests on lists and screen frames written out by hand. E06-REQ-11, E06-REQ-14 and E06-REQ-24 have simulator tests only, no logic test. E06-REQ-12: logic tests prove each edit saved and read back on a settings store of the test's own; the phone's real settings surviving a real restart is shown only by a simulator test. E06-REQ-18 and E06-REQ-20: the rule for a touch on My Apps is proven by logic tests; that iOS hands a tap on a minus and a drag to the clear view lying over My Apps, and that the list stands still under a drag, cannot be told by reading (DW-32). The logic tests pass: 460 run with 0 failures, on this branch and in the short job of GitHub run 47797587444 on `9a08f63`, where the Mac app, the viewer and the phone app also compile. The Claude review, run 47797587705 on `9a08f63`, found "no blocking issues". `Done when` lines 1 to 4 hold in the code and the logic tests; the real opening that line 4 leaves to the user is device-checklist steps 59 to 63, and steps 64 to 66 are how the sheet looks, dragging in Edit mode and My Apps after a restart against the real Mac's list. No retrospective was written: the owner does not want one run.
- Decision (2026-12-07): The simulator check does not hold up closing this epic, by the owner's decision of 2026-12-06 recorded in epic-mac-sound's Notes ("No, we're not waiting 50 minutes ever." and "If it's unrelated to the app, we move forward."). What the check showed when the epic closed: no run with the launcher tests has finished, so `Done when` line 5's "and passes" and E06-REQ-16 are not shown. The run on story 1's commit `3ca97b0` (the simulator job of run 47784380599) was cancelled when story 2's commit was pushed; the run on `9a08f63` (the simulator job of run 47797587444) was still going when the epic closed. Its result is read when it lands: a failure that is or may be the app's is fixed in the next pull request. Read first: the four tests of Edit mode, because a failure there may mean a tap on a minus or a drag does not work in the running app (DW-32), and the ten of story 1, because story 2 changed how My Apps' apps are placed outside Edit mode too and those ten are the only check of it (DW-31).
- Not blocking, left as follow-ups (2026-12-07): the deferred-work ledger lists DW-31 to DW-33 as open. For the owner to judge on the phone: a swipe down closes the sheet only when it starts on the sheet's top (the grabber, the title) or on a message, and on the list of apps it scrolls the list. E06-REQ-11 and `EXPERIENCE.md` line 91 say "a swipe down on the sheet"; its lines 64 and 175 say the list scrolls and its Checks line 308 says "from the grabber", and that is what was built (checklist step 64). In Edit mode the touch area of a minus or a plus, 44 by 44 pt, reaches 13 pt up into the name of the app in the row above, so a tap on the lower left of that name takes out or adds the app below it; `EXPERIENCE.md` line 161 says a tap on a name away from its badge does nothing. It is built on purpose and a logic test holds it (checklist step 65). A tap on an app in the moment the Mac is setting the phone's display up anew shows "Couldn't open" for an app that is fine. The two reads also found, UNVERIFIED beyond them: the eight starting apps are found by their English names, so a Mac set to another language may show fewer of them; an app My Apps holds that this Mac does not list cannot be taken out while connected to this Mac; the list does not scroll while an app is held, so with more rows in My Apps than fit an app cannot be dragged to a row out of sight; with text in the search field in Edit mode a drag that begins on an app of My Apps scrolls the list where the design says it does nothing, and the app does not move; the Mac looks through its three folders again at every opening of the sheet; while an app is dragged every movement of the finger works out the whole list again (DW-33). Each story had one quick review pass, and story 2's change was marked oversized. How the sheet looks with a real Mac's apps and icons, the iPhone's keyboard under the list, the vibration and how a drag feels are untested by anything and are the user's own tries.
