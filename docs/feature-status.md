# Feature status — code map theo mã `BF-*`

Ảnh chụp **hiện trạng**: một tính năng đã xong chưa, và code của nó ở đâu. Không
phải kế hoạch (đó là [roadmap_version.md](roadmap_version.md)) và không phải
tiến độ từng task (đó là `node scripts/spec-status.js`, tính sống từ
`specs/*/tasks.md`).

⚠️ **File này cập nhật BẰNG TAY**, ở task cuối của mỗi feature — xem
`.claude/commands/spec-implement.md` bước 3.5. Nên nó là file dễ lệch nhất
trong repo. Trước khi tin bất kỳ dòng nào ở đây, đối chiếu
`node scripts/spec-status.js` — cái đó đếm và không thể lệch.

## Tình trạng chung

**v1.0 xong về mặt tính năng**: 101/101 task, 7/7 mã `BF-*` — 6 cái `✅` và
`BF-OVW-01` đã `✅` từ 2026-08-24: phần thiếu của nó là `BF-OVW-03`, và `BF-OVW-03` đã ship.

**Đã phát hành tới Closed testing, chưa tới Production**: 5 bản từ `1.0.0+2`
(2026-08-29) tới `1.4.0+6` (2026-09-22). Đơn Production vòng 1 **bị từ chối
2026-09-25** (tester ít tương tác, chưa đủ vòng phản hồi → cập nhật); vòng 2 cần
thêm 14 ngày, ≈ 2026-10-09. Đường găng còn lại **không phải tính năng** mà là
tester dùng thật × 14 ngày — xem [release-checklist.md](release-checklist.md). Lịch sử vì
sao từng "chưa phát hành được": "Known gaps" 3–5.

Đừng tin bảng dưới đây một mình — chạy `node scripts/spec-status.js` để lấy số
task thật.

