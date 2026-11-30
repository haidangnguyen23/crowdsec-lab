::: {custom-style="CoverHeader"}
`<w:r><w:pict xmlns:v="urn:schemas-microsoft-com:vml" xmlns:o="urn:schemas-microsoft-com:office:office"><v:rect id="CoverFrame" o:allowincell="f" style="position:absolute;margin-left:56.7pt;margin-top:19.8pt;width:481.9pt;height:796.5pt;z-index:-251658240;mso-position-horizontal-relative:page;mso-position-vertical-relative:page" filled="f" stroked="t" strokecolor="#032233" strokeweight="1pt"/></w:pict></w:r>`{=openxml}ĐẠI HỌC BÁCH KHOA HÀ NỘI
:::

::: {custom-style="CoverHeader"}
TRƯỜNG CÔNG NGHỆ THÔNG TIN VÀ TRUYỀN THÔNG
:::

::: {custom-style="CoverHeader"}
\-\-\-o0o\-\-\-
:::

::: {custom-style="CoverLogo"}
![](images/logo-hust.jpg){width=4.4cm height=6.4cm}
:::

::: {custom-style="CoverSubject"}
HỌC PHẦN: MẠNG THẾ HỆ MỚI
:::

::: {custom-style="CoverLabel"}
BÁO CÁO BÀI TẬP LỚN GIỮA KỲ
:::

::: {custom-style="CoverTitle"}
ĐỀ TÀI 15: CROWDSEC\
CHỐNG DÒ QUÉT, BRUTE FORCE
:::

::: {custom-style="CoverMeta"}
Giảng viên hướng dẫn: [Họ tên giảng viên]
:::

::: {custom-style="CoverGroup"}
Nhóm thực hiện
:::

+------------------------------+------------------+
| [Họ và tên thành viên 1]     | [MSSV 1]         |
+------------------------------+------------------+
| [Họ và tên thành viên 2]     | [MSSV 2]         |
+------------------------------+------------------+

```{=openxml}
<w:p><w:pPr><w:spacing w:before="0" w:after="0"/><w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1418" w:bottom="1134" w:left="1418" w:header="709" w:footer="709" w:gutter="0"/></w:sectPr></w:pPr></w:p>
```

```{=openxml}
<w:p><w:pPr><w:pStyle w:val="TocTitle"/></w:pPr><w:r><w:t>MỤC LỤC</w:t></w:r></w:p>
<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r><w:r><w:instrText xml:space="preserve"> TOC \o "1-2" \h \z \u </w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>Nhấp chuột phải vào đây và chọn Update Field để cập nhật mục lục.</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```

# CHƯƠNG 1. GIỚI THIỆU

## 1.1. Bối cảnh

Máy chủ mở dịch vụ ra Internet thường xuyên bị thử mật khẩu hàng loạt vào SSH, bị dò quét đường dẫn và lỗ hổng web, hoặc bị gửi lượng lớn yêu cầu HTTP. Các hành vi này xuất phát từ một số địa chỉ nguồn, lặp lại nhiều lần trong thời gian ngắn và để lại dấu vết trong nhật ký hệ thống.

Cách phòng thủ truyền thống gồm tường lửa tĩnh, fail2ban chạy cục bộ và hệ thống ngăn chặn xâm nhập dựa trên chữ ký. CrowdSec phát hiện hành vi từ nhật ký bằng các kịch bản (scenario), tách phần phát hiện khỏi phần thực thi và cho phép các máy chia sẻ danh sách địa chỉ độc hại với cộng đồng.

## 1.2. Mục tiêu

Đề tài có năm mục tiêu: (1) tìm hiểu kiến trúc và nguyên lý của CrowdSec; (2) dựng lab lặp lại được bằng script và lưu trên Git; (3) thực hiện ba kịch bản: chặn brute force SSH (S1), phát hiện dò quét và flood HTTP kèm đối chiếu với giới hạn tốc độ của Nginx (S2), nhận danh sách chặn cộng đồng (S3); (4) so sánh với fail2ban, Suricata IPS và giải pháp thương mại; (5) đối chiếu các yêu cầu kỹ thuật của TCVN 11930:2017 với cấu hình và bằng chứng của lab.

## 1.3. Phạm vi và nguyên tắc an toàn

Toàn bộ tấn công chạy trong mạng ảo host-only 192.168.13.0/24 và chỉ nhắm vào máy ảo của nhóm. Card mạng NAT của máy ảo nạn nhân chỉ dùng để liên lạc với Central API của CrowdSec. Nhóm không tấn công hệ thống nào bên ngoài lab.

# CHƯƠNG 2. KIẾN TRÚC VÀ NGUYÊN LÝ HOẠT ĐỘNG CỦA CROWDSEC

## 2.1. Tổng quan

