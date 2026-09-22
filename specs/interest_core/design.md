# Design — `interest_core`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-DEBT-04`](../../docs/business_specs/BF-DEBT-04-lai-suat.md) · Thiết kế dữ liệu:
> [ADR-0005](../../docs/adr/0005-interest-model.md) · Mock giao diện:
> [interest-form.html](../../docs/ui-mockups/interest-form.html)
> Ràng buộc: [conventions.md](../../docs/conventions.md), [state.md](../../docs/state.md),
> [architecture.md](../../docs/architecture.md), [domain_model.md](../../docs/domain_model.md)

Đây là lát cắt **chạm tiền nhiều nhất** của dự án, nên thiết kế xoay quanh ba nguyên tắc:

1. **Khoản không lãi đi đường cũ nguyên vẹn** (`REQ-8.1`). Mọi hàm `DebtCalc` có sẵn giữ chữ ký;
   phần lãi chỉ thêm tham số `today` **tuỳ chọn có tên**. Khoản không có lãi không đọc `today`
   và cho cùng kết quả từng bit — 829 test cũ là bằng chứng hồi quy.
2. **Sai thì kêu, không sai âm thầm.** Khoản có lãi mà caller quên `today` → `StateError`, không
   lặng lẽ tính ra số gốc. Một chỗ gọi sót sẽ crash trên khoản có lãi chứ không hiện sai tiền.
3. **Một nơi tính tiền.** Mọi phép tính lãi nằm trong `utils/debt_calc.dart` (rule 2); widget và
   notifier chỉ đọc kết quả.

## data/models

- `InterestRateUnit { month, year }` và `InterestMethod { declining, fixed }` — enum có
  `storageValue`/`fromStorage` như `DebtDirection` (`month`/`year`, `declining`/`fixed`).
- `InterestTerms` (`@freezed`): `ratePpm` (`int`, **phần triệu của đơn vị người dùng nhập**:
  `1_000_000` = 100%, nên 2,78% = `27_800`), `rateUnit`, `method`, `termMonths`. Chạy lại
  `build_runner`, không sửa tay `*.freezed.dart` (rule 14).
- `Debt` thêm `InterestTerms? interest` (mặc định `null`). **Không** vào `toMap`/`fromMap` của
  bảng `debts` — điều khoản sống ở bảng riêng và do repository gắn vào. `Debt.fromMap` không đổi.
- Ngoại lệ hẹp của ADR-0002: `extension type const Van(int units)` — **đơn vị vạn = 0,0001 đồng**,
  khai báo trong `debt_calc.dart`. Là một kiểu riêng để 0,0001 đồng không bao giờ bị cộng nhầm
  với một đồng.

## data/db — `AppDatabase`

`_version = 2`. `_onCreate` tạo thêm bảng; `_onUpgrade` thêm `if (oldVersion < 2)` chạy cùng câu
`CREATE TABLE` (rule 6 — cả hai, luôn luôn). Khoản đang có **không** được migrate: không có dòng
= không lãi (ADR-0005).

```sql
CREATE TABLE interest_terms (
  debt_id     INTEGER PRIMARY KEY REFERENCES debts(id) ON DELETE CASCADE,
  rate_ppm    INTEGER NOT NULL CHECK (rate_ppm > 0),
  rate_unit   TEXT    NOT NULL CHECK (rate_unit IN ('month', 'year')),
  method      TEXT    NOT NULL CHECK (method IN ('declining', 'fixed')),
  term_months INTEGER NOT NULL CHECK (term_months >= 1),
  created_at  INTEGER NOT NULL
)
```

`debt_id` là khoá chính nên "0..1 với `debts`" do DB ép, không phải do code nhớ. ADR-0005 có cột
`accrues_from`; **lát này bỏ** vì chưa có mốc *từ hạn trả* — lát nâng cao sẽ thêm bằng `_version = 3`.

## data/repositories — `DebtRepository`

Điều khoản lãi **không có đời sống ngoài khoản nợ**, và `REQ-3` đòi lưu cả hai trong một giao dịch,
nên chúng do `DebtRepository` quản (một ngoại lệ có chủ đích của "một repo mỗi bảng", ghi ở doc
comment class):

