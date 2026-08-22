# Tasks — `debt_entry`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-DEBT-01` — Ghi khoản nợ (hai chiều)](../../docs/business_specs/BF-DEBT-01-ghi-khoan-no.md)
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories →
> utils → providers → features → test → wire-up. Task cuối luôn là
> `dart analyze` + `flutter test`.
>
> **Bốn tầng đầu không có task nào, và đó là kết luận có rà** (xem `design.md`):
> không model mới, **không đổi schema nên không bump `_version` và không thêm
> nhánh `onUpgrade`**, không method repository mới, **không hàm `debt_calc` mới**,
> và `providers/app_providers.dart` **không đổi một dòng** —
> `DebtsNotifier.add(...)` / `ContactsNotifier.add(...)` đã có đúng thứ cần.
> Nếu lúc implement thấy mình đang sửa một trong các file đó, dừng lại: hoặc
> design sai, hoặc task đang trượt khỏi phạm vi.

- [x] T1: Luật nhập liệu thuần Dart — `validateDirection` / `validateAmountInput` / `validateContact` / `dueDateBeforeDebtDate` / `isDirty` / `amountMaxDigits`, không import Flutter | layer: features | files: `lib/features/debt_entry/debt_entry_validation.dart` (mới) | → REQ-4, REQ-6, REQ-6.1, REQ-9, REQ-13
- [x] T2: `DirectionPicker` — `SegmentedButton` với `emptySelectionAllowed`, KHÔNG giá trị mặc định, icon + nhãn chữ *Tôi cho vay* / *Tôi đi vay*, `errorText` dùng `context.scheme.error` | layer: features | files: `lib/features/debt_entry/widgets/direction_picker.dart` (mới) | → REQ-1, REQ-1.1, REQ-4
- [x] T3: `AmountField` — `digitsOnly` + `LengthLimitingTextInputFormatter(15)` + `_ThousandsInputFormatter` (`formatAmountInput`, con trỏ về cuối), lỗi hiện ngay `onChanged`, `suffixText: 'đ'` | layer: features | files: `lib/features/debt_entry/widgets/amount_field.dart` (mới) | → REQ-5, REQ-6, REQ-6.1
- [x] T4: `DateField` dùng cho cả hai ngày — ngày phát sinh mặc định hôm nay và không xoá được; hạn trả khởi tạo `null`, hiện *Không có hạn*, có nút xoá về `null`, có dòng `warningText` | layer: features | files: `lib/features/debt_entry/widgets/date_field.dart` (mới) | → REQ-7, REQ-8, REQ-8.1, REQ-9
- [x] T5: `ContactPickerSheet` — `showModalBottomSheet<Contact>`, ô tìm lọc trên `contactsProvider` đã load, hàng `ContactAvatar` + tên (+ điện thoại vì trùng tên được phép), hai loại rỗng hai câu chữ khác nhau | layer: features | files: `lib/features/debt_entry/widgets/contact_picker_sheet.dart` (mới) | → REQ-10, REQ-12
- [x] T6: Tạo nhanh đối tác trong sheet (`AF-01`) — hàng `Tạo đối tác "<query>"` → `ContactsNotifier.add(name:, colorIndex: existing.length % avatarPalette.length)`, `try/catch` + `AppToast.error`, `pop(created)` | layer: features | files: `lib/features/debt_entry/widgets/contact_picker_sheet.dart` | → REQ-10
- [x] T7: `DebtEntryScreen` — ghép 6 trường đúng thứ tự (chiều nợ ĐẦU TIÊN), controller + dispose, nút lưu luôn enabled, `ensureVisible` tới field lỗi đầu tiên | layer: features | files: `lib/features/debt_entry/debt_entry_screen.dart` (mới) | → REQ-1, REQ-4, REQ-6
- [x] T8: `PopScope` + dialog xác nhận bỏ form điền dở, nêu rõ số tiền và đối tác sẽ mất (`MoneyText`/`formatMoney`, không `toString()`), mặc định là *Tiếp tục điền* | layer: features | files: `lib/features/debt_entry/debt_entry_screen.dart` | → REQ-13
- [x] T9: `_submit` — validate → dialog cảnh báo hạn trước ngày phát sinh (*Vẫn lưu*) → kiểm đối tác còn tồn tại (`EC-07`, giữ nguyên form) → `DebtsNotifier.add` một lần → `AppToast.success` + `pop`; `if (!context.mounted) return;` sau mọi `await` | layer: features | files: `lib/features/debt_entry/debt_entry_screen.dart` | → REQ-2, REQ-3, REQ-9, REQ-11, REQ-12, REQ-14
- [x] T10: Test biên TIỀN cho `DebtCalc` sau khi ghi nợ — tổng phải thu/phải trả tăng **đúng bằng** `principal` khi đối tác đã có khoản **trả một phần**, khoản **trả đúng bằng số còn lại**, khoản **trả dư** (`remaining` âm, không kẹp về 0); kiểm **cả hai chiều** `lend`/`borrow` không lẫn vào nhau; khoản mới là `open` và `isOverdue == false` khi `dueDate == null`. Mỗi test nêu mã `BR-*` trong description, số tiền dựng bằng `money()`/`plusMoney()`/`minusMoney()` | layer: test | files: `test/utils/debt_calc_debt_entry_test.dart` (mới) | → REQ-2, REQ-3, REQ-8, REQ-11
- [x] T11: Test luật nhập liệu — chưa chọn chiều thì có lỗi (`AC-DEBT-01-03`), số tiền rỗng / `0` / chuỗi chỉ có dấu → lỗi, `1` là hợp lệ, 15 chữ số vẫn phân giải được, hạn trả trước ngày phát sinh → `true` (và hạn `null` → `false`, hạn đúng bằng ngày phát sinh → `false`), `isDirty` bỏ qua ngày mặc định | layer: test | files: `test/features/debt_entry/debt_entry_validation_test.dart` (mới) | → REQ-4, REQ-6, REQ-6.1, REQ-9, REQ-13
- [x] T12: Test notifier — `MockDebtRepository` (mocktail) + `ProviderContainer(overrides: [debtRepositoryProvider.overrideWithValue(...)])`, `DebtsNotifier.add` truyền đúng `direction` cho cả `lend` và `borrow`, `principal` là `int` dương, `dueDate: null` đi qua nguyên vẹn | layer: test | files: `test/providers/debts_notifier_add_test.dart` (mới) | → REQ-2, REQ-3, REQ-8
- [x] T13: Widget test `DebtEntryScreen` (`AppTheme` thật, có 1 ca dark mode) — mở form không có chiều nào được chọn; bấm lưu khi chưa chọn chiều → hiện thông báo và `verifyNever` gọi repository; gõ `1000000` → hiện `1.000.000`; hạn trả trước ngày phát sinh → dialog, *Vẫn lưu* thì có gọi `add`; đối tác bị xoá → form giữ nguyên số tiền | layer: test | files: `test/features/debt_entry/debt_entry_screen_test.dart` (mới) | → REQ-1, REQ-4, REQ-5, REQ-9, REQ-12, REQ-13
- [x] T14: Widget test `ContactPickerSheet` — sổ rỗng vẫn có hàng tạo nhanh; nhập tên mới → `ContactsNotifier.add` được gọi với đúng tên và sheet trả về `Contact` vừa tạo | layer: test | files: `test/features/debt_entry/contact_picker_sheet_test.dart` (mới) | → REQ-10
- [x] T15: Wire-up — `FloatingActionButton.extended` ("Ghi nợ") trên `OverviewScreen` (slot FAB của `ContactsScreen` đã thuộc `BF-CT-01`), hiện **cả khi sổ rỗng**, `Navigator.push(MaterialPageRoute(...))` tới `DebtEntryScreen` | layer: features (wire-up) | files: `lib/features/overview/overview_screen.dart` | → REQ-1, REQ-14
- [x] T16: `dart analyze` + `flutter test` pass (không có class `@freezed` mới/sửa → **không** cần `build_runner`) | layer: verify | files: `(toàn repo)` | → REQ-1 … REQ-14

