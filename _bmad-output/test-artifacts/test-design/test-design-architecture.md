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

# Test Design for Architecture: Sidecar Mini (whole system)

**Purpose:** Architectural concerns, testability gaps, and NFR requirements for review by Architecture/Dev teams. Serves as a contract between QA and Engineering on what must be addressed before test development begins.

**Date:** 2026-12-04
**Author:** TEA Master Test Architect
**Status:** Architecture Review Pending
**Project:** Sidecar-Mini
**PRD Reference:** None exists. Approved substitute (project owner, 2026-12-04): the source code and `AGENTS.md`.
**ADR Reference:** None exists. Design decisions below are read from the code.

**Status update 2026-12-04 (after this plan was written):** The risk tables below describe the code at commit `3259841`. Since then:

- R-010, R-011 and R-012 are fixed (commit `f9859a8`).
- B-1 is done for nine pieces of logic, now in `SidecarKit` with tests: display sizing, frame dropping, click and pointer maths, display snapping, USB packet format, the session yes/no rules, trackpad acceleration, the fold-angle rule and modifier keys. The order of display setup and teardown (P1-010) was left in `Host/HostController.swift` because testing it needs stand-ins for the display and the pipeline; it stays uncovered.
- R-004: the Mac now refuses a phone whose `protocolVersion` differs, names the device to update, and sends the phone a `refused` message (code 10) so the phone shows the reason too. C-4 is answered: refuse with a clear message.
- C-1 and C-2 are answered (see "Clarifications needed").
- Verified: `swift test` passes 157 of 157 and all three compile checks succeed. Not verified: none of these changes has run on a real Mac and iPhone, so the device checklist (P1-002), P1-003 and P2-007 are still owed. B-2 is done: `.github/workflows/tests.yml` runs the tests and the three compile checks on every push to `main` and every pull request.

---

## Executive Summary

**Scope:** The whole product as built at commit `3259841`: the Mac menu-bar app (`Host/`), the iPhone app (`Phone/`), the Mac test viewer (`Viewer/`) and the shared package (`SidecarKit/`).

**Business Context** (no PRD; from `AGENTS.md`):

- **Revenue/Impact:** UNKNOWN. No source states one.
- **Problem:** "Turns an iPhone into an extra Mac display over USB or encrypted Wi-Fi."
- **GA Launch:** UNKNOWN. Version is 0.1.0 (`project.yml:12`).

**Architecture** (read from the code):

- **Key Decision 1:** Trust comes from one 256-bit key per Mac, shared through iCloud Keychain; every connection is TLS 1.2 with a pre-shared key (`Pairing.swift:101-115`).
- **Key Decision 2:** The extra display is created with private macOS classes (`Host/CGVirtualDisplay.h`), captured with ScreenCaptureKit and sent as H.264 tuned for low delay (`Host/H264Encoder.swift:9`).
- **Key Decision 3:** One client at a time; USB is preferred over Wi-Fi (`Host/HostController.swift:10`).

**Expected Scale:** One Mac streaming to one phone. No other scale applies.

**Risk Summary:**

- **Total risks**: 13
- **High-priority (≥6)**: 4 risks requiring immediate mitigation
- **Test effort**: ~109 tests, 9 of which exist (~1-2 weeks for one developer)

---

## Quick Guide

### 🚨 BLOCKERS - Team Must Decide (Can't Proceed Without)

**Pre-Implementation Critical Path** - These MUST be completed before QA can write integration tests:

1. **B-1: Make app logic reachable by tests (R-002)** - Move logic that needs no screen or device out of `Host/` and `Phone/` into `SidecarKit`, where `swift test` already runs. The alternative is adding test targets to `project.yml`. Recommendation: move it; no Xcode project is then needed to run the tests (recommended owner: Project owner)
2. **B-2: Run the tests automatically on every push (R-013)** - Add a workflow with a `push` trigger that runs `swift test --package-path SidecarKit` and the three compile checks from `AGENTS.md` (recommended owner: Project owner)
3. **B-3: Answer the open questions C-1, C-2 and C-4** - Acceptable delay, supported macOS versions, and behaviour on a version mismatch. See "Clarifications needed" below (recommended owner: Project owner)

**What we need from team:** Complete these 3 items pre-implementation or test development is blocked for 8 of the 24 coverage rows.

---

### ⚠️ HIGH PRIORITY - Team Should Validate (We Provide Recommendation, You Approve)

