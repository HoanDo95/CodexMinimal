# QA Verdict Block

Write this block inside the active phase section of the tracker. The validator
reads the JSON block first and falls back to markdown fields only when the block
is absent.

```md
### QA verdict

<!-- codexminimal:qa
{
  "verdict": "PASS",
  "ac_coverage": {
    "covered": 3,
    "total": 3,
    "missing": []
  },
  "affected_flows": ["checkout", "refund"],
  "edge_cases": [
    "concurrent refund",
    "empty cart",
    "permission denied"
  ],
  "test_gaps": [],
  "required_changes": []
}
-->
```

Rules:

- `verdict`: `PASS`, `FAIL`, or `BLOCKED`.
- `PASS` requires `covered == total`, an empty `missing`, and empty `test_gaps`.
- `FAIL` and `BLOCKED` require at least one item in `required_changes`.
- Keep the block in the phase section so `--phase "Phase 2"` can isolate it.
- List real edge cases; do not use a placeholder.
