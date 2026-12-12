# OpenCode Adapter

CodexMinimal skills are tool-agnostic `SKILL.md` files. OpenCode discovers the
same files through its native `skill` tool, so no format conversion is needed.
The OpenCode adapter adds the pieces Claude Code proved valuable: lifecycle
hooks, subagents, and slash commands.

## Install

```bash
bash install.sh --target opencode   # skills + QA plugin + commands
bash install.sh --target all        # Codex + OpenCode + Claude Code
bash uninstall.sh --target opencode # remove from OpenCode only
```

`OPENCODE_HOME` overrides the OpenCode config home (default
`$HOME/.config/opencode`).

The install writes:

```text
$OPENCODE_HOME/skills/<name>/SKILL.md        routing, IDSD, planning, profiles
$OPENCODE_HOME/plugins/codexminimal/          QA gate plugin (auto-loaded)
$OPENCODE_HOME/commands/codexminimal/         6 operational commands
```

The 15-prompt lifecycle pack is optional to keep the command menu small:

```bash
CODEXMINIMAL_INSTALL_PROMPTS=1 bash install.sh --target opencode
```

Project-level skills are also possible by copying `skills/<name>/` into
`<repo>/.opencode/skills/<name>/`; the global install is the recommended
default.

### Project scope (smaller context)

Use project scope when a repository only needs one stack profile. It writes
`.opencode/{skills,plugins,commands}` inside the repository, leaves the global
config untouched, and keeps profile skills out of other projects:

```bash
bash install.sh --target opencode --project /path/to/repo
CODEXMINIMAL_INSTALL_PROFILES=nestjs bash install.sh --target opencode --project /path/to/repo
bash uninstall.sh --target opencode --project /path/to/repo
```

### Package install

The plugin is publish-ready as `codexminimal-opencode-plugin`. Install it from
the repository without publishing:

```bash
opencode plugin add github:HoanDo95/CodexMinimal#main::path:opencode-plugin
```

After `npm publish` in `opencode-plugin/`, use
`opencode plugin add codexminimal-opencode-plugin@latest`. Publishing requires
Anthropic-account credentials for npm; the repository installer remains the
supported local path.

## QA Gate

`plugins/codexminimal/src/index.ts` registers:

- a permission hook that denies product edits before the intent and design
  blocks are approved, denies `git commit` when the active phase tracker has no
  PASS post-execution QA verdict, or when `preflight_commit.py` finds stale
  runtime state or an unapproved protected-path change;
- a context hook that injects a short QA reminder into model requests while the
  active phase is not PASS;
- four subagents: `codexminimal-requirements-analyst`, `codexminimal-senior-qa`,
  `codexminimal-verifier`, `codexminimal-reviewer`, each read-only at the hook
  level.

The validator accepts a machine-readable
`<!-- codexminimal:qa {json} -->` block first and markdown verdict fields as a
fallback. `preflight_commit.py` is installed next to the validator through the
skill assets manifest.

The gate only activates when `docs/codexminimal/current-work.json` names a
tracker and a current phase, so unrelated repositories are never blocked. It
runs `python3` with
`skills/repo-phase-orchestrator/scripts/validate_qa_verdict.py --require-pass`.
Set `CODEXMINIMAL_PYTHON` to change the interpreter and
`CODEXMINIMAL_VALIDATOR` to point at a different validator. Set
`CODEXMINIMAL_SKIP_COMMIT_GATE=1` to bypass one commit intentionally.

## Commands

| Command | Purpose |
|---|---|
| `/codexminimal/clarify` | Restate a rough request, ask blocking questions, and get explicit approval |
| `/codexminimal/design` | Draft architecture decisions and get explicit design approval |
| `/codexminimal/lite` | Run the lite work package only when the deterministic rubric passes |
| `/codexminimal/qa` | Run the post-execution QA gate: ticket AC vs diff, affected flows, edge cases, verdict |
| `/codexminimal/verify` | Validate the active phase verdict before commit or advance |
| `/codexminimal/idsd` | Start an IDSD intent package for a feature |
| `/codexminimal/01-prd` … `/codexminimal/15-skill` | Lifecycle prompt pack; see [Lifecycle Playbook](lifecycle-playbook.md) |

## Subagents

| Agent | Use |
|---|---|
| `codexminimal-requirements-analyst` | Restate the request, ask blocking questions, and wait for approval |
| `codexminimal-security-auditor` | Read-only audit for auth, payments, secrets, injection, IDOR, uploads, dependencies, and rate limits |
| `codexminimal-senior-qa` | AC coverage, affected flows, error-prone edge cases, PASS/FAIL/BLOCKED |
| `codexminimal-verifier` | Run native checks, record command evidence, coverage and server-parity gaps |
| `codexminimal-reviewer` | Findings-only review with severity and file references |

Ask the primary agent to use one directly, for example: "Use
codexminimal-reviewer on the current diff."

## Concept Mapping

| CodexMinimal / Codex | OpenCode equivalent |
|---|---|
| `~/.codex/skills/<name>/SKILL.md` | `~/.config/opencode/skills/<name>/SKILL.md` (global) or `.opencode/skills/<name>/SKILL.md` (project) |
| Codex CLI native execution | `build` agent (primary, full tools) |
| Claude Code `TaskCompleted` / `PreToolUse` hooks | OpenCode permission and context hooks in `plugins/codexminimal` |
| Claude Code subagents | `codexminimal-*` subagents registered by the plugin |
| Claude Code slash commands | `~/.config/opencode/commands/codexminimal/*.md` |
| Read-only exploration step | `@explore` subagent |
| Multi-step delegated work | `@general` subagent |
| Planning without edits | `plan` agent (primary, restricted) |
| `AGENTS.md` repo rules | shared; OpenCode reads the same file |
| `.codex-plugin/plugin.json` | Codex-only; OpenCode uses `opencode-plugin/` instead |

## Workflow Notes

- `task-router` output stays the same. "Native tool execution" means Codex CLI
  in a Codex session, the OpenCode `build` agent in OpenCode, and a normal
  Claude Code session there.
- `project-init` bootstrap output (`AGENTS.md`, `docs/ai/`,
  `docs/codexminimal/`) is identical across tools.
- `repo-phase-orchestrator` handoff targets the selected tool's native
  execution; do not mix executors inside one phase unless the tracker records
  the switch.
- Skill frontmatter follows the OpenCode skill contract: `name` matches the
  directory, lowercase alphanumeric with single hyphens, `description` between
  1 and 1024 characters. `check-codexminimal.sh` enforces this.
- OpenCode global permissions are merged into agent permissions and can appear
  after the agent's own rules. The plugin re-checks reviewer and senior QA
  restrictions in the permission hook so the subagents stay read-only.
- Profile skills are shared: `tdd-builder`, `bug-fixer`, `code-reviewer`, and
  `refactor-guardian` read `references/nestjs/` or `references/rust/` from the
  active `docs/ai/stack-profile.md`, so there is no per-stack skill duplication.

## Not Supported

- OpenCode 2.4.1 has no task/todo completion hook, so the gate enforces commits
  and injects context rather than blocking a todo item. Revisit when OpenCode
  exposes a completion event.
- OpenCode TUI/GUI plugins are not shipped; CodexMinimal ships only a server
  plugin.
- `.codex-plugin/` is Codex-only and ignored by OpenCode.