1. **R-001: Private display API** - Add the presence check (P0-001) and run it after every macOS update; approve the list of macOS versions it must pass on (implementation phase)
2. **R-003: Device-only features** - Adopt the written device checklist (P1-002) as the release check (implementation phase)
3. **R-011: Session ended by an unproven connection** - Replace the active client only after the new connection has completed its handshake; confirm the behaviour first with P1-003 (implementation phase)
4. **R-012: Silent capture stop** - Assign `ScreenCapture.onStop` and end the session with a visible reason (implementation phase)

**What we need from team:** Review recommendations and approve (or suggest changes).

---

### 📋 INFO ONLY - Solutions Provided (Review, No Decisions Needed)

1. **Test strategy**: Unit and Integration tests in `SidecarKit` for everything that needs no device; a manual device checklist for the rest (the device features cannot be simulated)
2. **Tooling**: XCTest through `swift test`, already in use; no new tool
3. **Tiered CI/CD**: every push: `swift test` plus three compile checks; per release and after each OS update: device checklist and delay measurement
4. **Coverage**: ~109 test scenarios prioritized P0-P3 with risk-based classification
5. **Quality gates**: defined in the QA document
6. **Requirements already satisfied in the design (FYI)**: only key holders connect (tested today); unknown message codes are ignored (tested today); display sides are capped at 3840 pixels and frame rate at 30-120 (untested, P1-001)

**What we need from team:** Just review and acknowledge (we already have the solution).

---

## For Architects and Devs - Open Topics 👷

### Risk Assessment

**Total risks identified**: 13 (4 high-priority score ≥6, 6 medium, 3 low)

Scoring scale used. Probability: 1 = needs an unusual event, 2 = plausible in normal development or use, 3 = the condition holds today. Impact: 1 = cosmetic, 2 = a feature breaks or the app stops and a restart or reconnect recovers it, 3 = the product cannot be used with no workaround, or a security control fails.

#### High-Priority Risks (Score ≥6) - IMMEDIATE ATTENTION

| Risk ID    | Category  | Description   | Probability | Impact | Score       | Mitigation            | Owner   | Timeline |
| ---------- | --------- | ------------- | ----------- | ------ | ----------- | --------------------- | ------- | -------- |
| **R-001** | **TECH** | "Private API: may change between macOS releases" (`Host/CGVirtualDisplay.h:3`); selectors were "confirmed present at runtime ... on macOS 27.2" only (`Host/CGVirtualDisplay.h:2`), while the minimum is macOS 14 (`AGENTS.md`). If a class or selector is missing, `VirtualDisplay.init?` returns nil, the Mac shows "Couldn't create the virtual display" (`Host/HostController.swift:325`) and nothing streams. | 2 | 3 | **6** | Add an automated check that the four private classes and every declared selector exist; run it on every push and after each macOS update. Decide which macOS versions must work (C-2). | Project owner | Before the next release after 0.1.0 |
| **R-002** | **TECH** | "The Xcode project has no test target" (`AGENTS.md`). Decision logic that lives in `Host/` and `Phone/` (display sizing, frame dropping, session replacement, pointer acceleration, display snapping, hinge angle, modifier keys) cannot be run by any test, so a wrong result reaches the device unnoticed. | 3 | 2 | **6** | Move logic that needs no screen or device into `SidecarKit`, where `swift test` already runs (see blocker B-1). | Project owner | Before the next release after 0.1.0 |
| **R-003** | **TECH** | "Screen capture, the virtual display, USB, input and the hinge layout (iPhone Duo) need the real Mac and phone" (`AGENTS.md`). No written procedure exists for checking them, so a regression in a core feature is found only by chance during use. | 2 | 3 | **6** | Write the device checklist in the QA document (P1-002) and run it before each release and after each macOS or iOS update. | Project owner | Before the next release after 0.1.0 |
| **R-013** | **OPS** | The two workflows in `.github/workflows/` start on comments, reviews and pull requests; neither has a `push` trigger and neither contains a step that runs `swift test` (it appears only inside the reviewer prompt). The three most recent commits were made directly on `main` (`git log`, 2026-12-04). A commit that breaks a test is not reported by anything. | 3 | 2 | **6** | Add a workflow with a `push` trigger that runs `swift test --package-path SidecarKit` and the three compile checks (see blocker B-2). | Project owner | Before the next release after 0.1.0 |

#### Medium-Priority Risks (Score 3-5)

