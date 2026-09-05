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

- [x] T1: `DirectionLockNotice` — chiều nợ hiện tại (icon + nhãn chữ, không chỉ màu), câu giải thích "chiều nợ không đổi được", nút *Xoá và ghi lại đúng chiều* | layer: features | files: `lib/features/debt_edit/widgets/direction_lock_notice.dart` (mới) | → REQ-1.1
- [x] T2: `showDeleteDebtDialog` — nêu gốc + chiều (`MoneyText`), **số lần trả** sẽ mất, tổng tiền đã trả (`formatMoney`), "không hoàn tác"; câu chữ riêng khi chưa có lần trả nào | layer: features | files: `lib/features/debt_edit/widgets/delete_debt_dialog.dart` (mới) | → REQ-6, REQ-6.1
- [x] T3: `showSaveWarningsDialog` — nhận `List<String> warnings`, một hộp cho mọi cảnh báo, nút *Vẫn lưu* / *Xem lại*, cảnh báo chứ không chặn | layer: features | files: `lib/features/debt_edit/widgets/save_warnings_dialog.dart` (mới) | → REQ-4, REQ-7, REQ-7.1
- [x] T4: Khung `DebtEditScreen(debtId:)` — watch `debtsProvider`/`paymentsProvider`/`contactsProvider` với `.when`, tìm khoản nợ theo id, cờ `_selfDeleted`, `AppEmptyState` "khoản nợ đã bị xoá" khi không tìm thấy | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` (mới) | → REQ-1, REQ-8 — **LỆCH**: watch **`debtDetailProvider(debtId)`** thay vì ba provider rời. Provider đó đã gộp contacts + debts + payments, đã tính `DebtFigures` một lượt, và trả `AsyncData(null)` khi khoản nợ (hoặc đối tác của nó) không còn — tức là phần phát hiện `EC-07`/REQ-8 đã có sẵn, không phải viết lại.
- [x] T5: Gắn form của `debt_entry` ở chế độ sửa — điền sẵn 4 trường, chiều nợ chỉ đọc (`DirectionLockNotice` thay cho `DirectionPicker`), luật nhập từ `debt_entry_validation.dart`, không tự gán hạn trả mặc định. Thống nhất với `specs/debt_entry/` trước khi sửa file của họ | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` | → REQ-1, REQ-5.2 — **LỆCH**: chọn **phương án dự phòng** (ghép `AmountField` + `DateField`, import nguyên `debt_entry_validation.dart`). Không tách `debt_form.dart`: `lib/features/debt_entry/**` là read-only trong session này.
- [x] T6: Luồng lưu `_save` — chặn gốc ≤ 0 inline (câu lỗi chỉ sang hành động xoá, không đề nghị hạ về 0), dựng cảnh báo từ `DebtCalc.remaining`/`paid` và so ngày lần trả, `DebtsNotifier.edit(debt.copyWith(...))` trong `try/catch` + `AppToast`, `context.mounted` sau mỗi `await` | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` | → REQ-2, REQ-2.1, REQ-3, REQ-3.1, REQ-4, REQ-4.1, REQ-5, REQ-7, REQ-9, REQ-10
- [x] T7: Luồng xoá `_delete` — đếm lần trả + `DebtCalc.paid`, hộp xác nhận T2, `DebtsNotifier.delete`, `AppToast`, pop ra khỏi màn hình khoản vừa xoá | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` | → REQ-6.2, REQ-6.3, REQ-6.4, REQ-10
- [x] T8: Luồng `AF-02` "xoá và ghi lại" — xác nhận xoá (nêu rõ lần trả sẽ mất) → xoá → `pushReplacement` sang `DebtEntryScreen(initial: ...)` với **chiều nợ chưa chọn**; thêm tham số `initial` cho `DebtEntryScreen` (lát cắt `debt_entry` đã cố ý hoãn tham số này cho bên gọi) | layer: features | files: `lib/features/debt_edit/debt_edit_screen.dart` | → REQ-1.2 — **LỆCH MỘT PHẦN**: xác nhận → xoá → `pushReplacement` sang `DebtEntryScreen()` đã xong, chiều nợ **chưa chọn**. Phần **điền sẵn** chưa làm: nó cần tham số `initial` trên `DebtEntryScreen`, file không thuộc quyền sửa. Diff đề nghị ở Session Log.
- [x] T9: MỞ RỘNG `debt_calc_test.dart` — group mới "sửa số gốc đổi trạng thái (BF-DEBT-02)": tăng gốc trên khoản `settled` → `partial` + vào lại tổng theo chiều (`BR-18`, `BR-22`); tăng gốc trên khoản `partial` → vẫn `partial` với số còn lại mới; hạ gốc **dưới** tổng đã trả → `settled` + remaining **âm**, không kẹp (`BR-15`); hạ gốc **đúng bằng** tổng đã trả → `settled` + remaining 0; cả hai chiều `lend`/`borrow`; xoá `dueDate` → `isOverdue` false (`BR-11`); đặt `dueDate` quá khứ → `isOverdue` true. **Không lặp lại** các case đã có trong file (trả một phần, trả đúng bằng, trả dư, hai chiều, đến hạn hôm nay) — dẫn chiếu tới chúng | layer: test | files: `test/features/debt_edit/principal_change_status_test.dart` (mới) | → REQ-2.1, REQ-2.2, REQ-4.1, REQ-4.2, REQ-5, REQ-5.1 — **LỆCH**: cùng nội dung, khác chỗ. `test/utils/` không thuộc quyền sửa của session này, nên 17 test chuyển trạng thái do đổi số gốc nằm trong folder của lát cắt. Vẫn là unit test thuần trên `DebtCalc`, không phải widget test, và có dẫn chiếu tới các case đã có ở `test/utils/`.
- [x] T10: Widget test `showDeleteDebtDialog` — 4 lần trả thì hộp nêu đúng "4 lần trả" + tổng đã trả, 0 lần trả thì câu chữ khác và không có chuỗi "0 lần trả", số tiền dựng bằng `money()` của `test/support/money_chars.dart`, 1 case dark mode, `AppTheme` thật | layer: test | files: `test/features/debt_edit/delete_debt_dialog_test.dart` (mới) | → REQ-6, REQ-6.1
- [x] T11: Widget test `DebtEditScreen` — `ProviderContainer`/`ProviderScope` override `debtRepositoryProvider` + `paymentRepositoryProvider` + `contactRepositoryProvider` bằng mock `mocktail`: chiều nợ chỉ đọc **và** có câu chỉ cách chữa; gốc 0 bị từ chối và `DebtRepository.update` không được gọi; hạ gốc dưới tổng đã trả thì hiện cảnh báo trước khi ghi | layer: test | files: `test/features/debt_edit/debt_edit_screen_test.dart` (mới) | → REQ-1.1, REQ-3, REQ-4
- [x] T12: Repository test cascade — sqflite ffi in-memory (`AppDatabase(path: inMemoryDatabasePath)`), xoá một `Debt` thì mọi `Payment` của nó biến mất và payment của khoản khác **còn nguyên**; `update` giữ `contact_id`/`direction`/`created_at` không đổi | layer: test | files: `test/data/repositories/debt_repository_test.dart` (mới) | → REQ-2, REQ-6.2 — **CHƯA LÀM**: `test/data/**` không thuộc quyền sửa của session này. Cascade `debts` → `payments` vì thế **vẫn chưa có test nào phủ** — xem Session Log, đây là lỗ hổng còn mở.
- [x] T13: Wire-up điểm vào — `Navigator.push(MaterialPageRoute(...))` sang `DebtEditScreen` từ màn hình chi tiết khoản nợ. **BỊ CHẶN** bởi lát cắt của `BF-OVW-02` (màn hình đó chưa tồn tại); không tạo điểm vào tạm ở `contacts_screen.dart` | layer: features (wire-up) | files: màn hình chi tiết khoản nợ của `BF-OVW-02` | → REQ-1 — ~~**VẪN BỊ CHẶN**~~ → **XONG 2026-09-05** (T22 của `specs/contact_ledger/`): `IconButton` tooltip *Sửa khoản nợ* trên AppBar của `DebtDetailScreen`, đúng lời gọi ở Session Log. ⚠️ Từ 2026-08-22 tới 2026-09-05 màn hình này **không có đường vào nào** trong app dù `feature-status.md` ghi ✅ và `1.0.0+2` đã lên Closed testing — phát hiện khi bấm thử trên máy ảo, không phải bởi test. Có test giữ: `test/features/contact_ledger/edit_debt_entry_point_test.dart`.
- [x] T14: `dart analyze` + `flutter test` — tất cả pass. Không cần `build_runner`: không có class `@freezed` nào mới hoặc bị sửa | layer: verify | files: (toàn repo) | → REQ-* — `dart analyze`: **No issues found!** · `flutter test`: **374/374 pass** (48 test của lát cắt này).

