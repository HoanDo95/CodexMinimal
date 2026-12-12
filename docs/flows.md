# Flows

## Repository Bootstrap

`task-router -> project-init -> project-indexer`

Use this when `AGENTS.md` or `docs/ai` is missing, stale, or inconsistent.

## New Feature

`task-router -> idsd-orchestrator -> repo-phase-orchestrator -> Codex CLI native execution -> verification -> project-indexer`

Use this when the requirement is new, underspecified, starts from intent, or changes behavior and should be steered through visible agent decisions before code.

Inside `idsd-orchestrator`, the expected pre-implementation package is:

- intent contract
- ADR-style architecture decisions
- bounded specification
- task breakdown
- TDD/test contract
- selected agent cards
- decision ledger
- acceptance evidence
- implementation handoff
- verification and report outline

Use quality-gate agent cards only when they add confidence:

- `solution_challenger`: before ADR lock-in when multiple viable options or weak tradeoffs exist
- `system_designer`: before phase planning when API, data, auth, async, integration, migration, compatibility, or architecture boundaries are touched
- `senior_qa`: before and after execution when edge cases, permissions, state transitions, concurrency, idempotency, or regression risk matter

## Bug Fix

Optional profile flow:

`task-router -> bug-fixer -> project-indexer`

Use this when a failing test, compiler error, panic, regression, runtime error, or incorrect API behavior is already known and the repo has an active `nestjs` or `rust` profile. The skill reads the matching stack reference.

## Code Review

Optional profile flow:

`task-router -> code-reviewer`

Use this when the user wants findings without code changes. The skill reads the active stack reference for NestJS or Rust checks.

## Refactor

Optional profile flow:

`task-router -> refactor-guardian -> project-indexer`

Use this when work involves moving, renaming, splitting, or restructuring code and the repo has an active `nestjs` or `rust` profile.

## Large Phased Work

`task-router -> repo-phase-orchestrator -> native execution (Codex / OpenCode / Claude)`

Use this when the work spans multiple modules, needs explicit phase boundaries, or requires tracker-driven progress.

Before execution starts, keep these files aligned:

- `docs/codexminimal/current-work.json`
- `docs/codexminimal/artifact-registry.json`
- `docs/codexminimal/telemetry.json`

For speed-priority sessions, answer compactly and prefer `low` or `medium` context budget unless risk forces escalation.

For long sessions, compact after discovery when the active working set is smaller than the accumulated conversation history.
