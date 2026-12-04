---
title: 'TEA Test Design → BMAD Handoff Document'
version: '1.0'
workflowType: 'testarch-test-design-handoff'
inputDocuments:
  - '_bmad-output/test-artifacts/test-design/test-design-architecture.md'
  - '_bmad-output/test-artifacts/test-design/test-design-qa.md'
sourceWorkflow: 'testarch-test-design'
generatedBy: 'TEA Master Test Architect'
generatedAt: '2026-12-04'
projectName: 'Sidecar-Mini'
---

# TEA → BMAD Integration Handoff

## Purpose

This document bridges TEA's test design outputs with BMAD's epic/story decomposition workflow (`create-epics-and-stories`). It provides structured integration guidance so that quality requirements, risk assessments, and test strategies flow into implementation planning.

No epics or stories exist in this project yet. The epic names below are recommendations from this test design, not existing tickets.

**Status update 2026-12-04 (after this handoff was written):** The guidance below describes the code at commit `3259841`, when 9 tests existed. Since then, with no epics or stories created, part of the work was done directly:

- **Epic A (testable core):** nine pieces of logic moved into `SidecarKit`. Tests pass for P1-001, P1-009 and P2-009, and for the yes/no rules behind P1-008. P1-010 is not done: the display setup and teardown order stayed in `Host/HostController.swift`.
- **Epic B (automatic checks):** the push workflow exists (`.github/workflows/tests.yml`, B-2). P0-001, P2-002, P2-003 and P3-001 are not written.
- **Epic C (connection hardening):** R-004, R-010, R-011 and R-012 are fixed in code. P2-006 has tests, and so does the decision behind P2-001 scenario 1. P1-003, the fixed-byte tests of P1-005, P1-006, P1-007, P2-007 and P2-010 are not written.
- **Epic D (device verification):** nothing has been run. The checklist is now a page of its own, `device-checklist.md` in this folder.
- `swift test` runs 157 tests, all passing. Two acceptance statements were added under P1-002 (C-7 and C-8 are answered), making 92; there were 90.

## TEA Artifacts Inventory

| Artifact             | Path                      | BMAD Integration Point                               |
| -------------------- | ------------------------- | ---------------------------------------------------- |
| Test Design Document (architecture) | `_bmad-output/test-artifacts/test-design/test-design-architecture.md` | Epic quality requirements, blockers B-1 to B-3, clarifications C-1 to C-8 |
| Test Design Document (QA) | `_bmad-output/test-artifacts/test-design/test-design-qa.md` | Story acceptance criteria, coverage rows P0-001 to P3-002 |
| Risk Assessment      | (embedded in test design) | Epic risk classification, story priority             |
| Coverage Strategy    | (embedded in test design) | Story test requirements                              |
| Progress checkpoint  | `_bmad-output/test-artifacts/test-design/test-design-progress-system.md` | Record of sources read and decisions |

## Epic-Level Integration Guidance

### Risk References

Risks whose coverage row is P0 or P1, to carry as epic-level quality gates:

- **R-001** (TECH, score 6, P0-001): private virtual-display API may be missing on another macOS release. Recommended home: Epic B.
- **R-002** (TECH, score 6, P1-001): no test target for the Mac and iPhone apps. Recommended home: Epic A.
- **R-003** (TECH, score 6, P1-002): device features have no written check. Recommended home: Epic D.
- **R-011** (SEC, score 4, P1-003): a connection that has not proved it holds the key ends the live session. Recommended home: Epic C.
- **R-013** (OPS, score 6, P1-004): tests are not run on a push. Recommended home: Epic B.

Recommended epics:

- **Epic A: Testable core** - move device-free logic into `SidecarKit` (B-1) and test it: P1-001, P1-008, P1-009, P1-010, P2-009.
- **Epic B: Automatic checks** - push workflow (B-2), private API presence check and consistency checks: P0-001, P1-004, P2-002, P2-003, P3-001.
- **Epic C: Connection hardening** - R-004, R-010, R-011, R-012 and the connection tests: P0-002, P1-003, P1-005, P1-006, P1-007, P2-001, P2-006, P2-007, P2-010.
- **Epic D: Device verification** - device checklist and delay measurement: P1-002, P2-004, P2-005, P3-002.

### Quality Gates

- Epic A is done when P1-001, P1-008, P1-009 and P1-010 pass under `swift test` and the three compile checks from `AGENTS.md` pass.
- Epic B is done when a push to `main` runs `swift test --package-path SidecarKit` and P0-001 scenarios 1 and 2 pass on every macOS version named in the answer to C-2.
- Epic C is done when P0-002 passes at 100% and P1-003 passes after the R-011 recommendation is approved and implemented.
- Epic D is done when one dated device checklist sheet records a result for each of the 15 scenarios of P1-002.
- Across all epics: P0 pass rate 100%, P1 pass rate at least 95%.

