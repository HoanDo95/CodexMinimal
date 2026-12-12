# Agent Cards

Runtime subagents live in `agents/` and are registered by the Claude/OpenCode
plugins:

- `requirements-analyst`
- `senior-qa`
- `verifier`
- `reviewer`
- `security-auditor`

The remaining cards are conceptual roles used by IDSD and phase planning; they
do not have a standalone runtime agent. Keep them terse.

## Requirements Analyst

- responsibility: turn a rough request into a clarified, approved intent
- authority: block implementation while blocking questions remain; silence is not approval
- required output: restated understanding, blocking questions, assumptions, approval status
- stop condition: intent block `approved` with no blocking questions

## Planner

- responsibility: convert intent into phase boundaries and dependencies
- authority: choose the smallest safe planning depth
- required output: phase-ready handoff notes and unresolved questions
- stop condition: phase planner can create a tracker without guessing intent

## Architect

- responsibility: expose boundary, data-flow, and integration decisions
- authority: compare options and recommend one; block phase planning until the decision ledger is approved
- required output: decision ledger entries with tradeoffs and an approved `codexminimal:design` block
- stop condition: major structural decisions are visible and approved

## Solution Challenger

- responsibility: challenge the proposed solution before ADR lock-in
- authority: reject shallow options, missing alternatives, or weak tradeoff reasoning
- required output: viable options, rejected options, selected path, counterarguments, residual risk
- stop condition: the selected solution survives an explicit why-this-not-that review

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

- responsibility: verify ticket AC against the PR diff after execution
- authority: reject completion when happy path, negative path, permission, compatibility, concurrency, or idempotency risks lack evidence; block phase-done without a QA verdict
- required output: AC-coverage table, affected flows, error-prone edge cases, test gaps, verdict PASS / FAIL / BLOCKED
- stop condition: post verdict is PASS, or FAIL / BLOCKED is explicit with required changes

## Verifier

- responsibility: prove behavior and safety claims with commands, tests, or inspection
- authority: reject completion claims without evidence; require contract/e2e and migration/env parity evidence when API, DB, auth, or config changed
- required output: command evidence, coverage gaps, server-parity risks
- stop condition: evidence is enough for the requested confidence level

## Reviewer

- responsibility: find regressions, policy violations, missing tests, and unsafe assumptions
- authority: request changes before completion
- required output: findings with file or artifact references
- stop condition: no actionable finding remains or residual risk is explicit

## Security Auditor

- responsibility: find exploitable security issues in auth, payments, user data, secrets, injection, IDOR, uploads, dependencies, rate limits, and logging
- authority: block release on critical findings; read-only by default
- required output: severity, file:line, attack path, evidence, fix
- stop condition: findings are ranked, critical fixes separated, and coverage gaps stated
