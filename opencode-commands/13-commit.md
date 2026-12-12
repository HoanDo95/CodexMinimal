---
description: Chia commit sạch theo Conventional Commits
---
Commit các thay đổi đã stage: $ARGUMENTS

Tách thay đổi không liên quan, dùng `type(scope): why`, subject dưới 50 ký tự, body giải thích vì sao, tham chiếu ticket. Không trộn refactor với behavior change; không commit secrets/.env/generated files.

Trình kế hoạch commit trước, rồi commit từng cái. Commit gate + preflight vẫn phải pass.
