# Design — `delete_settled`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-DEBT-05`](../../docs/business_specs/BF-DEBT-05-xoa-nhieu-khoan-da-xong.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

Lát cắt này **xoá dữ liệu thật**, nhưng không tính số dư mới nào: khoản đã xong có
`remaining == 0`, nên xoá nó không đổi bất kỳ tổng nào (`BR-22`). Rủi ro thật nằm ở ba
chỗ, và design dưới đây xoay quanh ba chỗ đó:

1. **Cái gì được vào lựa chọn** — chỉ `DebtCalc.isDone`, không phải `status == settled`
   (cái sau cuốn luôn khoản trả dư).
2. **Cái được xoá phải đúng bằng cái vừa xác nhận** — một hàm lập kế hoạch thuần, gọi
   ngay trước mỗi lần hiện hộp xác nhận.
3. **Hết hoặc không** — một transaction ở repository.

## data/models

**Không có model mới, không đổi schema, không bump `_version`, không cần `onUpgrade`.**
`payments.debt_id` đã `REFERENCES debts(id) ON DELETE CASCADE`, và
`debts.contact_id` đã cascade từ `contacts`. Không có trường tiền mới; mọi số tiền vẫn
là `int` đồng (`BR-01`).

## data/repositories — `DebtRepository.deleteMany`

Một method mới, CRUD thuần:

```dart
/// Deletes [ids] and every payment of theirs in **one transaction** — all of
/// them or none (`BR-51`, REQ-9).
///
/// Children first, explicitly, rather than trusting `ON DELETE CASCADE`: the
/// cascade depends on `PRAGMA foreign_keys` being on for *this* connection, and
/// `BackupRepository.restore` already chose not to bet a bulk delete on that.
///
/// Chunked because SQLite caps bound variables (999 on older builds). All
/// chunks run inside the same transaction, so a failure in the last one still
/// rolls back the first.
Future<void> deleteMany(Iterable<int> ids) async {
  final list = ids.toSet().toList();
  if (list.isEmpty) return; // `IN ()` is a syntax error, not a no-op
  final db = await _db.database;
  await db.transaction((txn) async {
    for (var i = 0; i < list.length; i += _inChunk) {
      final part = list.sublist(i, math.min(i + _inChunk, list.length));
      final marks = List.filled(part.length, '?').join(', ');
      await txn.delete('payments', where: 'debt_id IN ($marks)', whereArgs: part);
      await txn.delete('debts', where: 'id IN ($marks)', whereArgs: part);
    }
  });
}

static const int _inChunk = 500;
```

Không thêm `getDone()`, `deleteSettled(contactId)` hay bất kỳ câu SQL nào quyết "đã
xong": "đã xong" phụ thuộc `payments`, và một `WHERE` trên riêng `debts` sẽ là **cách
thứ hai** để quyết nó. Repository nhận **id**, không nhận điều kiện.

Xoá luôn đối tác (REQ-10) **không cần method mới** — `ContactRepository.delete` đã có.

## utils/debt_calc.dart

Dùng lại: `isDone` (chọn được hay không), `figures` (đã có sẵn trong `DebtLine`).

**Một hàm thuần mới:**

```dart
/// Original amounts per direction — what was lent and what was borrowed,
/// **regardless of what has been paid**.
///
/// For describing history that is about to be destroyed (`BF-DEBT-05`,
/// `BR-50`), never for a balance: nothing here subtracts a payment, so it must
/// never be shown as something still owed.
///
/// The two sides come back separately and are never added or netted — "1.400.000"
/// or "600.000" would describe neither side (`BR-21`, `AC-DEBT-05-05`).
static ({int lend, int borrow}) principalByDirection(Iterable<Debt> debts) {
  var lend = 0;
  var borrow = 0;
  for (final debt in debts) {
    switch (debt.direction) {
      case DebtDirection.lend:
        lend += debt.principal;
      case DebtDirection.borrow:
        borrow += debt.principal;
    }
  }
  return (lend: lend, borrow: borrow);
}
```

`switch` đủ nhánh chứ không `if lend … else …`: thêm một chiều thứ ba thì compiler báo,
thay vì âm thầm dồn nó vào `borrow`.

