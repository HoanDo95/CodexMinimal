# Changelog

All notable changes to this repository should be tracked here.

## [0.9.1] - 2026-12-12

### Changed

- trimmed lifecycle prompts 03, 04, 06, 09, and 13 to call the canonical skill/gate instead of repeating its instructions
- agent cards now separate runtime subagents from conceptual IDSD roles
- prompt pack remains opt-in; default OpenCode install stays at 6 commands

## [0.9.0] - 2026-12-12

### Changed

- rewrote the README introduction around what CodexMinimal is, the problems it solves, the lifecycle gates, supported platforms, and differences from native harnesses
- merged 8 stack-specific profile skills into 4 shared skills: `tdd-builder`, `bug-fixer`, `code-reviewer`, `refactor-guardian`
- stack rules and assets now live under `references/nestjs/` and `references/rust/` inside each shared skill
- both `nestjs` and `rust` profiles install the same 4 skills; installation deduplicates the list
- OpenCode installs 6 operational commands by default; the 15-prompt pack is opt-in with `CODEXMINIMAL_INSTALL_PROMPTS=1`
- removed the OpenCode stack filter; shared skills read the active stack reference directly

### Breaking

- old skill names (`nestjs-*`, `rust-*`) are removed. Use the shared profile skills and update prompts or evals that referenced the old names.

## [0.8.0] - 2026-12-12

### Added

- OpenCode plugin filters profile skills by `docs/ai/stack-profile.md`, hiding `rust-*` in a NestJS project and `nestjs-*` in a Rust project
- canonical `docs/evidence.md` for telemetry, dogfood, benchmark, and usage measurement
- stack-aware filtering note in the OpenCode adapter docs

### Changed

- `agent-cards.md` is now a terse role index instead of long duplicated prompts
- docs index and harness-state link to the canonical evidence page

### Notes

- Profile skill files are not deleted yet. Measure real usage first; the runtime
  filter removes the context cost without a breaking rename.

## [0.7.0] - 2026-12-12

### Added

- deterministic `lite` vs `full` workflow mode with required `modeSignals`
- `scripts/validate_workflow_mode.py` and preflight/CLI enforcement
- lite work package template with intent, design, and QA blocks in one file
- `/codexminimal/lite` command and workflow mode smoke coverage
- task-router schema fields `workflowMode` and `workflowModeReason`
- lite/full golden cases

### Changed

- unknown or risky signals now default to full mode
- scope growth in lite mode must promote to full and re-run gates
- docs index includes workflow modes and lite artifacts

## [0.6.0] - 2026-12-12

### Added

- 15-command lifecycle prompt pack (`/codexminimal/01-prd` through `/codexminimal/15-skill`)
- lifecycle playbook mapping each prompt to a CodexMinimal gate or artifact
- core `security-audit` skill with checklist and report template
- `codexminimal-security-auditor` subagent for Claude Code and OpenCode
- read-only security shell allowlist for audit commands (`npm audit`, `cargo audit`, `pip-audit`)

### Changed

- `security-audit` is now a core skill in install and readiness checks
- OpenCode commands include the full lifecycle pack
- docs index and adapter pages list the new commands and agents

## [0.5.0] - 2026-12-08

### Added

- Design Approval Gate: `codexminimal:design` block with decisions, blocking questions, and explicit approval
- `scripts/validate_design_ready.py` with strict design/phase-plan enforcement and legacy fail-open
- Claude and OpenCode hooks block product edits and commits while design is unapproved
- `/codexminimal/design` command and design gate smoke coverage
- golden case for draft design blocking phase planning

### Changed

- IDSD requires design approval before phase planning
- CLI `verify` includes the design gate
- agent card and evidence policy require an approved decision ledger

## [0.4.1] - 2026-12-08

### Changed

- intent gate also blocks shell writes (`>`, `tee`, `sed -i`, `cp`, `rm`, package installs) before approval, closing the edit-tool bypass
- Claude and OpenCode intent hooks share the same write-command detection
- dogfood records the draft-intent denial and approved-intent edit path

## [0.4.0] - 2026-12-08

### Added

- Requirement Clarity Gate: machine-readable `codexminimal:intent` block with status, blocking questions, assumptions, and approval
- `scripts/validate_intent_ready.py` with fail-open legacy handling and strict intake/clarify enforcement
- Claude Code intent hook for `Edit|Write`, plus intent checks in TaskCompleted and commit gates
- OpenCode intent gate for product edits and commits
- `codexminimal-requirements-analyst` subagent in Claude and OpenCode
- `/codexminimal/clarify` command and intent gate smoke coverage
- ambiguity golden cases for task-router and IDSD

