---
workflowStatus: 'completed'
totalSteps: 5
stepsCompleted: ['step-01-detect-mode', 'step-02-load-context', 'step-03-risk-and-testability', 'step-04-coverage-plan', 'step-05-generate-output']
lastStep: 'step-05-generate-output'
nextStep: ''
lastSaved: '2026-12-04'
workflowType: 'testarch-test-design'
inputDocuments:
  - 'AGENTS.md'
  - 'project.yml'
  - 'SidecarKit/Sources/SidecarKit/'
  - 'SidecarKit/Tests/SidecarKitTests/'
  - 'Host/'
  - 'Phone/'
  - 'Viewer/ViewerApp.swift'
  - '.github/workflows/claude.yml'
  - '.github/workflows/claude-code-review.yml'
  - '.claude/skills/bmod-tea/knowledge/adr-quality-readiness-checklist.md'
  - '.claude/skills/bmod-tea/knowledge/nfr-criteria.md'
  - '.claude/skills/bmod-tea/knowledge/test-levels-framework.md'
  - '.claude/skills/bmod-tea/knowledge/risk-governance.md'
  - '.claude/skills/bmod-tea/knowledge/test-quality.md'
  - '.claude/skills/bmod-tea/knowledge/playwright-cli.md'
---

# Test Design for QA: Sidecar Mini (whole system)

**Purpose:** Test execution recipe for QA team. Defines what to test, how to test it, and what QA needs from other teams.

**Date:** 2026-12-04
**Author:** TEA Master Test Architect
**Status:** Draft
**Project:** Sidecar-Mini

**Related:** See Architecture doc (test-design-architecture.md) for testability concerns and architectural blockers.

**Status update 2026-12-04 (after this plan was written):** The sections below describe the code at commit `3259841`, when 9 tests existed. Counts, estimates and "today" in them refer to that commit unless a line says otherwise. Since then:

- **Tests:** `swift test` runs 157 tests in 15 test classes, all passing (was 9 in 3). `SidecarKit` line coverage is 68.55%, 717 of 1,046 lines (was 51.65%, 408 of 790).
- **Rows that now have tests:** P1-001 (all seven pieces of logic), P1-009 (`FrameDropperTests`), P2-006 (`WireTests`: non-finite input is rejected, a huge finite value decodes and is clamped to the integer range), P2-009 (`USBMuxPacketTests`). For P1-008 and P2-001 scenario 1 the decision is tested (`SessionRulesTests`, `RefusalMessageTests`, `RefusalDeliveryTests`) but the code in `Host/HostController.swift` that calls it is not. `PairingTLSTests` gained a third test, `testWithoutTheKeyNeitherSideBecomesReady`.
- **Rows with no test yet:** P0-001, P1-003, the fixed-byte tests of P1-005, P1-006, P1-007, P1-010, P2-002, P2-003, P2-007 scenario 1, P2-010, P3-001.
- **Blockers:** B-1 is done for nine pieces of logic; the display setup and teardown order (P1-010) stayed in `Host/HostController.swift`. B-2 is done: `.github/workflows/tests.yml` runs the tests and the three compile checks on every push to `main` and every pull request. B-3 is answered (C-1, C-2 and C-4; see "Clarifications needed" in the architecture document).
- **Fixes in code:** R-010, R-011 and R-012. R-004: the Mac refuses a phone whose `protocolVersion` differs and tells the phone why. C-7: when a session ends, the Mac releases any mouse button the phone was holding. C-8: Disconnect in the Mac's menu over USB stays disconnected until the phone is plugged in again or a connection is asked for.
- **Simulator check (added 2026-12-05):** `PhoneSimTests/` runs the phone app in the iPhone Duo simulator against a stand-in Mac, on GitHub on every change. It covers the phone's half of P1-002 scenarios 2, 5, 6, 7, 8, 10, 11 and 13, P1-003 scenario 3, P2-001 scenario 1 (the refused message reaches the user) and P2-004 scenario 1. Scenarios 5 and 6 move to it for the phone's side; the real-phone checklist keeps one fold and one bend per release, for the real hinge sensor and the look with a live picture. Since 2026-12-05 it folds and turns the simulator with AXe, a tool that runs on the Mac (`PhoneSimTests/fold-helper.py`), not through private Apple interfaces.
- **Device checklist:** it now has a page of its own, `device-checklist.md` in this folder: the 15 scenarios of P1-002 and the device scenarios of P1-003, P2-004 and P2-007. No scenario on it has been run, and no change made since `3259841` has run on a real Mac and iPhone.

---

## Executive Summary

**Scope:** The Mac app, the iPhone app, the Mac test viewer and the shared `SidecarKit` package at commit `3259841`. No PRD or ADR exists; the plan is based on the source code and `AGENTS.md`, as the project owner approved on 2026-12-04.

**Risk Summary:**

- Total Risks: 13 (4 high-priority score ≥6, 6 medium, 3 low)
- Critical Categories: TECH (3 of the 4 high-priority risks), OPS (1)