| Mã | Tính năng | Trạng thái | Code |
|---|---|---|---|
| `BF-CT-01` | Quản lý đối tác | ✅ đã ship | `features/contacts/` — `contacts_screen.dart`, `widgets/contact_form_sheet.dart`, `widgets/delete_contact_dialog.dart` |
| `BF-DEBT-01` | Ghi khoản nợ | ✅ đã ship | `features/debt_entry/` — `debt_entry_screen.dart`, `debt_entry_validation.dart`, `widgets/{direction_picker,amount_field,date_field,contact_picker_sheet}.dart` |
| `BF-DEBT-02` | Sửa / xoá khoản nợ | ✅ đã ship — **bấm tới được từ 2026-09-05** (xem Known gaps) | `features/debt_edit/` — `debt_edit_screen.dart`, `widgets/{direction_lock_notice,delete_debt_dialog,save_warnings_dialog}.dart`; đường vào: nút *Sửa khoản nợ* trên `contact_ledger/debt_detail_screen.dart` |
| `BF-PAY-01` | Ghi lần trả nợ | ✅ đã ship | `features/payment_entry/` — `payment_form_sheet.dart`, `widgets/{debt_balance_header,payment_warning_dialog,payment_history_list,delete_payment_dialog}.dart` |
| `BF-PAY-02` | Tất toán nhiều khoản cùng lúc | ✅ đã ship | `features/all_settle/` — `settle_{bar,selection_bar,confirm_dialog,action}.dart`; checkbox ở `contact_ledger/widgets/debt_line_row.dart` + `contacts/contacts_screen.dart`; state ở `settle{SelectionMode,Selection,Totals}Provider` + `outstandingDebtIdsProvider` |
| `BF-OVW-01` | Tổng quan số dư | ✅ đã ship | `features/overview/` — `overview_screen.dart`, `overview_state.dart` |
| `BF-OVW-02` | Sổ nợ theo đối tác | ✅ đã ship (`AF-03` đóng 2026-09-05) | `features/contact_ledger/` — `contact_ledger_screen.dart` (FAB *Ghi nợ* + nút trong trạng thái rỗng → `DebtEntryScreen(initial:)`), `debt_detail_screen.dart` (*Ghi lần trả*), `widgets/*` |
| `BF-SET-01` | Cài đặt cơ bản | ✅ đã ship | `features/settings/` — `settings_screen.dart`, `widgets/{currency_section,currency_change_dialog}.dart` |
| `BF-SET-03` | Tài khoản nhận tiền của tôi | ✅ đã ship | `features/settings/widgets/{payee_account_section,payee_account_sheet,bank_picker_sheet}.dart` · `data/models/payee_account.dart` · `data/bank_directory.dart` |
| `BF-RMD-02` | Phiếu nhắc nợ có mã QR | ✅ đã ship | `features/reminder/` — `reminder_slip_screen.dart`, `slip_export.dart`, `widgets/reminder_slip_card.dart` · `utils/{vietqr,ascii_fold}.dart` |
| [BF-EXP-01](business_specs/BF-EXP-01-xuat-du-lieu.md) | Xuất toàn bộ sổ ra file | ✅ đã ship | `data/backup/backup_codec.dart` · `features/backup/{backup_section,backup_flows}.dart` |
| [BF-EXP-02](business_specs/BF-EXP-02-nhap-du-lieu.md) | Nhập lại sổ từ file | ✅ đã ship | `data/repositories/backup_repository.dart` · `features/backup/widgets/import_confirm_dialog.dart` |
| [BF-OVW-03](business_specs/BF-OVW-03-tim-kiem-loc.md) | Tìm kiếm & lọc sổ nợ | ✅ đã ship | `utils/text_search.dart` · `providers/app_providers.dart` (`ledgerRowsProvider`) · `features/contacts/widgets/ledger_search_bar.dart` |
| [BF-DEBT-03](business_specs/BF-DEBT-03-canh-bao-han.md) | Cảnh báo hạn trả | ✅ đã ship | `utils/debt_calc.dart` (`isDueSoon`, `daysUntilDue`, `dueSoonCount`) · `core/widgets/debt_status_badge.dart` · `features/overview/overview_screen.dart` |
| [BF-RMD-01](business_specs/BF-RMD-01-thong-bao-nhac-han.md) | Nhắc hạn trả nợ | ✅ đã ship — **bản đơn giản** | `utils/reminder_schedule.dart` (thuần) · `data/notifications/reminder_service.dart` (nền tảng) · `features/settings/widgets/reminder_section.dart` |
| [BF-OVW-05](business_specs/BF-OVW-05-thu-gon-thu-da-xong.md) | Gọn sổ: thu gọn thứ đã xong | ✅ đã ship 2026-09-15 — đã upload Closed testing trong `1.2.0+4` 2026-09-15, **chờ duyệt** | `utils/debt_calc.dart` (`isDone`, `isContactDone`) · `providers/app_providers.dart` (`LedgerView.settledRows`, `ledgerSettledExpandedProvider`, `ContactLedgerView.overpaid`) · `core/widgets/app_collapse_header.dart` · `features/contacts/contacts_screen.dart` · `features/contact_ledger/contact_ledger_screen.dart` (`_settledExpanded`) |
| [BF-DEBT-05](business_specs/BF-DEBT-05-xoa-nhieu-khoan-da-xong.md) | Xoá nhiều khoản đã xong | ✅ code xong 2026-09-17 — 18/18 task, phủ 18/18 `AC-*`; trong app **`1.3.0+5`** (tag `v1.3.0+5`, build 2026-09-17), **đã bấm tay trên máy ảo**, **đã upload Closed testing (Alpha) 2026-09-17** | `data/repositories/debt_repository.dart` (`deleteMany`) · `utils/debt_calc.dart` (`principalByDirection`) · `providers/app_providers.dart` (`DebtsNotifier.deleteMany`) · `features/delete_settled/` — `delete_settled_{plan,action,dialog}.dart`, `delete_selection_bar.dart` · lối vào + chế độ chọn ở `features/contact_ledger/contact_ledger_screen.dart` (`_deleting`, `_deleteTicked`, nút *Chọn để xoá* cạnh dòng "Đã tất toán · N khoản") |
| [BF-DEBT-04](business_specs/BF-DEBT-04-lai-suat.md) | Lãi suất và phí — **lát cắt 1: lãi cơ bản · lát cắt 2: lãi nâng cao** | 🟡 code xong 2026-09-21 (`specs/interest_core/`, `specs/interest_advanced/`); trong `1.4.0+6`, **đã upload Closed testing (Alpha) 2026-09-22** sau khi rà lại ADR-0004 hàng 4 (giữ nguyên "Không cung cấp tính năng tài chính") — **chưa lên Production**. Lát 3–4 (phí/giải ngân · lịch trả) **chưa làm** | `data/models/interest_terms.dart` · `data/db/app_database.dart` (`_version = 3`, bảng `interest_terms` + 4 cột nâng cao) · `data/repositories/debt_repository.dart` (lãi lưu cùng transaction với khoản) · `data/backup/backup_codec.dart` (`format` 2) · `utils/debt_calc.dart` (`Van`, `interestBalance`, `interestOf`, `settleAmount`) · `utils/number_format.dart` (`formatVan`) · `core/widgets/money_text.dart` (`MoneyText.van`) · `features/interest_core/` — `interest_{draft,section,breakdown,advanced_screen,widgets}.dart` · `features/settings/widgets/interest_display_section.dart` (công tắc hiện 4 số, `AppSettings.showInterestDecimals`) · nối vào `debt_entry`, `debt_edit`, `contact_ledger`, `payment_entry`, `reminder`, `delete_settled` |