CrowdSec là phần mềm mã nguồn mở phát hiện hành vi bất thường từ nhật ký và chặn nguồn gây ra hành vi đó. Hệ thống gồm ba thành phần. Security Engine, gồm Log Processor và Local API (LAPI), làm nhiệm vụ phát hiện. Các Remediation Component (gọi là bouncer) thực thi việc chặn ở tường lửa, máy chủ web hoặc proxy. Central API (CAPI) do CrowdSec vận hành để trao đổi thông tin giữa các cài đặt [1][3][4]. Việc tách phát hiện khỏi thực thi cho phép một engine phục vụ nhiều bouncer, và nhiều máy cùng gửi cảnh báo về một LAPI.

## 2.2. Log Processor

Log Processor đọc nhật ký, chuẩn hóa, làm giàu thông tin, theo dõi các mẫu cần quan tâm và đẩy cảnh báo (alert) sang LAPI [1].

Nguồn nhật ký được khai báo trong tệp acquisition (`acquis.yaml`) với loại nguồn (tệp, journald, docker, syslog...) và nhãn `type` để chọn parser tương ứng [1]. Lab đọc hai nguồn: `/var/log/auth.log` (nhãn `syslog`) và nhật ký truy cập, nhật ký lỗi của Nginx (nhãn `nginx`).

Parser xử lý qua ba giai đoạn: `s00-raw` chuẩn hóa dòng nhật ký, `s01-parse` trích các trường theo từng ứng dụng, `s02-enrich` bổ sung ngữ cảnh như vị trí địa lý và ASN [1]. Ở giai đoạn cuối, parser `crowdsecurity/whitelists` mặc định loại các sự kiện từ dải địa chỉ riêng (127.0.0.0/8, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 và `::1`) trước khi tới scenario [5].

Scenario mô tả hành vi cần phát hiện bằng thuật toán leaky bucket. Bộ lọc `filter` quyết định sự kiện có được đổ vào xô hay không; biểu thức `groupby` chia xô theo khóa, thường là `source_ip` nên mỗi IP có một xô riêng; hai tham số `capacity` (sức chứa) và `leakspeed` (tốc độ rò) quyết định lúc xô tràn. Khi xô tràn, kết quả đi qua bước ngoại lệ post-overflow rồi trở thành alert [2]. Ngoài loại `leaky`, CrowdSec còn có loại `trigger` (tràn ngay khi có một sự kiện) và `counter` (đếm theo chu kỳ) [7]. Parser, scenario và enricher của cùng một ứng dụng được gom thành collection, phân phối qua Hub và quản lý bằng công cụ `cscli` [1].

## 2.3. Local API và profile

LAPI cho phép Log Processor đẩy alert và decision vào cơ sở dữ liệu, cho phép bouncer lấy decision và cho phép `cscli` quản lý dữ liệu [3]. Profile là tập quy tắc, xử lý theo thứ tự khai báo, quyết định một alert sinh ra decision, thông báo hay chỉ ghi nhận [3]. Trong lab, profile `default_ip_remediation` sinh decision `ban` thời hạn 5 phút cho mọi alert có `remediation: true` ở phạm vi IP.

## 2.4. Remediation Component

Lab dùng `crowdsec-firewall-bouncer-nftables`. Bouncer xác thực với LAPI bằng khóa API, hỏi LAPI định kỳ (`update_frequency: 5s`) và đưa địa chỉ bị ban vào tập (set) nftables. Chuỗi luật của bouncer loại bỏ gói tin có địa chỉ nguồn nằm trong tập này.

## 2.5. Central API và community blocklist

Khi một scenario kích hoạt, engine gửi lên CAPI tín hiệu (signal) gồm tên, mã băm và phiên bản scenario, thời điểm, mã máy và địa chỉ IP vi phạm kèm thông tin địa lý nếu có [6][12]. Nhật ký thô không nằm trong dữ liệu này; theo câu hỏi thường gặp của CrowdSec, dữ liệu tối thiểu là IP, scenario và thời điểm [6]. Đổi lại, engine nhận Community Blocklist, danh sách IP độc hại được điều chỉnh theo các hành vi mà engine báo cáo [4].

Kích thước danh sách phụ thuộc gói dịch vụ: bản Lite tối đa 3.000 IP cho người dùng miễn phí không đóng góp thường xuyên, bản Community 15.000 IP cho người dùng miễn phí đóng góp thường xuyên, bản Premium tối đa 60.000 IP cho người dùng trả phí. Chỉ tín hiệu từ scenario nguyên bản của Hub được tính là đóng góp; scenario tự viết hoặc đã sửa không được tính [4].

## 2.6. Luồng xử lý

Hình 2.1 tóm tắt luồng từ nhật ký đến chặn gói tin. Dòng nhật ký đi qua acquisition và ba giai đoạn parser, rồi vào xô của scenario theo từng IP. Khi xô tràn, Log Processor gửi alert sang LAPI; profile biến alert thành decision; bouncer lấy decision và đưa IP vào tập nftables, từ đó gói tin của IP này bị loại bỏ. Song song, LAPI trao đổi tín hiệu và blocklist với CAPI.

