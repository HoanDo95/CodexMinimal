---
description: Viết E2E test cho flow quan trọng
---
Viết Playwright E2E test cho: $ARGUMENTS

Stack: theo repo. CI: theo repo.

- Ưu tiên luồng ra tiền trước: signup / checkout / hành động cốt lõi
- Test cái người dùng nhìn thấy, không test chi tiết cài đặt
- Selector: dùng role và label; không dùng chuỗi CSS dễ vỡ
- Mỗi flow có một unhappy path: input sai, mất mạng, session hết hạn
- Test phải độc lập: chạy thứ tự nào cũng được, không dùng chung state, mỗi test tự seed dữ liệu
- Headless trên CI, headed ở máy local để debug
- Chỉ chụp screenshot + trace khi fail

Chạy cả bộ test, cho người dùng xem kết quả, sửa những gì fail, và nói rõ bộ test vẫn CHƯA phủ được gì. Không tuyên bố E2E xong nếu chưa chạy.
