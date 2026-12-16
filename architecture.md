# System Architecture — Zeek NIDS (IT4015)

## 1. Tổng quan kiến trúc mạng Lab
Hệ thống chạy trên mạng ảo hóa cách ly `192.168.56.0/24` (Host-Only / Internal Network). Máy **Zeek Sensor** được cấu hình card mạng ở chế độ **Promiscuous Mode (Allow All)** để lắng nghe thụ động toàn bộ lưu lượng qua lại giữa **Kali** và **Victim** mà không làm gián đoạn đường truyền.

```mermaid
flowchart LR
    subgraph LAB["Mạng ảo hóa cách ly (192.168.56.0/24)"]
        KALI["Kali Linux (Attacker)\n192.168.56.10\nNmap / Hydra / hping3 / ab / dig"]
        VICTIM["Victim Server (Target)\n192.168.56.20\nApache2:80 | SSH:22 | DNS:53"]
        ZEEK["Zeek Sensor\n192.168.56.30\nPromiscuous Mode (Allow All)"]
    end

    KALI -- "Lưu lượng tấn công & sạch" --> VICTIM
    KALI -. "Bắt gói thụ động" .-> ZEEK
    VICTIM -. "Bắt gói thụ động" .-> ZEEK

    subgraph SIEM["SIEM & Trực quan hóa (Host / Docker)"]
        AGENT["Filebeat / Promtail\nĐọc /opt/zeek/logs/current/*.log"]
        DASH["ELK Stack hoặc Grafana + Loki\nDashboard Real-time (5-10s)"]
    end

    ZEEK -- "JSON Logs (notice, conn, http, ssh, dns)" --> AGENT
    AGENT --> DASH
```

---

## 2. Kiến trúc xử lý bên trong Zeek Sensor
Zeek vận hành theo kiến trúc **2 tầng tách biệt**, giúp nhóm có thể phát triển độc lập từng script phát hiện mà không can thiệp vào lõi phân tích gói tin:

```mermaid
flowchart TB
    NIC["NIC (eth0) - Promiscuous Mode\nTắt GRO/LRO/TSO | ignore_checksums = T"]
    
    subgraph EE["Tầng 1: Event Engine (C++)"]
        PKT["Packet Capture & Decoder"]
        PROTO["Protocol Analyzers\n(TCP, HTTP, SSH, DNS)"]
        EVT["Event Queue\n(connection_attempt, http_request,\nssh_auth_attempted, dns_request...)"]
        PKT --> PROTO --> EVT
    end

    subgraph SI["Tầng 2: Script Interpreter (Zeek Script)"]
        LOCAL["local.zeek\n(JSON Logs, Notice Policy, @load custom)"]
        S1["detect-portscan.zeek (TV1)"]
        S2["detect-dos.zeek (TV2)"]
        S3["detect-ssh-bruteforce.zeek (TV3)"]
        S4["detect-dns-anomaly.zeek (TV3)"]
        SUM["SumStats Framework\n(Observation -> Reducer -> Epoch -> Threshold)"]
        NOTICE["Notice Framework\n(NOTICE() + suppress_for)"]
        
        LOCAL --> S1 & S2 & S3 & S4
        S1 & S2 & S3 & S4 --> SUM --> NOTICE
    end

    LOGS["JSON Log Files (/opt/zeek/logs/current/)\nconn.log | dns.log | http.log | ssh.log | notice.log"]

    NIC --> PKT
    EVT --> LOCAL
    NOTICE --> LOGS
```

---

## 3. Cấu trúc thư mục dự án (Workspace / Repo)
Để dễ quản lý trên Antigravity và đồng bộ sang máy Zeek Sensor (`/opt/zeek/share/zeek/site/`), toàn nhóm sử dụng cấu trúc thư mục sau:

```text
zeek-nids-it4015/
├── docs/
│   ├── spec.md                     # Đặc tả kỹ thuật & hợp đồng nhóm
│   ├── architecture.md             # Kiến trúc hệ thống & luồng dữ liệu
│   ├── task.md                     # Danh sách công việc & mốc bàn giao
│   └── diagrams/                   # Sơ đồ Draw.io (TV1)
├── zeek/
│   ├── config/
│   │   ├── node.cfg                # Cấu hình interface & node (TV2)
│   │   ├── networks.cfg            # Khai báo 192.168.56.0/24 (TV2)
│   │   └── local.zeek              # Cấu hình JSON, Notice, nạp 4 script (TV1)
│   └── custom/
│       ├── detect-portscan.zeek    # Kịch bản 1 (TV1)
│       ├── detect-dos.zeek         # Kịch bản 4 (TV2)
│       ├── detect-ssh-bruteforce.zeek # Kịch bản 2 (TV3)
│       └── detect-dns-anomaly.zeek # Kịch bản 3 (TV3)
├── pcaps/                          # 4 file PCAP chuẩn để test offline (TV4)
│   ├── portscan.pcap
│   ├── ssh-bruteforce.pcap
│   ├── dns-anomaly.pcap
│   └── dos-flood.pcap
├── siem/                           # Docker Compose ELK hoặc Grafana+Loki (TV4)
│   ├── docker-compose.yml
│   ├── filebeat.yml (hoặc promtail-config.yml)
│   └── sample-logs/                # JSON log mẫu do TV1 cấp ở Mốc 1
└── evaluation/                     # Script tấn công & bảng đo FPR/FNR (TV4)
    ├── run-attacks.sh
    └── fpr-fnr-results.md
```

---

## 4. Lưu ý kỹ thuật quan trọng
* **Chống rơi gói tin trên VM:** Bắt buộc chạy `ethtool -K eth0 gro off lro off tso off` trên máy Zeek Sensor để tránh hiện tượng NIC gộp gói làm sai lệch phân tích giao thức.
* **Chống spam cảnh báo:** Cấu hình `suppress_for` trong `Notice::policy` (file `local.zeek`) để mỗi đợt tấn công từ cùng một nguồn chỉ sinh cảnh báo gọn gàng, tránh làm tràn Dashboard.
* **Lựa chọn SIEM theo cấu hình máy:** Ưu tiên **Grafana + Loki + Promtail** nếu chạy chung trên laptop 8–16GB RAM; dùng **ELK Stack + Filebeat** nếu máy host có từ 16GB RAM trở lên.