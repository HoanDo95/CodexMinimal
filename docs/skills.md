# Skills

CodexMinimal keeps skills small and explicit.

## Size Budget

Keep `SKILL.md` files compact:

- core skills should stay under 200 lines
- profile skills should stay under 120 lines
- long policy, matrices, checklists, and heuristics belong in `references/*.md`
- schemas, templates, and sample artifacts belong in `assets/`
- shared templates and helper scripts are single-sourced from `templates/` and `scripts/` (see `skill-assets.manifest`); never commit copies under `skills/` — `install.sh` materializes them
- project implementation plans and trackers are exempt from any line cap: write them as detailed as needed

This is a hard readiness gate enforced by `check-codexminimal.sh`. Use `references/` first before adding more policy text to a skill entrypoint.

## Routing

- `task-router`: classify the request, select a primary skill plus optional follow-up chain, recommend a model/effort tier, assign a context budget, and decide the safety gate with a one-line reason

## Core Harness

- `idsd-orchestrator`: default intent-driven workflow for new features and changed behavior; creates intent contracts, quality-gate agent cards, decision ledgers, and acceptance evidence before phase planning
- `project-init`: create or sync `AGENTS.md`, `docs/ai`, `docs/codexminimal`, durable rules, protected-file guidance, and user-mediated repeat-feedback learning state
- `project-indexer`: build or repair compact repository indexes and `context-map.json`
- `repo-phase-orchestrator`: write phase plans, maintain trackers, refresh harness runtime state, and hand off execution
- `security-audit`: read-only security review for auth, payments, secrets, injection, IDOR, uploads, dependencies, rate limits, and logging

## Profile Boundary

- `docs/ai/stack-profile.md` is the source of truth for stack-specific assumptions
- default profile is `generic`
- profile-specific skills should be used only when the active profile allows them

## Optional Execution Profiles

- `nestjs-tdd-builder`: implement clear behavior with tests first
- `nestjs-bug-fixer`: reproduce, isolate, fix, and regression-test a specific bug
- `nestjs-code-reviewer`: inspect code or diffs without editing
- `nestjs-refactor-guardian`: manage risky structural changes with impact and rollback boundaries
- `rust-tdd-builder`: implement clear Rust behavior with tests first
- `rust-bug-fixer`: reproduce, isolate, fix, and regression-test a specific Rust bug
- `rust-code-reviewer`: inspect Rust code or diffs without editing
- `rust-refactor-guardian`: manage risky Rust structural changes with impact and rollback boundaries

The OpenCode plugin filters profile skills by the active stack in
`docs/ai/stack-profile.md`: a `nestjs` project hides `rust-*` skills and a
`rust` project hides `nestjs-*` skills. Files stay installed; only the session
context is filtered.

## Selection Rule

Pick one primary skill for the current step.

Inside IDSD, select `solution_challenger`, `system_designer`, and `senior_qa` as conditional quality gates. They critique, bound, and verify the work before native tool execution; they do not replace the execution layer.

Add follow-up skills only when the workflow naturally chains into a later step, such as:

- `idsd-orchestrator -> repo-phase-orchestrator -> project-indexer`
- `nestjs-bug-fixer -> project-indexer`
- `nestjs-refactor-guardian -> project-indexer`
- `rust-bug-fixer -> project-indexer`
- `rust-refactor-guardian -> project-indexer`

## Deterministic Helpers

- `scripts/sync_agents_blocks.py`: sync managed AGENTS blocks from the template
- `scripts/bootstrap_docs_ai.py`: create missing `docs/ai` files from bundled templates or assets
- `scripts/bootstrap_harness_runtime.py`: create missing `docs/codexminimal` runtime files from bundled templates or assets
- `scripts/validate_context_map.py`: validate `context-map.json` structure
- `scripts/validate_harness_runtime.py`: validate `current-work.json`, `artifact-registry.json`, and `telemetry.json`
- `scripts/render_index_stubs.py`: render missing docs/ai index stubs from templates

## Tool Adapter Surfaces

Use tool adapters when they provide stronger automation than prompt-only workflow:

- `review adapter`: review staged, unstaged, branch, commit, or PR changes
- `diagnostic adapter`: capture redacted machine-readable environment diagnostics
- `eval adapter`: run schema-shaped non-interactive workflows for future eval or router automation
- `execution adapter`: optional replacement for native tool execution when user or repository policy selects another runtime

These are documented as extension surfaces in this pilot. Do not make existing skills depend on one tool until a separate integration pass has verified the exact runtime contract.

See `docs/tool-adapter-playbook.md` for the operating playbook.
