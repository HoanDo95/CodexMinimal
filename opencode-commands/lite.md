---
description: Run the lite work package only when the deterministic rubric passes
---
Use lite mode for: $ARGUMENTS

First evaluate the rubric. Lite is allowed only if ALL are true:

- estimated files ≤ 3
- modules touched ≤ 1
- acceptance criteria ≤ 3
- no API contract change
- no schema or migration
- no auth or permission change
- no new dependency
- no protected path
- no cross-module behavior
- reversible in one commit

If any signal is true or unknown, do NOT use lite. Say why and continue with full IDSD.

If lite passes:

1. Copy `skills/idsd-orchestrator/assets/lite-package.template.md` to `docs/codexminimal/lite/<topic>.md`.
2. Fill the intent and design blocks; ask for approval and wait.
3. Set `current-work.json`:
   - `workflowMode: "lite"`
   - `modeReason` with the concrete evidence
   - `modeSignals` with files, modules, acceptanceCriteria, and all risk flags
   - `specPath` and `trackerPath` to the lite file
   - `currentStage: "execution"`, `currentPhase: "Phase 1"` only after approvals
4. Run `python3 scripts/validate_workflow_mode.py --repo .`, the intent and design validators, then the QA validator.
5. If scope grows, stop and promote to full: change `workflowMode` to `full` and create the full artifacts.
