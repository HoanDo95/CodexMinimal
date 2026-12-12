---
description: Biến một tác vụ lặp lại thành skill
---
Biến tác vụ lặp đi lặp lại này thành skill: $ARGUMENTS

- Tạo `SKILL.md` trong skill dir của tool đang dùng:
  - OpenCode: `~/.config/opencode/skills/<name>/SKILL.md` hoặc `.opencode/skills/<name>/SKILL.md`
  - Claude Code: `.claude/skills/<name>/SKILL.md`
  - CodexMinimal repo: `skills/<name>/SKILL.md`
- Frontmatter: `name` + `description` chứa đúng những câu người dùng hay nói để kích hoạt nó
- Body: quy trình đánh số, các quy ước, edge case
- Ghi rõ: cái gì nên hỏi người dùng, cái gì được tự suy ra
- Định nghĩa "xong" trông như thế nào
- Liệt kê verification command và output mong đợi

Chạy thử skill trên một ví dụ thật và tinh chỉnh cho tới khi output khớp với cách người dùng vẫn làm tay. Không tạo skill khi tác vụ mới chỉ xảy ra một lần.