### `BF-RMD-01` — hai điều code map không nói ra

**Toàn bộ quyết định nằm ở `planReminders`, một hàm thuần.** `ReminderService` chỉ
bảo hệ điều hành làm cho thực tế khớp với danh sách đó. Đó là lý do mọi luật của
tính năng có test thường, và cũng là lý do `sync()` **xoá sạch rồi hẹn lại** thay
vì so sánh khác biệt: `BR-40` trở thành **cấu trúc** chứ không phải thứ phải nhớ —
khoản đã tất toán/xoá/đổi hạn đơn giản không có trong danh sách mới.

**Ba thứ cố tình cắt** trong bản đơn giản (`BF-RMD-01` §10): thông báo không
deep-link vào bộ lọc, không gộp nhiều khoản cùng ngày, và giờ nhận cố định 8h.
Đọc §10 trước khi "bổ sung" — cái thứ hai không phải tuỳ chọn thêm mà là bài toán
khác (nội dung phải tính lúc NỔ, mà lịch cục bộ thì nội dung cố định lúc HẸN).

### Một điều về cặp `EXP` mà code map không nói ra

Hai tính năng này là **cơ chế hoàn tác của nhau**. `BF-EXP-02` phá huỷ dữ liệu —
nó xoá cả sổ — và thứ duy nhất làm điều đó an toàn là nút "Xuất sổ hiện tại
trước" ở đúng cửa xác nhận (`BR-31`, `AF-02`). Đó là lý do hai flow nằm chung
một file: tách ra là ẩn đi quan hệ quan trọng nhất mà cả hai có.

Nếu một ngày có ai sửa `import_confirm_dialog.dart` và bỏ nút đó đi vì "dialog
nhiều nút quá", thì tính năng nhập trở thành thao tác mất dữ liệu không hoàn tác
được. Nút đó không phải tiện ích.

### Hai điều về `BF-RMD-02` mà code map không nói ra

**Mã BIN trong `data/bank_directory.dart` là dữ liệu ÍT ĐÁNG TIN NHẤT repo này
có.** Nó không tính được, không test được — đúng hoặc sai, và sự thật nằm ở NAPAS.
Sai BIN định tuyến sang ngân hàng khác, tệ nhất là trúng một người khác có cùng
số tài khoản. Chặn bằng hai thứ, cả hai đều load-bearing: `BR-26` (in bản chữ
cạnh mã) và block "Quét thử một lần" ở `BF-SET-03`. **UI nào dựng trên danh mục
này cũng phải giữ block đó.**

**Chưa ai xác minh một app ngân hàng thật đọc được mã.** Cấu trúc TLV và CRC đã
test (gồm check value công bố `CRC("123456789")==0x29B1`), payload đã đối chiếu
từng byte, nhưng "quét được thật" cần điện thoại + camera + tài khoản thật.

