---
type: epic
title: "Mac app releases ship from GitHub with Check for Updates"
parent: "initiative-duobook-parity"
covers: ["CAP-12"]
okrs: []
invariants: ["INV-1", "INV-2", "INV-3"]
sources:
  - _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md
companions: []
after: ["epic-mac-window"]
refined: false
risk: medium
---

# Mac app releases ship from GitHub with Check for Updates

## Description

release-please and a release build, set up like Pack-Manager, publish a signed, notarized universal Mac app as a DMG and a ZIP; Check for Updates in General finds and installs new releases.

## Outcome

The user installs and updates the Mac app from GitHub without macOS warnings.

## OKRs

None: personal project; done is judged by the `Done when` checks.

## Invariants

- **INV-1 — Wire compatibility:** inherited from the initiative.
- **INV-2 — Version gate:** inherited from the initiative.
- **INV-3 — Private API:** inherited from the initiative.

## Done when

- Merging a release on GitHub attaches a DMG and a ZIP that open without a security warning on Apple silicon.
- The released app contains both Apple silicon and Intel code (lipo -archs lists arm64 and x86_64); running it on Intel stays UNVERIFIED without an Intel Mac.
- Check for Updates in the General page finds the next release and installs it.
- Screen Recording permission survives an update.

## Boundaries

- Non-goal: a PKG (decided 2026-12-05) and releasing the iPhone app.
- Touch point: commit messages switch to feat: / fix: style, which release-please reads.

## References

- parent — _bmad-output/initiative-duobook-parity/initiative-duobook-parity.md, section Capabilities (CAP-12) and Notes
- reference — github.com/Sallvainian/Pack-Manager, .github/workflows/release-please.yml and release.yml
