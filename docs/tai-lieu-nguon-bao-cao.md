# Tài liệu nguồn để nhóm viết báo cáo

File này chỉ chứa dữ kiện đã kiểm chứng từ repo, `evidence/` và ảnh trong `docs/images/`. Không có văn xuôi báo cáo. Nhóm tự viết, mục "Nhóm tự trả lời" là các câu cần tự giải thích bằng lời của mình.

## Chương 4: Thiết kế và triển khai lab

### Môi trường
- Windows 10 host (domain fortna.net, có Hyper-V/VBS), VMware Workstation.
- VM1: Ubuntu 22.04, 1 vCPU, 3072 MB RAM, kernel cmdline `nomodeset`.
- CrowdSec v1.8.2; firewall bouncer v0.0.38 (`lab-fw-bouncer`); machine 127.0.0.1 có features `capi,lapi,log_processor` (ảnh `19`, `22`).
- Mạng: `ens33` 192.168.116.128 (NAT, ra Internet và CAPI), `ens34` 192.168.13.128 (host-only, nơi nhận tấn công) (ảnh `17`).
- Dịch vụ: sshd, nginx proxy tới DVWA (docker-compose). Cổng 80 không giới hạn tốc độ; cổng 8081 có `limit_req`.
- Attacker: WSL2 Ubuntu 22.04 trên host Windows. VM1 thấy mọi gói từ attacker với nguồn 192.168.13.1 (đã quan sát trong mọi alert và decision).
- Không có VM2; chia sẻ LAPI giữa hai máy chưa làm.

### Cấu hình lấy từ repo
| Hạng mục | Giá trị | File |
|---|---|---|
| Nguồn log | `/var/log/auth.log` (type syslog); nginx access và error log (type nginx) | `lab/vm1/acquis.yaml` |
| Collections đang bật | base-http-scenarios 1.4, http-cve 3.0, linux 0.4, nginx 0.3, sshd 0.9, whitelist-good-actors 0.4 | ảnh `20` |
| Scenario tự viết | `lab/http-flood`: leaky, `capacity: 40`, `leakspeed: 1s`, `blackhole: 1m`, nhóm theo `source_ip` | `crowdsec/scenarios/http-flood.yaml` |
| Thời hạn ban | `ban` 5 phút cho scope Ip và Range | `crowdsec/profiles.yaml` |
| Bouncer | mode nftables, `update_frequency: 5s`, `deny_action: DROP`, hook `input` và `forward`, priority -10, bảng `crowdsec` và `crowdsec6` | `crowdsec/firewall-bouncer.yaml.tpl` |
| `limit_req` | zone `lab_rate` 10 yêu cầu/giây, `burst=20 nodelay`, trả 429, chỉ ở cổng 8081 | `lab/vm1/nginx/default.conf` |
| Kiểm tra whitelist | parser whitelist IP private phải vắng mặt: `absent - OK` | `lab/common/verify.sh`, ảnh `18` |

### Sự cố đã gặp và cách xử lý
- Soft lockup CPU do VMware chạy cùng Hyper-V: giảm xuống 1 vCPU, 3 GB RAM, thêm `nomodeset`, tắt WSL khi không dùng. Sau đó `dmesg` đếm 0 soft lockup.
- IP nguồn bị NAT thành 192.168.13.1: ban IP này cũng cắt SSH từ host Windows, nên thao tác phải làm ở console VMware.
- Lỡ chạy `cscli decisions delete --all` xóa 22618 decision CAPI: từ đó chỉ xóa theo `--ip 192.168.13.1`.
- Lần đầu thu evidence sai tên (`s2-ssh`), thư mục do root sở hữu nên cần `sudo rm`: đã sửa.

### Nhóm tự trả lời
- Vì sao ban qua nftables ở hook `forward` (traffic tới container Docker)?
- Vì sao phải gỡ parser whitelist IP private trong lab? (tra docs.crowdsec.net để xác nhận cơ chế)
- Vì sao chọn `capacity: 40` và `leakspeed: 1s`?

## Chương 5: Kịch bản và kết quả

### Cách script đo thời gian (quan trọng để diễn giải số liệu)
`attack/common.sh`, hàm `wait_until_blocked`: thử kết nối TCP tới cổng đích (timeout 1 giây mỗi lần, nghỉ 0.5 giây giữa các lần) cho đến khi kết nối thất bại. "Blocked after X seconds" là thời gian từ lúc bắt đầu tấn công đến lúc kết nối bị chặn. Số này gồm: thời gian log được đọc và phân tích, thời gian bouncer lấy decision (chu kỳ 5 giây) và độ chi tiết của vòng thăm dò.

Riêng `s2-http-scan.sh`: bộ đếm bắt đầu trước khi chạy `nmap` (nmap chạy đồng bộ), nên 75.9 giây gồm cả thời gian nmap, không phải time-to-ban thuần.

