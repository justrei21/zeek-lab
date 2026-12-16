# Technical Specification — Zeek NIDS (IT4015 - Đề tài 14)

## 1. Mục tiêu dự án
Xây dựng hệ thống phát hiện xâm nhập mạng (NIDS) dựa trên **Zeek Network Security Monitor** trong môi trường Lab ảo hóa cách ly, có khả năng:
1. Ghi nhận nhật ký lưu lượng mạng chuẩn JSON (`conn.log`, `dns.log`, `http.log`, `ssh.log`, `notice.log`).
2. Phát hiện 4 nhóm tấn công bằng Zeek Script + SumStats Framework: **Port Scanning**, **DoS Flood (SYN & HTTP)**, **SSH Brute Force**, và **DNS Anomaly**.
3. Trực quan hóa cảnh báo theo thời gian thực (độ trễ 5–10 giây) trên SIEM Dashboard và đánh giá độ chính xác qua chỉ số **FPR / FNR**.

---

## 2. Chuẩn hạ tầng & Phiên bản (Team Contract)

| Thành phần | Quy chuẩn chốt | Ghi chú |
| :--- | :--- | :--- |
| **Dải mạng Lab** | `192.168.56.0/24` (Host-Only / Internal) | Cách ly hoàn toàn khỏi Internet khi chạy tấn công |
| **Kali (Attacker)** | `192.168.56.10` | Cài sẵn `nmap`, `hydra`, `hping3`, `apache2-utils` (`ab`), `dnsutils` (`dig`), `tcpdump` |
| **Victim (Target)** | `192.168.56.20` | Mở Apache2 (80), OpenSSH (22, user `ubuntu`), DNS (53, tắt DoH, nhận `.test.local`) |
| **Zeek Sensor** | `192.168.56.30` | Bật Promiscuous Mode (*Allow All*), tắt NIC Offloading (`gro`, `lro`, `tso`) |
| **Phiên bản Zeek** | Zeek 6.x LTS (hoặc 7.x thống nhất toàn nhóm) | Dùng chung image/version giữa máy dev cá nhân và VM Sensor |
| **Định dạng Log** | JSON (`policy/tuning/json-logs.zeek`) | Timestamp: `JSON::TS_ISO8601` để SIEM đọc trực tiếp |
| **Checksum ảo hóa** | `redef ignore_checksums = T;` | **Bật** để Zeek không bỏ qua gói tin lỗi checksum do card mạng ảo |
| **Thư mục Script** | `/opt/zeek/share/zeek/site/custom/` | Tách biệt hoàn toàn khỏi script mặc định của Zeek |
| **Thư mục Log Live** | `/opt/zeek/logs/current/` | Nguồn đọc cho Filebeat / Promtail |

---

## 3. Hợp đồng giao diện giữa Zeek Script & SIEM

Mọi script trong thư mục `custom/` **bắt buộc** tuân thủ:
1. Khai báo `module` riêng ở đầu file để tránh xung đột biến khi nạp chung trong `local.zeek`.
2. Khai báo các ngưỡng phát hiện và cửa sổ thời gian dưới dạng `const ... &redef` hoặc `option` để dễ dàng thay đổi khi kiểm thử 3 mức ngưỡng đo FPR/FNR.
3. Sử dụng đúng tên `Notice::Type` dưới đây để TV4 tạo sẵn bộ lọc và biểu đồ trên Dashboard.

### Bảng đặc tả 4 kịch bản phát hiện

| # | Kịch bản | File & Phụ trách | Module & `Notice::Type` | Event & Log nguồn | Logic & Ngưỡng mặc định (`SumStats`) | Lệnh kiểm thử chuẩn (Kali) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | **Port Scanning** | `detect-portscan.zeek`<br>*(TV1)* | `PortScanDetect`<br>`PortScanDetect::TCP_Scan` | `connection_attempt`, `connection_rejected`<br>(`conn.log`: `S0`, `REJ`) | Gom theo `id.orig_h`, dùng `SumStats::UNIQUE` đếm số `id.resp_p` phân biệt $\ge 25$ cổng trong `60secs`. | `nmap -sS -p 1-500 192.168.56.20` |
| **2** | **DoS Flood** | `detect-dos.zeek`<br>*(TV2)* | `DoSDetect`<br>`DoSDetect::SYN_Flood`<br>`DoSDetect::HTTP_Flood` | `connection_state_remove`, `http_request`<br>(`conn.log`, `http.log`) | **SYN:** Đếm `S0` theo `id.resp_h` $\ge 150$ trong `20secs`.<br>**HTTP:** Đếm `http_request` $\ge 200$ trong `30secs`. | `hping3 -S -p 80 --flood 192.168.56.20`<br>`ab -n 500 -c 50 http://192.168.56.20/` |
| **3** | **SSH Brute Force** | `detect-ssh-bruteforce.zeek`<br>*(TV3)* | `SSHBruteDetect`<br>`SSHBruteDetect::Brute_Force` | `ssh_auth_attempted(c, authenticated)`<br>(`ssh.log`) | Khi `authenticated == F`, gom theo `id.orig_h`, dùng `SumStats::SUM` đếm $\ge 6$ lần trong `120secs`. | `hydra -l ubuntu -P pass.txt ssh://192.168.56.20` |
| **4** | **DNS Anomaly** | `detect-dns-anomaly.zeek`<br>*(TV3)* | `DNSAnomalyDetect`<br>`DNSAnomalyDetect::Long_Query`<br>`DNSAnomalyDetect::NXDOMAIN_Burst` | `dns_request`, `dns_message`<br>(`dns.log`) | **Long Query:** `\|query\| > 55` lặp lại $\ge 5$ lần/`60secs`.<br>**NXDOMAIN:** mã lỗi `NXDOMAIN` $\ge 20$ lần/`60secs`. | `dig <chuỗi_base64_dài>.test.local @192.168.56.20` |

---

## 4. Quy chuẩn kiểm thử & Đánh giá (Acceptance Criteria)

### 4.1. Kiểm thử độc lập (Offline Test)
Mỗi thành viên tự kiểm thử script của mình bằng lệnh:
```bash
zeek -C -r <file>.pcap local.zeek custom/<script>.zeek
```
* Không phát sinh lỗi cú pháp (`zeekctl check` pass).
* File `notice.log` xuất chuẩn JSON (kiểm tra bằng `jq . notice.log`).
* Bắt đúng 100% kịch bản tấn công mẫu và không báo động giả với lưu lượng sạch.

### 4.2. Đánh giá tổng thể (Live Test & Confusion Matrix)
Chạy trộn lưu lượng hợp lệ và lưu lượng tấn công ở **3 mức ngưỡng** (Thấp / Mặc định / Cao) để tính:
* **FPR (False Positive Rate):** $\text{FPR} = \frac{FP}{FP + TN}$
* **FNR (False Negative Rate):** $\text{FNR} = \frac{FN}{FN + TP}$
* **Độ trễ Dashboard:** Cảnh báo từ `notice.log` hiển thị trên SIEM trong vòng **5–10 giây**.