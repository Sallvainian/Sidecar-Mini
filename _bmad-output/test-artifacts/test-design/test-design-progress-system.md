---
runScope: 'system'
runKey: 'system'
workflowStatus: 'completed'
totalSteps: 5
stepsCompleted: ['step-01-detect-mode', 'step-02-load-context', 'step-03-risk-and-testability', 'step-04-coverage-plan', 'step-05-generate-output']
lastStep: 'step-05-generate-output'
nextStep: ''
lastSaved: '2026-12-04'
---

# Test Design Progress — system

## Step 1: Mode and prerequisites

- **Mode:** System-Level. No initiative is active (`core.active_initiative` unset), no `sprint-status.yaml` exists, and the user named no epic.
- **Run identity:** runScope `system`, runKey `system`.
- **Prerequisites:** PRD, ADR and architecture document are all absent. `_bmad-output/` held no files and the repository's only tracked markdown outside tooling is `AGENTS.md`.
- **User decision (2026-12-04):** proceed without writing planning documents first. The plan is grounded in the source code (`Host/`, `Phone/`, `Viewer/`, `SidecarKit/`), `project.yml` and `AGENTS.md`. Requirement targets the code cannot supply (for example acceptable latency) are recorded as open questions, not invented.
- **Existing checkpoint:** none at the current or legacy path. Fresh run.

## Step 2: Loaded context

- **Config:** `tea_use_playwright_utils` false, `tea_use_pactjs_utils` false, `tea_pact_mcp` mcp, `tea_browser_automation` auto, `test_stack_type` auto.
- **Detected stack:** `mobile` (a `*.xcodeproj` is present) with a native macOS app beside it. All Swift; no web front end, no server, no database. Browser exploration does not apply: there is no page to open.
- **Planning documents loaded:** none exist (see step 1).
- **Source evidence read:** `project.yml`, `AGENTS.md`, all of `SidecarKit/Sources` and `SidecarKit/Tests`, and in `Host/`: HostController, Pipeline, USBMux, InputInjector, VirtualDisplay, ScreenCapture, H264Encoder, DisplayArranger, HostApp, CGVirtualDisplay.h; in `Phone/`: PhoneApp (lines 1-366 in full, the rest by outline), StreamView, TrackpadView, HingeMonitor, PointerTracker, BackgroundAudio, InputDeck, KeyboardView (outline only); `Viewer/ViewerApp.swift`. Not read: `Host/ArrangeView.swift`, `Viewer/VideoSurface.swift`, the key table in the middle of `Keyboard.swift`.
- **Existing tests:** `cd SidecarKit && swift test` on 2026-12-04: 9 tests, 0 failures (KeyboardTests 4, PairingTLSTests 2, WireTests 3). No test target exists for Host, Phone or Viewer.
- **CI:** two GitHub workflows, both driven by Claude (comment-triggered help and pull-request review). Neither runs the tests as an unconditional pass/fail check; the review prompt lists `swift test` as a command the reviewer may run.
- **Tooling present on this Mac:** Swift 6.4.2, Xcode 27.2, xcodegen, 2 iPhone simulators.
- **Knowledge fragments loaded:** adr-quality-readiness-checklist.md, nfr-criteria.md, test-levels-framework.md, risk-governance.md, test-quality.md, playwright-cli.md (loaded because `tea_browser_automation` is auto; not applicable to a native app).
- **Requirement thresholds:** none stated anywhere. Latency, frame rate, reconnect time and supported OS/device matrix beyond the minimum versions are open questions.

## Step 3: Testability and risk

- **Risk register:** 13 risks, numbered in the order their gap statements appear in the sources (`AGENTS.md` first, then the code in the order read). High (score ≥6): R-001, R-002, R-003, R-013. Medium (3-5): R-004, R-006, R-007, R-009, R-011, R-012. Low (1-2): R-005, R-008, R-010. Full rows are in `test-design-architecture.md`.
- **Evidence gathered by running something:** a 3-line Swift program confirmed that converting a not-a-number float to `Int32` stops the program (R-010); a scratch program found all 4 private display classes and all 17 declared selectors on macOS 27.3 (R-001); `swift test --enable-code-coverage` gave 51.65% line coverage for `SidecarKit`.
- **Disproved while checking:** an empty `Data` does not give a nil base address, so an empty SPS in `VideoSink.setFormat` is not a crash; it was dropped before the register.
- **From code reading only, not run:** R-011 (a new connection ends the live session before its handshake) and C-8 (Mac-side Disconnect over USB reconnects at once).
- **NFR thresholds:** none stated in any source; recorded as UNKNOWN and as clarifications C-1, C-2, C-6.
- **Testability:** concerns and strengths are in the architecture document.

## Step 4: Coverage plan

- 24 coverage rows, 109 scenarios: P0 6, P1 77, P2 24, P3 2. 9 scenarios are existing tests. Each of the 13 risks has exactly one row.
- Execution: every push and pull request runs `swift test` and the three compile checks; device checklist and delay measurement at each release and after each macOS or iOS update. No nightly tier.
- Effort (ranges, judgement): P0 ~3-6 h, P1 ~25-45 h, P2 ~8-16 h, P3 ~1-3 h; total ~37-70 h, ~1-2 weeks for one developer.
- Gates: P0 100%, P1 ≥95%, mitigations for R-001, R-002, R-003, R-013 complete, `SidecarKit` line coverage ≥80%, NFR evidence identified; PASS/CONCERNS/FAIL left to `nfr-assess`.

## Step 5: Outputs and validation

- **Execution mode:** config `auto`; subagents are available, but both documents were written in this session because the analysis they share lives here.
- **Outputs:** `test-design-architecture.md`, `test-design-qa.md`, `Sidecar-Mini-handoff.md` in this folder.
- **Checks run on the saved files (2026-12-04):** every table row has as many cells as its header; 13 unique risk IDs R-001 to R-013; every Probability, Impact and Score cell is a bare integer and Score = Probability × Impact; the 13 Risk Link cells in the QA document match the 13 risk IDs one to one; QA and handoff scores match the architecture document; all template headings present; no code block in the architecture document; 90 acceptance statements in the handoff.
- **The three Swift examples in the QA document** were compiled and run in a scratch copy of `SidecarKit` outside the repository: 14 tests, 0 failures. Nothing was added to the repository's tests.
- **Checklist items not met, by decision or because they do not apply:**
  - PRD, ADR and architecture document do not exist (owner decision, step 1).
  - The architecture document is 348 lines against a target of about 150-200; 13 risk rows and the 8 clarifications account for the excess.
  - Playwright, k6 and browser items do not apply to a native Swift project.
  - `probability-impact.md` and `test-priorities-matrix.md` are not in the system-level fragment list; the scoring scale is defined in the architecture document and the four priority criteria come from the workflow step.
  - Exclusions and risks are not yet reviewed by the project owner.
  - No project status file exists to log this run in.
- **No browser session was opened.** No temporary file was written inside the repository.

## After the run (2026-12-04)

This file records the run as it happened and is not revised: the figures above (9 tests, 51.65% line coverage, 90 acceptance statements, the note that neither workflow runs the tests) are as of commit `3259841`. What changed afterwards is listed in the status update at the top of each of the three documents: `test-design-architecture.md`, `test-design-qa.md` and `Sidecar-Mini-handoff.md`. In short: `swift test` now runs 157 tests, `SidecarKit` line coverage is 68.55%, R-010 to R-012 are fixed, B-1 is done except P1-010, B-2 is done, and the device checklist has its own page, `device-checklist.md`. Nothing has run on a real Mac and iPhone.