| Risk ID | Category | Description   | Probability | Impact | Score   | Mitigation   | Owner   |
| ------- | -------- | ------------- | ----------- | ------ | ------- | ------------ | ------- |
| R-004 | TECH | "`protocolVersion` is sent but never checked, so a mismatched Mac and phone just drop the connection" (`AGENTS.md`). The user gets a dropped connection with no explanation when only one of the two apps was updated. | 2 | 2 | 4 | Decide the intended behaviour (C-4), then check `protocolVersion` when `hello` arrives and show a clear message. | Project owner |
| R-006 | SEC | "`Pairing.swift` hard-codes team ID `W778837A9L` in the Keychain group. Keep it equal to `DEVELOPMENT_TEAM` and `keychain-access-groups` in `project.yml`, or every connection is refused" (`AGENTS.md`). Nothing checks that the three copies match. | 1 | 3 | 3 | Add one test that compares `Trust.accessGroup` with `project.yml`. | Project owner |
| R-007 | TECH | "Callbacks use `MainActor.assumeIsolated`, which crashes on any other queue" (`AGENTS.md`). The rule to pass `.main` is enforced by nothing, so a new connection, listener or timer on another queue crashes the app the first time its callback runs. | 2 | 2 | 4 | Add a source scan that fails when a `queue:` argument in `Host/` or `Phone/` is not `.main`, with a named allow-list. | Project owner |
| R-009 | PERF | `captureTime` is "only meaningful when compared with other host timestamps" (`SidecarKit/Sources/SidecarKit/Wire.swift:143`) and `ClientSession` never reads it. The delay between the Mac drawing a picture and the phone showing it is unmeasured, and no target is stated anywhere, so a slowdown has no number to be judged against. | 2 | 2 | 4 | State a target (C-1). Measure with the procedure in P2-005 over USB and over Wi-Fi. | Project owner |
| R-011 | SEC | "One client at a time; a new one replaces the old" (`Host/HostController.swift:225`): `client?.cancel()` on the next line runs when a connection arrives, before that connection has proved it holds the key. `PhoneModel.begin` does the same with `session?.stop()` (`Phone/PhoneApp.swift:187`). Any device on the same network can end a live session by opening a connection. Found by reading the code; not confirmed by running it. | 2 | 2 | 4 | Replace the active client only after the new connection reports ready (handshake complete). Confirm the behaviour first with P1-003. | Project owner |
| R-012 | TECH | `ScreenCapture.onStop` is declared (`Host/ScreenCapture.swift:12`) and never assigned: a search of `Host/`, `Phone/`, `Viewer/` and `SidecarKit/Sources` finds only its declaration and its call. When capture stops with an error, nothing changes the status line, so the picture freezes while the menu still reads "Streaming" (inferred from the code; not observed). | 2 | 2 | 4 | Assign `onStop` in `Pipeline` and end or restart the session; show the reason in the status line. | Project owner |

#### Low-Priority Risks (Score 1-2)

| Risk ID | Category | Description   | Probability | Impact | Score   | Action   |
| ------- | -------- | ------------- | ----------- | ------ | ------- | -------- |
| R-005 | TECH | "Bonjour service names are in `Wire.swift` and under `NSBonjourServices` in `project.yml`. Change both, or discovery finds nothing" (`AGENTS.md`). Nothing checks that the two copies match. | 1 | 2 | 2 | Document |
| R-008 | OPS | "The phone stays connected in the background only with all three ... Remove none of them" (`AGENTS.md`): `UIBackgroundModes: [audio]`, `Phone/BackgroundAudio.swift`, and its start/stop calls. Nothing checks that all three are present; removing one drops the session when the phone app leaves the screen. | 1 | 2 | 2 | Document |
| R-010 | TECH | `Message.decode` accepts any 32-bit float (`Wire.swift:228`, `Wire.swift:240`) and `InputInjector` converts it with `Int32(event.dy.rounded())` (`Host/InputInjector.swift:53`, also lines 97-98). Swift stops the program when that value is not a number or is infinite: a 3-line program run on 2026-12-04 exited with "Float value cannot be converted to Int32 because it is either infinite or NaN". A faulty trusted client can therefore crash the Mac app. | 1 | 2 | 2 | Document |

#### Risk Category Legend

