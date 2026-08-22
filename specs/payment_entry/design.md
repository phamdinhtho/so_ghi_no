# Design — `payment_entry`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-PAY-01` — Ghi lần trả nợ](../../docs/business_specs/BF-PAY-01-ghi-lan-tra-no.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

## Nguyên tắc tiền, ghi trước mọi thứ khác

- **Mọi giá trị tiền trong lát cắt này là `int`, đơn vị đồng** — `Payment.amount`,
  giá trị parse từ ô nhập, số dư ra, số còn lại xem trước. Không `double`, không
  `num`, không `REAL` (`BR-01`,
  [adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md)).
- **Mọi phép tính tiền của lát cắt này nằm trong `lib/utils/debt_calc.dart`.**
  Công thức dùng, không tính lại ở đâu khác:

  ```
  paid(debt)            = Σ amount của mọi Payment có debtId == debt.id
  remaining(debt)       = principal − paid(debt)         // ÂM khi trả dư
  status(debt)          = settled nếu paid ≥ principal   // ≥, không phải >
                        = open    nếu paid == 0
                        = partial còn lại
  isOverdue(debt)       = status ≠ settled ∧ dueDate ≠ null ∧ dueDate < hôm nay
  remainingAfter(d,p,x) = remaining(d,p) − x             // xem trước, cũng ÂM được
  overpayBy(d,p,x)      = max(0, x − remaining(d,p))     // số DƯ RA, không phải remaining
  totalReceivable/totalPayable  — khoản có remaining ≤ 0 đóng góp 0 (BR-22)
  ```

- `overpayBy` là chỗ duy nhất trong lát cắt này có `max(0, …)`, và nó **không phải
  là kẹp `remaining`**: nó trả về *số dư ra* để in vào câu cảnh báo. `remaining`
  và `remainingAfter` không bao giờ được kẹp (`BR-15`, REQ-6.1).
- Ô nhập không tự cộng/trừ gì: nó parse chuỗi → `int` bằng
  `parseAmountInput` (`utils/number_format.dart`) rồi đưa `int` đó cho `DebtCalc`.

## data/models

**Không có model mới, không đổi schema, không bump `_version`, không thêm nhánh
`onUpgrade`** — trả lời cả hai phần: không cột mới nên không có gì để migrate.

`lib/data/models/payment.dart` đã có đủ và đúng: `id`, `debtId`, `amount` (`int`
đồng, luôn dương), `date` (`yyyy-MM-dd`), `note?`, `createdAt` (epoch millis), kèm
`toMap`/`fromMap` snake_case. Doc comment của nó đã nói `amount` **được phép**
vượt số còn lại và `date` **được phép** sau `dueDate` — khớp `BR-15`/`BR-16`,
không cần sửa.

Ràng buộc DB đã có sẵn và lát cắt này dựa vào chúng, không dựng lại:
`payments.amount INTEGER NOT NULL CHECK (amount > 0)` (`BR-02` ở tầng cuối) và
`debt_id … REFERENCES debts(id) ON DELETE CASCADE` (không có lần trả mồ côi,
REQ-14).

## data/repositories

**Không có repository mới, không thêm method.** `PaymentRepository` đã có đúng
những gì cần:

```dart
class PaymentRepository {
  PaymentRepository(this._db);
  final AppDatabase _db;

  Future<List<Payment>> getAll();                 // dùng qua paymentsProvider
  Future<List<Payment>> getByDebt(int debtId);    // KHÔNG dùng ở lát cắt này — xem dưới
  Future<Payment> create({required int debtId, required int amount,
                          required String date, String? note});
  Future<void> update(Payment payment);           // không dùng (sửa lần trả out of scope)
  Future<void> delete(int id);
  // CRUD-only. KHÔNG thêm getRemaining/getPaidTotal/getOverdue — đó là debt_calc.
}
```

Vì sao **không** dùng `getByDebt` dù nó tồn tại: toàn bộ bảng `payments` đã nằm
trong `paymentsProvider` (vài KB ở quy mô cá nhân), nên lọc theo `debtId` trong
bộ nhớ vừa tránh một truy vấn N+1 vừa đảm bảo form và các tổng đọc **cùng một
snapshot**. Một truy vấn riêng cho form là một nguồn thứ hai có thể lệch với
`ledgerSummaryProvider` trong đúng cái frame người dùng vừa bấm lưu.

