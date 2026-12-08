---
description: Validate the active phase QA verdict before committing or advancing
---

Read `docs/codexminimal/current-work.json`, then run:

```bash
python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "<phase>" --require-pass
```

Report the exit code and the exact missing fields when it fails. Do not tick the phase done or commit until it exits 0. If the user explicitly wants to bypass the commit gate, set `CODEXMINIMAL_SKIP_COMMIT_GATE=1` for that command only and say so.
