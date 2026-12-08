# IDSD Pipeline Contract

Default pipeline:

1. Clarity Gate: restate the requirement, list blocking questions with impact and default assumptions, and get explicit user approval. Silence is not approval.
2. Intent: capture user goal, business rules, constraints, non-goals, and acceptance criteria.
3. Solution Challenge: compare viable options, reject weak alternatives, and record why the selected path survives counterarguments.
4. System Design Gate: record architecture, API, data, integration, failure-mode, compatibility, and operational boundaries when risk requires it.
5. Architecture Decision: record ADR-style decisions with selected path, rejected options, risk, and evidence; get explicit design approval before phase planning.
6. Specification: write a bounded specification, not a full document set.
7. Task Breakdown: split implementation into ordered, reviewable tasks.
8. QA Evidence: define edge cases, regression targets, and acceptance evidence before execution from ticket AC.
9. Tests: define TDD expectations, failing tests, or justified verification alternatives.
10. Implementation: hand off only after the previous stages are bounded and the intent block is approved.
11. Verification: record commands, outcomes, post-execution QA verdict (ticket AC vs PR diff: AC-coverage, affected flows, error-prone edge cases), and evidence gaps.
12. Report: summarize outcome, residual risks, and follow-up work.

Keep each stage concise. Expand only when risk, protected files, public contracts, data migrations, or security boundaries require it.

The SDD stage in this pipeline is bounded specification. It is not a separate spec-first workflow.

Use `solution_challenger` only when it adds real confidence. `system_designer`, `senior_qa`, and `verifier` are required for every feature. Pre-execution QA evidence gates phase planning; post-execution QA verdict (ticket AC vs PR diff) gates phase completion. When selected, all gate outputs must be considered before phase planning, and the phase tracker must record their evidence status including AC-coverage, affected flows, covered vs missing cases, verdict, and server-parity risks. They are quality gates inside IDSD and phase planning, not replacement executors for native tool execution.
