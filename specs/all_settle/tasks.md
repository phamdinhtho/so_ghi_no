# Tasks — `all_settle`

> Design: [design.md](design.md) · Nghiệp vụ: `BF-PAY-02` (thay bằng link thật tới
> file trong [docs/business_specs/](../../docs/business_specs/README.md))
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories →
> utils → providers → features → test → wire-up. Task cuối luôn là
> `dart analyze` + `flutter test` (+ `build_runner build --delete-conflicting-outputs`
> nếu có class `@freezed` mới/sửa) — tất cả pass.

- [x] T1: Thêm `settleSelectionModeProvider` (StateProvider<bool>) vào app_providers.dart | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-1
- [x] T2: Tạo widget `settle_bar.dart` — AppBar actions: nút "Chọn để tất toán" / "Xong" + "Tất toán" | layer: features/all_settle | files: `lib/features/all_settle/settle_bar.dart` (mới) | → REQ-1
- [x] T3: Tạo widget `settle_selection_bar.dart` — footer hiển thị tổng tạm tính + nút "Tất toán" | layer: features/all_settle | files: `lib/features/all_settle/settle_selection_bar.dart` (mới) | → REQ-2
- [x] T4: Tạo widget `settle_confirm_dialog.dart` — dialog xác nhận số khoản + số tiền | layer: features/all_settle | files: `lib/features/all_settle/settle_confirm_dialog.dart` (mới) | → REQ-3
- [x] T5: Thêm `Checkbox` vào `debt_line_row.dart` khi ở chế độ chọn (chỉ cho khoản `remaining > 0`) | layer: features/contact_ledger | files: `lib/features/contact_ledger/widgets/debt_line_row.dart` | → REQ-1, REQ-6
- [x] T6: Tích hợp settle mode vào `contact_ledger_screen.dart` — AppBar + footer bar, tính tổng tạm tính, gọi `settle_confirm_dialog` khi bấm Tất toán | layer: features | files: `lib/features/contact_ledger/contact_ledger_screen.dart` | → REQ-2, REQ-3, REQ-4
- [x] T7: Thêm nút "Chọn để tất toán" + checkbox vào `contacts_screen.dart` cho từng đối tác | layer: features | files: `lib/features/contacts/contacts_screen.dart` | → REQ-1
- [x] T8: Test `debt_calc_test.dart` — kiểm tra `remaining` của khoản đã trả một phần (trường hợp payment = remaining) | files: `test/utils/debt_calc_test.dart` | → REQ-3
- [x] T9: Widget test `settle_confirm_dialog.dart` — hiển thị đúng số khoản + tổng tiền | files: `test/features/all_settle/settle_confirm_dialog_test.dart` (mới) | → REQ-3
- [x] T10: `dart analyze` + `flutter test` pass (không có model `@freezed` mới nên không cần `build_runner`)

## Session Log

- T1–T6: tạo business spec `BF-PAY-02`, thêm vào catalog + roadmap. Tạo
  `specs/all_settle/requirements.md`, `design.md`, `tasks.md` (3 gates spec-driven).
  Chưa bước vào code.
- T1–T3 xong. Phát hiện `settle_bar.dart` (T2) từ lượt trước **không compile**:
  gọi `AppIcons.check` không tồn tại. Thêm `AppIcons.selectMultiple`
  (`PhosphorIconsRegular.checkSquare`) vào registry thay vì mượn `success`
  (checkCircle) — checkCircle đã là glyph *đã tất toán*, dùng lại cho "bắt đầu
  chọn" là một hình mang hai nghĩa trên cùng màn hình.
- T3 `settle_selection_bar.dart` **không tự cộng tiền**: nhận `total` đã tính
  sẵn, màn hình gọi `DebtCalc.netBalance` trên các khoản được chọn (`Rule 2`).
  Hiển thị bằng `MoneyText(signed: true)` vì selection có thể gồm cả hai chiều.
- `dart analyze` sạch sau T3. Kế tiếp: T4 `settle_confirm_dialog.dart`.
- T4 xong. `settle_confirm_dialog.dart` đi chệch design.md ban đầu ở một điểm và
  design.md đã được sửa theo: dialog hiện **hai figure** (Thu về / Trả đi) chứ
  không phải một tổng net. Lý do: chọn 300k *phải thu* + 300k *phải trả* thì net
  = `0 đ` — một câu "tổng 0 đ" mô tả sai hoàn toàn việc sắp xảy ra, và net bằng 0
  có thể đang giấu hai khoản còn sống (`BR-21`). Dòng nào bằng 0 thì ẩn, không in
  "0 đ".
- Dialog dùng `FilledButton` thường (không `scheme.error`) vì nó **tạo** payment.
  Vẫn nêu rõ cái gì/bao nhiêu + câu "không hoàn tác được cả nhóm" (`Rule 10`).
- `dart analyze` sạch sau T4. Kế tiếp: T5 — checkbox trong `debt_line_row.dart`.
- T5–T10 xong trong một lượt (theo yêu cầu "chạy toàn bộ task 1 lần"). Kết quả:
  `dart analyze` sạch, `flutter test` **711 test pass**.
- Chệch design ở T6/T7 và design.md đã sửa theo: **một** `settleSelectionProvider`
  chứa `debtId`, dùng chung hai màn hình, thay vì hai set riêng — xem mục
  `providers/` trong design.md. Kèm `settleTotalsProvider` và
  `outstandingDebtIdsProvider` để mọi phép cộng nằm trong provider, không trong
  `build()` (`Rule 2`).
- Thêm `settle_action.dart` (không có trong design gốc): `runSettleSelected` +
  3 hàm đổi state, dùng chung cho `contacts_screen` và `contact_ledger_screen`.
  Nó chốt `_plan()` — mọi `amount` được quyết định TRƯỚC lần ghi đầu tiên, từ một
  snapshot payment duy nhất, nên số ghi vào đúng bằng số dialog vừa hiện.
- `PopScope` trên `ContactLedgerScreen`: nút back thoát chế độ chọn thay vì thoát
  màn hình (REQ-4). FAB ở Sổ nợ ẩn khi đang chọn vì nó đè lên settle bar.
- Sửa 2 test đỏ:
  - `contact_ledger_screen_test.dart` — assert `textContaining('tất toán')`
    findsNothing giờ va vào nút "Chọn để tất toán" ở AppBar. Siết lại thành
    `'đã tất toán'`; thứ nó canh (không được nói 2 khoản 5 triệu đã xong) vẫn còn.
  - `debt_edit_screen_test.dart` — **đỏ sẵn trên HEAD, không do BF-PAY-02**. Test
    không ghim `currentDateProvider`, mà fixture có `dueDate: '2026-09-01'`; từ
    2026-08-25 badge thành "sắp tới hạn" và đè "trả một phần" (`BR-38`). Ghim
    hôm nay = 2026-08-10.
- Còn nợ kỹ thuật: `runSettleSelected` gọi `PaymentsNotifier.add` một lần mỗi
  khoản, và mỗi `add` chạy `_repo.getAll()` + gán lại state → chọn N khoản là N
  lần đọc lại cả bảng. Đúng như design yêu cầu (`AF-05` không rollback cần vòng
  lặp từng khoản), chấp nhận được ở quy mô thật, nhưng nếu sau này cho chọn hàng
  chục khoản thì đây là chỗ cần một `settleAll` gộp một lần gán state.
