---
description: Tạo phase plan và tracker từ spec đã duyệt
---
Tạo kế hoạch triển khai cho spec/PRD đã duyệt: $ARGUMENTS

Dùng `repo-phase-orchestrator`: chia bước sao cho app vẫn build/chạy sau mỗi bước, ghi file/thay đổi/cách kiểm chứng, đánh dấu migration/dependency, đặt rủi ro lên trước, ước lượng S/M/L.

Tạo phase plan + tracker và cập nhật runtime state. Không tạo plan nếu `codexminimal:design` chưa approved.
