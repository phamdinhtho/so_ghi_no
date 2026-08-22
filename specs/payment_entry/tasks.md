# Tasks — `payment_entry`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-PAY-01` — Ghi lần trả nợ](../../docs/business_specs/BF-PAY-01-ghi-lan-tra-no.md)
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories →
> utils → providers → features → test → wire-up. Task cuối luôn là
> `dart analyze` + `flutter test`.
>
> **Không có task `data/models`, `data/db`, `data/repositories`**: `Payment`,
> bảng `payments` (`CHECK (amount > 0)` + FK cascade) và `PaymentRepository`
> (`create`/`delete`/`getAll`) đã đủ và đúng — xem design.md. Không đổi schema
> nên **không** bump `_version`, **không** thêm nhánh `onUpgrade`, và không có
> class `@freezed` nào mới nên **không** cần `build_runner`.

- [x] T1: Thêm `DebtCalc.remainingAfter(debt, payments, extra)` — số còn lại nếu ghi thêm `extra` đồng, **âm được, không kẹp** (`BR-15`) | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-6, REQ-6.1
  - **Đã có sẵn** trong `lib/utils/debt_calc.dart`, khớp đúng design (`remaining(...) - extra`, không kẹp). Chỉ đối chiếu, không sửa.
- [x] T2: Thêm `DebtCalc.overpayBy(debt, payments, extra)` — **số dư ra** để in vào cảnh báo, `0` khi không dư; ghi rõ trong doc comment rằng đây KHÔNG phải `remaining` bị kẹp về 0 | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-6
  - **Đã có sẵn**, kèm đúng doc comment đó. Không sửa.
- [x] T3: Thêm `debtBalanceProvider` — `Provider.family<AsyncValue<DebtBalance?>, int>`, chờ cả `debtsProvider` + `paymentsProvider`, trả `AsyncData(null)` khi khoản nợ không còn (`EC-06`); plain Riverpod, KHÔNG `@riverpod` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-1, REQ-7, REQ-13, REQ-14
  - **LỆCH (có chủ ý)**: không thêm provider mới. `debtDetailProvider(debtId)` đã tồn tại và làm nhiều hơn `DebtBalance` cần: gộp `contacts` + `debts` + `payments`, chờ cả ba, trả `AsyncData(null)` khi khoản nợ (hoặc đối tác của nó) không còn, và trả `DebtFigures` tính một lượt. Thêm `debtBalanceProvider` bên cạnh nó sẽ là **nguồn thứ hai cho cùng một số dư** — đúng cái Rule 2 cấm.
