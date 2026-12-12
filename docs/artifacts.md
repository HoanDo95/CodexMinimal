# Artifacts

CodexMinimal currently separates artifacts by stage.

## IDSD Intent Package

Written by `idsd-orchestrator` by default:

- `docs/codexminimal/idsd/YYYY-MM-DD-<topic>-intent.md`

The package contains intent contract, solution challenge, system design gate, ADR-style decisions, bounded specification, task breakdown, QA evidence, test contract, selected agent cards, acceptance evidence, implementation handoff, verification, and report outline.
The intent contract starts with a `codexminimal:intent` block. Phase planning
requires `status: approved` and no blocking questions; see [IDSD](idsd.md#requirement-clarity-gate).

## Decision Ledger

The decision ledger carries the `codexminimal:design` block. Phase planning
requires `status: approved`, at least one decision, and no blocking questions.
See [IDSD](idsd.md#design-approval-gate).

Scaffold with:

```bash
python3 scripts/scaffold_idsd_intent.py --topic "<topic>" --intent "<intent>"
```

For evidence collection, create a full trace folder with:

```bash
python3 scripts/start_idsd_trace.py \
  --topic "<topic>" \
  --intent "<intent>" \
  --stack nestjs
```

Trace folders are written to:

- `docs/codexminimal/idsd-traces/<topic>/`

See [IDSD Usage Guide](idsd-usage-guide.md) for target-project usage.

## Lite Work Package

For small work that passes the lite rubric, one file holds intent, design, and QA:

- `docs/codexminimal/lite/<topic>.md`

See [Workflow Modes](workflow-modes.md). If scope grows, promote to full.

## Phase Plan

Written by `repo-phase-orchestrator`:

- `docs/codexminimal/plans/YYYY-MM-DD-<topic>-phase-plan.md`

Write the plan as detailed as possible: full executable steps, concrete files/modules, exact verification commands, expected outputs, and handoff notes per phase. Project plans and trackers have no line cap — the 200/120-line budgets apply only to `SKILL.md` entrypoints and generated guidance files such as `AGENTS.md`.
Draft the full detailed plan first so the phase sequence and dependencies are clear.
Split into per-phase plan files by phase boundary whenever a single file becomes hard to execute or review:

- keep the root plan as an index with intent summary, selected gate summary, phase map, dependencies, and links
- keep full detail in each per-phase plan file with no line cap
- include previous/next handoff context in every phase file so execution does not become disconnected

## Tracker

Written by `repo-phase-orchestrator`:

- `docs/codexminimal/trackers/YYYY-MM-DD-<topic>-tracker.md`

The tracker records status plus handoff evidence: what the completed phase delivered, how it maps back to the original intent, selected gate status, remaining gaps, and what the next phase must do based on the completed phase.

Machine-readable QA verdict (preferred over prose fields):

```md
### QA verdict

<!-- codexminimal:qa
{
  "verdict": "PASS",
  "ac_coverage": {"covered": 3, "total": 3, "missing": []},
  "affected_flows": ["checkout"],
  "edge_cases": ["empty cart"],
  "test_gaps": []
}
-->
```

Validate with `scripts/validate_qa_verdict.py --tracker <tracker> --phase "<phase>" --require-pass`.
Markdown verdict fields are still accepted as a fallback.

Before commit, `scripts/preflight_commit.py` also checks runtime state and
protected-path changes. Claude Code and OpenCode call it from their commit gates.

## Harness Runtime State

Maintained by `project-init` and `repo-phase-orchestrator`:

- `docs/codexminimal/current-work.json`
- `docs/codexminimal/artifact-registry.json`
- `docs/codexminimal/telemetry.json`

Repeated user-confirmed feedback is written directly into `docs/ai/rule-registry.md` under `Promoted Feedback Rules`. There is no separate feedback ledger, strike count, or promotion threshold.

## Execution

Execution itself is expected to be handed to a tool adapter, agent runtime, CI workflow, or team-specific executor after IDSD and phase planning have bounded the work.
