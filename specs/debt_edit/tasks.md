# Tasks — `debt_edit`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-DEBT-02` — Sửa / xoá khoản nợ](../../docs/business_specs/BF-DEBT-02-sua-xoa-khoan-no.md)
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories →
> utils → providers → features → test → wire-up. Task cuối luôn là
> `dart analyze` + `flutter test`.
>
> **Không có task nào cho 5 layer đầu, và đó là kết luận của design, không phải
> bỏ sót**: không model mới, không cột mới (→ không bump `_version`, không nhánh
> `onUpgrade`), không method repository mới, không hàm `debt_calc` mới, không
> provider mới. `DebtsNotifier.edit(Debt)` và `.delete(int)` đã tồn tại, và
> `delete` đã `ref.invalidate(paymentsProvider)`.
>
> **T5 và T8 phụ thuộc `specs/debt_entry/`** — form ghi nợ và
> `debt_entry_validation.dart` do lát cắt đó sở hữu. Đọc mục "Phụ thuộc vào
> `specs/debt_entry/`" trong `design.md` **trước khi bắt đầu T5**: cách ưu tiên
> là tách `lib/features/debt_entry/widgets/debt_form.dart` với 3 tham số
> `initial` / `lockedDirection` / `directionNotice` (thay đổi **cộng thêm**,
> phải thống nhất với chủ lát cắt đó); phương án dự phòng là ghép lại
> `AmountField` + `DateField` và import nguyên `debt_entry_validation.dart`.
> Tuyệt đối không fork một form, một validator, hay một input formatter thứ hai
> vào `lib/features/debt_edit/`.

