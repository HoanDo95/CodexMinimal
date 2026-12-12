---
description: Viết spec đầy đủ trước khi implement
---
Chúng ta viết spec trước cho: $ARGUMENTS

Bối cảnh: ai dùng và vì sao là lúc này.

Định dạng spec:

- Hành vi: given / when / then cho happy path, edge case, trạng thái lỗi
- API contract: input, output, hình dạng lỗi, status code
- Dữ liệu: thay đổi schema + migration cần thiết
- Trạng thái UI: loading, empty, error, success
- Non-goal: những gì spec này cố tình bỏ qua
- Acceptance checklist kiểm tra được từng dòng

Sau khi duyệt spec, làm ĐÚNG như spec. Nếu thực tế buộc phải lệch: dừng, cập nhật spec, xin đồng ý, rồi mới tiếp. Spec là nguồn chân lý, không phải code.
