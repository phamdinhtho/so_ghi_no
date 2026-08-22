# Requirements — `settings`

> **Nghiệp vụ**: [`BF-SET-01` — Cài đặt cơ bản](../../docs/business_specs/BF-SET-01-cai-dat-co-ban.md)
> **Phủ các tiêu chí**: `AC-SET-01-04`, `AC-SET-01-05`, `AC-SET-01-06`
> (+ khoá lại `AC-SET-01-02` bằng test — xem Overview)
> **Để lại cho lát cắt sau**: không còn — `AC-SET-01-01`, `-02`, `-03` đã đạt
> trước lát cắt này.

## Overview

`lib/features/settings/settings_screen.dart` đã tồn tại từ foundation. Lát cắt
này **không dựng lại màn hình**, nó lấp đúng phần còn thiếu so với `BF-SET-01`:
đơn vị tiền.

Kết quả đối chiếu **code thật** (không tin `docs/feature-status.md`):

| `AC-*` | Hiện trạng | Bằng chứng |
|---|---|---|
| `AC-SET-01-01` — đổi giao diện, hiệu lực ngay | ✅ đã đạt | `settings_screen.dart` `RadioGroup<ThemeMode>` → `SettingsNotifier.save` → `state = AsyncData` → `app.dart` `ref.watch(settingsProvider)` |
| `AC-SET-01-02` — giữ sau khi tắt app | ✅ đã đạt | `SettingsRepository.save/load` trên bảng `settings`; `SettingsNotifier.build()` đọc lại lúc khởi động |
| `AC-SET-01-03` — theo hệ thống, đổi ngay (`EC-02`) | ✅ đã đạt | `ThemeMode.system` là mặc định của `AppSettings` + `MaterialApp.themeMode` — Flutter tự rebuild khi platform brightness đổi |
| `AC-SET-01-04` — đổi đơn vị tiền, không quy đổi, nói rõ trước khi đổi | ❌ **chưa đạt** | `AppSettings.currencyCode` có trong model và ghi được xuống bảng `settings`, nhưng **không ai đọc nó**: `formatMoney` hardcode `currencySymbol = 'đ'`, mọi call site trong `lib/` bỏ trắng tham số, và màn hình không có UI để đổi |
| `AC-SET-01-05` — dữ liệu chỉ ở máy này, mất máy là mất sổ | ✅ đã đạt | `_OfflineNotice` nêu **cả hai** điều: *"chỉ nằm trên máy này"* và *"mất máy là mất sổ"* (`BR-24`). Chưa có test nào khoá câu chữ đó lại |
| `AC-SET-01-06` — không cài đặt nào đổi con số nghiệp vụ | ⚠️ đúng, nhưng **do tình cờ** | `SettingsRepository` chỉ chạm bảng `settings`; `SettingsNotifier` không `invalidate` gì. Không có gì chặn một lần refactor làm mất tính chất đó |
| `EC-03` — cài đặt do bản mới hơn ghi | 🟡 một nửa | `AppSettings.fromRows` đã bỏ qua key lạ và fallback cho key thiếu. Nhưng một `currency_code` **lạ** (vd. `'BTC'`) đi qua nguyên vẹn thành nhãn hiển thị, vì không có bảng ký hiệu nào để đối chiếu |

Lát cắt này vì thế làm ba việc: (1) đưa `currencyCode` thật sự tới mọi chỗ hiển
thị số tiền, (2) cảnh báo **trước** khi đổi (`EC-01`), (3) đóng đinh bằng test ba
tính chất đang đúng nhưng chưa được bảo vệ — nhãn offline, số nghiệp vụ không
đổi, và giá trị đọc lên lạ thì rơi về mặc định.

**Dừng ở nhãn hiển thị.** Không tỷ giá, không đơn vị thứ hai trong một sổ
(`BR-04`).

## User Stories

- Là **người dùng**, tôi muốn **đổi ký hiệu đơn vị tiền** để **sổ hiển thị đúng
  đơn vị tôi đang dùng thay vì luôn là `đ`**.
- Là **người dùng**, tôi muốn **được nói trước rằng đổi đơn vị không quy đổi tỷ
  giá** để **không tưởng app vừa làm sai mọi con số của tôi**.
- Là **người dùng**, tôi muốn **biết dữ liệu của mình nằm ở đâu** để **quyết định
  có ghi 200 khoản nợ vào đây hay không — trước khi ghi, không phải sau**.

## Acceptance Criteria (EARS)

**REQ-1**: WHEN người dùng mở cài đặt THEN hệ thống SHALL hiển thị một nhóm *Đơn
vị tiền* gồm đơn vị đang dùng và danh sách các đơn vị chọn được, mỗi đơn vị hiện
cả ký hiệu và tên.