## utils/debt_calc.dart

**Dùng lại, không sửa**: `paid`, `remaining`, `status`, `isOverdue`,
`daysOverdue`, `totalReceivable`, `totalPayable`, `netBalance`, `contactBalance`.

Đã kiểm `_sumRemaining` trong code hiện tại:

```dart
final left = remaining(debt, payments);
if (left > 0) total += left;
```

→ khoản trả dư (`left < 0`) đóng góp `0`, **không** kéo tổng của người khác xuống.
`BR-22` / `AC-PAY-01-04` / REQ-7 **đã đúng ở code hiện có**; lát cắt này không sửa
gì ở đây, chỉ **ghim nó bằng test** (task T8) để một refactor sau không đổi
`if (left > 0)` thành `total += left`.

**Thêm hai hàm thuần** (`static`, không Flutter, không DB), cả hai chỉ để phục vụ
phần *xem trước trước khi lưu* — nếu tính ở widget thì đó là phép tính tiền lần
thứ hai:

```dart
/// Số còn lại NẾU ghi thêm một lần trả [extra] đồng. Âm khi trả dư — không kẹp.
static int remainingAfter(Debt debt, Iterable<Payment> payments, int extra) =>
    remaining(debt, payments) - extra;

/// Số DƯ RA nếu ghi thêm [extra] đồng; 0 khi không dư. Đây là số để in vào câu
/// cảnh báo trả dư (BR-15) — nó KHÔNG phải remaining bị kẹp về 0.
static int overpayBy(Debt debt, Iterable<Payment> payments, int extra) {
  final after = remainingAfter(debt, payments, extra);
  return after < 0 ? -after : 0;
}
```

Cả hai phải có test riêng (T8 ép điều này).

**Không** thêm hàm nào cho phần xem trước khi **xoá**: bỏ một `Payment` khỏi danh
sách rồi gọi `remaining` / `status` / `isOverdue` đã có là **lọc danh sách**, không
phải phép tính tiền, nên nó được phép nằm ở tầng gọi:

```dart
final after = payments.where((p) => p.id != target.id);
DebtCalc.remaining(debt, after);            // số còn lại sau khi xoá  (REQ-12)
DebtCalc.status(debt, after);               // settled → open/partial   (REQ-12.1)
DebtCalc.isOverdue(debt, after, today);     // có quay lại quá hạn không (EC-07)
```

Cố ý không dựng một `Payment` giả để mô phỏng cho nhánh *thêm*: đó là lý do
`remainingAfter`/`overpayBy` nhận `int` thay vì nhận một `Payment`.

## providers/app_providers.dart

Một provider mới, **plain Riverpod, không `@riverpod`, không codegen**. Theo
decision tree ở [state.md](../../docs/state.md) đây là **case 3** (giá trị tính
từ dữ liệu đã load) → `Provider`, **không** `AsyncNotifier`, và **không** một câu
`SELECT SUM(...)` nào:

```dart
typedef DebtBalance = ({
  Debt debt,
  List<Payment> payments,   // chỉ payment của debt này, mới nhất trước
  int paid,
  int remaining,            // ÂM khi trả dư
  DebtStatus status,
  bool isOverdue,
  int daysOverdue,
});

/// `null` khi khoản nợ không còn tồn tại (EC-06 — bị xoá lúc form đang mở).
final debtBalanceProvider = Provider.family<AsyncValue<DebtBalance?>, int>((ref, debtId) {
  final debts = ref.watch(debtsProvider);
  final payments = ref.watch(paymentsProvider);
  // Chờ CẢ HAI nguồn: một remaining tính trên danh sách payment chưa load xong
  // không lỗi, nó ra một con số hợp lý và sai — hiện khoản nợ như chưa trả gì.
  if (debts.isLoading || payments.isLoading) return const AsyncLoading();
  if (debts.hasError) return AsyncError(debts.error!, debts.stackTrace!);
  if (payments.hasError) return AsyncError(payments.error!, payments.stackTrace!);
  // ... tìm debt theo id (null → AsyncData(null)), lọc payments theo debtId,
  //     gọi DebtCalc cho từng trường, today = todayDateOnly()
});
```

