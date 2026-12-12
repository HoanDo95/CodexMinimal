# Security Audit Checklist

## Secrets

- Hardcoded keys, tokens, passwords in code, config, tests, or git history
- `.env` committed or copied into build artifacts
- Secrets in logs, error messages, or client bundles
- Long-lived tokens where short-lived or scoped tokens fit

## Injection

- SQL/NoSQL string concatenation
- Command injection through shell interpolation
- Path traversal in file read, upload, download, or export
- Template injection and unsafe HTML rendering
- SSRF through user-controlled URLs or webhooks

## Auth and authorization

- Routes missing auth middleware
- Missing role or tenant checks
- IDOR: object IDs trusted from the client
- Session fixation, weak cookies, missing expiry or rotation
- Password reset and invite token reuse
- Admin routes reachable from normal sessions

## Input and upload

- Validation on every external input, including headers and query params
- File type, size, and content validation
- Stored files served with unsafe content types
- CSV/formula injection in exports
- Deserialization of untrusted data

## Data and multi-tenancy

- Tenant isolation in queries, caches, jobs, and search indexes
- Row-level security or equivalent enforcement
- Soft-delete and audit-log bypass
- Mass assignment into privileged fields

## Dependencies and configuration

- Known CVEs in runtime dependencies
- Overly permissive CORS, CSP, or cookie flags
- Debug mode, stack traces, or admin tooling exposed
- Default credentials or sample accounts
- TLS, proxy, and callback signature verification

## Abuse and operations

- Rate limits on login, reset, search, export, and expensive endpoints
- Idempotency on payments and webhooks
- Replay protection for signed callbacks
- Logging of sensitive values
- Alerting for repeated failures or privilege changes

## Evidence

For each finding, capture the smallest proof:

- request or code path
- file:line
- why the check is missing
- what an attacker gains
- what would block the attack
