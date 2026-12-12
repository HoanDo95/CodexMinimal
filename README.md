# CodexMinimal

[![CI](https://github.com/HoanDo95/CodexMinimal/actions/workflows/ci.yml/badge.svg)](https://github.com/HoanDo95/CodexMinimal/actions/workflows/ci.yml)

Minimal tool-agnostic harness layer for intent-driven software delivery.

CodexMinimal không cố trở thành một super-agent. Nó là lớp điều phối để giúp LLM làm việc có kiểm soát hơn:

- route request vào đúng workflow nhỏ nhất
- giữ durable rules, project memory và runtime state
- ép feature mới đi qua IDSD pipeline: intent, ADR, bounded spec, tasks, tests, implementation handoff, verification và report
- **Requirement Clarity Gate**: restate requirement, hỏi blocking questions, chỉ code khi intent được approve rõ ràng
- **Design Approval Gate**: chốt architecture decisions và approve trước khi tạo phase plan
- tách stack-specific workflow như `nestjs` và `rust` khỏi core
- ưu tiên index-first lookup để giảm context scan thừa
- chạy readiness, install smoke test và eval để tránh skill/profile hỏng âm thầm

## System Overview

```mermaid
flowchart TB
    U[User Query] --> R[task-router]

    R -->|repo setup| PI[project-init]
    PI --> IDX[project-indexer]

    R -->|new or unclear feature| IDSD[idsd-orchestrator]
    IDSD --> PLAN[repo-phase-orchestrator]
    PLAN --> EXEC[Codex CLI native execution]
    EXEC --> IDX

    R -->|bug / review / refactor| PROFILE[optional profile skill]
    PROFILE --> IDX

    IDX --> STATE[docs/ai + docs/codexminimal state]
```

## Layer Model

```mermaid
flowchart LR
    Core[Core Harness] --> Generic[generic profile]
    Core --> Nest[NestJS profile optional]
    Core --> Rust[Rust profile optional]
    Core --> Checks[readiness + evals]
    Core --> Adapter[tool adapter surface]

    Nest --> NS[nestjs tdd / bug / review / refactor]
    Rust --> RS[rust tdd / bug / review / refactor]
```

| Layer | Vai trò |
|---|---|
| `Core Harness` | route task, giữ rules, tạo intent evidence/plan/tracker, cập nhật index |
| `Profile Layer` | thêm rule và skill riêng cho stack như `nestjs` hoặc `rust` |
| `Execution Layer` | mặc định thực thi code bằng Codex CLI native execution; adapter khác chỉ dùng khi user hoặc repo policy chọn |

Core mặc định không assume repo là NestJS hay Rust. Active profile nên được ghi ở `docs/ai/stack-profile.md`.

## Core Skills

| Skill | Dùng để làm gì |
|---|---|
| `task-router` | phân loại request, chọn workflow, model/effort, context budget và safety gate |
| `idsd-orchestrator` | biến intent thành pipeline package: intent, ADR, bounded spec, tasks, tests, verification và report outline |
| `project-init` | bootstrap hoặc sync `AGENTS.md`, `docs/ai`, `docs/codexminimal` |
| `project-indexer` | tạo/cập nhật index để LLM không scan repo rộng |
| `repo-phase-orchestrator` | tạo phase plan, tracker và runtime state |
| `security-audit` | audit bảo mật read-only: auth, payments, secrets, injection, IDOR, deps |

IDSD có thêm quality-gate agent cards dùng có điều kiện:

| Agent card | Vai trò |
|---|---|
| `solution_challenger` | phản biện solution, option bị loại, counterargument và residual risk trước khi chốt ADR |
| `system_designer` | kiểm tra boundary API/data/auth/integration/async/migration/compatibility trước phase planning |
| `senior_qa` | biến acceptance criteria thành edge-case matrix, regression target và post-execution acceptance verdict |

Các card này không thay thế Codex CLI native execution; chúng làm plan và verification sắc hơn trước/sau khi execution chạy.

`check-codexminimal.sh` enforce skill entrypoint nhỏ: core skills tối đa 200 dòng, optional profile skills tối đa 120 dòng. Policy dài nên nằm trong `references/`. Ngược lại, project implementation plans và trackers không bị giới hạn dòng — càng chi tiết càng tốt.

## Main Flows

### Bootstrap Repo

```mermaid
flowchart LR
    A[task-router] --> B[project-init]
    B --> C[project-indexer]
```

Dùng khi repo chưa có `AGENTS.md`, `docs/ai`, `docs/codexminimal` hoặc các file này đã stale.

### New Feature

```mermaid
flowchart LR
    A[task-router] --> B[idsd-orchestrator]
    B --> C[repo-phase-orchestrator]
    C --> D[Codex CLI native execution]
    D --> E[verification]
    E --> F[project-indexer]
```

Dùng khi requirement mới, chưa rõ, hoặc thay đổi behavior. Mục tiêu là không để LLM code khi chưa có intent, solution critique nếu cần, system/API boundary nếu cần, ADR, bounded specification, task breakdown, QA evidence, test contract, verification evidence và phase boundary.

### Bug Fix

```mermaid
flowchart LR
    A[task-router] --> B{active profile?}
    B -->|nestjs| C[nestjs-bug-fixer]
    B -->|rust| D[rust-bug-fixer]
    B -->|generic| E[normal debug / execution path]
    C --> F[project-indexer]
    D --> F
    E --> F
```

Dùng khi đã có failing test, runtime error, compiler error, panic, regression hoặc behavior sai rõ ràng.

### Code Review

```mermaid
flowchart LR
    A[task-router] --> B{review surface}
    B -->|profile-aware review| C[nestjs-code-reviewer or rust-code-reviewer]
    B -->|independent adapter pass| D[external review adapter]
    D --> E[review evidence]
```

Dùng khi cần findings-only hoặc muốn thêm một lượt review độc lập trước khi merge/push.

### Refactor

```mermaid
flowchart LR
    A[task-router] --> B{active profile?}
    B -->|nestjs| C[nestjs-refactor-guardian]
    B -->|rust| D[rust-refactor-guardian]
    C --> E[project-indexer]
    D --> E
```

Dùng khi move/rename/split module, đổi folder structure hoặc chạm vào boundary dễ gây regression.

## Profiles

| Profile | Khi nào dùng | Skills |
|---|---|---|
| `generic` | default, không áp framework assumption | core skills |
| `nestjs` | repo NestJS hoặc user chọn NestJS | `nestjs-tdd-builder`, `nestjs-bug-fixer`, `nestjs-code-reviewer`, `nestjs-refactor-guardian` |
| `rust` | repo Rust hoặc user chọn Rust | `rust-tdd-builder`, `rust-bug-fixer`, `rust-code-reviewer`, `rust-refactor-guardian` |

Design rule:

- profile chỉ bật từ repo evidence rõ hoặc user chỉ định
- framework được phát hiện không tự động kích hoạt profile
- repo Fastify/Express/Rails/Laravel/Django/Go/etc. vẫn dùng `generic` nếu chưa có profile riêng
- stack-specific rules không nhồi vào generic `AGENTS.md`
- `nestjs` và `rust` có thể cài riêng hoặc cùng lúc

## Install

Skill-pack install:

```bash
git clone <your-repo-url>
cd CodexMinimal
bash check-codexminimal.sh
bash evals/run-sample-evals.sh
bash install.sh
```

Cài thêm profile:

```bash
CODEXMINIMAL_INSTALL_PROFILES=nestjs bash install.sh
CODEXMINIMAL_INSTALL_PROFILES=rust bash install.sh
CODEXMINIMAL_INSTALL_PROFILES=nestjs,rust bash install.sh
```

Cài cho OpenCode (`~/.config/opencode/skills`), Claude Code (`~/.claude/skills`, hoặc `$CLAUDE_CONFIG_DIR/skills`), hoặc cả ba tool:

```bash
bash install.sh --target opencode
bash install.sh --target claude
bash install.sh --target all
CODEXMINIMAL_INSTALL_PROFILES=nestjs,rust bash install.sh --target all
```

Target `opencode` cài thêm QA plugin (`~/.config/opencode/plugins/codexminimal`) và commands (`/codexminimal/qa`, `/codexminimal/verify`, `/codexminimal/idsd`), kèm 3 subagent read-only. Plugin chặn `git commit` khi phase chưa có QA verdict PASS.

Để giảm context và chỉ dùng một stack cho một repo, cài theo project scope:

```bash
CODEXMINIMAL_INSTALL_PROFILES=nestjs bash install.sh --target opencode --project /path/to/repo
```

Plugin cũng cài được như package OpenCode:

```bash
opencode plugin add github:HoanDo95/CodexMinimal#main::path:opencode-plugin
```

Chi tiết mapping Codex <-> OpenCode nằm ở [OpenCode Adapter](docs/opencode-adapter.md). Mapping sang Claude Code, gồm plugin marketplace và hook chặn task completion khi thiếu QA verdict, nằm ở [Claude Code Adapter](docs/claude-code-adapter.md).

Cài bằng Claude Code plugin, một lệnh (Claude Code 2.1.275+):

```bash
/plugin install codexminimal --marketplace HoanDo95/CodexMinimal
```

`install.sh`:

- mặc định chỉ cài core
- cài profile chỉ khi có `CODEXMINIMAL_INSTALL_PROFILES`
- không overwrite unmanaged skills nếu không có `CODEXMINIMAL_FORCE=1`
- chạy readiness check gọn trước khi install, trừ khi `CODEXMINIMAL_SKIP_READINESS=1`

## Plugin Packaging

CodexMinimal also ships local plugin manifests:

- `.codex-plugin/plugin.json` for Codex
- `.claude-plugin/plugin.json` plus `.claude-plugin/marketplace.json` for Claude Code
- `opencode-plugin/` for OpenCode, installed into `~/.config/opencode/plugins/codexminimal`

The plugin surfaces point at the same `skills/` directory and are meant for testing tool-level plugin discovery. Claude Code loads `hooks/hooks.json`; OpenCode loads the server plugin, which adds permission/context hooks, three subagents, and the `codexminimal/*` commands. Neither surface adds a mandatory always-call skill or depends on Superpowers or any single execution engine.

The intended plugin behavior is:

```text
natural prompt -> Codex plugin skill discovery -> task-router -> IDSD/index/profile flow
```

Skill-pack install remains available while plugin packaging is being dogfooded.

## Quick Start In Target Repo

Trong repo đích:

```bash
cd /path/to/your-target-repo
```

Prompt bootstrap:

```text
Use task-router for this repository bootstrap request, then continue the standard bootstrap flow.
```

Sau bootstrap, repo đích sẽ có:

- `AGENTS.md`
- `docs/ai/`
- `docs/ai/stack-profile.md`
- `docs/codexminimal/`

Prompt mẫu hằng ngày nằm ở [docs/cheat-sheet.md](docs/cheat-sheet.md).

Hướng dẫn dùng IDSD trace trong repo đích nằm ở [docs/idsd-usage-guide.md](docs/idsd-usage-guide.md).

## Runtime State

```mermaid
flowchart LR
    A[current-work.json] --- B[artifact-registry.json]
    B --- C[telemetry.json]
    C --- D[phase tracker]
```

Các file runtime giúp harness:

- biết artifact nào đang active
- phát hiện plan/tracker stale
- ghi lại phase handoff và verification outcome
- tạo nền để đo workflow có giảm exploration waste hay không

Log cải thiện nằm ở các surface khác nhau:

- `docs/codexminimal/telemetry.json`: runtime metrics, phase handoff, verification outcome
- `docs/ai/rule-registry.md` (`Promoted Feedback Rules`): lỗi lặp lại hoặc feedback đã được user xác nhận, ghi trực tiếp thành durable rule
- `docs/codexminimal/idsd-traces/<topic>/`: evidence đầy đủ cho một task thật
- `docs/ai/refactor-log.md`: lịch sử refactor khi dùng profile refactor

Chi tiết nằm ở [Harness State](docs/harness-state.md).

## Verification

```bash
bash check-codexminimal.sh
bash evals/run-sample-evals.sh
```

Readiness hiện kiểm tra:

- root files, scripts, JSON/schema
- skill frontmatter và required sections
- line budget cho core/profile skills
- helper scripts và template sync
- install smoke test cho `core`, `nestjs`, `rust`, `nestjs,rust`

## Execution And Tool Adapter Usage

CodexMinimal mặc định dùng Codex CLI native execution sau khi route, intent và phase/tracker đã rõ. Tool adapter là lớp mở rộng optional, không thay thế skill routing mặc định.

| Surface | Dùng để làm gì | Policy |
|---|---|---|
| `eval adapter` | LLM eval có schema, regression capture cho router/planner | opt-in; không chạy trong default readiness |
| `review adapter` | independent code-review pass cho diff/commit/branch | yêu cầu explicit approval khi có thể xuất dữ liệu ra ngoài |
| `diagnostic adapter` | debug môi trường, auth, model, runtime behavior | không chạy trong default readiness |

Adapter contract tối thiểu:

- input rõ: repo root, prompt/case, schema nếu có, policy xuất dữ liệu
- output rõ: JSON hoặc log có thể lưu làm evidence
- failure rõ: exit code, lỗi runtime, lỗi schema, hoặc lỗi policy
- không được làm skills core phụ thuộc vào một tool runtime cụ thể

## Status

`Current state: local-ready beta`

- core harness: ready for local use
- NestJS profile: bundled optional profile
- Rust profile: bundled optional profile
- readiness + sample evals: available
- real-repo dogfood and deeper token/context metrics: intentionally pending

## Documentation

- [Documentation Index](docs/README.md)
- [Setup](docs/setup.md)
- [CLI](docs/cli.md)
- [OpenCode Adapter](docs/opencode-adapter.md)
- [Claude Code Adapter](docs/claude-code-adapter.md)
- [Cheat Sheet](docs/cheat-sheet.md)
- [Lifecycle Playbook](docs/lifecycle-playbook.md)
- [Workflow Modes](docs/workflow-modes.md)
- [Architecture](docs/architecture.md)
- [Skills](docs/skills.md)
- [Profiles](docs/profiles.md)
- [Flows](docs/flows.md)
- [Artifacts](docs/artifacts.md)
- [Harness State](docs/harness-state.md)
- [Tool Adapter Playbook](docs/tool-adapter-playbook.md)
- [Review Policy](docs/review-policy.md)
- [Evals](docs/evals.md)
- [Dogfood](docs/dogfood/README.md)
- [Evidence](docs/evidence.md)
- [Benchmark](docs/benchmark.md)
- [Model Routing](docs/model-routing.md)
- [Model Compatibility](docs/model-compatibility.md)
- [Release Readiness](docs/release-readiness-plan.md)
