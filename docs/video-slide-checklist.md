# Checklist video demo (≤ 10 phút) và trình bày (15 phút)

## Kịch bản video 10 phút
| Thời gian | Nội dung |
|---|---|
| 0:00–1:00 | Giới thiệu đề tài, sơ đồ lab (README), cam kết lab cô lập |
| 1:00–2:00 | Chạy `verify.sh` trên VM1: engine, bouncer, whitelist đã gỡ |
| 2:00–4:00 | S1: hydra tấn công, `cscli decisions list` xuất hiện, SSH bị chặn, in time-to-ban |
| 4:00–6:30 | S2: nikto/wrk, alert `base-http-scenarios` và `lab/http-flood`; so sánh `limit_req` cổng 8081 |
| 6:30–8:30 | S3: `cscli capi status`, `capi-check.sh` (số decision CAPI theo reason), giải thích luồng chia sẻ tín hiệu; nói rõ chưa kiểm chứng chia sẻ LAPI giữa hai VM |
| 8:30–9:30 | Bảng TCVN, hạn chế |
| 9:30–10:00 | Kết luận |

Mẹo: chạy thử trước, mở sẵn nhiều terminal (VM1, VM2, attacker), dùng `watch -n1 cscli decisions list`, tăng cỡ chữ terminal.

## Kịch bản trình bày 15 phút (slide)
| Phút | Slide |
|---|---|
| 0–1 | Đề tài, mục tiêu |
| 1–4 | Kiến trúc và nguyên lý CrowdSec |
| 4–6 | So sánh fail2ban, Suricata, thương mại |
| 6–8 | Kiến trúc lab và triển khai |
| 8–11 | Kết quả 3 kịch bản (số liệu, ảnh) |
| 11–13 | TCVN 11930:2017 |
| 13–14 | Hạn chế |
| 14–15 | Kết luận, hỏi đáp |

## Chuẩn bị Q&A
- Vì sao ban qua nftables ở hook `forward`? (traffic tới container Docker không đi qua `input`)
- Leaky bucket `capacity` và `leakspeed` nghĩa là gì, vì sao chọn 40 và 1s?
- Vì sao phải gỡ parser whitelists trong lab?
- Khác biệt với fail2ban và với `limit_req`?
- Dữ liệu nào được gửi lên CAPI và rủi ro quyền riêng tư?