**Test bắt buộc** (`test/utils/debt_calc_test.dart`): hai chiều tách riêng (1.000.000 /
400.000 → không có 1.400.000 hay 600.000), chỉ một chiều (chiều kia `0`), rỗng (`0/0`).
Trong 5 ca biên của `docs/testing.md`, ba ca trả một phần / trả đúng bằng / trả dư
**không áp dụng về cấu trúc** — hàm không nhận `payments`. Ca hai chiều áp dụng và có
test. Ca đến hạn hôm nay không áp dụng (không có ngày). Ghi rõ cả vào mô tả test.

⛔ Không có phép cộng tiền nào khác trong lát cắt này. Đếm **số lần trả** là đếm dòng,
không phải tiền, nên nằm ở hàm lập kế hoạch bên dưới.

## providers/app_providers.dart

**Một method mới trên `DebtsNotifier`**, cùng dạng với `delete`:

```dart
/// See [DebtRepository.deleteMany]. Payments go with their debts in the DB, so
/// the payment cache is dropped — otherwise every screen keeps counting
/// payments that no longer exist (docs/state.md, "Deleting a debt").
Future<void> deleteMany(Set<int> ids) async {
  await _repo.deleteMany(ids);
  ref.invalidate(paymentsProvider);
  state = AsyncData(await _repo.getAll());
}
```

**Không có provider mới.** Cả chế độ chọn lẫn tập khoản đang chọn là **state cục bộ
của `_ContactLedgerScreenState`** — xem mục màn hình bên dưới vì sao không đi theo
`settleSelection*Provider` của `all_settle`.

**Invalidation**: nhánh xoá khoản — `paymentsProvider` (ở trên). Nhánh xoá đối tác —
`ContactsNotifier.delete` đã invalidate `debtsProvider` + `paymentsProvider`. Mọi thứ
hiển thị số đếm (`contactLedgerProvider`, `ledgerRowsProvider`, `ledgerSummaryProvider`)
đều `watch` hai provider đó, nên nhóm "Đã tất toán", nhóm "Đã sạch nợ" và Tổng quan
dựng lại **ngay** (REQ-9.2). Kế hoạch nhắc hạn (`reminderPlanProvider`) cũng tự tính
lại — khoản đã xong vốn không có lịch nhắc nào (`BR-40`).

## features/delete_settled/ (mới)

### `delete_settled_plan.dart` — hàm lập kế hoạch, thuần

```dart
/// What one delete would do, decided from the book **as it is right now**.
typedef DeleteSettledPlan = ({
  /// Ticked ∩ this contact ∩ [DebtCalc.isDone] ∩ still in the book.
  Set<int> debtIds,
  /// Rows in `payments` that go with them. A count, not money.
  int paymentCount,
  /// From [DebtCalc.principalByDirection] over exactly [debtIds].
  int lendPrincipal,
  int borrowPrincipal,
  /// [debtIds] is every debt this contact has — outstanding and overpaid
  /// included — so the delete would leave them with none (REQ-7, REQ-7.1).
  bool wholeContact,
});

DeleteSettledPlan planDeleteSettled({
  required int contactId,
  required Set<int> ticked,
  required List<Debt> debts,
  required List<Payment> payments,
});
```

Đây là **chỗ duy nhất** quyết "khoản nào thực sự bị xoá". Hàm thuần, không Flutter,
không Riverpod — nên `AC-DEBT-05-17` (khoản đang chọn mở lại) test được bằng một
`test()` thường, không cần dựng màn.

- `debtIds` lọc lại **mọi điều kiện**, không tin `ticked`: khoản đã mất, khoản của đối
  tác khác, khoản không còn `isDone` đều rơi ra (REQ-3.1, REQ-6.3).
- `wholeContact` = `debtIds` không rỗng **và** mọi khoản có `contactId` này đều nằm
  trong `debtIds`. Một khoản còn nợ, một khoản trả dư, hay một khoản đã xong mà không
  tích đều làm nó `false` — không có nhánh riêng cho từng loại.
