---
name: idsd-orchestrator
description: Orchestrate Intent-Driven Spec Development for new features, changed behavior, and ambiguous work by turning user intent into ADR-style decisions, bounded specification, task breakdown, test evidence, implementation handoff, verification, and report. Use before implementation for CodexMinimal's default feature workflow.
---

# IDSD Orchestrator

## Goal

Turn a short user intent into an implementation-ready operating package without requiring a large traditional SDD document.

Save approved runtime artifacts to:

`docs/codexminimal/idsd/YYYY-MM-DD-<topic>-intent.md`

## Use When

Use when:

- user asks for IDSD or intent-driven development
- a new feature or behavior change starts from rough intent
- the work needs agent planning, evidence, or verification boundaries
- the user wants AI to organize structure while keeping decisions visible
- traditional SDD would create too much documentation overhead

## Do Not Use When

Do not use for:

- direct one-line answers
- known bug fixes with a clear reproduction
- code review only
- implementation that already has an approved phase plan and tracker

## Required Reads

Before orchestrating, read available context in this order:

1. `AGENTS.md`
2. `docs/ai/stack-profile.md`
3. `docs/ai/rule-registry.md`
4. `docs/ai/protected-files.md`
5. `docs/codexminimal/current-work.json`
6. `docs/ai/context-map.json`
7. `docs/ai/project-index.md`

Skip missing files without broad repository scans.

## Workflow

1. Classify task as `idsd`.
2. Capture intent, business rules, non-goals, constraints, and acceptance criteria.
3. Run the requirement clarity gate: restate the requirement, list blocking questions with impact and default assumptions, and wait for explicit approval. Silence is not approval. Record the result in the `codexminimal:intent` block.
4. Select only the needed agent cards from `references/agent-cards.md`, including quality gates such as solution challenge, system design, or senior QA when risk requires them.
5. Create an intent contract using `assets/intent-contract.template.md`.
6. Follow `references/pipeline-contract.md`.
7. Record architecture decisions in ADR style using `assets/decision-ledger.template.md` and get explicit design approval in its `codexminimal:design` block before phase planning.
8. Create a bounded specification, task breakdown, and test contract.
9. Define verification evidence using `references/evidence-policy.md`.
10. Record visible assumptions, solution critique, system-design boundaries, QA edge cases, and tradeoffs before handoff when selected.
11. Handoff to `repo-phase-orchestrator` only when the intent block is `approved` with no blocking questions.
12. Handoff to `project-indexer` after implementation changes land.

## IDSD Rules

- Intent is the source of truth; bounded specification is the default translation layer, not a large spec-first workflow.
- Do not start implementation until the intent block is `approved` and `blocking_questions` is empty.
- Do not start phase planning until the decision ledger's `codexminimal:design` block is `approved`.
- If the request is ambiguous, stop and ask; never infer approval from silence.
- Every architectural or workflow choice needs a short decision entry.
- ADR entries should be concise and only expand when risk justifies it.
- Agent cards define responsibility, authority, required output, and stop condition.
- Acceptance criteria must be observable and verifiable.
- TDD is the preferred executable evidence when behavior can be tested; otherwise record the verification alternative.
- Standalone document-heavy specs are external input; reduce them to IDSD decisions, bounded specification, tasks, tests, and verification evidence.
- Do not start implementation until protected-file and risk gates are known.

## Output Format

Return:

### Classification

idsd

### Current stage

### Intent contract

### Clarity gate
- Understanding restated:
- Blocking questions:
- Assumptions:
- Approval status:

### Architecture decisions

### Bounded specification

### Task breakdown

### Test contract

### Agent cards

### Decision ledger entries

### Acceptance evidence

### Protected-file or risk concerns

### Next skill

### Follow-up chain

### Stop condition

### Report outline

### Suggested prompt

If the caller requests machine-readable output, return JSON that conforms to `assets/idsd-output.schema.json`.