![Hình 2.1. Luồng xử lý của CrowdSec trong lab](images/fig-2-1-pipeline.png){width=15.5cm}

Luồng này xử lý sau khi nhật ký đã được ghi (out-of-band), nên các yêu cầu đầu tiên của kẻ tấn công vẫn tới được dịch vụ trước khi decision có hiệu lực. Chương 5 đo độ trễ này.

# CHƯƠNG 3. SO SÁNH VỚI CÁC GIẢI PHÁP KHÁC

Bảng 3.1 so sánh CrowdSec với ba nhóm giải pháp theo năm tiêu chí. Số liệu của fail2ban và Suricata không được đo trong lab của nhóm, vì vậy so sánh ở đây mang tính định tính.

| Tiêu chí | fail2ban | CrowdSec | Suricata (IPS inline) | Giải pháp thương mại (WAF đám mây, nguồn tin đe dọa) |
|---|---|---|---|---|
| Vị trí xử lý | Đọc nhật ký sau sự kiện, chặn bằng tường lửa [8] | Đọc nhật ký sau sự kiện, chặn bằng bouncer [1][3] | Trên đường đi của gói tin (NFQUEUE hoặc AF_PACKET) [9] | Trước khi lưu lượng tới máy chủ |
| Cơ chế phát hiện | Biểu thức chính quy `failregex`; ban khi đủ `maxretry` lần trong `findtime` (mặc định 5 lần trong 10 phút) [8] | Scenario hành vi theo leaky bucket [2] | Luật dựa trên chữ ký; hành động `drop` hoặc `reject` [9] | Tùy nhà cung cấp |
| Chia sẻ cộng đồng | Không có danh sách cộng đồng tích hợp | Có, qua CAPI (3.000, 15.000 hoặc 60.000 IP) [4] | Không tích hợp, dùng bộ luật bên ngoài | Thường có trong dịch vụ |
| Tài nguyên, chi phí | Nhẹ, chạy ngay trên máy chủ | Nhẹ đến trung bình; có gói miễn phí và trả phí [4] | Kiểm tra từng gói nên thường nặng hơn (chưa đo) | Trả phí theo gói |
| Phạm vi | Dịch vụ có nhật ký trên chính máy | Dịch vụ có nhật ký; nhiều máy dùng chung một LAPI [3] | Mọi lưu lượng qua điểm đặt | Dịch vụ đứng sau nhà cung cấp |

: Bảng 3.1. So sánh định tính các giải pháp

Điểm khác biệt chính của CrowdSec so với fail2ban là chia sẻ cộng đồng và việc tách phát hiện khỏi thực thi: một LAPI nhận alert từ nhiều máy và nhiều bouncer ở các tầng khác nhau dùng chung decision [3]. So với Suricata chạy inline, cả CrowdSec và fail2ban chặn sau khi nhật ký được ghi nên không loại được các yêu cầu đầu tiên, nhưng không phải kiểm tra từng gói và hiểu được ngữ cảnh ứng dụng qua nhật ký. WAF đám mây và giới hạn tốc độ trong máy chủ web chặn được trước khi yêu cầu vào ứng dụng, nhưng chỉ bảo vệ dịch vụ nằm sau chúng. Các giải pháp này bổ sung cho nhau hơn là thay thế nhau; mục 5.3.3 đo sự khác biệt giữa CrowdSec và `limit_req` của Nginx.

# CHƯƠNG 4. THIẾT KẾ VÀ TRIỂN KHAI LAB

## 4.1. Mô hình lab

Lab gồm một máy ảo nạn nhân VM1 (Ubuntu 22.04, 1 vCPU, 3 GB RAM) chạy trên VMware Workstation, cài CrowdSec v1.8.2 và firewall bouncer v0.0.38. VM1 chạy sshd và Nginx (cổng 80 và 8081) làm proxy tới ứng dụng DVWA trong Docker. Máy tấn công là WSL2 Ubuntu 22.04 trên cùng máy host Windows, dùng hydra, nmap, nikto, ApacheBench và curl. VM1 có hai card mạng: `ens34` (192.168.13.128, host-only) nhận tấn công và `ens33` (192.168.116.128, NAT) chỉ dùng để liên lạc với CAPI. Do lưu lượng từ WSL2 đi qua NAT của Windows, VM1 luôn thấy địa chỉ nguồn là 192.168.13.1.

![Hình 4.1. Sơ đồ lab](images/fig-4-1-topology.png){width=15.5cm}

![Hình 4.2. Cấu hình mạng của VM1](images/17-network.png){width=13.5cm}

## 4.2. Cấu hình chính

Bảng 4.1 liệt kê các cấu hình quan trọng nhất; tệp nguồn nằm trong thư mục `crowdsec/` và `lab/` của repo.

