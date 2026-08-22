# ADR-0003 — Offline-only vĩnh viễn: không backend, không web, không privacy policy

- **Ngày**: 2026-08-22
- **Trạng thái**: Accepted
- **Xác nhận bởi chủ dự án**: 2026-08-22 — *"so_ghi_no không có web, hoàn toàn
  offline nên không có privacy policy"*

## Bối cảnh

Repo hàng xóm `so_cham_cong` là workspace 5 repo (app + backend + web + admin +
design system) với auth, cookie session, đồng bộ, và một trang privacy policy
phục vụ yêu cầu phát hành. Rất dễ mặc định coi đó là hình mẫu và dựng dần các
tầng đó ở đây "cho sau này".

## Quyết định

App này **không có** và **sẽ không có**: backend, HTTP client, tài khoản, đăng
nhập, đồng bộ, chia sẻ sổ giữa nhiều người, web surface, admin portal, trang
privacy policy. sqflite trên máy là nguồn sự thật duy nhất và cuối cùng.

## Lý do

Sổ nợ cá nhân là dữ liệu riêng tư nhạy cảm về mặt xã hội — ai nợ ai bao nhiêu.
Giá trị của việc không gửi nó đi đâu cả lớn hơn giá trị của mọi tính năng mà một
server mang lại. Và không có server nghĩa là:

- Không có gì để lộ. Không có bảng dữ liệu để rò rỉ, không có bug phân quyền,
  không có phiên đăng nhập bị chiếm.
- Không có chi phí vận hành, không có thứ chết khi hết hạn tên miền.
- Không cần trang privacy policy, vì không thu thập gì. (Form *Data safety* của
  Google Play vẫn phải điền lúc phát hành — với app này câu trả lời là
  "no data collected"; đó là một bước trong quy trình phát hành, không phải một
  tầng kiến trúc.)

## Hệ quả

- **Không có `dio`/`http` trong `pubspec.yaml`.** `.claude/commands/review.md`
  coi một import mạng trong diff là thay đổi kiến trúc, không phải chi tiết
  feature.
- `specs/*/design.md` mục "API Contract" luôn là `N/A — offline-only`.
- **Mất máy là mất dữ liệu.** Đây là hệ quả nghiêm trọng nhất và nó tạo ra một
  nghĩa vụ: xuất/nhập dữ liệu ra file cục bộ (người dùng tự giữ) là tính năng
  **bắt buộc** của v1.x, không phải tính năng phụ. Xem
  [../roadmap_version.md](../roadmap_version.md). Một app offline không có đường
  sao lưu là một app hứa sẽ làm mất dữ liệu.
- Cấu trúc repo phẳng: một Flutter project ở root, một tầng `specs/` duy nhất.
  Không nhân bản mô hình workspace của `so_cham_cong` — chính `CLAUDE.md` của nó
  ghi rằng việc root và app trùng tên lệnh `/spec-*` là một cái bẫy.
## Bổ sung 2026-08-22 — "không xin quyền mạng" là KHÔNG ĐỦ

Phát hiện khi chủ dự án hỏi một câu tưởng như không liên quan: *"các game
offline xoá đi tải lại vẫn hiện rank cũ?"*

Nó đúng, và cơ chế đằng sau là **Android Auto Backup**: hệ thống tự sao lưu tới
25 MB dữ liệu app lên tài khoản Google của người dùng và tự phục hồi khi cài lại.
Nó **bật mặc định** — `android:allowBackup` không khai thì bằng `true`.

Nên cho tới hôm nay, app này **đang gửi toàn bộ file sqflite lên Google Drive**,
trong khi màn Cài đặt nói với người dùng *"không gửi đi đâu"* và `BR-23` viết
*"dữ liệu không rời khỏi máy"*. Không ai cố ý làm điều đó; nó là mặc định của
nền tảng, và ADR này chỉ nghĩ tới **code của app** chứ không nghĩ tới **hệ điều
hành**.

Bài học, và là lý do đoạn này được viết thêm chứ không sửa lặng lẽ: bằng chứng
"APK xin 0 quyền, không có `INTERNET`" là **đúng nhưng chưa đủ**. Backup agent
của hệ thống copy dữ liệu ra khỏi máy **mà không cần app xin quyền nào**. Một
lời hứa về quyền riêng tư không thể chứng minh chỉ bằng danh sách quyền.

Đã sửa: `allowBackup="false"` + `fullBackupContent="false"` +
`dataExtractionRules` loại trừ cả **cloud-backup** và **device-transfer** (từ
API 31 hai kênh đó tách nhau, opt-out một cái không phải opt-out cái kia). Kiểm
bằng `dumpsys package`: cờ `ALLOW_BACKUP` đã không còn trong flags của app.

### Vì sao KHÔNG dùng Auto Backup làm lời giải cho BF-EXP-01

Nó miễn phí, có sẵn, và giải quyết được một phần bài toán sao lưu. Vẫn không
dùng, ba lý do:

1. **Nó phá lời hứa.** Toàn bộ lý lẽ về quyền riêng tư của app là sổ nợ không
   rời khỏi máy — ai nợ ai bao nhiêu là dữ liệu nhạy cảm về mặt xã hội. Nhận
   Auto Backup là đổi lời hứa đó, và nếu đổi thì phải sửa cả ADR này lẫn câu chữ
   ở màn Cài đặt, chứ không phải im lặng nhận.
2. **Nó không chạy với cách phát hành hiện tại.** Auto Backup phục hồi lúc *cài*
   — khi thiết lập máy mới, hoặc cài lại qua Play. Cài APK bằng tay hoặc
   `adb install` thì thường **không** kích hoạt phục hồi. Mà đó đúng là cách
   app này đang được phân phối (xem [../build-sideload.md](../build-sideload.md)).
3. **Nó không phải một file người dùng cầm được.** Không xem được, không đưa cho
   ai được, không mang sang một máy không dùng Google được. `BF-EXP-01` hứa một
   thứ khác về bản chất: một file **của họ**.

- Nếu sau này thật sự cần đồng bộ, nó **thay thế** ADR này bằng một ADR mới nói
  rõ đánh đổi về quyền riêng tư, và kéo theo cả privacy policy. Không "thêm nhẹ
  một cái sync".
