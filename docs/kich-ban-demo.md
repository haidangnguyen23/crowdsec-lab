# Hướng dẫn chạy 3 kịch bản demo

Điều kiện: đã chạy `lab/vm1/install.sh` (VM1) và `lab/common/verify.sh` báo `whitelist parser: absent`.

## S1 – Brute force SSH
1. VM1: `sudo watch -n1 cscli decisions list`
2. Attacker: `bash attack/s1-ssh-bruteforce.sh <VM1_IP>` → in ra thời gian bị chặn (time-to-ban).
3. VM1: `sudo bash lab/common/collect-evidence.sh s1-ssh`
4. Gỡ ban: `sudo cscli decisions delete --ip 192.168.13.1` (hoặc chờ hết hạn 5 phút theo `crowdsec/profiles.yaml`).
5. Lặp 3 lần, ghi bảng time-to-ban vào báo cáo.

## S2 – Dò quét và flood HTTP
Chuẩn bị DVWA một lần: mở `http://<VM1_IP>/setup.php`, tạo database, đăng nhập `admin` / `password`.
1. Dò quét: `bash attack/s2-http-scan.sh <VM1_IP>` (nmap + nikto) → alert từ `base-http-scenarios`.
2. Flood: `bash attack/s2-http-flood.sh <VM1_IP> 80 20` → alert `lab/http-flood`.
3. So sánh với giới hạn tốc độ inline của nginx: `bash attack/s2-nginx-limit-req-compare.sh <VM1_IP>` (cổng 8081, mã 429 khi vượt ngưỡng).
4. Thu bằng chứng: `sudo bash lab/common/collect-evidence.sh s2-http`.
5. Tùy chọn quét cổng: `sudo bash lab/vm1/portscan-optional.sh`, sau đó `nmap -p 1-1000 <VM1_IP>`. Chưa kiểm chứng trên mọi phiên bản; nếu không ra alert, ghi vào hạn chế thay vì bỏ.

Điểm cần nêu trong báo cáo: CrowdSec đọc log rồi mới ban nên vài request đầu vẫn lọt; `limit_req` của nginx chặn ngay trong luồng xử lý.

## S3 – Chia sẻ blocklist
1. VM2 (lần 1): `sudo bash lab/vm2/install.sh` (đăng ký về LAPI VM1).
2. VM1: `sudo bash lab/vm1/enroll-vm2.sh vm2` → in `BOUNCER_KEY=...`.
3. VM2: điền `BOUNCER_KEY` vào `lab/lab.env`, chạy lại `sudo bash lab/vm2/install.sh`.
4. Attacker: `bash attack/s3-share-blocklist.sh <VM2_IP> <VM1_IP>` → chỉ tấn công VM2 nhưng VM1 cũng chặn attacker.
5. VM1: `sudo bash lab/common/capi-check.sh` để xem community blocklist; `sudo bash lab/common/collect-evidence.sh s3-share`.
6. Hạn chế: community blocklist cần VM1 có Internet qua card NAT.

## Tùy chọn
- So sánh fail2ban: `sudo bash lab/optional/fail2ban/switch.sh fail2ban`, chạy lại S1, rồi `switch.sh crowdsec`. Đo tài nguyên: `bash lab/optional/fail2ban/measure-resources.sh`.
- Dashboard: `cd lab/optional/monitoring && docker compose up -d`, mở `http://<VM1_IP>:3000` (admin / admin). Nếu panel trống, kiểm tra tên metric tại `http://<VM1_IP>:6060/metrics` và sửa query trong `grafana/dashboards/crowdsec-lab.json`.