| Hạng mục | Cấu hình | Lý do |
|---|---|---|
| Nguồn nhật ký | `auth.log` (syslog); nhật ký truy cập và lỗi của Nginx | Cung cấp sự kiện cho scenario SSH và HTTP |
| Collection | `linux`, `sshd`, `nginx`, `base-http-scenarios`, `http-cve`, `whitelist-good-actors` | Parser và scenario cho SSH và HTTP |
| Scenario tự viết | `lab/http-flood`: leaky bucket, `capacity: 40`, `leakspeed: 1s`, `blackhole: 1m`, nhóm theo `source_ip` | Phát hiện một IP gửi yêu cầu HTTP nhanh hơn một yêu cầu mỗi giây khi xô vượt 40 sự kiện |
| Profile | Decision `ban` 5 phút cho phạm vi IP và Range | Đủ ngắn để chạy lặp lại các lần đo |
| Bouncer | nftables; `update_frequency: 5s`; `deny_action: DROP`; hook `input` và `forward`; độ ưu tiên `filter - 10` | Chặn trước các luật khác và bao phủ cả lưu lượng tới container |
| Whitelist IP riêng | Gỡ parser `crowdsecurity/whitelists`; `verify.sh` kiểm tra kết quả `absent - OK` | Máy tấn công có địa chỉ riêng nên nếu không gỡ, mọi sự kiện bị bỏ qua |
| `limit_req` | Vùng `lab_rate` 10 yêu cầu/giây, `burst=20 nodelay`, trả mã 429, chỉ ở cổng 8081 | Đối chứng chặn inline với CrowdSec |

: Bảng 4.1. Cấu hình chính của lab

Bouncer gắn vào cả hook `input` và `forward` vì Nginx chạy trong container Docker với cổng được publish: gói tin tới dịch vụ được chuyển địa chỉ đích (DNAT) rồi đi qua chuỗi `forward` thay vì `input`. Nếu chỉ gắn vào `input`, các IP bị ban vẫn truy cập được dịch vụ trong container. Tập luật nftables thu từ VM1 có hai chuỗi `crowdsec-chain-input` và `crowdsec-chain-forward`, mỗi chuỗi loại bỏ gói có `ip saddr` thuộc hai tập `crowdsec-blacklists-crowdsec` (ban cục bộ) và `crowdsec-blacklists-CAPI` (blocklist cộng đồng).

## 4.3. Triển khai và kiểm tra

Lab được dựng bằng `lab/vm1/install.sh`. Script `lab/common/verify.sh` kiểm tra dịch vụ, phiên bản, parser whitelist, collection, nguồn dữ liệu, bouncer, machine, trạng thái CAPI và các bảng nftables (Hình 4.3). Các script trong `attack/` thực hiện tấn công và đo thời gian; `lab/common/collect-evidence.sh` thu alert, decision, metrics, tập luật nftables và nhật ký vào thư mục `evidence/`.

![Hình 4.3. Kết quả verify.sh (phần cuối) và danh sách scenario, trong đó `lab/http-flood` ở trạng thái enabled,local](images/22-verify-tail-scenarios.png){width=15.5cm}

## 4.4. Sự cố gặp phải

Máy host dùng Hyper-V song song với VMware nên máy ảo bị treo CPU (soft lockup) khi cấu hình lớn; nhóm giảm VM xuống 1 vCPU và 3 GB RAM, thêm tham số kernel `nomodeset` và tắt WSL khi không tấn công, sau đó `dmesg` không còn ghi nhận lỗi này. Khi địa chỉ 192.168.13.1 bị ban, phiên SSH từ máy host cũng bị ngắt nên các thao tác sau tấn công phải làm trên console VMware. Lệnh `cscli decisions delete --all` từng xóa cả decision từ CAPI (khoảng 22 nghìn); từ đó nhóm chỉ xóa theo `--ip 192.168.13.1` và khởi động lại CrowdSec để nạp lại danh sách.

# CHƯƠNG 5. KỊCH BẢN DEMO VÀ KẾT QUẢ

## 5.1. Phương pháp đo

Các script trong `attack/` thử kết nối TCP tới cổng đích (timeout 1 giây mỗi lần, nghỉ 0,5 giây giữa các lần) cho đến khi kết nối thất bại, rồi in "Blocked after X seconds". Giá trị này là thời gian từ lúc bắt đầu tấn công đến lúc gói tin bị loại bỏ. Nó gồm độ trễ đọc và phân tích nhật ký, chu kỳ lấy decision của bouncer (5 giây) và độ chi tiết của vòng thăm dò (khoảng 1,5 giây); nhóm không tách riêng từng thành phần.

## 5.2. Kịch bản S1: brute force SSH

Từ WSL2, hydra tấn công 192.168.13.128 cổng 22 với bảy tên người dùng và ba mươi mật khẩu (210 cặp), tham số `-t 4 -f`. Bảng 5.1 là thời gian đến khi cổng 22 bị chặn trong bốn lần chạy.

