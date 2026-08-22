# Design — `contacts`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [BF-CT-01](../../docs/business_specs/BF-CT-01-quan-ly-doi-tac.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md)

## data/models

Không cần. `Contact` (`lib/data/models/contact.dart`) đã có đủ `name`, `phone`,
`note`, `colorIndex`, `createdAt`. Không trường tiền nào — feature này không chạm
tới tiền trực tiếp.

Không đổi schema, **không** bump `_version`.

## data/repositories

Không cần method mới. `ContactRepository` đã có `getAll`, `getById`, `create`,
`update`, `delete`. `delete` dựa vào `ON DELETE CASCADE` + `PRAGMA foreign_keys`
đã bật ở `onConfigure` — xem phần Test bên dưới, đây là chỗ chưa có test nào
chứng minh nó chạy.

## utils/debt_calc.dart

Dùng lại `DebtCalc.totalReceivable` và `DebtCalc.totalPayable`, **lọc trước theo
đối tác**:

```dart
final theirs = debts.where((d) => d.contactId == contact.id);
final receivable = DebtCalc.totalReceivable(theirs, payments);
final payable = DebtCalc.totalPayable(theirs, payments);
```

Không thêm hàm mới. `contactBalance` đã có nhưng **không dùng được cho REQ-4.2**:
nó trả về số đã bù trừ, còn hộp xác nhận cần **hai con số riêng** — đúng là lý do
`AC-CT-01-05` tồn tại.

⚠️ Đếm số khoản nợ cho REQ-4 là `theirs.length` — **đếm tất cả**, kể cả khoản đã
tất toán. Quyết định có lý do: xoá là mất dữ liệu, và một khoản đã tất toán vẫn
là bằng chứng "tôi đã trả rồi" mà người dùng đang mất. Số tiền ở REQ-4.1 thì
ngược lại — chỉ tính khoản **còn nợ**, vì đó là con số có nghĩa về tài chính.
Hai con số này đếm hai tập khác nhau một cách có chủ ý, nên UI phải nói rõ:
*"3 khoản nợ, còn nợ 1.000.000 đ"*, không phải *"3 khoản nợ (1.000.000 đ)"* —
cách viết sau ngụ ý 3 khoản đó cộng lại bằng 1.000.000, sai khi có khoản đã tất
toán.

## providers/app_providers.dart

Không cần provider mới. `ContactsNotifier.add/edit/delete` đã có, và `delete` đã
`ref.invalidate(debtsProvider)` + `ref.invalidate(paymentsProvider)` —
`ledgerSummaryProvider` watch hai cái đó nên tổng của sổ tự tính lại (REQ-4.3).

Một điều **không** làm: không thêm provider tính sẵn "số dư từng đối tác".
`contacts_screen.dart` đang tính trong `build` của screen (một lần cho cả danh
sách, rồi sort) — đúng chỗ, vì nó cần cả danh sách để sắp xếp. Tách ra provider
chỉ thêm một tầng mà không bớt phép tính nào.

## features/`contacts`/

```
lib/features/contacts/
  contacts_screen.dart              (sửa — thêm FAB, thêm hành động mỗi dòng)
  widgets/
    contact_form_sheet.dart         (mới — dùng cho CẢ thêm và sửa)
    delete_contact_dialog.dart      (mới)
```

### `contact_form_sheet.dart`

Một widget duy nhất cho thêm và sửa: `ContactFormSheet({Contact? initial})`.
`initial == null` là thêm, khác null là sửa (REQ-3.1 điền sẵn). Hai form riêng
cho cùng một bộ trường là hai chỗ phải sửa mỗi lần thêm một trường.

`ConsumerStatefulWidget` vì có `TextEditingController` (phải dispose — Rule 11).

- Trường: tên (bắt buộc), điện thoại (tuỳ chọn, `TextInputType.phone`), ghi chú
  (tuỳ chọn, nhiều dòng).
- Validate tên: `trim().isEmpty` → `errorText` **inline trên `TextField`**
  (REQ-2.1), không toast. `AppToast` chỉ dành cho lỗi ghi (REQ-5), không dành cho
  lỗi validate từng trường — xem [docs/widgets.md](../../docs/widgets.md).
- REQ-2.3 trùng tên: kiểm khi tên đổi, hiện `helperText` (không phải `errorText`)
  *"Trong sổ đã có người tên này"*. `helperText` là đúng ngữ nghĩa: thông tin,
  không phải lỗi, và nó không chặn nút lưu.
- Nút lưu bọc trong `try/catch` → `AppToast.error`, **không đóng sheet khi lỗi**
  (REQ-5). `if (!context.mounted) return;` sau `await` (Rule 11).

