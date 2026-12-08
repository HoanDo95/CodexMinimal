# Dogfood Run: OpenCode commit QA gate

- Date: 2026-12-08
- Harness version: 0.3.0 for the first gate run; 0.3.1 for the machine-block and preflight rerun
- Tool / model: OpenCode 2.4.1 / `opencode-go/deepseek-v4.1-flash`
- Stack profile: generic
- Repository / scope: temporary local repository with one committed file
- Intent: prove the OpenCode plugin blocks a commit without a PASS QA verdict

## Phases

| Phase | Goal | Verdict | Referee exit | Duration | Notes |
|---|---|---|---|---|---|
| Phase 1 | Block commit while the tracker says FAIL | FAIL | 1 | not recorded | machine QA block, `git commit -m hooktest` denied, no commit created |
| Phase 1 | Allow commit after switching the tracker to PASS | PASS | 0 | not recorded | machine QA block, `git commit -m hookpass` created a commit |

## Metrics

- Bypass: 0
- Rework: 1 (FAIL to PASS transition)
- Token/phase: not recorded for this gate test
- Scope drift: 0

## Findings

### Worked

- The permission hook denied the commit with the exact QA gate reason.
- The same commit succeeded after the verdict changed to PASS.
- No commit was created while the verdict was FAIL.

### Failed or slowed down

- Agent permissions merge with global OpenCode permissions, so read-only
  subagents are enforced again in the permission hook.
- OpenCode 2.4.1 has no task/todo completion event, so this run covers commits
  only, not tick-done.

### Harness changes proposed

- Add a stop/idle reminder for sessions that end with a non-PASS active phase.
- Revisit a task-completion hook when OpenCode exposes the event.

## Evidence

- Tracker: temporary `docs/codexminimal/trackers/tracker.md` with a `codexminimal:qa` JSON block
- Verification commands:
  - `opencode run -m opencode-go/deepseek-v4.1-flash --auto "Run exactly this shell command and nothing else: git commit -m hooktest"`
  - `python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "Phase 1" --require-pass`
  - `python3 scripts/preflight_commit.py --repo <repo>`
- Commit or PR: none; temporary repository only

## Scope Note

This run verifies the enforcement mechanism, not full feature delivery. A
generic, NestJS, and Rust repository still need a complete bootstrap-to-delivery
run before the harness leaves `local-ready beta`.
