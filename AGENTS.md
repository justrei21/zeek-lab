# AGENTS.md — Hướng dẫn cho Coding Agent (Dự án Zeek NIDS - IT4015)

## 1. Nguồn chân lý (Source of Truth)
Trước khi lập kế hoạch hoặc sửa code, luôn đối chiếu theo thứ tự ưu tiên:
1. `spec.md` — Quy hoạch IP, phiên bản Zeek, hợp đồng `module` / `Notice::Type` và ngưỡng mặc định.
2. `architecture.md` — Luồng dữ liệu Lab -> Zeek -> SIEM và sơ đồ cấu trúc thư mục.
3. `task.md` — Phạm vi công việc từng thành viên và 3 mốc bàn giao (Gate 1–3).
4. `.agent/rules/zeek-project-rules.md` — Quy ước viết Zeek Script.

## 2. Nguyên tắc phạm vi & Phân quyền thư mục
- Chỉ chỉnh sửa đúng file nằm trong phạm vi task được giao; không tự ý đổi `Notice::Type`, dải IP (`192.168.56.0/24`) hoặc ngưỡng mặc định khi chưa có yêu cầu.
- TV1 (Lead): `zeek/config/local.zeek`, `zeek/custom/detect-portscan.zeek`, `zeek/samples/`, `docs/network-topology.drawio`.
- TV2: `zeek/config/node.cfg`, `zeek/config/networks.cfg`, `zeek/custom/detect-dos.zeek`, `lab/`.
- TV3: `zeek/custom/detect-ssh-bruteforce.zeek`, `zeek/custom/detect-dns-anomaly.zeek`, `docs/sumstats-flowcharts.drawio`.
- TV4: `pentest/`, `siem/`, `tests/`, `docs/evaluation-report.md`.

## 3. Tiêu chuẩn xác minh bắt buộc
- Không báo hoàn thành khi chưa chạy kiểm tra cú pháp (`zeek --parse-only`) hoặc lệnh kiểm chứng tương ứng.
- Nếu môi trường máy cục bộ chưa cài Zeek/Docker để chạy test, phải ghi rõ `UNVERIFIED` và liệt kê chính xác lệnh cần chạy thay vì suy đoán kết quả.
- Không commit file `.pcap`, `.log` runtime, hoặc dữ liệu volume Docker.