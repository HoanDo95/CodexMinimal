---
description: Tạo kế hoạch triển khai theo từng bước kiểm chứng được
---
Tạo kế hoạch triển khai cho spec/PRD đã duyệt: $ARGUMENTS

Quy tắc:

- Sắp thứ tự các bước sao cho app vẫn build và chạy được sau MỖI bước
- Mỗi bước: file nào bị chạm, thay đổi gì, kiểm chứng bằng cách nào
- Đánh dấu bước cần migration hoặc dependency mới
- Đặt phần rủi ro và mơ hồ nhất lên trước
- Ước lượng mỗi bước: S / M / L

Xuất ra một chuỗi build được đánh số để người dùng chạy từng bước một và nói "go" giữa các bước. Chỉ tạo phase plan sau khi `codexminimal:design` đã approved.