**Coverage Summary:**

- P0 tests: ~6 (critical paths, security)
- P1 tests: ~77 (important features, integration)
- P2 tests: ~24 (edge cases, regression)
- P3 tests: ~2 (exploratory, benchmarks)
- **Total**: ~109 planned scenarios, 9 of which existed as tests when this plan was written (~1-2 weeks with one developer). Updated 2026-12-04: `swift test` now runs 157 tests; see the status update above for which rows they cover

---

## Not in Scope

**Components or systems explicitly excluded from this test plan:**

| Item       | Reasoning                   | Mitigation                                                                      |
| ---------- | --------------------------- | ------------------------------------------------------------------------------- |
| **Apple's own services** (iCloud Keychain sync, Bonjour, the USB service `usbmuxd`, ScreenCaptureKit, the H.264 hardware encoder and decoder) | Not this project's code; cannot be changed or simulated | The device checklist (P1-002) exercises them through the apps |
| **Picture quality** (sharpness, colour) | No source states a requirement | Looked at during the device checklist; no pass threshold |
| **Load and scale testing** | The design serves one client at a time (`Host/HostController.swift:10`) | None needed |
| **The two Claude GitHub workflows' own behaviour** | Tooling, not product | R-013 covers only the missing push check |
| **`Host/ArrangeView.swift`, `Viewer/VideoSurface.swift`** | Not read for this plan | The snapping rule they use is covered by P1-001 scenarios 13-15 |

**Note:** These exclusions are proposed by this plan and have not yet been reviewed by the project owner.

---

## Dependencies & Test Blockers

**CRITICAL:** QA cannot proceed without these items from other teams.

### Backend/Architecture Dependencies (Pre-Implementation)

**Source:** See Architecture doc "Quick Guide" for detailed mitigation plans

1. **B-1: App logic moved into `SidecarKit`** - Project owner - Before the next release after 0.1.0 - **Done 2026-12-04 except P1-010**
   - QA needs the session rules, display sizing, frame-drop rule, pointer acceleration, display snapping, hinge angle rule, modifier keys and USB packet format where `swift test` can load them.
   - Blocks: P1-001, P1-003, P1-008, P1-009, P1-010, P2-007, P2-009.

2. **B-2: Tests run on every push** - Project owner - Before the next release after 0.1.0 - **Done 2026-12-04** (`.github/workflows/tests.yml`)
   - QA needs a workflow with a `push` trigger running `swift test --package-path SidecarKit` and the three compile checks.
   - Blocks: P1-004, and the value of every other automated test.

3. **B-3: Answers to C-1, C-2 and C-4** - Project owner - Before the next release after 0.1.0 - **Answered 2026-12-04**
   - QA needs the acceptable delay, the supported macOS versions and the intended behaviour on a version mismatch.
   - Blocks: a pass or fail result for P2-005, P0-001 and P2-001 scenario 1.

### QA Infrastructure Setup (Pre-Implementation)

1. **Test Data Factories** - QA
   - Keys: `HostKey(hostID:hostName:secret: Trust.makeSecret())`, a fresh random key per test, as `PairingTLSTests` does today.
   - Fake connection: one class implementing `MessageChannel` that records sent messages and lets a test set `pendingBytes`.
   - Nothing is stored between tests, so no cleanup step is needed beyond cancelling listeners.

2. **Test Environments** - QA
   - Local: any Mac with Xcode 27.2; `cd SidecarKit && swift test` (157 tests in about 0.4 s on 2026-12-04; 9 tests in 0.02 s when this plan was written).
   - CI/CD: the `xcode-27` runner the existing workflows use; no Screen Recording there, so no display or capture tests.
   - Device: the owner's Mac and iPhone, with Screen Recording and Accessibility allowed for Sidecar Mini.

**Example factory pattern:**

```swift
import XCTest
@testable import SidecarKit

/// Records what the code under test sends; the test sets pendingBytes to imitate a slow link.
final class FakeChannel: MessageChannel {
    var onEvent: ((ChannelEvent) -> Void)?
    var pendingBytes = 0
    var remoteDescription = "fake"
    private(set) var sent: [Message] = []
    func start() { onEvent?(.ready) }
    func send(_ message: Message) { sent.append(message) }
    func cancel() { onEvent?(.closed(nil)) }
}

final class FakeChannelTests: XCTestCase {
    func testRecordsSentMessages() {
        let channel = FakeChannel()
        channel.send(.keyframeRequest)
        XCTAssertEqual(channel.sent, [.keyframeRequest])
    }
}
```

This example compiled and its test passed on 2026-12-04 in a scratch copy of `SidecarKit` outside the repository. It is not in the repository.

---

## Risk Assessment

**Note:** Full risk details in Architecture doc. This section summarizes risks relevant to QA test planning.

### High-Priority Risks (Score ≥6)

