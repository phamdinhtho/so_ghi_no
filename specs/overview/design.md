# Design — `overview`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-OVW-01` — Tổng quan số dư](../../docs/business_specs/BF-OVW-01-tong-quan-so-du.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

Nguyên tắc bao trùm cả file này: **lát cắt này không thêm một phép tính tiền nào.**
Mọi con số đã có công thức trong `utils/debt_calc.dart` và đã có test. Việc còn lại
là (a) nói đúng con số 0 đang nói về cái gì, (b) làm số quá hạn không đóng băng theo
ngày, (c) chốt lại bằng test. Mọi giá trị tiền là `int` **đồng** (`BR-01`,
[adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md)) — không `double`,
không `num`, kể cả biến cục bộ.

## data/models

**Không có model mới, không sửa model nào.**

- Không cột DB mới → **không** bump `_version`, **không** thêm nhánh `onUpgrade`.
  Trả lời cả hai để rõ là đã rà, không phải bỏ sót (Rule 6).
- Không `toMap`/`fromMap` nào phải sửa.
- Không `@freezed` mới → không cần chạy `build_runner`.

Lý do: `AC-OVW-01-01`…`-09` là toàn bộ **dẫn xuất** từ `Debt` + `Payment` đã có
(`docs/domain_model.md`, "Giá trị dẫn xuất"). Lưu thêm một tổng vào DB là tạo nguồn
thứ hai cho cùng con số — đúng thứ Rule 2 tồn tại để chặn.

## data/repositories

**Không có repository mới, không sửa repository nào.** `DebtRepository.getAll()` và
`PaymentRepository.getAll()` đã trả đủ dữ liệu.

Đặc biệt **không** thêm:

```dart
// KHÔNG làm những cái này:
Future<int> getTotalReceivable();   // tổng trong SQL = nguồn thứ hai (Rule 2)
Future<int> getOverdueCount();      // "quá hạn" phụ thuộc payments; SQL trên
                                    // riêng bảng debts trả lời SAI mà rất tự tin
Future<int> countDebts();           // đã có getAll(); dữ liệu vài KB
```

`docs/architecture.md` quy tắc 1 nói thẳng vì sao `DebtRepository` **không** có
`getOverdue()`. Lát cắt này giữ nguyên điều đó.

## utils/debt_calc.dart

Dùng lại nguyên, không sửa, không tính lại ở đâu khác:

| Hàm | Dùng cho |
|---|---|
| `DebtCalc.totalReceivable(debts, payments)` | REQ-5. **Đã** loại khoản tất toán và **đã** không để khoản trả dư kéo tổng xuống (chỉ cộng `left > 0`) → `AC-OVW-01-05` / `BR-22` xong ở đây, không cần suy lại |
| `DebtCalc.totalPayable(debts, payments)` | REQ-5 |
| `DebtCalc.netBalance(debts, payments)` | REQ-4. Bù trừ **để hiển thị**, không tất toán khoản đối ứng (`BR-21`) |
| `DebtCalc.isOverdue(debt, payments, today)` | REQ-6. `isBefore(dateOnly(today))` → đến hạn hôm nay chưa quá hạn (`BR-20`); `settled` thoát (`BR-16`); `dueDate == null` thoát (`BR-11`, `EC-07`) |

**Một hàm mới**, thuần cộng dồn một điều kiện đã có:

```dart
/// Số khoản đang quá hạn tính theo [today]. Cùng luật với [isOverdue] — đây chỉ
/// là phép đếm, để phần "cần chú ý" không phải tự lọc trong thân provider.
static int overdueCount(
  Iterable<Debt> debts,
  Iterable<Payment> payments,
  DateTime today,
) {
  var count = 0;
  for (final debt in debts) {
    if (isOverdue(debt, payments, today)) count++;
  }
  return count;
}
```

