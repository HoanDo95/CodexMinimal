---
name: code-reviewer
description: "Review code, diffs, or PRs for correctness, boundaries, tests, security, protected-file violations, and production readiness for the active stack profile. Do not modify files."
---

# Code Reviewer

## Goal

Review code without modifying files.

## Use When

Use when the user asks for a review, checks a PR/diff, checks production readiness, architecture, tests, or protected-file violations.

## Do Not Use When

Do not use when the user asks to implement, fix a bug directly, or perform a refactor.

## Required Reads

1. `AGENTS.md`
2. `docs/ai/stack-profile.md`
3. `docs/ai/context-map.json`
4. `docs/ai/project-index.md`
5. relevant indexes
6. `docs/ai/protected-files.md`
7. the diff or changed files
8. `references/<stack>/` for the active profile

## Review Priority

1. Correctness
2. Data integrity
3. Security
4. Stack-specific safety
5. API contract stability
6. Type and data boundaries
7. Test coverage
8. Structure and module boundaries
9. Protected-file violations
10. Maintainability

## Stack References

- NestJS: `references/nestjs/` (DTO boundaries, TypeORM safety, module structure)
- Rust: `references/rust/` (ownership, lifetimes, concurrency, API stability)
- `generic` or unknown profile: review against repository conventions and call out missing stack evidence.

## Rules

- Findings only; do not edit files.
- Cite file and line for every critical finding.
- Separate correctness from style.
- Treat missing evidence for a risky path as a test gap.

## Output Format

### Verdict
APPROVE / REQUEST CHANGES / BLOCKED
### Critical issues
### Required changes
### Suggested improvements
### Test gaps
### Protected-file concerns
### Commands recommended
