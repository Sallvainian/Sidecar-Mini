---
type: initiative
title: "The iPhone Duo works like DuoBook: full controls, Mac sound, and a Mac app window"
sources:
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0189.jpg
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0190.jpg
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0191.jpg
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0192.jpg
  - _bmad-output/initiative-duobook-parity/local/inputs/IMG_0193.jpg
  - _bmad-output/initiative-duobook-parity/duobook-mac-window.md
companions:
  - _bmad-output/initiative-duobook-parity/local/mockups/laptop-deck-options.png
  - _bmad-output/initiative-duobook-parity/local/mockups/option-b.png
  - _bmad-output/initiative-duobook-parity/local/mockups/three-layouts.png
  - _bmad-output/initiative-duobook-parity/local/mockups/layouts-b-c.png
  - _bmad-output/initiative-duobook-parity/mockups/final-layouts.png
  - _bmad-output/initiative-duobook-parity/mockups/previews/
  - _bmad-output/initiative-duobook-parity/mockups/desktop-styles.png
  - _bmad-output/initiative-duobook-parity/mockups/layout-c-options.png
  - _bmad-output/initiative-duobook-parity/local/duobook-findings.md
risk: high
---

# The iPhone Duo works like DuoBook: full controls, Mac sound, and a Mac app window

## Description

The user's photos of DuoBook Host on the iPhone Duo (`local/inputs/`, kept off GitHub) and their screenshots of its Mac window (`duobook-mac-window.md`) show controls Sidecar Mini lacks. This initiative brings those controls, Mac sound and a Mac app window into Sidecar Mini, behaving as DuoBook's do, while giving the keyboard and trackpad more room than DuoBook does.

## Outcome

The user runs the Mac from the iPhone Duo with a keyboard and a roomy trackpad together, DuoBook's buttons and menus, Mac sound, and a Mac window for settings, from home or away.

## OKRs

None: personal project. Done is judged by the `Done when` checks.

## Capabilities

| ID | Capability | Owning Children | OKRs Moved |
| --- | --- | --- | --- |
| CAP-1 | Laptop deck with three layouts chosen from the "…" menu (local/mockups/three-layouts.png): A, one button row above the keyboard; B, buttons beside a narrower trackpad; C, buttons drawn on the trackpad. All keep a keyboard button that swaps to a big trackpad and no "Trackpad" key. The "…" menu's layout picker shows a preview picture of each style (mockups/previews/) | epic-laptop-deck | — |
| CAP-2 | Mac sound plays on the phone, with a Share sound switch on the Mac | epic-mac-sound | — |
| CAP-3 | Desktop strip: lists the phone screen's own desktops, marks the current one, and switches on tap | epic-desktop-strip | — |
| CAP-4 | Displays sheet on the phone: All Displays, Built-in Display (mirror) or External Display | epic-display-choice | — |
| CAP-5 | Zoom in and zoom out buttons magnify the Mac picture on the phone | epic-picture-zoom | — |
| CAP-6 | App launcher sheet: search, editable My Apps, All Apps; tapping an app opens it on the Mac | epic-app-launcher | — |
| CAP-7 | Dictation: the mic button turns speech into text typed on the Mac, with a dictation history | epic-dictation | — |
| CAP-8 | "…" menu: Apps, Dictate, Type, Copy, Paste, Dictation History, Send Photos & Videos or Files to the Mac's Downloads, Display, Quality, Ask Siri | epic-more-menu | — |
| CAP-9 | Mac app window with a sidebar: Overview, iPhones (iPhones that have connected, with Remove taking one off the list), General (Keep Mac awake, Open at login, Show in menu bar, Show in Dock, Permissions, About with Copy Diagnostics, Quit) | epic-mac-window | — |
| CAP-10 | Screen & Privacy: Cover this Mac's screen, Show the lock screen on iPhone, Share clipboard | epic-screen-privacy | — |
| CAP-11 | Away from Home: the phone reaches the Mac over the user's Tailscale network | epic-away-from-home | — |
| CAP-12 | Mac app releases on GitHub through release-please, set up like Pack-Manager, with Check for Updates in the app | epic-releases | — |