## Story-Level Integration Guidance

### P0/P1 Test Scenarios → Story Acceptance Criteria

Each line is one testable statement. A scenario with two observable responses is written as two statements. All thresholds come from the source code.

Statements under P1-003 and P1-004 were proposed behaviour when this was written. Updated 2026-12-04: the project owner approved both, and the R-011 fix and the push workflow (B-2) are built. P1-002 scenario 14 (connection ends during a drag) had no statement because the expected behaviour was unknown (C-7); it has one now.

- P0-001 (R-001): The running macOS shall provide the classes `CGVirtualDisplay`, `CGVirtualDisplayDescriptor`, `CGVirtualDisplayMode` and `CGVirtualDisplaySettings`.
- P0-001 (R-001): The running macOS shall respond to every selector declared in `Host/CGVirtualDisplay.h`.
- P0-001 (R-001): When a `VirtualDisplay` of 1878×2670 pixels at 120 Hz is created, the Mac shall list one additional active display.
- P0-001 (R-001): When that `VirtualDisplay` is released, the Mac shall remove it from the active display list.

- P0-002: When a client connects with a key the listener holds, the listener shall deliver the client's message.
- P0-002: If a client presents a known host ID with a different secret, then the listener shall refuse the connection during the TLS handshake.
- P0-002: If a client presents a host ID the listener does not hold, then the listener shall refuse the connection during the TLS handshake.
- P0-002: While the listener holds no keys, the listener shall refuse every connection.
- P0-002: If a client sends bytes without starting TLS, then the listener shall deliver no message.

- P1-001 (R-002): When a `ScreenInfo` side is longer than 3840 pixels, `HostController.pixelSize` shall scale both sides by the same factor so the longer side is 3840.
- P1-001 (R-002): When a `ScreenInfo` side is below 320 pixels, `HostController.pixelSize` shall use 320 for that side.
- P1-001 (R-002): When a scaled side is odd, `HostController.pixelSize` shall return the next lower even number.
- P1-001 (R-002): When `maxRefreshRate` is below 30, `HostController.frameRate` shall return 30.
- P1-001 (R-002): When `maxRefreshRate` is above 120, `HostController.frameRate` shall return 120.
- P1-001 (R-002): When `maxRefreshRate` is 60, `HostController.frameRate` shall return 60.
- P1-001 (R-002): When `fps` is 60, `Pipeline.bitrate` shall return 20,000,000.
- P1-001 (R-002): When `fps` is 120, `Pipeline.bitrate` shall return 30,000,000.
- P1-001 (R-002): When finger speed is 600 points per second, `PointerTracker` shall apply a gain of 2 × `sensitivity`.
- P1-001 (R-002): When finger speed is 1500 points per second or more, `PointerTracker` shall apply a gain of 3.5 × `sensitivity`.
- P1-001 (R-002): When a result has a fractional part, `PointerTracker` shall add that fraction to the next result.
- P1-001 (R-002): When `reset` is called, `PointerTracker` shall discard the stored fraction.
- P1-001 (R-002): When a display is dropped at a proposed origin, `DisplayArranger.snappedOrigin` shall return the nearest position flush against an edge of another display.
- P1-001 (R-002): `DisplayArranger.snappedOrigin` shall keep at least 40 points of overlap along the shared edge.
- P1-001 (R-002): `DisplayArranger.snappedOrigin` shall not return a position that overlaps another display.
- P1-001 (R-002): While the hinge is partially open at 50 or at 140 degrees, `HingeMonitor.isLaptopAngle` shall be true.
- P1-001 (R-002): While the hinge is partially open at 49 or at 141 degrees, `HingeMonitor.isLaptopAngle` shall be false.
- P1-001 (R-002): While the hinge is not partially open, `HingeMonitor.isLaptopAngle` shall be false.
- P1-001 (R-002): When a modifier is tapped once, `ModifierState` shall include it in `active` until `consume` is called.
- P1-001 (R-002): When a modifier is released after a key was pressed while it was held, `ModifierState` shall not latch it.
- P1-001 (R-002): When a latched modifier is tapped again within 0.35 s, `ModifierState` shall lock it.
- P1-001 (R-002): When a second press arrives within 0.4 s and within 8 points of the first, `InputInjector` shall set the click count to 2.
- P1-001 (R-002): When a press arrives 0.4 s or more after the previous press, `InputInjector` shall set the click count to 1.
- P1-001 (R-002): When a `PointerEvent` has x or y outside 0...1, `InputInjector` shall place the pointer inside the display's bounds.

