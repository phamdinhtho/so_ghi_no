# ADR-0003 — Offline-only vĩnh viễn: không backend, không web, có privacy policy

- **Ngày**: 2026-08-22
- **Trạng thái**: Accepted · bổ sung 2026-08-29 (xem cuối file)
- **Xác nhận bởi chủ dự án**: 2026-08-22 — *"so_ghi_no không có web, hoàn toàn
  offline nên không có privacy policy"*
  (2026-08-29: xác nhận trên thực tế app có privacy policy — xem mục bổ sung.
  Lời xác nhận gốc được giữ nguyên để giữ lịch sử quyết định; đọc kèm mục bổ sung.)

## Bối cảnh

Repo hàng xóm `so_cham_cong` là workspace 5 repo (app + backend + web + admin +
design system) với auth, cookie session, đồng bộ, và một trang privacy policy
phục vụ yêu cầu phát hành. Rất dễ mặc định coi đó là hình mẫu và dựng dần các
tầng đó ở đây "cho sau này".

## Quyết định

App này **không có** và **sẽ không có**: backend, HTTP client, tài khoản, đăng
nhập, đồng bộ, chia sẻ sổ giữa nhiều người, web surface, admin portal. sqflite
trên máy là nguồn sự thật duy nhất và cuối cùng. (Trang privacy policy *đã có*
và *đã public* — xem mục bổ sung 2026-08-29. Sự tồn tại của trang đó không mâu
thuẫn với việc app không có server, không có dữ liệu để thu thập, không có tài
khoản để quản lý.)

## Lý do

Sổ nợ cá nhân là dữ liệu riêng tư nhạy cảm về mặt xã hội — ai nợ ai bao nhiêu.
Giá trị của việc không gửi nó đi đâu cả lớn hơn giá trị của mọi tính năng mà một
server mang lại. Và không có server nghĩa là:

- Không có gì để lộ. Không có bảng dữ liệu để rò rỉ, không có bug phân quyền,
  không có phiên đăng nhập bị chiếm.
- Không có chi phí vận hành, không có thứ chết khi hết hạn tên miền.
- Không cần trang privacy policy *về mặt kiến trúc*, vì app không thu thập gì.
  (Form *Data safety* của Google Play vẫn phải điền lúc phát hành — với app này
  câu trả lời là "no data collected"; đó là một bước trong quy trình phát hành.
  Xem mục "Bổ sung 2026-08-29" ở cuối file để hiểu vì sao cuối cùng vẫn có
  trang privacy policy công khai — không phải vì app thu thập, mà vì store bắt
  buộc một URL.)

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

## Bổ sung 2026-08-29 — Privacy policy có, vì store bắt buộc

Phát hiện khi chuẩn bị đơn Production: **Google Play Console vẫn bắt buộc điền
một URL privacy policy cho *mọi* app** — kể cả app "no data collected". Câu trả
lời "no data collected" trong form *Data safety* không miễn trừ nghĩa vụ điền
URL. App nào để trống URL privacy policy bị từ chối ở bước review policy, không
phải bước review code.

Đây là mâu thuẫn với câu trong ADR gốc: *"so_ghi_no không có web, hoàn toàn
offline nên không có privacy policy"*. Câu đó đúng về **mặt kiến trúc** — app
thật sự không có server, không có web surface, không thu thập gì — nhưng nó
**sai về mặt phát hành**, vì store vẫn coi "có URL công khai nói rõ app làm gì
với dữ liệu" là điều kiện bắt buộc. Hai chuyện khác nhau.

Đã sửa:

- Trang privacy policy đã được viết và deploy tại
  `https://so-ghi-no-lyart.vercel.app` (xem
  [../privacy-site/index.html](../privacy-site/index.html)). Trang dùng font hệ
  thống, không tải font/script/ảnh từ bất kỳ máy chủ nào khác — chính trang đó
  nói *"không thu thập"* phải cư xử đúng như vậy, nếu không câu chữ tự mâu
  thuẫn với hành vi của chính trang.
- Nội dung trang phản ánh đúng `BR-23` (dữ liệu không rời máy), `BR-29` (bản
  xuất do người dùng chủ động), `BR-27` (phiếu nhắc nợ do người dùng chủ
  động), và đã giải trình *vì sao app không có analytics SDK*.
- URL đã điền vào Play Console listing kèm app lên Closed testing
  (xem [../release-checklist.md](../release-checklist.md) § A4, xác nhận
  2026-08-29).
- ADR gốc **không bị sửa lặng lẽ** — cả phần "Quyết định", phần "Lý do" và lời
  trích dẫn xác nhận của chủ dự án 2026-08-22 đều được giữ nguyên ở trên; người
  đọc sau cần thấy *lịch sử quyết định* để hiểu vì sao từ "không có privacy
  policy" chuyển sang "có privacy policy" mà không qua một bước "thêm nhẹ một
  cái web". Bước đó không tồn tại: privacy policy nằm trên web (Vercel), nhưng
  web đó không thuộc app, không có API, không có backend, không có analytics,
  không có gì ngoài một file HTML tĩnh.

### Vì sao đây KHÔNG phải "đổi lời hứa" của ADR

Lời hứa của ADR này, đọc kỹ, là *"dữ liệu của bạn không rời khỏi máy"*. Privacy
policy công khai không phá lời hứa đó — nó **nói rõ** lời hứa đó, cho cả
Google, cho người dùng, và cho bất kỳ ai truy cập URL mà store yêu cầu điền.
Ngược lại: nếu app không có URL privacy, *thì* câu chữ trên trang store là
Google sẽ tự suy ra một điều gì đó về app — và điều Google suy ra có thể sai
hơn là chính app nói rõ *"app này không làm gì với dữ liệu của bạn"*. Privacy
policy công khai, trong trường hợp này, là cách **bảo vệ** lời hứa, không phải
cách phá nó.

- Nếu sau này thật sự thêm bất kỳ tính năng nào gửi dữ liệu ra ngoài (analytics,
  push notification qua server, sync, ...), thì **mục này phải được mở rộng**
  với phần giải thích rõ ràng dữ liệu nào đi, đi đâu, vì sao, và kéo theo bản
  cập nhật privacy policy tương ứng. Không "thêm nhẹ một cái sync" mà không sửa
  đồng thời ADR và privacy policy.
- Nếu có ngày Google bỏ yêu cầu URL privacy policy cho app offline-only, thì
  trang vẫn giữ — không vì store bắt, mà vì nó là cách duy nhất trình bày
  ngắn gọn *"app này làm gì (không) với dữ liệu của bạn"* ra công khai, và
  gỡ nó đi sẽ tự mâu thuẫn với câu chữ ở màn Cài đặt.