| Lần | 1 | 2 | 3 | 4 | Trung bình |
|---|---|---|---|---|---|
| Thời gian (giây) | 12,8 | 27,7 | 19,1 | 28,8 | 22,1 |

: Bảng 5.1. Thời gian đến khi bị chặn của S1

Mỗi lần tấn công sinh hai alert gần như đồng thời, `crowdsecurity/ssh-bf` và `crowdsecurity/ssh-slow-bf` (alert ID 4 và 5, 6 và 7, 8 và 9, 33 và 34). Ở lần 4, `cscli decisions list` hiển thị decision 47729 với lý do `ssh-slow-bf`, 11 sự kiện, còn 4 phút 3 giây, kèm ghi chú "1 duplicated entries skipped": hai alert cùng sinh decision `ban` cho một IP và công cụ chỉ hiển thị một dòng. Tập nftables thu cùng lúc chứa `192.168.13.1` với timeout 4 phút 56 giây, và việc chặn áp dụng cho mọi cổng chứ không riêng cổng 22.

![Hình 5.1. S1, ba lần chạy đầu: kết quả trên máy tấn công và decision trên VM1](images/01-s1-run1-3-wsl-vm1.png){width=15.5cm}

Thời gian dao động từ 12,8 đến 28,8 giây giữa các lần chạy cùng cấu hình. Nhóm chưa xác định nguyên nhân; các yếu tố có thể đóng góp là độ trễ đọc nhật ký, chu kỳ 5 giây của bouncer và tài nguyên 1 vCPU.

## 5.3. Kịch bản S2: dò quét, flood HTTP và so sánh với `limit_req`

### 5.3.1. Dò quét web

Script `attack/s2-http-scan.sh` chạy nmap (`-sV -p 22,80,8081 --script http-enum`) rồi nikto (`-maxtime 90s`) vào VM1 và chờ cổng 80 bị chặn. Cổng 80 bị chặn sau 75,9 giây; bộ đếm bắt đầu trước khi chạy nmap và nmap chạy đồng bộ, nên con số này gồm cả thời gian chạy nmap chứ không phải thời gian phát hiện thuần. CrowdSec sinh nhiều alert trong lượt này, gồm `http-bad-user-agent`, `http-cve-2021-41773`, `http-probing`, `http-crawl-non_statics`, `http-admin-interface-probing`, `http-sensitive-files`, `http-technology-probing`, `http-wordpress-scan`, `http-path-traversal-probing` và `lab/http-flood` (Hình 5.2).

![Hình 5.2. S2, dò quét: kết quả trên máy tấn công và danh sách alert trên VM1](images/05-s2-scan-wsl-vm1.png){width=15.5cm}

### 5.3.2. HTTP flood

Script `attack/s2-http-flood.sh` dùng ApacheBench với 20 kết nối đồng thời vào cổng 80. Scenario `lab/http-flood` (`capacity: 40`, `leakspeed: 1s`) làm xô của một IP tràn khi sự kiện đổ vào nhanh hơn tốc độ rò và vượt 40. Bảng 5.2 là các lần chạy với timeout 45 giây.

| Lần chạy | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Thời gian (giây) | 20,3 | 22,1 | 6,0 | 28,0 |

: Bảng 5.2. Thời gian đến khi bị chặn của flood

Lần 3 chạy khoảng một phút sau lần 2 và cho kết quả nhanh bất thường; nhóm chưa giải thích được và loại khỏi trung bình. Ba lần còn lại có trung bình khoảng 23,5 giây. Hai lần chạy trước đó dùng timeout 20 giây cho kết quả 20,0 giây (đúng bằng timeout) và "Not blocked within 20s"; vì không phân biệt được ban xảy ra sát ngưỡng hay sau ngưỡng, nhóm đặt timeout 45 giây cho các lần sau và không dùng hai kết quả này. Decision lúc thu evidence có 43 sự kiện (Hình 5.3, Hình 5.4).

![Hình 5.3. S2, tổng hợp các lần chạy trên máy tấn công: S1 lần 3, dò quét, flood và `limit_req`](images/06-s2-summary-wsl.png){width=14.5cm}

![Hình 5.4. S2, flood: các lần chạy và alert `lab/http-flood` trên VM1](images/09-s2-flood-runs-4-5.png){width=15.5cm}

### 5.3.3. So sánh với `limit_req` của Nginx

Cổng 8081 của Nginx bật `limit_req` (10 yêu cầu/giây, `burst=20 nodelay`, trả mã 429). Script `attack/s2-nginx-limit-req-compare.sh` gửi tuần tự 200 yêu cầu bằng curl: 117 yêu cầu nhận mã 302 (được chuyển tới DVWA) và 83 yêu cầu nhận mã 429 (bị từ chối ngay), như Hình 5.3.

