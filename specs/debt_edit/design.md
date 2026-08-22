# Design — `debt_edit`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-DEBT-02` — Sửa / xoá khoản nợ](../../docs/business_specs/BF-DEBT-02-sua-xoa-khoan-no.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

Layer-first, không Clean Architecture: không có `domain/`, không use-case, không
interface repository trừu tượng. Không `@riverpod`/`riverpod_generator`.

## Phụ thuộc vào `specs/debt_entry/` — đọc trước khi làm bất cứ task nào

⚠️ **Lát cắt này KHÔNG dựng form riêng.** `BF-DEBT-02` Main Flow bước 4 sửa đúng
tập trường mà `BF-DEBT-01` nhập, nên hai form có cùng hình dạng. Hai form song
song nghĩa là hai bộ kiểm tra `principal > 0`, hai `inputFormatter` phân cách
nghìn, hai chỗ so hai ngày `yyyy-MM-dd` — và hai chỗ để lệch nhau, đúng kiểu bug
mà `docs/architecture.md` viết ra để ngăn.

Đã đọc `specs/debt_entry/design.md`: lát cắt đó **chưa** dựng một widget form
gộp — form nằm trực tiếp trong `DebtEntryScreen`, ghép từ các widget lá và một
module luật thuần Dart:

```
lib/features/debt_entry/debt_entry_screen.dart       DebtEntryScreen
lib/features/debt_entry/debt_entry_validation.dart   validateAmountInput, ...
lib/features/debt_entry/widgets/direction_picker.dart   ← KHÔNG dùng khi sửa
lib/features/debt_entry/widgets/amount_field.dart       AmountField
lib/features/debt_entry/widgets/date_field.dart         DateField (cả 2 ngày)
lib/features/debt_entry/widgets/contact_picker_sheet.dart ← không cần (không sửa đối tác)
```

**Cách làm ưu tiên — tách một widget form dùng chung** (một refactor *cộng thêm*
trên code của `specs/debt_entry/`, phải thống nhất với chủ lát cắt đó, không
phải việc lát cắt này tự quyết):

```
lib/features/debt_entry/widgets/debt_form.dart   ← đường dẫn dự kiến
```

```dart
/// Giá trị form trả ra khi submit. Tiền là int đồng (BR-01).
typedef DebtFormValue = ({
  int contactId,
  DebtDirection direction,
  int principal,      // đồng, int, luôn dương
  String date,        // yyyy-MM-dd
  String? dueDate,    // null = không có hạn (BR-11)
  String? note,
});

class DebtForm extends ConsumerStatefulWidget {
  const DebtForm({
    super.key,
    this.initial,              // null = ghi mới; != null = điền sẵn (REQ-1, REQ-1.2)
    this.lockedDirection,      // != null -> chiều nợ CHỈ ĐỌC (BR-10, REQ-1)
    this.directionNotice,      // slot widget đặt dưới chiều nợ (REQ-1.1 / AF-02)
    required this.submitLabel, // 'Lưu' khi sửa, 'Ghi nợ' khi tạo
    required this.onSubmit,    // Future<void> Function(DebtFormValue)
  });
}
```

`lockedDirection != null` → dựng `directionNotice` thay cho `DirectionPicker`
(khi sửa thì không có bộ chọn chiều nào cả — `BR-10`). `lockedDirection == null`
là đúng thứ REQ-1.2 cần: sau khi xoá để ghi lại, `initial` mang theo đối tác /
gốc / ngày / hạn / ghi chú nhưng chiều nợ **chưa chọn** (`BF-DEBT-01` bước 2,
`AC-DEBT-01-03` — không đoán chiều).

**Nếu chủ `specs/debt_entry/` không nhận việc tách** `DebtForm`: `DebtEditScreen`
ghép trực tiếp **đúng các widget lá đó** (`AmountField`, `DateField`) và
import **nguyên** `debt_entry_validation.dart` cho `validateAmountInput` /
`dueDateBeforeDebtDate`. Khi đó thứ bị lặp lại chỉ là cái `Column` xếp trường —
**không một luật nào** được viết lần thứ hai. Bị cấm tuyệt đối, kể cả ở phương
án dự phòng: một `validateAmountInput` thứ hai, một `_ThousandsInputFormatter`
thứ hai, một `DateField` thứ hai, hay một bản copy của form trong
`lib/features/debt_edit/`.

