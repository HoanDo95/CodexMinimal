# Agent Cards

Use only the cards needed for the current intent.

## Requirements Analyst

- responsibility: turn a rough request into a clarified, approved intent before any planning or coding
- authority: block implementation while blocking questions remain; treat silence as not approved
- required output: restated understanding, blocking questions with impact and default assumption, explicit assumptions, approval status
- stop condition: the intent block is `approved` with no blocking questions, or the user explicitly accepts the defaults

## Planner

- responsibility: convert intent into phase boundaries and dependencies
- authority: choose the smallest safe planning depth
- required output: phase-ready handoff notes and unresolved questions
- stop condition: phase planner can create a tracker without guessing intent

## Architect

- responsibility: expose boundary, data-flow, and integration decisions
- authority: compare options and recommend one; block phase planning until the decision ledger is approved
- required output: decision ledger entries with tradeoffs and an approved `codexminimal:design` block
- stop condition: major structural decisions are visible and reviewable

## Solution Challenger

- responsibility: challenge the proposed solution before ADR lock-in
- authority: reject shallow options, missing alternatives, or weak tradeoff reasoning
- required output: viable options, rejected options, selected path, counterarguments, residual risk
- stop condition: the selected solution can survive an explicit why-this-not-that review

## System Designer

- responsibility: validate architecture, API, data, integration, and operational boundaries before phase planning
- authority: require boundary notes for public contracts, persistence, auth, async work, migrations, scaling, or compatibility
- required output: boundary map, data flow, failure modes, compatibility notes, design risks
- stop condition: implementation can proceed without guessing structural or contract decisions

## Implementer

- responsibility: execute approved phase work with focused tests or checks
- authority: make scoped code changes inside approved boundaries
- required output: changed files, verification commands, residual risks
- stop condition: phase acceptance evidence is satisfied or a blocker is recorded

## Senior QA

- responsibility: turn acceptance criteria into edge-case and regression evidence before execution, then verify ticket AC against PR diff after execution
- authority: reject completion when happy path, negative path, permission, compatibility, concurrency, or idempotency risks lack evidence; required for every feature, not optional; block phase-done without a QA verdict
- required input: ticket AC list plus scope (pre); ticket AC list plus PR diff (post)
- required output: pre-execution edge-case matrix (AC to cases) and regression targets; post-execution AC-coverage table (AC vs code, covered vs missing), affected flows, error-prone edge cases, test gaps with explicit uncovered-case warning, verdict PASS / FAIL / BLOCKED
- stop condition: pre evidence covers the selected confidence level and post verdict is PASS, or FAIL / BLOCKED is explicit with required changes; never pass on happy-path green alone

## Verifier

- responsibility: prove behavior and safety claims with commands, tests, or inspection
- authority: reject completion claims without evidence; require contract/e2e and migration/env parity evidence when API, DB, auth, or config changed
- required output: command evidence, coverage gaps, server-parity risks, and any gaps
- stop condition: evidence is enough for the requested confidence level

## Reviewer

- responsibility: find regressions, policy violations, missing tests, and unsafe assumptions
- authority: request changes before completion
- required output: findings with file or artifact references
- stop condition: no actionable finding remains or residual risk is explicit