- Không `.autoDispose` (nhất quán với các provider hiện có; dữ liệu nhỏ, đọc từ
  nhiều nơi).
- **Mutation dùng lại nguyên `PaymentsNotifier.add` / `PaymentsNotifier.delete`
  đã có** — không thêm method, và tuyệt đối không đặt tên method nào là `update`
  (`AsyncNotifierBase.update` đã chiếm; dự án này dùng `edit`).
- **`ref.invalidate` nào?** Không cần cái nào. `add`/`delete` của
  `PaymentsNotifier` gán lại `state = AsyncData(await _repo.getAll())`, và mọi
  thứ hiển thị số dư (`ledgerSummaryProvider`, `debtBalanceProvider` mới) là
  `Provider` watch `paymentsProvider` → tự tính lại. Điều này chỉ đúng vì không
  có notifier nào cache một cái tổng; nếu lát cắt sau thêm một cái, kết luận này
  hết đúng. (Hai cascade *có* cần invalidate — xoá `Contact`, xoá `Debt` — đã
  được xử lý sẵn ở `ContactsNotifier.delete` / `DebtsNotifier.delete`; lát cắt
  này không chạm vào.)

## features/`payment_entry`/

```
lib/features/payment_entry/
  payment_form_sheet.dart              modal bottom sheet: form ghi lần trả
  widgets/
    debt_balance_header.dart           gốc / đã trả / còn lại + chiều nợ
    payment_warning_dialog.dart        gộp cảnh báo trả dư + ngày trả bất thường
    payment_history_list.dart          danh sách lần trả + hành động xoá
    delete_payment_dialog.dart         xác nhận xoá, nêu cái gì & bao nhiêu
```

**`payment_form_sheet.dart`** — `ConsumerStatefulWidget`, mở bằng
`showModalBottomSheet` qua một hàm helper `openPaymentFormSheet(context, debtId)`
trong cùng file. `watch(debtBalanceProvider(debtId))` và `.when(data:, error:,
loading:)` tường minh.

- Ô số tiền: `TextEditingController` khởi tạo bằng `formatAmountInput` của
  `remaining` khi `remaining > 0`, để **trống** khi `remaining <= 0` (REQ-2,
  REQ-2.1). `keyboardType: TextInputType.number`, format nhóm hàng nghìn mỗi lần
  gõ, đọc ra bằng `parseAmountInput` → `int?`. Lỗi rỗng/`0` hiện **inline** qua
  `errorText` của `InputDecoration`, không phải `AppToast` (REQ-3) — và dùng
  `context.scheme.error`, **không** `context.colors.payable`, để một lỗi nhập
  không đọc thành "bạn đang nợ".
- Ngày trả: mặc định `todayDateOnly()`, chọn bằng `showDatePicker` (locale `vi` đã
  bật ở `main.dart`), lưu bằng `toStorageDate` → `yyyy-MM-dd`. Không có cách biểu
  diễn ngày thứ ba.
- Ghi chú: `TextField` tuỳ chọn.
- `dispose()` mọi controller và `FocusNode`. `if (!context.mounted) return;` sau
  mọi `await` trước khi dùng `BuildContext`. `const` ở mọi constructor được.

**`debt_balance_header.dart`** — `StatelessWidget` nhận `int principal`,
`int paid`, `int remaining`, `DebtDirection direction`, `DebtStatus status`. Không
đọc provider, không có phép `+`/`-` nào trong `build()`. Hiển thị tiền bằng
`MoneyText`:

- gốc và đã trả: `MoneyText(amount: …, direction: direction, size: MoneySize.medium)`
- còn lại: `MoneyText(amount: remaining, direction: direction, size: MoneySize.large, showLabel: true)`
- khi `status == settled`: thêm `DebtStatusBadge(status: status)` và, nếu
  `remaining < 0`, một dòng chữ nêu rõ **số dư ra** (`formatMoney(-remaining)`) —
  đây là phần "nói rõ khoản này đã tất toán trước khi cho ghi tiếp" của `AF-02`
  (REQ-2.1).