**Một tham số nữa cần cho REQ-1.2**: `DebtEntryScreen` hiện không nhận tham số
nào, và `specs/debt_entry/design.md` (mục "Entry point điều hướng") **cố ý hoãn**
tham số điền sẵn cho lát cắt nào cần tới nó. Lát cắt này là một trong số đó, nên
việc thêm `DebtEntryScreen({DebtFormValue? initial})` (chiều nợ trong `initial`
được **bỏ qua** khi mở ở chế độ ghi mới) thuộc phạm vi task T8 ở đây — vẫn là
thay đổi cộng thêm, không đổi hành vi mặc định của lát cắt kia.

## data/models

Không có model mới, không có trường mới, **không đổi schema** → không bump
`_version`, không thêm nhánh `onUpgrade`. Không chạm
`lib/data/db/app_database.dart`.

`Debt` (`lib/data/models/debt.dart`) đã có đủ 4 trường sửa được và
`toMap()` đã ghi cả `contact_id` / `direction` / `created_at` nguyên vẹn, nên
`copyWith` + `update` giữ chúng không đổi "miễn phí" (REQ-2):

```dart
debt.copyWith(
  principal: value.principal, // int đồng (BR-01) — không double, không num
  date: value.date,
  dueDate: value.dueDate,     // null hợp lệ (BR-11, REQ-5.2)
  note: value.note,
)
```

`principal` là `int` **đồng**. `DebtStatus` không được lưu ở đâu (`BR-18`,
REQ-2.1) — nó là enum dẫn xuất, không có cột nào cho nó.

## data/repositories

Không method mới, **không sửa file nào** trong `lib/data/repositories/`. Dùng
đúng hai method đã có ở `lib/data/repositories/debt_repository.dart`:

- `Future<void> update(Debt debt)` — ghi bản sửa (REQ-2).
- `Future<void> delete(int id)` — xoá; các `Payment` của khoản đó mất theo bằng
  `ON DELETE CASCADE` + `PRAGMA foreign_keys = ON` trong `onConfigure`
  (REQ-6.2). Cascade này phải có test riêng, vì mất `PRAGMA` không sinh ra lỗi
  nào — chỉ để lại payment mồ côi vẫn cộng vào mọi tổng.

Cố tình **không** thêm gì cả:

- Không `getPaymentCount(debtId)` / `SELECT COUNT(*)`: số lần trả cho hộp xác
  nhận (REQ-6) đếm từ danh sách `paymentsProvider` đã nằm trong bộ nhớ.
- Không `getRemaining` / `getTotal...`: đó là `utils/debt_calc.dart`.

**Hạn chế đã biết (`EC-07`, REQ-8, Open Question Q5)**: `update` trả `void`, và
`db.update` khớp 0 dòng không phải lỗi — nên sửa một khoản nợ đã bị xoá là một
no-op im lặng. Design này **không** sửa `update` (nó sẽ kéo theo
`app_providers.dart`, file dùng chung); nó phát hiện ở tầng màn hình, xem dưới.

## utils/debt_calc.dart

**Không thêm hàm, không sửa file.** Mọi con số của lát cắt này lấy từ các hàm đã
có (`lib/utils/debt_calc.dart` là nơi duy nhất tính tiền — Rule 2):

| Cần gì | Gọi gì |
|---|---|
| Tổng đã trả (cảnh báo REQ-4, hộp xoá REQ-6) | `DebtCalc.paid(debt, payments)` |
| Số còn lại xem trước, kể cả khi âm (REQ-4, REQ-4.1) | `DebtCalc.remaining(debtSauKhiSua, payments)` |
| Trạng thái sau khi sửa (REQ-2.2, REQ-4.1) | `DebtCalc.status(debtSauKhiSua, payments)` |
| Vào / ra danh sách quá hạn (REQ-5, REQ-5.1) | `DebtCalc.isOverdue(debt, payments, today)` |
| Tổng của sổ đổi đúng bao nhiêu (REQ-4.2, REQ-6.3) | `DebtCalc.totalReceivable` / `totalPayable` qua `ledgerSummaryProvider` |