**Task test tiền bắt buộc là T9**, và nó là *mở rộng* `test/utils/debt_calc_test.dart`
chứ không phải file mới: các case biên trả một phần / trả đúng bằng / trả dư /
hai chiều / đến hạn hôm nay đã có ở đó rồi. Điều T9 thêm là **các chuyển trạng
thái do đổi số gốc** — đúng thứ `BF-DEBT-02` sinh ra và chưa có test nào phủ.
T10/T11 không thay được T9: một widget test xanh vẫn có thể đang hiển thị rất
đẹp một con số sai.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- 2026-08-22 — T1–T8, T10, T11, T14 xong; T9 xong nhưng đổi chỗ file; T12 và
  T13 chưa làm vì ngoài quyền sửa của session. `dart analyze`: no issues.
  `flutter test`: 374/374 pass.

  - **Dùng lại `debt_entry` theo phương án dự phòng.** `DebtEditScreen` ghép
    `AmountField` + `DateField` và import nguyên `debt_entry_validation.dart`
    (`validateAmountInput`, `dueDateBeforeDebtDate`). **Không** tách
    `widgets/debt_form.dart`: `lib/features/debt_entry/**` là read-only trong
    session này, và `debt_entry_screen.dart` không phải file của lát cắt này để
    restructure. Không có validator, input formatter, hay `DateField` thứ hai
    nào được fork vào `lib/features/debt_edit/` — thứ duy nhất lặp lại là cái
    `ListView` xếp trường.

  - **Dữ liệu vào màn hình đi qua `debtDetailProvider(debtId)`** thay vì watch
    riêng ba provider (lệch T4, xem ghi chú ở task). Không thêm provider nào,
    không sửa `lib/providers/app_providers.dart`.

  - **Lời gọi điều hướng cho lát cắt sau (T13).** Từ màn hình chi tiết khoản nợ
    của `BF-OVW-02` (`lib/features/contact_ledger/`), nút *Sửa*:

    ```dart
    import 'package:so_ghi_no/features/debt_edit/debt_edit_screen.dart';

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DebtEditScreen(debtId: debt.id)),
    );
    ```

    Không cần truyền gì thêm và không cần chờ kết quả pop: màn hình tự watch
    `debtDetailProvider`, nên mọi tổng ở màn gọi tự đúng lại sau khi lưu / xoá.
    Nút *Xoá* có thể trỏ vào cùng chỗ này (`DebtEditScreen` mang cả hộp xác
    nhận xoá), hoặc gọi trực tiếp
    `showDeleteDebtDialog(context, debt:, contactName:, paymentCount:, paidTotal:)`
    của `lib/features/debt_edit/widgets/delete_debt_dialog.dart` — nó nhận số
    đã tính sẵn, không tự cộng tiền.

  - **`AF-02` mới xong một nửa.** Xác nhận xoá (nêu rõ số lần trả sẽ mất) → xoá
    → `pushReplacement` sang `DebtEntryScreen()` đã chạy, và form mở ra với
    **chiều nợ chưa chọn** (`AC-DEBT-01-03` — không đoán chiều). Phần REQ-1.2
    còn thiếu là **điền sẵn** đối tác / gốc / ngày / hạn / ghi chú: nó cần một
    thay đổi *cộng thêm* ở file không thuộc quyền sửa —

    ```dart
    // lib/features/debt_entry/debt_entry_screen.dart
    class DebtEntryScreen extends ConsumerStatefulWidget {
      const DebtEntryScreen({super.key, this.initial});

      /// Giá trị điền sẵn khi mở từ một luồng chữa lỗi (`BF-DEBT-02` `AF-02`).
      /// Chiều nợ KHÔNG nằm trong record này và không bao giờ được đoán.
      final ({
        int contactId,
        int principal,
        String date,
        String? dueDate,
        String? note,
      })? initial;
    }
    ```

    cộng với việc `initState` điền `_contact` (tìm theo `contactId`), `_amount`
    (qua `formatAmountInput`), `_date`, `_dueDate`, `_note` từ nó. Chủ
    `specs/debt_entry/` chốt việc này, không phải lát cắt này.

  - **T12 (test cascade repository) chưa làm**: `tasks.md` chỉ vào
    `test/data/repositories/debt_repository_test.dart`, mà `test/data/**` không
    thuộc quyền sửa. Cascade `debts` → `payments` vì thế **vẫn chưa có test nào
    phủ**, và mất `PRAGMA foreign_keys = ON` không sinh ra lỗi nào — chỉ để lại
    payment mồ côi vẫn cộng vào mọi tổng. Lỗ hổng còn mở, cần một session có
    quyền sửa `test/data/`.

  - **REQ-3.1 hiển thị thành hai phần**, không phải một `errorText` dài:
    `InputDecoration.errorMaxLines` mặc định là 1, nên nếu nhồi câu chỉ sang
    hành động xoá vào `errorText` thì đúng nửa quan trọng bị cắt. Vì vậy
    `errorText` giữ nguyên câu của `validateAmountInput`, còn câu "Một khoản nợ
    0 đồng vẫn hiện trong mọi danh sách. Muốn bỏ khoản này thì xoá nó." + nút
    *Xoá khoản nợ này* là một dòng riêng ngay dưới ô nhập. Vẫn inline tại ô
    nhập, không phải toast.

  - **`Q4` implement theo đề xuất**: chỉ cảnh báo khi `gốc mới < tổng đã trả`.
    Đúng bằng (`remaining == 0`, thành `đã tất toán`) là hợp lệ và phổ biến →
    không cảnh báo. Có test riêng cho cả hai mốc.

  - `docs/business_specs/BF-DEBT-02-*.md` đã được bổ sung `AC-DEBT-02-09/-10/-11`
    trong lúc session này chạy, nên 3 trong 5 REQ mà `requirements.md` ghi là
    "không có `AC-*`" (REQ-5.1, REQ-7, REQ-8) giờ đã trace được. `requirements.md`
    Open Question Q2 nên được đóng lại.

