---
type: epic
title: "The \"…\" menu holds DuoBook's items"
parent: "initiative-duobook-parity"
covers: ["CAP-8"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
  - _bmad-output/initiative-duobook-parity/local/duobook-findings.md
companions:
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/EXPERIENCE.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-more-menu/ux-epic-more-menu/DESIGN.md
  - _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md
after: ["epic-laptop-deck"]
refined: true
risk: medium
---

# The "…" menu holds DuoBook's items

## Description

The More button opens a menu with Apps, Dictate, Type, Copy, Paste, Dictation History, Send Photos & Videos or Files to the Mac's Downloads, Display, Quality, Ask Siri, and the layout picker from epic-laptop-deck.

## Outcome

The user reaches every DuoBook action from one menu.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Requirements

How each item looks and acts, and how a check finds it, is in [the More menu EXPERIENCE.md](ux-epic-more-menu/EXPERIENCE.md) (it wins on conflict). The More panel these items join, and its layout picker, are described in [EXPERIENCE.md, More panel and layout picker](../epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md#more-panel-and-layout-picker).

- **E08-REQ-01 — Menu items:** The More panel shall list Apps, Dictate, Type, Copy, Paste, Dictation History, Send Photos & Videos or Files, Display, Quality and Ask Siri.
- **E08-REQ-02 — Deck items kept:** The More panel shall keep the layout picker, the three-finger swipe setting and the "Connection and screen" row from epic-laptop-deck.
- **E08-REQ-03 — Apps:** WHEN the user taps Apps, the phone app shall open the app launcher that epic-app-launcher adds.
- **E08-REQ-04 — Dictate:** WHEN the user taps Dictate, the phone app shall start dictation as the Microphone button does.
- **E08-REQ-05 — Dictation History:** WHEN the user taps Dictation History, the phone app shall open the dictation history that epic-dictation adds.
- **E08-REQ-06 — Display:** WHEN the user taps Display, the phone app shall open the Displays sheet that epic-display-choice adds.
- **E08-REQ-07 — Unbuilt items:** WHILE an item's owning epic is not built, the More panel shall show that item "off" and ignore taps.
- **E08-REQ-08 — Type:** WHEN the user taps Type, the phone app shall open a text box with the iPhone's own keyboard.
- **E08-REQ-09 — Copy:** WHEN the user taps Copy, the phone app shall put the text selected on the Mac on the phone's clipboard.
- **E08-REQ-10 — Nothing copied:** IF no text comes back from the Mac for Copy, THEN the phone app shall keep its clipboard and say nothing was copied.
- **E08-REQ-11 — Secrets stay on the Mac:** IF the Mac's copied text is marked as a password manager secret, THEN the Mac shall send no text to the phone.
- **E08-REQ-12 — Paste:** WHEN the user taps Paste, the Mac shall type the phone's clipboard text where its cursor is.
- **E08-REQ-13 — Nothing to paste:** IF the phone's clipboard holds no text, THEN the phone app shall send nothing for Paste and say the clipboard is empty.
- **E08-REQ-14 — Send to Downloads:** WHEN the user picks photos, videos or files to send, the Mac shall save each one in its Downloads folder.
- **E08-REQ-15 — Send progress:** WHILE items are sending, the phone app shall show how much has arrived on the Mac.
- **E08-REQ-16 — Send result:** WHEN a send ends, the phone app shall say which items the Mac saved and which failed.
- **E08-REQ-17 — Downloads refused:** IF macOS refuses the Mac app access to Downloads, THEN the phone app shall say the Mac must allow it.
- **E08-REQ-18 — Send cut short:** IF the connection ends during a send, THEN the phone app shall report every unfinished item as failed.
- **E08-REQ-19 — Quality:** WHEN the user picks Automatic, High, Balanced or Data saver under Quality, the Mac shall stream the picture at that quality.
- **E08-REQ-20 — Quality kept:** The phone app shall keep the Quality choice when the app restarts and apply it on every connection.
- **E08-REQ-21 — Ask Siri:** WHEN the user taps Ask Siri, the Mac shall start Siri.
- **E08-REQ-22 — USB and Wi-Fi:** Each menu item shall work over the USB cable and over Wi-Fi.
- **E08-REQ-23 — Simulator check:** The GitHub simulator check shall cover the phone side of each menu item.
- **E08-REQ-24 — Type sends on Done:** WHEN the user taps Done in Type, the phone app shall send the whole typed text to the Mac at once.
- **E08-REQ-25 — Send asks which kind:** WHEN the user taps Send Photos & Videos or Files, the phone app shall ask whether to send photos and videos or files.
- **E08-REQ-26 — Folded or flat:** WHEN the user taps the floating … button while the deck is hidden, the phone app shall open the More panel.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Copy, Paste and Type between phone and Mac, with the menu's item list and unbuilt items shown "off" | E08-REQ-01, E08-REQ-02, E08-REQ-07, E08-REQ-08, E08-REQ-09, E08-REQ-10, E08-REQ-11, E08-REQ-12, E08-REQ-13, E08-REQ-22, E08-REQ-23, E08-REQ-24, E08-REQ-26 | INV-1, INV-2 | — |
| **S2** | Send photos, videos and files to the Mac's Downloads | E08-REQ-14, E08-REQ-15, E08-REQ-16, E08-REQ-17, E08-REQ-18, E08-REQ-22, E08-REQ-23, E08-REQ-25 | INV-1, INV-2 | — |
| **S3** | Quality and Ask Siri | E08-REQ-19, E08-REQ-20, E08-REQ-21, E08-REQ-22, E08-REQ-23 | INV-1, INV-2, INV-3 | — |
| **S4** | Shortcuts to Apps, Dictate, Dictation History and Display | E08-REQ-03, E08-REQ-04, E08-REQ-05, E08-REQ-06, E08-REQ-07, E08-REQ-23 | — | — |

## Done when

- Every item in the menu passes its story's automated checks: SidecarKit tests and the GitHub simulator check against the stand-in Mac. No test uses the user's Mac; what only the real Mac shows is listed in each story as untested, and the user tries it himself.
- A photo or file sent from the phone is saved byte for byte (SidecarKit test into a temporary folder); the real Downloads folder is for the user to try.
- Copy brings the Mac's selected text to the phone; Paste types the phone's clipboard on the Mac (logic in SidecarKit tests and the GitHub simulator check; on the real Mac, for the user to try).
- The layout picker still works from the menu (GitHub simulator check).
- The GitHub simulator check covers the phone side of each menu item and passes.

## Boundaries

- Touch point: Apps, Dictate, Dictation History and Display open the sheets of epic-app-launcher, epic-dictation and epic-display-choice.
- Touch point: this epic owns the clipboard message that epic-screen-privacy's Share clipboard reuses.
- Touch point: Type and Paste send text from the phone to the Mac with the same message dictation uses. Whichever of this epic's S1 and epic-dictation's first story is built first creates that message (next free MessageType code, INV-1); the other reuses it. No wait between them.
- Touch point: the More panel, its layout picker and its "Connection and screen" row; owner: epic-laptop-deck.
- Non-goal: copying automatically whenever either clipboard changes; epic-screen-privacy's Share clipboard does that.
- Non-goal: sending files from the Mac to the phone; CAP-8 names only the phone-to-Downloads direction.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-8) and Notes
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md
- design — _bmad-output/initiative-duobook-parity/tickets/epic-laptop-deck/ux-epic-laptop-deck/EXPERIENCE.md, section More panel and layout picker

## Notes
- Decision (2026-12-05): No epic PRD: personal stakes; the remaining product gaps are questions the user answers by tapping DuoBook's items, not discovery for John.
- Decision (2026-12-05): Ask Siri starts Siri on the Mac (user). UNVERIFIED that this matches DuoBook; the user may check DuoBook later.
- Decision (2026-12-05): Send Photos & Videos or Files is one menu item that asks which kind (user).
- Decision (2026-12-05): Type opens the iPhone's own keyboard and sends the whole text when the user taps Done, so autocorrect and emoji work first (user).
- Decision (2026-12-05): Quality starts at Automatic (user).
- Decision (2026-12-05): After Copy the Mac waits up to 1.5 s for its clipboard to change, and sends no text over 1 MB (user).
- Decision (2026-12-05): The menu's Copy and Paste move text between phone and Mac; the Extra keys' Copy and Paste stay ⌘C and ⌘V on the Mac (epic-laptop-deck) (user).
- Decision (2026-12-05): A file whose name already exists in Downloads is saved under a new name, and the old file is kept (user).
- Decision (2026-12-05): A send cut short leaves no partial file in Downloads (user).
- Decision (2026-12-05): Line breaks in typed or pasted text arrive on the Mac as Return presses (user).
- Decision (2026-12-05): New messages alone need no `protocolVersion` raise, because older builds ignore message codes they do not know (`MessageType` decode in Wire.swift returns nil); a change that breaks an older build still raises it (INV-2).
- Decision (2026-12-05): Four stories in build order: S1 Copy, Paste and Type with the menu's item list; S2 sending to Downloads; S3 Quality and Ask Siri; S4 shortcuts to Apps, Dictate, Dictation History and Display (user approved).
- Decision (2026-12-05): The epic waits only on epic-laptop-deck; S4 alone waits on epic-app-launcher, epic-dictation and epic-display-choice, so S1 to S3 can be built before those epics (user approved).
- Decision (2026-12-05): S1 to S4 form one ordered lane: each changes the More panel, and S1 to S3 take new message codes in build order (initiative Decision on message codes).
- Decision (2026-12-05): Story files wait for the UX design pass; the four entries stay thin until it is done (user).
- Decision (2026-12-05): No story needs a person, per the initiative's Decision of 2026-12-05 that every story is hitl = false and proven by automated checks only (user). All four stories are hitl = false; each verify names its SidecarKit tests, GitHub simulator check and device check, and the Done when check "confirmed by the user side by side" is replaced by those checks. Measurable stand-ins, said in each verify: autocorrect is not tested (the text at Done is), how soft the picture looks is not tested (encoder settings and bytes sent are), macOS's own Downloads refusal is a chmod-locked folder, and a pulled cable is the Mac app's test-only ignore-the-cable setting turned on mid-send. The device check answers the first Downloads permission prompt by script and reports SKIP, never PASS, if macOS ignores scripted clicks there.
- Decision (2026-12-05): The cable stays plugged in for every device check (initiative Decision of 2026-12-05 on the USB cable). Story 1's Wi-Fi run and story 2's pulled-cable stand-in turn on the Mac app's test-only ignore-the-cable setting and turn it off afterwards; story 1 adds that setting unless an earlier story already has. Stories 3 and 4 needed no change beyond following story 1. Superseded by the next Decision.
- Decision (2026-12-05): No check uses the real iPhone (initiative Decision of 2026-12-05 that replaces the real-iPhone part of the no-person Decision and the cable Decision). Stories 1 to 3 swap the device check for a local simulator check on this Mac: the iPhone Duo simulator connected over Wi-Fi to the real Mac app, driven by the simulator test runner and AXe, with the same Mac-side scripts. The cable runs and the ignore-the-cable setting are removed. The USB half of E08-REQ-22 is covered only by SidecarKit packet-format tests; this epic does not change the USB code. A dropped connection during a send is stood in for by disconnecting, then force-quitting, the Mac app mid-send. The simulator's clipboard syncing with the Mac is turned off for story 1's check so it cannot fake Copy. No real-phone-only hardware (microphone, speaker, hinge) is involved in stories 1 to 3; story 4's Dictate check uses the simulator, which listens through the Mac's microphone. All stories stay hitl = false. Its local simulator check is superseded by the Decision that no test uses the user's Mac.
- Decision (2026-12-05): No test uses the user's Mac (initiative Decision of 2026-12-05 that replaces every local check on this Mac). Every local check row is gone from stories 1 to 3; checks are SidecarKit swift test and the GitHub simulator check only. Logic moved into SidecarKit so swift test can prove it: the Mac's Copy decision and text-to-keys conversion (story 1), the receiver that saves sent items into a given folder (story 2, tested on a temporary folder), and the rule for when quality settings apply (story 3). What only the real Mac shows is listed in each story under "Untested: the user tries this himself". Stories stay hitl = false and refined.
- Assumption: UNVERIFIED how often iOS 17 asks "Allow Paste" when Paste reads the phone's clipboard.
- Decision (2026-12-05): The UX design is final (ux-epic-more-menu/, EXPERIENCE.md wins on conflict) and settles both open questions: folded or flat, the floating … opens this More panel with the ten items and "Connection and screen" last, and the three-finger tap still opens today's controls; the panel's layout, the Type box, the send card and the status bubble follow EXPERIENCE.md (coordinator).
- Decision (2026-12-05): E08-REQ-26 added for the folded and flat panel; story 1 covers it, because it builds the grid and changes the floating … (coordinator).
- Decision (2026-12-05): The Copy reply carries why no text came (nothing selected, a password, over 1 MB) from story 1 on, and Paste refuses text over 1 MB, matching Copy (UX design, coordinator answers).
- Decision (2026-12-05): All four stories refined into story files from the final UX design; each stays hitl = false, and checks run in SidecarKit tests, the GitHub simulator check (folding and exact-point taps with AXe) and the local check on this Mac, where the iPhone Duo simulator gets the real Mac app's key through SIDECAR_TEST_MAC_KEY (initiative Decisions of 2026-12-05). The epic is refined: no open questions remain. Its local check is superseded by the Decision that no test uses the user's Mac.