- **TECH**: Technical/Architecture (flaws, integration, scalability)
- **SEC**: Security (access controls, auth, data exposure)
- **PERF**: Performance (SLA violations, degradation, resource limits)
- **DATA**: Data Integrity (loss, corruption, inconsistency)
- **BUS**: Business Impact (UX harm, logic errors, revenue)
- **OPS**: Operations (deployment, config, monitoring)

---

### NFR Testability Requirements

**Purpose:** Capture what architecture must provide so NFR validation can be automated later. This is planning guidance, not final evidence assessment.

| NFR Category    | Threshold / Requirement                           | Current Design Support      | Gap / Decision Needed          | Planned Evidence                        |
| --------------- | ------------------------------------------------- | --------------------------- | ------------------------------ | --------------------------------------- |
| Security        | Only a device holding the Mac's 256-bit key connects; TLS 1.2 only, suite `TLS_ECDHE_PSK_WITH_CHACHA20_POLY1305_SHA256` (`Pairing.swift:109-113`); the phone's USB listener accepts loopback only (`PhoneApp.swift:124`) | Supported and tested for the key check; partial for session replacement | R-011: an unproven connection ends the live session. R-006: team ID in three places | XCTest results for P0-002, P1-003, P2-002 |
| Performance     | Delay target UNKNOWN. Design values, not requirements: 30-120 fps, 20 or 30 Mbit/s, frames dropped above 1,500,000 unsent bytes | Partial: the Mac logs fps sent, Mbit/s and dropped frames every 5 s (`HostController.swift:384`); nothing measures delay | R-009: needs C-1 | Measurement sheet from P2-005; saved host stats lines |
| Reliability     | Thresholds UNKNOWN. Design values: connection timeout 5 s, keepalive idle 5 s (`FramedConnection.swift:30-31`); USB retry every 1.5 s, 5 s after a tunnel failure, 30 s after a refused key | Partial: reconnect and background survival are coded; none is tested | R-012: capture stop unhandled. R-008, C-6 | Device checklist results (P1-002, P2-004); XCTest results for P1-006, P1-007 |
| Maintainability | No stated target. Measured today: `SidecarKit` line coverage 51.65% (408 of 790 lines); app targets have no tests | Partial | R-002, R-013 | `swift test --enable-code-coverage` report; result of the push check |

Scalability and compliance: not in scope. The design serves one client at a time, stores no user data except the key in iCloud Keychain, and no source states a compliance requirement.

**Unknown thresholds:** acceptable delay (C-1); supported macOS versions (C-2); background survival time (C-6); any availability or coverage target.

**Assessment boundary:** Final PASS/CONCERNS/FAIL status belongs in `nfr-assess` after implementation evidence exists.

---

### Testability Concerns and Architectural Gaps

**🚨 ACTIONABLE CONCERNS - Architecture Team Must Address.**

#### 1. Blockers to Fast Feedback (WHAT WE NEED FROM ARCHITECTURE)

| Concern            | Impact              | What Architecture Must Provide         | Owner  | Timeline    |
| ------------------ | ------------------- | -------------------------------------- | ------ | ----------- |
| **No test target for `Host/`, `Phone/`, `Viewer/`** | 3,269 of 4,323 source lines (tests excluded) sit where no test can load them | B-1: move device-free logic into `SidecarKit` | Project owner | Before the next release after 0.1.0 |
| **`HostController` builds its own parts and asks for permissions in `init`** (`HostController.swift:62-101`) | It cannot be created in a test without opening port 52020, reading the Keychain and showing permission prompts | A separate type for the session rules (who replaces whom, setup order) that takes a `MessageChannel` and a display factory | Project owner | Before the next release after 0.1.0 |
| **Tests are not run on a push** | A broken test is not reported | B-2 | Project owner | Before the next release after 0.1.0 |

#### 2. Architectural Improvements Needed (WHAT SHOULD BE CHANGED)

1. **Pass the clock in**
   - **Current problem**: `PointerTracker.swift:22`, `InputInjector.swift:148`, `ClientSession.swift:130` and `KeyboardView.swift:45` read the current time themselves, so timing rules cannot be tested without real waiting.
   - **Required change**: take the time as a parameter.
   - **Impact if not fixed**: P1-001 scenarios 9-12 and 21-23 and P1-007 scenario 5 need sleeps and become slow and unreliable.
   - **Owner**: Project owner
   - **Timeline**: with B-1
