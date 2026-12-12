# Classification Rules

- simple: direct answer, no repo edits
- scan: bounded code search or summary
- idsd: intent-led feature or behavior work where agents should form context, evidence, and phase boundaries before code
- planner: phase planning or task sequencing after intent and decisions are clear
- tdd/coding: clear behavior can be implemented
- bug-fix/debug: error, failing test, regression, stack trace
- review: inspect diff/code without modifying
- refactor: move/rename/split/restructure
- orchestrator: multi-phase work with tracker/commits, existing phase tracker continuation, next open phase execution, or phase blocker triage

Pick one primary skill for the current step.
Recommend follow-up skills only when the workflow naturally chains into a later step.
For new feature work, prefer `idsd-orchestrator` before code.
Before implementation, require a clarified intent: restate the requirement, list blocking questions, and get explicit approval. Ambiguous acceptance criteria, actor, scope, or success metric always route to `ask-user`; silence is not approval.
Select `workflowMode: lite` only when every lite signal is known and safe; unknown signals default to `full`.
Use `idsd-orchestrator -> repo-phase-orchestrator -> project-indexer` as the generic expanded sequence.
For feature work that mentions solution critique, system design, API design, edge cases, QA, or code quality gates, route to `idsd-orchestrator` and select the relevant quality-gate agent cards before phase planning.
For "continue next phase", "Phase 0 only", active tracker execution, or blocker triage after a tracker exists, route directly to `repo-phase-orchestrator` with `low` context budget unless protected files, deploy/env/database, or multi-module uncertainty require escalation.
Treat standalone document-heavy specs as external input. Summarize their usable decisions into the IDSD bounded specification instead of routing to a separate spec planner.
