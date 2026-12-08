# Protected Files

Files and folders listed here must not be edited unless explicitly approved in the current task.

The tables below are machine-enforced by `scripts/preflight_commit.py` before
commit. Use glob patterns (`secrets/**`, `.env*`, `config/prod.*`). To approve a
path for one commit, set `CODEXMINIMAL_APPROVED_PATHS` to the matching glob(s).

## Critical

Critical paths require explicit approval before any edit.

| Path | Reason | Approval Required |
|---|---|---|

## Sensitive

Sensitive paths may contain secrets, credentials, production configuration, or high-risk settings.

| Path | Reason | Approval Required |
|---|---|---|

## Integration

Integration paths are owned by external systems or vendor integrations.

| Path | Reason | Approval Required |
|---|---|---|

## Default Sensitive Areas

- `.env`
- `.env.*`
- secret files
- deployment credentials
- production infra files

## Approval Rule

If a task requires editing a protected path:

1. stop
2. explain why the change is needed
3. ask for explicit approval