## 🟡 "một phần" nghĩa là gì ở đây

Hai màn hình đó **tồn tại và chạy**, nhưng chúng là phần của foundation — dựng
để app có shell chạy được và để các doc trỏ tới file thật. Chúng **chưa** đi qua
`/spec-implement`, nên chưa được đối chiếu với `AC-*` nào.

- **`BF-OVW-01`** — 14/14 task xong, `AC-01`..`-09` đạt, ba bug foundation đã
  sửa kèm test hồi quy. **✅ từ 2026-08-24.** Thứ duy nhất còn thiếu là Main Flow
  bước 5 (chạm vào một tổng → danh sách đã lọc), và nó đã có cùng `BF-OVW-03`:
  cả ba thẻ *Phải thu* / *Phải trả* / *quá hạn* giờ mở Sổ nợ với bộ lọc đã bật
  (`AC-OVW-03-12`). Điều đáng ghi lại: bước đó treo **9 tháng ghi trong doc**
  chỉ vì nó phụ thuộc một lát cắt khác — không có `AC-*` nào phủ nó, nên không
  có gì kêu.
- **`BF-DEBT-02`** — ✅ ở bảng trên từ 2026-08-22, nhưng **không bấm tới được
  cho tới 2026-09-05**. T13 của `specs/debt_edit/` (nút *Sửa* trên chi tiết
  khoản nợ) ghi "BỊ CHẶN — màn hình đó chưa tồn tại"; màn hình đó ra đời cùng
  ngày, và không ai quay lại gỡ chặn. `DebtEditScreen` vì thế không có caller
  nào trong `lib/` suốt 14 ngày, qua cả `1.0.0+2` lên Closed testing. 720 test
  xanh không nói gì, vì không test nào hỏi "bấm từ đâu tới đây". Phát hiện khi
  **bấm thử trên máy ảo** trước khi build `1.1.0+3`. Sửa: `contact_ledger` T22
  + `edit_debt_entry_point_test.dart`. **Quy tắc từ đây**: một `BF-*` chỉ ✅
  khi **mọi task wire-up của nó xong** — một task "BỊ CHẶN" còn mở là feature
  còn `🟡`, bất kể code đã đủ; và trước mỗi lần build `.aab`, đi bằng tay qua
  từng `BF-*` mà listing nhắc tới.
- **`BF-OVW-02`** — ✅ từ 2026-09-05 (21/21 task, `specs/contact_ledger/`). Đã
  `🟡` hai tuần với 18/18 task vì hai đường vào "còn thiếu": `AF-03` (ghi nợ **từ
  chính** màn sổ đối tác) và nửa "ghi lần trả" của `AC-OVW-02-08`. Khi rà lại
  theo review 2026-08-29 (`F-001`): cái thứ hai **đã có từ lúc `BF-PAY-01`
  ship** (`DebtDetailScreen` có *Ghi lần trả*) — ghi chú ở đây lệch code mà
  không ai thấy, vì không `AC-*` nào bị đỏ. Cái thứ nhất được đóng bằng một FAB
  *Ghi nợ* + nút trong trạng thái rỗng, cả hai đẩy `DebtEntryScreen` với
  `contactId` chọn sẵn. Bài học cùng loại với `BF-OVW-01` ở trên: đường vào phụ
  thuộc lát cắt khác không có gì kêu khi thiếu — **đối chiếu listing với bảng
  này trước mỗi lần upload**, bảng cuối `play-store-listing/v*.md` không được
  dẫn `BF-*` nào chưa `✅`.

### Ba điều về `BF-DEBT-05` mà code map không nói ra

**`planDeleteSettled` là chỗ DUY NHẤT quyết khoản nào bị xoá.** Dấu tích trên màn
chỉ là yêu cầu: hàm thuần này lọc lại đúng đối tác, `DebtCalc.isDone` (không phải
`status == settled` — cái đó cuốn luôn khoản **trả dư**), và còn trong sổ, ngay
trước mỗi lần hiện hộp xác nhận. Ai thêm một đường xoá nhiều khác mà không đi qua
nó là viết cách thứ hai để quyết "xoá gì".

