# QA Gate Local Benchmark

Measures locally whether the two-stage Senior QA gate (pre-execution
evidence plus post-execution ticket-vs-diff verdict) is enforced by the
harness. Scope is deliberately local-only: no real-task tracking.

Machine referee: `scripts/validate_qa_verdict.py --tracker <path> --require-pass`.
A phase passes only when the validator exits 0. Prose claims do not count.

Claude Code enforces the same referee through two plugin hooks:
`TaskCompleted` blocks task completion and `PreToolUse` on `Bash` denies a
`git commit` when the active phase has no PASS verdict. OpenCode enforces it
through the `codexminimal` plugin permission hook, which denies the same commit.
Both commit gates also run `scripts/preflight_commit.py` for runtime-state and
protected-path checks. All gates fail open outside CodexMinimal repositories.

Bypass coverage is measured locally through the 2 QA-bypass golden cases
(`phase_done_without_qa_verdict_blocks_advance`,
`qa_fail_verdict_blocks_advance`) plus the Claude hook smoke fixtures.

## Commands (repo root)

```bash
bash check-codexminimal.sh
bash evals/run-sample-evals.sh
python3 scripts/validate_qa_verdict.py --tracker <phase-tracker>.md --require-pass
claude plugin validate .
```

## Baseline

Recorded on `2026-11-06` (branch `feat/IDSD`, commit `8bbf89f`):

- `check-codexminimal.sh`: 0 FAIL (1 pre-existing WARN: `~/.codex/skills` absent)
- `run-sample-evals.sh`: 10/10, 3/3, 2/2, 2/2, 4/4 (repo-phase 4/4 includes both QA-bypass cases, `0.13s`)
- validator self-check on PASS fixture with `--require-pass`: exit 0 (`0.02s`)

Claude Code adapter baseline, recorded on `2026-12-08` (branch
`feat/claude-code-adapter`, native Claude Code 2.1.339, no npm install):

- `check-codexminimal.sh`: 0 FAIL, including claude target install smoke,
  phase-scoped validator checks, Claude hook smoke, and `claude plugin validate`
- `run-sample-evals.sh`: 10/10, 3/3, 2/2, 2/2, 4/4
- plugin install smoke in an isolated `CLAUDE_CONFIG_DIR`: installed
  `codexminimal@codexminimal`, 13 skills, 1 `TaskCompleted` hook

OpenCode adapter baseline, recorded on `2026-12-08` (OpenCode 2.4.1, global
install with both profiles):

- `opencode api get /api/plugin` shows `codexminimal.qa-gate` active
- `opencode api get /api/agent` shows `codexminimal-senior-qa`,
  `codexminimal-verifier`, `codexminimal-reviewer`
- `opencode api get /api/command` shows `codexminimal/qa`,
  `codexminimal/verify`, `codexminimal/idsd`
- project-scope install smoke: writes `.opencode/{skills,plugins,commands}`,
  leaves the global config untouched, and uninstalls cleanly
- `opencode-plugin` typechecks with `tsc --noEmit`
- end-to-end run on `opencode-go/deepseek-v4.1-flash`: a FAIL verdict denied
  `git commit -m hooktest` with the QA gate reason and created no commit; after
  switching the tracker to PASS, `git commit -m hookpass` succeeded

## Interpretation

- Re-run after any prompt or model change; all four commands must stay green.
- A new bypass pattern found in real work belongs here as a new golden case plus a validator fixture, keeping measurement local.
- bypass-rate above 0 in real work means the verdict block is being skipped at the workflow call site, not that the validator is wrong; fix the call site, then add the regression case here.
