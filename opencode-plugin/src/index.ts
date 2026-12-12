import { existsSync, readFileSync } from "node:fs"
import { homedir } from "node:os"
import { isAbsolute, dirname, join } from "node:path"
import { spawnSync } from "node:child_process"
import { Plugin } from "@opencode/plugin"

type QaStatus =
  | { active: false }
  | { active: true; pass: boolean; phase: string; detail: string; degraded?: boolean }

const COMMIT_RE = /\bgit\b[^\n;&|]*\bcommit\b/
const WRITE_RE = /(\s|^)(>>?|tee\b|sed\s+-i\b|perl\s+-pi\b|cp\b|mv\b|rm\b|touch\b|mkdir\b|chmod\b|chown\b)|\bgit\s+(apply|checkout\s+--|reset\s+--hard)\b|\b(npm|pnpm|yarn|bun)\s+(install|add|remove)\b|\bcargo\s+(add|remove)\b|\bpip\s+install\b|\bgo\s+get\b|\bpatch\b/
const PYTHON = process.env.CODEXMINIMAL_PYTHON ?? (process.platform === "win32" ? "py" : "python3")

function findRuntimeDir(start: string): string | undefined {
  let current = start
  for (;;) {
    if (existsSync(join(current, "docs", "codexminimal", "current-work.json"))) return current
    const parent = join(current, "..")
    if (parent === current) return undefined
    current = parent
  }
}

function readJson(path: string): Record<string, unknown> | undefined {
  try {
    const value = JSON.parse(readFileSync(path, "utf8"))
    return value && typeof value === "object" ? (value as Record<string, unknown>) : undefined
  } catch {
    return undefined
  }
}

function findValidator(root: string): string | undefined {
  const configured = process.env.CODEXMINIMAL_VALIDATOR
  const candidates = [
    configured,
    join(homedir(), ".config", "opencode", "skills", "repo-phase-orchestrator", "scripts", "validate_qa_verdict.py"),
    join(homedir(), ".codex", "skills", "repo-phase-orchestrator", "scripts", "validate_qa_verdict.py"),
    join(root, "scripts", "validate_qa_verdict.py"),
  ]
  return candidates.find((candidate) => candidate && existsSync(candidate))
}

function findPreflight(root: string): string | undefined {
  const configured = process.env.CODEXMINIMAL_PREFLIGHT
  const validator = findValidator(root)
  const candidates = [
    configured,
    validator ? join(dirname(validator), "preflight_commit.py") : undefined,
    join(root, "scripts", "preflight_commit.py"),
  ]
  return candidates.find((candidate) => candidate && existsSync(candidate))
}

function preflight(root: string): { ok: boolean; detail: string } {
  const script = findPreflight(root)
  if (!script) return { ok: true, detail: "preflight not installed" }
  const result = spawnSync(PYTHON, [script, "--repo", root], { encoding: "utf8", timeout: 10_000 })
  if (result.error) return { ok: true, detail: `preflight could not run: ${result.error.message}` }
  return { ok: result.status === 0, detail: (result.stdout || result.stderr || "").trim() }
}

function findIntentValidator(root: string): string | undefined {
  const configured = process.env.CODEXMINIMAL_INTENT_VALIDATOR
  const validator = findValidator(root)
  const candidates = [
    configured,
    validator ? join(dirname(validator), "validate_intent_ready.py") : undefined,
    join(root, "scripts", "validate_intent_ready.py"),
  ]
  return candidates.find((candidate) => candidate && existsSync(candidate))
}

function intentReady(root: string): { ok: boolean; detail: string } {
  const script = findIntentValidator(root)
  if (!script) return { ok: true, detail: "intent validator not installed" }
  const result = spawnSync(PYTHON, [script, "--repo", root], { encoding: "utf8", timeout: 10_000 })
  if (result.error) return { ok: true, detail: `intent validator could not run: ${result.error.message}` }
  return { ok: result.status === 0, detail: (result.stdout || result.stderr || "").trim() }
}

function findDesignValidator(root: string): string | undefined {
  const configured = process.env.CODEXMINIMAL_DESIGN_VALIDATOR
  const validator = findValidator(root)
  const candidates = [
    configured,
    validator ? join(dirname(validator), "validate_design_ready.py") : undefined,
    join(root, "scripts", "validate_design_ready.py"),
  ]
  return candidates.find((candidate) => candidate && existsSync(candidate))
}