- P1-002 (R-003): When an iPhone running the phone app is connected by USB, the Mac app shall show "Streaming to {name} over USB".
- P1-002 (R-003): When the user chooses a Mac in the phone app's list, the phone app shall show that Mac's display.
- P1-002 (R-003): When the user chooses "Connect to {phone}" in the Mac menu, the phone app shall show the Mac's display.
- P1-002 (R-003): When the phone is rotated during a session, the Mac app shall log "resized in place".
- P1-002 (R-003): When the phone is folded or unfolded during a session, the Mac app shall resize the display to the new screen size.
- P1-002 (R-003): While Laptop layout is Auto, the screen is taller than wide, and the hinge is partially open between 50 and 140 degrees, the phone app shall show the input deck on the lower half.
- P1-002 (R-003): When the user taps the picture, the Mac shall click at the tapped position.
- P1-002 (R-003): When the user drags on the picture, the Mac shall press at the start position and drag to the finger's position.
- P1-002 (R-003): When the user drags with two fingers, the Mac shall scroll the content under the pointer.
- P1-002 (R-003): When the user taps with two fingers, the Mac shall right-click at the tapped position.
- P1-002 (R-003): When the user presses a key on the on-screen keyboard, the Mac shall type it into the frontmost app.
- P1-002 (R-003): When the user moves a finger on the trackpad, the Mac shall move its cursor from its current position.
- P1-002 (R-003): When the user chooses "Mirror of Main Display", the phone app shall show a copy of the main display.
- P1-002 (R-003): When the user presses Disconnect in the phone app, the Mac shall remove the virtual display.
- P1-002 (R-003): While USB is turned off after Disconnect in the phone app, the phone app shall accept no USB connection.
- P1-002 (R-003): When the user chooses Disconnect in the Mac's menu during a USB session, the Mac app shall make no USB connection to that phone until it is plugged in again or a connection is asked for.
- P1-002 (R-003): If a session ends while the phone is holding a mouse button down, then the Mac app shall release that button.
- P1-002 (R-003): When the user chooses "Reset Wi-Fi Security Key" during a Wi-Fi session, the Mac app shall end the session.

- P1-003 (R-011): If a plain TCP connection reaches the Mac's port during a live session, then the Mac app shall keep the live session streaming.
- P1-003 (R-011): If a TLS attempt with a wrong key reaches the Mac's port during a live session, then the Mac app shall keep the live session streaming.
- P1-003 (R-011): If a connection reaches the phone app's Wi-Fi listener during a live session without completing the handshake, then the phone app shall keep the live session streaming.

- P1-004 (R-013): When a push contains a failing test, the push workflow shall report a failed check.

- P1-005: The `Message` decoder shall return the message that was encoded, for each of the 9 message kinds.
- P1-005: If the type byte is not a known `MessageType`, then the `Message` decoder shall return nil.
- P1-005: If a payload is shorter than its layout, then the `Message` decoder shall throw.
- P1-005: The `Message` encoder shall write type byte 1 for `hello`.
- P1-005: The `Message` encoder shall write type byte 2 for `screenChanged`.
- P1-005: The `Message` encoder shall write type byte 3 for `videoFormat`.
- P1-005: The `Message` encoder shall write type byte 4 for `videoFrame`.
- P1-005: The `Message` encoder shall write type byte 5 for `pointer`.
- P1-005: The `Message` encoder shall write type byte 6 for `scroll`.
- P1-005: The `Message` encoder shall write type byte 7 for `keyframeRequest`.
- P1-005: The `Message` encoder shall write type byte 8 for `key`.
- P1-005: The `Message` encoder shall write type byte 9 for `relativePointer`.
- P1-005: `Message.framed` shall begin with a 4-byte big-endian length equal to the payload length plus 1.

- P1-006: When a message arrives in two pieces, `FramedConnection` shall deliver it once.
- P1-006: When two messages arrive together, `FramedConnection` shall deliver two messages.
- P1-006: If a length of 0 arrives, then `FramedConnection` shall close with `WireError.badLength(0)`.
- P1-006: If a length above `Wire.maxMessageSize` arrives, then `FramedConnection` shall close with `WireError.badLength`.
- P1-006: If the peer closes inside a message body, then `FramedConnection` shall close with `WireError.truncated`.

