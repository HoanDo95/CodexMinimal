---
name: tdd-builder
description: "Implement clear behavior with TDD for the active stack profile. Use when behavior is known and tests-first development is required: write a failing test, implement the smallest change, rerun, refactor, and update indexes."
---

# TDD Builder

## Goal

Implement behavior using strict Red-Green-Refactor for the active stack profile.

## Use When

Use when behavior is clear, the phase is ready, the user asks for TDD, or tests should be written before production code.

## Do Not Use When

Do not use for vague requirements, broad architecture planning, review-only work, or risky structural refactors.

## Required Reads

1. `AGENTS.md`
2. `docs/ai/stack-profile.md`
3. `docs/ai/context-map.json`
4. `docs/ai/project-index.md`
5. relevant module/test/entity indexes
6. `docs/ai/protected-files.md`
7. `references/<stack>/` for the active profile
8. existing related source and tests

## Workflow

### Locate

Index-first: context map, relevant indexed files, same folder, feature folder, parent/shared folders, whole repo last.

### Red

- Add the smallest relevant unit test.
- Mirror the source feature path where practical.
- Run the targeted test and confirm the failure is expected.

### Green

- Implement the smallest production change.
- Follow the stack reference for boundaries, validation, persistence, and error handling.
- Rerun targeted tests max 3 rounds; if still red, stop, record a blocker, hand off to `bug-fixer`.

### Refactor

- Improve type safety, naming, duplication, and structure without changing behavior.
- Rerun targeted tests.

### Verify

Run the repository's native checks:
- targeted unit test
- broader affected test
- contract/e2e test when API, DTO, auth, or persistence changed
- migration/env parity check when DB, config, or env changed
- lint and build

Never claim done with only happy-path green; list uncovered cases.

### Update

Update `docs/ai` indexes and record durable rules through `project-init` when needed.

## Stack References

- NestJS: `references/nestjs/` (rules, testing, repository guidelines, assets)
- Rust: `references/rust/`
- `generic` or unknown profile: follow repository conventions; ask if a stack boundary is unclear.

## Output Format

### Classification
tdd / coding
### Behavior implemented
### Tests added or changed
### Files changed
### Commands run
### RED result
### GREEN result
### REFACTOR result
### Coverage gaps
### Server-parity risks
### Index/rule updates
### Remaining risks