**REQ-1.1**: WHILE nhóm *Đơn vị tiền* đang hiển thị hệ thống SHALL hiển thị
thường trực — không cần mở dialog — một dòng nói rõ đổi đơn vị chỉ đổi nhãn hiển
thị và không quy đổi tỷ giá.

**REQ-1.2**: IF cỡ chữ hệ thống được đặt rất lớn THEN hệ thống SHALL cho nhãn của
mỗi hàng cài đặt xuống dòng, không cắt chữ và không giới hạn chiều cao hàng.

**REQ-2**: WHEN người dùng chọn một đơn vị **khác** đơn vị đang dùng THEN hệ
thống SHALL hiện xác nhận nêu rõ số tiền đã lưu không bị quy đổi, kèm một ví dụ
cụ thể là **cùng một con số** ở hai ký hiệu, **trước khi** ghi cài đặt.

**REQ-2.1**: IF người dùng huỷ xác nhận THEN hệ thống SHALL không ghi gì và giữ
nguyên đơn vị đang dùng.

**REQ-2.2**: IF người dùng chọn lại đúng đơn vị đang dùng THEN hệ thống SHALL
không hiện xác nhận và không ghi gì.

**REQ-2.3**: IF việc ghi cài đặt thất bại THEN hệ thống SHALL hiện thông báo lỗi
và giữ nguyên đơn vị đang dùng trên màn hình.

**REQ-3**: WHEN cài đặt đơn vị tiền được ghi THEN hệ thống SHALL hiển thị ký hiệu
mới ở **mọi** chỗ hiển thị số tiền ngay, không cần mở lại app.