| Risk ID    | Category | Description         | Score       | QA Test Coverage             |
| ---------- | -------- | ------------------- | ----------- | ---------------------------- |
| **R-001** | TECH | Private virtual-display API may be missing on another macOS release; then nothing streams. | **6** | P0-001: presence check for classes and selectors, plus one on-device display creation. |
| **R-002** | TECH | No test target for the Mac and iPhone apps; their decision logic cannot be tested. | **6** | P1-001: unit tests for each moved piece of logic. |
| **R-003** | TECH | Core device features have no automated test and no written manual procedure. | **6** | P1-002: scripted device checklist, 15 scenarios, results recorded per run. |
| **R-013** | OPS | No automatic run of the tests on a push; a broken test goes unreported. | **6** | P1-004: a push with a failing test produces a failed check. |

### Medium/Low-Priority Risks (Score 1-5)

| Risk ID | Category | Description         | Score   | QA Test Coverage             |
| ------- | -------- | ------------------- | ------- | ---------------------------- |
| R-004 | TECH | Version mismatch between Mac and phone drops the connection without explanation. | 4 | P2-001: connection-level tests for a differing version and for an unknown message code. |
| R-005 | TECH | Bonjour service names are kept in two places with no consistency check. | 2 | P3-001: one test compares `Wire.swift` constants with `project.yml`. |
| R-006 | SEC | Team ID is kept in three places; a mismatch refuses every connection. | 3 | P2-002: consistency test across the three copies. |
| R-007 | TECH | A connection, listener or timer on the wrong queue crashes the app; nothing enforces the rule. | 4 | P2-003: source scan run with the test suite. |
| R-008 | OPS | Background keep-alive depends on three parts with no check that all remain. | 2 | P2-004: device check of a backgrounded session, plus a scan for the three parts. |
| R-009 | PERF | Delay from Mac to phone is unmeasured and has no stated target. | 4 | P2-005: two measured runs, results recorded with the host stats line. |
| R-010 | TECH | A scroll or trackpad message carrying a non-finite number crashes the Mac app. | 2 | P2-006: decode tests with NaN, infinity and an out-of-range value. |
| R-011 | SEC | A connection that has not yet proved it holds the key ends the live session. | 4 | P1-003: plain TCP and wrong-key attempts during a live session. |
| R-012 | TECH | Capture stopping with an error is not handled; the picture freezes silently. | 4 | P2-007: stop capture with an error and check the status line. |

---

## NFR Test Coverage Plan

**Purpose:** Map NFR requirements to planned validation work. This section defines what evidence QA should create or collect; it does not assign final PASS/CONCERNS/FAIL status.

| NFR Category    | Requirement / Threshold | Planned Validation                         | Tool / Level         | Evidence Artifact             | Priority |
| --------------- | ----------------------- | ------------------------------------------ | -------------------- | ----------------------------- | -------- |
| Security        | Only a device holding the Mac's key connects | P0-002: right key, wrong key, unknown ID, no keys, no TLS | XCTest / Integration | `swift test` output saved by the push check | P0 |
| Security        | An unproven connection does not end the live session (proposed; see R-011) | P1-003 | XCTest and device / Integration | `swift test` output; device checklist sheet | P1 |
| Security        | Team ID equal in three places | P2-002 | XCTest / Integration | `swift test` output | P2 |
| Performance     | Delay threshold UNKNOWN (C-1) | P2-005: 10 photographed readings each over USB and Wi-Fi, plus the host stats line | Manual / E2E | `_bmad-output/test-artifacts/test-design/delay-{date}.md` | P2 |
| Performance     | Frames are dropped above 1,500,000 unsent bytes | P1-009 | XCTest / Unit | `swift test` output | P1 |
| Reliability     | Sessions connect, resize, survive the background and end cleanly; thresholds UNKNOWN (C-6) | P1-002, P2-004, P2-007 | Manual / E2E | `_bmad-output/test-artifacts/test-design/device-checklist-{date}.md` | P1 |
| Reliability     | Bad input never stops the Mac app | P2-006, P1-006 | XCTest / Unit and Integration | `swift test` output | P2 |
| Maintainability | No stated target; baseline 51.65% line coverage of `SidecarKit` | Coverage report on each push; P1-004 | `swift test --enable-code-coverage`, `llvm-cov report` | Coverage report from the push check | P1 |

**Missing thresholds or evidence sources:** acceptable delay (C-1); supported macOS versions (C-2); background survival time (C-6); a coverage target. Updated 2026-12-04: the push check exists (`.github/workflows/tests.yml`, B-2). It keeps the `swift test` output in the run's log; it does not produce a coverage report.

---

## Entry Criteria

**QA testing cannot begin until ALL of the following are met:**

