# IDSD

IDSD is CodexMinimal's default workflow for new features and changed behavior.

IDSD means Intent-Driven Spec Development in this repository. The goal is to reduce traditional SDD overhead while preserving evidence, reviewability, and safety.

## Requirement Clarity Gate

IDSD does not start from a rough prompt. Before the intent contract is approved:
1. Restate the requirement in 3-5 bullets.
2. List at most 5 blocking questions. Each names why it matters and the default assumption.
3. Record assumptions and non-goals.
4. Write the machine block and stop.

```md
<!-- codexminimal:intent
{
  "status": "draft",
  "blocking_questions": [
    {
      "question": "Which user segment is in scope?",
      "why_it_matters": "Changes the acceptance criteria",
      "default_if_silent": "Existing admins only"
    }
  ],
  "assumptions": [],
  "approved_by": "",
  "approved_at": ""
}
-->
```

Implementation and phase planning require `status: approved` with an empty
`blocking_questions` list. Silence is not approval. Validate with:

```bash
python3 scripts/validate_intent_ready.py --repo .
```

## Design Approval Gate

Before phase planning, the decision ledger must contain an approved
`codexminimal:design` block:

```md
<!-- codexminimal:design
{
  "status": "draft",
  "decisions": [
    {
      "decision": "Where refund state lives",
      "options": ["order row", "separate ledger"],
      "selected_path": "separate ledger",
      "risk": "medium"
    }
  ],
  "blocking_questions": [],
  "approved_by": "",
  "approved_at": ""
}
-->
```

Phase planning requires `status: approved`, at least one decision, no blocking
questions, and explicit approval fields. Validate with:

```bash
python3 scripts/validate_design_ready.py --repo .
```

## Workflow Modes

Small, single-module, reversible work may use lite mode with one file holding
the intent, design, and QA blocks. The mode is selected by deterministic signals
and validated; unknown signals default to full. See
[Workflow Modes](workflow-modes.md).

## Core Idea

The user supplies intent, business rules, constraints, and acceptance criteria. The agent then creates the minimum operating package needed to proceed:

- intent contract
- architecture decisions
- bounded specification
- task breakdown
- test contract
- agent cards
- decision ledger
- acceptance evidence
- implementation handoff
- verification evidence
- report outline

Quality-gate cards are selected only when useful:

- `solution_challenger` critiques options before ADR lock-in
- `system_designer` checks API, data, integration, compatibility, and architecture boundaries before phase planning
- `senior_qa` converts acceptance criteria into edge-case, regression, and post-execution evidence

## Default Pipeline

`Intent (IDSD) -> Solution Challenge -> System Design Gate -> Architecture Decision (ADR) -> Specification (bounded SDD) -> Task Breakdown -> QA Evidence -> Tests (TDD) -> Implementation -> Verification -> Report`

IDSD owns the pipeline. SDD and TDD are bounded evidence stages inside IDSD, not separate default workflows.

The deterministic scaffold helper can create the initial package:

```bash
python3 scripts/scaffold_idsd_intent.py \
  --topic "billing rollout" \
  --intent "Charge teams fairly while admins understand every charge."
```

For a full evidence trace folder, use:

```bash
python3 scripts/start_idsd_trace.py \
  --topic "billing rollout" \
  --intent "Charge teams fairly while admins understand every charge." \
  --stack nestjs
```

See [IDSD Usage Guide](idsd-usage-guide.md) for how traces appear inside a target project and what to send back for review.

## Relationship To SDD

Traditional document-heavy SDD is no longer the default feature workflow.

CodexMinimal keeps the useful part of SDD as a bounded specification stage inside IDSD. It does not ship separate spec-first planners in the core or profile install path.

If a team needs a large standalone spec, treat it as an external artifact and summarize the parts needed for IDSD: scope, decisions, constraints, acceptance criteria, risks, and verification evidence.

## Relationship To TDD

TDD remains useful as executable evidence for behavior, but it does not replace intent, ADR, bounded specification, risk decisions, or acceptance evidence.

IDSD may select TDD for a phase when tests are the right evidence mechanism.

## Default Flow

`task-router -> idsd-orchestrator -> repo-phase-orchestrator -> Codex CLI native execution -> verification -> project-indexer`

## Evidence Rule

Do not claim completion until the acceptance evidence matches the intent contract or the remaining gap is stated as a blocker.
