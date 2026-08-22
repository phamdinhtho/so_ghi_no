# Tasks — `contact_ledger`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-OVW-02`](../../docs/business_specs/BF-OVW-02-so-no-theo-doi-tac.md) — Sổ nợ
> theo đối tác
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories → utils →
> providers → features → test → wire-up. Task cuối luôn là `dart analyze` +
> `flutter test`.

**Ba layer đầu không có task, và đó là kết luận chứ không phải bỏ sót**:
`data/models` — không model mới (các cấu trúc dẫn xuất là record + `typedef`, nên
**không cần `build_runner`**); `data/db` — không cột mới nên **không bump
`_version`, không thêm nhánh `onUpgrade`**; `data/repositories` — không method
mới, và lát cắt này **cố tình không dùng** `DebtRepository.getByContact` /
`PaymentRepository.getByDebt` (lý do ở `design.md`).

- [ ] T1: Thêm `DebtCalc.contactTotals(contactId, debts, payments)` + `typedef ContactTotals` — trả `receivable`/`payable`/`net` từ một lần lọc, để `net == receivable - payable` đúng theo cấu trúc | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-1.1, REQ-2, REQ-6
- [ ] T2: Thêm `DebtCalc.figures(debt, payments, today)` + `typedef DebtFigures` — `paid`/`remaining`(âm khi trả dư)/`status`/`isOverdue`/`daysOverdue`, một lượt qua `payments` | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-3.1, REQ-3.3, REQ-4, REQ-5, REQ-6.1
- [ ] T3: Thêm `contactLedgerProvider` (`Provider.autoDispose.family`) + `typedef ContactLedgerView`/`DebtLine` — chờ đủ 3 nguồn, phân hoạch `outstanding`/`settled` giữ thứ tự `date DESC`, trả `AsyncData(null)` khi đối tác không còn | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-1.2, REQ-3, REQ-7, REQ-9
- [ ] T4: Thêm `debtDetailProvider` (`Provider.autoDispose.family`) + `typedef DebtDetailView` — khoản + đối tác + `figures` + lần trả của khoản (`date DESC`), `AsyncData(null)` khi khoản hoặc đối tác không còn | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-5, REQ-7, REQ-9, REQ-10
- [ ] T5: `ContactBalanceHeader` — số dư `MoneyText(signed, display)` + 4 nhánh câu chữ (được nợ / đang nợ / bù trừ vừa khít / đã tất toán toàn bộ) + hai card `Phải thu`/`Phải trả` chỉ khi cả hai tổng > 0 | layer: features | files: `lib/features/contact_ledger/widgets/contact_balance_header.dart` (mới) | → REQ-1, REQ-2, REQ-2.1, REQ-12
- [ ] T6: `DebtLineRow` — icon chiều + ngày + hạn `dd/MM` (không render khi `null`) + `DebtStatusBadge` + số còn lại; nhóm đã tất toán dùng `muted` **không** truyền `direction` (tránh bug `.abs()` của `MoneyText`) và bọc `Semantics` | layer: features | files: `lib/features/contact_ledger/widgets/debt_line_row.dart` (mới) | → REQ-3.1, REQ-3.2, REQ-4
- [ ] T7: `ContactLedgerScreen(contactId)` — AppBar tên (`maxLines: 1` + ellipsis), `.when` loading/error/data, `ListView.builder` trên list phẳng 2 nhóm "Còn nợ"/"Đã tất toán", trạng thái rỗng loại 1 nêu tên đối tác | layer: features | files: `lib/features/contact_ledger/contact_ledger_screen.dart` (mới) | → REQ-3, REQ-3.3, REQ-8, REQ-11
- [ ] T8: Rời màn hình khi đối tác/khoản không còn — `ref.listen` + nhánh `data == null`, cờ `_leaving`, `pop` trong `addPostFrameCallback` với `if (!mounted) return;`; **không** pop khi `AsyncLoading`/`AsyncError` | layer: features | files: `lib/features/contact_ledger/contact_ledger_screen.dart`, `lib/features/contact_ledger/debt_detail_screen.dart` | → REQ-9, REQ-9.1
- [ ] T9: `DebtAmountSummary` — Gốc / Đã trả / Còn lại; nhánh `remaining < 0` hiện `−200.000 đ` (`muted`, không kẹp về 0) kèm khối ghi chú *Đã trả dư* nói rõ số dư đối tác không tính khoản này | layer: features | files: `lib/features/contact_ledger/widgets/debt_amount_summary.dart` (mới) | → REQ-5, REQ-6.1
- [ ] T10: `PaymentRow` — ngày + ghi chú + số tiền trung tính (`muted`, không dấu, không chiều) bọc `Semantics` | layer: features | files: `lib/features/contact_ledger/widgets/payment_row.dart` (mới) | → REQ-10
- [ ] T11: `DebtDetailScreen(debtId)` — `DebtAmountSummary` + `DebtStatusBadge` + ngày/hạn (`Không có hạn` khi `null`)/ghi chú + danh sách lần trả `date DESC` + trạng thái rỗng loại 3; push từ `DebtLineRow.onTap` bằng `Navigator.push(MaterialPageRoute(...))` | layer: features | files: `lib/features/contact_ledger/debt_detail_screen.dart` (mới), `lib/features/contact_ledger/contact_ledger_screen.dart` | → REQ-5, REQ-10, REQ-10.1
- [ ] T12: Unit test `DebtCalc.contactTotals` — trả một phần · trả đúng bằng số còn lại · **trả dư** (không kéo tổng xuống) · khoản 0 đồng · **cả hai chiều** `lend`/`borrow` · chỉ tính khoản của đúng `contactId` · bù trừ vừa khít ra `net == 0` mà hai tổng vẫn > 0 · khẳng định `contactTotals(...).net == DebtCalc.contactBalance(...)` trên cùng dữ liệu | layer: test | files: `test/utils/debt_calc_contact_totals_test.dart` (mới) | → REQ-1.1, REQ-2, REQ-6
- [ ] T13: Unit test `DebtCalc.figures` — cho **cùng** kết quả với `paid`/`remaining`/`status`/`isOverdue`/`daysOverdue` ở mọi case biên: trả một phần · trả đúng bằng số còn lại · trả dư (`remaining` âm) · khoản 0 đồng · hai chiều · đến hạn **hôm nay** chưa quá hạn (`BR-20`) · quá hạn + trả một phần (`BR-19`) · đã tất toán mà quá hạn thì không quá hạn (`BR-16`) · `dueDate == null`. Mô tả test nêu mã `BR-*` | layer: test | files: `test/utils/debt_calc_figures_test.dart` (mới) | → REQ-3.1, REQ-4, REQ-4.1, REQ-4.2, REQ-6.1
- [ ] T14: Test provider bằng `ProviderContainer` + `mocktail` override 3 repository — `AsyncLoading` khi thiếu bất kỳ nguồn · `AsyncError` khi một nguồn lỗi · `AsyncData(null)` khi `contactId`/`debtId` không tồn tại · phân hoạch đúng và **giữ thứ tự `date DESC`** · số cập nhật sau khi `PaymentsNotifier.add` mà không invalidate gì | layer: test | files: `test/providers/contact_ledger_provider_test.dart` (mới) | → REQ-1.2, REQ-3, REQ-7, REQ-9
- [ ] T15: Widget test `ContactLedgerScreen` (real `AppTheme`, có **1 case dark mode**) — hai tổng thành phần hiện khi nợ hai chiều · `net == 0` hiện `Hai chiều đang bù trừ vừa khít` và **không** có chữ "sạch nợ"/"đã tất toán" · 4 chuỗi tiêu đề rỗng khác nhau từng đôi một (kể cả `Chưa có ai trong sổ`) · khoản đã tất toán vẫn có trong danh sách · tên dài `maxLines: 1` + ellipsis. Kỳ vọng tiền dựng từ `money()`/`plusMoney()`/`minusMoney()` | layer: test | files: `test/features/contact_ledger/contact_ledger_screen_test.dart` (mới) | → REQ-2, REQ-2.1, REQ-8, REQ-11, REQ-12
- [ ] T16: Widget test `DebtDetailScreen` (có **1 case dark mode**) — khoản gốc 1.000.000 đã trả 1.200.000 hiện còn lại `minusMoney('200.000')` **và** số dư đối tác không tính khoản đó · 3 lần trả hiện đủ kèm ngày và số tiền · khoản quá hạn + trả một phần hiện badge *quá hạn* · `dueDate == null` hiện `Không có hạn` · khoản chưa có lần trả hiện câu chữ loại 3 | layer: test | files: `test/features/contact_ledger/debt_detail_screen_test.dart` (mới) | → REQ-4, REQ-6, REQ-6.1, REQ-10, REQ-10.1
- [ ] T17: **WIRE-UP — file của lát cắt khác (`BF-CT-01`), sửa đúng một chỗ**: thêm `onTap` cho `_ContactRow` đẩy `ContactLedgerScreen(contactId: contact.id)`. `onTap` đang để trống có chủ ý (ghi chú trong file dành nó cho `BF-OVW-02`); **không** đổi `onLongPress` và không sửa gì khác trong file. Rebase/đồng bộ với chủ file trước khi sửa | layer: wire-up | files: `lib/features/contacts/contacts_screen.dart` | → REQ-13
- [ ] T18: `dart analyze` + `flutter test` — tất cả pass. Không cần `build_runner` (không có class `@freezed` mới/sửa). Cập nhật `docs/feature-status.md` cho `BF-OVW-02` là bước 3.5 của `/spec-implement`, ghi rõ phần `AF-03`/nửa `AC-OVW-02-08` còn thiếu nên trạng thái vẫn `🟡` | layer: verify | files: `docs/feature-status.md` | → REQ-1..REQ-13

