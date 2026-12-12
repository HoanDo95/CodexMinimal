---
description: Chia commit sạch theo Conventional Commits
---
Commit các thay đổi đã stage một cách tử tế.

Quy ước: Conventional Commits hoặc quy ước của repo.

- Tách các thay đổi không liên quan thành commit riêng
- Định dạng: `type(scope): đã đổi gì và vì sao`
- Type: feat / fix / refactor / chore / docs / test
- Subject dưới 50 ký tự, dùng câu mệnh lệnh
- Phần body giải thích vì sao, wrap ở cột 72
- Tham chiếu ticket nếu có
- Không bao giờ trộn refactor với thay đổi hành vi trong cùng một commit
- Không bao giờ commit secrets / `.env` / file sinh tự động

Cho người dùng xem kế hoạch: file nào vào commit nào + nội dung message, trước khi commit bất cứ thứ gì. Rồi commit từng cái một để có thể chọn giữa chừng. Commit gate của CodexMinimal vẫn phải pass trước khi commit.