### S1: SSH brute force (`attack/s1-ssh-bruteforce.sh`, hydra `-t 4 -f`)
| Lần | Giây |
|---|---|
| 1 | 12.8 |
| 2 | 27.7 |
| 3 | 19.1 |
| 4 | 28.8 |
| Trung bình | 22.1 |

- Mỗi lần có hai alert cùng thời điểm: `ssh-bf` và `ssh-slow-bf` (alert ID 4-5, 6-7, 8-9, 33-34).
- Lần 4: decision 47729 `ssh-slow-bf`, 11 events, còn 4m3s; có "1 duplicated entries skipped"; nft set có `192.168.13.1 timeout 4m56s` (`evidence/s1-ssh/20261128-145110/`, ảnh `02`, `03`).
- Ảnh: `01`, `02`, `03`, `04`.

### S2: Dò quét và flood HTTP
| Phép đo | Kết quả | Ảnh |
|---|---|---|
| nmap + nikto (1 lần) | 75.9 giây (gồm thời gian nmap) | `05`, `06` |
| Alert của scan | `http-probing`, `http-bad-user-agent`, `http-cve-2021-41773`, `http-sensitive-files`, `http-admin-interface-probing`, `http-crawl-non_statics`, `http-wordpress-scan`, `http-path-traversal-probing`, `nginx-req-limit-exceeded`, `lab/http-flood` | `05`, `07` |
| Flood `ab -c 20`, timeout 45 giây | 20.3, 22.1, 28.0 giây (trung bình 23.5) | `08`, `09`, `10` |
| Flood lần ngoại lệ | 6.0 giây, chạy khoảng 1 phút sau lần trước | `09` |
| Flood timeout 20 giây | 20.0 giây và "Not blocked within 20s" nhưng alert vẫn tạo sau đó; không đưa vào trung bình | `06` |
| `limit_req` cổng 8081, 200 yêu cầu | 117 mã 302 (DVWA chuyển hướng), 83 mã 429 | `06` |

- Alert `crowdsecurity/nginx-req-limit-exceeded` (ID 13, 26) xuất hiện sau các lần chạy `limit_req`.
- Lần 6.0 giây chưa được giải thích; không viết như một kết luận.

### S3: Community blocklist (CAPI)
- `cscli capi status`: kết nối thành công; Sharing signals, Pulling community blocklist, Pulling blocklists from the console đều enabled (ảnh `11`).
- 15000 decision origin CAPI: `http:exploit` 7969, `ssh:bruteforce` 5686, `http:scan` 1330, `http:dos` 10, `http:crawl` 5 (ảnh `13`, `14`).
- Mẫu decision CAPI có thời hạn còn lại hàng chục đến trăm giờ (`evidence/s3-share/*/decisions-capi.txt`).
- Trước khi vô tình xóa `--all` có 22618 decision CAPI; chênh lệch với 15000 chưa được giải thích. Không đưa con số 22618 vào báo cáo như dữ kiện.

### Nhóm tự trả lời
- Vì sao Nginx chặn tức thì còn CrowdSec chặn sau vài chục giây? Hệ quả với "số yêu cầu lọt qua"?
- Vì sao thời gian S1 dao động từ 12.8 đến 28.8 giây? (chỉ nêu điều có thể kiểm chứng)
- Dữ liệu nào được gửi lên CAPI và rủi ro quyền riêng tư?

## Chương 6: TCVN
Xem `docs/tcvn-11930-doi-chieu.md`. Nhóm đọc lại và tự xác nhận cột "Mức đáp ứng"; đối chiếu số mục với bản chính thức.

## Chương 7: Hạn chế (chỉ nêu điều đã quan sát hoặc đã kiểm chứng)
- Xử lý sau khi đọc log, không inline: vài chục giây đầu vẫn lọt (S1 12.8 đến 28.8 giây; flood 20 đến 28 giây).
- Ban theo IP nguồn; IP nguồn bị NAT nên chặn luôn máy host (192.168.13.1).
- Chỉ một VM; chưa kiểm chứng chia sẻ decision qua LAPI giữa hai máy.
- Attacker là WSL2 thay vì Kali.
- Chưa có số liệu so sánh với fail2ban; so sánh ở chương 3 chỉ định tính.
- Chưa kiểm chứng brute force vào form đăng nhập ứng dụng (DVWA).
- Số lượng decision CAPI nhận được (15000) khác lần trước (22618), chưa giải thích.
- Máy host dùng Hyper-V gây soft lockup trên VMware nếu cấu hình cao hơn 1 vCPU.
- Các hạn chế chung khác (phụ thuộc chất lượng log, cần Internet cho CAPI, gói trả phí) xem `docs/bao-cao-dan-y.md`; cần tra lại docs.crowdsec.net trước khi viết.

## Chương 2, 3, 1, 8
Nhóm tự nghiên cứu từ https://docs.crowdsec.net (kiến trúc: acquisition, parsers, scenarios, LAPI, bouncer, CAPI, Hub), tài liệu fail2ban và Suricata. Repo không cung cấp nội dung cho các chương này.