Công thức không được viết lại ở bất kỳ đâu:
`remaining = principal − paid`, có thể **âm** khi trả dư và không bao giờ bị kẹp
về 0 (`BR-15`); `status = settled` khi `remaining ≤ 0`, `open` khi `paid == 0`,
còn lại `partial` (`BR-18`).

Xem trước cho cảnh báo REQ-4 dùng **cùng một hàm** với lúc lưu — dựng một
`Debt` tạm bằng `copyWith(principal: gốcMới)` rồi gọi `DebtCalc.remaining` trên
nó, chứ **không** viết `gốcMới - paid` trong dialog. Đó chính là chỗ dễ sinh
phép tính tiền thứ hai.

⛔ Trong `debt_edit_screen.dart` và các dialog: không có `+`/`-` nào trên số
tiền, không `fold` cộng payment. Đếm **số lượng** lần trả
(`payments.where((p) => p.debtId == debt.id).length`) không phải phép tính tiền
— nhưng **tổng tiền** của các lần trả đó thì bắt buộc qua `DebtCalc.paid`.

## providers/app_providers.dart

**Không thêm, không sửa provider nào.** File này đang có agent khác dùng và lát
cắt này không cần gì mới — đã đọc và xác nhận đủ:

- `debtsProvider` (`AsyncNotifierProvider<DebtsNotifier, List<Debt>>`) — nguồn
  của khoản nợ đang sửa; `ref.watch` trong `build()` của screen.
- `paymentsProvider` — nguồn để `DebtCalc` tính `paid`/`remaining`/`status` và
  để đếm số lần trả.
- `DebtsNotifier.edit(Debt)` — đã tồn tại, tên là `edit` **không** phải `update`
  (`AsyncNotifierBase` đã khai báo `update` với chữ ký khác → trùng tên là lỗi
  biên dịch). Nó `state = AsyncData(await _repo.getAll())` sau khi ghi.
- `DebtsNotifier.delete(int)` — đã tồn tại và **đã** `ref.invalidate(paymentsProvider)`
  trước khi nạp lại `debts`. Đây đúng là cascade thứ hai mà `docs/state.md` cảnh
  báo, và nó đã được xử lý → REQ-6.2 không cần thêm invalidate nào.
- `ledgerSummaryProvider` là một `Provider` watch cả `debtsProvider` và
  `paymentsProvider`, nên tổng của sổ tự đúng lại sau `edit`/`delete`
  (REQ-2.2, REQ-4.2, REQ-6.3) — **không** thêm `AsyncNotifier` nào chạy
  `SELECT SUM(...)`.

State cục bộ của màn hình (cờ "vừa tự xoá", đang lưu hay không) là state **UI**
của một widget → `setState`, không phải provider (Rule 7, `docs/state.md` case 6).

## features/`debt_edit`/

### `lib/features/debt_edit/debt_edit_screen.dart` (mới)

`ConsumerStatefulWidget`, nhận `required int debtId`. Được push bằng
`Navigator.push(MaterialPageRoute(...))` — không router package.

`build()`:

1. `ref.watch(debtsProvider)` + `ref.watch(paymentsProvider)` + `ref.watch(contactsProvider)`
   (tên đối tác cho câu chữ hộp xoá), xử lý `.when(data:, error:, loading:)` —
   không đọc `.value` trần.
2. Tìm `debt` theo `debtId` trong danh sách. **Không thấy** →
   - nếu `_selfDeleted == true` (người dùng vừa xoá ở đây): không render trạng
     thái lỗi, chỉ chờ pop đã hẹn.
   - nếu không: đây là `EC-07`/REQ-8 — render `AppEmptyState` với câu chữ riêng
     ("Khoản nợ này đã bị xoá", hành động *Quay lại*), và **không** ghi gì.
