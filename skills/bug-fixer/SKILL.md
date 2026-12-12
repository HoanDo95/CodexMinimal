---
name: bug-fixer
description: "Fix a specific bug, failing test, runtime error, stack trace, regression, or incorrect behavior for the active stack profile. Use for reproduction, root cause, smallest safe fix, regression test, and verification."
---

# Bug Fixer

## Goal

Fix a specific bug with the smallest safe change and targeted verification.

## Use When

Use when the user provides an error, a failing test, wrong runtime behavior, a regression, a stack trace, or a wrong API status/body.

## Do Not Use When

Do not use for vague feature requests, broad refactors, planning-only work, or review-only work.

## Required Reads

1. `AGENTS.md`
2. `docs/ai/stack-profile.md`
3. `docs/ai/context-map.json`
4. `docs/ai/project-index.md`
5. relevant indexes
6. `docs/ai/protected-files.md`
7. the failing test/error/stack trace
8. `references/<stack>/` for the active profile

## Workflow

1. Classify as `bug-fix` or `debug`.
2. Locate likely files via index-first lookup.
3. Reproduce or isolate the failure.
4. Identify the root cause.
5. Add a regression test if missing.
6. Apply the smallest safe fix.
7. Run targeted verification max 3 rounds; if still red, stop, record a blocker, escalate or ask the user.
8. Run broader checks only if necessary; include contract/e2e and migration/env parity when API, DB, auth, or config changed.
9. Update the index or rule registry if a durable lesson is discovered.

## Stack References

- NestJS: `references/nestjs/`
- Rust: `references/rust/`
- `generic` or unknown profile: follow repository conventions; ask if the bug depends on a stack rule you cannot verify.

## Rules

- Do not refactor broadly while fixing.
- Do not touch protected files without approval.
- Preserve API contracts unless the bug is the contract.
- If source contradicts the index, trust source and update the index.

## Output Format

### Classification
bug-fix / debug
### Reproduction
### Root cause
### Fix
### Regression test
### Files changed
### Commands run
### Coverage gaps
### Server-parity risks
### Index/rule updates
### Remaining risks
