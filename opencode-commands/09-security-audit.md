---
description: Audit bảo mật codebase hoặc diff
---
Audit codebase này để tìm lỗ hổng bảo mật. Soi như thể đang tìm đường chui vào.

Vùng tập trung: $ARGUMENTS

Kiểm tra:

- Secret nằm trong code, config hay git history
- Injection: SQL, XSS, command, path traversal
- Auth: route thiếu kiểm tra, session yếu, redirect hỏng
- IDOR: user A có đọc được dữ liệu của user B không
- File upload + validate input ở mọi form
- CVE của dependency — chạy audit và đọc kỹ
- Rate limit trên endpoint tốn tài nguyên
- Thông tin rò rỉ qua error message và log

Xếp hạng phát hiện theo mức nghiêm trọng, kèm file:line chính xác. Sửa ngay các lỗi critical nếu được yêu cầu; phần còn lại liệt kê thành ticket kèm ước lượng công sức. Không tuyên bố "an toàn" khi chưa kiểm tra.