- Mọi `getAll`/`getByContact`/`getById`: một truy vấn `interest_terms`, gắn theo `debt_id`.
- `create({..., InterestTerms? interest})`: `db.transaction` insert `debts` rồi `interest_terms`.
- `update(Debt)`: transaction; `debt.interest == null` → xoá dòng, ngược lại **upsert**
  (`ConflictAlgorithm.replace`).
- `delete`/`deleteMany`: xoá `interest_terms` **trước**, tường minh, cùng lý do `payments`
  không trông vào cascade.

## data/backup

`backupFormatVersion = 2`. Mỗi khoản trong `debts[]` có thêm khoá `interest` (`null` hoặc object 4
trường). Decode: `format` 1 (không khoá đó) → `interest = null`; `format > 2` → từ chối bằng câu
kiểm tra **đã có** (`REQ-13`). Khoá `interest` sai kiểu → `BackupFormatException` như các trường khác.

## utils/debt_calc.dart — nơi duy nhất tính lãi

### Quy ước đếm thời gian (chốt `BR-54`)

```
ord360(d) = 360·năm + 30·(tháng−1) + (d là ngày cuối tháng ? 30 : min(ngày, 30))
ngày360(a, b) = ord360(b) − ord360(a)        // luôn cộng được: a→b + b→c == a→c
```

Hiệu của một hàm thì **cộng được tuyệt đối** — không phải xấp xỉ — nên các đoạn gốc-đổi-giữa-chừng
cộng lại khớp đoạn gộp (`REQ-5.1`). Ngày cuối tháng tính là 30 nên `31/01 → 28/02` là đúng **một tháng
tròn**. Chi phí biết trước: năm nhuận, `28/02 → 29/02` đếm 2 ngày (1/15 lãi tháng) — chấp nhận và có
test khoá hành vi.

### Công thức một đoạn

Với gốc `B` đồng, `d` ngày360, lãi `ratePpm` theo đơn vị (`mult` = 1 nếu tháng, 12 nếu năm):

```
vạn = B · 10⁴ · ratePpm · d / (10⁶ · 30 · mult)  =  B · ratePpm · d ~/ (3000 · mult)
```

Chia nguyên **một lần mỗi đoạn**, cắt phần dưới 1 vạn (≤ 0,0001đ/đoạn). Tích trung gian tính bằng
`BigInt` rồi đưa về `int`; quá `int64` → `StateError('lãi vượt giới hạn')`, không quấn vòng. Kiểm 3.000
đồng: `100000 · 10000 · 90 ~/ 3000 = 30_000_000 vạn` ✓.

### Hàm chính

```dart
static InterestBalance interestBalance(Debt debt, Iterable<Payment> payments, DateTime today);
```

Chỉ gọi khi `debt.interest != null`. Phát lại theo thời gian (ngày rồi `createdAt`, rồi `id`):

1. `cursor = debt.date`; `principal = principal·10⁴` vạn; `interest = 0`; `stopped = false`.
2. Mỗi lần trả: cộng lãi `cursor → ngày trả` (nếu chưa `stopped`); rồi áp `min(số trả, interest)`
   vào lãi, **phần còn lại trừ gốc** (gốc có thể âm, `BR-15`); `principal ≤ 0` → `stopped`.
3. Sau lần trả cuối: cộng lãi `cursor → today` nếu chưa `stopped`.

Gốc tính lãi: *giảm dần* = gốc còn lại (nếu > 0); *cố định* = gốc ban đầu, cho tới `stopped`.
Lần trả **trước** ngày phát sinh coi như cùng ngày phát sinh (0 ngày).

`InterestBalance` = `({Van principal, Van interest, int dueRounded})`; `due = principal + interest`;
`dueRounded = floor((due + 5000) / 10000)` — **gần nhất, 0,5 lên** (`BR-62`). Số âm thì `interest == 0`
(lãi đã dừng), nên `dueRounded < 0` = trả dư.

### Tương thích ngược — cách các hàm cũ đổi

```dart
static int remaining(Debt d, Iterable<Payment> p, {DateTime? today}) =>
    d.interest == null ? d.principal - paid(d, p) : _need(d, p, today).dueRounded;
```

