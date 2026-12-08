# Tool Adapter Playbook

Use native tool execution (Codex CLI or OpenCode build agent) by default after CodexMinimal has selected the route and bounded the phase. Use other tool adapters when they add deterministic evidence, independent review, diagnostics, or a repository-selected execution runtime.

Do not replace skill routing with adapter calls by default.

## Use Skill Workflow First

Use CodexMinimal skills for normal interactive work:

- `task-router` for routing, safety gates, model and effort selection
- `idsd-orchestrator` for new or unclear feature requests
- `project-init` for repository bootstrap or rule/profile sync
- `project-indexer` after code, structure, or index changes
- profile skills only when the active stack profile allows them

## Review Adapter

Use a review adapter when a diff needs an independent code-review pass.

The adapter may target unstaged changes, staged changes, a branch diff, a commit, or a pull request.

Best fit:

- before pushing a non-trivial local diff
- after broad refactors
- before merging profile or router changes
- when the user explicitly asks for an external review pass

Do not use it as the only verification. Run deterministic checks first.
For private or unpublished diffs, treat the adapter as a possible external data export and require explicit approval or an approved local policy before running it.
See `docs/review-policy.md` for guarded usage.

## Diagnostic Adapter

Use environment diagnostics when setup, auth, model, or local runtime behavior is unclear.

Keep diagnostic output redacted when sharing logs.

## Eval Adapter

Use non-interactive eval execution only when the workflow has a stable schema.

Minimum contract:

- input: cases, repo root, runtime selector, optional output schema
- output: machine-readable results and captured evidence
- failure: unavailable runtime, policy denial, schema mismatch, or grader failure
- policy: opt-in only

Best fit:

- future eval automation
- router, IDSD, or planner regression capture
- machine-readable workflow experiments

Do not wire skills to a specific eval adapter until the exact runtime contract has been verified in a separate integration pass.

## Native Execution And Execution Adapters

Use native tool execution after IDSD and phase planning have created bounded work:

```text
Intent -> ADR -> bounded spec -> tasks -> tests -> phase plan -> native tool execution -> verification evidence -> report
```

Another execution adapter can replace native execution only when the user, repository policy, CI environment, or security boundary requires it.

The execution step must report what it changed, how it verified the change, and where evidence was stored.

## OpenCode Execution Adapter

OpenCode is a supported execution adapter. It uses the same `SKILL.md` files and
adds native lifecycle hooks, subagents, and slash commands:

```bash
bash install.sh --target opencode   # skills + QA plugin + commands
bash install.sh --target all        # Codex + OpenCode + Claude Code
```

Mapping:

- skill discovery: OpenCode loads the same `SKILL.md` files through its native `skill` tool; no format conversion needed
- native execution: OpenCode `build` agent (primary) instead of Codex CLI; `@general` / `@explore` subagents for multi-step work and read-only exploration
- QA enforcement: `~/.config/opencode/plugins/codexminimal` denies `git commit` without a PASS verdict and injects a QA reminder into model context
- subagents: `codexminimal-senior-qa`, `codexminimal-verifier`, `codexminimal-reviewer` registered by the plugin
- commands: `/codexminimal/qa`, `/codexminimal/verify`, `/codexminimal/idsd`
- repo rules: `AGENTS.md` is shared; OpenCode reads the same file
- `.codex-plugin/plugin.json` is Codex-only and ignored by OpenCode

See [OpenCode Adapter](opencode-adapter.md) for the full mapping.

## Claude Code Execution Adapter

Claude Code is a supported execution adapter. It reads the same `SKILL.md`
files and `AGENTS.md`, and adds a plugin-level `TaskCompleted` hook that
blocks completion until the active phase tracker has a PASS QA verdict.

```bash
bash install.sh --target claude     # $CLAUDE_CONFIG_DIR/skills or ~/.claude/skills
bash install.sh --target all        # Codex + OpenCode + Claude Code
claude plugin marketplace add /path/to/CodexMinimal
claude plugin install codexminimal@codexminimal
```

Mapping:

- skill discovery: `~/.claude/skills/` or `.claude/skills/`; plugin skills are namespaced as `/codexminimal:<skill>`
- native execution: a normal Claude Code session
- repo rules: `AGENTS.md` is read natively from v2.1.277 when no `CLAUDE.md` exists; otherwise import it with `@AGENTS.md`
- QA enforcement: `hooks/hooks.json` registers `TaskCompleted`; the hook fails open outside CodexMinimal repositories
- `.codex-plugin/plugin.json` is Codex-only and ignored by Claude Code

See [Claude Code Adapter](claude-code-adapter.md) for version requirements and
the full mapping.
