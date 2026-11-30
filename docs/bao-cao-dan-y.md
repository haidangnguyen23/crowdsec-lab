# Dàn ý báo cáo (≤ 20 trang) và danh sách dữ liệu cần thu thập

Đề bài yêu cầu nhóm tự viết báo cáo (AI chỉ hỗ trợ trong quá trình làm). File này chỉ là dàn ý và checklist; không chứa nội dung báo cáo.

## Dàn ý và số trang gợi ý
| Chương | Trang | Ý chính cần viết | Lấy dữ liệu từ |
|---|---|---|---|
| 1. Giới thiệu, mục tiêu | 1 | Bài toán brute force/dò quét; phạm vi lab; tuân thủ lab cô lập | `docs/ke-hoach-nop.md` |
| 2. Kiến trúc và nguyên lý CrowdSec | 4 | Security Engine (acquisition, parsers s00/s01/s02, scenarios leaky bucket), LAPI, bouncer, CAPI, Hub, `cscli`; luồng log → alert → decision → remediation | Tài liệu chính thức CrowdSec; sơ đồ trong `README.md` |
| 3. So sánh giải pháp | 2 | fail2ban, Suricata IPS inline, giải pháp thương mại (WAF cloud, threat feed); tiêu chí: vị trí xử lý, chia sẻ cộng đồng, tài nguyên, chi phí | Số liệu `measure-resources.sh`, time-to-ban của fail2ban |
| 4. Thiết kế và triển khai lab | 3 | Sơ đồ mạng, vai trò VM, script, các điểm cấu hình quan trọng (whitelist, hook `forward`, LAPI) | `lab/`, `crowdsec/` |
| 5. Kịch bản demo và kết quả | 5 | S1, S2, S3: mục tiêu, bước thực hiện, kết quả, ảnh/log | `evidence/`, `docs/kich-ban-demo.md` |
| 6. Đối chiếu TCVN 11930:2017 | 2 | Bảng điều khoản → cấu hình → bằng chứng, mức đáp ứng | `docs/tcvn-11930-doi-chieu.md` |
| 7. Hạn chế và hướng phát triển | 1.5 | Xem danh sách bên dưới | Kết quả thực tế của nhóm |
| 8. Kết luận, tài liệu tham khảo | 1.5 | Tóm tắt, bài học | |

## Số liệu cần đo (bảng trong chương 5 và 3)
- Time-to-ban SSH (S1): 3 lần chạy mỗi công cụ (CrowdSec, fail2ban).
- Số request lọt qua trước khi bị ban (S2) và số mã 429 của `limit_req` (cổng 8081).
- Thời gian lan truyền decision từ VM2 sang VM1 (S3).
- CPU/RAM của `crowdsec` và `fail2ban-server` khi idle và khi bị tấn công.
- Số IP trong community blocklist (CAPI) tại thời điểm demo.

## Hạn chế cần nhóm kiểm chứng và viết lại bằng lời của nhóm
- Xử lý sau khi đọc log, không inline; vài request đầu vẫn lọt.
- Phụ thuộc chất lượng log và parser; sai định dạng log thì không phát hiện.
- Whitelist IP private mặc định gây không ban được trong lab.
- Cần Internet cho CAPI và Hub; lab cô lập làm mất community blocklist.
- Nguy cơ ban nhầm khi nhiều người dùng chung IP (NAT, proxy).
- Phát hiện quét cổng cần cấu hình thêm log iptables/nftables.
- Một số blocklist nâng cao thuộc gói trả phí (kiểm tra lại gói hiện hành trên trang CrowdSec).

## Checklist trước khi nộp
- [ ] Số mục TCVN đã được điền từ bản chuẩn chính thức.
- [ ] Mọi ảnh chụp có thời gian và hostname.
- [ ] Dựng lại lab từ đầu bằng script ít nhất 1 lần và ghi lại các sửa đổi.
- [ ] Cả hai thành viên giải thích được từng file trong repo.
- [ ] Trích dẫn nguồn (docs.crowdsec.net, tài liệu fail2ban, TCVN 11930:2017).
