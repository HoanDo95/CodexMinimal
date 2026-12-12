---
description: Kết nối database, schema, migration và access rules
---
Kết nối app này với: $ARGUMENTS

- Chọn client hợp với stack, giải thích trong 1 dòng
- Env var: đặt tên, thêm vào `.env.example`; không commit giá trị thật
- Schema: bảng cho các thực thể, kiểu dữ liệu, quan hệ, index cho truy vấn nóng
- Tạo + chạy migration, và cho người dùng xem cách rollback từng cái
- Mỗi bảng có query helper có kiểu; không rải raw SQL khắp component
- Access rule / row-level security nếu đây là multi-tenant
- Connection pooling nếu chạy serverless

Sau đó chứng minh: seed một dòng, đọc lại, cho người dùng xem output. Không tuyên bố thành công nếu chưa chạy migration và query thật.