**Chiều nợ hiển thị bằng gì**: dấu (`+`/`−` do `MoneyText` sinh từ `direction`) +
nhãn chữ *phải thu* / *phải trả* (`showLabel: true`) + màu semantic. Ba lớp mã
hoá, mất một lớp vẫn đọc được nghĩa. Không có `Text` số tiền tự viết ở đâu trong
lát cắt này, không `toString()` trên một số tiền.

**`payment_warning_dialog.dart`** — `AlertDialog` nhận một danh sách cảnh báo đã
tính sẵn (`List<String>`) + callback xác nhận. Gộp hai cảnh báo vào **một** bước
(xem Open Question 4 của requirements):

- trả dư (REQ-6): câu chữ nêu số dư ra từ `DebtCalc.overpayBy(...)` và số còn lại
  sau khi lưu từ `DebtCalc.remainingAfter(...)`, ví dụ *"Số tiền vượt số còn lại
  200.000 đ. Khoản nợ sẽ thành đã tất toán với số còn lại −200.000 đ."* Nút xác
  nhận là hành động thường (không phá huỷ) — **không chặn** (`BR-15`).
- ngày trả trước ngày phát sinh nợ (REQ-9): so sánh chuỗi `yyyy-MM-dd` (sắp xếp
  được như text) — không cần hàm tính tiền nào.
- **Không** cảnh báo cho trả muộn (REQ-8) và ngày tương lai (REQ-8.1). Ghi ở đây
  để một lần review sau không "bổ sung thiếu sót" một cảnh báo mà `BR-16` và
  `EC-05` cố tình không có.

**`payment_history_list.dart`** — nhận `List<Payment>` + `DebtDirection` +
`ValueChanged<Payment> onDelete`. Mỗi dòng: ngày (`formatDisplayDate`), ghi chú,
`MoneyText(amount: p.amount, direction: direction, muted: true)` (lần trả là dữ
liệu lịch sử), nút xoá ≥48×48 có `semanticLabel`. Sắp `date DESC, createdAt DESC`
— đúng thứ tự `PaymentRepository.getAll()` đã trả về, chỉ lọc theo `debtId`.

**Hai trạng thái rỗng, câu chữ khác nhau** (`AppEmptyState`):

1. *Khoản nợ chưa có lần trả nào* — "Chưa ghi lần trả nào cho khoản này", kèm
   hành động ghi lần trả đầu tiên (REQ-11.1).
2. *Khoản nợ không còn tồn tại* (`debtBalanceProvider` trả `AsyncData(null)`,
   `EC-06`) — "Khoản nợ này không còn trong sổ", hành động duy nhất là đóng
   sheet. Không dùng lại câu của (1): ở đây không phải "chưa có dữ liệu" mà là
   "dữ liệu đã mất", hai chuyện khác nhau.

**Entry point điều hướng**: không tab mới trong `_RootShell`. Form mở bằng
`showModalBottomSheet` từ màn hình *Chi tiết khoản nợ* — màn hình đó thuộc
`BF-DEBT-01`/`BF-OVW-02` và **hiện chưa tồn tại** (`lib/features/` chỉ có
`overview/`, `contacts/`, `settings/`). Đó là Open Question 1 của
`requirements.md`; task wire-up (T13) phụ thuộc câu trả lời và không được tự tạo
màn hình chi tiết khoản nợ trong lát cắt này.

## API Contract

**N/A — offline-only.** App này không có backend, không `dio`/`http`, không import
mạng nào. Xem [adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md).

## Error Handling

- `PaymentRepository.create` / `delete` để `DatabaseException` propagate — không
  `Either`, không `Failure`. Hai lỗi thực tế đáng kể: FK constraint khi `debtId`
  không còn tồn tại (`EC-06`) và `CHECK (amount > 0)` (chốt cuối của `BR-02`, lẽ
  ra đã bị chặn inline ở REQ-3).