- Một khoản đã xong luôn có ít nhất một lần trả (`principal > 0` và `remaining == 0`),
  nên `paymentCount >= debtIds.length`. Hộp xác nhận không cần câu "0 lần trả".

### `delete_settled_action.dart` — vòng xác nhận → xoá

```dart
enum DeleteSettledOutcome { kept, deleted }

Future<DeleteSettledOutcome> runDeleteSettled(
  BuildContext context,
  WidgetRef ref, {
  required Contact contact,
  required Set<int> ticked,
});
```

Cùng hình dạng với vòng lặp `importBook` (`AF-02` "xuất trước rồi quay lại đúng chỗ"):

```
loop:
  đọc debtsProvider / paymentsProvider — chưa AsyncData → AppToast.error('Sổ đang tải…'), return kept
  plan = planDeleteSettled(...)              ← tính lại MỖI vòng (REQ-6.3)
  plan.debtIds rỗng → return kept            ← REQ-3.2 lớp thứ hai
  choice = await showDeleteSettledDialog(plan, contactName)
  if (!context.mounted) return kept
  switch choice:
    null / cancel        → return kept                         (REQ-8)
    exportFirst          → await exportBook(context, ref); continue   (REQ-6.2)
    deleteDebts          → try debts.deleteMany(plan.debtIds)   (REQ-9)
    deleteDebtsAndContact→ try contacts.delete(contact.id)      (REQ-10)
  catch  → AppToast.error(...), return kept                      (REQ-9.1)
  ok     → AppToast.success(...), return deleted                 (REQ-9.2)
```

- **Ghi đúng `plan` vừa hiện.** Không đọc lại provider giữa lúc đóng hộp và lúc ghi:
  hộp là modal, app không có tiến trình ghi nền nào, nên không gì đổi được sổ trong
  khoảng đó. Đọc lại ở đó chỉ tạo ra khả năng ghi một thứ khác thứ vừa xác nhận.
- `exportBook` tự bắt lỗi và tự báo; kết quả `bool` của nó **bị bỏ qua** có chủ đích —
  xuất thành công, thất bại hay huỷ đều quay lại đúng hộp (REQ-6.2).
- Nhánh xoá đối tác: `contactLedgerProvider` thành `AsyncData(null)` → `_leaveIfGone`
  đã có sẵn tự pop về Sổ nợ (REQ-10). Toast gọi **trước** frame pop, và `AppToast` gắn
  vào overlay của `Navigator` nên nó sống qua lúc route đóng.

Câu toast:

| Khi | Câu |
|---|---|
| xoá khoản xong | `Đã xoá N khoản đã tất toán` |
| xoá cả đối tác xong | `Đã xoá <tên> và N khoản` |
| lỗi, nhánh khoản | `Không xoá được — chưa khoản nào bị xoá: <lỗi>` |
| lỗi, nhánh đối tác | `Không xoá được — <tên> vẫn còn nguyên: <lỗi>` |

Câu lỗi **nói rõ không mất gì** — cùng lý do `importBook` viết "sổ cũ vẫn nguyên": sau
một thao tác xoá thất bại, câu hỏi đầu tiên của người dùng là "mất một nửa chưa?".

### `delete_settled_dialog.dart` — hộp xác nhận

```dart
enum DeleteSettledChoice { cancel, exportFirst, deleteDebts, deleteDebtsAndContact }

Future<DeleteSettledChoice?> showDeleteSettledDialog(
  BuildContext context, {
  required DeleteSettledPlan plan,
  required String contactName,
});
```

`StatefulWidget` — ô "xoá luôn đối tác" là state UI cục bộ của hộp (Rule 7 cho phép
`setState`). Không tính gì: mọi con số đến từ `plan`.

