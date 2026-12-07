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

### DW-6: Layout C's five simulator tests have been compiled and never run, so everything they alone prove about layout C is unverified until GitHub runs the simulator check.
origin: spec-deferred ee42fe77fa8f
location: PhoneSimTests/SimulatorCheckUITests.swift:1150
source_spec: `tickets/epic-laptop-deck/tickets/story-layout-c-icons-on-the-trackpad-plan.md`
severity: medium
reason: By the ticket's Decision of 2026-12-05 no simulator test runs on this Mac. Unproven until then: how the icons are drawn and coloured (E01-REQ-07, -17), what reaches the stand-in Mac for a touch on an icon, on an off icon and on the trackpad (-08, -09, -16, -18, -24), the big trackpad swap (-10), the six keys and the Zoom pair on screen (-19, -23), picking, marking and keeping C (-27, -28, -29), labels and element frames (-35); that is the layout C path of Phone/DeckButtonRow.swift, Phone/SideButtonDeck.swift and Phone/InputDeck.swift. The rule that a touch which starts on the trackpad presses nothing it slides over rests on UIKit sending a touch to the view it started on; swift test cannot show that, only the simulator test can. The tests also rest on things reading cannot settle: the three already listed for layout B (AXe's points against the test's, reading AXe's picture from inside the test, the picture's framing), that AXe's one-second swipe is taken as a trackpad slide, that AXe's (declared severity: medium (unverified))
status: open

### DW-7: AGENTS.md's "Tests cover" sentence does not mention the new touch rule for layout C.
origin: spec-deferred 08e916e39433
location: AGENTS.md:27
source_spec: `tickets/epic-laptop-deck/tickets/story-layout-c-icons-on-the-trackpad-plan.md`
severity: low
reason: AGENTS.md line 27 lists "the laptop deck's sizes, buttons and extra keys (DeckLayout.swift)". This change adds SidecarKit/Sources/SidecarKit/DeckTouchRule.swift with 11 logic tests and edited only the simulator-check sentence on line 22. The workflow defers any review fix that edits an agent instruction file. Fix: add "the rule for which touches press an icon in layout C (DeckTouchRule.swift)" to that list.
status: open

### DW-8: The simulator tests for the desktop strip (four tests, plus the checks the review added to them) compile but have never run; GitHub runs them when this work is pushed.
origin: spec-deferred 72a3d2042ea4
location: PhoneSimTests/SimulatorCheckUITests.swift (MARK: Desktop strip)
source_spec: `tickets/epic-desktop-strip/tickets/story-see-the-phone-screen-s-desktops-in-the-strip-plan.md`
severity: medium
reason: No simulator test may run on the user's Mac, and this run does not push. Unproven until the first GitHub run of the job "Phone app in the iPhone Duo simulator": the tray (an identifier on a view that is not an accessibility element) and tiles scrolled out of the tray are in the screen snapshot; the grey and pill readings hold within 10 and 14; AXe's 140-pt slide scrolls the strip at least 40 pt; a second connection to the stand-in Mac inside one test works; the job still fits its 90-minute limit with 32 tests. What settles it: that job passing, or its failure messages. (declared severity: medium (unverified))
status: open

### DW-9: No test runs a session the Mac opens (USB cable, or "Connect to phone" in the Mac's menu), so the strip on that path is unchecked.
origin: spec-deferred 64d2e792077e
location: Phone/PhoneApp.swift (accept, incomingStateChanged); PhoneSimTests/StandInMac.swift
source_spec: `tickets/epic-desktop-strip/tickets/story-see-the-phone-screen-s-desktops-in-the-strip-plan.md`
severity: medium
reason: Pre-existing: the stand-in Mac only listens and cannot dial the phone, so no feature is tested over a Mac-opened session. This change adds code on that path (Phone/PhoneApp.swift: the list of a waiting connection is kept in the session and copied when it becomes the session on screen). The session's own handling is now tested over localhost (RefusalDeliveryTests.testAClientSessionHandsOnEachDesktopListTheHostSends); the phone app's hand-over is not.
status: open

