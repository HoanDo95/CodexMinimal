# Workflow Modes

CodexMinimal has two delivery modes. The mode is **selected by signals**, not by
the agent's feeling. Missing or unknown signals default to `full`.

## Lite

Use `lite` only when all of these are true:

| Signal | Limit |
|---|---|
| Estimated files | ≤ 3 |
| Modules touched | ≤ 1 |
| Acceptance criteria | ≤ 3 |
| API contract change | no |
| Schema or migration | no |
| Auth or permission change | no |
| New dependency | no |
| Protected path | no |
| Cross-module behavior | no |
| Reversible in one commit | yes |

Lite artifacts:

```text
docs/codexminimal/lite/<topic>.md
```

The file contains three blocks:

- `codexminimal:intent`
- `codexminimal:design`
- `codexminimal:qa`

`current-work.json` points both `specPath` and `trackerPath` at this file, sets
`currentPhase` to `Phase 1`, and records:

```json
{
  "workflowMode": "lite",
  "modeReason": "one component, one AC, no schema/API/auth",
  "modeSignals": {
    "files": 2,
    "modules": 1,
    "acceptanceCriteria": 1,
    "touchesApi": false,
    "touchesSchema": false,
    "touchesAuth": false,
    "addsDependency": false,
    "touchesProtected": false
  }
}
```

Lite still requires intent approval, design approval, and a PASS QA verdict.

## Full

Use `full` when any signal is true, unknown, or above a limit. Full mode keeps
the complete IDSD package: bounded spec, decision ledger, phase plan, tracker,
QA evidence, review, and commit gate.

## Promotion

If scope grows during lite work, stop. Change `workflowMode` to `full`, create
the missing artifacts, and re-run the gates. Do not silently continue in lite.

## Enforcement

`scripts/validate_workflow_mode.py` rejects a lite work item when:

- `modeSignals` is missing or incomplete
- files > 3, modules > 1, or acceptance criteria > 3
- any risk flag is true
- `modeReason` is empty

The commit preflight runs the same validator. A lite work item that no longer
fits is blocked until it is promoted to full.