- [ ] The project owner has reviewed the risks, the exclusions and the clarifications C-1 to C-8
- [ ] `cd SidecarKit && swift test` passes on the developer's Mac (true on 2026-12-04: 157 of 157)
- [ ] The fake `MessageChannel` and key factory exist in the test target
- [ ] B-1 is done for the rows that name it; rows that do not name B-1 or B-2 can start now
- [ ] For the device checklist: both apps are built from the same commit and installed on the Mac and the iPhone
- [ ] For the device checklist: Screen Recording and Accessibility are allowed for Sidecar Mini on the Mac

## Exit Criteria

**Testing phase is complete when ALL of the following are met:**

- [ ] All P0 tests passing (100%)
- [ ] At least 95% of P1 tests passing, and each failure triaged and accepted by the project owner
- [ ] The mitigations for R-001, R-002, R-003 and R-013 are complete
- [ ] No open defect that stops streaming, or that lets a device without the key connect
- [ ] `SidecarKit` line coverage is at least 80% (baseline 51.65%); app-target code is counted once B-1 has moved it
- [ ] Evidence named in the NFR Test Coverage Plan exists for security, performance, reliability and maintainability; the PASS/CONCERNS/FAIL decision is left to `nfr-assess`
- [ ] One dated device checklist sheet exists for the release, with the macOS and iOS versions

---

## Test Coverage Plan

**IMPORTANT:** P0/P1/P2/P3 = **priority and risk level** (what to focus on if time-constrained), NOT execution timing. See "Execution Strategy" for when tests run.

Each scored risk has exactly one row. A row with `-` in Risk Link covers behaviour the sources describe as already working.

### P0 (Critical)

**Criteria:** Critical business, security, data-integrity, or compliance impact with no safe workaround. Risk score is supporting evidence and is not a required condition.

| Test IDs   | Requirement   | Test Level | Risk Link | Test Count | Notes   |
| ---------- | ------------- | ---------- | --------- | ---------: | ------- |
| **P0-001** | The private virtual-display classes and every selector declared in `Host/CGVirtualDisplay.h` exist on the running macOS | Integration | R-001 |          3 | Mechanism: a class or selector is absent, so `VirtualDisplay.init?` returns nil. Boundary: the app to the macOS CoreGraphics framework. Level: Integration. Scenarios: (1) the four classes resolve by name; (2) each of the 17 declared selectors responds; (3) on a Mac with Screen Recording allowed, creating a 1878×2670 display at 120 Hz adds one entry to the active display list and releasing it removes that entry. Consequence: no virtual display, so nothing streams. Workaround: none in the sources. Scenario 3 runs locally only. |
| **P0-002** | Only a device holding the Mac's key completes a connection | Integration | - |          3 | Existing: `testOnlyPairedKeysConnect`, `testHostWithNoPairingsRefusesEveryone`. New: (3) a plain TCP client that never starts TLS delivers no message to the listener. Consequence of failure: any device on the network can drive the Mac's mouse and keyboard. Workaround: none. |

**Total P0:** ~6 tests

---

### P1 (High)

**Criteria:** Core, frequent, or complex behavior with material user reach and a limited workaround. Risk score is supporting evidence and is not a required condition.