## Invariants

- **INV-1 — Wire compatibility:** The Mac and phone apps shall give each new message a new `MessageType` code and never change an existing code or message layout (AGENTS.md).
- **INV-2 — Version gate:** IF a change stops an older build working with a newer one, THEN that change shall raise `Wire.protocolVersion` (AGENTS.md).
- **INV-3 — Private API:** The Mac app shall declare only private Apple selectors and functions confirmed present at runtime (AGENTS.md).

## Done when

- On the iPhone Duo bent like a laptop, each of layouts A, B and C shows the keyboard, trackpad, buttons and desktops at once, as in local/mockups/three-layouts.png.
- The user confirms, side by side with DuoBook, that each button DuoBook also has and every "…" menu item does what DuoBook's does.
- Mac sound plays on the phone while the Mac keeps playing.
- The Mac app opens a window with the Overview, iPhones, Away from Home, Screen & Privacy and General pages.
- The phone connects to the Mac over Tailscale from a different network than the Mac's.
- A merged release on GitHub carries a Mac app that opens without a macOS security warning, and Check for Updates finds the next release.
- The GitHub simulator check covers the phone side of each new button and menu and passes.

## Boundaries

- Non-goal: a MacBook-bottom look that shrinks the keyboard and trackpad (user, 2026-12-05).
- Non-goal: silencing the Mac while the phone plays its sound (user: let both play).
- Non-goal: a relay server, router port forwarding (NAT-PMP) or iCloud lookup for Away from Home; Tailscale replaces them.
- Non-goal: DuoBook's Mac status widgets, now-playing controls and Wake-on-LAN, which the user did not ask for.

## References

