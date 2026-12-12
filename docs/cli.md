# CodexMinimal CLI

`scripts/codexminimal.py` is the unified entrypoint for the operations that used
to require separate scripts. It uses only the Python standard library and the
repository's existing helpers.

```bash
python3 scripts/codexminimal.py <command> [options]
```

## Commands

| Command | Purpose |
|---|---|
| `init` | Bootstrap `AGENTS.md`, `docs/ai/`, and `docs/codexminimal/` in a repository |
| `verify` | Validate the context map, runtime state, and active phase QA verdict |
| `doctor` | Report version alignment, runtime files, and adapter installs |
| `report` | Summarize telemetry and tracker verdicts |
| `version` | Print the harness version |

## Examples

Bootstrap a repository:

```bash
python3 scripts/codexminimal.py init --repo /path/to/repo
python3 scripts/codexminimal.py init --repo /path/to/repo --stack nestjs
```

`init` creates missing files only; it never overwrites an existing `AGENTS.md`.
Use the `project-init` skill afterward for repository-specific detection, rules,
and protected paths.

Verify before advancing a phase:

```bash
python3 scripts/codexminimal.py verify --repo /path/to/repo
python3 scripts/codexminimal.py verify --repo /path/to/repo --phase "Phase 2"
```

`verify` runs:

1. `validate_context_map.py` when `docs/ai/context-map.json` exists
2. `validate_harness_runtime.py` when runtime state exists
3. `validate_intent_ready.py` for the active intent contract
4. `validate_design_ready.py` for the active decision ledger
5. `validate_workflow_mode.py` for lite/full mode consistency
6. `validate_qa_verdict.py --require-pass` when a tracker and phase are active

Exit code is non-zero when any check fails.

Health report:

```bash
python3 scripts/codexminimal.py doctor --repo /path/to/repo
```

Telemetry:

```bash
python3 scripts/codexminimal.py report --repo /path/to/repo
python3 scripts/codexminimal.py report --repo /path/to/repo --json
```

## Cross-Platform Notes

- The CLI runs on Windows, macOS, and Linux with Python 3.10+.
- The shell installers (`install.sh`, `uninstall.sh`) require Bash; on Windows
  use WSL or Git Bash.
- Claude Code hooks invoke `python3` directly. On Windows, ensure a `python3`
  command exists or run Claude Code inside WSL.
- The OpenCode plugin uses `py` on Windows and `python3` elsewhere; override
  with `CODEXMINIMAL_PYTHON` when needed.
