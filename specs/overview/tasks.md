# Tasks — `overview`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-OVW-01` — Tổng quan số dư](../../docs/business_specs/BF-OVW-01-tong-quan-so-du.md)
>
> Thứ tự cố định: data/models → data/db → data/repositories → utils → providers →
> features → test → wire-up. **Không có task `data/models`, `data/db`,
> `data/repositories`**: lát cắt này thuần đọc, không cột mới, không migration, không
> `@freezed` mới → cũng **không cần** `build_runner`.
>
> `AC-OVW-01-02`, `-05`, `-06`, `-07`, `-08` **đã** được code hiện có đáp ứng (xem
> bảng audit trong [requirements.md](requirements.md)) — task dưới đây chỉ lấp phần
> thiếu và khoá phần đã đúng lại bằng test.

- [ ] T1: Thêm `DebtCalc.overdueCount(debts, payments, today)` — đếm theo đúng luật `isOverdue`, không lặp lại điều kiện | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-6
- [ ] T2: Thêm `CurrentDateNotifier` + `currentDateProvider` — `todayDateOnly()` với `Timer` tự đặt lại ở nửa đêm, `refresh()` public, `_timer?.cancel()` trong `ref.onDispose` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-6.1
- [ ] T3: Sửa `ledgerSummaryProvider` — `ref.watch(currentDateProvider)` thay cho `todayDateOnly()`, dùng `DebtCalc.overdueCount`, thêm `debtCount` vào `LedgerSummary`; **vẫn là `Provider`**, không `AsyncNotifier`, không `SUM(...)` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-6.1, REQ-7.1
- [ ] T4: Thêm `selectedTabProvider` (`StateProvider<int>`, không persist) cho hai đường điều hướng mà `AC-OVW-01-03`/`-09` gọi tên | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-1, REQ-2
- [ ] T5: Thêm `OverviewState` + `classifyOverview({debtCount, receivable, payable})` — hàm thuần, 4 nhánh, không phép tính tiền | layer: features | files: `lib/features/overview/overview_state.dart` (mới) | → REQ-1, REQ-2, REQ-3, REQ-4
- [ ] T6: Rewire `OverviewScreen` theo `classifyOverview` — bỏ `ref.watch(contactsProvider)` và điều kiện `?? true`, 4 nhánh 4 câu chữ khác nhau (sổ chưa có gì / đã tất toán / bù trừ / thường), giữ đúng một `MoneySize.display` | layer: features | files: `lib/features/overview/overview_screen.dart` | → REQ-1, REQ-1.1, REQ-2, REQ-3, REQ-4
- [ ] T7: Sửa màu hai thẻ tổng — `_SubtotalCard` truyền `direction: lend/borrow` cho `MoneyText` để màu khớp nhãn; giữ `muted` khi tổng bằng 0 và **không ẩn** tổng bằng 0 (AF-01) | layer: features | files: `lib/features/overview/overview_screen.dart` | → REQ-5, REQ-5.1
- [ ] T8: Thêm hai hành động điều hướng — nút "Ghi khoản nợ đầu tiên" giữa trạng thái sổ trống, và "Xem lịch sử sổ nợ" ở nhánh đã tất toán; cả hai set `selectedTabProvider` sang tab Sổ nợ | layer: features | files: `lib/features/overview/overview_screen.dart` | → REQ-1, REQ-2
- [ ] T9: Unit test `DebtCalc.overdueCount` — biên bắt buộc: trả một phần, trả **đúng bằng** số còn lại, **trả dư**, khoản 0 đồng, `dueDate` null, đến hạn **hôm nay** (chưa quá hạn), đến hạn **hôm qua** (quá hạn), và **cả hai chiều** `lend`/`borrow`; mô tả test nêu mã `BR-*` | files: `test/utils/debt_calc_overdue_count_test.dart` (mới) | → REQ-6
- [ ] T10: Unit test `classifyOverview` — 4 trạng thái + biên: sổ có đối tác nhưng `debtCount == 0`, mọi khoản tất toán (có cả khoản trả dư), bù trừ vừa khít 5tr/5tr, sổ một chiều (`payable == 0`) | files: `test/features/overview/overview_state_test.dart` (mới) | → REQ-1, REQ-2, REQ-3, REQ-4
- [ ] T11: Test `ledgerSummaryProvider` bằng `ProviderContainer` + mocktail repo — (a) tổng đổi ngay sau khi ghi thêm một khoản phải thu 500.000 mà không restart, (b) khoản trả dư không kéo tổng phải thu xuống, (c) override `currentDateProvider` sang ngày hôm sau làm `overdueCount` tăng **mà không có thao tác ghi nào** (EC-08) | files: `test/providers/ledger_summary_test.dart` (mới) | → REQ-6.1, REQ-7, REQ-7.1
- [ ] T12: Widget test `OverviewScreen` — 4 trạng thái ra 4 câu chữ khác nhau (assert cả việc **không** dùng chung câu), sổ trống không hiện `0 đ`, đúng một `MoneySize.display`, `overdueCount == 0` hiện thẻ tin tốt chứ không phải `AppEmptyState`, và 1 ca dark mode với `AppTheme.dark` | files: `test/features/overview/overview_screen_test.dart` (mới) | → REQ-1, REQ-2, REQ-3, REQ-4, REQ-5, REQ-6.2
- [ ] T13: Wire-up `_RootShell` — `ConsumerStatefulWidget`, `IndexedStack.index` từ `selectedTabProvider`, và `AppLifecycleListener(onResume:)` gọi `currentDateProvider.notifier.refresh()`; dispose listener trong `dispose()` | layer: features (wire-up) | files: `lib/app.dart` | → REQ-1, REQ-2, REQ-6.1
- [ ] T14: `dart analyze` + `flutter test` pass (không có `@freezed` mới/sửa nên **không** cần `build_runner`); rà bằng mắt: `Timer` được cancel trong `ref.onDispose`, `AppLifecycleListener` được dispose

Ghi chú cho `/spec-implement`:

- Test tiền dùng `money()` / `plusMoney()` / `minusMoney()` từ
  `test/support/money_chars.dart` — `formatMoney` sinh U+00A0 và U+2212, viết tay là
  bẫy diff vô hình (xem [docs/testing.md](../../docs/testing.md)).
- T9 là task test bắt buộc cho `utils/debt_calc.dart`. Widget test (T12) **không**
  thay được nó: một widget test xanh vẫn có thể đang hiển thị rất đẹp một con số sai.
- T3 đổi `LedgerSummary` (thêm field): chỉ có **một** chỗ construct nó, nhưng
  `overview_screen.dart` đọc record này — làm T3 rồi T6 liền nhau để không để repo ở
  trạng thái không compile.
- Không sửa `docs/feature-status.md` trước task cuối; khi sửa thì `BF-OVW-01` chỉ được
  lên `✅` nếu Open Question #1 (Main Flow bước 5) đã được quyết — nếu chưa, để `🟡`
  và ghi rõ còn thiếu đường điều hướng đó.

## Session Log

- *(chưa có)*
</content>