| Đặc điểm | Nginx `limit_req` (cổng 8081) | CrowdSec (cổng 80) |
|---|---|---|
| Vị trí xử lý | Trong Nginx, ngay khi nhận yêu cầu | Đọc nhật ký sau khi yêu cầu xảy ra, chặn bằng nftables |
| Phản ứng | Tức thì: 83 trong 200 yêu cầu bị trả 429 | Trễ 20 đến 28 giây trước khi chặn |
| Đơn vị chặn | Từng yêu cầu vượt ngưỡng | Toàn bộ IP nguồn, mọi cổng, trong 5 phút |
| Phạm vi | Vùng và cổng được cấu hình | Mọi dịch vụ có nhật ký được đọc |

: Bảng 5.3. Chặn inline và chặn sau phân tích nhật ký

Hai cơ chế kết hợp được với nhau: khi `limit_req` từ chối yêu cầu, Nginx ghi cảnh báo vào error log và scenario `crowdsecurity/nginx-req-limit-exceeded` biến các dòng này thành alert (alert ID 13 và 26 trong evidence). `limit_req` giữ tải ngay lập tức, CrowdSec nâng việc từ chối từng yêu cầu thành chặn cả IP. Nhóm chưa đo số yêu cầu lọt qua trước khi CrowdSec chặn, vì script dừng tiến trình tấn công ngay khi phát hiện bị chặn.

## 5.4. Kịch bản S3: community blocklist

Sau khi khởi động lại CrowdSec, nhóm chạy `cscli capi status` và `lab/common/capi-check.sh`. Kết nối CAPI thành công; chia sẻ tín hiệu, nhận community blocklist và nhận blocklist từ console đều được bật (Hình 5.5). Engine nhận 15.000 decision có nguồn `CAPI`, gồm `http:exploit` 7.969, `ssh:bruteforce` 5.686, `http:scan` 1.330, `http:dos` 10 và `http:crawl` 5 (Hình 5.6). Số lượng này khớp với hạn mức 15.000 IP của bản Community Blocklist [4]. Các decision mẫu có thời hạn còn lại khoảng 45 đến 166 giờ. Tập luật nftables thu cùng lúc chứa các địa chỉ này (ví dụ 185.220.101.100, lý do `ssh:bruteforce`) trong tập `crowdsec-blacklists-CAPI`, nên bouncer đang thực thi danh sách cộng đồng.

![Hình 5.5. S3, trạng thái kết nối CAPI](images/11-s3-capi-status.png){width=13cm}

![Hình 5.6. S3, mẫu decision CAPI và thống kê theo lý do (hostname vm1, kèm ngày giờ)](images/14-s3-capi-sample-hostname.png){width=13cm}

Lab chứng minh được luồng nhận và thực thi danh sách chặn cộng đồng. Chiều ngược lại, tức tín hiệu của lab có xuất hiện trên CAPI hay không, chưa được kiểm chứng. Scenario `lab/http-flood` là scenario tự viết nên theo tài liệu CAPI, tín hiệu của nó không được tính là đóng góp [4]. Kịch bản chia sẻ decision giữa hai máy qua LAPI chưa được thực hiện (mục 7.1).

# CHƯƠNG 6. ĐỐI CHIẾU TCVN 11930:2017

TCVN 11930:2017 quy định yêu cầu cơ bản về an toàn hệ thống thông tin theo cấp độ. Phần yêu cầu kỹ thuật chia thành bốn nhóm: an toàn mạng, máy chủ, ứng dụng và dữ liệu. Mục 6 của tiêu chuẩn áp dụng cho hệ thống cấp độ 2 và mục 7 cho cấp độ 3 [10]. Bảng 6.1 đối chiếu các yêu cầu mà CrowdSec trong lab đáp ứng được một phần, theo ba mức: "Một phần", "Hỗ trợ" (cần công cụ khác để đáp ứng đủ) và "Chưa kiểm chứng".