### DW-10: Nothing tests that a phone that reconnects is sent the unchanged desktop list again; the reset lives in the Mac app, which no test builds.
origin: spec-deferred 7287f2194178
location: Host/HostController.swift (promote, sendDesktopsIfChanged)
source_spec: `tickets/epic-desktop-strip/tickets/story-see-the-phone-screen-s-desktops-in-the-strip-plan.md`
severity: medium
reason: Pre-existing limit: no test target builds Host/. `desktopRule = DesktopSendRule()` in HostController.promote is the only thing that makes a second session get the list when nothing changed on the Mac. If it were lost, the strip would stay empty after a reconnect until a desktop changed. For the user to try on the real Mac: disconnect and connect again, the strip fills again.
status: open

### DW-11: AGENTS.md's Policy line names Host/CGVirtualDisplay.h as the private Apple API; Host/DesktopReader.swift now uses two more private functions, looked up by name with no header.
origin: spec-deferred bca8ba57e114
location: AGENTS.md (Policy)
source_spec: `tickets/epic-desktop-strip/tickets/story-see-the-phone-screen-s-desktops-in-the-strip-plan.md`
severity: low
reason: The Policy line reads "The Mac host uses private Apple API (`Host/CGVirtualDisplay.h`) ... Declare only selectors confirmed present at runtime, as that header describes." A reader of Policy alone would not learn of the second place or its different rule (lookup by name at each use). The fix edits an agent-context file, so it is left for the user.
status: open

### DW-12: A touch that only stops a strip that is still gliding after a flick may also count as a tap on the tile under the finger, and so ask the Mac for a desktop the user did not choose.
origin: spec-deferred 358920a7a538
location: Phone/DesktopStripView.swift (init: the tap recogniser; tapped)
source_spec: `tickets/epic-desktop-strip/tickets/story-tap-a-tile-to-switch-desktop-plan.md`
severity: medium
reason: Not shown to happen: no simulator test may run on the user's Mac, and no test flicks the strip and then touches it. By reading, the tap recogniser sits on the scrolling view and `tapped` checks only that the tap ended, that the strip shows and that a list is drawn; nothing tells a touch that stops a glide from a tap. Whether iOS reports that touch as a tap is the open question. It needs more desktops than fit (about seven or more in layout A's row), a flick, and a touch while the tiles still move. If true: the Mac goes to a desktop the user only touched to stop the strip; the strip then shows where the Mac really is. What settles it: on the phone, or in a simulator test on GitHub, flick a strip of sixteen desktops, touch it once while it glides, and see whether the stand-in Mac (or the real Mac) receives a desktop request. If it does, the fix is to ignore a tap whose touch began while the strip was gliding. (declared severity: medium (unverified))
status: open