**Hai chế độ chọn trên cùng một màn giữ state ở hai chỗ khác nhau, có chủ đích.**
Chọn để tất toán là provider app-scoped (hai màn cùng tích một tập khoản); chọn để
xoá là `setState` trong `_ContactLedgerScreenState` (một màn, một người — provider
sẽ mang dấu tích sang sổ người khác). Chúng loại trừ nhau ở AppBar và ở nút lối
vào; đừng "thống nhất" hai cái về một chỗ mà không đọc `specs/delete_settled/design.md`.

**`AC-DEBT-05-11` (hết hoặc không) chỉ được test một nửa.** Test màn chứng minh
repository ném lỗi thì không mất gì, còn chế độ và dấu tích. Việc một lỗi **giữa**
transaction rollback các câu lệnh trước đó dựa vào `db.transaction` của sqflite —
sqflite ffi không có cách sạch để ép nó, xem đầu `debt_repository_test.dart`.

### Một điều về `BF-OVW-03` mà code map không nói ra

Ba câu chữ dưới đây **không phải copy**, chúng là cơ chế:

- Thông báo khi lọc không ra ai **không được** dùng lại câu "Chưa có ai trong
  sổ". App đã ship sai câu đó hai lần (sổ đối tác ở v1.0, danh mục ngân hàng ở
  `BR-36`), và cả hai lần **code đúng, câu chữ sai**.
- "Đang xem 3 trên 40" chỉ hiện khi thật sự đang lọc. Bỏ nó đi là để một danh
  sách 3 dòng trông như một cuốn sổ 3 người.
- `BR-35` không ghi nhớ bộ lọc. Bật ghi nhớ "cho tiện" là đổi một lần bấm
  thành một cơn hoảng về mất dữ liệu.

Ai sửa `ledger_search_bar.dart` hay nhánh rỗng của `contacts_screen.dart` thì
đọc `BF-OVW-03` `EC-01` trước.

## Foundation — có gì

Không map vào mã `BF-*` nào; đây là hạ tầng mọi feature dùng.

| Phần | File | Ghi chú |
|---|---|---|
| Theme | `core/theme/` | 2 theme, `AppSemanticColors` (ThemeExtension), tabular figures cho money style |
| Widget dùng chung | `core/widgets/` | `MoneyText`, `DebtStatusBadge`, `ContactAvatar`, `AppEmptyState`, `AppToast` |
| Schema | `data/db/app_database.dart` | 4 bảng, `_version = 1`, `PRAGMA foreign_keys = ON`, cascade 2 tầng |
| Model | `data/models/` | `Contact`, `Debt`, `Payment`, `AppSettings` (`@freezed`) + `DebtDirection`/`DebtStatus` |
| Repository | `data/repositories/` | 4 repo, CRUD-only |
| Tính tiền | `utils/debt_calc.dart` | Nơi **duy nhất**; hàm thuần, nhận `today` qua tham số |
| Định dạng | `utils/number_format.dart`, `date_format.dart` | `formatMoney` dùng NBSP + U+2212 |
| Provider | `providers/app_providers.dart` | Plain Riverpod, không codegen |
| Shell | `app.dart`, `main.dart` | 3 tab, `IndexedStack`, locale `vi` |
| Test | `test/` | 429 test: `debt_calc` (biên tiền), `number_format`, `MoneyText`, `ContactRepository` (sqflite ffi), 2 widget test của `contacts` |

## Known gaps — hạ tầng, không phải feature

Những thứ foundation còn thiếu và **sẽ chặn** một feature cụ thể khi tới lượt:

1. ~~`formatMoney` hardcode `đ`.~~ **Đã lấp** (`BF-SET-01`):
   `Currency` + `currencySymbolProvider` + `MoneyText` thành `ConsumerWidget`.
   `number_format.dart` giữ nguyên thuần — nó nhận `currencySymbol` qua tham số,
   không đọc provider nào.
2. ~~Chưa có repository test nào.~~ **Đã lấp**:
   `contact_repository_test.dart` (12 test — cascade 2 tầng contact → debts →
   payments, các `CHECK` constraint, và việc DB **cho phép** trả dư `BR-15`) và
   `settings_repository_test.dart` (7 test — lưu lần hai ghi đè chứ không nhân
   dòng, bảng rỗng ra mặc định, mã tiền lạ lưu nguyên văn).