**Task test biên tiền bắt buộc**: T10 (`utils/debt_calc.dart` — trả một phần,
trả đúng bằng số còn lại, trả dư, cả hai chiều `lend`/`borrow`) và T11 (hai luật
riêng của feature này: **chưa chọn chiều nợ** và **hạn trả trước ngày phát
sinh**). T13 là widget test và **không thay được** T10/T11 — một widget test xanh
vẫn có thể đang hiển thị rất đẹp một con số sai.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có). Giúp `/spec-implement` không có `task_id` biết nên tiếp
> tục từ đâu khi mở lại sau vài ngày.

- **2026-08-22 — T1 → T16, xong cả 16 task trong một session.** `dart analyze`:
  *No issues found*. `flutter test`: **235 test pass, 0 fail** (74 test mới của
  lát cắt này; phần còn lại là của các lát cắt khác chạy song song trong cùng
  repo). Không sửa một dòng nào trong `data/**`, `core/**`, `utils/debt_calc.dart`,
  `utils/number_format.dart`, `providers/app_providers.dart`, `pubspec.yaml` —
  đúng như `design.md` kết luận. File duy nhất ngoài `features/debt_entry/` bị
  chạm là `features/overview/overview_screen.dart` (T15, chỉ **thêm**
  `floatingActionButton` + 1 import).