### DW-13: The four simulator sound tests and the phone's sound player have been compiled and never run, so everything they alone prove is unverified until GitHub runs the simulator check.
origin: spec-deferred 7a681cbbe963
location: Phone/MacSoundPlayer.swift, PhoneSimTests/SimulatorCheckUITests.swift (testSound…), PhoneSimTests/StandInMac.swift
source_spec: `tickets/epic-mac-sound/tickets/story-hear-the-mac-s-sound-on-the-phone-with-the-share-sound-switc-plan.md`
severity: medium
reason: By the ticket, no simulator test runs on the user's Mac. Unproven until GitHub's job "Phone app in the iPhone Duo simulator" runs with this change: that the app's player starts on the runner's simulator at all (it needs a sound output there), that the tone is found second by second, that a beep starts within the limits of its picture frame, that the tone stops and returns within 1 s, and that it plays on through a minute in the background (E03-REQ-01, -03, -04, -07, -08, -12, -13, -15, -16, -18 on the phone's side). Things the tests rest on that reading cannot settle: the test and the app sharing one uptime clock in the simulator; the engine's output tap giving times on that clock; XCUITest reading an accessibility value a few thousand characters long; the simulator reporting an output delay under about 150 ms. Each test says which of these failed. Settled by the first run of that job: the four tests named testSound… pass and the older 33 still do. (declared severity: medium (unverified))
status: open

### DW-14: With an output that takes longer than about 185 ms (many Bluetooth headphones, possibly AirPods) the phone plays none of the Mac's sound.
origin: spec-deferred 6341f2234003
location: SidecarKit/Sources/SidecarKit/SoundSchedule.swift (lateLimit, sound)
source_spec: `tickets/epic-mac-sound/tickets/story-hear-the-mac-s-sound-on-the-phone-with-the-share-sound-switc-plan.md`
severity: medium
reason: This is what the ticket's limits ask for, not a fault in the code: E03-REQ-04 forbids sound more than 185 ms after its picture, E03-REQ-05 says to skip sound that is behind, and the ticket forbids changing the picture, so the picture cannot wait for a slow output. SoundSchedule therefore skips every sound when the output's own delay is over the limit (test testAnOutputSlowerThanTheLimitPlaysNothing; in the 20 s simulation 0 of 1000 sounds play at 200 ms and 985 or more play up to 150 ms). What the real iPhone reports for its speaker and for AirPods has not been read. It needs the user's decision once he has tried checklist step 30: keep it, play late on slow outputs, or delay the picture while such an output is in use.
status: open

### DW-15: After the phone has dropped sound that fell behind (one network hiccup is enough), the Mac's sound may stay off for as long as the picture keeps moving.
origin: spec-deferred a3fd925a3e32
location: SidecarKit/Sources/SidecarKit/SoundSchedule.swift (sound, resumeLimit, catchingUp), Phone/MacSoundPlayer.swift (play, lead)
source_spec: `tickets/epic-mac-sound/tickets/story-hear-the-mac-s-sound-on-the-phone-with-the-share-sound-switc-plan.md`
severity: high
reason: Read in the code, not seen happen. After a drop SoundSchedule sets catchingUp and skips every sound until one would be at most max(60 ms, output delay + 40 ms) behind its picture if started at once (resumeLimit); only a played sound ends catchingUp, and no time limit does. The phone's player asks the rule 10 ms ahead (MacSoundPlayer.lead) and a 20 ms stretch is sent only when its last moment is captured, so 30 of those 40 ms are used before the Mac's own timing counts. Sound then returns only if the Mac hands over its sound no more than about 10 ms later than it hands over, encodes and sends the picture of the same moment, or when a picture happens to arrive that much late, or after the screen has been still for over a second (the rule then times sound by its own arrival). Host/Pipeline.swift sends whatever length of sound macOS delivers: a stretch of about 33 ms or more uses up the room by itself. The logic tests call the rule without the player's 10 ms and with sound sent 1 ms after (declared severity: high (unverified))
status: open

### DW-16: If macOS reports that it cannot capture sound by stopping the capture, instead of refusing to start it, the Mac app ends the session instead of going on with the picture alone.
origin: spec-deferred 3ed3ce2abf7a
location: Host/ScreenCapture.swift (start, stream(_:didStopWithError:)), Host/HostController.swift (captureStopped)
source_spec: `tickets/epic-mac-sound/tickets/story-hear-the-mac-s-sound-on-the-phone-with-the-share-sound-switc-plan.md`
severity: high
reason: Read in the code, not seen happen. ScreenCapture.start tries again without sound only when starting throws an error. A stop that macOS reports while the capture is starting is kept and handed on after a start that succeeded, and a later stop is handed on at once; both reach HostController.captureStopped, which ends the session with "Screen capture stopped: …". Nothing reads the error's code, so a failure of the sound alone (macOS has error codes named for it, failedToStartAudioCapture among them) is treated like a lost picture, and E03-REQ-10 would not hold. Capture is started with sound whatever the Share sound switch says, so on such a Mac every session would end. Not known: whether macOS ever reports a sound failure this way; Apple's documentation does not say, and no way to make sound capture fail on purpose is known (checklist step 34). What would settle it: a Mac on which sound capture fails. If a session ever ends with "Screen capture stopped" just after it starts, the error in (declared severity: high (unverified))
status: open

### DW-17: If macOS by itself stops the phone's display being a copy of the main display during a Built-in Display session, as it might when the phone is folded or turned, the Mac app saves External Display as
origin: spec-deferred bea1b9c74501
location: Host/HostController.swift (refreshMirroring; the in-place resize branch of configure); SidecarKit/Sources/SidecarKit/DisplayChoice.swift (DisplayChoiceRule.found)
source_spec: `tickets/epic-display-choice/tickets/story-switch-between-built-in-and-external-display-from-the-phone-plan.md`
severity: medium
reason: Not shown to happen: no test may use the real Mac, and the code cannot say what macOS does to a copied display when that display changes size. By reading: once a second `refreshMirroring` asks macOS whether the phone's display mirrors another and hands the answer to `DisplayChoiceRule.found`, which saves a change found on a display that is streaming and has had the saved choice applied. A fold or a turn changes the size of the same display in place (`configure`, "resized in place"), the display stays streaming throughout, and nothing applies the saved choice again afterwards. A change macOS made by itself therefore looks the same as one the user made in System Settings. Before this ticket only a pick in the Mac menu was saved, so the copy came back with the next display. If true: the user picks Built-in Display, folds the phone, and from then on the phone is an extra screen until Built-in Display is picked again. What settles it: the last sentence of step 44 of (declared severity: medium (unverified))
status: open

### DW-18: When one other screen's capture stream fails to start or to change size, the Mac stops drawing every screen for the rest of the session and only its log says why.
origin: spec-deferred 332cef24f6b4
location: Host/Pipeline.swift (followAllDisplays), Host/AllDisplaysPicture.swift (OtherScreenStreams.follow)
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: medium
reason: Read in the code: Pipeline.followAllDisplays catches any error from OtherScreenStreams.follow and ends All Displays; the choice then reads External Display and nothing tries again until the user picks All Displays once more. Not settled: whether ScreenCaptureKit really throws while macOS rearranges its displays, as when a monitor is plugged in. Plugging a monitor in and out several times during All Displays on the real Mac (device-checklist step 48) and reading the Mac app's log would settle it. (declared severity: medium (unverified))
status: open

### DW-19: The every-screen picture is drawn on the same one-at-a-time work queue that sends the Mac's sound and takes every screen's frames, so a slow draw would delay sound and frames.
origin: spec-deferred 1d7ae7a99a7a
location: Host/AllDisplaysPicture.swift (draw), Host/Pipeline.swift
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: medium
reason: Read in the code: AllDisplaysPicture.draw renders synchronously on capture.queue up to fps times a second, and Pipeline.send(sound:) and each stream's frames run on that queue. Not settled: how long one draw takes on the real Mac. Logging the draw time beside the 5-second statistics line during All Displays, with two or more screens at 60 frames a second, would settle it. (declared severity: medium (unverified))
status: open

### DW-20: In All Displays the encoder is handed BGRA frames with no colour tags instead of the tagged frames ScreenCaptureKit delivers, which may shift colours or cost encoder time.
origin: spec-deferred 9af43deb736c
location: Host/AllDisplaysPicture.swift (makeBuffer, draw)
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: medium
reason: Read in the code: AllDisplaysPicture.makeBuffer makes plain 32BGRA buffers and sets no colour attachments; the ordinary path hands the encoder ScreenCaptureKit's own buffers. Not settled: whether the picture's colours differ. Comparing the same window on the phone under External Display and under All Displays on the real devices (device-checklist step 45) would settle it. (declared severity: medium (unverified))
status: open

### DW-21: A capture stream that ends with an error in the instant between starting and being recorded would be kept as if it ran, leaving that screen frozen in the picture until the screens change.
origin: spec-deferred 3ac9cf260dd2
location: Host/AllDisplaysPicture.swift (OtherScreenStreams.follow)
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: medium
reason: Read in the code: OtherScreenStreams.follow records the stream only after start returns, and the stream's own end handler ignores a stream that is not recorded yet. Not settled: whether ScreenCaptureKit can report a stream's end before its start call returns success. Apple's documentation of SCStreamDelegate, or a log line in the end handler's ignored branch on the real Mac, would settle it. (declared severity: medium (unverified))
status: open

### DW-22: The simulator tests for the Displays sheet and All Displays are compiled and have never run in their present form, so whether the GitHub simulator check passes is not known.
origin: spec-deferred f803e45de295
location: PhoneSimTests/SimulatorCheckUITests.swift
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: medium
reason: .github/workflows/tests.yml says so itself, and this run ran no simulator (the initiative's Decision: no test uses the user's Mac; the simulator check runs on GitHub). The GitHub simulator check on this branch, once it is pushed, settles it: the three test…Displays… tests and testWithAllDisplaysReportedATapIsATouchAndTheTrackpadMovesThePointer must pass. (declared severity: medium (unverified))
status: open

### DW-23: When another Mac screen changes its resolution during All Displays, its capture stream is given a new size but is not told about the changed screen, so that screen may be drawn cropped or stretched.
origin: spec-deferred a8abbcd49601
location: Host/AllDisplaysPicture.swift (ScreenStream.resize, OtherScreenStreams.follow)
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: medium
reason: Read in the code: ScreenStream.resize calls updateConfiguration only. ScreenCapture.update, which follows the phone display's own size changes, also calls updateContentFilter with the display as macOS lists it afterwards. Not settled: whether a ScreenCaptureKit stream of a display follows that display's new resolution without a new content filter. Changing a second monitor's resolution in System Settings, Displays, during All Displays on the real Mac, and looking at that screen in the phone's picture, would settle it. (declared severity: medium (unverified))
status: open

### DW-24: AGENTS.md says every timer in Host/ uses the main queue, and the timer that draws the every-screen picture runs on the capture queue on purpose, with no word of that exception in AGENTS.md.
origin: spec-deferred 806f01337f7f
location: Host/AllDisplaysPicture.swift (startTimer), AGENTS.md (the rule that starts "Pass .main as the queue")
source_spec: `tickets/epic-display-choice/tickets/story-all-displays-shows-every-mac-screen-on-the-phone-plan.md`
severity: low
reason: Read in the code: AllDisplaysPicture.startTimer makes its timer on the queue it is given, the pipeline's capture queue. Its callback (draw) never calls MainActor.assumeIsolated, so nothing crashes, and every call into AllDisplaysPicture is on that one queue. The harm is to a later change: someone following AGENTS.md's rule to the letter would move this timer to the main queue, and draw would then run beside setFrame on two queues at once. One sentence in AGENTS.md naming the exception fixes it; a review pass may not patch AGENTS.md.
status: open

### DW-25: The four new simulator tests and the three changed Zoom-pair tests have never run, so E05-REQ-18 (the simulator check covers zoom and passes) is not yet shown.
origin: spec-deferred 865091b7a5be
location: PhoneSimTests/SimulatorCheckUITests.swift (the four testZoom… tests)
source_spec: `tickets/epic-picture-zoom/tickets/story-zoom-in-and-out-with-taps-landing-on-the-right-spot-plan.md`
severity: medium
reason: They run only on GitHub ("Phone app in the iPhone Duo simulator"); this build compiled them (TEST BUILD SUCCEEDED) and did not push. Reading them against the app code found no wrong expectation. What settles it: the GitHub simulator check on this branch once it is pushed. Their tolerances (0.015 on a corner tap, 0.02 to 0.03 on a drag) and the AXe two-finger tap on the picture are new and unproven. (declared severity: medium (unverified))
status: open

### DW-26: testZoomLeavesTheTrackpadsSpeedAsItWas may fail its 10% limit from timing alone on a slow runner.
origin: spec-deferred 0c6d74ff8581
location: PhoneSimTests/SimulatorCheckUITests.swift (testZoomLeavesTheTrackpadsSpeedAsItWas); SidecarKit/Sources/SidecarKit/PointerTracker.swift:24
source_spec: `tickets/epic-picture-zoom/tickets/story-zoom-in-and-out-with-taps-landing-on-the-right-spot-plan.md`
severity: medium
reason: Zoom never touches the trackpad code, so the two strokes differ only in when their movement callbacks arrive. PointerTracker.delta works out speed from CACurrentMediaTime gaps floored at 1/240 s: a 40 pt/s stroke delivered evenly is multiplied by about 1.07, the same movement delivered 1/240 s apart by about 1.27. By that arithmetic more than half of one stroke's callbacks would have to arrive in bursts, and none of the other's, to reach 10%. The 10% limit is the story's own (E05-REQ-09), so it was not widened. What settles it: the two distances the test prints in its first GitHub runs. (declared severity: medium (unverified))
status: open

### DW-27: When a connection the Mac starts takes a live session's place, the stream view keeps drawing and sending touches to the old, stopped session; the zoom's return to 1x on that swap is therefore
origin: spec-deferred 19cd2db607d1
location: Phone/StreamView.swift:12; Phone/PhoneApp.swift:268; Phone/PhoneApp.swift:601
source_spec: `tickets/epic-picture-zoom/tickets/story-zoom-in-and-out-with-taps-landing-on-the-right-spot-plan.md`
severity: medium
reason: Older than this change. StreamUIView holds its session as `private let session` set once in StreamView.makeUIView; updateUIView never replaces it and nothing gives StreamScreen or StreamView an `.id`, while PhoneModel.incomingStateChanged stops the old session and puts the new one in the same StreamScreen. This change only added `zoom.reset()` to the existing `.onChange(of: ObjectIdentifier(session))`. The simulator test's reconnect goes through Disconnect and the list of Macs, which builds a new StreamScreen, so it would pass without that reset. What happens on a real phone when the swap occurs is unverified; settle it by connecting from the Mac menu during a live session and touching the picture. (declared severity: medium (unverified))
status: open

### DW-28: The two new simulator tests have never run, so E05-REQ-18 and the story's Verify line (nine positions from corner to corner at 3x, the pointer inside the view after each) are not yet shown.
origin: spec-deferred 86726b6dca87
location: PhoneSimTests/SimulatorCheckUITests.swift (testZoomFollowsThePointerTheMacReports, testZoomStepsKeepTheReportedPointerInView); Phone/StreamView.swift (writeZoomReading)
source_spec: `tickets/epic-picture-zoom/tickets/story-the-zoomed-picture-follows-the-mac-pointer-plan.md`
severity: medium
reason: They run only on GitHub ("Phone app in the iPhone Duo simulator"); this build compiled them (TEST BUILD SUCCEEDED) and did not push. They are the first tests to read an accessibility value from the picture itself, an element with the "allows direct interaction" trait; the hinge and sound readings they are modelled on sit on plain invisible views. Whether the test runner returns the value for that element cannot be told from the code. What settles it: the first GitHub simulator run on this branch. If both tests fail at their first reading, the value is not being returned and the reading has to move to a plain invisible view. (declared severity: medium (unverified))
status: open

### DW-29: In Built-in Display the Mac works out the pointer's position against the display the phone's display copies, while a touch on the picture is placed against the phone's own display; if macOS gives the
origin: spec-deferred e5f4c5f38a17
location: Host/Pipeline.swift (pictureFrame); Host/InputInjector.swift:50
source_spec: `tickets/epic-picture-zoom/tickets/story-the-zoomed-picture-follows-the-mac-pointer-plan.md`
severity: medium
reason: Pipeline.pictureFrame uses CGDisplayBounds(CGDisplayMirrorsDisplay(displayID)), as InputInjector.bringPointerToDisplay does; InputInjector.handle(PointerEvent) uses CGDisplayBounds(displayID), which is older than this change. Whether the two bounds ever differ on a real Mac is unknown here. If they do, the pointer's frame is the one the pointer really moves in, so the touch mapping would be the one that is off. What settles it: on the real Mac with Built-in Display chosen, compare the bounds macOS reports for the Sidecar Mini display and for the main display, and do checklist step 57 (e). (declared severity: medium (unverified))
status: open

### DW-30: When a connection the Mac starts takes a live session's place, the stream view goes on listening to the old session's pointer positions, so the zoomed picture does not follow the new session's
origin: spec-deferred fa64a0bc18f3
location: Phone/StreamView.swift (StreamUIView.init, followPointer); Phone/PhoneApp.swift:268
source_spec: `tickets/epic-picture-zoom/tickets/story-the-zoomed-picture-follows-the-mac-pointer-plan.md`
severity: low
reason: Same root cause as the item story 1 deferred, and older than this change: StreamUIView keeps the session it was made with (`private let session`), and nothing gives the stream view a new identity when PhoneModel puts another session in the same screen. This change set `session.onPointerPosition` in the view's init, so following shares that fault; the deck's zoom buttons do read the new session's position. In that state the picture itself is already the old session's. What settles it: fixing the root cause (a new stream view for a new session), then connecting from the Mac menu during a live session.
status: open

### DW-31: The ten launcher simulator tests (testLauncher…) have never run, so the acceptance criteria tied to them are compiled, not passed.
origin: spec-deferred 5f14e17b9bf2
location: PhoneSimTests/SimulatorCheckUITests.swift
source_spec: `tickets/epic-app-launcher/tickets/story-open-a-mac-app-from-the-phone-plan.md`
severity: medium
reason: They run only in GitHub's simulator check against the stand-in Mac; no simulator may run on this Mac and this run pushes nothing. `build-for-testing` compiles them. Reading the result of GitHub's SimulatorCheck run on this change settles it. (declared severity: medium (unverified))
status: open

### DW-32: Edit mode's touches in the running phone app are checked only by four simulator tests that are compiled and have never run.
origin: spec-deferred 1bef04b12ea6
location: PhoneSimTests/SimulatorCheckUITests.swift:3857
source_spec: `tickets/epic-app-launcher/tickets/story-keep-favourites-in-my-apps-plan.md`
severity: high
reason: Maybe-false: reading the code cannot settle three things. (1) A tap on a minus badge reaches it through the clear view that lies over My Apps (ReorderSurface in Phone/LauncherSheet.swift). (2) The list stays still under a drag that begins on an app of My Apps, which rests on the list's scrolling waiting for that view's recognizer. (3) The test runner can tap myapp-remove-<name> while that view covers it. What settles it: a GitHub run of the SimulatorCheck scheme that passes testLauncherEditShowsABadgeOnEveryAppAndATapOnAnAppOpensNothing, testLauncherEditRemovesAddsAndDragsAppsInMyApps, testLauncherDoneAndEditEndEditModeAndAnEmptyMyAppsSaysHowToFillIt and testLauncherMyAppsIsKeptOverARestartAndHidesAnAppTheMacDoesNotList; on the iPhone, device-checklist.md step 65. (declared severity: high (unverified))
status: open

### DW-33: While an app is dragged in My Apps, every movement of the finger works out the whole list again, All Apps included.
origin: spec-deferred decb7154a23b
location: Phone/LauncherSheet.swift:269
source_spec: `tickets/epic-app-launcher/tickets/story-keep-favourites-in-my-apps-plan.md`
severity: medium
reason: Maybe-false: each movement sets held.location in Phone/LauncherSheet.swift, which runs sections(width:) again: the saved list is matched against the Mac's list, All Apps is sorted and every All Apps cell is made again, because the list lays out every app and not only those on screen. Whether that shows as the held app lagging behind the finger on a Mac with about 150 apps cannot be told without the iPhone. What settles it: device-checklist.md step 65 on the iPhone against the real Mac's list ("if the app stutters or lags behind the finger, write down which"). (declared severity: medium (unverified))
status: open

### DW-34: Each phrase is sent from the recogniser's interim text after 1 s without a change, and the request is then cancelled, so punctuation or corrections Apple adds only in its final result, and words still
origin: spec-deferred 0420e8030245
location: Phone/Dictation.swift (AppleRecogniser.endRequest, took); SidecarKit/Sources/SidecarKit/Dictation.swift (DictationSession.tick)
source_spec: `tickets/epic-dictation/tickets/story-dictate-into-the-mac-from-the-microphone-button-plan.md`
severity: medium
reason: Phone/Dictation.swift: endRequest() cancels the task and raises the phrase counter, so took() drops whatever the cancelled request still reports; DictationSession.tick sends the interim phrase at phrasePause. Not verifiable here: nothing of AppleRecogniser has run. Device checklist step 67 on a real iPhone settles it: speak two sentences with a pause and compare what the Mac types with what was said. If it loses text, end the request's audio and wait a short time for its final result before sending. (declared severity: medium (unverified))
status: open

### DW-35: Two older simulator tests that slide a finger off Microphone now depend on timing: if the simulator stalls for about a quarter of a second between the touch and the slide, the new half-second hold
origin: spec-deferred c1b0d0a1261a
location: PhoneSimTests/SimulatorCheckUITests.swift (the slide off Microphone in layout A, in testDictationMicrophoneIsOffUntilTheFirstPictureAndStopsWhenTheDeckGoes; the AXe swipe from the Microphone icon in
source_spec: `tickets/epic-dictation/tickets/story-dictation-history-resend-delete-and-clear-plan.md`
severity: medium
reason: Before this change it did not matter when the finger left Microphone. Now it must leave within 0.5 s (DeckButton.holdDuration). The layout A test presses for 0.2 s and then drags slowly; the layout C test swipes 100 pt with AXe, leaving the 44 pt icon about 0.22 s after touching. Not decidable here: the simulator check runs only on GitHub. One run of the SimulatorCheck scheme there settles it: testDictationMicrophoneIsOffUntilTheFirstPictureAndStopsWhenTheDeckGoes and the layout C test that slides off Microphone pass, or fail with the history sheet open. (declared severity: medium (unverified))
status: open

### DW-36: Paste and Type can hand the Mac up to 1 MB of text, which it types in one unpaced run of about 105,000 key events on its main thread.
origin: spec-deferred 1d56f76bb8a5
location: Host/InputInjector.swift:134
source_spec: `tickets/epic-more-menu/tickets/story-copy-paste-and-type-between-phone-and-mac-plan.md`
severity: medium
reason: Host/InputInjector.swift `type` posts each piece of at most 20 UTF-16 units as a key-down and key-up in one loop with no pause; this change did not touch it, but Paste and Type now feed it text up to TextLimit.bytes (1,048,576). Unverified whether a real Mac drops characters or the Mac app stops answering for a while. What would settle it: paste about 1 MB of plain text from the real iPhone into a text editor on the real Mac and compare. (declared severity: medium (unverified))
status: open

### DW-37: The Mac answers a Copy on the first look that sees its clipboard changed, so a clipboard written in two steps could be read half-written, including a password whose "secret" marker is added in a
origin: spec-deferred 9728fddecd1c
location: SidecarKit/Sources/SidecarKit/TextTransfer.swift:74
source_spec: `tickets/epic-more-menu/tickets/story-copy-paste-and-type-between-phone-and-mac-plan.md`
severity: high
reason: MacCopy.look in SidecarKit/Sources/SidecarKit/TextTransfer.swift answers at once when the change count differs, and HostController looks every 50 ms. NSPasteboard counts a change at clearContents, before any data is written, so a look that lands between an app's writes sees no marker (and may read the text) or no text ("nothing selected"). Unverified whether any real password manager writes the text before the marker, and the window is a few microseconds in every 50 ms. What would settle it: watch the general pasteboard's types on a real Mac while 1Password, Apple Passwords and Bitwarden copy a password. A fix that waits one more look changes the plan's matrix wording "nothingSelected at once" (E08-REQ-10), so it needs a plan change, not a patch. (declared severity: high (unverified))
status: open

### DW-38: The simulator test of the status bubble's replacement counts a go only inside narrow time windows and may fail on a slow GitHub machine with the app correct.
origin: spec-deferred 3fe262c8948d
location: PhoneSimTests/SimulatorCheckUITests.swift:5929
source_spec: `tickets/epic-more-menu/tickets/story-copy-paste-and-type-between-phone-and-mac-plan.md`
severity: medium
reason: testMoreStatusBubbleIsReplacedByANewMessageAndGoesAfterItsTimeOrOnATap in PhoneSimTests/SimulatorCheckUITests.swift counts a go only when the second answer lands 0.5 to 2.3 s after the first and the look is over within 2.4 s, with three goes; each tapCopy is two taps and a wait. The test has never run. What would settle it: read this test's result and its SIMCHECK lines in the first GitHub simulator run of this change. (declared severity: medium (unverified))
status: open
