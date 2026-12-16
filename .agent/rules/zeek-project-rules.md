# Zeek NIDS Project Rules (IT4015 - Đề tài 14)

## 1. Nguồn tham chiếu bắt buộc
- Luôn đọc `spec.md`, `architecture.md`, `tasks.md` và `agents.md` trước khi lập kế hoạch hoặc chỉnh sửa mã nguồn.
- Không tự ý mở rộng scope, đổi kiến trúc hoặc thay đổi giá trị ngưỡng mặc định khi chưa được Lead duyệt.

## 2. Quy hoạch mạng Lab cố định (`192.168.56.0/24`)
- Kali Attacker: `192.168.56.10`
- Victim Server (Ubuntu — Apache2:80, OpenSSH:22, DNS:53): `192.168.56.20`
- Zeek Sensor (Promiscuous Mode): `192.168.56.30`

## 3. Chuẩn viết Zeek Script (`zeek/custom/*.zeek`)
- Mỗi file script **bắt buộc khai báo `module` riêng** ở đầu file và dùng đúng `Notice::Type` đã chốt:
  - `zeek/custom/detect-portscan.zeek` → `module PortScanDetect;` (`PortScanDetect::TCP_Scan`)
  - `zeek/custom/detect-dos.zeek` → `module DoSDetect;` (`DoSDetect::SYN_Flood`, `DoSDetect::HTTP_Flood`)
  - `zeek/custom/detect-ssh-bruteforce.zeek` → `module SSHBruteDetect;` (`SSHBruteDetect::Brute_Force`)
  - `zeek/custom/detect-dns-anomaly.zeek` → `module DNSAnomalyDetect;` (`DNSAnomalyDetect::Long_Query`, `DNSAnomalyDetect::NXDOMAIN_Burst`)
- Mọi ngưỡng đếm và cửa sổ thời gian (`epoch`) phải khai báo dạng `const ... &redef` (hoặc `option`) trong block `export { ... }` để phục vụ đo FPR/FNR ở 3 mức ngưỡng.
- Sử dụng `SumStats` Framework cho tương quan sự kiện; khi phát cảnh báo phải gọi `NOTICE([...])` có `$note`, `$msg`, `$sub` và `$identifier` (kèm `suppress_for`) để chống spam cảnh báo trùng.
- Cấu hình log trong `zeek/config/local.zeek`: nạp `@load policy/tuning/json-logs.zeek`, đặt `LogAscii::json_timestamps = JSON::TS_ISO8601;` và luôn bật `redef ignore_checksums = T;` cho môi trường ảo hóa.

## 4. Phân quyền thư mục & Giới hạn Git
- Chỉ sửa file thuộc phạm vi task được giao; không sửa chéo file của thành viên khác.
- Không commit file `.pcap`, `.pcapng`, `*.log` runtime (trừ file mẫu trong `zeek/samples/`) hoặc volume Docker.
- Trước khi báo hoàn thành bất kỳ script `.zeek` nào, phải tuân theo `.agent/workflows/verify-zeek.md`; nếu máy hiện tại chưa có Zeek/PCAP để chạy kiểm chứng, bắt buộc báo rõ `UNVERIFIED`.