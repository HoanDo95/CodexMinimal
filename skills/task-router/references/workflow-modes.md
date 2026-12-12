# Workflow Modes

Select the mode from signals, not intuition. Missing or unknown signals default
to `full`.

## Lite

All must be true:

- estimated files ≤ 3
- modules ≤ 1
- acceptance criteria ≤ 3
- no API contract change
- no schema or migration
- no auth or permission change
- no new dependency
- no protected path
- no cross-module behavior
- reversible in one commit

Lite uses one file: `docs/codexminimal/lite/<topic>.md`, with intent, design, and
QA blocks. `current-work.json` records `workflowMode`, `modeReason`, and
`modeSignals`.

## Full

Use full when any signal is true, unknown, or above a limit. Full keeps the
complete IDSD package.

## Promotion

If scope grows, stop, switch `workflowMode` to `full`, create the missing
artifacts, and re-run the gates. Never silently continue in lite.