3. Còn lại: dựng `DebtForm(initial: ..., lockedDirection: debt.direction,
   directionNotice: DirectionLockNotice(...), submitLabel: 'Lưu', onSubmit: _save)`
   — hoặc, theo phương án dự phòng ở mục phụ thuộc trên, ghép `AmountField` +
   `DateField` + `DirectionLockNotice` với luật lấy từ
   `debt_entry_validation.dart`.

`_save(DebtFormValue value)`:

1. Kiểm tra `value.principal > 0` do `validateAmountInput` chặn ngay tại ô nhập
   (REQ-3); màn hình vẫn kiểm lại và không gọi `edit` nếu không hợp lệ. **Lỗi
   này hiển thị inline ở ô nhập, không phải `AppToast`** — xem doc của `AppToast`.
2. Dựng `updated = debt.copyWith(...)`, gom **danh sách cảnh báo**:
   - `DebtCalc.remaining(updated, payments) < 0` → dòng cảnh báo REQ-4, nêu số
     âm bằng `formatMoney(...)` và gợi ý rằng có thể người dùng muốn sửa một lần
     trả. (Bằng đúng 0 thì **không** cảnh báo — Open Question Q4.)
   - có lần trả nào `p.date < updated.date` → dòng cảnh báo REQ-7 kèm **số** lần
     trả sớm hơn.
   - Cả hai cùng thoả → **một** hộp, hai dòng (REQ-7.1).
3. Có cảnh báo → `await showSaveWarningsDialog(...)`; người dùng thoái → không
   lưu, giữ nguyên form.
4. `if (!context.mounted) return;` sau mỗi `await`, rồi
   `await ref.read(debtsProvider.notifier).edit(updated)` trong `try/catch`
   (REQ-10) → `AppToast.success` + `Navigator.pop(context)`.

`_delete({required bool thenReenter})`:

1. Đếm `paymentCount` và lấy `paidTotal = DebtCalc.paid(debt, payments)`.
2. `await showDeleteDebtDialog(...)` (REQ-6). Không xác nhận → không làm gì.
3. `setState(() => _selfDeleted = true)`, rồi
   `await ref.read(debtsProvider.notifier).delete(debt.id)` trong `try/catch`
   (thất bại thì đặt lại cờ + `AppToast.error`).
4. `thenReenter == false` → `Navigator.pop(context)` (REQ-6.4).
   `thenReenter == true` → `Navigator.pushReplacement` sang
   `DebtEntryScreen(initial: ...)` của `debt_entry`, chiều nợ **chưa chọn**
   (REQ-1.2).

Cờ `_selfDeleted` tồn tại để phân biệt hai chuyện trông giống nhau ở bước 2 của
`build()`: "người dùng vừa xoá ở đây" (chuyện bình thường, đang pop) và "khoản
nợ biến mất ở nơi khác" (`EC-07`, phải báo). Không có cờ này thì luồng xoá thành
công sẽ nháy đúng cái thông báo lỗi của REQ-8 trước khi pop.

### `lib/features/debt_edit/widgets/direction_lock_notice.dart` (mới)

`const` constructor, nhận `DebtDirection direction` + `VoidCallback onFixDirection`.
Ba việc, đúng theo `AF-02` / REQ-1.1:

1. Hiện chiều nợ hiện tại bằng **icon + nhãn chữ** (*phải thu* / *phải trả*) —
   không chỉ bằng màu (Rule 4). Màu từ `context.colors.receivable/payable`.
2. Một câu giải thích: chiều nợ của một khoản nợ không đổi được, cách chữa là
   xoá khoản này rồi ghi lại đúng chiều.
3. Một nút chữ *Xoá và ghi lại đúng chiều* gọi `onFixDirection` → màn hình chạy
   `_delete(thenReenter: true)`.