3. **Chưa có l10n thật.** Chuỗi tiếng Việt hardcode trong widget. `pubspec.yaml`
   có `flutter_localizations` (cho date picker tiếng Việt) nhưng không có `.arb`.
   Chấp nhận được khi app chỉ có một ngôn ngữ; sẽ phải làm lại nếu thêm ngôn ngữ.
4. ~~Chưa có icon / tên app / signing.~~ **Không còn là khoảng trống cho việc
   dùng riêng.** Tên app = "Sổ Ghi Nợ"; icon là quyển sổ có ký hiệu $ và cây bút
   trên nền xanh lá `#17A566` của so_cham_cong (đổi 2026-09-21; trước đó là cặp
   mũi tên hai chiều trên nền indigo), sinh bằng code ở `tool/generate_app_icon.dart` →
   `flutter_launcher_icons` trải ra mọi mật độ (không PNG nào sửa bằng tay).

   ✅ **Signing đóng hẳn 2026-08-29** — không còn debug key. Keystore thật ở
   `android/upload-keystore.jks` (`CN=So Ghi No`), wire qua
   `android/key.properties` (gitignored), và build release **fail** nếu thiếu
   file đó thay vì âm thầm rơi về debug key. `applicationId` cũng đổi cùng ngày:
   `com.giaothoatech.so_ghi_no` → **`com.soghino.so_ghi_no`**.
   Xem [release-checklist.md](release-checklist.md) § A2.

   ✅ Cả `.jks` lẫn `key.properties` đã sao lưu lên **ổ đám mây** cùng ngày,
   tức đã tách khỏi máy này — hỏng ổ hay mất máy không mất khoá. Đây là mục
   cuối của A2 và giờ nó đóng hẳn.

   📌 Hai thay đổi trên khiến APK phát tay **trước** ngày đó không nâng cấp
   được sang bản mới bằng bất kỳ cách nào (khác cả chữ ký lẫn package). Đường
   đi: xuất sổ ra file rồi nhập lại — xem [build-sideload.md](build-sideload.md).
5. ~~**Chưa có đường sao lưu** (`BF-EXP-01`).~~ **Đã ship** — `BF-EXP-01` +
   `BF-EXP-02` (xuất/nhập toàn bộ sổ bằng file). Đó cũng là thứ cứu được tình
   huống đổi package ở mục 4.

~~Ba bug foundation phát hiện lúc viết `specs/overview/`~~ — **đã sửa hết** ở
`BF-OVW-01`, mỗi cái kèm test hồi quy: màu thẻ "Phải trả" (truyền
`direction: null` nên màu suy từ dấu của số luôn dương), số quá hạn đóng băng
qua nửa đêm (`todayDateOnly()` gọi trong thân `Provider`), và "đang tải" bị đọc
thành "rỗng" (`?? true`). Chi tiết ở Session Log của
`specs/overview/tasks.md`.

6. **`MoneyText` từng đảo dấu của số tiền âm** — `MoneyText(amount: -200000,
   direction: lend)` render `+200.000 đ, phải thu`, ngược hoàn toàn (trả dư một
   khoản cho vay nghĩa là giờ *mình* nợ lại họ). Phát hiện lúc viết
   `specs/contact_ledger/`. **Đã sửa** + 5 test hồi quy — ghi lại ở đây vì nó là
   widget dùng chung, mọi màn hình đều bị ảnh hưởng.

## Cách cập nhật file này

Ở task **cuối** của mỗi feature (`/spec-implement` bước 3.5): đổi trạng thái mã
`BF-*`, điền đường dẫn code thật, và xoá dòng tương ứng ở "Known gaps" nếu đã
lấp. Nếu lát cắt vừa xong **không** phủ hết `AC-*` của mã đó, để `🟡` và ghi rõ
còn thiếu tiêu chí nào — giống mục "một phần" ở trên. Ghi `✅` khi chưa xong hết
là cách nhanh nhất làm file này thành vô dụng.
