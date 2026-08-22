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

- [ ] T1: Thêm `DebtCalc.remainingAfter(debt, payments, extra)` — số còn lại nếu ghi thêm `extra` đồng, **âm được, không kẹp** (`BR-15`) | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-6, REQ-6.1
- [ ] T2: Thêm `DebtCalc.overpayBy(debt, payments, extra)` — **số dư ra** để in vào cảnh báo, `0` khi không dư; ghi rõ trong doc comment rằng đây KHÔNG phải `remaining` bị kẹp về 0 | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-6
- [ ] T3: Thêm `debtBalanceProvider` — `Provider.family<AsyncValue<DebtBalance?>, int>`, chờ cả `debtsProvider` + `paymentsProvider`, trả `AsyncData(null)` khi khoản nợ không còn (`EC-06`); plain Riverpod, KHÔNG `@riverpod` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-1, REQ-7, REQ-13, REQ-14
- [ ] T4: `DebtBalanceHeader` — gốc / đã trả / còn lại bằng `MoneyText` (dấu + nhãn *phải thu*/*phải trả*, không chỉ màu), badge `đã tất toán` + dòng nêu số dư ra khi `remaining < 0` (`AF-02`) | layer: features | files: `lib/features/payment_entry/widgets/debt_balance_header.dart` | → REQ-1, REQ-2.1
- [ ] T5: `PaymentFormSheet` + `openPaymentFormSheet(context, debtId)` — modal bottom sheet, prefill số tiền = `remaining` khi dương và để trống khi `≤ 0`, ô ngày mặc định hôm nay, ghi chú tuỳ chọn, dispose mọi controller | layer: features | files: `lib/features/payment_entry/payment_form_sheet.dart` | → REQ-2, REQ-2.1
- [ ] T6: Validate ô số tiền — chỉ chữ số, nhóm hàng nghìn khi gõ (`formatAmountInput`/`parseAmountInput`), rỗng hoặc `0` báo lỗi **inline** bằng `context.scheme.error` (không toast, không `payable` đỏ) | layer: features | files: `lib/features/payment_entry/payment_form_sheet.dart` | → REQ-3, REQ-3.1
- [ ] T7: `PaymentWarningDialog` — gộp cảnh báo trả dư (nêu số dư ra + số còn lại âm sau khi lưu) và ngày trả trước ngày phát sinh nợ vào MỘT bước xác nhận; KHÔNG cảnh báo trả muộn (`BR-16`) và ngày tương lai (`EC-05`) | layer: features | files: `lib/features/payment_entry/widgets/payment_warning_dialog.dart` | → REQ-6, REQ-9
- [ ] T8: Luồng lưu — gọi `PaymentsNotifier.add`, `try/catch` + `AppToast.error`, giữ sheet mở khi lỗi, `if (!context.mounted) return;` sau mỗi `await`, chặn lưu khi `debtBalanceProvider` trả `null` | layer: features | files: `lib/features/payment_entry/payment_form_sheet.dart` | → REQ-4, REQ-5, REQ-8, REQ-8.1, REQ-14
- [ ] T9: `PaymentHistoryList` — liệt kê lần trả (ngày, ghi chú, `MoneyText(muted: true)`), nút xoá ≥48px có `semanticLabel`, trạng thái rỗng "chưa ghi lần trả nào" khác câu với "khoản nợ không còn trong sổ" | layer: features | files: `lib/features/payment_entry/widgets/payment_history_list.dart` | → REQ-11, REQ-11.1
- [ ] T10: `DeletePaymentDialog` + luồng xoá — nêu số tiền lần trả, số còn lại **sẽ thành** bao nhiêu, việc khoản nợ quay từ `đã tất toán` về còn nợ, và việc nó **xuất hiện lại trong danh sách quá hạn** (`EC-07`); gọi `PaymentsNotifier.delete` trong `try/catch` | layer: features | files: `lib/features/payment_entry/widgets/delete_payment_dialog.dart` | → REQ-12, REQ-12.1, REQ-13, REQ-14
- [ ] T11: **Mở rộng** test biên tiền của `DebtCalc` — `test/utils/debt_calc_test.dart` ĐÃ phủ: trả một phần, trả đúng bằng số còn lại, trả dư `remaining` âm, 10×100k ra đúng 0, cả hai chiều cho `status`, và trả dư không kéo tổng `totalReceivable` xuống. Chỉ **thêm** phần còn thiếu, không viết lại: `remainingAfter`/`overpayBy` ở 3 mốc (thiếu / đúng bằng / dư, cả `extra` lớn hơn cả gốc), trả dư ở chiều `borrow` (`totalPayable` + `netBalance` + `contactBalance`), và bộ ba `remaining`/`status`/`isOverdue` trên danh sách payment **đã loại** một lần trả (xem trước khi xoá) | layer: test | files: `test/utils/debt_calc_test.dart` | → REQ-4, REQ-5, REQ-6, REQ-6.1, REQ-7, REQ-10, REQ-12, REQ-13
- [ ] T12: Test `debtBalanceProvider` — `ProviderContainer` với `MockPaymentRepository`/`MockDebtRepository` (mocktail), kiểm: chờ cả hai nguồn (loading), lọc đúng `debtId`, `remaining` âm giữ nguyên, và trả `null` khi khoản nợ không tồn tại | layer: test | files: `test/providers/debt_balance_provider_test.dart` (mới) | → REQ-1, REQ-7, REQ-14
- [ ] T13: Test `PaymentRepository` trên sqflite ffi in-memory — `create` rồi `getAll`, `delete` một lần trả, `CHECK (amount > 0)` từ chối số `0`/âm, và insert với `debt_id` không tồn tại bị FK từ chối (không có lần trả mồ côi, `EC-06`) | layer: test | files: `test/data/repositories/payment_repository_test.dart` (mới) | → REQ-3, REQ-13, REQ-14
- [ ] T14: Widget test `PaymentFormSheet` — prefill đúng số còn lại và sửa được, ô trống khi `remaining ≤ 0`, lỗi inline khi rỗng/`0`, cảnh báo trả dư hiện đúng số dư ra; dùng `AppTheme` thật, ít nhất 1 case dark mode, expectation tiền dựng từ `money()`/`minusMoney()` | layer: test | files: `test/features/payment_entry/payment_form_sheet_test.dart` (mới) | → REQ-2, REQ-2.1, REQ-3, REQ-6
- [ ] T15: Widget test `DeletePaymentDialog` + `DebtBalanceHeader` — câu xác nhận có đủ 4 mảnh (số tiền, số còn lại sẽ thành, `đã tất toán` → còn nợ, quay lại quá hạn); header hiện `−200.000 đ` chứ không phải `0 đ` khi trả dư; 1 case dark mode | layer: test | files: `test/features/payment_entry/delete_payment_dialog_test.dart` (mới) | → REQ-1, REQ-6.1, REQ-12, REQ-12.1
- [ ] T16: Wire-up entry point — gắn nút "Ghi lần trả" (`openPaymentFormSheet`) và `PaymentHistoryList` vào màn hình *Chi tiết khoản nợ*. **CHẶN**: màn hình đó thuộc `BF-DEBT-01`/`BF-OVW-02` và chưa tồn tại — chỉ chạy task này sau khi Open Question 1 của requirements.md được chốt; không tự tạo màn hình chi tiết khoản nợ trong lát cắt này | layer: features | files: `lib/features/<chi_tiet_khoan_no>/` (chưa xác định) | → REQ-1, REQ-11
- [ ] T17: `dart analyze` + `flutter test` pass (không có `@freezed` mới nên không cần `build_runner`), rồi cập nhật `docs/feature-status.md` cho `BF-PAY-01` — `🟡` nếu T16 còn chặn, `✅` chỉ khi entry point đã có | layer: wire-up | files: `docs/feature-status.md` | → REQ-1..REQ-14

**Task test tiền bắt buộc là T11** — feature này là feature tiền thuần, nên nó
không được bỏ và không được thay bằng widget test: một widget test xanh vẫn có
thể đang hiển thị đẹp một con số sai. T11 là **mở rộng** file test đã có, không
tạo file mới và không chép lại case đã phủ.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- *(chưa có)*