- [x] T4: `DebtBalanceHeader` — gốc / đã trả / còn lại bằng `MoneyText` (dấu + nhãn *phải thu*/*phải trả*, không chỉ màu), badge `đã tất toán` + dòng nêu số dư ra khi `remaining < 0` (`AF-02`) | layer: features | files: `lib/features/payment_entry/widgets/debt_balance_header.dart` | → REQ-1, REQ-2.1
  - Nhận thêm `overpaidBy` (từ `DebtCalc.overpayBy(debt, payments, 0)`) thay vì tự viết `-remaining` trong `build()`.
- [x] T5: `PaymentFormSheet` + `openPaymentFormSheet(context, debtId)` — modal bottom sheet, prefill số tiền = `remaining` khi dương và để trống khi `≤ 0`, ô ngày mặc định hôm nay, ghi chú tuỳ chọn, dispose mọi controller | layer: features | files: `lib/features/payment_entry/payment_form_sheet.dart` | → REQ-2, REQ-2.1
  - Ngày mặc định lấy từ `currentDateProvider` (đã watch) chứ không từ đồng hồ, để một app mở qua đêm không mặc định vào hôm qua.
- [x] T6: Validate ô số tiền — chỉ chữ số, nhóm hàng nghìn khi gõ (`formatAmountInput`/`parseAmountInput`), rỗng hoặc `0` báo lỗi **inline** bằng `context.scheme.error` (không toast, không `payable` đỏ) | layer: features | files: `lib/features/payment_entry/payment_form_sheet.dart` | → REQ-3, REQ-3.1
  - Dùng lại `AmountField` + `validateAmountInput` của `debt_entry` (y như `debt_edit` đang làm) thay vì viết bản thứ hai của `BR-02` và của formatter nhóm hàng nghìn.
- [x] T7: `PaymentWarningDialog` — gộp cảnh báo trả dư (nêu số dư ra + số còn lại âm sau khi lưu) và ngày trả trước ngày phát sinh nợ vào MỘT bước xác nhận; KHÔNG cảnh báo trả muộn (`BR-16`) và ngày tương lai (`EC-05`) | layer: features | files: `lib/features/payment_entry/widgets/payment_warning_dialog.dart` | → REQ-6, REQ-9
  - Thêm một dòng xem trước `MoneyText` cho *còn lại sau khi ghi* — `−200.000 đ` hiện ra như một con số có dấu/nhãn/màu, không nằm chìm trong câu.
- [x] T8: Luồng lưu — gọi `PaymentsNotifier.add`, `try/catch` + `AppToast.error`, giữ sheet mở khi lỗi, `if (!context.mounted) return;` sau mỗi `await`, chặn lưu khi `debtBalanceProvider` trả `null` | layer: features | files: `lib/features/payment_entry/payment_form_sheet.dart` | → REQ-4, REQ-5, REQ-8, REQ-8.1, REQ-14
  - "Chặn lưu" = khi `debtDetailProvider` trả `AsyncData(null)` thì sheet không render form và không render nút lưu; lớp thứ hai là FK `payments.debt_id`.
- [x] T9: `PaymentHistoryList` — liệt kê lần trả (ngày, ghi chú, `MoneyText(muted: true)`), nút xoá ≥48px có `semanticLabel`, trạng thái rỗng "chưa ghi lần trả nào" khác câu với "khoản nợ không còn trong sổ" | layer: features | files: `lib/features/payment_entry/widgets/payment_history_list.dart` | → REQ-11, REQ-11.1
  - Dùng lại `PaymentRow` của `contact_ledger` (nó đã lo phần tiền trung tính + nhãn đọc "đã trả"); widget này chỉ thêm nút xoá bên cạnh.
- [x] T10: `DeletePaymentDialog` + luồng xoá — nêu số tiền lần trả, số còn lại **sẽ thành** bao nhiêu, việc khoản nợ quay từ `đã tất toán` về còn nợ, và việc nó **xuất hiện lại trong danh sách quá hạn** (`EC-07`); gọi `PaymentsNotifier.delete` trong `try/catch` | layer: features | files: `lib/features/payment_entry/widgets/delete_payment_dialog.dart` | → REQ-12, REQ-12.1, REQ-13, REQ-14
- [x] T11: **Mở rộng** test biên tiền của `DebtCalc` … | layer: test | files: `test/utils/debt_calc_test.dart` | → REQ-4, REQ-5, REQ-6, REQ-6.1, REQ-7, REQ-10, REQ-12, REQ-13
  - **LỆCH (ownership)**: session này không sở hữu `test/utils/**`, nên phần còn thiếu nằm ở `test/features/payment_entry/payment_math_test.dart` — tiền lệ là `test/features/debt_edit/principal_change_status_test.dart`, cũng là test `DebtCalc` thuần nằm trong folder feature. Đã rà: `debt_calc_test.dart` + `debt_calc_figures_test.dart` đã phủ trả một phần / đúng bằng / trả dư / 10×100k / `remainingAfter`+`overpayBy` ở 3 mốc / trả dư không kéo `totalReceivable`. Phần **mới**: `extra` lớn hơn cả gốc, trả dư ở chiều `borrow` (`totalPayable` + `netBalance` + `contactBalance`), và bộ ba `remaining`/`status`/`isOverdue` trên danh sách đã loại một lần trả (kể cả trường hợp vẫn còn trả dư sau khi xoá).
- [x] T12: Test `debtBalanceProvider` … | layer: test | files: `test/providers/debt_balance_provider_test.dart` (mới) | → REQ-1, REQ-7, REQ-14
  - **Đã phủ sẵn** ở `test/features/contact_ledger/contact_ledger_provider_test.dart`: `debtDetailProvider` chờ đủ ba nguồn (loading), `AsyncError`, `AsyncData(null)` khi `debtId` không có / đối tác bị xoá, và lần trả của khoản khác không lọt vào. Không tạo file mới (và `test/providers/**` không thuộc session này).
- [x] T13: Test `PaymentRepository` trên sqflite ffi in-memory … | layer: test | files: `test/data/repositories/payment_repository_test.dart` (mới) | → REQ-3, REQ-13, REQ-14
  - **LỆCH (ownership)**: `test/data/**` không thuộc session này. `create`+`getAll`, `delete`, cascade 2 tầng, `CHECK (amount > 0)` từ chối `0`, và "DB cho phép trả dư" đã xanh sẵn trong `test/data/repositories/contact_repository_test.dart`. Case còn thiếu — **insert với `debt_id` không tồn tại bị FK từ chối** — nằm ở `test/features/payment_entry/payment_orphan_guard_test.dart`.
- [x] T14: Widget test `PaymentFormSheet` … | layer: test | files: `test/features/payment_entry/payment_form_sheet_test.dart` (mới) | → REQ-2, REQ-2.1, REQ-3, REQ-6
- [x] T15: Widget test `DeletePaymentDialog` + `DebtBalanceHeader` … | layer: test | files: `test/features/payment_entry/delete_payment_dialog_test.dart` (mới) | → REQ-1, REQ-6.1, REQ-12, REQ-12.1
- [x] T16: Wire-up entry point — gắn nút "Ghi lần trả" (`openPaymentFormSheet`) và `PaymentHistoryList` vào màn hình *Chi tiết khoản nợ* | layer: features | files: `lib/features/contact_ledger/debt_detail_screen.dart` | → REQ-1, REQ-11
  - **KHÔNG còn chặn**: màn hình đã tồn tại (`BF-OVW-02` / `contact_ledger`). Open Question 1 chốt xong theo hướng đó.
  - Hai lối vào: action "Ghi lần trả" trên `AppBar`, và `actionLabel: 'Ghi lần trả đầu tiên'` trên `AppEmptyState` của danh sách lần trả. Nút nằm ở `AppBar` **chứ không trong `ListView`**: một nút trong list đẩy các `PaymentRow` ra ngoài viewport 600px và làm đổ 2 test đang xanh của `debt_detail_screen_test.dart` (ListView chỉ build phần thấy được).
  - **LỆCH**: `PaymentHistoryList` **không** gắn vào màn hình chi tiết — nó nằm trong `PaymentFormSheet`. Lý do: file `debt_detail_screen.dart` không thuộc session này ngoài đúng phần entry point, màn hình đó đã render lần trả read-only bằng `PaymentRow`, và luồng xoá cần đúng bộ số `DebtCalc` mà luồng ghi đang dùng — để cả hai trong một widget thay vì trải một luồng qua hai màn hình.
- [x] T17: `dart analyze` + `flutter test` pass … rồi cập nhật `docs/feature-status.md` cho `BF-PAY-01` | layer: wire-up | files: `docs/feature-status.md` | → REQ-1..REQ-14
  - `dart analyze`: **No issues found!** · `flutter test`: **425 passed** (trước lát cắt này: 380).
  - **CHƯA LÀM**: `docs/feature-status.md` — `docs/**` không thuộc session này. Cần đổi `BF-PAY-01` thành `✅` (entry point đã có) và trỏ code map tới `lib/features/payment_entry/`.

**Task test tiền bắt buộc là T11** — feature này là feature tiền thuần, nên nó
không được bỏ và không được thay bằng widget test: một widget test xanh vẫn có
thể đang hiển thị đẹp một con số sai. T11 là **mở rộng** file test đã có, không
tạo file mới và không chép lại case đã phủ.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- **2026-08-22** — T1..T17 xong. T1/T2 (`remainingAfter`/`overpayBy`) và T3
  (provider) đã có sẵn trong repo, chỉ đối chiếu với design rồi tick; T3 lệch:
  dùng `debtDetailProvider` thay vì thêm `debtBalanceProvider` (không tạo nguồn
  thứ hai cho cùng một số dư). Mới: 5 file trong `lib/features/payment_entry/`
  + 4 file test trong `test/features/payment_entry/` (45 test). T11/T13 đổi chỗ
  file vì ownership (`test/utils/**`, `test/data/**` không thuộc session này);
  T12 đã phủ sẵn. Entry point là action trên `AppBar` của
  `debt_detail_screen.dart` (không phải nút trong `ListView` — nút trong list
  đẩy `PaymentRow` ra khỏi viewport và làm đổ test cũ), và
  `PaymentHistoryList` sống trong sheet chứ không trong màn hình chi tiết.
  `dart analyze` sạch, `flutter test` 425/425.
  **Còn lại cho v1.1**: (1) `docs/feature-status.md` chưa đổi `BF-PAY-01` sang
  `✅` — session này không sở hữu `docs/**`; (2) sửa một lần trả đã ghi
  (`PaymentsNotifier.edit` có sẵn nhưng `BF-PAY-01` chưa có `AC-*` cho nó);
  (3) `AmountField` vẫn hardcode `suffixText: 'đ'` trong khi `MoneyText` đã đọc
  `currencySymbolProvider` — lệch với `BF-SET-01` AC-04, có từ trước lát cắt
  này, chạm tới 3 form; (4) badge/số ngày quá hạn (`BF-DEBT-03`).
