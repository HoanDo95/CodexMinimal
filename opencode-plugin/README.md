# CodexMinimal OpenCode Plugin

Server plugin for OpenCode V2 that adds the CodexMinimal QA gate:

- denies `git commit` while the active phase has no PASS post-execution QA verdict
- injects a short QA reminder into model context while the phase is not PASS
- registers three read-only subagents: `codexminimal-senior-qa`, `codexminimal-verifier`, `codexminimal-reviewer`
- pairs with the `codexminimal/qa`, `codexminimal/verify`, and `codexminimal/idsd` commands

The gate fails open when a repository has no `docs/codexminimal/current-work.json`,
so unrelated projects are never blocked.

## Install

Recommended: run the repository installer. It copies the plugin, commands, and
skills with ownership markers.

```bash
bash install.sh --target opencode                    # global config
bash install.sh --target opencode --project <repo>   # project scope only
```

The global install writes `~/.config/opencode/plugins/codexminimal`.
The project install writes `<repo>/.opencode/{skills,plugins,commands}` and
leaves the global config alone, which keeps profile skills scoped to the repo.

Manual package install:

```bash
opencode plugin add github:HoanDo95/CodexMinimal#main::path:opencode-plugin
# or, after publishing to npm:
opencode plugin add codexminimal-opencode-plugin@latest
```

Local directory install: copy this folder to `~/.config/opencode/plugins/codexminimal`.

## Requirements

- OpenCode V2 (`@opencode/plugin` 2.4.x)
- `python3` available on `PATH`
- the CodexMinimal `repo-phase-orchestrator` skill installed, or
  `CODEXMINIMAL_VALIDATOR` pointing at `validate_qa_verdict.py`

## Configuration

| Variable | Purpose |
|---|---|
| `CODEXMINIMAL_PYTHON` | Python interpreter (default `python3`) |
| `CODEXMINIMAL_VALIDATOR` | Absolute path to `validate_qa_verdict.py` |
| `CODEXMINIMAL_SKIP_COMMIT_GATE=1` | Bypass one commit intentionally |

Runtime state read by the gate:

```text
docs/codexminimal/current-work.json   trackerPath + currentPhase
```

## QA verdict contract

The phase tracker must contain a `QA verdict` section with:

- `Verdict: PASS | FAIL | BLOCKED`
- AC coverage (ticket AC vs code)
- affected flows
- error-prone edge cases
- test gaps

Validate manually:

```bash
python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "Phase 1" --require-pass
```

## Development

```bash
npm install
npm run typecheck
```

## Limitations

- OpenCode 2.4.1 has no task/todo completion hook, so the gate enforces commits
  and injects context rather than blocking a todo item.
- Agent permissions are merged with global permissions; the plugin re-checks
  read-only restrictions in the permission hook so reviewer and senior QA stay
  read-only.