- input — _bmad-output/initiative-duobook-parity/local/inputs/ (the user's 5 photos of DuoBook on the iPhone Duo)
- input — _bmad-output/initiative-duobook-parity/duobook-mac-window.md (DuoBook Host's Mac window, page by page)
- design — _bmad-output/initiative-duobook-parity/local/mockups/laptop-deck-options.png (option B chosen)
- design — _bmad-output/initiative-duobook-parity/local/mockups/option-b.png (option B as updated 2026-12-05)
- design — _bmad-output/initiative-duobook-parity/local/mockups/three-layouts.png (layouts A, B, C; supersedes option-b.png)
- design — _bmad-output/initiative-duobook-parity/local/mockups/layouts-b-c.png (B and C as updated; supersedes their pictures in three-layouts.png)
- design — _bmad-output/initiative-duobook-parity/mockups/final-layouts.png (current A, B and C side by side)
- design — _bmad-output/initiative-duobook-parity/mockups/previews/layout-a.png, layout-b.png, layout-c.png (pictures for the layout picker; plain stand-in Mac screen)
- research — _bmad-output/initiative-duobook-parity/local/duobook-findings.md (how DuoBook does each feature; kept local)

## Notes

- Decision (2026-12-05): Laptop deck follows mockup option B, then try 3 of local/mockups/smaller-keyboard.png, refined into layout A of local/mockups/three-layouts.png.
- Decision (2026-12-05): The current desktop shows "Desktop N" and is wider; every desktop tile is plain, with no number.
- Decision (2026-12-05): Desktop tiles are dark grey mini screens with a thin bar across the top; the current one is blue (option 3 of mockups/desktop-styles.png), unlike DuoBook's blue tiles with a bar at the bottom.
- Decision (2026-12-05): Layouts B (buttons beside the trackpad) and C (buttons on the trackpad) are options in the "…" menu.
- Decision (2026-12-05): The layout picker in the "…" menu shows each style's preview picture, with a plain stand-in Mac screen in the top half.
- Decision (2026-12-05): In layout C a button on the trackpad responds only to a touch that starts on it, never to a finger already moving on the trackpad.
- Decision (2026-12-05): Zoom magnifies the picture on the phone only; the Mac is unchanged.
- Decision (2026-12-05): Every "…" menu item in DuoBook's menu is in scope.
- Decision (2026-12-05): DuoBook's top-row actions join the keyboard's slim top row; the "Trackpad" key is removed because the keyboard button does its job (mockup option-b.png).
- Decision (2026-12-05): Mac and phone both play the Mac's sound.
- Decision (2026-12-05): The desktop strip shows the phone screen's own desktops.
- Decision (2026-12-05): An app opened from the launcher appears on the screen the phone is showing (user left this call to the team; the user is looking at the phone).
- Decision (2026-12-05): Away from Home uses Tailscale.
- Decision (2026-12-05): Build order: laptop deck first (every button lives in it), then the desktop strip as the riskiest part, then Mac sound; the Mac window lane can run beside the phone lane.
- Decision (2026-12-05): The laptop deck gives each button a slot that its owning epic wires, so epics after it touch only their own button.
- Decision (2026-12-05): New message codes in Wire.swift are taken in build order; an epic built out of order takes the next free code.
- Decision (2026-12-05): Releases publish to GitHub with release-please, as in the Pack-Manager repo (github.com/Sallvainian/Pack-Manager).
- Assumption: Dictation uses the phone's microphone and speech recognition; the history stays on the phone.
- Assumption: "Type" opens the iPhone's own keyboard (autocorrect, emoji) and sends the text to the Mac; "Ask Siri" starts Siri on the Mac; "Quality" picks picture quality. DuoBook's phone screens were not examined.
- Assumption: Over Tailscale the phone connects to an address the user enters once, because Bonjour discovery does not cross Tailscale.
- Assumption: Every new phone feature works over USB and Wi-Fi.
- Assumption: Until the Mac window exists, new Mac-side switches live in the menu-bar menu.
- Decision (2026-12-05): One universal Mac app (Apple silicon and Intel), signed with Developer ID and notarized, shipped as a DMG for installing and a ZIP for in-app updates; versions start at 0.1.0.
- Assumption: In-app updates use Sparkle, as DuoBook does, fed from the GitHub Releases.
- Assumption: Only the Mac app is released; the iPhone app keeps being installed from Xcode.
- Assumption: Commits to main switch to conventional messages (feat:, fix:), which release-please needs.
- Decision (2026-12-05): The General page gets Copy Diagnostics, as in DuoBook's About section.
- Decision (2026-12-05): In layouts B and C the left side reads esc, tab, Apps, Microphone, Keyboard; the right side reads Emoji, Displays, one Zoom magnifier that pops out zoom in and zoom out, an Extra keys button that shows Undo, Redo, Copy, Paste and volume keys over the desktops, and More (local/mockups/layouts-b-c.png).
- Decision (2026-12-05): An optional setting makes a three-finger swipe left on the trackpad Undo and right Redo; no gestures for Copy or Paste, and no keys beside A and L.
- Decision (2026-12-05): In layout B every button is drawn as a key. In layout C the buttons are plain icons with no boxes, pushed to the trackpad's left and right edges (option 3 of mockups/layout-c-options.png).
- Decision (2026-12-05): The Extra keys button shows a keyboard with a small plus.
- Decision (2026-12-05): Layout A matches B and C: one Zoom magnifier that pops out zoom in and zoom out, and the Extra keys button in place of the blue arrow; in A its keys take the desktops' place in the row and the desktops move onto the trackpad (mockups/final-layouts.png).
- Assumption: Layout A is the default.
- Decision (2026-12-05): No PKG; the DMG and ZIP cover installing and updating (user agreed after the explanation).
- Decision (2026-12-05): In laptop mode the floating … button on the Mac picture hides; the More panel ends with a "Connection and screen" row that opens today's controls. Folded or flat, the floating … stays (tickets/epic-laptop-deck/ux-epic-laptop-deck/).
- Decision (2026-12-05): Layout A is the laptop deck's first story; the user types on it on the real iPhone Duo before layouts B and C are detailed. If the keys feel small, they take height from the trackpad first.
- Decision (2026-12-05): "On" buttons and the current desktop tile use iOS's system blue, the blue a latched ⌘ or ⇧ already uses.
- Decision (2026-12-05): No story needs a person; every story is hitl = false and is proven by automated checks only: SidecarKit tests, the GitHub simulator check, the device check on the real Mac and iPhone (DeviceCheck/run.py, started by a script), or scripted checks on the Mac (for example spctl, lipo, reading the Mac's volume, capturing and analysing sound or screenshots). One-time setup such as GitHub secrets or signing keys is done by the build with gh and fnox, not by the user. Where a feeling cannot be measured, the story checks a measurable stand-in (key sizes against EXPERIENCE.md, sound arriving within the sync limits). Layouts B and C no longer wait for a typing verdict (user).
- Decision (2026-12-05): The simulator check folds the iPhone Duo simulator with AXe (`axe hinge set <angle> --udid <UDID>`, AXe 2.2.0) in place of the repo's own private-API fold (`PhoneSimTests/SimulatorHinge.swift`), which an Xcode update can break; the GitHub simulator job installs AXe (`brew install cameroncooke/axe/axe`). The first story that touches folding makes the switch (user).
- Decision (2026-12-05): The USB cable between the Mac and the iPhone stays plugged in for every device check. A check that must run over Wi-Fi or Tailscale, or that stands in for a pulled cable, turns on a test-only setting in the Mac app that makes it ignore the cable, and turns it off afterwards; a check over USB uses the cable. The setting is off in normal use. The first story that needs it adds it. UNVERIFIED that ignoring the cable on the Mac side alone is enough; the builder checks.
- Decision (2026-12-05): The releases build may merge release pull requests and publish real public releases (0.1.0 and the next) itself to prove the release and update flow (user).
- Decision (2026-12-05, user; replaces the real-iPhone part of the Decision that no story needs a person, and replaces the cable Decision): no check uses the real iPhone. Every check that used the real iPhone (DeviceCheck/run.py) runs instead on the iPhone Duo simulator on this Mac, connected to the real Mac app on the same Mac, driven by the simulator test runner and AXe; the Mac side is checked by the same scripts as before. These checks run on this Mac, not on GitHub, because they need the real Mac app and its Screen Recording permission. The simulator has no USB cable, so checks that need the cable are dropped and the cable Decision no longer applies; these epics do not change the USB code, and Wi-Fi carries the same messages. The simulator has no iCloud Keychain, so it never receives the real Mac's key on its own; the phone app already accepts a key handed to it at launch in the simulator only (`SIDECAR_TEST_MAC_KEY` in `Phone/PhoneApp.swift`, used today by `PhoneSimTests/StandInMac.swift`), so the check hands it the real Mac app's key that way (how the check gets that key from the Mac app is the builder's call, for example a test-only export from the Mac app). UNVERIFIED that the simulator app then connects to the real Mac app on the same Mac; the first story that needs it proves it.
- Decision (2026-12-05, user; replaces every "local simulator check", "local check on this Mac" and scripted check on the Mac in the Decisions above and in every story): no test uses the user's Mac. Nothing may drive the real Mac app, move the pointer, press keys, open windows, read or write the Mac's clipboard, lock the Mac, change its settings or connect the simulator to the real Mac app. The only checks a story may name are logic tests: SidecarKit `swift test`, the compile checks, and the GitHub simulator check (PhoneSimTests against the stand-in Mac, run by GitHub, never on this Mac). Release stories may also check signing and notarization in GitHub's jobs. Behaviour that only the real Mac shows is left untested and listed as such in each story; the user tries it himself when the work is done. hitl stays false.
