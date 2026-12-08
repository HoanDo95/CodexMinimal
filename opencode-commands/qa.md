---
description: Run the CodexMinimal post-execution QA gate for the active phase
---

Read `docs/codexminimal/current-work.json` to find the active tracker and phase.

Read the ticket acceptance criteria and the working diff (or the PR diff if provided). Then:

1. Map every AC to the code that implements it; mark covered vs missing.
2. List affected flows and the edge cases most likely to break (negative, permission, concurrency, idempotency, contract, migration/env).
3. List test gaps explicitly.
4. Update the tracker's QA verdict block for the active phase with a machine-readable `<!-- codexminimal:qa {json} -->` block (verdict PASS / FAIL / BLOCKED, AC coverage, affected flows, edge cases, test gaps).
5. Run `python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "<phase>" --require-pass`.

Do not claim the phase done unless that command exits 0.