| Test IDs   | Requirement   | Test Level | Risk Link | Test Count | Notes   |
| ---------- | ------------- | ---------- | --------- | ---------: | ------- |
| **P1-001** | Decision logic now in `Host/` and `Phone/` returns correct results | Unit | R-002 |         24 | Mechanism: logic sits in app targets no test can load. Boundary: none. Level: Unit. Depends on B-1. Scenarios: `pixelSize` (1) caps the longer side at 3840 and keeps the shape, (2) raises a side below 320 to 320, (3) returns even numbers for odd input; `frameRate` (4) below 30 gives 30, (5) above 120 gives 120, (6) 60 gives 60; `Pipeline.bitrate` (7) 60 gives 20,000,000, (8) 120 gives 30,000,000; `PointerTracker` (9) at 600 points per second the gain is 2 × `sensitivity`, (10) at 1500 points per second or more the gain is 3.5 × `sensitivity`, (11) the fractional remainder is added to the next call, (12) `reset` clears the remainder; `snappedOrigin` (13) lands flush against the nearest edge, (14) keeps at least 40 points of shared edge, (15) never overlaps a third display; `isLaptopAngle` (16) true at 50 and at 140 degrees while partially open, (17) false at 49 and at 141, (18) false when not partially open; `ModifierState` (19) a tap latches and `consume` clears it, (20) a modifier held while a key is pressed is not latched on release, (21) a second tap within 0.35 s locks it and `consume` leaves it locked; click count (22) a second press within 0.4 s and 8 points counts 2, (23) a later or farther press counts 1; pointer position (24) x or y outside 0...1 is clamped inside the display. Consequence: wrong display size or misplaced input. Workaround: limited (reconnect does not fix wrong logic). |
| **P1-002** | Device features work on a real Mac and iPhone | E2E | R-003 |         15 | Mechanism: features need hardware no test can simulate. Boundary: Mac app and iPhone app on real devices. Level: E2E. Manual checklist, result recorded per scenario: (1) plugging in USB connects and the Mac menu reads "Streaming to {name} over USB"; (2) choosing the Mac in the phone's list connects over Wi-Fi; (3) "Connect to {phone}" in the Mac menu connects; (4) rotating the phone resizes the display and the Mac log contains "resized in place"; (5) folding and unfolding resizes the display; (6) with Laptop layout on Auto, bending to between 50 and 140 degrees splits the screen; (7) a tap clicks the item under the finger; (8) a drag moves a window; (9) two-finger drag scrolls and two-finger tap right-clicks; (10) the on-screen keyboard types text and ⌘C copies; (11) the trackpad moves the Mac's cursor across displays; (12) Mirror and Extend switch; (13) Disconnect in the phone app removes the display from the Mac and USB stays off until "Connect over USB Again"; Disconnect in the Mac's menu over USB stays disconnected until the phone is plugged in again or a connection is asked for (C-8, answered 2026-12-04); (14) disconnecting during a drag leaves no mouse button held (C-7, answered 2026-12-04: the Mac releases it); (15) "Reset Wi-Fi Security Key" ends a Wi-Fi session. Consequence: a core feature is broken. Workaround: limited. |
| **P1-003** | A connection that has not proved it holds the key does not end the live session | Integration | R-011 |          3 | Mechanism: the active client is cancelled when a connection arrives, before its handshake. Boundary: the listener's connection boundary on the side that lacks the control. Level: Integration. Scenarios: (1) during a live Wi-Fi session, a plain TCP connection to the Mac's port leaves the session streaming; (2) a TLS attempt with a wrong key leaves it streaming; (3) on the phone, a connection to its Wi-Fi listener during a session leaves the session streaming (device). Scenarios 1 and 2 depend on B-1 or run by hand with the Viewer. Consequence: session ends. Workaround: reconnect (limited: it can be repeated at will). |
| **P1-004** | A push that breaks a test is reported automatically | Unit | R-013 |          1 | Mechanism: no workflow runs the tests on a push. Boundary: none inside the product; the control governs the unit and integration suite, so the row takes Unit. Scenario: a push containing a failing test produces a failed check. Depends on B-2. Consequence: every other automated test in this plan can fail unseen. Workaround: run `swift test` by hand before each commit (limited: relies on memory). |
| **P1-005** | Each message keeps its code and byte layout | Unit | - |         13 | Existing: `testRoundTripsEveryMessage`, `testUnknownTypeIsIgnored`, `testTruncatedPayloadThrows`. A round trip still passes when a code is renumbered on both sides, so add fixed-byte tests: one per message code 1 to 9 (9 tests) and one for the 4-byte big-endian length that counts the type byte. Source: "Never renumber or reuse a `MessageType` code or change an existing message's layout" (`AGENTS.md`). |
| **P1-006** | `FramedConnection` delivers whole messages over a real connection | Integration | - |          5 | Loopback, port chosen by the system. (1) a message arriving in two pieces is delivered once; (2) two messages arriving together are delivered as two; (3) a length of 0 closes with `badLength(0)`; (4) a length above `Wire.maxMessageSize` closes with `badLength`; (5) the peer closing inside a message body closes with `WireError.truncated`. |
| **P1-007** | `ClientSession` reports the correct state | Integration | - |          5 | Loopback with a test listener. (1) ready moves `.connecting` to `.waitingForVideo` and sends `hello`; (2) the first `videoFrame` moves to `.streaming`; (3) a wrong key ends in `.authenticationFailed`; (4) the peer closing ends in `.closed`; (5) two keyframe needs within 0.5 s send one `keyframeRequest`. `ClientSession.swift` has 0% line coverage today. |
| **P1-008** | One client at a time, USB preferred | Integration | - |          3 | Depends on B-1. (1) a Wi-Fi connection arriving during a USB session is refused (`HostController.swift:219`); (2) a USB connection replaces a Wi-Fi session (`HostController.swift:94`); (3) no USB attempt is made while Screen Recording is missing or capture was denied. |
| **P1-009** | Video frames are dropped, not queued, when the link is slow | Unit | - |          4 | Depends on B-1; uses a fake `MessageChannel`. (1) with `pendingBytes` above 1,500,000 a non-keyframe is dropped and one keyframe is requested; (2) later non-keyframes are dropped; (3) a keyframe is sent and ends dropping; (4) frames from a replaced encoder are never sent (`Pipeline.swift:144-166`). |
| **P1-010** | Display setup and teardown never overlap | Integration | - |          4 | Depends on B-1. "Two virtual displays with the same serial can't exist at once" (`HostController.swift:51`). (1) `hello` followed at once by a close leaves no pipeline; (2) two `screenChanged` in quick succession end at the last size; (3) a new client arriving during setup stops the old pipeline before its own starts; (4) failed display creation sets "Couldn't create the virtual display" and cancels the client. |

**Total P1:** ~77 tests

---

### P2 (Medium)

**Criteria:** Secondary behavior with narrower user reach and an acceptable workaround. Risk score is supporting evidence and is not a required condition.