| Mục chuẩn | Yêu cầu (tóm tắt) | Cấu hình trong lab | Bằng chứng | Mức đáp ứng |
|---|---|---|---|---|
| 6.2.1.5 a); 7.2.1.5 a) | Có phương án phòng chống xâm nhập bảo vệ vùng DMZ và máy chủ nội bộ (cấp 2), các vùng mạng (cấp 3) | Bouncer nftables; collection `linux`, `nginx`, `base-http-scenarios` | `evidence/s2-http`: `alerts.txt`, `nft-ruleset.txt` | Một phần: chặn theo IP dựa trên nhật ký, không phải IPS inline, không thiết kế vùng mạng |
| 6.2.1.5 b); 7.2.1.5 b) | Định kỳ cập nhật cơ sở dữ liệu dấu hiệu tấn công (signatures) | Community blocklist từ CAPI; scenario và parser từ Hub | `evidence/s3-share`: `capi-status.txt`, `decisions-capi.txt` | Hỗ trợ: blocklist là danh sách IP, không phải chữ ký; cập nhật Hub định kỳ chưa kiểm chứng |
| 6.2.1.2 b); 7.2.1.2 b), đ) | Kiểm soát truy cập từ ngoài theo dịch vụ, chặn truy cập không được phép; giới hạn kết nối đồng thời từ một nguồn (chỉ cấp 3, mục đ) | Decision `ban` ở nftables; `limit_req` cổng 8081 | `evidence/s1-ssh`: `decisions.txt`, `nft-ruleset.txt`; Hình 5.3 | Một phần: `limit_req` giới hạn tốc độ yêu cầu, không phải số kết nối đồng thời |
| 6.2.1.4 a); 7.2.1.4 a) | Ghi nhật ký trên thiết bị hệ thống; cấp 3 gồm thời gian kết nối, IP và cổng, hành động cho phép hoặc ngăn chặn, thông tin cảnh báo | Alert và decision có thời điểm, IP nguồn, hành động ban; metrics | `evidence/*`: `alerts.json`, `metrics.txt` | Hỗ trợ: chưa đáp ứng lưu trữ tối thiểu 3 tháng và quản lý tập trung (7.2.1.4 c, đ) |
| 7.2.2.1 d), đ) (chỉ cấp 3) | Hạn chế số lần đăng nhập sai với một tài khoản; vô hiệu hóa tài khoản nếu sai nhiều lần | Scenario `ssh-bf`, `ssh-slow-bf` | `evidence/s1-ssh`: `alerts.txt`; Bảng 5.1 | Một phần: chặn theo IP nguồn, không theo tài khoản và không khóa tài khoản |
| 6.2.2.4 b); 7.2.2.4 b) | Dùng tường lửa của hệ điều hành để cấm truy cập trái phép tới máy chủ | Bouncer tạo bảng `crowdsec`, `crowdsec6` | `evidence/*`: `nft-ruleset.txt`, `bouncers.txt` | Một phần: chỉ cấm IP bị phát hiện, không thay thế chính sách tường lửa tổng thể |
| 6.2.2.3 a); 7.2.2.3 a) | Ghi nhật ký máy chủ gồm thông tin kết nối, đăng nhập, lỗi | Đọc `/var/log/auth.log` | `evidence/*`: `auth-log-tail.txt` | Hỗ trợ: CrowdSec đọc chứ không tạo nhật ký; chưa đáp ứng thời gian lưu |
| 6.2.3.3 a); 7.2.3.3 a) | Ghi nhật ký truy cập ứng dụng | Đọc nhật ký Nginx | `evidence/*`: `nginx-access-tail.txt` | Hỗ trợ |
| 6.2.3.1 d); 7.2.3.1 d) | Hạn chế số lần đăng nhập sai ở ứng dụng | Chưa có kịch bản brute force vào form đăng nhập DVWA | Không có | Chưa kiểm chứng |

: Bảng 6.1. Đối chiếu TCVN 11930:2017, cấu hình và bằng chứng

CrowdSec chỉ đáp ứng một phần các yêu cầu về phòng chống xâm nhập và hỗ trợ ghi nhận nhật ký. Chuẩn còn yêu cầu thiết kế vùng mạng, đồng bộ thời gian, lưu nhật ký tập trung từ 1 đến 3 tháng và phân quyền; các nội dung này nằm ngoài phạm vi lab. Các mục kỹ thuật 6.2 và 7.2 không có nhóm yêu cầu riêng về chia sẻ thông tin đe dọa; nội dung gần nhất là cập nhật dấu hiệu tấn công (6.2.1.5 b và 7.2.1.5 b).

# CHƯƠNG 7. HẠN CHẾ VÀ HƯỚNG PHÁT TRIỂN

## 7.1. Hạn chế

Về cơ chế phát hiện, CrowdSec xử lý sau khi ghi nhật ký nên các yêu cầu đầu vẫn lọt qua; độ trễ đo được là 12,8 đến 28,8 giây ở S1 và 20,3 đến 28,0 giây ở flood. Công cụ phụ thuộc chất lượng nhật ký và parser: sai định dạng nhật ký thì scenario không nhận được sự kiện. Việc ban theo IP nguồn dễ chặn nhầm khi nhiều người dùng chung một IP; trong lab, địa chỉ 192.168.13.1 của máy host bị ban nên phiên SSH từ host cũng bị ngắt. Parser whitelist mặc định loại địa chỉ riêng, nên lab phải gỡ parser này để ban được máy tấn công, còn môi trường thật nên giữ.

Về Central API, cần kết nối Internet cho CAPI và Hub, nên lab cô lập hoàn toàn sẽ không có community blocklist. Kích thước danh sách phụ thuộc gói và việc đóng góp tín hiệu; scenario tự viết không được tính [4]. Engine gửi metadata (IP, tên scenario, thời điểm, mã máy) ra máy chủ bên ngoài, điều cần cân nhắc khi có yêu cầu riêng tư cao [6][12]. Số decision CAPI cũng khác nhau giữa hai lần nạp (khoảng 22 nghìn trước khi xóa, 15.000 sau khi khởi động lại) mà nhóm chưa giải thích được.