2. **Separate deciding an input event from posting it**
   - **Current problem**: `InputInjector` computes the event and posts it to macOS in one step.
   - **Required change**: a function that returns the event description, and a thin step that posts it.
   - **Impact if not fixed**: a test would move the real cursor and need the Accessibility permission.
   - **Owner**: Project owner
   - **Timeline**: with B-1
3. **Report capture stop and client-side video counts**
   - **Current problem**: `onStop` is unassigned (R-012); the phone side logs no frame counts.
   - **Required change**: surface the stop reason in `status`; log frames received on the client.
   - **Impact if not fixed**: a frozen picture cannot be told apart from an idle screen.
   - **Owner**: Project owner
   - **Timeline**: Before the next release after 0.1.0

---

### Testability Assessment Summary

**📊 CURRENT STATE - FYI.**

#### What Works Well

- ✅ `MessageChannel` is a protocol, so a fake connection can drive `Pipeline` and the session rules once they are reachable
- ✅ `Trust.serverParameters` and `Trust.clientParameters` take keys directly, so real TLS handshakes are tested with no Keychain (`PairingTLSTests`)
- ✅ Existing tests use system-chosen ports and fresh random keys; all 9 pass in 0.02 s (run 2026-12-04)
- ✅ `Wire.swift` has 98.65% line coverage and `Keyboard.swift` 97.78%
- ✅ The Viewer stands in for the phone on one Mac (`--args -connect <address>`)
- ✅ The Mac logs a stats line every 5 s and states are plain values that tests can compare

#### Accepted Trade-offs (No Action Required)

For version 0.1.0, the following trade-offs are acceptable:

- **Device features stay manual** - screen capture, the virtual display, USB, input and the hinge layout cannot run on a hosted build machine; the checklist in P1-002 covers them
- **Keychain storage is not unit tested** - `Trust.allHostKeys`, `save` and `reset` need the signed app's access group; expected not to run under `swift test` (not tried). The device checklist exercises them
- **Fixed ports 52020/52021 and display serial 1** - tests that start the real apps cannot run side by side; such tests stay local and serial

This is technical debt that should be revisited when C-5 (distribution) is answered.

---

### Risk Mitigation Plans (High-Priority Risks ≥6)

**Purpose**: Detailed mitigation strategies for all 4 high-priority risks (score ≥6). These risks MUST be addressed before the next release after 0.1.0.

#### R-001: Private display API may be missing (Score: 6) - HIGH

**Mitigation Strategy:**

1. Answer C-2: list the macOS versions that must work.
2. Add the presence check for the four classes and 17 selectors (P0-001 scenarios 1-2).
3. Run the check on every push and by hand after each macOS update.
4. Keep the header rule from `AGENTS.md`: declare only selectors confirmed at runtime.

**Owner:** Project owner
**Timeline:** Before the next release after 0.1.0; repeat after every macOS update
**Status:** Planned
**Verification:** The check fails when a selector name is misspelled on purpose, and passes on each listed macOS version. Observed 2026-12-04 on macOS 27.3 with a scratch program: 4 of 4 classes present, 0 of 17 selectors missing.

---

#### R-002: App logic cannot be tested (Score: 6) - HIGH

**Mitigation Strategy:**

1. Approve B-1.
2. Move one piece at a time, starting with `pixelSize`, `frameRate` and the frame-drop rule.
3. After each move run `xcodegen generate`, the three compile checks, and `swift test`.
4. Run the device checklist once all moves are done.

**Owner:** Project owner
**Timeline:** Before the next release after 0.1.0
**Status:** Planned
**Verification:** P1-001, P1-008, P1-009 and P1-010 exist and pass under `swift test`.

---

#### R-003: Device features have no written check (Score: 6) - HIGH

**Mitigation Strategy:**

1. Adopt the 15-scenario checklist in the QA document (P1-002).
2. Record pass or fail per scenario, with the macOS and iOS versions, each time it is run.
3. Answer C-3, C-7 and C-8 from the first run.

**Owner:** Project owner
**Timeline:** Before the next release after 0.1.0; repeat after every macOS or iOS update
**Status:** Planned
**Verification:** A dated result sheet exists under `_bmad-output/test-artifacts/` for the release.

---

#### R-013: Tests are not run on a push (Score: 6) - HIGH

**Mitigation Strategy:**

1. Approve B-2.
2. Add the workflow on the `xcode-27` runner the existing workflows use.
3. Push a deliberately failing test on a throwaway branch and confirm the check fails (P1-004).