- [ ] T1: `DirectionLockNotice` — chiều nợ hiện tại (icon + nhãn chữ, không chỉ màu), câu giải thích "chiều nợ không đổi được", nút *Xoá và ghi lại đúng chiều* | layer: features | files: `lib/features/debt_edit/widgets/direction_lock_notice.dart` (mới) | → REQ-1.1
- [ ] T2: `showDeleteDebtDialog` — nêu gốc + chiều (`MoneyText`), **số lần trả** sẽ mất, tổng tiền đã trả (`formatMoney`), "không hoàn tác"; câu chữ riêng khi chưa có lần trả nào | layer: features | files: `lib/features/debt_edit/widgets/delete_debt_dialog.dart` (mới) | → REQ-6, REQ-6.1
- [ ] T3: `showSaveWarningsDialog` — nhận `List<String> warnings`, một hộp cho mọi cảnh báo, nút *Vẫn lưu* / *Xem lại*, cảnh báo chứ không chặn | layer: features | files: `lib/features/debt_edit/widgets/save_warnings_dialog.dart` (mới) | → REQ-4, REQ-7, REQ-7.1
- [ ] T4: Khung `DebtEditScreen(debtId:)` — watch `debtsProvider`/`paymentsProvider`/`contactsProvider` với `.when`, tìm khoản nợ theo id, cờ `_selfDeleted`, `AppEmptyState` "khoản nợ đã bị xoá" khi không tìm thấy | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` (mới) | → REQ-1, REQ-8
- [ ] T5: Gắn form của `debt_entry` ở chế độ sửa — điền sẵn 4 trường, chiều nợ chỉ đọc (`DirectionLockNotice` thay cho `DirectionPicker`), luật nhập từ `debt_entry_validation.dart`, không tự gán hạn trả mặc định. Thống nhất với `specs/debt_entry/` trước khi sửa file của họ | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` + `lib/features/debt_entry/widgets/debt_form.dart` | → REQ-1, REQ-5.2
- [ ] T6: Luồng lưu `_save` — chặn gốc ≤ 0 inline (câu lỗi chỉ sang hành động xoá, không đề nghị hạ về 0), dựng cảnh báo từ `DebtCalc.remaining`/`paid` và so ngày lần trả, `DebtsNotifier.edit(debt.copyWith(...))` trong `try/catch` + `AppToast`, `context.mounted` sau mỗi `await` | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` | → REQ-2, REQ-2.1, REQ-3, REQ-3.1, REQ-4, REQ-4.1, REQ-5, REQ-7, REQ-9, REQ-10
- [ ] T7: Luồng xoá `_delete` — đếm lần trả + `DebtCalc.paid`, hộp xác nhận T2, `DebtsNotifier.delete`, `AppToast`, pop ra khỏi màn hình khoản vừa xoá | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` | → REQ-6.2, REQ-6.3, REQ-6.4, REQ-10
- [ ] T8: Luồng `AF-02` "xoá và ghi lại" — xác nhận xoá (nêu rõ lần trả sẽ mất) → xoá → `pushReplacement` sang `DebtEntryScreen(initial: ...)` với **chiều nợ chưa chọn**; thêm tham số `initial` cho `DebtEntryScreen` (lát cắt `debt_entry` đã cố ý hoãn tham số này cho bên gọi) | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` + `lib/features/debt_entry/debt_entry_screen.dart` | → REQ-1.2
- [ ] T9: MỞ RỘNG `debt_calc_test.dart` — group mới "sửa số gốc đổi trạng thái (BF-DEBT-02)": tăng gốc trên khoản `settled` → `partial` + vào lại tổng theo chiều (`BR-18`, `BR-22`); tăng gốc trên khoản `partial` → vẫn `partial` với số còn lại mới; hạ gốc **dưới** tổng đã trả → `settled` + remaining **âm**, không kẹp (`BR-15`); hạ gốc **đúng bằng** tổng đã trả → `settled` + remaining 0; cả hai chiều `lend`/`borrow`; xoá `dueDate` → `isOverdue` false (`BR-11`); đặt `dueDate` quá khứ → `isOverdue` true. **Không lặp lại** các case đã có trong file (trả một phần, trả đúng bằng, trả dư, hai chiều, đến hạn hôm nay) — dẫn chiếu tới chúng | layer: test | files: `test/utils/debt_calc_test.dart` | → REQ-2.1, REQ-2.2, REQ-4.1, REQ-4.2, REQ-5, REQ-5.1
- [ ] T10: Widget test `showDeleteDebtDialog` — 4 lần trả thì hộp nêu đúng "4 lần trả" + tổng đã trả, 0 lần trả thì câu chữ khác và không có chuỗi "0 lần trả", số tiền dựng bằng `money()` của `test/support/money_chars.dart`, 1 case dark mode, `AppTheme` thật | layer: test | files: `test/features/debt_edit/delete_debt_dialog_test.dart` (mới) | → REQ-6, REQ-6.1
- [ ] T11: Widget test `DebtEditScreen` — `ProviderContainer`/`ProviderScope` override `debtRepositoryProvider` + `paymentRepositoryProvider` + `contactRepositoryProvider` bằng mock `mocktail`: chiều nợ chỉ đọc **và** có câu chỉ cách chữa; gốc 0 bị từ chối và `DebtRepository.update` không được gọi; hạ gốc dưới tổng đã trả thì hiện cảnh báo trước khi ghi | layer: test | files: `test/features/debt_edit/debt_edit_screen_test.dart` (mới) | → REQ-1.1, REQ-3, REQ-4
- [ ] T12: Repository test cascade — sqflite ffi in-memory (`AppDatabase(path: inMemoryDatabasePath)`), xoá một `Debt` thì mọi `Payment` của nó biến mất và payment của khoản khác **còn nguyên**; `update` giữ `contact_id`/`direction`/`created_at` không đổi | layer: test | files: `test/data/repositories/debt_repository_test.dart` (mới) | → REQ-2, REQ-6.2
- [ ] T13: Wire-up điểm vào — `Navigator.push(MaterialPageRoute(...))` sang `DebtEditScreen` từ màn hình chi tiết khoản nợ. **BỊ CHẶN** bởi lát cắt của `BF-OVW-02` (màn hình đó chưa tồn tại); không tạo điểm vào tạm ở `contacts_screen.dart` | layer: features (wire-up) | files: màn hình chi tiết khoản nợ của `BF-OVW-02` | → REQ-1
- [ ] T14: `dart analyze` + `flutter test` — tất cả pass. Không cần `build_runner`: không có class `@freezed` nào mới hoặc bị sửa | layer: verify | files: (toàn repo) | → REQ-*

**Task test tiền bắt buộc là T9**, và nó là *mở rộng* `test/utils/debt_calc_test.dart`
chứ không phải file mới: các case biên trả một phần / trả đúng bằng / trả dư /
hai chiều / đến hạn hôm nay đã có ở đó rồi. Điều T9 thêm là **các chuyển trạng
thái do đổi số gốc** — đúng thứ `BF-DEBT-02` sinh ra và chưa có test nào phủ.
T10/T11 không thay được T9: một widget test xanh vẫn có thể đang hiển thị rất
đẹp một con số sai.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- *(chưa có)*