```
┌──────────────────────────────────────────────┐
│ Xoá 3 khoản đã tất toán?                     │  ← bật ô dưới: "Xoá Nam và 3 khoản?"
│                                              │
│ Kèm theo 7 lần trả đã ghi.                   │
│                                              │
│ Gốc Nam vay của bạn        +1.000.000 đ      │  ← MoneyText(direction: lend, muted)
│ Gốc bạn vay của Nam          −400.000 đ      │  ← MoneyText(direction: borrow, muted)
│                                              │
│ Các khoản này đã trả xong nên không tổng nào │
│ trong sổ thay đổi — chỉ mất lịch sử.         │
│ Không hoàn tác được.                         │
│                                              │
│ ☐ Xoá luôn Nam khỏi sổ                       │  ← chỉ khi plan.wholeContact, mặc định tắt
│   Sau khi xoá, Nam không còn khoản nào.      │
│                                              │
│ [⇪ Xuất sổ trước]          [Huỷ]  [ Xoá ]    │  ← Xoá: FilledButton scheme.error
└──────────────────────────────────────────────┘
```

- **Chiều nợ** (Rule 4): mỗi dòng có **chữ** nói chiều ("Nam vay của bạn" / "bạn vay của
  Nam") **và** dấu của `MoneyText`. Màu là `muted` (xám *đã tất toán*), không phải
  xanh/đỏ — đây là lịch sử, không phải tiền đang còn. **Không** `showLabel: true`: nhãn
  *phải thu / phải trả* sẽ nói sai về một khoản không còn gì để thu hay trả.
- Dòng của chiều nào có `principal == 0` thì không hiện (REQ-6.1) — cùng lý do
  `SettleConfirmDialog` không in "Trả đi 0 đ".
- Nút **Xoá** dùng `scheme.error`, không dùng `colors.payable`: đỏ *phải trả* là màu
  **dữ liệu** (xem `DeleteContactDialog`). Nút lối vào ở màn thì **không** đỏ — màu nguy
  hiểm chỉ dành cho điểm cam kết.
- Ba nút trong `AlertDialog.actions` tự xuống dòng nhờ `OverflowBar` ở màn 360dp —
  không cần layout riêng.
- Tắt hộp bằng cách chạm ra ngoài hay nút back = `null` = không xoá.

### `delete_selection_bar.dart` — thanh dưới khi đang chọn

```dart
class DeleteSelectionBar extends StatelessWidget {
  const DeleteSelectionBar({
    super.key,
    required this.selectedCount,
    required this.allSelected,
    required this.onToggleAll,
    required this.onDelete,
  });
}
```

`Đang chọn N khoản` / `Chưa chọn khoản nào` · `TextButton` **Chọn tất cả** (thành **Bỏ
chọn tất cả** khi `allSelected`) · `FilledButton` **Xoá** màu `scheme.error`, `null`
khi `selectedCount == 0` (REQ-3.2, `AC-DEBT-05-18`). Không hiện số tiền: thanh này là
chỉ báo đang chọn gì, còn tiền để hộp xác nhận nói. Dáng giống `SettleSelectionBar`
(viền mảnh trên, không đổ bóng — xem ghi chú dark mode ở đó) nhưng là widget riêng: hai
thanh khác nội dung, gộp lại chỉ sinh một đống cờ.

## features/contact_ledger/contact_ledger_screen.dart (sửa)

### State: cục bộ, không phải provider

```dart
bool _deleting = false;
Set<int> _deleteTicked = const {};
```

**Lệch có chủ đích khỏi `all_settle`**, vì ba lý do:

1. `all_settle` app-scoped vì **hai màn** cùng chọn một tập khoản. Chọn để xoá chỉ có
   **một màn**, và mỗi đối tác một màn.
2. Một provider app-scoped sẽ mang lựa chọn từ sổ của Nam sang sổ của Hùng — chính lý do
   `_settledExpanded` đã được đặt trong widget state (`collapse_settled`).
3. REQ-5 "rời màn là bỏ lựa chọn" thành **miễn phí**: `State` bị huỷ thì tập đó mất theo.

`didUpdateWidget` khi đổi `contactId` reset cả hai, cùng chỗ đang reset `_settledExpanded`.

**Tập hiệu dụng được dẫn xuất, không được sửa tay:** trong `build`,
`ticked = _deleteTicked ∩ {id của view.settled}`. Một khoản rời nhóm đã xong thì tự rơi
khỏi số đếm của thanh dưới và khỏi dấu tích, không cần một bước "dọn lựa chọn" nào.
`planDeleteSettled` lọc lại lần nữa ở chỗ ghi — hai lớp, một cái cho hiển thị, một cái
cho dữ liệu.

### Lối vào: cạnh dòng "Đã tất toán · N khoản"

```
Đã tất toán · 8 khoản  ›                [🗑 Chọn để xoá]
```

`_CollapseItem` render thành `Row(Expanded(AppCollapseHeader(...)), TextButton.icon(
AppIcons.delete, 'Chọn để xoá'))`. Nút hiện khi `view.settled` không rỗng (REQ-1) **và**
không ở chế độ chọn để tất toán (REQ-4); đối tác chỉ có khoản trả dư thì không có dòng
nhóm nào nên không có nút (REQ-1.1).

**Vì sao không đặt ở AppBar**: AppBar đã có tên đối tác, nút *Sửa đối tác* và *Chọn để
tất toán* (`TextButton.icon` có chữ). Thêm một nút nữa ở màn 360dp để lại ~40dp cho
tên. Và lối vào đặt cạnh đúng nhóm nó tác động thì tự giải thích "xoá **cái gì**".

**Không** nhét nút vào trong `AppCollapseHeader`: widget đó bọc cả dòng trong
`Semantics(excludeSemantics: true)`, nên một nút con bên trong sẽ **biến mất với
TalkBack**. Đặt cạnh nhau trong một `Row` ở màn thì không phải đổi widget dùng chung.

### Khi `_deleting == true`

| Chỗ | Hành vi | REQ |
|---|---|---|
| Nhóm đã tất toán | Luôn mở. Dòng nhóm render bằng `AppSectionHeader('Đã tất toán · N khoản')` (không bấm được) thay cho `AppCollapseHeader` — một nút thu gọn bấm không ăn là nút hỏng, còn thu gọn được thì khoản đang tích bị giấu đi | REQ-2, `AC-15` |
| Dòng đã xong | `showCheckbox: true`; chạm dòng = tích/bỏ tích | REQ-2, REQ-2.3 |
| Dòng còn nợ / trả dư | Không ô tích; chạm vẫn **mở chi tiết** như thường — cùng quy ước chế độ tất toán dành cho dòng không chọn được | REQ-2.1 |
| AppBar | Ẩn *Sửa đối tác*, ẩn `SettleBar`; hiện `TextButton('Xong')` → thoát chế độ | REQ-4, REQ-5 |
| `bottomNavigationBar` | `DeleteSelectionBar` | REQ-3, REQ-3.2 |
| FAB *Ghi nợ* | Ẩn | — (như chế độ tất toán) |
| `PopScope` | `canPop: !selecting && !_deleting`; back khi `_deleting` → thoát chế độ | REQ-5.1 |

Mở chi tiết một dòng **còn nợ** giữa chừng không mở ra đường tới `EC-09`: từ đó chỉ sửa
được chính khoản còn nợ ấy, không chạm được khoản đã xong nào đang tích. Ghi chú trong
Open Question 1 của `requirements.md` vẫn đúng.

`_DebtItem` thêm cờ `deletable` (đúng với dòng thuộc `view.settled`), đặt cạnh
`selectable` sẵn có — hai cờ, hai chế độ, không dòng nào có cả hai là `true` (REQ-4
thành cấu trúc).

### Luồng

```dart
void _enterDelete() => setState(() {
  _deleting = true;
  _deleteTicked = const {};
  _settledExpanded = true; // stays open after exit — collapsing it back would
                           // hide the rows the user was just looking at
});

void _exitDelete() => setState(() {
  _deleting = false;
  _deleteTicked = const {};
});

Future<void> _runDelete(Contact contact, Set<int> ticked) async {
  final outcome = await runDeleteSettled(context, ref, contact: contact, ticked: ticked);
  if (!mounted) return;               // contact deleted → screen already leaving
  if (outcome == DeleteSettledOutcome.deleted) _exitDelete();
  // kept (cancel / failure): mode and ticks stay — REQ-8, REQ-9.1
}
```

## API Contract

**N/A — offline-only.** Nút *Xuất sổ trước* dùng lại `exportBook` (`BF-EXP-01`): ghi
file tạm rồi mở khay chia sẻ của hệ thống, không có request mạng nào. Không thêm
dependency.

## Error Handling

- `DebtsNotifier.deleteMany` và `ContactsNotifier.delete` là method **imperative** —
  lỗi không vào `AsyncValue.error`. `runDeleteSettled` bọc `try/catch` +
  `AppToast.error` (Rule 9).
- `DebtRepository.deleteMany` để `DatabaseException` propagate. Transaction rollback
  **trước khi** exception tới notifier, nên dòng `state = …` sau `await` không chạy và
  cache giữ nguyên — đúng với sổ không đổi.
- Provider chưa `AsyncData` lúc bấm Xoá → không lập kế hoạch trên dữ liệu đang tải
  (cùng lý do `exportBook` từ chối): toast, không mở hộp.
- **Thao tác phá huỷ** (Rule 10, `BR-50`, `BR-09`): hộp nêu số khoản, số lần trả, gốc
  từng chiều, "không hoàn tác được", và mời xuất trước. Không có câu "Bạn có chắc không?".
- `if (!context.mounted) return;` sau mỗi `await` trong `runDeleteSettled`
  (`showDeleteSettledDialog`, `exportBook`, `deleteMany`, `delete`) — Rule 11.

## Test

| File | Phủ |
|---|---|
| `test/utils/debt_calc_test.dart` (thêm) | `principalByDirection` — hai chiều tách riêng, một chiều, rỗng |
| `test/data/repositories/debt_repository_test.dart` (**mới** — chưa có file) | `deleteMany`: xoá đúng khoản + lần trả của chúng, không chạm khoản/lần trả khác, `ids` rỗng không lỗi, id không tồn tại không lỗi, > 500 id (qua ngưỡng chunk) |
| `test/features/delete_settled/delete_settled_plan_test.dart` (mới) | `AC-01` trả một phần + chưa trả bị loại · `-02` trả dư bị loại · `-03` quá hạn đã xong vẫn vào · `-04` đếm lần trả · `-05` gốc hai chiều · `-07`/`-10` `wholeContact` · `-17` khoản mở lại rơi ra · khoản của đối tác khác rơi ra |
| `test/features/delete_settled/delete_settled_dialog_test.dart` (mới) | `-04` câu chữ + nút xuất · `-05` hai dòng gốc, không số gộp · `-07` ô xoá đối tác mặc định tắt · `-10` không có ô · `-12` Huỷ trả `cancel` |
| `test/features/contact_ledger/delete_settled_mode_test.dart` (mới, sqflite ffi) | `-14` lối vào · `-15` nhóm mở · `-16` loại trừ chế độ tất toán · `-13` thoát bỏ tích · `-18` Xoá vô hiệu khi 0 · `-06` xoá xong, tổng không đổi · `-08` / `-09` hai nhánh đối tác · `-11` repository ném lỗi → không gì bị xoá, còn chế độ + tích · `-12` huỷ giữ tích |

Rollback **thật** của transaction khó ép trong sqflite ffi mà không mock chính
`Database`, nên `-11` test ở tầng màn bằng một `DebtRepository` giả ném lỗi, và tính
"hết hoặc không" dựa vào `db.transaction` của sqflite. Ghi rõ giới hạn đó trong mô tả
test.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-DEBT-05-01` | REQ-2, REQ-2.1, REQ-2.3, REQ-3, REQ-3.1 | `contact_ledger_screen.dart` — `_DebtItem.deletable` chỉ cho `view.settled`; `DeleteSelectionBar` *Chọn tất cả*; `planDeleteSettled` lọc `isDone` |
| `AC-DEBT-05-02` | REQ-2.1, REQ-3.1 | `contactLedgerProvider` đã tách `overpaid` khỏi `settled`; `planDeleteSettled` lọc `DebtCalc.isDone` |
| `AC-DEBT-05-03` | REQ-2.2 | `DebtCalc.isDone` không nhìn `dueDate` |
| `AC-DEBT-05-04` | REQ-6, REQ-6.2 | `delete_settled_dialog.dart` — số khoản, `plan.paymentCount`, "không hoàn tác", nút *Xuất sổ trước*; vòng `exportFirst` trong `runDeleteSettled` |
| `AC-DEBT-05-05` | REQ-6.1 | `DebtCalc.principalByDirection` → `plan.lend/borrowPrincipal` → hai dòng `MoneyText(muted)` |
| `AC-DEBT-05-06` | REQ-9, REQ-9.2 | `DebtRepository.deleteMany` (transaction) → `DebtsNotifier.deleteMany` (invalidate `paymentsProvider`) |
| `AC-DEBT-05-07` | REQ-7 | `plan.wholeContact` → ô *Xoá luôn … khỏi sổ*, mặc định `false` |
| `AC-DEBT-05-08` | REQ-10.1 | nhánh `deleteDebts`; `DebtCalc.isContactDone` sẵn có trả `false` khi 0 khoản |
| `AC-DEBT-05-09` | REQ-10 | nhánh `deleteDebtsAndContact` → `ContactsNotifier.delete`; `_leaveIfGone` sẵn có |
| `AC-DEBT-05-10` | REQ-7.1 | `plan.wholeContact == false` khi đối tác còn bất kỳ khoản nào ngoài `debtIds` |
| `AC-DEBT-05-11` | REQ-9, REQ-9.1 | `db.transaction` trong `deleteMany`; `try/catch` + `AppToast.error` trong `runDeleteSettled`; màn giữ `_deleting` + `_deleteTicked` khi `kept` |
| `AC-DEBT-05-12` | REQ-8 | `DeleteSettledChoice.cancel` → `kept` |
| `AC-DEBT-05-13` | REQ-5, REQ-5.1 | `_exitDelete`; `PopScope`; `State` bị huỷ khi rời màn |
| `AC-DEBT-05-14` | REQ-1, REQ-1.1 | nút *Chọn để xoá* chỉ render cùng `_CollapseItem` (tồn tại khi `view.settled` không rỗng) |
| `AC-DEBT-05-15` | REQ-2 | `_enterDelete` đặt `_settledExpanded = true`; `AppSectionHeader` thay `AppCollapseHeader` khi `_deleting` |
| `AC-DEBT-05-16` | REQ-4 | nút *Chọn để xoá* ẩn khi `settleSelectionModeProvider`; `SettleBar` ẩn khi `_deleting` |
| `AC-DEBT-05-17` | REQ-6.3 | `planDeleteSettled` tính lại mỗi vòng; `_deleteTicked ∩ settled` khi hiển thị |
| `AC-DEBT-05-18` | REQ-3.2 | `DeleteSelectionBar` — nút Xoá `null` khi 0; `runDeleteSettled` trả `kept` khi `plan.debtIds` rỗng |

## Docs cập nhật ở task cuối

`docs/feature-status.md` (dòng `BF-DEBT-05` + code map) · `BF-DEBT-05` trạng thái ·
`docs/business_specs/README.md` · `docs/roadmap_version.md` · bảng folder ở
`specs/README.md` · `docs/widgets.md` **không** đổi (không có widget `core/` mới).

## Điểm cần duyệt

1. **Lối vào đặt cạnh dòng "Đã tất toán · N khoản"**, không ở AppBar. Hệ quả: đối tác có
   nhiều khoản còn nợ thì phải cuộn xuống mới thấy nút. Đổi lại AppBar không chật và nút
   nằm cạnh đúng thứ nó xoá.
2. **Lựa chọn là state cục bộ của màn**, khác `all_settle` (app-scoped). Lý do ở mục
   "State" — nhưng đây là lần đầu hai chế độ chọn trên cùng một màn giữ state ở hai chỗ
   khác nhau (một provider, một `setState`).
3. **Không đọc lại sổ giữa lúc xác nhận và lúc ghi** — dựa vào việc hộp là modal và app
   không có tiến trình ghi nền. Nếu sau này có (ví dụ đồng bộ, nhập nền), chỗ này phải
   thêm một lần kiểm lại.