Ở chế độ sửa, widget này **thay thế** `DirectionPicker` của `debt_entry` — không
render một `SegmentedButton` bị vô hiệu hoá. Một ô xám không lời giải thích là
ngõ cụt, và `AF-02` cấm đúng điều đó.

### `lib/features/debt_edit/widgets/delete_debt_dialog.dart` (mới)

```dart
Future<bool> showDeleteDebtDialog(
  BuildContext context, {
  required Debt debt,
  required String contactName,
  required int paymentCount,   // đếm phần tử, không phải tiền
  required int paidTotal,      // từ DebtCalc.paid — int đồng
});
```

Trả `true` khi người dùng xác nhận. Câu chữ nêu **cái gì và bao nhiêu**
(Rule 10, `EC-05`, REQ-6):

- Tiêu đề mang số tiền gốc + chiều nợ, render bằng
  `MoneyText(amount: debt.principal, direction: debt.direction)`.
- `paymentCount > 0`: *"Xoá khoản này của <tên> và **4 lần trả** đã ghi (tổng
  800.000 đ)? Không hoàn tác được."* — số lần trả là số đếm thật, tổng tiền qua
  `formatMoney(paidTotal)`.
- `paymentCount == 0`: câu chữ khác — *"Khoản này chưa có lần trả nào."* Không
  bao giờ in "0 lần trả" (REQ-6.1).
- Nút xác nhận dùng `context.scheme.error` (không phải `context.colors.payable`
  — đỏ "phải trả" là dữ liệu, không phải nguy hiểm).

Dialog **không** đọc provider và **không** cộng trừ tiền: mọi số vào qua tham số.

### `lib/features/debt_edit/widgets/save_warnings_dialog.dart` (mới)

```dart
Future<bool> showSaveWarningsDialog(
  BuildContext context, {
  required List<String> warnings,  // câu chữ dựng ở screen từ DebtCalc + formatMoney
});
```

Một hộp cho mọi cảnh báo trước khi lưu (REQ-4, REQ-7, REQ-7.1) — cảnh báo, không
chặn. Nút xác nhận là *Vẫn lưu*; nút còn lại là *Xem lại*, không phải *Huỷ* (không
mất dữ liệu đã điền).

### `core/widgets` dùng lại

`MoneyText` (số tiền + chiều), `AppEmptyState` (trạng thái REQ-8), `AppToast`
(thành công / lỗi). Không widget mới nào ở `core/widgets` — cả ba widget trên chỉ
dùng trong lát cắt này, nên chúng thuộc `features/debt_edit/widgets/`
(`docs/widgets.md`: chỉ lên `core/` khi có 2+ screen dùng).

### Điểm vào điều hướng

`Navigator.push(MaterialPageRoute(builder: (_) => DebtEditScreen(debtId: debt.id)))`
từ **màn hình chi tiết khoản nợ** — màn hình đó thuộc `BF-OVW-02` (§9 của
`BF-DEBT-02`: "được gọi từ đây") và **chưa tồn tại** trong `lib/features/`.

Nên task wire-up là task cuối và **bị chặn** bởi lát cắt đó. Cố tình **không**
tạo một điểm vào tạm trong `lib/features/contacts/contacts_screen.dart`: đó là
màn hình của lát cắt khác, và một đường tạm ở đó sẽ ở lại vĩnh viễn. Tới lúc có
màn chi tiết, việc gắn vào là đúng một dòng `push`.

### Trạng thái rỗng — hai loại, hai câu chữ

1. **Khoản nợ chưa có lần trả nào**: không phải một trạng thái rỗng của màn
   hình, chỉ đổi câu chữ hộp xoá (REQ-6.1).
2. **Khoản nợ không còn tồn tại** (`EC-07`): `AppEmptyState` — "Khoản nợ này đã
   bị xoá", kèm hành động *Quay lại*. Không dùng lại câu chữ nào của loại 1, và
   tuyệt đối không hiện form trống (form trống mời người dùng ghi lại một khoản
   nợ đã bị xoá — đúng thứ `EC-07` cấm).

## API Contract

**N/A — offline-only.** Không có backend, không import mạng nào trong lát cắt
này. Xem [docs/adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md).