Vì sao thêm: `ledgerSummaryProvider` hiện làm
`debtList.where((d) => DebtCalc.isOverdue(...)).length` **trong thân provider**.
Con số đó là một giá trị dẫn xuất của trạng thái nợ, nên theo Rule 2 nó thuộc file
này; và ở đây nó có một điểm test riêng thay vì phải đi qua provider mới kiểm được.
`/spec-tasks` ép nó có test riêng — có, T9.

⛔ Ngoài hàm trên, **không** phép tính tiền nào được thêm vào lát cắt này: không
trong SQL, không trong notifier, không trong `build()`.

## providers/app_providers.dart

Ba thay đổi, tất cả plain Riverpod — **không** `@riverpod`, **không**
`riverpod_generator`.

### 1. `currentDateProvider` (mới) — sửa `EC-08`

Decision tree case 5 (state trong bộ nhớ **có logic chuyển trạng thái thật**: một
`Timer` tự đặt lại) → `Notifier` + `NotifierProvider`. `docs/state.md` ghi "Nothing
needs this yet" cho case 5; đây là cái đầu tiên cần.

```dart
/// Hôm nay, theo ngày, như một giá trị *có thể đổi trong lúc app đang mở*.
///
/// `ledgerSummaryProvider` từng gọi `todayDateOnly()` ngay trong thân nó. Thân
/// một `Provider` chỉ chạy lại khi dependency đổi, nên nếu app mở qua nửa đêm mà
/// không có write nào thì số khoản quá hạn đóng băng theo ngày cũ — EC-08. Tách
/// ngày ra thành một provider làm nó (a) đổi được, (b) override được trong test.
class CurrentDateNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());   // Rule 11
    _scheduleMidnight();
    return todayDateOnly();
  }

  /// Đọc lại đồng hồ. Chỉ ghi `state` khi ngày thật sự khác, để không kích một
  /// lượt rebuild vô ích mỗi lần app resume trong cùng một ngày.
  void refresh() {
    final today = todayDateOnly();
    if (today != state) state = today;
    _scheduleMidnight();
  }

  void _scheduleMidnight() { /* Timer tới 00:00:01 hôm sau, rồi refresh() */ }
}

final currentDateProvider = NotifierProvider<CurrentDateNotifier, DateTime>(
  CurrentDateNotifier.new,
);
```

Một `Timer` là chưa đủ: OS có thể treo tiến trình khi app ở nền, nên còn một cú
`refresh()` lúc app resume — xem `app.dart` bên dưới. Hai đường, cùng một hàm.

### 2. `ledgerSummaryProvider` (sửa) — vẫn là `Provider`

