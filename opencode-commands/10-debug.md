---
description: Debug lỗi có kỷ luật, không đoán mò
---
Debug lỗi này. KHÔNG đoán mò.

Lỗi: $ARGUMENTS
Khi nào xảy ra: các bước tái hiện.

1. Đọc stack trace, mở đúng những file liên quan.
2. Nêu hành vi mong đợi so với thực tế trong 1 dòng.
3. Liệt kê 3 giả thuyết, xếp theo khả năng xảy ra.
4. Chứng minh hoặc loại từng cái bằng log hay một test nhỏ — bằng chứng, không cảm tính.
5. Sửa nguyên nhân gốc, không sửa triệu chứng.
6. Tìm cùng pattern đó trong repo — nếu hỏng được ở đây thì cũng hỏng ở chỗ khác.
7. Thêm regression test mà nếu bỏ bản fix đi thì test phải fail.
8. Nói cho người dùng trong 2 dòng vì sao nó hỏng và vì sao nó không bao giờ hỏng kiểu này nữa.
