---
description: Ultra Plan - đọc toàn bộ ngữ cảnh, đề xuất phương án, dừng chờ duyệt
---
Vào plan mode. KHÔNG viết code.

Nhiệm vụ: $ARGUMENTS

1. Đọc mọi file mà nhiệm vụ này chạm tới; liệt kê 1 dòng mô tả chúng đang làm gì.
2. Vẽ ra hành vi hiện tại so với hành vi mong muốn.
3. Đề xuất 2-3 hướng, kèm tradeoff thật: độ phức tạp, rủi ro, phạm vi ảnh hưởng.
4. Chọn một hướng và giải thích trong 3 dòng.
5. Chia nhỏ thành các bước đủ nhỏ để kiểm chứng từng bước, mỗi bước có cách check riêng.
6. Liệt kê rủi ro + rollback chính xác cho từng cái.
7. Đánh dấu mọi thứ chạm tới auth / payments / prod data / migrations để người dùng duyệt riêng.

Ghi kết quả vào decision ledger với `codexminimal:design` block. Dừng lại và chờ duyệt trước khi chạm bất kỳ file code nào. Design chưa approved thì không tạo phase plan.
