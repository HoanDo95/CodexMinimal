# Claude Code Adapter

CodexMinimal skills are tool-agnostic `SKILL.md` files. Claude Code discovers
the same files in `~/.claude/skills/` (personal) or `.claude/skills/` (project),
so no format conversion is needed. This page maps Codex/OpenCode concepts to
Claude Code and documents the one capability Claude Code adds: a hook that
keeps a task open until the active phase has a PASS QA verdict.

## Install

The plugin is the recommended Claude Code install because it also registers
the QA hooks. Personal skill install is for routing-only setups.

```bash
bash install.sh --target claude    # $CLAUDE_CONFIG_DIR/skills or ~/.claude/skills
bash install.sh --target all       # Codex + OpenCode + Claude Code
```

`CLAUDE_HOME` overrides the Claude Code home. When it is unset,
`CLAUDE_CONFIG_DIR` is honored, then `$HOME/.claude`.

Project-level install works by copying `skills/<name>/` into
`<repo>/.claude/skills/<name>/`. Personal install is the recommended default.

## Plugin Install (enables the QA gate hook)

The repository root is a Claude Code plugin and marketplace:

```bash
claude plugin validate .
claude plugin marketplace add /path/to/CodexMinimal
claude plugin install codexminimal@codexminimal
```

One-step install (Claude Code 2.1.275+):

```text
/plugin install codexminimal --marketplace <owner>/CodexMinimal
```

Plugin skills are namespaced: `/codexminimal:task-router`,
`/codexminimal:idsd-orchestrator`, and so on. A personal install keeps the
short names (`/task-router`).

The plugin loads `hooks/hooks.json`, which registers three gates:

- `PreToolUse` on `Edit|Write` runs `scripts/claude/intent_gate_hook.py` and
  denies product edits until the intent and design blocks are approved.
  Documentation paths stay editable so the agent can record the contracts.
- `TaskCompleted` runs the intent gate and `scripts/validate_qa_verdict.py
  --require-pass`, keeping the task open when either gate fails.
- `PreToolUse` on `Bash` runs `scripts/preflight_commit.py` for runtime-state and
  protected-path checks, then `scripts/claude/commit_gate_hook.py` denies a
  `git commit` when the intent or design is unapproved or the current phase has
  no PASS verdict.

Both fail open when a repository has no CodexMinimal runtime state, so
unrelated work is never blocked. `CODEXMINIMAL_SKIP_COMMIT_GATE=1` bypasses the
commit gate intentionally.

Phase scoping: the hooks validate the section named by `currentPhase`, or the
`Phase N` in the task subject when present. A PASS from Phase 1 cannot satisfy
Phase 2.

## Subagents

The plugin ships four agents under `agents/`:

| Agent | Use |
|---|---|
| `codexminimal-requirements-analyst` | Restate the request, ask blocking questions, wait for approval |
| `codexminimal-security-auditor` | Read-only security audit with severity and file references |
| `codexminimal-senior-qa` | AC coverage, affected flows, edge cases, verdict |
| `codexminimal-verifier` | Run checks and report command evidence and gaps |
| `codexminimal-reviewer` | Findings-only review with severity and file references |

Ask the primary agent to use one directly, for example: "Use
codexminimal-requirements-analyst on this request."

## Concept Mapping

| CodexMinimal / Codex | Claude Code equivalent |
|---|---|
| `~/.codex/skills/<name>/SKILL.md` | `~/.claude/skills/<name>/SKILL.md` (personal) or `.claude/skills/<name>/SKILL.md` (project) |
| Codex CLI native execution | a normal Claude Code session |
| Read-only exploration | built-in `Explore` subagent |
| Multi-step delegated work | built-in `general-purpose` subagent |
| Planning without edits | plan mode / built-in `Plan` subagent |
| `AGENTS.md` repo rules | shared; Claude Code reads `AGENTS.md` natively since v2.1.277 |
| `.codex-plugin/plugin.json` | `.claude-plugin/plugin.json` |
| QA verdict validator | `TaskCompleted` hook in `hooks/hooks.json` |
| `skills/repo-phase-orchestrator/SKILL.md` | same file, installed or plugin-scoped |

## Workflow Notes

- `task-router` output is unchanged. "Native tool execution" means Codex CLI
  in a Codex session, the OpenCode `build` agent in OpenCode, and a normal
  Claude Code session here.
- `project-init` bootstrap output (`AGENTS.md`, `docs/ai/`,
  `docs/codexminimal/`) is identical across tools.
- `repo-phase-orchestrator` handoff targets the selected tool's native
  execution; do not mix executors inside one phase unless the tracker records
  the switch.
- Skill frontmatter keeps `name` matching the directory, lowercase
  alphanumeric with single hyphens, and `description` within 1,536 characters
  of combined listing text.

## AGENTS.md Precedence

Claude Code reads `AGENTS.md` only when the working directory and its parents
have no `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md`. If a repository
has one of those, add an import instead of copying rules:

```markdown
@AGENTS.md
```

`CLAUDE.local.md` counts, so a personal file alone stops `AGENTS.md` from being
read under the default `claude-md-or-agents-md` setting. Both files can be
loaded together by setting Project instructions to `claude-md-and-agents-md`.

## Version Notes

| Capability | Minimum version |
|---|---|
| Plugin install, `claude plugin validate`, `TaskCompleted` hook | v2.1.197 (verified locally) |
| `AGENTS.md` read natively | v2.1.277 |
| Commit-time `verify` skill hint | v2.1.286 |
| `agent_id` in `TaskCompleted` input | v2.1.290 |

Check with `claude --version`. The adapter was verified locally on Claude Code
**2.1.339** (native install); the minimum column reflects when each capability
first appeared. On older builds, import `AGENTS.md` from `CLAUDE.md` and keep
the hook; plugin-level QA enforcement still works.

## Not Supported Yet

- Claude Code subagents generated from IDSD agent cards (`~/.claude/agents/`)
  are planned but not shipped.
- Cloud and Cowork sessions do not read personal `~/.claude/skills/`; use the
  plugin or commit project skills.
- `.codex-plugin/` is Codex-only and ignored by Claude Code.