- **Ba chỗ lệch nhỏ so với `design.md`, đều là chi tiết thực thi, không đổi hành vi:**
  1. **`EC-07` dùng `await ref.read(contactsProvider.future)`** thay vì
     `ref.read(contactsProvider).valueOrNull?.any(...)`. Màn hình này **không**
     `watch` `contactsProvider`, nên `.valueOrNull` có thể là `null` lúc provider
     chưa resolve — và `null` ở nhánh đó bị đọc thành "đối tác không còn tồn tại",
     tức là **từ chối một lần lưu hoàn toàn hợp lệ**. Đây đúng là cái bẫy
     "`ref.read` trong `build` mà không `watch`" mà `contact_form_sheet.dart` từng
     mắc, chỉ ở dạng khác. `await .future` bảo đảm có dữ liệu thật.
  2. **Thêm cờ `_saved`** cho `PopScope`: `canPop: _saved || !_isDirty`. Nếu chỉ
     `!_isDirty`, cái `Navigator.pop` sau khi lưu thành công sẽ bị chính
     `PopScope` chặn lại và mở dialog "Bỏ khoản nợ đang ghi?" — hỏi người dùng có
     muốn bỏ thứ vừa lưu xong. Widget test bắt được ca này.
  3. **Placeholder trường đối tác là *Chưa chọn đối tác***, không phải
     *Chọn đối tác* — vì tiêu đề của `ContactPickerSheet` cũng là *Chọn đối tác*,
     và hai chuỗi trùng nhau làm `find.text` trong widget test không phân biệt
     được field với sheet.

- **Việc `/spec-implement` bước 3.5 đòi mà session này KHÔNG làm**: cập nhật
  `docs/feature-status.md` và `docs/business_specs/README.md` cho `BF-DEBT-01`
  (lát cắt này phủ **cả 8** `AC-DEBT-01-01..08`, nên dòng đó đủ điều kiện chuyển
  sang `✅ đã ship`). Session này bị giới hạn không được sửa gì trong `docs/`, nên
  hai file đó **đang lệch với code** — việc đầu tiên của lượt sau.

- **Còn treo, không phải việc của lát cắt này**: `OQ-2` (ngày phát sinh ở tương
  lai) vẫn provisional — `lastDate` của ngày phát sinh = hôm nay, sửa là một
  dòng trong `debt_entry_screen.dart`. `OQ-5` (đổi `ContactFormSheet.show` thành
  `Future<Contact?>` để hai đường tạo đối tác dùng chung một form) vẫn chưa phối
  hợp; hiện tại quick-create chỉ-tên trong `contact_picker_sheet.dart` là đường
  thứ hai, đúng ý `AF-01`. Empty state của `OverviewScreen` có nút
  *Ghi khoản nợ đầu tiên* nhưng nó chuyển sang tab *Sổ nợ* (code của lát cắt
  khác), không mở `DebtEntryScreen` — FAB *Ghi nợ* mới là đường vào form.