Về phạm vi lab, chỉ có một máy ảo nên chưa kiểm chứng chia sẻ decision qua LAPI giữa hai máy; máy tấn công là WSL2 nên mọi tấn công mang cùng một địa chỉ nguồn. Cỡ mẫu nhỏ (S1 bốn lần, flood ba lần hợp lệ) và chạy trên 1 vCPU. Nhóm chưa so sánh bằng số liệu với fail2ban, chưa đo CPU và RAM, chưa đo số yêu cầu lọt qua trước khi bị chặn, chưa thử brute force vào form đăng nhập ứng dụng và chưa thử phát hiện quét cổng, vốn cần cấu hình thêm nhật ký nftables.

## 7.2. Hướng phát triển

Nhóm có thể dựng thêm VM2 chạy agent kết nối LAPI của VM1 để đo thời gian lan truyền decision; đo fail2ban và tài nguyên của hai công cụ trong cùng điều kiện; thêm bouncer ở tầng Nginx để giảm thiệt hại trong khoảng trễ trước khi decision có hiệu lực; và bổ sung giám sát bằng Prometheus, Grafana cùng việc lưu nhật ký tập trung để tiến gần hơn yêu cầu của chuẩn.

# CHƯƠNG 8. KẾT LUẬN

Nhóm đã dựng lab CrowdSec trên một máy ảo Ubuntu, thực hiện ba kịch bản và thu bằng chứng cho từng kịch bản. Ở S1, CrowdSec chặn brute force SSH sau 12,8 đến 28,8 giây (trung bình 22,1 giây). Ở S2, nó phát hiện dò quét web và flood HTTP, chặn flood sau khoảng 20 đến 28 giây; so với `limit_req`, chặn sau phân tích nhật ký chậm hơn nhưng loại cả IP trên mọi cổng, còn chặn inline tức thì nhưng chỉ theo từng yêu cầu. Ở S3, engine nhận 15.000 decision từ community blocklist và bouncer nạp chúng vào nftables.

CrowdSec gọn nhẹ, tách phát hiện khỏi thực thi và có nguồn thông tin cộng đồng, nhưng không thay thế được tường lửa, giới hạn tốc độ inline hay hệ thống giám sát tập trung. Ba chi tiết dễ làm lab thất bại là whitelist địa chỉ riêng mặc định, hook `forward` cho dịch vụ trong container và địa chỉ nguồn bị NAT. Với TCVN 11930:2017, CrowdSec đáp ứng một phần yêu cầu phòng chống xâm nhập và hỗ trợ ghi nhận nhật ký; nhiều yêu cầu thiết kế và quản lý nằm ngoài khả năng của một công cụ đơn lẻ.

# TÀI LIỆU THAM KHẢO

[1] CrowdSec Documentation, "Log Processor: introduction". https://docs.crowdsec.net/docs/log_processor/intro/

[2] CrowdSec Documentation, "Scenarios: introduction". https://docs.crowdsec.net/docs/log_processor/scenarios/intro/

[3] CrowdSec Documentation, "Local API (LAPI): introduction". https://docs.crowdsec.net/docs/local_api/intro/

[4] CrowdSec Documentation, "Community Blocklist". https://docs.crowdsec.net/docs/central_api/community_blocklist/

[5] CrowdSec Documentation, "Whitelists"; CrowdSec Hub, parser `crowdsecurity/whitelists`. https://docs.crowdsec.net/u/getting_started/post_installation/whitelists/ và https://github.com/crowdsecurity/hub/blob/master/parsers/s02-enrich/crowdsecurity/whitelists.yaml

[6] CrowdSec, "FAQ". https://www.crowdsec.net/faq

[7] CrowdSec, "scenario_schema.yaml" (các loại bucket `leaky`, `trigger`, `counter`). https://github.com/crowdsecurity/crowdsec-yaml-schemas/blob/main/scenario_schema.yaml

[8] "How fail2ban works: jails, filters, actions and bans explained". https://fail2ban.dev/how-it-works/

[9] Suricata Documentation, "IPS Concept" và "Setting up IPS/inline for Linux". https://docs.suricata.io/en/latest/ips/ips-concept.html và https://docs.suricata.io/en/latest/ips/setting-up-ipsinline-for-linux.html

[10] TCVN 11930:2017, "Công nghệ thông tin – Các kỹ thuật an toàn – Yêu cầu cơ bản về an toàn hệ thống thông tin theo cấp độ". https://family.vtc.vn/upload/media/2021/4/27/135430-TCVN-11930-2017-Final-.pdf

[11] Mã nguồn lab của nhóm: thư mục `crowdsec-lab` (script, cấu hình, `evidence/`, `docs/`).

[12] CrowdSec Discourse, "Disable CSAPI upload due to removed whitelists" (trích danh sách signal meta-data từ tài liệu CrowdSec). https://discourse.crowdsec.net/t/disable-csapi-upload-due-to-removed-whitelists/728
