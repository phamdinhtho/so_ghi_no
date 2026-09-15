# Tasks — `collapse_settled`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-OVW-05`](../../docs/business_specs/BF-OVW-05-thu-gon-thu-da-xong.md)
>
> Không có `data/models`, `data/db`, `data/repositories` — lát cắt chỉ đổi hiển thị.
> Bắt đầu thẳng từ `utils`. Nằm trong app **`1.2.0+4`**, hạn mềm ≈ 2026-09-20.

⚠️ **T2 nằm sớm hơn thứ tự khuôn mẫu, có chủ ý** — cùng lý do với `split_payment`: T1
là câu hỏi trạng thái nợ duy nhất của tính năng, và design đã chỉ ra **hai cách viết sai
đang có sẵn trong code để bắt chước**. Test phải có trước khi provider nào gọi tới nó.

⚠️ **Ba file test cũ sẽ đỏ, và đỏ là đúng.** T9, T10, T12 sửa chúng **có chủ đích** —
mỗi test đổi phải nói trong mô tả là hành vi đổi theo `BF-OVW-05`, không phải "sửa cho
xanh". Đặc biệt `contacts_screen_test.dart:104` đang tìm nhãn `sạch nợ` của một người mà
sau thay đổi sẽ nằm trong nhóm thu gọn.