**Owner:** Project owner
**Timeline:** Before the next release after 0.1.0
**Status:** Planned
**Verification:** P1-004 observed once; the check is green on `main`.

---

### Assumptions and Dependencies

#### Assumptions

1. With no PRD or ADR, behaviour as coded is taken as intended unless a clarification says otherwise.
2. The app is used by its owner on their own devices (C-5 open).
3. The `xcode-27` runner can run `swift test`; the workflows list the command but no run was inspected.
4. R-011 and C-8 come from reading the code and were not confirmed by running the apps.

#### Dependencies

1. A real Mac and iPhone, including a folding iPhone for the hinge layout - required for P1-002
2. Screen Recording and Accessibility permission on the test Mac - required for P0-001 scenario 3 and P1-002
3. Answers to C-1, C-2, C-4 - required before P2-005, P0-001 and P2-001 can pass or fail

#### Clarifications needed

| ID | Question | Why it matters | Affects |
| --- | --- | --- | --- |
| C-1 | How much delay between the Mac and the phone is acceptable, over USB and over Wi-Fi? **Answered 2026-12-04 by the project owner:** as low as achievable on both; no fixed limit. P2-005 therefore records a baseline and has no pass threshold. | Without a number, P2-005 can measure delay but cannot pass or fail. | R-009 |
| C-2 | Which macOS versions must work? The minimum declared is macOS 14; the private classes were confirmed on macOS 27.2 (header) and 27.3 (this run) only. **Answered 2026-12-04 by the project owner:** only macOS 27.3 can be tested (the owner has one Mac). P0-001 must pass there; every other version is unverified. | Sets where P0-001 must run. | R-001 |
| C-3 | Which iPhones must work: only the folding iPhone Duo, or others too? **Answered 2026-12-04 by the project owner:** the iPhone Duo. | The hinge layout needs iOS 27.1 or later on a folding phone (`Phone/HingeMonitor.swift:32`). | R-003 |
| C-4 | When the Mac app and the phone app are different versions, should the connection be refused with a clear message, or attempted? **Answered 2026-12-04 by the project owner:** refuse with a clear message on the Mac. | Defines the expected result of P2-001. | R-004 |
| C-5 | Is the app only for your own devices, or will other people install it? **Answered 2026-12-04 by the project owner:** not known. Planned as the owner's own devices until that changes. | `ENABLE_HARDENED_RUNTIME: NO` (`project.yml:44`) and the private API limit how it can be distributed. | Scope |
| C-6 | How long must a session survive while the phone app is off screen? **Answered 2026-12-04 by the project owner:** for as long as the session is up; no time limit. | Sets the duration in P2-004. | R-008 |
| C-7 | If the connection ends during a drag, is the Mac left with a mouse button held? `InputInjector` has no release step on teardown; the result is UNKNOWN. **Decided 2026-12-04 by the project owner:** it must not stay held. The Mac now releases a held button when a session ends (compiled, not run on devices). | Checked by P1-002 scenario 14. | R-003 |
| C-8 | "Disconnect" in the Mac menu during a USB session: the code reconnects a closed USB channel with no delay (`Host/HostController.swift:247`, retry timer 1.5 s in `Host/USBMux.swift:138`). Is an immediate reconnect intended? Not confirmed by running. **Answered 2026-12-04 by the project owner:** no. Disconnect in the Mac menu now leaves that phone alone until it is plugged in again or someone asks to connect (compiled, not run on devices). | Decides whether P1-002 scenario 13 also covers the Mac-side button. | R-003 |

#### Risks to Plan

- **Risk**: Moving logic into `SidecarKit` changes working app code.
  - **Impact**: A move can break a device feature that no automated test covers.
  - **Contingency**: Move one piece per commit and run the device checklist at the end.
- **Risk**: The hosted runner cannot grant Screen Recording.
  - **Impact**: Display and capture tests cannot run there.
  - **Contingency**: Keep them in the local-only device checklist.

---

**End of Architecture Document.**

**Next Steps for Architecture Team:**

1. Review Quick Guide (🚨/⚠️/📋) and prioritize blockers
2. Assign owners and timelines for high-priority risks (≥6)
3. Validate assumptions and dependencies
4. Provide feedback to QA on testability gaps

**Next Steps for QA Team:**

1. Wait for pre-implementation blockers to be resolved
2. Refer to companion QA doc (test-design-qa.md) for test scenarios
3. Begin test infrastructure setup (factories, fixtures, environments)