**Ranh giới tiền bắt buộc** đã nằm ở T12 + T13 (hai task test riêng cho
`utils/debt_calc.dart`): trả một phần · trả **đúng bằng** số còn lại · **trả dư**
(`remaining` âm, không kẹp) · khoản **0 đồng** · **cả hai chiều** `lend`/`borrow`
· đến hạn **hôm nay**. T15/T16 không thay được hai task này — một widget test xanh
vẫn có thể đang hiển thị rất đẹp một con số sai.

Hai điều cần biết trước khi bắt tay:

- **T1, T3, T4, T17 sửa file dùng chung** (`debt_calc.dart`,
  `app_providers.dart`, `contacts_screen.dart`). Cả bốn phải là phần **thêm vào**;
  không sửa hàm/provider/hành vi đang có. Xem mục "File dùng chung" ở `design.md`.
- **Bảy Open Questions ở `requirements.md` chưa được trả lời**, trong đó #1
  (`BF-OVW-02` thiếu `AC-*` cho `EC-04`/`EC-07`/`EC-08`), #4 (`MoneyText` không
  render được số âm có `direction`) và #5 (`.autoDispose` cho `family`) ảnh hưởng
  trực tiếp tới T2/T3/T4/T6/T8/T9. Chốt trước khi implement những task đó.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định lệch
> design (nếu có).

- *(chưa có)*
