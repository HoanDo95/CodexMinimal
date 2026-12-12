---
description: Tìm và dọn dead code an toàn
---
Tìm và xóa dead code trong repo này.

Phạm vi: $ARGUMENTS

- Export, component, hook, util không ai dùng
- Nhánh không bao giờ chạy tới + block code bị comment
- Dependency trong package.json không ai import
- Feature flag cũ bị kẹt luôn bật hoặc luôn tắt
- Logic trùng lặp đáng lẽ nên gộp làm một
- Class CSS chết và asset không dùng

Tìm kiếm xác minh trước MỖI lần xóa: dynamic import và tham chiếu dạng chuỗi cũng tính. Xóa theo từng commit nhỏ, chạy build + tests sau mỗi commit, rồi báo tổng số dòng đã xóa cùng những chỗ chưa chắc 100%. Không xóa code bạn chưa chứng minh là dead.
