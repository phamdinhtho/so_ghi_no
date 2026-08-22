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

7 folder `specs/<feature>/` đã tồn tại. **1 feature đã ship** (`BF-CT-01`);
6 feature còn lại đã có spec đủ 3 file, chưa implement.

Đừng tin bảng dưới đây một mình — chạy `node scripts/spec-status.js` để lấy số
task thật.

| Mã | Tính năng | Trạng thái | Code |
|---|---|---|---|
| `BF-CT-01` | Quản lý đối tác | ✅ đã ship | `features/contacts/` — `contacts_screen.dart`, `widgets/contact_form_sheet.dart`, `widgets/delete_contact_dialog.dart` |
| `BF-DEBT-01` | Ghi khoản nợ | 📄 có spec | `specs/debt_entry/` — 0/16 task |
| `BF-DEBT-02` | Sửa / xoá khoản nợ | 📄 có spec | `specs/debt_edit/` — 0/14 task |
| `BF-PAY-01` | Ghi lần trả nợ | 📄 có spec | `specs/payment_entry/` — 0/17 task |
| `BF-OVW-01` | Tổng quan số dư | 🟡 một phần | `features/overview/overview_screen.dart` · `specs/overview/` — 0/14 task |
| `BF-OVW-02` | Sổ nợ theo đối tác | 📄 có spec | `specs/contact_ledger/` — màn hình chi tiết chưa có |
| `BF-SET-01` | Cài đặt cơ bản | 🟡 một phần | `features/settings/settings_screen.dart` · `specs/settings/` — 0/15 task |
| v1.1+ | (xem roadmap) | ⬜ chưa làm | — |

## 🟡 "một phần" nghĩa là gì ở đây

Hai màn hình đó **tồn tại và chạy**, nhưng chúng là phần của foundation — dựng
để app có shell chạy được và để các doc trỏ tới file thật. Chúng **chưa** đi qua
`/spec-implement`, nên chưa được đối chiếu với `AC-*` nào.

- **`BF-OVW-01`** — có số dư ròng, hai tổng thành phần, đếm quá hạn, trạng thái
  rỗng lần đầu. Còn thiếu: xem `specs/overview/requirements.md` — nó đã audit
  từng `AC-*` so với code thật, chính xác hơn mô tả tay ở đây. **Ba bug thật đã
  phát hiện**, xem "Known gaps" mục 6–8.
- **`BF-SET-01`** — có chọn giao diện (3 lựa chọn, lưu và áp dụng ngay) và ghi
  chú offline (`AC-01`, `-02`, `-03`, `-05` đã đạt). Còn thiếu: đổi đơn vị tiền
  (`AC-04`) — `AppSettings.currencyCode` đã lưu nhưng `formatMoney` vẫn hardcode
  `đ` và không có UI.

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
| Test | `test/` | 77 test: `debt_calc` (biên tiền), `number_format`, `MoneyText`, `ContactRepository` (sqflite ffi), 2 widget test của `contacts` |

## Known gaps — hạ tầng, không phải feature

Những thứ foundation còn thiếu và **sẽ chặn** một feature cụ thể khi tới lượt:

1. **`formatMoney` hardcode `đ`** — `AppSettings.currencyCode` đã lưu nhưng chưa
   ai đọc. Chặn `BF-SET-01` AC-04.
2. ~~Chưa có repository test nào.~~ **Đã lấp** (`BF-CT-01` T1):
   `test/data/repositories/contact_repository_test.dart`, 12 test trên sqflite
   ffi in-memory. Chứng minh cascade 2 tầng (contact → debts → payments), các
   `CHECK` constraint, và việc DB **cho phép** trả dư (`BR-15`).
3. **Chưa có l10n thật.** Chuỗi tiếng Việt hardcode trong widget. `pubspec.yaml`
   có `flutter_localizations` (cho date picker tiếng Việt) nhưng không có `.arb`.
   Chấp nhận được khi app chỉ có một ngôn ngữ; sẽ phải làm lại nếu thêm ngôn ngữ.
4. **Chưa có icon / tên app / signing.** `flutter create` mặc định. Chặn việc
   phát hành, không chặn feature nào.
5. **Chưa có đường sao lưu** (`BF-EXP-01`) — xem cảnh báo ở
   [roadmap_version.md](roadmap_version.md) v1.2.

Ba bug thật trong foundation, phát hiện lúc viết `specs/overview/` (chưa sửa —
chúng thuộc phạm vi `BF-OVW-01`):

6. **`_SubtotalCard` render tổng "phải trả" bằng màu phải-thu.** Nó truyền
   `MoneyText(direction: null)`, nên màu suy ra từ *dấu* của một con số luôn
   dương → luôn xanh. Nhãn chữ vẫn đúng (nên Rule 4 không bị phá), nhưng màu
   đang nói ngược lại nhãn.
7. **Số khoản quá hạn đóng băng qua nửa đêm.** `ledgerSummaryProvider` gọi
   `todayDateOnly()` trong thân `Provider`, mà `Provider` chỉ chạy lại khi debts
   hoặc payments đổi. App mở qua 0h mà không ghi gì thì con số giữ nguyên theo
   ngày cũ (`EC-08` của `BF-OVW-01`).
8. **`overview_screen.dart` đọc "đang tải" thành "rỗng".**
   `contacts.valueOrNull?.isEmpty ?? true` cho `true` khi provider còn loading,
   nên frame đầu tiên có thể hiện trạng thái sổ trống cho một sổ có dữ liệu.

## Cách cập nhật file này

Ở task **cuối** của mỗi feature (`/spec-implement` bước 3.5): đổi trạng thái mã
`BF-*`, điền đường dẫn code thật, và xoá dòng tương ứng ở "Known gaps" nếu đã
lấp. Nếu lát cắt vừa xong **không** phủ hết `AC-*` của mã đó, để `🟡` và ghi rõ
còn thiếu tiêu chí nào — giống mục "một phần" ở trên. Ghi `✅` khi chưa xong hết
là cách nhanh nhất làm file này thành vô dụng.
