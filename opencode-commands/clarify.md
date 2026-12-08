---
description: Clarify a rough requirement and get explicit approval before implementation
---

Read `docs/codexminimal/current-work.json`, `AGENTS.md`, and the active intent contract if one exists.

Do not edit product code, create a phase plan, or run implementation commands. Instead:

1. Restate the requirement in 3-5 bullets under "Agent Understanding".
2. List at most 5 blocking questions. For each: why it matters and the default assumption if the user stays silent.
3. List assumptions and non-goals.
4. Write or update the `<!-- codexminimal:intent {json} -->` block with `status: draft` or `clarified`.
5. Stop and ask the user to approve, correct, or accept the defaults.

When the user explicitly approves, update the block to `status: approved` with `approved_by` and `approved_at`, then continue with the normal IDSD flow. Silence is not approval.
