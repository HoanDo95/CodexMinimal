# Lifecycle Playbook

Fifteen stage prompts, mapped onto CodexMinimal's gates. The prompts produce
artifacts; the gates decide whether the work may advance. A prompt alone never
overrides an unapproved intent or design.

In OpenCode, each prompt is a command under `/codexminimal/`. Install the
optional pack with `CODEXMINIMAL_INSTALL_PROMPTS=1 bash install.sh --target opencode`.

```text
/codexminimal/01-prd billing refunds
/codexminimal/03-ultra-plan refund flow
/codexminimal/09-security-audit auth and payments
```

| # | Stage | Command | Gate or artifact |
|---|---|---|---|
| 01 | PRD | `/codexminimal/01-prd` | `codexminimal:intent`, clarity gate |
| 02 | Repo instructions | `/codexminimal/02-claude-md` | `AGENTS.md`, `project-init` |
| 03 | Ultra Plan | `/codexminimal/03-ultra-plan` | `codexminimal:design`, design gate |
| 04 | Spec | `/codexminimal/04-spec` | bounded specification, acceptance evidence |
| 05 | UI/UX brief | `/codexminimal/05-ui-brief` | design brief; stack-specific |
| 06 | Implementation plan | `/codexminimal/06-implementation-plan` | `repo-phase-orchestrator` tracker |
| 07 | MCP server | `/codexminimal/07-mcp-server` | integration; secrets via env |
| 08 | Database | `/codexminimal/08-database` | migration + rollback evidence |
| 09 | Security audit | `/codexminimal/09-security-audit` | `security-audit` skill, read-only |
| 10 | Debug | `/codexminimal/10-debug` | `bug-fixer` |
| 11 | E2E test | `/codexminimal/11-e2e-test` | test evidence; stack-specific |
| 12 | Dead code | `/codexminimal/12-dead-code` | refactor guardian evidence |
| 13 | Commit | `/codexminimal/13-commit` | commit gate, preflight |
| 14 | Hooks | `/codexminimal/14-hooks` | extend existing hooks; no duplicates |
| 15 | Skill | `/codexminimal/15-skill` | skill authoring |

## Ordering Rules

1. `01` and `02` produce context, not permission to code.
2. `03` must end with an approved `codexminimal:design` block before `06`.
3. `04` is the behavior source of truth; changing it requires approval.
4. `05`, `07`, `08`, `11` are stack-specific; use them only when the stack
   profile and repository conventions allow it.
5. `09` and `10` are read-only investigations unless the user asks for fixes.
6. `13` is enforced by the commit gate; the prompt cannot bypass it.
7. `14` extends the existing intent/design/QA/preflight hooks; never replace
   them with a second hook set.
8. `15` is for repeated tasks only, not one-off requests.
9. Small work that passes the lite rubric may use `/codexminimal/lite`; unknown
   signals default to full.

## What These Prompts Do Not Do

- They do not approve intent or design.
- They do not replace the QA verdict, preflight, or protected-file checks.
- They do not make a stack-specific command safe for every repository.

Use the prompt to get a better artifact; use the gate to decide whether the
artifact is good enough to proceed.
