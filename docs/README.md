# Documentation Index

Start here, then open only the page that matches the task.

## Canonical Pages

| Topic | Canonical page | Notes |
|---|---|---|
| Entry workflow and routing | `../README.md` | User-first overview and install |
| Unified commands | [CLI](cli.md) | `init`, `verify`, `doctor`, `report` |
| IDSD concept | [IDSD](idsd.md) | Pipeline, clarity gate, agent cards |
| IDSD operation | [IDSD Usage Guide](idsd-usage-guide.md) | Target-repository walkthrough |
| Runtime state | [Harness State](harness-state.md) | `current-work.json`, registry, telemetry |
| Artifacts | [Artifacts](artifacts.md) | Intent, plan, tracker, QA block |
| QA gate | [QA Gate Benchmark](benchmark-qa-gate.md) | Machine referee, hooks, baseline |
| Lifecycle prompts | [Lifecycle Playbook](lifecycle-playbook.md) | 15 stage commands mapped to gates |
| Workflow modes | [Workflow Modes](workflow-modes.md) | Lite vs full selection rubric |
| Review policy | [Review Policy](review-policy.md) | External review guardrails |
| Action risk | [Action Risk](action-risk.md) | Low/medium/high/critical decisions |
| Evals | [Evals](evals.md) | Golden cases and CI checks |
| Dogfood | [Dogfood](dogfood/README.md) | Real-repository evidence protocol |
| Evidence | [Evidence](evidence.md) | Telemetry, dogfood, benchmark, usage measurement |
| Release | [Release Readiness](release-readiness-plan.md) | Remaining validation work |
| Codex adapter | `../.codex-plugin/plugin.json` | Manifest and skills surface |
| OpenCode adapter | [OpenCode Adapter](opencode-adapter.md) | Plugin, hooks, agents, commands |
| Claude Code adapter | [Claude Code Adapter](claude-code-adapter.md) | Plugin, hooks, version requirements |

## Supporting Pages

- [Profiles](profiles.md): stack profile boundary
- [Skills](skills.md): skill layout and size budgets
- [Flows](flows.md): workflow chains
- [Setup](setup.md): install targets and environment
- [Tool Adapter Playbook](tool-adapter-playbook.md): adapter selection and handoff
- [Model Routing](model-routing.md): tier-based routing
- [Model Compatibility](model-compatibility.md): adapter/runtime compatibility
- [Context Budget](context-budget.md) and [Compact Mode](compact-mode.md): session budget
- [Indexing](indexing.md): index-first navigation
- [Rule Registry](rule-registry.md): durable repository rules
- [OpenCode Adapter](opencode-adapter.md) and [Claude Code Adapter](claude-code-adapter.md)
- [Cheat Sheet](cheat-sheet.md): short command and flow reference
- [Benchmark](benchmark.md): local harness measurements
- [IDSD Architecture Report](idsd-architecture-report.html): HTML overview

## Staleness Rule

When a page conflicts with code, trust the code and update the page in the same
change. Do not keep a second copy of the same procedure in another page; link to
the canonical page instead.
