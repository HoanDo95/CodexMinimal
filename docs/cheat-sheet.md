# CodexMinimal Cheat Sheet

8 prompt ngắn để dùng hằng ngày trong repo đích.

## 1. Bootstrap repo

```text
Use task-router for repository bootstrap, then continue with project-init in bootstrap mode and project-indexer in full mode to build docs/ai and runtime state.
```

## 2. Thêm feature mới

```text
Use CodexMinimal IDSD flow for this feature request. Start with task-router, route through idsd-orchestrator, capture intent, ADR, bounded spec, task breakdown, tests, implementation handoff, verification, and report outline, then continue to repo-phase-orchestrator.
```

## 3. Sửa bug

```text
Use task-router for this bug and continue with the smallest suitable bug-fix flow. If the active profile is nestjs and the bug is already well-bounded, you may use nestjs-bug-fixer directly.
```

```text
Use task-router for this bug and continue with the smallest suitable bug-fix flow. If the active profile is rust and the bug is already well-bounded, you may use rust-bug-fixer directly.
```

## 4. Review code hoặc diff

```text
Use task-router for this review request and continue with the smallest suitable review flow. If the active profile is nestjs and the request is code-review only, you may use nestjs-code-reviewer.
```

```text
Use task-router for this review request and continue with the smallest suitable review flow. If the active profile is rust and the request is code-review only, you may use rust-code-reviewer.
```

## 5. Refactor an toàn

```text
Use task-router for this refactor request, check protected-file and risk boundaries first, then continue with the safest refactor flow. If the active profile is nestjs and the refactor is structure-heavy, you may use nestjs-refactor-guardian.
```

```text
Use task-router for this refactor request, check protected-file and risk boundaries first, then continue with the safest refactor flow. If the active profile is rust and the refactor is structure-heavy, you may use rust-refactor-guardian.
```

## 6. Ghi nhận feedback từ user

```text
Record this as a durable user-confirmed rule in CodexMinimal. Write it directly into docs/ai/rule-registry.md under Promoted Feedback Rules.
```

## 7. Tạo trace để cải thiện CodexMinimal

```text
Start an IDSD trace for this task, keep runtime measurements in docs/codexminimal/telemetry.json, and use the trace results to improve CodexMinimal after verification.
```

## 8. Triển khai phase tiếp theo

Khi đã có phase plan và tracker:

```text
Continue CodexMinimal from the active tracker. Execute the next open phase only, update tracker/current-work/telemetry, run verification, and stop.
```

Token-saving version:

```text
Continue CodexMinimal next phase in compact mode.
```

Nếu muốn chỉ chạy preflight:

```text
Continue CodexMinimal Phase 0 only. Run baseline checks, update tracker/current-work/telemetry, and stop before implementation.
```

Nếu muốn chỉ định tracker cụ thể:

```text
Continue CodexMinimal from docs/codexminimal/trackers/<tracker-file>. Execute the next open phase only.
```

## Gợi ý dùng ngắn hơn

Nếu anh không muốn prompt dài, có thể dùng kiểu tự nhiên:

```text
Add feature X to this repository. Use CodexMinimal flow.
```

```text
Fix bug Y in this repository. Use CodexMinimal flow.
```

```text
Review this diff. Use CodexMinimal flow.
```

```text
Continue CodexMinimal next phase.
```

## Flow Nhớ Nhanh

- Bootstrap:
  `task-router -> project-init -> project-indexer`
- Generic feature:
  `task-router -> idsd-orchestrator -> repo-phase-orchestrator -> Codex CLI, OpenCode, or Claude Code native execution -> verification -> project-indexer`
- Phase execution:
  `active tracker -> next open phase -> verification -> tracker/current-work/telemetry update`
- NestJS feature:
  `task-router -> idsd-orchestrator -> repo-phase-orchestrator -> Codex CLI, OpenCode, or Claude Code native execution -> verification -> project-indexer`
- Rust feature:
  `task-router -> idsd-orchestrator -> repo-phase-orchestrator -> Codex CLI, OpenCode, or Claude Code native execution -> verification -> project-indexer`
- User-confirmed rules:
  `user feedback -> docs/ai/rule-registry.md (Promoted Feedback Rules)`
- Improvement evidence:
  `idsd-traces/<topic> + telemetry.json -> policy/eval improvement`

## QA Gate Nhớ Nhanh

- Lifecycle prompt pack:
  `/codexminimal/01-prd` … `/codexminimal/15-skill` (xem `docs/lifecycle-playbook.md`)
- Làm rõ requirement trước khi code:
  `/codexminimal/clarify` hoặc `python3 scripts/validate_intent_ready.py --repo .`
- Chốt design trước phase plan:
  `/codexminimal/design` hoặc `python3 scripts/validate_design_ready.py --repo .`
- Task nhỏ dùng lite mode:
  `/codexminimal/lite` + `python3 scripts/validate_workflow_mode.py --repo .`
- Ghi verdict máy đọc được trong tracker:
  `<!-- codexminimal:qa {json} -->` (xem `skills/repo-phase-orchestrator/assets/qa-verdict-block.md`)
- Validate phase:
  `python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "Phase 1" --require-pass`
- Preflight trước commit:
  `python3 scripts/preflight_commit.py --repo .`
- Bypass commit gate có chủ đích:
  `CODEXMINIMAL_SKIP_COMMIT_GATE=1`
- Approve protected path cho một commit:
  `CODEXMINIMAL_APPROVED_PATHS="secrets/app.env"`