- [x] T1: `DebtCalc.isDone` (`remaining == 0`) + `DebtCalc.isContactDone` (≥ 1 khoản, mọi khoản cả hai chiều `isDone`, **theo từng khoản không theo số dư ròng**) — doc comment nêu vì sao **không** dùng `status == settled` hay `totals.net == 0` | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-1, REQ-1.1, REQ-1.2, REQ-2, REQ-2.1, REQ-2.2
- [x] T2: Unit test hai hàm trên — trả một phần (không xong) · trả **đúng bằng** gốc (xong) · **trả dư** (không xong, dù `status == settled`) · khoản đã tất toán mà **từng quá hạn** vẫn xong (`BR-16`) · cả hai chiều: `lend` xong + `borrow` còn nợ → đối tác **chưa** xong · **bù trừ về 0**: hai khoản còn nợ 300.000 hai chiều → **chưa** xong (`AC-OVW-05-11`) · chưa có khoản nào → **chưa** xong; mô tả test nêu mã `BR-*`/`AC-*` | files: `test/utils/debt_calc_done_test.dart` (mới) | → REQ-1, REQ-1.1, REQ-1.2, REQ-2, REQ-2.1, REQ-2.2
- [x] T3: `LedgerView` thêm `settledRows`; `ledgerRowsProvider` đưa đối tác `isContactDone` vào đó **khi ô tìm kiếm trống**, không nhánh riêng cho bộ lọc, **giữ nguyên** công thức `filtering` và `total`, `settledRows` không xếp lại | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-3, REQ-3.2, REQ-6, REQ-10.1
- [x] T4: `ledgerSettledExpandedProvider = StateProvider<bool>` mặc định `false`, đặt cạnh `ledgerFilterProvider` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-4, REQ-5
- [x] T5: `ContactLedgerView` từ 2 nhóm thành 3 — `outstanding` (không đổi) · `overpaid` (mới) · `settled` (chỉ còn `isDone`); thứ tự quyết định `isDone` → `status == settled` → còn lại | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-9, REQ-9.1
- [x] T6: `AppCollapseHeader` — nhận `label`, `expanded`, `onToggle`; cả dòng là vùng chạm; icon `AppIcons.chevronRight`/`AppIcons.dropdown`; `Semantics(button: true, expanded: ...)`; không tự giữ state, không tự đếm | layer: core/widgets | files: `lib/core/widgets/app_collapse_header.dart` (mới) | → REQ-3.1, REQ-4 · *Lệch nhỏ khỏi design: thêm `onTap` vào chính `Semantics`. Design ghi `Semantics(button, expanded)` + `excludeSemantics`, nhưng `excludeSemantics` cắt luôn hành động chạm của `InkWell` — TalkBack đọc "nút" mà chạm đúp không làm gì. Phát hiện khi viết T11; kiểm ngược bằng cách gỡ dòng đó thì test đỏ.*
- [x] T7: Sổ nợ — dựng danh sách phẳng `rows` → `_AllClearItem` → `AppCollapseHeader "Đã sạch nợ · N người"` → `settledRows` khi mở; 🔴 **sửa điều kiện rỗng** thành `rows.isEmpty && settledRows.isEmpty`, nếu không sổ ai cũng trả xong sẽ hiện "Không có đối tác nào khớp" | layer: features | files: `lib/features/contacts/contacts_screen.dart` | → REQ-3, REQ-3.1, REQ-4, REQ-7
- [x] T8: Sổ đối tác — thêm đoạn "Trả dư · N khoản" luôn hiện, nhóm "Đã tất toán · N khoản" thu gọn bằng `_settledExpanded` + `setState`; sửa **cả ba** chỗ đọc `view.settled`: điều kiện sổ trống (thêm `overpaid`), `debtCount`, `settledCount` (= `settled + overpaid`) | layer: features | files: `lib/features/contact_ledger/contact_ledger_screen.dart` | → REQ-5, REQ-9, REQ-9.1 · *Thêm ngoài design: `didUpdateWidget` đóng nhóm khi cùng State nhận `contactId` khác. Điều hướng hiện luôn tạo route mới nên chưa gặp, nhưng không có dòng này thì "đang mở" chạy từ sổ người này sang người kia — đúng thứ design tránh khi chọn `setState` thay provider. Có test REQ-5 ở T13, kiểm ngược đã bắt.*
- [x] T9: Sửa + mở rộng test `ledgerRowsProvider` — rà các ca có người sạch nợ đang đếm trong `rows` và đổi có chủ đích; thêm: người sạch nợ vào `settledRows` · có từ khoá thì không gom · bộ lọc *phải thu* cho `settledRows` rỗng · `filtering` và `total` không đổi · người **chưa có khoản** và người **bù trừ về 0** ở lại `rows` | files: `test/providers/ledger_rows_test.dart` | → REQ-2.1, REQ-2.2, REQ-3, REQ-3.2, REQ-6, REQ-10, REQ-10.1
- [x] T10: Mở rộng test `contactLedgerProvider` — khoản trả dư vào `overpaid`, không vào `settled`; khoản trả đúng bằng gốc vào `settled`; ca phân hoạch thứ tự cũ (dòng 176) vẫn xanh | files: `test/features/contact_ledger/contact_ledger_provider_test.dart` | → REQ-9, REQ-9.1
- [x] T11: Widget test `AppCollapseHeader` — chạm cả dòng gọi `onToggle`, icon đổi theo `expanded`, semantics báo trạng thái mở; một ca dark mode với `AppTheme` thật | files: `test/core/widgets/app_collapse_header_test.dart` (mới) | → REQ-3.1, REQ-4
- [x] T12: Widget test Sổ nợ — sửa có chủ đích ca `:104` (nhãn `sạch nợ` giờ nằm trong nhóm thu gọn, phải mở nhóm mới thấy); thêm: sổ ai cũng trả xong hiện "Không còn ai nợ" và **không** hiện "Không có đối tác nào khớp" (regression) · dòng nhóm ghi đúng số người · chạm mở ra thấy từng người · tất toán khoản cuối thì số trong nhóm tăng ngay | files: `test/features/contacts/contacts_screen_test.dart` | → REQ-3.1, REQ-4, REQ-7, REQ-8
- [x] T13: Widget test sổ đối tác — người **chỉ** có khoản trả dư **không** bị báo "Chưa có khoản nợ nào"; thẻ số dư đếm cả khoản trả dư trong "N khoản đã tất toán"; nhóm thu gọn **không** đếm khoản trả dư; mở nhóm ở sổ người A rồi vào sổ người B thì B đang thu gọn | files: `test/features/contact_ledger/contact_ledger_screen_test.dart` | → REQ-5, REQ-9, REQ-9.1
- [x] T14: Wire-up docs — thêm `AppCollapseHeader` vào inventory `docs/widgets.md` và danh sách `core/widgets` trong `CLAUDE.md` | files: `docs/widgets.md`, `CLAUDE.md` | → REQ-3.1
- [x] T15: `dart analyze` sạch + `flutter test` pass toàn bộ — không có class `@freezed` mới nên **không** cần `build_runner` | files: — | → tất cả

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- 2026-09-15 — **T2–T15 xong trong một lượt** (chủ dự án yêu cầu "làm toàn bộ task", bỏ quy tắc 1 task/lượt). `dart analyze` sạch toàn repo, **767/767 test** (từ 724). Ba file test cũ đỏ đúng như dự đoán và đã sửa có chủ đích, mỗi chỗ ghi "Changed on purpose by `BF-OVW-05`". Hai chỗ lệch design, đều là thêm chứ không đổi hướng: `onTap` trên `Semantics` (T6) và `didUpdateWidget` (T8). **Kiểm ngược bằng đột biến** bốn chỗ vá quan trọng — điều kiện rỗng của Sổ nợ, `settledCount`, `didUpdateWidget`, `Semantics.onTap` — gỡ ra thì test tương ứng đỏ, trả lại thì xanh. Chủ dự án quyết **bỏ bấm tay trên máy ảo** cho lát cắt này (2026-09-15), chỉ dựa vào test. Rủi ro mà bước 3b chặn (`BF-DEBT-02` có test xanh mà không có nút dẫn tới) thấp ở đây: không có đường vào mới nào, nhóm thu gọn hiện tự động, và widget test dựng đúng hai màn thật.
- 2026-09-15 — **T1 xong** (`DebtCalc.isDone`, `DebtCalc.isContactDone`), đặt ngay sau `status`. Không lệch design. `dart analyze` sạch, 184 test `utils` xanh; probe tạm 10 ca (trả một phần, đúng bằng gốc, trả dư, chưa trả, tất toán sau hạn, đối tác chưa có khoản, đủ xong, xong + trả dư, hai chiều một bên còn nợ, bù trừ về 0) ra đúng rồi đã xoá — test thật là T2. `isContactDone` đi **một lượt** qua `Iterable` để không đọc hai lần một iterable lười. Còn **14/15**. Lượt sau: T2, dựng lại đúng 10 ca đó thành test thật, mô tả nêu `BR-48`/`AC-OVW-05-11`.
