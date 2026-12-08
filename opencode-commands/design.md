---
description: Draft and approve architecture decisions before phase planning
---

Read the approved intent contract, `AGENTS.md`, and the active decision ledger if one exists.

Do not create a phase plan or edit product code. Instead:

1. Record each structural decision with options considered, selected path, reason, risk, and evidence.
2. Write or update the `<!-- codexminimal:design {json} -->` block with `status: draft`.
3. List any blocking design questions.
4. Stop and ask the user to approve the design or choose a different option.

When the user explicitly approves, set `status: approved` with `approved_by` and `approved_at`, then hand off to `repo-phase-orchestrator`. Silence is not approval.