`status`, `isDone`, `isContactDone`, `isOverdue`, `daysOverdue`, `daysUntilDue`, `isDueSoon`, các
`total*`, `netBalance`, `contact*`, `figures`, `remainingAfter`, `overpayBy`, `splitOrder` cùng dạng: nhận
`today` (nhiều hàm **đã** có), khoản không lãi không đọc nó. `_need` ném `StateError` nếu `today == null`.

- **`status`** khoản có lãi: `dueRounded ≤ 0` → `settled`; `paid ≤ 0` → `open`; còn lại `partial`.
- **`isDone`** = `dueRounded == 0` (`BR-48`, `REQ-8`). Trả dư (`< 0`) vẫn **không** done.
- `remaining` khoản có lãi = `dueRounded` (**đã gồm lãi**), nên `totalReceivable`/`Payable` gộp gốc + lãi
  (`REQ-10.2`) mà không cần đổi thân hàm ngoài việc chuyển `today`.
- `DebtFigures` thêm `hasInterest`, `principalOwed` (`Van`), `interest` (`Van`), `dueExact` (`Van`) — khoản
  không lãi: `hasInterest == false`, ba số kia bằng `principal·10⁴`, `0`, `principal·10⁴`.

### Các hàm mới nhỏ

- `exceedsCivilRateCap(ratePpm, unit)` — quy ra năm (`tháng ×12`) so với hằng có tên
  `civilRateCapPpmPerYear = 200_000` (20%), chú thích BLDS 2015 Điều 468 và **ngày kiểm 2026-09-21**.
- `termEnd(String date, int months)` → `yyyy-MM-dd`, cuối tháng thì lấy ngày cuối (`REQ-2.3`).
- `projectedInterest(...)` — **lãi dự kiến cả kỳ** chưa trả: `interest` tại `termEnd`, dùng cho xem trước.
- `settleAmount(debt, payments, today)` — số tiền tất toán làm tròn (int đồng) cho pre-fill và tất toán nhiều
  khoản (`REQ-11`); khoản không lãi = `remaining`.

## utils/number_format.dart

`formatVan(Van)` → `1.234,5678 đ` (4 số thập phân, `.` nghìn, `,` thập phân, U+00A0, U+2212). Không
đụng `formatMoney` — gốc và tiền trả vẫn đồng nguyên. Test dùng `test/support/money_chars.dart`.

## providers

- `DebtsNotifier.add/edit` nhận `InterestTerms? interest`; vẫn `state = AsyncData(await _repo.getAll())`.
- Mọi provider tính tiền (`ledgerSummaryProvider`, `contactLedgerProvider`, `debtDetailProvider`,
  `settleTotalsProvider`, `outstandingDebtIdsProvider`, `reminderSlipProvider`, `bookSnapshotProvider`,
  `ledgerRowsProvider`, …) chuyển `today: ref.watch(currentDateProvider)` xuống `DebtCalc`.
- `interestRoundedProvider = StateProvider.autoDispose<bool>((_) => false)` — nút **Làm tròn**, một công
  tắc cho cả màn, tự reset khi rời màn (`REQ-9.1`). Là state UI, không phải state nghiệp vụ.

## features/interest_core/

```
interest_draft.dart      InterestDraft — giá trị đang nhập + parse/validate thuần Dart
interest_section.dart    card "Lãi suất": ô % + Tháng|Năm · chip kỳ hạn · cách tính · xem trước · cảnh báo trần
interest_breakdown.dart  khối "gốc · lãi · số tiền tất toán · Làm tròn" cho màn chi tiết + dòng khoản
```

- **`InterestDraft`** giữ chuỗi người dùng gõ (`rateText`, `unit`, `termMonths?`, `method`), có
  `parse() → InterestTerms?` và các lỗi tách riêng (`rateInvalid`, `termMissing`). Rỗng/`0` → `null` =
  không lãi (`REQ-1.1`). `>4` số thập phân bị chặn **tại ô nhập** (`inputFormatter`), không làm tròn thầm.
  Thuần Dart, test không cần Flutter (giống `debt_entry_validation.dart`).
- **`InterestSection`**: `WHILE ratePpm > 0` mới dựng phần kỳ hạn/cách tính/xem trước (`REQ-1.1`,
  `REQ-2`). Chip kỳ hạn `6·12·24·36·60·Khác…`. Điền `dueDate` qua callback `onTermChanged` — màn cha giữ
  `DateField` (`REQ-2.3`). Cảnh báo trần dùng `context.colors.error` (không dùng `payable`).
