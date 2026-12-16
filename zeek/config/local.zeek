# ==============================================================================
# Zeek NIDS Base Configuration (IT4015 - Đề tài 14)
# File: zeek/config/local.zeek
# Phụ trách: TV1 (Lead)
# ==============================================================================

# ------------------------------------------------------------------------------
# 1. Định dạng log JSON chuẩn cho SIEM (Filebeat / Promtail)
# ------------------------------------------------------------------------------
@load policy/tuning/json-logs.zeek
redef LogAscii::json_timestamps = JSON::TS_ISO8601;

# ------------------------------------------------------------------------------
# 2. Cấu hình môi trường Lab ảo hóa (192.168.56.0/24)
# ------------------------------------------------------------------------------
# Bỏ qua kiểm tra checksum do card mạng ảo (NIC offloading) có thể gây sai lệch.
redef ignore_checksums = T;

# Khai báo dải mạng Lab để hỗ trợ phân tích cả khi chạy offline không qua zeekctl.
redef Site::local_nets += { 192.168.56.0/24 };

# ------------------------------------------------------------------------------
# 3. Chính sách Notice Framework (Ghi nhận đầy đủ & chống lặp cảnh báo)
# ------------------------------------------------------------------------------
@load base/frameworks/notice

# Thời gian nén cảnh báo trùng cho cùng một (note, identifier) trong môi trường Lab.
redef Notice::default_suppression_interval = 5mins;

hook Notice::policy(n: Notice::Info)
	{
	# Đảm bảo toàn bộ cảnh báo đều được ghi vào notice.log để SIEM thu thập.
	add n$actions[Notice::ACTION_LOG];

	# Áp dụng thời gian suppress mặc định nếu script gọi NOTICE() chưa chỉ định riêng.
	if ( ! n?$suppress_for )
		n$suppress_for = Notice::default_suppression_interval;
	}

# ------------------------------------------------------------------------------
# 4. Nạp 4 kịch bản phát hiện tùy chỉnh (Bật khi tích hợp Gate 3)
# ------------------------------------------------------------------------------
# Hướng dẫn kích hoạt khi tích hợp lên Zeek Sensor (/opt/zeek/share/zeek/site/):
#   1. Sao chép file này vào /opt/zeek/share/zeek/site/local.zeek
#   2. Sao chép 4 script từ zeek/custom/ vào /opt/zeek/share/zeek/site/custom/
#   3. Bỏ dấu '#' ở 4 dòng @load bên dưới
#   4. Chạy `zeekctl check` để kiểm tra không xung đột biến, sau đó `zeekctl deploy`
#
# @load custom/detect-portscan.zeek
# @load custom/detect-dos.zeek
# @load custom/detect-ssh-bruteforce.zeek
# @load custom/detect-dns-anomaly.zeek