**Không** đổi thành `AsyncNotifier`, **không** `SELECT SUM(...)`. Nó vẫn watch hai
`AsyncNotifier` và gọi `DebtCalc` (`docs/state.md` "Derived money values are case 3,
never case 2"; `docs/architecture.md` quy tắc 2). Ba điểm sửa:

```dart
typedef LedgerSummary = ({
  int receivable,
  int payable,
  int net,
  int overdueCount,
  int debtCount,        // (1) MỚI: để phân biệt "sổ chưa có gì" với "đã tất toán"
});

final ledgerSummaryProvider = Provider<AsyncValue<LedgerSummary>>((ref) {
  final debts = ref.watch(debtsProvider);
  final payments = ref.watch(paymentsProvider);
  final today = ref.watch(currentDateProvider);   // (2) không gọi todayDateOnly()

  // Giữ nguyên: phải chờ CẢ HAI nguồn, không thì tổng tính trên payments chưa
  // nạp sẽ ra một con số hợp lý mà sai.
  if (debts.isLoading || payments.isLoading) return const AsyncLoading();
  ...
  return AsyncData((
    receivable: DebtCalc.totalReceivable(debtList, paymentList),
    payable: DebtCalc.totalPayable(debtList, paymentList),
    net: DebtCalc.netBalance(debtList, paymentList),
    overdueCount: DebtCalc.overdueCount(debtList, paymentList, today),  // (3)
    debtCount: debtList.length,
  ));
});
```

`debtCount` là **số lượng**, không phải tiền — nó không đi qua `debt_calc.dart` và
không có phép cộng nào trên số tiền. Nó tồn tại để `overview_state.dart` phân biệt
được `AC-OVW-01-03` với `AC-OVW-01-09` mà widget không phải tự lọc `debtsProvider`.

**Invalidation**: luồng này chỉ đọc, không có mutation nào để rà. Hai cascade bắt
buộc (`docs/state.md`) thuộc luồng ghi và đã đúng ở đó: xoá `Contact` →
`invalidate(debtsProvider) + invalidate(paymentsProvider)`; xoá `Debt` →
`invalidate(paymentsProvider)`. Ghi `Payment` không cần invalidate **chính vì**
`ledgerSummaryProvider` là một `Provider` watch — đây là `AC-OVW-01-08`/REQ-7, và
nó chỉ còn đúng khi không ai thêm notifier cache tổng (REQ-7.1). T11 khoá lại.

### 3. `selectedTabProvider` (mới) — hai đường điều hướng mà `AC-*` gọi tên

Decision tree case 4 (một giá trị UI trong bộ nhớ, set được) → `StateProvider<int>`.
Không persist, reset theo cold start, giống `ledgerFilterProvider`.

```dart
/// Tab đang mở của `_RootShell`. Là provider chứ không phải `setState` vì
/// AC-OVW-01-03 và -09 đòi hai hành động phát ra TỪ màn hình Tổng quan mà đích
/// nằm ở tab khác — một `setState` trong `_RootShellState` không với tới được.
final selectedTabProvider = StateProvider<int>((ref) => 0);
```

Rule 7 nêu tab index là ví dụ của "state UI cục bộ dùng `setState`" — điểm lệch này
là có ý và chỉ vì điều hướng liên màn hình; xem Open Question #5 trong
`requirements.md`. Nếu duyệt phương án khác (đẩy `ContactsScreen` bằng
`Navigator.push`) thì bỏ provider này và bỏ T12.

## features/`overview`/

### `lib/features/overview/overview_state.dart` (mới)

Hàm **thuần**, không Flutter, không provider — phần logic mà bug hiện tại nằm ở:

```dart
/// Bốn sự thật khác nhau mà màn hình Tổng quan phải nói bằng bốn câu khác nhau.
enum OverviewState {
  emptyBook,      // chưa có khoản nợ nào          → AC-OVW-01-03
  allSettled,     // có lịch sử, mọi khoản đã tất toán → AC-OVW-01-09
  netZeroOffset,  // hai chiều còn sống, đang bằng nhau → AC-OVW-01-04
  active,         // net khác 0                    → AC-OVW-01-01 / -02
}

OverviewState classifyOverview({
  required int debtCount,
  required int receivable,
  required int payable,
}) {
  if (debtCount == 0) return OverviewState.emptyBook;
  if (receivable == 0 && payable == 0) return OverviewState.allSettled;
  if (receivable == payable) return OverviewState.netZeroOffset;
  return OverviewState.active;
}
```

Không có phép tính tiền nào ở đây — chỉ so sánh, và `net == 0` ⇔
`receivable == payable` nên không cần trừ. Thứ tự nhánh là phần nghiệp vụ: đảo
`emptyBook` xuống dưới là quay lại đúng cái bug hiện tại.

Vì sao ở `features/overview/` mà không ở `debt_calc.dart`: đây là chọn **câu chữ**
theo trạng thái, không phải tính tiền. Đặt vào `debt_calc.dart` sẽ làm file đó biết
về UI.

### `lib/features/overview/overview_screen.dart` (sửa)

Bố cục **không đổi** (đang đúng theo
[design skill's "Information hierarchy"](../../.claude/skills/so-ghi-no-design/guidelines.md)):
số dư ròng nổi bật nhất → hai tổng thành phần cạnh nhau → phần "cần chú ý". Vẫn
**đúng một** `MoneySize.display` trên màn hình (REQ-4).

| Thay đổi | REQ |
|---|---|
| Bỏ `ref.watch(contactsProvider)` và điều kiện `contacts.valueOrNull?.isEmpty ?? true`. Trạng thái rỗng suy từ `data.debtCount == 0`, tức là **sau** khi `summary` đã có `AsyncData` → "đang tải" không còn bị đọc là "trống" | REQ-1.1 |
| `switch (classifyOverview(...))` chọn một trong bốn nhánh; `_NetBalanceCard` nhận `state` thay vì tự `switch (net)` | REQ-1..4 |
| `_SubtotalCard` truyền `direction: DebtDirection.lend` / `.borrow` cho `MoneyText` thay vì `direction: null` → màu khớp nhãn (và kèm dấu, xem Open Question #4). Giữ `muted: amount == 0` để tổng bằng 0 vẫn hiện nhưng không tranh sự chú ý (AF-01) | REQ-5, REQ-5.1 |
| `_FirstRunEmpty` → `AppEmptyState(..., actionLabel:, onAction:)`: hành động chính ở giữa màn hình | REQ-1 |
| Nhánh `allSettled` thêm một `TextButton` "Xem lịch sử sổ nợ" dưới thẻ số dư | REQ-2 |
| `_OverdueCard` **không đổi** — nó đã là một thẻ tin tốt (icon check + "Không có khoản nào quá hạn"), không phải `AppEmptyState` | REQ-6.2 |

Câu chữ bốn trạng thái — **không có hai cái dùng chung một câu** (`EC-01`/`EC-02`/
`EC-04`, và mục "Empty states" của design skill):

| Trạng thái | Hiển thị |
|---|---|
| `emptyBook` | `AppEmptyState`: "Chưa có khoản nợ nào trong sổ" · "Ghi lại tiền bạn cho người khác nợ và tiền bạn đang nợ — tất cả lưu trên máy này, không gửi đi đâu." · nút **"Ghi khoản nợ đầu tiên"**. Không có con số nào trên màn hình — đặc biệt không `0 đ` |
| `allSettled` | Bố cục thường, cả ba số là `0 đ`. Caption: **"Mọi khoản nợ đều đã tất toán"** + dòng nhỏ "Sổ vẫn giữ lịch sử các khoản đã trả xong." + "Xem lịch sử sổ nợ" |
| `netZeroOffset` | Bố cục thường, net `0 đ`, hai tổng **khác 0 và bằng nhau**. Caption: **"Hai chiều đang bù trừ vừa khít"** + dòng nhỏ "Các khoản của cả hai bên vẫn còn, chỉ là đang bằng nhau." (`BR-21`) |
| `active` | Caption **"Bạn đang được nợ"** / **"Bạn đang nợ"** theo dấu của net |

Chiều nợ hiển thị bằng **ba** thứ, không chỉ màu (Rule 4): caption bằng chữ ở thẻ
net, dấu `+`/`−` do `MoneyText(signed: true)` sinh, và nhãn "Phải thu"/"Phải trả"
trên hai thẻ tổng. Tiền luôn qua `MoneyText`/`formatMoney`, không `toString()`.

Điều hướng: hai `onAction`/`onPressed` trên đều làm đúng một việc —
`ref.read(selectedTabProvider.notifier).state = 1` (tab **Sổ nợ**). Không router
package. Đây là **hai** đường duy nhất; chạm vào một tổng vẫn **chưa** dẫn đi đâu
(Main Flow bước 5 không có `AC-*` — Open Question #1).

### `lib/app.dart` (sửa) — wire-up

`_RootShell` từ `StatefulWidget` → `ConsumerStatefulWidget`:

- `ref.watch(selectedTabProvider)` cho `IndexedStack.index`; `onDestinationSelected`
  ghi vào provider thay vì `setState`. `IndexedStack` giữ nguyên (giữ scroll
  position mỗi tab).
- `AppLifecycleListener(onResume: () => ref.read(currentDateProvider.notifier).refresh())`,
  tạo trong `initState`, `dispose()` trong `dispose()` (Rule 11) — nửa còn lại của
  `EC-08`: `Timer` không đáng tin khi tiến trình bị treo ở nền.

## API Contract

**N/A — offline-only.** App này không có backend, và toàn bộ lát cắt này là dẫn xuất
từ sqflite trên máy. Xem
[adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md), `BR-23`.

## Error Handling

- Luồng **chỉ đọc**: không có method imperative nào, nên không có `try/catch` +
  `AppToast` nào phải thêm. Không `Either`/`Failure`.
- Lỗi đọc DB: `DebtRepository`/`PaymentRepository` để exception propagate →
  `AsyncNotifier.build()` bắt vào `AsyncValue.error` → `ledgerSummaryProvider` chuyển
  tiếp `AsyncError` → `_LoadFailed` render nó. Giữ nguyên, không đổi.
- Trạng thái **lỗi** khác trạng thái **rỗng** khác trạng thái **đang tải**: ba nhánh
  riêng, ba câu chữ riêng. "Không đọc được sổ" không được dùng cho sổ trống, và
  spinner không được dùng cho "bạn chưa nợ ai".
- **Không có thao tác phá huỷ nào** trong lát cắt này → không dialog xác nhận nào
  (`BR-09`, `BR-17` không áp dụng ở đây).
- `Timer` của `CurrentDateNotifier` phải cancel trong `ref.onDispose`;
  `AppLifecycleListener` phải `dispose()`. Bỏ một trong hai là leak, không phải lỗi
  logic — nên không có test nào bắt được, phải rà bằng mắt lúc review.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-OVW-01-01` | REQ-4, REQ-5 | `overview_screen.dart` — `_NetBalanceCard` (một `MoneySize.display`) + hai `_SubtotalCard`; số từ `DebtCalc.totalReceivable`/`totalPayable`/`netBalance` |
| `AC-OVW-01-01`, `-02` | REQ-5.1 | `overview_screen.dart` — `_SubtotalCard` truyền `direction:` cho `MoneyText` để màu khớp nhãn |
| `AC-OVW-01-02` | REQ-4 | `overview_screen.dart` — caption "Bạn đang nợ" bằng chữ + `MoneyText(signed: true)` |
| `AC-OVW-01-03` | REQ-1, REQ-1.1 | `overview_state.dart` — `OverviewState.emptyBook`; `overview_screen.dart` — `AppEmptyState` + nút "Ghi khoản nợ đầu tiên" → `selectedTabProvider` |
| `AC-OVW-01-04` | REQ-3 | `overview_state.dart` — `netZeroOffset`; caption "Hai chiều đang bù trừ vừa khít" |
| `AC-OVW-01-05` | REQ-7.1 | `utils/debt_calc.dart` — `_sumRemaining` chỉ cộng `left > 0` (**đã có + đã có test**, không sửa) |
| `AC-OVW-01-06`, `-07` | REQ-6 | `utils/debt_calc.dart` — `isOverdue` + `overdueCount` mới; `_OverdueCard` |
| `AC-OVW-01-06`, `-07` | REQ-6.1 | `app_providers.dart` — `currentDateProvider` (Timer nửa đêm) + `app.dart` `AppLifecycleListener.onResume` |
| `AC-OVW-01-06`, `-07` | REQ-6.2 | `overview_screen.dart` — `_OverdueCard` nhánh `isClear` (giữ nguyên, khoá bằng test) |
| `AC-OVW-01-08` | REQ-7 | `app_providers.dart` — `ledgerSummaryProvider` là `Provider` watch `debtsProvider`/`paymentsProvider`; notifier reload sau write |
| `AC-OVW-01-08` | REQ-7.1 | `app_providers.dart` — không `AsyncNotifier` tổng, không `SUM(...)`; `debt_calc.dart` là nguồn duy nhất |
| `AC-OVW-01-09` | REQ-2 | `overview_state.dart` — `allSettled` (cần `debtCount` trong `LedgerSummary`); caption riêng + "Xem lịch sử sổ nợ" |
</content>