## Error Handling

Không `Either`/`Failure` ở đâu.

- `DebtRepository.update`/`delete` để `DatabaseException` propagate.
- `DebtsNotifier.edit`/`delete` là method **imperative** → lỗi **không** tự vào
  `AsyncValue.error`. Chỗ gọi (`debt_edit_screen.dart`) phải `try/catch` và
  `AppToast.error(...)`, giữ nguyên dữ liệu người dùng đã điền (REQ-10).
- Lỗi nạp dữ liệu (`build()` của notifier) hiển thị qua `.when(error:)` của
  screen.
- **Lỗi kiểm tra dữ liệu (gốc ≤ 0, REQ-3) hiển thị inline cạnh ô nhập, không
  bằng toast** — một số tiền sai thuộc chỗ người dùng đang nhìn.
- `if (!context.mounted) return;` sau **mọi** `await` trước khi dùng
  `BuildContext` (Rule 11). Ở đây có 3 chỗ: sau dialog cảnh báo, sau dialog xoá,
  sau `edit`/`delete`.

**Thao tác phá huỷ**: xoá khoản nợ (cascade sang mọi `Payment` của nó). Xác nhận
phải nêu số tiền gốc + số lần trả + tổng tiền đã trả sẽ mất (REQ-6, Rule 10) —
"Bạn có chắc không?" là một defect ở đây, không phải một lựa chọn câu chữ.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-DEBT-02-01` | REQ-2, REQ-2.1, REQ-2.2 | `debt_edit_screen.dart` — `_save` → `DebtsNotifier.edit(debt.copyWith(principal:))`; số còn lại/trạng thái từ `DebtCalc.remaining`/`status` |
| `AC-DEBT-02-02` | REQ-1, REQ-1.1, REQ-1.2 | form của `debt_entry` ở chế độ `lockedDirection` + `widgets/direction_lock_notice.dart`; đường chữa: `_delete(thenReenter: true)` → `DebtEntryScreen(initial:)` |
| `AC-DEBT-02-03` | REQ-4, REQ-4.1, REQ-4.2 | `widgets/save_warnings_dialog.dart` + `DebtCalc.remaining` (âm, không kẹp) + `DebtCalc.totalReceivable/totalPayable` bỏ qua số âm |
| `AC-DEBT-02-04` | REQ-3, REQ-3.1 | `debt_entry_validation.dart` — `validateAmountInput` tại ô nhập; `_save` không gọi `edit` |
| `AC-DEBT-02-05` | REQ-5, REQ-5.2 | `debt.copyWith(dueDate: null)` + `DebtCalc.isOverdue` trả `false` khi `dueDate == null` |
| `AC-DEBT-02-06` | REQ-6, REQ-6.1 | `widgets/delete_debt_dialog.dart` — `paymentCount` + `formatMoney(paidTotal)` |
| `AC-DEBT-02-07` | REQ-6.2, REQ-6.3, REQ-6.4 | `DebtsNotifier.delete` (đã `invalidate(paymentsProvider)`) + `ON DELETE CASCADE`; `ledgerSummaryProvider` tính lại; `Navigator.pop` |
| `AC-DEBT-02-08` | REQ-2.2 | `DebtCalc.status` trả `partial` với gốc mới; `DebtCalc.totalReceivable/totalPayable` nhận lại khoản đó |
| *(chưa có AC — `EC-03`)* | REQ-5.1 | `DebtCalc.isOverdue` với `dueDate` mới; xem Open Question Q2 |
| *(chưa có AC — `EC-06`)* | REQ-7, REQ-7.1 | `_save` so `p.date` với `updated.date` → `save_warnings_dialog.dart` |
| *(chưa có AC — `EC-07`)* | REQ-8 | `build()` không tìm thấy `debtId` + `_selfDeleted == false` → `AppEmptyState` |
| *(chưa có AC — §7)* | REQ-9, REQ-10 | `Navigator.pop` không ghi gì; `try/catch` + `AppToast.error` |