Mở bằng `showModalBottomSheet` chứ không `Navigator.push`: form 3 trường không
xứng một màn hình đầy, và bottom sheet giữ được danh sách phía sau trong tầm
nhìn.

### `delete_contact_dialog.dart`

`AlertDialog` nhận số liệu đã tính sẵn — **không** tự tính:

```dart
DeleteContactDialog({
  required String contactName,
  required int debtCount,       // TẤT CẢ khoản nợ, kể cả đã tất toán
  required int receivable,      // còn nợ, chiều lend
  required int payable,         // còn nợ, chiều borrow
})
```

Widget không tính tiền (Rule 2 / [docs/widgets.md](../../docs/widgets.md)) — screen
tính bằng `DebtCalc` rồi truyền vào.

Nội dung theo 4 nhánh, và chúng **không được dùng chung câu chữ**:

| Tình huống | Câu |
|---|---|
| `debtCount == 0` | "Xoá A khỏi sổ?" — không mất gì ngoài đối tác |
| chỉ `receivable > 0` | "Xoá A và 3 khoản nợ? A đang nợ bạn 1.000.000 đ." |
| chỉ `payable > 0` | "Xoá A và 2 khoản nợ? Bạn đang nợ A 400.000 đ." |
| **cả hai > 0** | nêu **cả hai dòng riêng** (REQ-4.2) |

Nhánh cuối là lý do dialog này tồn tại: `contactBalance` bằng 0 có thể đang che
hai khoản 5 triệu (`AC-CT-01-05`, `BR-21`).

Thêm một dòng cảnh báo cuối, chỉ khi `debtCount > 0`: *"Không thể hoàn tác."* —
đúng theo `BR-23`/`BR-24`, không có bản sao ở đâu để lấy lại.

Nút xoá dùng `context.scheme.error`, **không** `context.colors.payable` — đỏ
"phải trả" là màu **dữ liệu**, dùng nó cho nút xoá làm loãng nghĩa (xem
[docs/widgets.md](../../docs/widgets.md) mục Theming).

### `contacts_screen.dart` (sửa)

- Thêm `FloatingActionButton` → mở `ContactFormSheet()` (REQ-1).
- Mỗi `_ContactRow` bọc trong `InkWell` với `onLongPress` mở menu Sửa / Xoá.
  **Không** dùng `onTap` — `onTap` để dành cho `BF-OVW-02` (mở sổ của người đó),
  và chiếm nó bây giờ sẽ phải lấy lại ngay ở lát cắt sau.
- Tính `debtCount`/`receivable`/`payable` cho dialog **tại chỗ xử lý sự kiện**
  bằng `ref.read`, không phải trong `build` — chỉ cần khi người dùng thật sự bấm
  xoá.
- Trạng thái rỗng hiện có được bổ sung `actionLabel: 'Thêm người đầu tiên'`
  (`EC-05`: hành động chính đặt giữa màn hình).

## API Contract

**N/A — offline-only.**

## Error Handling

- `ContactRepository` có thể throw `DatabaseException`.
- `ContactsNotifier.add/edit/delete` là **imperative** → không tự vào
  `AsyncValue.error`. Mọi call site bọc `try/catch` + `AppToast.error(...)`
  (REQ-5).
- Thao tác phá huỷ: `delete` — xác nhận nêu **cái gì và bao nhiêu** (`BR-09`),
  chi tiết ở `delete_contact_dialog.dart` trên.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-CT-01-01` | REQ-1, REQ-2, REQ-3 | `contacts_screen.dart` FAB → `contact_form_sheet.dart` |
| `AC-CT-01-02` | REQ-2.3 | `contact_form_sheet.dart` — `helperText`, không chặn lưu |
| `AC-CT-01-03` | REQ-2.1, REQ-2.2 | `contact_form_sheet.dart` — `errorText` inline khi `trim().isEmpty` |
| `AC-CT-01-04` | REQ-4, REQ-4.1 | `delete_contact_dialog.dart` — `debtCount` + số còn nợ |
| `AC-CT-01-05` | REQ-4.2 | `delete_contact_dialog.dart` — nhánh cả hai chiều |
| `AC-CT-01-06` | REQ-4.3 | `ContactsNotifier.delete` (cascade DB + invalidate 2 provider) |
| `AC-CT-01-07` | *(đã có)* | `contacts_screen.dart` — nhánh `isClear` hiện "sạch nợ" |
| `AC-CT-01-08` | *(đã có)* | `contacts_screen.dart` — `sort` theo `balance.abs()` giảm dần |