| Test IDs   | Requirement   | Test Level | Risk Link | Test Count | Notes   |
| ---------- | ------------- | ---------- | --------- | ---------: | ------- |
| **P2-001** | A version mismatch has a defined outcome | Integration | R-004 |          2 | Mechanism: the receiver of `hello` ignores `protocolVersion`. Boundary: the connection boundary of the receiving side. Level: Integration. (1) `hello` with a `protocolVersion` other than 1: expected outcome UNKNOWN until C-4 is answered; today it is accepted unchecked; (2) an unknown message code on a live connection is ignored and the next message is delivered. Consequence: dropped connection. Workaround: update both apps (acceptable). |
| **P2-002** | The team ID is the same in all three places | Integration | R-006 |          1 | Mechanism: three hand-kept copies. Boundary: source file to `project.yml`. Level: Integration. Scenario: the prefix of `Trust.accessGroup` equals `DEVELOPMENT_TEAM`, and its suffix equals each target's `keychain-access-groups` entry. Consequence: every connection refused (fails closed). Workaround: correct the value and rebuild (acceptable). |
| **P2-003** | Every connection, listener and timer in `Host/` and `Phone/` uses the main queue | Integration | R-007 |          1 | Mechanism: a callback delivered on another queue reaches `MainActor.assumeIsolated`. Boundary: the callback queue. Level: Integration. Scenario: a source scan fails on any `queue:` argument other than `.main`; allow-list `USBTunnel`'s local relay (`Host/USBMux.swift:272`), whose callbacks do not call `assumeIsolated`. Consequence: crash. Workaround: restart (acceptable). |
| **P2-004** | A session survives the phone app leaving the screen | E2E | R-008 |          2 | Mechanism: one of three parts removed. Boundary: real iPhone in the background. Level: E2E. (1) with a live session, put the phone app in the background, return, and the stream continues; duration UNKNOWN (C-6); (2) scan: `UIBackgroundModes` contains `audio`, `Phone/BackgroundAudio.swift` exists, `Phone/PhoneApp.swift` calls its start and stop. Consequence: session drops. Workaround: keep the app on screen (acceptable). |
| **P2-005** | The delay from Mac to phone is measured | E2E | R-009 |          2 | Mechanism: no measurement exists. Boundary: real Mac and iPhone. Level: E2E. Procedure: choose "Mirror of Main Display", show a running millisecond clock on the Mac, photograph both screens in one picture, subtract the two readings; repeat 10 times. (1) over USB; (2) over Wi-Fi. Record the host stats line (fps sent, Mbps, dropped) for the same minute. Pass threshold: UNKNOWN (C-1). Consequence: unstated in the sources, recorded as a clarification. Workaround: use USB, which the app describes as lower latency. |
| **P2-006** | Input messages carrying non-finite numbers do not crash the Mac app | Unit | R-010 |          4 | Mechanism: unchecked float converted to an integer. Boundary: none. Level: Unit. Decode (1) `scroll` with NaN, (2) `scroll` with infinity, (3) `relativePointer` with NaN, (4) `scroll` with 1e30. Expected handling (reject or clamp) is a decision; none may stop the program. Scenario 4 crash behaviour is not verified. Consequence: Mac app crash. Workaround: reopen the app (acceptable). |
| **P2-007** | A stopped capture is reported | Integration | R-012 |          2 | Mechanism: `onStop` unassigned. Boundary: ScreenCaptureKit's stop event. Level: Integration. (1) when capture stops with an error the status line no longer reads "Streaming" (depends on B-1 and the fix); (2) device: turn off Screen Recording during a stream and observe the status line. Consequence: frozen picture. Workaround: disconnect and reconnect (acceptable). |
| **P2-008** | Keyboard layout and key codes are correct | Unit | - |          4 | Existing: `testKeyCodesMatchCarbon`, `testEveryRowFillsTheWidth`, `testCharactersUseUSKeys`, `testInputMessagesRoundTrip`. No additions planned. |
| **P2-009** | Messages to the USB service use its packet format | Unit | - |          3 | Depends on B-1. (1) `USBMux.send` writes a 16-byte little-endian header of length, 1, 8, tag; (2) `receive` rejects a length below 16 or at least 1 << 20; (3) the Connect request carries the port in network byte order. |
| **P2-010** | `VideoSink` places the picture and handles a bad format | Unit | - |          3 | (1) `videoRect` centres the picture and covers `bounds`; (2) a zero video size returns `bounds`; (3) `setFormat` with invalid parameter sets asks for a keyframe. `VideoSink.swift` has 0% line coverage today. |

**Total P2:** ~24 tests

---

### P3 (Low)

**Criteria:** Rare, cosmetic, or experimental behavior with minimal impact and an easy workaround. Risk score is supporting evidence and is not a required condition.