- **Nâng cao**: lát này **không dựng** nút "Tuỳ chọn nâng cao" — không có gì bên trong (`BR-77`, lát sau).
- Khoá đổi sau lần trả đầu (`REQ-3.1`): `InterestSection(locked: true, lockedReason: …)` hiện giá trị chỉ
  đọc kèm lý do; màn `debt_edit` truyền `locked` từ `payments` của khoản.

### Nối vào màn có sẵn

| Màn | Đổi |
|---|---|
| `debt_entry_screen.dart` | thêm `InterestSection` dưới ô hạn trả; lưu `interest:` cùng `create` |
| `debt_edit_screen.dart` | như trên, `locked` khi có lần trả; `edit(debt.copyWith(interest:))` |
| `contact_ledger/debt_detail_screen.dart`, `payment_entry/widgets/debt_balance_header.dart` | `InterestBreakdown` thay số còn lại trần |
| `payment_entry/payment_form_sheet.dart` | pre-fill = `settleAmount`; cảnh báo trả dư xét số đã làm tròn |
| `all_settle/*` | số mỗi khoản = `settleAmount` (`REQ-11.1`) |
| `reminder/*` | phiếu hiện gốc · lãi · tổng; số và QR = `settleAmount` (`REQ-11.2`) |
| `delete_settled/*` | hộp xác nhận thêm dòng lãi đã trả (`REQ-11.3`) |

## Chiều nợ, trả một phần, trả dư, quá hạn

- **Chiều nợ**: `interestBalance` không đọc `direction`; chiều chỉ ảnh hưởng chỗ hiện (`MoneyText`) và tổng.
- **Trả một phần**: `status` giữ nhánh `partial`; test "chỉ đủ lãi" → gốc **không đổi**.
- **Trả dư**: `dueRounded < 0`, gốc âm (không kẹp), lãi dừng; hiển thị **0** khi `dueRounded == 0`
  dù gốc thô là −0,4322 (`Open Questions #3`).
- **Quá hạn**: `isOverdue` giữ so theo ngày; chỉ `status` đổi nghĩa.

## `split_payment` (Open Questions #2)

`splitOrder` **loại khoản có lãi** (`debt.interest != null → continue`) kèm comment dẫn `BF-PAY-03`. Đây
là chỗ duy nhất lát này chạm code `split_payment`, và là đổi một dòng.

## Error Handling

| Lỗi | Xử lý |
|---|---|
| Lưu khoản + điều khoản lỗi | transaction rollback → cả hai không lưu; UI `try/catch` + `AppToast`, giữ form (rule 9) |
| `interestBalance` tràn `int64` | `StateError`; UI không bắt — là bug dữ liệu ngoài giới hạn, không phải luồng thường |
| Khoản có lãi mà thiếu `today` | `StateError` (lỗi lập trình, thấy ngay ở test) |
| Nhập file sao lưu `format` > 2 | `BackupFormatException` có sẵn |

## Requirements Traceability

| REQ | Nơi thực hiện |
|---|---|
| REQ-1, 1.1, 2, 2.1, 2.2 | `interest_draft.dart`, `interest_section.dart`, wiring hai màn |
| REQ-2.3, 2.4 | `DebtCalc.termEnd`, `InterestSection.onTermChanged` |
| REQ-3, 3.1, 12 | `AppDatabase`, `DebtRepository`, `InterestSection.locked` |
| REQ-4, 4.1 | `DebtCalc.exceedsCivilRateCap`, `InterestSection` |
| REQ-5…7.1 | `DebtCalc.interestBalance`, `Van`, `ord360` |
| REQ-8, 8.1, 8.2 | `DebtCalc.status/isDone/remaining` + test hồi quy |
| REQ-9, 9.1 | `formatVan`, `interestRoundedProvider`, `InterestBreakdown` |
| REQ-10…10.2 | `InterestBreakdown`, `DebtFigures`, `total*` |
| REQ-11…11.3 | `settleAmount`, `payment_form_sheet`, `all_settle`, `reminder`, `delete_settled` |
| REQ-13 | `backup_codec.dart` |
