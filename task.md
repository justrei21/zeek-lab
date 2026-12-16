# Task Breakdown & Execution Roadmap — Zeek NIDS (IT4015)

## Các mốc bàn giao chéo (Handover Gates)
Để 4 thành viên làm việc song song không phải chờ nhau, nhóm tuân thủ 3 mốc khóa:
- [ ] **Gate 1 (Mở khóa song song):** TV1 gửi `local.zeek` nền + JSON log mẫu cho TV4; TV2 dựng xong 3 VM thông mạng để TV4 bắt và chia sẻ bộ 4 file `.pcap` chuẩn.
- [ ] **Gate 2 (Nghiệm thu Offline):** TV1, TV2, TV3 hoàn thành 4 script `.zeek`, pass kiểm thử offline trên bộ PCAP (đúng `Notice::Type`, chuẩn JSON, không báo động giả).
- [ ] **Gate 3 (Tích hợp Live & Đánh giá):** Gộp 4 script lên Zeek Sensor của TV2, chạy `zeekctl deploy`, hiển thị cảnh báo lên SIEM của TV4 trong 5–10s và chốt bảng FPR/FNR.

---

## Thành viên 1 (Lead): Kiến trúc hệ thống & Phát hiện Do thám
*Sản phẩm bàn giao: Sơ đồ Draw.io, `local.zeek`, `detect-portscan.zeek`, JSON log mẫu.*

### Phase 1: Chốt chuẩn & Thiết kế kiến trúc
- [ ] Công bố `spec.md`, `architecture.md`, `task.md` và chốt phiên bản Zeek + SIEM stack với cả nhóm.
- [ ] Vẽ sơ đồ kiến trúc mạng Lab & luồng dữ liệu Zeek → SIEM trên Draw.io, lưu vào `docs/diagrams/`.

### Phase 2: Môi trường Dev & `local.zeek`
- [ ] Cài đặt Zeek cục bộ (Docker `zeek/zeek` hoặc WSL2) kèm `jq` và `zeek-cut`.
- [ ] Viết `zeek/config/local.zeek`:
  - [ ] Nạp `@load policy/tuning/json-logs.zeek` và đặt `LogAscii::json_timestamps = JSON::TS_ISO8601`.
  - [ ] Bật `redef ignore_checksums = T;`.
  - [ ] Cấu hình `Notice::policy` (ghi log, thiết lập `suppress_for`).
- [ ] **[Gate 1]** Xuất file `conn.log` và `notice.log` mẫu định dạng JSON vào `siem/sample-logs/` cho TV4.

### Phase 3: Lập trình & Kiểm thử `detect-portscan.zeek`
- [ ] Tạo `zeek/custom/detect-portscan.zeek` với `module PortScanDetect;`.
- [ ] Khai báo `PortScanDetect::TCP_Scan` và biến ngưỡng `&redef` (`port_threshold = 25`, `epoch = 60secs`).
- [ ] Bắt sự kiện `connection_attempt` và `connection_rejected`, dùng `SumStats::UNIQUE` đếm `id.resp_p` theo `id.orig_h`.
- [ ] **[Gate 2]** Test offline bằng `zeek -C -r pcaps/portscan.pcap zeek/config/local.zeek zeek/custom/detect-portscan.zeek`.
- [ ] Kiểm chứng edge case: 1 IP kết nối lỗi 30 lần vào *cùng 1 cổng* không được kích hoạt cảnh báo.

### Phase 4: Tích hợp toàn hệ thống
- [ ] **[Gate 3]** Cập nhật `local.zeek` nạp đủ 4 script custom, kiểm tra không xung đột tên biến với `zeekctl check`.

---

## Thành viên 2: Hạ tầng Lab & Phát hiện DoS
*Sản phẩm bàn giao: 3 VM chạy ổn định, `node.cfg`, `networks.cfg`, `detect-dos.zeek`.*

### Phase 1: Dựng hạ tầng 3 VM
- [ ] Tạo mạng cách ly `192.168.56.0/24` trên VirtualBox/VMware.
- [ ] Cấu hình IP tĩnh: Kali (`.10`), Victim (`.20`), Zeek Sensor (`.30`).
- [ ] Cài dịch vụ trên Victim: Apache2 (80), OpenSSH (22, user `ubuntu`), DNS (53, tắt DoH).
- [ ] Bật Promiscuous Mode (*Allow All*) cho card mạng Zeek Sensor và tắt NIC Offloading (`ethtool -K eth0 gro off lro off tso off`).
- [ ] Cài Zeek + `zeekctl`, cấu hình `zeek/config/node.cfg` và `zeek/config/networks.cfg`.
- [ ] **[Gate 1]** Xác nhận `zeekctl status` báo `running` và bắt đủ lưu lượng giữa Kali – Victim; bàn giao môi trường cho TV4 bắt PCAP.

