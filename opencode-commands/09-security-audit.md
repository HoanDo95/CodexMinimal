---
description: Audit bảo mật read-only
---
Dùng skill `security-audit` và agent `codexminimal-security-auditor` để audit: $ARGUMENTS

Tập trung auth, payments, user data, secrets, injection, IDOR, upload, multi-tenant, dependency CVE, rate limit, logging.

Trả về severity + file:line + attack path + evidence + fix. Tách critical fix khỏi ticket. Không sửa file và không chạy payload phá hoại trừ khi được yêu cầu rõ.