- P1-007: When the connection becomes ready, `ClientSession` shall report `.waitingForVideo`.
- P1-007: When the connection becomes ready, `ClientSession` shall send `hello`.
- P1-007: When the first `videoFrame` arrives, `ClientSession` shall report `.streaming`.
- P1-007: If the TLS handshake fails, then `ClientSession` shall report `.authenticationFailed`.
- P1-007: When the peer closes the connection, `ClientSession` shall report `.closed`.
- P1-007: When a keyframe is needed twice within 0.5 s, `ClientSession` shall send one `keyframeRequest`.

- P1-008: While a USB session is active, the Mac app shall refuse a Wi-Fi connection.
- P1-008: When a USB connection opens during a Wi-Fi session, the Mac app shall replace the Wi-Fi session with the USB session.
- P1-008: While Screen Recording is not granted, the Mac app shall make no USB connection attempt.

- P1-009: When a non-keyframe is ready while `pendingBytes` is above 1,500,000, `Pipeline` shall drop it.
- P1-009: When `Pipeline` first drops a frame, `Pipeline` shall request one keyframe from the encoder.
- P1-009: While dropping, `Pipeline` shall drop every non-keyframe.
- P1-009: When a keyframe is ready, `Pipeline` shall send it.
- P1-009: When a frame comes from an encoder that has been replaced, `Pipeline` shall not send it.

- P1-010: When a client closes right after `hello`, the Mac app shall leave no pipeline running.
- P1-010: When two `screenChanged` messages arrive in quick succession, the Mac app shall end with the display at the size of the last one.
- P1-010: When a new client connects during setup for an earlier client, the Mac app shall stop the earlier pipeline before starting the new one.
- P1-010: If the virtual display cannot be created, then the Mac app shall show "Couldn't create the virtual display".
- P1-010: If the virtual display cannot be created, then the Mac app shall cancel the client connection.

### Data-TestId Requirements

Not applicable. The apps are native SwiftUI and UIKit with no web page, and this design plans no automated UI test. If UI automation is added later, the equivalent is an accessibility identifier on each control; none is required now.

## Risk-to-Story Mapping

| Risk ID | Category | P×I | Recommended Story/Epic | Test Level |
| ------- | -------- | --- | ---------------------- | ---------- |
| R-001 | TECH | 2×3=6 | Epic B: Automatic checks (P0-001) | Integration |
| R-002 | TECH | 3×2=6 | Epic A: Testable core (P1-001) | Unit |
| R-003 | TECH | 2×3=6 | Epic D: Device verification (P1-002) | E2E |
| R-004 | TECH | 2×2=4 | Epic C: Connection hardening (P2-001) | Integration |
| R-005 | TECH | 1×2=2 | Epic B: Automatic checks (P3-001) | Integration |
| R-006 | SEC | 1×3=3 | Epic B: Automatic checks (P2-002) | Integration |
| R-007 | TECH | 2×2=4 | Epic B: Automatic checks (P2-003) | Integration |
| R-008 | OPS | 1×2=2 | Epic D: Device verification (P2-004) | E2E |
| R-009 | PERF | 2×2=4 | Epic D: Device verification (P2-005) | E2E |
| R-010 | TECH | 1×2=2 | Epic C: Connection hardening (P2-006) | Unit |
| R-011 | SEC | 2×2=4 | Epic C: Connection hardening (P1-003) | Integration |
| R-012 | TECH | 2×2=4 | Epic C: Connection hardening (P2-007) | Integration |
| R-013 | OPS | 3×2=6 | Epic B: Automatic checks (P1-004) | Unit |

## Recommended BMAD → TEA Workflow Sequence

1. **TEA Test Design** (`TD`) → produces this handoff document
2. **BMAD Create Epics & Stories** → consumes this handoff, embeds quality requirements
3. **TEA ATDD** (`AT`) → generates acceptance tests per story
4. **BMAD Implementation** → developers implement with test-first guidance
5. **TEA Automate** (`TA`) → generates full test suite
6. **TEA Trace** (`TR`) → validates coverage completeness

## Phase Transition Quality Gates

| From Phase          | To Phase            | Gate Criteria                                          |
| ------------------- | ------------------- | ------------------------------------------------------ |
| Test Design         | Epic/Story Creation | All P0 risks have mitigation strategy                  |
| Epic/Story Creation | ATDD                | Stories have acceptance criteria from test design      |
| ATDD                | Implementation      | Failing acceptance tests exist for all P0/P1 scenarios |
| Implementation      | Test Automation     | All acceptance tests pass                              |
| Test Automation     | Release             | Trace matrix shows ≥80% coverage of P0/P1 requirements |