function designReady(root: string): { ok: boolean; detail: string } {
  const script = findDesignValidator(root)
  if (!script) return { ok: true, detail: "design validator not installed" }
  const result = spawnSync(PYTHON, [script, "--repo", root], { encoding: "utf8", timeout: 10_000 })
  if (result.error) return { ok: true, detail: `design validator could not run: ${result.error.message}` }
  return { ok: result.status === 0, detail: (result.stdout || result.stderr || "").trim() }
}

const REQUIREMENTS_ANALYST_SYSTEM = `You are the CodexMinimal Requirements Analyst.
Restate the request in 3-5 bullets, list at most 5 blocking questions (each with
why it matters and the default assumption), and state assumptions and non-goals.
Write the codexminimal:intent block with status draft or clarified. Do not edit
product code, create a phase plan, or run implementation commands. Stop and ask
the user to approve, correct, or accept the defaults. Silence is not approval.`

export function qaStatus(directory: string): QaStatus {
  const root = findRuntimeDir(directory)
  if (!root) return { active: false }

  const state = readJson(join(root, "docs", "codexminimal", "current-work.json"))
  if (!state) return { active: false }

  const tracker = typeof state.trackerPath === "string" ? state.trackerPath.trim() : ""
  const phase = typeof state.currentPhase === "string" ? state.currentPhase.trim() : ""
  if (!tracker || !phase) return { active: false }

  const trackerPath = isAbsolute(tracker) ? tracker : join(root, tracker)
  if (!existsSync(trackerPath)) return { active: false }

  const validator = findValidator(root)
  if (!validator) {
    return {
      active: true,
      pass: true,
      phase,
      detail: "QA validator not found; gate is degraded",
      degraded: true,
    }
  }

  const result = spawnSync(
    PYTHON,
    [validator, "--tracker", trackerPath, "--phase", phase, "--require-pass"],
    { encoding: "utf8", timeout: 5_000 },
  )

  if (result.error) {
    return {
      active: true,
      pass: true,
      phase,
      detail: `QA validator could not run: ${result.error.message}`,
      degraded: true,
    }
  }

  return {
    active: true,
    pass: result.status === 0,
    phase,
    detail: (result.stdout || result.stderr || "").trim(),
  }
}

const SECURITY_AUDITOR_SYSTEM = `You are the CodexMinimal Security Auditor.

Map trust boundaries first: public routes, auth, admin routes, background jobs,
uploads, and third-party callbacks. Check secrets, injection, authz/IDOR, input
and upload validation, multi-tenant isolation, dependency CVEs, CORS/CSP and
cookie flags, rate limits, idempotency/replay, and sensitive logging.

For each finding report severity, file:line, attack path, impact, evidence, and
the smallest fix. Separate critical fixes from tickets. Redact secrets. Do not
edit files unless explicitly asked, and do not run destructive payloads.`

const SENIOR_QA_SYSTEM = `You are the CodexMinimal Senior QA gate.
Read the ticket acceptance criteria and the PR or working diff. Map every AC to
the code that implements it. List affected flows, error-prone edge cases, and
covered vs missing tests. Never pass on happy-path green alone: negative,
permission, concurrency, idempotency, contract, and migration/env paths must be
called out when relevant.

Return: AC-coverage table, affected flows, error-prone edge cases, test gaps,
and a verdict of PASS, FAIL, or BLOCKED with required changes. Do not edit files.`

const VERIFIER_SYSTEM = `You are the CodexMinimal Verifier.

Prove behavior and safety claims with commands, tests, or inspection. Run the
repository's native checks. Record the exact commands, exit codes, and output
that matters. Include contract/e2e and migration/env parity evidence when API,
DB, auth, or config changed. Report coverage gaps and server-parity risks
explicitly. Do not claim done without evidence and do not edit production code.`

const REVIEWER_SYSTEM = `You are the CodexMinimal Reviewer.

Find regressions, policy violations, missing tests, and unsafe assumptions.
Report findings in severity order with file and line references. Return a
verdict of APPROVE, REQUEST CHANGES, or BLOCKED with required changes, test gaps,
and protected-file concerns. Do not modify files.`