### Changed

- `task-router` now treats ambiguous acceptance criteria, actor, scope, or success metric as `ask-user` regardless of action risk
- IDSD pipeline starts with a clarity gate; implementation waits for explicit approval
- CLI `verify` includes the intent gate

## [0.3.2] - 2026-12-08

### Added

- unified `scripts/codexminimal.py` CLI with `init`, `verify`, `doctor`, `report`, and `version`
- CLI smoke coverage for bootstrap, verification, health, and JSON telemetry
- documentation index at `docs/README.md` with canonical-page rules
- Dependabot configuration for npm and GitHub Actions

### Changed

- pinned `@opencode/plugin` to the exact supported version
- documented Windows/WSL requirements for the shell installers and Claude hooks
- OpenCode plugin falls back to `py` on Windows and still honors `CODEXMINIMAL_PYTHON`

## [0.3.1] - 2026-12-08

### Added

- machine-readable `<!-- codexminimal:qa {json} -->` verdict block with strict PASS/FAIL validation and markdown fallback
- `scripts/preflight_commit.py` for runtime-state and protected-path checks before commit
- Claude Code and OpenCode commit gates now run preflight before the QA verdict
- preflight and machine-block smoke coverage in `check-codexminimal.sh`

### Changed

- protected-file tables are now machine-enforced with glob patterns and `CODEXMINIMAL_APPROVED_PATHS`
- tracker docs, cheat sheet, and phase orchestrator instructions prefer the machine-readable verdict block

## [0.3.0] - 2026-12-08

### Added

- Claude Code adapter: `install.sh --target claude`, `.claude-plugin/` plugin and marketplace, `TaskCompleted` and `PreToolUse` QA hooks, and adapter docs
- OpenCode adapter: server plugin with a commit QA gate, context reminder, three read-only subagents, and `/codexminimal/{qa,verify,idsd}` commands
- project-scope OpenCode install (`--project`) that leaves the global config untouched
- machine-checkable QA verdict validator with `--phase` scoping, bypass golden cases, and local benchmark
- single `VERSION` source with `scripts/sync_versions.py` and release checks
- `scripts/report_telemetry.py` for local telemetry and tracker verdict summaries
- CI workflow covering readiness, evals, plugin typecheck, install smokes, and version consistency
- dogfood protocol and evidence log under `docs/dogfood/`

### Changed

- `install.sh` and `uninstall.sh` support `claude`, `opencode` assets, and project scope
- `check-codexminimal.sh` validates Claude hooks, OpenCode plugin/commands, project install, and version consistency
- `release.sh` now checks version alignment and CHANGELOG coverage, with optional tagging

## Unreleased

### Added

- `skill-assets.manifest`: single-source mapping for shared skill-local templates and helper scripts, materialized by `install.sh`
- deterministic helper scripts for AGENTS sync, docs bootstrap, context-map validation, and index stub rendering
- local golden eval harness and bundled sample result sets
- docs for compact mode, context budget, model compatibility, action risk, and eval practice

### Changed

- removed the 200-line cap from project implementation plans and trackers: write them as detailed as possible and split by phase boundary instead of line count; the 200/120-line budgets now apply only to `SKILL.md` entrypoints and generated guidance files
- slimmed `AGENTS.md` from 13 blocks to 8 (merged search/index, merged token-policy trio, cut platitudes and hardcoded skill/model lists)
- slimmed `task-router`: route from request plus `AGENTS.md`, read deeper files only when needed; output cut from 12 sections to 6 with a merged safety-gate reason
- removed hardcoded model names from all routing guidance; route by tier (default/escalated/scan) and let the tool resolve the model
- removed the feedback-ledger system (ledger JSON, strike/threshold scripts, policy); repeated user-confirmed feedback goes directly into `rule-registry.md`
- removed obvious framework-convention references and merged the commit policy into the verification policy
- deleted committed `skills/` asset/script duplicates; `install.sh` materializes them from `templates/` and `scripts/`

- rewrote `README.md` into a user-first guide focused on workflow, installation, startup, and current readiness state
- hardened `check-codexminimal.sh` to fail on empty docs, invalid JSON, broken shell syntax, and incomplete skill assets
- aligned task routing and templates around primary skill plus follow-up chain
- made install and uninstall conservative by default

### Pending

- benchmark and workflow hardening on real NestJS repositories