### Phase 2: Lập trình & Kiểm thử `detect-dos.zeek`
- [ ] Tạo `zeek/custom/detect-dos.zeek` với `module DoSDetect;`.
- [ ] Khai báo `DoSDetect::SYN_Flood` (`syn_threshold = 150` / `20secs` theo `id.resp_h`) và `DoSDetect::HTTP_Flood` (`http_threshold = 200` / `30secs`).
- [ ] Bắt `connection_state_remove` (trạng thái `S0`) và `http_request`, tổng hợp bằng `SumStats`.
- [ ] **[Gate 2]** Test offline trên `pcaps/dos-flood.pcap` và kiểm chứng thời gian phát hiện (15–30s).

### Phase 3: Tích hợp Live
- [ ] **[Gate 3]** Triển khai toàn bộ `local.zeek` + 4 script lên Zeek Sensor, chạy `zeekctl deploy` và tạo Snapshot dự phòng cho 3 VM.

---

## Thành viên 3: Phát triển Script SSH & DNS
*Sản phẩm bàn giao: `detect-ssh-bruteforce.zeek`, `detect-dns-anomaly.zeek`, lưu đồ thuật toán.*

### Phase 1: Chuẩn bị & Phát hiện SSH Brute Force
- [ ] Cài Zeek cục bộ (hoặc dùng `try.zeek.org`) để phát triển độc lập.
- [ ] Tạo `zeek/custom/detect-ssh-bruteforce.zeek` với `module SSHBruteDetect;`.
- [ ] Khai báo `SSHBruteDetect::Brute_Force` và ngưỡng `&redef` (`fail_threshold = 6`, `epoch = 120secs`).
- [ ] Bắt `ssh_auth_attempted(c, authenticated)` khi `authenticated == F`, dùng `SumStats::SUM` đếm theo `id.orig_h`.

### Phase 2: Phát hiện DNS Anomaly
- [ ] Tạo `zeek/custom/detect-dns-anomaly.zeek` với `module DNSAnomalyDetect;`.
- [ ] Khai báo `DNSAnomalyDetect::Long_Query` (`|query| > 55`, $\ge 5$ lần/`60secs`) và `DNSAnomalyDetect::NXDOMAIN_Burst` ($\ge 20$ lần/`60secs`).
- [ ] Bắt `dns_request` và `dns_message`, tổng hợp bằng `SumStats`.

### Phase 3: Kiểm thử & Tài liệu
- [ ] **[Gate 2]** Test offline trên `pcaps/ssh-bruteforce.pcap` và `pcaps/dns-anomaly.pcap`.
- [ ] Vẽ lưu đồ thuật toán tương quan SumStats cho cả 2 kịch bản đưa vào báo cáo.

---

## Thành viên 4: Kiểm thử Pentest & Trực quan hóa SIEM
*Sản phẩm bàn giao: 4 file `.pcap`, `run-attacks.sh`, SIEM Dashboard, báo cáo FPR/FNR.*

### Phase 1: Bắt bộ PCAP chuẩn & Dựng SIEM
- [ ] Chuẩn bị kịch bản tấn công `evaluation/run-attacks.sh` (`nmap`, `hydra`, `hping3`, `ab`, `dig`).
- [ ] **[Gate 1]** Chạy 4 kịch bản tấn công trên Lab của TV2, dùng `tcpdump -w` lưu đủ 4 file vào `pcaps/` và chia sẻ cho cả nhóm.
- [ ] Dựng Docker Compose (ELK + Filebeat hoặc Grafana + Loki + Promtail) trong `siem/` và test đọc dữ liệu từ `siem/sample-logs/` của TV1.

### Phase 2: Kết nối Live & Đánh giá FPR/FNR
- [ ] Trỏ Filebeat/Promtail vào `/opt/zeek/logs/current/` trên Zeek Sensor.
- [ ] Thiết kế Dashboard hiển thị biểu đồ cảnh báo theo `Notice::Type`, IP nguồn/đích và dòng thời gian (độ trễ 5–10s).
- [ ] **[Gate 3]** Chạy kiểm thử hỗn hợp (lưu lượng sạch + 4 tấn công) ở 3 mức ngưỡng (Thấp / Mặc định / Cao).
- [ ] Ghi nhận ma trận nhầm lẫn (TP, FP, TN, FN) và hoàn thiện bảng tính FPR/FNR trong `evaluation/fpr-fnr-results.md`.