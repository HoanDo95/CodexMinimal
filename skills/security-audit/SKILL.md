---
name: security-audit
description: Audit a codebase or diff for security vulnerabilities in auth, payments, user data, secrets, injection, IDOR, uploads, dependencies, rate limits, and logging. Read-only by default.
---

# Security Audit

## Goal

Find exploitable security issues with evidence, rank them, and separate
immediate fixes from follow-up tickets. Do not modify files unless the user asks
for fixes.

## Use When

Use when:

- the user asks for a security review, audit, or threat check
- the work touches auth, permissions, payments, user data, uploads, or secrets
- a release or migration needs a security gate
- a dependency or configuration change affects exposure

## Do Not Use When

Do not use for:

- general code review without a security focus
- fixing a known bug directly
- penetration testing a system you do not own or have permission to test

## Required Reads

1. `AGENTS.md`
2. `docs/ai/protected-files.md`
3. `docs/ai/stack-profile.md`
4. the target diff, routes, auth middleware, and data-access layer
5. dependency manifests and lockfiles

## Workflow

1. Define scope: whole repo, a folder, a diff, or a specific flow.
2. Map trust boundaries: public routes, auth, admin routes, background jobs, file upload, third-party callbacks.
3. Run the checklist in `references/checklist.md`.
4. For each finding, record: severity, file:line, attack path, impact, evidence, fix.
5. Separate critical issues (fix now) from tickets (schedule).
6. Report what was not covered and what still needs runtime testing.

## Severity

- `critical`: direct data breach, auth bypass, remote code execution, payment manipulation
- `high`: privilege escalation, IDOR across tenants, secret exposure, injection with reachable path
- `medium`: missing rate limit on a sensitive endpoint, weak session handling, verbose error leakage
- `low`: hardening, defense in depth, missing headers

## Output Format

### Scope
### Trust boundaries
### Findings
For each finding: severity, file:line, issue, attack path, evidence, fix.
### Critical fixes
### Tickets
### Coverage gaps
### Commands run

## Rules

- Read-only by default; do not edit production code unless explicitly asked.
- Do not claim a vulnerability without a reachable path or concrete evidence.
- Do not paste secrets in the report; redact values and name the file:line.
- Do not run destructive payloads or real exploitation against production.
- Treat missing evidence as a coverage gap, not as a pass.
