---
description: Quy trình kiểm tra cú pháp và test offline cho Zeek Script trước khi báo hoàn thành
---

# Quy trình kiểm chứng Zeek Script

1. **Đối chiếu hợp đồng kỹ thuật (`spec.md`):**
   - Kiểm tra file nằm đúng trong `zeek/custom/` và khai báo đúng tên `module`.
   - Kiểm tra tên `Notice::Type` khớp tuyệt đối với bảng quy ước trong `spec.md`.
   - Kiểm tra mọi ngưỡng và cửa sổ thời gian (`epoch`) đều khai báo dạng `const ... &redef` (hoặc `option`) trong block `export { ... }`.

2. **Kiểm tra cú pháp (Parse Check):**
   - Chạy kiểm tra cú pháp script mục tiêu (cục bộ hoặc qua Docker image Zeek):
     ```bash
     zeek --parse-only zeek/custom/<ten-script>.zeek
     ```

3. **Kiểm thử offline với PCAP (khi đã có file `.pcap`):**
   - Chạy tách biệt trong thư mục tạm để không sinh file `.log` bẩn vào repo:
     ```bash
     zeek -C -r pentest/pcap/<file>.pcap zeek/config/local.zeek zeek/custom/<ten-script>.zeek
     ```
   - Kiểm tra `notice.log` xuất ra đúng định dạng JSON (`jq . notice.log`) và chứa đúng `note` mong đợi.
   - Kiểm tra thêm 1 trường hợp biên (lưu lượng sạch hoặc dưới ngưỡng) không phát sinh cảnh báo giả.

4. **Dọn dẹp & Báo cáo:**
   - Xóa các file `*.log` sinh ra trong quá trình test (trừ file mẫu trong `zeek/samples/`).
   - Chạy `git status` và báo cáo rõ: file đã sửa, lệnh đã chạy, kết quả thực tế (hoặc nêu rõ `UNVERIFIED` nếu chưa có PCAP/Zeek runtime).