**REQ-3.1**: WHEN ký hiệu đổi THEN hệ thống SHALL giữ nguyên từng giá trị `int`
đồng đã lưu và giữ nguyên cách hiển thị: nhóm nghìn bằng dấu chấm, non-breaking
space trước ký hiệu, dấu trừ U+2212 cho số âm, dấu `+`/`−` và nhãn *phải
thu*/*phải trả* cho chiều nợ. Không nhân, không chia, không thêm phần thập phân.

**REQ-3.2**: WHILE một đơn vị tiền đang có hiệu lực hệ thống SHALL dùng đúng đơn
vị đó cho mọi số tiền trong sổ — không có đường nào để hai đơn vị cùng tồn tại.

**REQ-4**: WHEN app được mở lại THEN hệ thống SHALL dùng lại đơn vị tiền đã chọn.

**REQ-4.1**: IF giá trị `currency_code` đọc lên không thuộc danh sách đơn vị app
biết — kể cả khi thiếu hoặc rỗng — THEN hệ thống SHALL dùng đơn vị mặc định và
vẫn mở được app bình thường.

**REQ-5**: WHILE phần thông tin về dữ liệu đang hiển thị hệ thống SHALL nói rõ
**hai** điều: dữ liệu chỉ nằm trên máy này, và mất máy là mất sổ.

**REQ-6**: WHEN bất kỳ cài đặt nào ở màn hình này được ghi THEN hệ thống SHALL
không thay đổi bất kỳ dòng nào trong `contacts`/`debts`/`payments`, và mọi tổng
dẫn xuất SHALL giữ nguyên từng `int` đồng.

**REQ-7**: WHEN một `AppSettings` được ghi rồi đọc lại THEN hệ thống SHALL trả về
đúng **cả** `themeMode` **và** `currencyCode`.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-1.1 | `AC-SET-01-04` | UI còn thiếu hoàn toàn. REQ-1.1 là phần *"hệ thống đã nói rõ điều này"* ở dạng thường trực |
| REQ-1.2 | `AC-SET-01-04` | `EC-04` — hàng cài đặt mới là UI mới, nên ràng buộc cỡ chữ lớn áp vào đây. `BF-SET-01` không có `AC-*` riêng cho `EC-04` → Open Questions #3 |
| REQ-2, REQ-2.1, REQ-2.2 | `AC-SET-01-04` | `EC-01` — cảnh báo trước khi đổi |
| REQ-2.3 | `AC-SET-01-04` | Ràng buộc từ `docs/architecture.md` "Error handling", không phải từ `BF-*` |
| REQ-3, REQ-3.1, REQ-3.2 | `AC-SET-01-04` | `BR-04`: 1.000.000 vẫn là 1.000.000, chỉ khác nhãn. `BR-01`: vẫn là `int` đồng kể cả khi ký hiệu là `$` |
| REQ-4 | `AC-SET-01-02`, `AC-SET-01-04` | Cùng đường ghi/đọc với giao diện — đã đạt; REQ này khoá lại bằng test |
| REQ-4.1 | `AC-SET-01-04` | `EC-03`. `BF-SET-01` không có `AC-*` riêng cho `EC-03` → Open Questions #3 |
| REQ-5 | `AC-SET-01-05` | Đã đạt bằng `_OfflineNotice`; REQ này biến câu chữ đó thành thứ có test giữ |
| REQ-6 | `AC-SET-01-06` | Postcondition mục 7 của `BF-SET-01`: cài đặt không được là đường vòng sửa dữ liệu |
| REQ-7 | `AC-SET-01-02`, `AC-SET-01-04` | `SettingsRepository` chưa có test nào — `docs/feature-status.md` "Known gaps" #2 |

Không có `REQ-x` nào không trace được về một `AC-SET-01-*`.

## Out of Scope

- **Không có tỷ giá, không có quy đổi.** Đây không phải thiếu sót mà là `BR-04`.
  Một ô nhập tỷ giá ở màn hình này là vi phạm spec, không phải cải tiến.
- **Không cho nhập ký hiệu tự do.** Chỉ chọn trong danh sách đã biết — một ký
  hiệu tự do là đường ngắn nhất để `EC-03` xảy ra do chính app gây ra.
- **Không thêm phần thập phân** khi ký hiệu là `$`/`€`. Mọi tiền vẫn là `int`
  đồng (`BR-01`). Đây là chỗ dễ nhầm nhất của lát cắt này: ký hiệu `$` gợi ý hai
  số thập phân; app vẫn không có và sẽ không có.
- **Không sửa `formatAmountInput`/`parseAmountInput`.** Ô nhập số tiền không hiển
  thị ký hiệu, nên đổi đơn vị không chạm đường nhập.
- **Không đặt ký hiệu trước số** (`$1.000.000`) — xem Open Questions #2.
- **Không xuất/nhập dữ liệu.** Lời cảnh báo "mất máy là mất sổ" ở v1.0 vẫn là
  cảnh báo không kèm giải pháp; giải pháp là `BF-EXP-01` (v1.2).
- **Không khoá ứng dụng** (`BF-SET-02`, v1.3). Không l10n — chuỗi tiếng Việt
  hardcode như phần còn lại của app.
- **Tiền và trạng thái nợ**: lát cắt này **không tính** tiền — không `remaining`,
  không `status`, không tổng nào; nên trả một phần / trả **đúng bằng** số còn lại
  / **trả dư** / trả quá hạn / một đối tác nợ hai chiều đều không có nhánh xử lý
  mới ở đây. Nhưng nó đổi *cách hiển thị* mọi số tiền, nên hai trường hợp không
  được phép hỏng và đã nằm trong REQ-3.1: **trả dư** làm số còn lại **âm** (phải
  vẫn là U+2212, không phải hyphen) và **hai chiều** `lend`/`borrow` (phải vẫn là
  `+`/`−` kèm nhãn, không chỉ màu). Ghi ra để rõ là đã rà, không phải bỏ sót.

## Open Questions

1. **Danh sách đơn vị gồm những gì?** `design.md` đề xuất 4 đơn vị — VND (`đ`),
   USD (`$`), EUR (`€`), JPY (`¥`) — đủ để có ý nghĩa mà không thành một danh
   sách ISO 4217 phải cuộn. Cần chốt trước khi implement T1; đổi danh sách sau đó
   là sửa dữ liệu trong một file, không phải sửa kiến trúc.
2. **Ký hiệu đứng sau số cho mọi đơn vị?** `formatMoney` hiện đặt ký hiệu sau số
   (`1.000.000 đ`) — đúng chuẩn tiếng Việt, nhưng `$` và `€` theo chuẩn quốc tế
   đứng **trước** số. `design.md` chọn giữ hậu tố cho mọi đơn vị (một đường code,
   một quy tắc NBSP, một helper test). Cần xác nhận đây là đánh đổi chấp nhận
   được, hay `Currency` phải mang thêm thuộc tính vị trí ký hiệu.
3. **`BF-SET-01` thiếu `AC-*` cho `EC-03` và `EC-04`.** Cả hai là Edge Case có
   trong file nghiệp vụ nhưng không có tiêu chí nghiệm thu tương ứng, nên REQ-1.2
   và REQ-4.1 phải trace "mềm" vào `AC-SET-01-04`. Đề xuất thêm `AC-SET-01-07`
   (giá trị cài đặt lạ → mặc định, app vẫn mở) và `AC-SET-01-08` (cỡ chữ hệ thống
   rất lớn → hàng cài đặt vẫn đọc được). **Không** tự sửa file `BF-*` ở đây — đó
   là tầng nghiệp vụ, cần chủ dự án duyệt.
4. **Cách ký hiệu tới được mọi call site** là quyết định của `design.md` (đã cân
   hai phương án ở đó), không phải của file này. Nó chạm `MoneyText` — widget
   dùng ở mọi screen — nên cần duyệt ở Gate 2 chứ không lặng lẽ đi qua.
