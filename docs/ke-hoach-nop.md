# Kế hoạch đề tài 15 – CrowdSec (Chống dò quét, brute force)

Môn: Mạng thế hệ mới – Nhóm 2 thành viên – Đề tài nhóm B (An toàn mạng, đối chiếu TCVN 11930:2017)

## 1. Mục tiêu
- Tìm hiểu kiến trúc, nguyên lý hoạt động của CrowdSec (Security Engine, Local API, Remediation Component, Central API, Hub).
- Triển khai trong lab VMware cô lập, có script cài đặt lặp lại được (shell + docker-compose) lưu trên Git.
- Trình diễn 3 kịch bản: chặn brute force SSH, phát hiện dò quét/flood HTTP (giới hạn tốc độ), chia sẻ blocklist.
- So sánh với fail2ban, Suricata (IPS inline) và giải pháp thương mại; nêu rõ hạn chế.
- Lập bảng đối chiếu TCVN 11930:2017 → cấu hình → bằng chứng.

## 2. Kiến trúc lab
| VM | Vai trò | Thành phần |
|----|---------|-----------|
| VM1 | Máy chủ nạn nhân + CrowdSec | sshd, nginx + DVWA (docker-compose), CrowdSec engine + LAPI, firewall bouncer nftables |
| VM2 | Máy chủ B | sshd, CrowdSec agent nối về LAPI của VM1, firewall bouncer pull decision từ VM1 |
| Attacker | Kali Linux | hydra, nmap, nikto, wrk |

- Mạng host-only cho cả 3 VM; VM1 thêm card NAT chỉ để liên lạc với CAPI của CrowdSec.
- Mọi tấn công chỉ chạy trong mạng host-only.

## 3. Kịch bản demo
1. S1 – Brute force SSH bằng hydra → scenario `crowdsecurity/ssh-bf` → ban bằng nftables; đo time-to-ban.
2. S2 – Dò quét/flood HTTP bằng nmap, nikto, wrk → `base-http-scenarios` + scenario leaky bucket tự viết `lab/http-flood`; đối chiếu `limit_req` của nginx.
3. S3 – Chia sẻ blocklist: VM2 phát hiện → LAPI VM1 → bouncer hai VM cùng chặn; kiểm tra community blocklist từ CAPI.
4. Tùy chọn: so sánh fail2ban, dashboard Prometheus + Grafana.

## 4. Sản phẩm
- Repo Git (thư mục `crowdsec-lab`), báo cáo ≤ 20 trang, video demo ≤ 10 phút, trình bày 15 phút.

## 5. Lịch thực hiện (tuần 13 → trình bày tuần 14–16)
| Ngày | Công việc |
|------|-----------|
| 1 | Nộp kế hoạch; dựng VM1, cài CrowdSec |
| 2–3 | S1 SSH, gỡ whitelist IP private, hoàn thiện `install.sh` |
| 4–5 | S2 HTTP, scenario tự viết, docker-compose DVWA |
| 6 | VM2, chia sẻ LAPI, CAPI (S3) |
| 7 | Bảng TCVN, thu thập bằng chứng, fail2ban/Grafana (tùy chọn) |
| 8–9 | Viết báo cáo, dọn repo, dựng lại lab từ đầu bằng script |
| 10 | Quay video, làm slide, tập trình bày |

## 6. Phân công
- Thành viên A: lab, S1, S3.
- Thành viên B: S2, bảng TCVN, báo cáo.
- Cả hai phải hiểu toàn bộ source code trong repo.
