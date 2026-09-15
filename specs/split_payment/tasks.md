# Tasks — `split_payment`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-PAY-03`](../../docs/business_specs/BF-PAY-03-chia-mot-so-tien-cho-nhieu-khoan.md)
>
> Không có `data/models`, `data/db`, `data/repositories` trong lát cắt này —
> `Payment.note` đã có sẵn và đường ghi đi qua `PaymentsNotifier.add`. Bắt đầu
> thẳng từ `utils`.

⚠️ **T4 nằm sớm hơn thứ tự khuôn mẫu, có chủ ý.** Khuôn mẫu xếp test sau
`features`, nhưng T1–T3 là **toàn bộ phép tính tiền** của tính năng, và
[docs/testing.md](../../docs/testing.md) nói thẳng `debt_calc` đứng trên mọi thứ
khác. Để ba hàm chia tiền không có test suốt 9 task là đúng kiểu rủi ro mà file
đó tồn tại để chặn.

- [x] T1: `DebtCalc.splitOrder` — thứ tự `BR-45` (quá hạn → sắp tới hạn → cũ nhất), lọc đúng một chiều, chỉ khoản còn nợ; doc comment nói rõ đây là thứ tự NHÌN không phải thứ tự ưu tiên trả | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-3 · *Làm rõ (không lệch design): design không nói thứ tự TRONG nhóm — chọn hạn trả gần hơn trước cho nhóm quá hạn/sắp tới hạn, rồi ngày phát sinh → createdAt → id, để thứ tự luôn cố định và phần lẻ của T2 luôn rơi vào cùng một khoản.*
- [ ] T2: `DebtCalc.suggestSplit` — chia tỉ lệ `BR-46`, làm tròn **xuống**, phần lẻ dồn vào khoản **đầu tiên còn chỗ nhận**, tích trung gian bằng `BigInt` để không tràn `int` 64-bit | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-3, REQ-3.1, REQ-3.2
- [ ] T3: `DebtCalc.unallocated(amount, allocation)` — số chưa phân bổ, âm khi gõ thừa | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-4, REQ-7
- [ ] T4: Unit test ba hàm trên — 5 case biên bắt buộc (trả một phần · trả **đúng bằng** số còn lại · **trả dư** · cả hai chiều `lend`/`borrow` · đến hạn **hôm nay** chưa quá hạn) cộng 3 bất biến của design (tổng khớp `amount` · `share_i ≤ remaining_i` kể cả khoản nhận phần lẻ · không share âm, `amount == 0` không ném); mô tả test nêu mã `BR-*`; số tiền dựng bằng `money()`/`minusMoney()` | files: `test/utils/debt_calc_split_test.dart` (mới) | → REQ-3, REQ-3.1, REQ-3.2, REQ-8.1
- [ ] T5: `SplitDraft` typedef + `SplitDraftNotifier` (`start`, `setAmount`, `toggle`, `setShare`, `setNote`, `clear`) — thuần in-memory, không chạm DB | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-3, REQ-5, REQ-6, REQ-11, REQ-13, REQ-13.1
- [ ] T6: `splitTotalsProvider` — `Provider` watch `splitDraftProvider`, trả `(amount, allocated, unallocated, rows)` qua `DebtCalc.unallocated` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-4, REQ-7
- [ ] T7: Chuyển `AmountField` sang `core/widgets` và sửa import của `debt_entry` — thuần cơ học, không đổi hành vi | layer: core/widgets | files: `lib/core/widgets/amount_field.dart` (mới), `lib/features/debt_entry/widgets/amount_field.dart` (xoá), `lib/features/debt_entry/debt_entry_screen.dart` | → REQ-2
- [ ] T8: `SplitRow` — checkbox · ngày · số còn lại · ô nhập phần chia; tiền qua `MoneyText`, chiều nợ có dấu/nhãn/icon | layer: features | files: `lib/features/split_payment/widgets/split_row.dart` (mới) | → REQ-4, REQ-5, REQ-6
- [ ] T9: `SplitSummaryBar` — số tiền nhận · đã phân bổ · **chưa phân bổ** · nút *Chia*, nút mờ khi chưa phân bổ đủ kèm câu nói rõ thiếu hay thừa | layer: features | files: `lib/features/split_payment/widgets/split_summary_bar.dart` (mới) | → REQ-4, REQ-7
- [ ] T10: `SplitDirectionChoice` — chỉ chào chiều có **≥ 2 khoản còn nợ**; một chiều đủ thì không hỏi | layer: features | files: `lib/features/split_payment/widgets/split_direction_choice.dart` (mới) | → REQ-1.2, REQ-1.3
- [ ] T11: `SplitConfirmDialog` — nêu **bao nhiêu khoản, tổng bao nhiêu**, và cảnh báo khoản nào thành trả dư kèm số dư ra (`DebtCalc.overpayBy`) | layer: features | files: `lib/features/split_payment/widgets/split_confirm_dialog.dart` (mới) | → REQ-8.1, REQ-9
- [ ] T12: `SplitPaymentScreen` — ô số tiền (chặn 0/âm/thập phân ngay khi gõ), ô ghi chú điền sẵn, danh sách theo `splitOrder`, hai loại rỗng khác câu chữ, và nhánh `REQ-8` mặc định gợi ý **sửa lại số tiền** | layer: features | files: `lib/features/split_payment/split_payment_screen.dart` (mới) | → REQ-1.2, REQ-2, REQ-3, REQ-8, REQ-8.2, REQ-13
- [ ] T13: `runSplitPayment` — chốt kế hoạch từ một snapshot `payments` **trước** lần ghi đầu, ghi từng `Payment` với `note` dùng chung, **không rollback**, toast nêu đúng số đã ghi | layer: features | files: `lib/features/split_payment/split_action.dart` (mới) | → REQ-9, REQ-9.1, REQ-9.2, REQ-10, REQ-12
- [ ] T14: Test `SplitDraftNotifier` bằng `ProviderContainer` + override — bỏ tích không tự chia lại cho khoản khác, sửa tay không bị gợi ý ghi đè, `setAmount` không đè số đã gõ | files: `test/providers/split_draft_test.dart` (mới) | → REQ-5, REQ-6, REQ-13.1
- [ ] T15: Widget test `SplitPaymentScreen` — hai loại rỗng đúng câu chữ, nút *Chia* mờ khi chưa phân bổ đủ, số tiền hiển thị dựng bằng `money()`; ít nhất một ca chạy dark mode với `AppTheme` thật | files: `test/features/split_payment/split_payment_screen_test.dart` (mới) | → REQ-4, REQ-6, REQ-7
- [ ] T16: Widget test chọn chiều — hai chiều cùng có ≥ 2 khoản thì hỏi; chỉ một chiều đủ thì không hỏi và dùng luôn chiều đó | files: `test/features/split_payment/split_direction_choice_test.dart` (mới) | → REQ-1.2, REQ-1.3
- [ ] T17: Test `runSplitPayment` với `mocktail` — 2 trong 5 lần ghi ném lỗi thì 3 lần kia vẫn ở lại, toast nêu đúng số, và mọi `Payment` mang cùng một `note` | files: `test/features/split_payment/split_action_test.dart` (mới) | → REQ-10, REQ-13.1
- [ ] T18: Wire-up đường vào ở sổ đối tác — nút *Chia một số tiền* cạnh *Chọn để tất toán*, chỉ hiện khi **tồn tại một chiều có ≥ 2 khoản còn nợ**, kèm test điều kiện | layer: features | files: `lib/features/contact_ledger/contact_ledger_screen.dart`, `test/features/contact_ledger/split_entry_point_test.dart` (mới) | → REQ-1, REQ-1.1
- [ ] T19: `dart analyze` sạch + `flutter test` pass toàn bộ — không có class `@freezed` mới nên **không** cần `build_runner` | files: — | → tất cả

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- 2026-09-15 — **T1 xong** (`DebtCalc.splitOrder`). `dart analyze` sạch, 184 test `utils` xanh, probe tạm (8 khoản: 2 chiều, đã tất toán, trả dư, đến hạn hôm nay) ra đúng `[7,3,4,2,1]` rồi đã xoá — test thật là T4. Còn **18/19**. Lượt sau: T2 `suggestSplit`; nhớ phần lẻ đi tìm khoản **còn chỗ** theo đúng thứ tự của T1, và dùng `BigInt` cho tích trung gian.
