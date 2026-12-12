---
description: Thiết lập hook guardrails cho repo
---
Thiết lập hook guardrails ở đây.

Stack + package manager: theo repo.

- PostToolUse: chạy lint + typecheck sau mỗi lần sửa file, đẩy lỗi ngược lại ngay
- PreToolUse: chặn sửa đường dẫn được bảo vệ: migrations, `.env`, prod config
- Stop: chạy test suite trước khi kết thúc session
- Notification: báo khi cần người dùng vào cuộc

Viết các script hook + phần khai báo trong settings. Giữ mỗi script dưới 20 dòng và exit khác 0 kèm thông báo rõ ràng để agent biết chính xác phải sửa gì. Bật từng hook có chủ đích và cho người dùng xem chúng chạy.

CodexMinimal đã có sẵn intent/design/QA/preflight/commit hooks. Không tạo hook trùng; chỉ bổ sung lint/typecheck/test nếu repo chưa có.
