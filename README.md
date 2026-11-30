# CrowdSec Lab – Đề tài 15, môn Mạng thế hệ mới

Lab triển khai CrowdSec để chặn brute force, phát hiện dò quét/flood HTTP và chia sẻ blocklist. Chỉ dùng trong mạng VMware host-only cô lập.

## Kiến trúc

```mermaid
flowchart LR
  Attacker["Attacker (Kali)"] -->|"SSH/HTTP attack"| VM1
  subgraph VM1 [VM1 Victim + CrowdSec]
    Nginx["nginx + DVWA (docker-compose)"]
    Sshd[sshd]
    Engine["CrowdSec Engine + LAPI :8080"]
    Bouncer["firewall-bouncer-nftables"]
    Nginx --> Engine
    Sshd --> Engine
    Engine --> Bouncer
  end
  VM2["VM2 + CrowdSec agent"] -->|"alerts"| Engine
  Bouncer -->|"decisions"| VM2
  Engine -->|"signals / community blocklist"| CAPI["CrowdSec CAPI (qua card NAT của VM1)"]
  Engine -->|"metrics :6060"| Grafana["Prometheus + Grafana (tùy chọn)"]
```

## Topology thực tế dùng để lấy số liệu (2026-11-28)

```mermaid
flowchart LR
  WSL["Attacker: WSL2 Ubuntu 22.04 (hydra, nmap, nikto, ab)"] -->|"qua NAT của Windows host, VM1 thấy nguồn 192.168.13.1"| Host["Windows host 192.168.13.1"]
  Host -->|"host-only 192.168.13.0/24"| Ens34["VM1 ens34 192.168.13.128"]
  subgraph VM1 [VM1 Ubuntu 22.04: 1 vCPU, 3 GB RAM]
    Ens34 --> Svc["sshd, nginx :80, nginx limit_req :8081"]
    Svc --> Eng["CrowdSec Engine + LAPI"]
    Eng --> Bnc["firewall-bouncer-nftables"]
    Ens33["ens33 192.168.116.128 (NAT)"]
  end
  Ens33 -->|"signals / community blocklist"| CAPI["CrowdSec CAPI"]
```

Khác với mô tả bên trên: chỉ có VM1 (không có VM2), attacker là WSL2 chứ không phải Kali. S3 chỉ kiểm chứng community blocklist từ CAPI.

## Yêu cầu
- VMware: 3 VM Ubuntu 22.04/24.04 (VM1 2 GB, VM2 1 GB) và Kali (attacker). Cả 3 cùng mạng host-only; VM1 thêm card NAT.
- Đặt IP tĩnh host-only cho từng VM, sau đó `cp lab/lab.env.example lab/lab.env` và sửa IP.

## Dựng lab
VM1:
```
git clone <repo-url> && cd crowdsec-lab
cp lab/lab.env.example lab/lab.env
sudo bash lab/vm1/install.sh
sudo bash lab/common/verify.sh
```
VM2: xem mục S3 trong [docs/kich-ban-demo.md](docs/kich-ban-demo.md).
Attacker: cài `hydra nmap nikto wrk bc`, chép `attack/` và `lab/lab.env`.

## Cấu trúc thư mục
| Đường dẫn | Nội dung |
|---|---|
| `lab/vm1/` | install.sh, acquis.yaml, config.yaml.local, docker-compose (nginx + DVWA), nginx conf, enroll-vm2.sh, portscan-optional.sh |
| `lab/vm2/` | install.sh, acquis.yaml, config.yaml.local (agent-only) |
| `lab/common/` | verify.sh, collect-evidence.sh, capi-check.sh |
| `lab/optional/` | fail2ban (so sánh), monitoring (Prometheus + Grafana) |
| `crowdsec/` | profiles.yaml (thời hạn ban 5 phút), scenarios/http-flood.yaml, mẫu cấu hình bouncer |
| `attack/` | script tấn công cho S1, S2, S3 và wordlist |
| `evidence/` | log và ảnh bằng chứng do `collect-evidence.sh` sinh ra |
| `docs/` | kế hoạch nộp, hướng dẫn demo, bảng TCVN, dàn ý báo cáo, checklist video/slide |

## Điểm cấu hình quan trọng
- Gỡ parser `crowdsecurity/whitelists`: mặc định nó bỏ qua IP private (10.x, 172.16.x, 192.168.x, 127.x) nên attacker trong lab sẽ không bị ban. `verify.sh` kiểm tra điều này.
- LAPI nghe `0.0.0.0:8080` để VM2 kết nối; chỉ an toàn vì lab cô lập.
- Bouncer hook cả `input` (sshd trên host) và `forward` (traffic tới container Docker).
- Nginx ghi log ra `/var/log/crowdsec-lab/nginx` để engine trên host đọc.

## Lỗi thường gặp
- Attacker không bị ban: chạy `sudo cscli parsers list`, đảm bảo không còn `crowdsecurity/whitelists`; kiểm tra `sudo cscli metrics` xem có dòng log được parse không.
- Cài bouncer trên VM2 báo lỗi đăng ký LAPI cục bộ: lỗi này vô hại vì cấu hình bouncer bị ghi đè bằng `BOUNCER_KEY`; chạy lại `systemctl restart crowdsec-firewall-bouncer`.
- Không có community blocklist: VM1 chưa có Internet qua card NAT, hoặc `cscli capi register` chưa chạy.

## Lưu ý
- Script được viết theo tài liệu CrowdSec nhưng cần chạy thử trên VM thật; sửa theo phiên bản `cscli version` đang cài.
- Mọi tấn công chỉ thực hiện trong lab cô lập.
