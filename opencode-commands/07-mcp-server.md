---
description: Kết nối hoặc dựng một MCP server
---
Dựng/kết nối MCP server cho: $ARGUMENTS

1. Kiểm tra xem đã có server chính thức hoặc được duy trì tốt chưa; nêu rõ nguồn.
2. Nếu có: cung cấp lệnh cài chính xác + config `.mcp.json`, scope trong project này.
3. Nếu chưa: dựng bằng MCP SDK, có tools, auth, xử lý lỗi, response có kiểu.
4. Chỉ thêm những tool thực sự dùng: liệt kê danh sách.
5. Truyền secret qua env vars; không hardcode key trong file config.
6. Kiểm tra kết nối và gọi thử một tool đầu-cuối; cho người dùng xem output.
7. Ghi chú mỗi tool trong 1 dòng để session sau biết khi nào cần dùng.

Không commit secret. Nếu server cần quyền rộng, dừng và hỏi trước.
