# Dogfood Protocol

Dogfood runs prove CodexMinimal on real repositories, not only on bundled
fixtures. They are the evidence the release-readiness plan asks for.

## Required Coverage

Keep at least one completed run for each active profile:

| Stack | Required evidence |
|---|---|
| generic | `project-init` through one delivered phase |
| nestjs | bootstrap through one feature with tests |
| rust | bootstrap through one feature with tests |

## Per-Run Protocol

1. Start from a clean clone or branch.
2. Run the full route: `task-router -> idsd-orchestrator -> repo-phase-orchestrator -> native execution`.
3. Record every phase verdict with the machine referee:

   ```bash
   python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "<phase>" --require-pass
   ```

4. Record the outcome in a new file from `template.md`.
5. Add the run to the table below.

## Metrics

| Metric | Meaning | Target |
|---|---|---|
| Bypass | phases ticked done while the referee exits non-zero | 0 |
| Rework | FAIL/BLOCKED verdicts that required a fix pass | recorded, not penalized |
| Phase duration | wall-clock per phase | recorded |
| Token/phase | from the runtime usage report when available | recorded |
| Scope drift | phases that changed intent without a tracker entry | 0 |

## Runs

| Date | Repository | Stack | Phases | Bypass | Result | Evidence |
|---|---|---|---|---|---|---|
| 2026-12-08 | generic temp repo | generic / OpenCode | 1 | 0 | PASS | [run](2026-12-design-gate.md) |
| 2026-12-08 | generic temp repo | generic / OpenCode | 1 | 0 | PASS | [run](2026-12-intent-gate.md) |
| 2026-12-08 | generic temp repo | generic / OpenCode | 1 | 0 | PASS | [run](2026-12-opencode-qa-gate.md) |
| pending | NestJS target | nestjs | - | - | pending | - |
| pending | Rust target | rust | - | - | pending | - |

## Rules

- Do not edit a run file to remove a failure; add a follow-up note instead.
- A bypass is a harness bug even when the final commit was fine.
- Real-repo runs may be private; record the repository identity at the level the
  owner allows (name, anonymized, or internal ID).
