# Zeek NIDS — Hệ thống Phát hiện Xâm nhập Mạng (IT4015 - Đề tài 14)

Dự án nghiên cứu và xây dựng hệ thống giám sát an ninh mạng dựa trên **Zeek Network Security Monitor**, phát hiện 4 nhóm tấn công (Port Scanning, DoS SYN/HTTP Flood, SSH Brute Force, DNS Anomaly) và trực quan hóa cảnh báo thời gian thực lên SIEM Dashboard.

## Tài liệu dự án
- `spec.md` — Đặc tả mạng Lab, định dạng JSON log, `module` / `Notice::Type` và ngưỡng phát hiện.
- `architecture.md` — Kiến trúc hệ thống, luồng dữ liệu Zeek -> SIEM và cấu trúc thư mục.
- `task.md` — Phân công chi tiết 4 thành viên và 3 mốc bàn giao chéo (Gate 1–3).
- `AGENTS.md` & `.agent/` — Quy tắc và workflow làm việc với Antigravity.

## Phân công thành viên
| Thành viên | Vai trò | Phạm vi thư mục chính |
| :--- | :--- | :--- |
| **TV1 (Lead)** | Kiến trúc & Port Scanning | `zeek/config/local.zeek`, `zeek/custom/detect-portscan.zeek`, `zeek/samples/` |
| **TV2** | Hạ tầng 3 VM & DoS Flood | `lab/`, `zeek/config/node.cfg`, `zeek/config/networks.cfg`, `zeek/custom/detect-dos.zeek` |
| **TV3** | Script SSH Brute Force & DNS Anomaly | `zeek/custom/detect-ssh-bruteforce.zeek`, `zeek/custom/detect-dns-anomaly.zeek` |
| **TV4** | Pentest, PCAP, SIEM & Đánh giá FPR/FNR | `pentest/`, `siem/`, `tests/`, `docs/evaluation-report.md` |

## Quy trình Git của nhóm (Git Workflow)
1. **Không push trực tiếp lên `main`** sau khi đã có baseline commit.
2. Mỗi thành viên tách nhánh riêng theo vai trò và nhiệm vụ từ `main`:
   - `feat/tv1-local-config`, `feat/tv1-portscan`
   - `feat/tv2-lab-infra`, `feat/tv2-dos`
   - `feat/tv3-ssh-dns`
   - `feat/tv4-pentest-siem`
3. Chỉ sửa file trong phạm vi thư mục phụ trách để tránh conflict.
4. **Cấm commit file `.pcap`, `.log` runtime và volume Docker** (đã khai báo trong `.gitignore`; bộ `.pcap` chuẩn chia sẻ qua Drive/kênh nhóm và đặt vào `pentest/pcap/` cục bộ).
5. Khi hoàn thành task, chạy kiểm tra theo `.agent/workflows/verify-zeek.md`, tạo Pull Request về `main` để Lead review và merge.

## Lệnh kiểm thử nhanh (Offline)
```bash
zeek --parse-only zeek/custom/detect-portscan.zeek
zeek -C -r pentest/pcap/portscan.pcap zeek/config/local.zeek zeek/custom/detect-portscan.zeek
cat notice.log | jq .