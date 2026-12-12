---
name: refactor-guardian
description: "Safely perform refactors that move files, rename modules/services, change imports or folder structure, split modules, or risk breaking source code for the active stack profile. Requires an impact map, protected-file checks, verification, index updates, and rule persistence."
---

# Refactor Guardian

## Goal

Perform safe, traceable refactors without silently breaking source code.

## Use When

Use when moving files, changing folder structure, renaming modules/services/controllers, splitting modules, changing import direction or domain boundaries, or when a refactor may break runtime/tests.

## Do Not Use When

Do not use for simple bug fixes, feature implementation without structural change, review-only, or planning-only work.

## Required Reads

1. `AGENTS.md`
2. `docs/ai/stack-profile.md`
3. `docs/ai/context-map.json`
4. all relevant `docs/ai` indexes
5. `docs/ai/protected-files.md`
6. `docs/ai/architecture-notes.md`
7. related source/tests/config
8. `references/<stack>/` for the active profile

## Workflow

1. Classify as `refactor`.
2. Read protected-file policy.
3. Build the impact map.
4. Identify the rollback boundary.
5. Ask approval if protected files or architecture boundaries are affected.
6. Refactor the smallest coherent unit.
7. Fix imports, providers, and references.
8. Run targeted tests.
9. Run build/lint if available.
10. Update relevant indexes.
11. Record the refactor in `docs/ai/refactor-log.md`.
12. Persist durable rules through `project-init` when needed.

## Impact Map Must Include

- files moved
- exports renamed
- imports changed
- modules, providers, controllers/routes, DTOs, entities/repositories affected
- tests affected
- config/env/deploy risk
- protected-file risk
- rollback boundary

## Stack References

- NestJS: `references/nestjs/`
- Rust: `references/rust/`
- `generic` or unknown profile: follow repository conventions; ask if a boundary is unclear.

## Output Format

### Classification
refactor
### Impact map
### Approval needed
### Files changed
### Tests/checks run
### Index updates
### Rule updates needed
### Refactor log entry
### Remaining risks