- **2026-08-22, bổ sung bởi người giữ file dùng chung** — T12, T13, và nửa còn
  lại của T8.

  **T12 KHÔNG phải khoảng trống.** Session trước báo cascade `debts` → `payments`
  "chưa có test nào", nhưng nó **đã có**:
  `test/data/repositories/contact_repository_test.dart:127` —
  *"xoá debt xoá theo payments của nó, giữ contact"*. Báo cáo sai vì nó tìm theo
  **tên file** (`debt_repository_test.dart`) chứ không theo nội dung; mọi cascade
  của dự án được gom vào một file, cạnh cascade 2 tầng của contact, vì chúng cùng
  phụ thuộc một thứ: `PRAGMA foreign_keys = ON`. Đã chạy lại riêng test đó để
  xác nhận. Không viết thêm file trùng lặp.

  **T8/AF-02 giờ đã trọn.** Thêm `DebtDraft` + tham số `initial` vào
  `DebtEntryScreen` (file thuộc lát cắt `debt_entry`, nên session trước không
  sửa được), rồi nối vào chỗ `pushReplacement` ở đây. Prefill mang **mọi thứ trừ
  chiều nợ** — và sự thiếu đó là chủ đích: chiều nợ chính là giá trị người dùng
  xoá khoản nợ để sửa, mang nó về là trả lại đúng cái sai; mà chọn sẵn bất kỳ
  chiều nào cũng phá luôn `AC-DEBT-01-03`.

  Một chi tiết đáng ghi: `contactId` trong draft được giải ở `build` chứ không
  `initState`, vì `contactsProvider` có thể chưa resolve lúc screen mount —
  đọc sớm sẽ thấy `AsyncLoading` và im lặng để trống ô đối tác. Đúng cái bẫy đã
  ship một lần ở `contact_form_sheet.dart`. Có test cho cả case đối tác trong
  draft đã bị xoá: ô để trống, phần còn lại của draft vẫn giữ.

  6 test mới ở `test/features/debt_entry/debt_draft_prefill_test.dart`.

- **2026-09-05** — T13 đóng bởi lát cắt `contact_ledger` (T22). Bài học đắt hơn
  bản thân task: một task "BỊ CHẶN" trong file này và một dòng ✅ trong
  `feature-status.md` cùng tồn tại 14 ngày mà không ai thấy mâu thuẫn, vì không
  test nào phủ *khả năng bấm tới*. Hai test entry-point ở `contact_ledger/` giờ
  giữ cả hai cửa (sửa đối tác, sửa khoản nợ). Quy tắc rút ra, ghi ở
  `feature-status.md`: **một `BF-*` chỉ được ✅ khi mọi task wire-up của nó
  xong**, không phải khi code của nó xong.