- `PaymentsNotifier.add` / `delete` là **method imperative** → **không** tự bắt
  lỗi vào `AsyncValue.error`. UI phải `try/catch` + `AppToast.error(...)`, giữ
  sheet đang mở, không đóng khi lỗi (REQ-14). `settings_screen.dart` là hình mẫu.
- `EC-06` được chặn **hai lớp**: `debtBalanceProvider(debtId)` trả `null` →
  sheet chuyển sang trạng thái rỗng (2) và vô hiệu nút lưu; và nếu vẫn race, FK
  constraint của DB từ chối insert → toast lỗi. Lớp thứ hai mới là lớp bảo đảm
  "không tạo lần trả mồ côi", lớp thứ nhất chỉ là câu thông báo tử tế hơn.
- **Thao tác phá huỷ**: xoá một lần trả (`BR-17`). `delete_payment_dialog.dart`
  phải nêu **cái gì và bao nhiêu**, không "Bạn có chắc không?" — bốn mảnh, tính
  bằng cách loại `Payment` đó khỏi danh sách rồi gọi `DebtCalc`:
  1. số tiền của lần trả bị xoá và ngày của nó;
  2. số còn lại **sẽ thành** bao nhiêu (`remaining` trên danh sách đã loại);
  3. nếu `status` đổi từ `settled` sang `open`/`partial`: nói rõ khoản nợ quay về
     **còn nợ** (REQ-12.1);
  4. nếu `isOverdue` trên danh sách đã loại là `true`: nói rõ khoản nợ sẽ **xuất
     hiện lại trong danh sách quá hạn** (`EC-07`).

  Không undo, không bản trên server — nên câu xác nhận là lớp bảo vệ duy nhất.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-PAY-01-01` | REQ-3, REQ-3.1, REQ-4 | `payment_form_sheet.dart` — validate inline + `parseAmountInput`; `PaymentsNotifier.add`; `DebtCalc.status` → `partial` |
| `AC-PAY-01-02` | REQ-5 | `DebtCalc.status` (`paid >= principal`) + `DebtCalc.remaining` = 0; hiển thị qua `debt_balance_header.dart` + `DebtStatusBadge` |
| `AC-PAY-01-03` | REQ-6, REQ-6.1 | `DebtCalc.overpayBy` / `remainingAfter` (mới) + `payment_warning_dialog.dart`; `remaining` âm giữ nguyên qua `debtBalanceProvider` → `MoneyText` |
| `AC-PAY-01-04` | REQ-7 | `DebtCalc._sumRemaining` (`if (left > 0)`) — đã đúng sẵn, được ghim bởi test T8; `ledgerSummaryProvider` không đổi |
| `AC-PAY-01-05` | REQ-8, REQ-8.1 | `DebtCalc.isOverdue` trả `false` khi `settled`; form không cảnh báo theo ngày trả; `ledgerSummaryProvider.overdueCount` tự giảm |
| `AC-PAY-01-06` | REQ-10 | `DebtCalc.paid`/`remaining` trên `int`; `Payment.amount` là `int` đồng suốt tuyến |
| `AC-PAY-01-07` | REQ-11, REQ-11.1, REQ-12, REQ-12.1, REQ-13 | `payment_history_list.dart`, `delete_payment_dialog.dart`, `PaymentsNotifier.delete`, `debtBalanceProvider` tính lại |
| `AC-PAY-01-08` | REQ-1, REQ-2, REQ-2.1 | `payment_form_sheet.dart` — prefill từ `remaining`, vẫn editable; `debt_balance_header.dart` |
| — (`EC-04`) | REQ-9 | `payment_warning_dialog.dart` — so `date` với `debt.date` dạng `yyyy-MM-dd` |
| — (`EC-05`) | REQ-8.1 | `payment_form_sheet.dart` — cho lưu ngày tương lai, không cảnh báo |
| — (`EC-06`) | REQ-14 | `debtBalanceProvider` trả `null` + FK constraint ở `payments.debt_id`; `try/catch` + `AppToast.error` |

Ba dòng cuối có ô `AC` trống là **thiếu ở tầng nghiệp vụ**, đã nêu ở Open
Question 2 của `requirements.md` — không phải quên trace.