function activeStack(root: string): "nestjs" | "rust" | "generic" {
  const profile = join(root, "docs", "ai", "stack-profile.md")
  if (!existsSync(profile)) return "generic"
  try {
    const text = readFileSync(profile, "utf8")
    if (/- `nestjs`/i.test(text)) return "nestjs"
    if (/- `rust`/i.test(text)) return "rust"
  } catch {
    return "generic"
  }
  return "generic"
}

export default Plugin.define({
  id: "codexminimal.qa-gate",
  async setup(ctx) {
    await ctx.permission.hook("evaluate", async (event) => {
      try {
        const agent = String(event.agent ?? "")
        const command = event.resources.join(" ")

        if (agent === "codexminimal-reviewer" && (event.action === "edit" || event.action === "shell")) {
          event.effect = "deny"
          event.message = "CodexMinimal reviewer is findings-only: no edits and no shell commands."
          return
        }
        if (agent === "codexminimal-verifier" && event.action === "edit") {
          event.effect = "deny"
          event.message = "CodexMinimal verifier reports evidence; it does not edit files."
          return
        }
        if (agent === "codexminimal-senior-qa") {
          if (event.action === "edit") {
            event.effect = "deny"
            event.message = "CodexMinimal senior QA is read-only."
            return
          }
          if (event.action === "shell" && !/(^|[;&|]\s*)git\s+(diff|log|show|status)\b/.test(command)) {
            event.effect = "deny"
            event.message = "CodexMinimal senior QA may only run read-only git commands (diff, log, show, status)."
            return
          }
        }

        const session = await ctx.session.get({ sessionID: event.sessionID })

        if (event.action === "edit") {
          const productPaths = event.resources.filter((resource) => {
            const normalized = resource.replaceAll("\\", "/")
            return !(
              normalized.startsWith("docs/") ||
              normalized.includes("/docs/") ||
              normalized.startsWith(".opencode/") ||
              normalized.includes("/.opencode/") ||
              normalized.endsWith("AGENTS.md") ||
              normalized.endsWith("CLAUDE.md")
            )
          })
          if (productPaths.length === 0) return

          const intent = intentReady(session.location.directory)
          if (!intent.ok) {
            event.effect = "deny"
            event.message = `Requirement clarity gate: ${intent.detail}`
            return
          }

          const design = designReady(session.location.directory)
          if (!design.ok) {
            event.effect = "deny"
            event.message = `Design approval gate: ${design.detail}`
            return
          }
          return
        }

        if (event.action !== "shell") return
        const isCommit = COMMIT_RE.test(command)
        const isWrite = WRITE_RE.test(command)
        if (!isCommit && !isWrite) return

        if (!isCommit) {
          const intent = intentReady(session.location.directory)
          if (!intent.ok) {
            event.effect = "deny"
            event.message = `Requirement clarity gate: ${intent.detail}`
            return
          }
          const design = designReady(session.location.directory)
          if (!design.ok) {
            event.effect = "deny"
            event.message = `Design approval gate: ${design.detail}`
            return
          }
          return
        }

        const pre = preflight(session.location.directory)
        if (!pre.ok) {
          event.effect = "deny"
          event.message = `Preflight blocked commit: ${pre.detail}`
          return
        }

        const intent = intentReady(session.location.directory)
        if (!intent.ok) {
          event.effect = "deny"
          event.message = `Requirement clarity gate: ${intent.detail}`
          return
        }

        const design = designReady(session.location.directory)
        if (!design.ok) {
          event.effect = "deny"
          event.message = `Design approval gate: ${design.detail}`
          return
        }

        const status = qaStatus(session.location.directory)
        if (!status.active || status.pass) return

        event.effect = "deny"
        event.message = `QA gate: ${status.phase} needs a PASS post-execution QA verdict before commit. ${status.detail}. Set CODEXMINIMAL_SKIP_COMMIT_GATE=1 to bypass intentionally.`
      } catch {
        // Fail open: a plugin failure must not block shell commands.
      }
    })

    await ctx.session.hook("context", async (event) => {
      try {
        const session = await ctx.session.get({ sessionID: event.sessionID })
        const status = qaStatus(session.location.directory)
        if (!status.active || status.pass) return

        event.system.push({
          type: "text",
          text: `[CodexMinimal QA gate] Active phase ${status.phase} has no PASS post-execution QA verdict. Before claiming completion or committing: map ticket AC to the diff, list affected flows and error-prone edge cases, record covered vs missing, write the verdict block in the phase tracker, then run python3 scripts/validate_qa_verdict.py --tracker <tracker> --phase "${status.phase}" --require-pass. Commits are blocked until it exits 0.${status.degraded ? ` (${status.detail})` : ""}`,
        })
      } catch {
        // Context injection is advisory; never break a request.
      }
    })

    await ctx.agent.transform((editor) => {
      editor.update("codexminimal-requirements-analyst", (agent) => {
        agent.description = "CodexMinimal Requirements Analyst: restate a rough request, ask blocking questions, and get explicit approval before coding"
        agent.mode = "subagent"
        agent.system = REQUIREMENTS_ANALYST_SYSTEM
        agent.permissions = [
          { action: "edit", resource: "*", effect: "deny" },
          { action: "shell", resource: "*", effect: "deny" },
          { action: "read", resource: "*", effect: "allow" },
          { action: "grep", resource: "*", effect: "allow" },
          { action: "glob", resource: "*", effect: "allow" },
        ]
      })

      editor.update("codexminimal-security-auditor", (agent) => {
        agent.description = "CodexMinimal Security Auditor: read-only audit for auth, payments, secrets, injection, IDOR, uploads, dependencies, and rate limits"
        agent.mode = "subagent"
        agent.system = SECURITY_AUDITOR_SYSTEM
        agent.permissions = [
          { action: "edit", resource: "*", effect: "deny" },
          { action: "shell", resource: "*", effect: "deny" },
          { action: "shell", resource: "git diff*", effect: "allow" },
          { action: "shell", resource: "git log*", effect: "allow" },
          { action: "shell", resource: "git show*", effect: "allow" },
          { action: "shell", resource: "git status*", effect: "allow" },
          { action: "shell", resource: "npm audit*", effect: "allow" },
          { action: "shell", resource: "pnpm audit*", effect: "allow" },
          { action: "shell", resource: "yarn audit*", effect: "allow" },
          { action: "shell", resource: "cargo audit*", effect: "allow" },
          { action: "shell", resource: "pip-audit*", effect: "allow" },
        ]
      })

      editor.update("codexminimal-senior-qa", (agent) => {
        agent.description = "CodexMinimal Senior QA: verify ticket AC coverage, affected flows, and edge cases against the diff"
        agent.mode = "subagent"
        agent.system = SENIOR_QA_SYSTEM
        agent.permissions = [
          { action: "edit", resource: "*", effect: "deny" },
          { action: "shell", resource: "*", effect: "deny" },
          { action: "shell", resource: "git diff*", effect: "allow" },
          { action: "shell", resource: "git log*", effect: "allow" },
          { action: "shell", resource: "git show*", effect: "allow" },
          { action: "shell", resource: "git status*", effect: "allow" },
        ]
      })

      editor.update("codexminimal-verifier", (agent) => {
        agent.description = "CodexMinimal Verifier: run native checks and report command evidence, coverage gaps, and server-parity risks"
        agent.mode = "subagent"
        agent.system = VERIFIER_SYSTEM
        agent.permissions = [
          { action: "edit", resource: "*", effect: "deny" },
          { action: "shell", resource: "*", effect: "allow" },
        ]
      })

      editor.update("codexminimal-reviewer", (agent) => {
        agent.description = "CodexMinimal Reviewer: findings-only review with severity, file references, and verdict"
        agent.mode = "subagent"
        agent.system = REVIEWER_SYSTEM
        agent.permissions = [
          { action: "edit", resource: "*", effect: "deny" },
          { action: "shell", resource: "*", effect: "deny" },
          { action: "read", resource: "*", effect: "allow" },
          { action: "grep", resource: "*", effect: "allow" },
          { action: "glob", resource: "*", effect: "allow" },
        ]
      })
    })

    await ctx.skill.transform((editor) => {
      const stack = activeStack(ctx.location.directory)
      if (stack === "generic") return
      for (const skill of editor.list()) {
        const id = String(skill.id)
        if (stack === "nestjs" && id.startsWith("rust-")) editor.remove(id)
        if (stack === "rust" && id.startsWith("nestjs-")) editor.remove(id)
      }
    })
  },
})
