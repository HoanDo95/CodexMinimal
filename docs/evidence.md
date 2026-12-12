# Evidence

CodexMinimal has three evidence surfaces. Use the smallest one that answers the
question; do not duplicate the same result in all three.

| Surface | Question it answers | Location |
|---|---|---|
| Runtime telemetry | What happened in this repository and phase? | `docs/codexminimal/telemetry.json` |
| Dogfood | Did the harness survive a real repository? | `docs/dogfood/` |
| Benchmark | Is the local harness still fast and green? | `docs/benchmark.md`, `docs/benchmark-qa-gate.md` |

## Runtime Telemetry

Record sessions, phase events, verification outcomes, budget raises, and broad
scans. Summarize with:

```bash
python3 scripts/report_telemetry.py --repo . --json
```

Use this for per-repository behavior. It is not a substitute for a real-repo
trial.

## Dogfood

Use the protocol in `docs/dogfood/README.md`. A run is credible only when it
includes:

- the route from intake to delivery
- every phase verdict and referee exit code
- bypass/rework counts
- failures found and harness changes proposed

## Benchmark

- `docs/benchmark.md`: local readiness and helper timing
- `docs/benchmark-qa-gate.md`: QA gate baseline and hook behavior

Re-run after prompt, hook, or model changes. A regression here invalidates
comparisons elsewhere.

## Usage Measurement

To decide whether a skill or gate is redundant, measure before deleting:

- which skills are invoked in real sessions
- which gates fire and which are bypassed
- which artifacts are actually read
- how often lite mode is used and promoted to full

Keep the measurement local; do not add a new always-on subsystem just to count
usage. A skill that never fires across two or three real projects is a candidate
to merge or remove.

## Rules

- Keep one canonical home per evidence type.
- Do not edit a dogfood run to remove a failure; add a follow-up note.
- A bypass is a harness bug even when the final commit was fine.
- Prefer machine output (`--json`) when another script will consume it.

Related: [Harness State](harness-state.md), [Evals](evals.md), [Benchmark](benchmark.md), [QA Gate Benchmark](benchmark-qa-gate.md).
