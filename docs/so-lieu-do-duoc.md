# Số liệu đo được từ lab (ngày 2026-11-28)

Nguồn: output terminal và thư mục `evidence/` trên VM1. Attacker: WSL2 Ubuntu, IP nguồn thấy ở VM1 là 192.168.13.1. Đích: VM1 192.168.13.128 (1 vCPU, 3 GB RAM).

## S1 – SSH brute force (hydra → `crowdsecurity/ssh-bf`)
| Lần | Time-to-ban (s) |
|---|---|
| 1 | 12.8 |
| 2 | 27.7 |
| 3 | 19.1 |
| 4 | 28.8 |
| Trung bình (4 lần) | 22.1 (nhỏ nhất 12.8, lớn nhất 28.8) |

Mỗi lần chạy sinh hai alert gần như đồng thời: `crowdsecurity/ssh-bf` và `crowdsecurity/ssh-slow-bf`. Lúc thu evidence lần 4, `cscli decisions list` chỉ hiện một dòng `ssh-slow-bf` kèm "1 duplicated entries skipped"; nft set chứa 192.168.13.1 với timeout.

Evidence: `evidence/s1-ssh/20261128-145110/` (ban còn hiệu lực, nft-ruleset có IP bị chặn).

## S2 – HTTP scan và flood
| Phép đo | Kết quả |
|---|---|
| nmap + nikto (1 lần) | Bị chặn sau 75.9 s; alert `http-probing`, `http-bad-user-agent`, `http-cve`, `http-wordpress-scan`, `http-path-traversal-probing` |
| HTTP flood `lab/http-flood`, timeout 45 s | 20.3 s, 22.1 s, 28.0 s (trung bình 23.5 s) |
| HTTP flood, lần ngoại lệ | 6.0 s, chạy ngay sau lần trước, nghi bucket chưa xả hết (chưa kiểm chứng) |
| Nginx `limit_req` cổng 8081, 200 request | 117 mã 302, 83 mã 429 (chặn inline, tức thì) |

Evidence: `evidence/s2-http/`.

Ghi chú: lần chạy đầu với timeout 20 s cho 20.0 s và một lần "Not blocked within 20s" nhưng ban vẫn được tạo sau đó; hai lần này không dùng vào trung bình.

## S3 – Community blocklist (CAPI)
- `cscli capi status`: kết nối thành công; Sharing signals, Pulling community blocklist, Pulling blocklists from the console đều enabled.
- Số decision origin CAPI sau khi restart: 15000.

| Reason | Count |
|---|---|
| http:exploit | 7969 |
| ssh:bruteforce | 5686 |
| http:scan | 1330 |
| http:dos | 10 |
| http:crawl | 5 |

- Trước đó (trước khi vô tình xóa `--all`) có 22618 decision CAPI. Chênh lệch với 15000 chưa được giải thích; cần kiểm tra trước khi viết vào báo cáo.

Evidence: `evidence/s3-share/`.

## Chưa đo
- fail2ban: time-to-ban S1 và so sánh tài nguyên (`lab/optional/fail2ban/`).
- Thời gian lan truyền decision VM2 → VM1 (S3 với VM2).
- Quét cổng (`lab/vm1/portscan-optional.sh`).