| Test IDs   | Requirement   | Test Level | Risk Link | Test Count | Notes   |
| ---------- | ------------- | ---------- | --------- | ---------: | ------- |
| **P3-001** | Bonjour service names match in `Wire.swift` and `project.yml` | Integration | R-005 |          1 | Mechanism: two hand-kept copies. Boundary: source file to `project.yml`. Level: Integration. Scenario: `Wire.serviceType` and `Wire.phoneServiceType` both appear under `NSBonjourServices` for SidecarHost and SidecarPhone, and `Wire.serviceType` for SidecarViewer. Consequence: discovery finds nothing. Workaround: type the Mac's address in the phone app (easy). |
| **P3-002** | The phone app opens to the Mac list in the simulator | Component | - |          1 | Launch SidecarPhone in an iPhone simulator and capture one screenshot showing "Sidecar Mini" and the Mac list. No UI test target exists; run by hand. |

**Total P3:** ~2 tests

---

## Execution Strategy

**Philosophy:** Run everything on every push or pull request unless it needs a real device. The template's Playwright and k6 tiers do not apply: this project has no web page and no server, and its tests are XCTest run by `swift test`.

**Organized by TOOL TYPE:**

### Every PR: XCTest via `swift test` (under 1 minute expected)

**All functional tests** (from any priority level):

- All Unit and Integration rows, run with `swift test --package-path SidecarKit`
- The three compile checks from `AGENTS.md`, so the apps still build
- This project commits to `main` directly, so the same run must also start on every push (B-2)
- Total: every row except P1-002, P2-004, P2-005, P3-002, and the scenarios marked device or local-only

**Why run in PRs:** The 157 tests take about 0.4 s (9 tests and 0.02 s when this plan was written); no extra infrastructure is needed

### Nightly: none

No load, stress or endurance test applies to one Mac streaming to one phone.

### Weekly: replaced by "each release and each macOS or iOS update"

**Device tests** (from any priority level):

- Device checklist P1-002 (15 scenarios) and P2-004
- Delay measurement P2-005
- P0-001 scenario 3 (create and remove a real virtual display) and P1-003 scenario 3

**Why defer:** They need the real Mac, the real iPhone and granted permissions

**Manual tests** (excluded from automation):

- P3-002: launch the phone app in a simulator and take one screenshot

---

## QA Effort Estimate

**QA test development effort only** (excludes the code moves in B-1 and the fixes for R-011 and R-012):

| Priority  | Count | Effort Range       | Notes                                             |
| --------- | ----- | ------------------ | ------------------------------------------------- |
| P0        | ~6  | ~3-6 hours     | 2 tests exist; the rest need no code move |
| P1        | ~77  | ~25-45 hours     | Includes the fake connection, loopback tests and writing up the device checklist |
| P2        | ~24  | ~8-16 hours      | 4 tests exist; includes two manual measurements |
| P3        | ~2  | ~1-3 hours      | One consistency test, one manual launch |
| **Total** | ~109  | **~37-70 hours (~1-2 weeks)** | **One developer, full-time** |

**Assumptions:**

- Includes test design, implementation, debugging, CI integration
- Excludes ongoing maintenance (~10% effort)
- Assumes B-1 is done before the rows that depend on it
- These ranges are judgement, not measurement; no earlier estimate from this project exists to compare with

**Dependencies from other teams:**

- See "Dependencies & Test Blockers" section

---

## Implementation Planning Handoff (Optional)

**Use this to inform implementation planning; if no dedicated QA, assign to Dev owners.**

| Work Item   | Owner        | Target Milestone (Optional) | Dependencies/Notes |
| ----------- | ------------ | --------------------------- | ------------------ |
| Add the push workflow (B-2) | Dev | Before the next release after 0.1.0 | Unblocks P1-004 |
| Write the tests that need no code move: P0-001 (1-2), P0-002 (3), P1-005, P1-006, P1-007, P2-002, P2-003, P2-006, P2-010, P3-001 | Dev | Before the next release after 0.1.0 | Can start now |
| Move device-free logic into `SidecarKit` (B-1) | Dev | Before the next release after 0.1.0 | Run `xcodegen generate` and the compile checks after each move |
| Write the tests that follow B-1: P1-001, P1-003, P1-008, P1-009, P1-010, P2-007, P2-009 | Dev | Before the next release after 0.1.0 | After B-1 |
| Run the device checklist and the delay measurement | Project owner | Each release | Needs both devices |

---

## Tooling & Access

| Tool or Service   | Purpose   | Access Required | Status            |
| ----------------- | --------- | --------------- | ----------------- |
| Xcode 27.2, Swift 6.4.2, xcodegen | Build and run tests | Installed on the developer's Mac | Ready |
| `xcode-27` GitHub runner | Push check | A GitHub-hosted Mac; also named by the two Claude workflows | Ready: the first `tests.yml` run (47291081345, 2026-12-04) passed on it in 2 min 58 s |
| Real Mac and iPhone (a folding iPhone for scenarios 5 and 6) | Device checklist | Owner's devices on one Apple Account with iCloud Keychain on | Pending confirmation (C-3) |
| Screen Recording and Accessibility permission | Display, capture and input scenarios | Granted in System Settings on the test Mac | Pending per Mac |

