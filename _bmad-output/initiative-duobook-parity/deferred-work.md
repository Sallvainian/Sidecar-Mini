### DW-1: The device check on the real Mac and iPhone Duo has never run with this change, so its new steps and the requirements they prove are unverified.
origin: spec-deferred ea3dfa58e4d4
location: DeviceCheck/run.py
source_spec: `tickets/epic-laptop-deck/tickets/story-type-and-point-on-layout-a-plan.md`
severity: medium
reason: DeviceCheck/run.py stopped at its build step on 2026-12-05 21:01 with "The device needs to be unlocked to continue". The new code in DeviceCheck/run.py, DeviceCheck/probe.swift and PhoneUITests/DeviceCheckUITests.swift compiles but has not executed on the phone. Settled by one passing run of: python3 DeviceCheck/run.py --device "Figure it Out". (declared severity: medium (unverified))
status: open

### DW-2: Emoji ships switched on although no run has shown that control-command-space sent from the phone opens the Mac's emoji picker.
origin: spec-deferred c6ca66f783e3
location: SidecarKit/Sources/SidecarKit/DeckLayout.swift:22
source_spec: `tickets/epic-laptop-deck/tickets/story-type-and-point-on-layout-a-plan.md`
severity: medium
reason: DeckButton.emojiIsWired is true. The only evidence is a script on the Mac posting the same key event, which opened the picker (owner "Emoji & Symbols"). Settled by step A4 of the device check; if no picker opens, set emojiIsWired to false. (declared severity: medium (unverified))
status: open

### DW-3: The fold test now folds the simulator fully shut in one move, a step an earlier comment said took the app off screen on GitHub's simulator.
origin: spec-deferred feab106a1c54
location: PhoneSimTests/SimulatorCheckUITests.swift:526
source_spec: `tickets/epic-laptop-deck/tickets/story-type-and-point-on-layout-a-plan.md`
severity: medium
reason: It passed three times on this Mac's iPhone Duo simulator with AXe 2.2.0. GitHub has not run this change. Settled by the first run of the "Phone app in the iPhone Duo simulator" job; if the floating button never shows after "closed", use 40 degrees as the old test did. (declared severity: medium (unverified))
status: open

### DW-4: The Emoji button draws a solid white face; the approved pictures draw an outlined one.
origin: spec-deferred 2400100b35ba
location: Phone/DeckButtonRow.swift:197
source_spec: `tickets/epic-laptop-deck/tickets/story-type-and-point-on-layout-a-plan.md`
severity: low
reason: Seen in the simulator screenshot layout-a.png taken on 2026-12-05. The code asks for the symbol "face.smiling"; why iOS 27.2 draws it filled was not found in the time left, so no fix was guessed.
status: open

### DW-5: Layout B's six simulator tests have been compiled and never run, so everything they alone prove about layout B is unverified until GitHub runs the simulator check.
origin: spec-deferred 2df6b0e227d1
location: PhoneSimTests/SimulatorCheckUITests.swift:730
source_spec: `tickets/epic-laptop-deck/tickets/story-layout-b-buttons-beside-the-trackpad-plan.md`
severity: medium
reason: By the ticket's Decision of 2026-12-05 no simulator test runs on this Mac. Unproven until then: E01-REQ-10, -12, -13, -16, -17, -21, -24, -25, -27, -28, -29, -35 and the on-screen half of -06, -18, -19, -20, -23; that is all of Phone/SideButtonDeck.swift, the layout B path of Phone/DeckButtonRow.swift and the layout switch in Phone/InputDeck.swift. Three things the new tests rest on that reading cannot settle: whether AXe's tap points match the test's points once the simulator is turned (the test checks this first with a tap on key h); whether the test can read the picture AXe saves on the Mac's disk; whether that picture covers exactly the app's window. Settled by the first run of the job "Phone app in the iPhone Duo simulator" that includes this change: the six tests named testLayoutB… pass, and the older tests still do. (declared severity: medium (unverified))
status: open