**Access requests needed (if any):**

- [ ] None beyond the permissions above

---

## Interworking & Regression

**Services and components impacted by this feature:**

| Service/Component | Impact              | Regression Scope                | Validation Steps              |
| ----------------- | ------------------- | ------------------------------- | ----------------------------- |
| **`SidecarKit`** | Receives logic moved by B-1 | All existing and new XCTest tests | `swift test --package-path SidecarKit` |
| **Mac app (`Host/`)** | Loses the moved logic; gains the R-011 and R-012 fixes | Compile check; device checklist | `xcodebuild ... -scheme SidecarHost ... build`, then P1-002 |
| **iPhone app (`Phone/`)** | Loses the moved logic | Compile check; device checklist | `xcodebuild ... -scheme SidecarPhone ... build`, then P1-002 |
| **Viewer (`Viewer/`)** | Shares `ClientSession` with the phone | Compile check; connect to the Mac app on one machine | `--args -connect 127.0.0.1` reaches a moving picture |
| **Message format** | Any change must add a code, never renumber | P1-005 fixed-byte tests | `swift test` |

**Regression test strategy:**

- Before each release: the full `swift test` run, the three compile checks, and the device checklist.
- No other team is involved.

---

## Appendix A: Code Examples & Tagging

**Selecting tests by priority.** XCTest has no tags. Name each test class with its priority first, then filter by name:

```swift
import CoreGraphics
import ObjectiveC
import XCTest

/// P0-001 (R-001): the private classes Host/CGVirtualDisplay.h declares exist on this macOS.
final class P0PrivateDisplayAPITests: XCTestCase {
    func testPrivateDisplayClassesExist() {
        for name in ["CGVirtualDisplay", "CGVirtualDisplayDescriptor",
                     "CGVirtualDisplayMode", "CGVirtualDisplaySettings"] {
            XCTAssertNotNil(NSClassFromString(name), "\(name) is missing on this macOS")
        }
    }

    func testVirtualDisplaySelectorsRespond() throws {
        let display: AnyClass = try XCTUnwrap(NSClassFromString("CGVirtualDisplay"))
        for selector in ["initWithDescriptor:", "applySettings:", "displayID"] {
            XCTAssertTrue(class_respondsToSelector(display, NSSelectorFromString(selector)),
                          "CGVirtualDisplay no longer responds to \(selector)")
        }
    }
}
```

Both tests passed on 2026-12-04 (macOS 27.3) in a scratch copy of `SidecarKit` outside the repository. A separate scratch program found all four classes and all 17 declared selectors. Neither is in the repository.

```swift
import XCTest
@testable import SidecarKit

/// P1-005: fixed bytes, so renumbering a message code fails a test.
final class P1WireGoldenBytesTests: XCTestCase {
    func testKeyframeRequestBytes() {
        // length 1 (type byte only), then code 7
        XCTAssertEqual(Message.keyframeRequest.framed(), Data([0, 0, 0, 1, 7]))
    }

    func testPointerBytes() {
        let message = Message.pointer(PointerEvent(phase: .down, button: .left, x: 0.5, y: 0.25))
        // length 11, code 5, phase 1, button 0, 0.5 and 0.25 as big-endian floats
        XCTAssertEqual(message.framed(),
                       Data([0, 0, 0, 11, 5, 1, 0, 0x3F, 0, 0, 0, 0x3E, 0x80, 0, 0]))
    }
}
```

The expected bytes follow `Wire.swift:190` and `Wire.swift:246-253`. Both tests passed on 2026-12-04 in the same scratch copy. They are not in the repository.

**Run specific priorities:**

```bash
# Run only P0 tests
swift test --package-path SidecarKit --filter P0

# Run P0 + P1 tests
swift test --package-path SidecarKit --filter "P0|P1"

# Run everything (default for a push or pull request)
swift test --package-path SidecarKit
```

The existing tests keep their current class names; renaming them is optional.

---

## Appendix B: Knowledge Base References

- **Risk Governance**: `risk-governance.md` - Risk scoring methodology
- **Test Priorities Matrix**: `test-priorities-matrix.md` - P0-P3 criteria (not loaded in system-level mode; the four criteria above come from the workflow step)
- **Test Levels Framework**: `test-levels-framework.md` - E2E vs API vs Unit selection
- **Test Quality**: `test-quality.md` - Definition of Done (no hard waits, ≤1000 lines, <1.5 min)
- **NFR Criteria**: `nfr-criteria.md` - NFR planning categories
- **ADR Quality Readiness Checklist**: `adr-quality-readiness-checklist.md` - testability review

---

**Generated by:** BMad TEA Agent
**Workflow:** `bmad-tea-test-design`
**Version:** 4.0 (BMad v6)
