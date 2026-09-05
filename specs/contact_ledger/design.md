# Design — `contact_ledger`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-OVW-02`](../../docs/business_specs/BF-OVW-02-so-no-theo-doi-tac.md) — Sổ nợ
> theo đối tác
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

**Mọi giá trị tiền trong lát cắt này là `int`, đơn vị đồng** — trường model, tham
số hàm, trường của record, biến cục bộ. Không `double`, không `num`, không `REAL`
(`BR-01`, [adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md)). Không
một phép tính tiền nào nằm ngoài `lib/utils/debt_calc.dart`.

## File dùng chung — cảnh báo phối hợp

Lát cắt này **đọc** nhưng sẽ phải **sửa thêm (additive)** ba file mà lát cắt khác
cũng đang chạm. Ba chỗ đó phải là phần thêm vào, không sửa hành vi cũ:

| File | Lát cắt này làm gì | Rủi ro |
|---|---|---|
| `lib/utils/debt_calc.dart` | Thêm 2 hàm `static` mới. **Không** sửa hàm nào đang có | Conflict merge thuần văn bản |
| `lib/providers/app_providers.dart` | Thêm 2 `typedef` + 2 `Provider.family` ở cuối mục "Derived summaries" | Conflict merge thuần văn bản |
| `lib/features/contacts/contacts_screen.dart` | **Chỉ một việc**: thêm `onTap` cho `_ContactRow` (`BF-CT-01` đã cố tình để trống `onTap` và ghi chú dành nó cho `BF-OVW-02`) | Chủ file là lát cắt `BF-CT-01` (đã ship) |

`debt_calc.dart` đang là điểm hẹn của nhiều lát cắt cùng lúc: `specs/overview/`
thêm `overdueCount`, `specs/payment_entry/` thêm `remainingAfter`. Ba lát cắt chỉ
**thêm hàm `static`**, không ai sửa hàm cũ — nên conflict (nếu có) là conflict văn
bản ở cuối class, giải bằng cách giữ cả hai. Điều **không** được xảy ra: hai lát
cắt viết hai công thức cho cùng một con số. Hai hàm của lát cắt này (`contactTotals`,
`figures`) đều định nghĩa lại theo các hàm đã có, và T12 ghim
`contactTotals(...).net == contactBalance(...)` đúng để chặn chuyện đó.

## data/models

**Không có model mới, không đổi schema.**

- `Contact`, `Debt`, `Payment` đã đủ. `Debt.principal` và `Payment.amount` đã là
  `int` đồng; `Debt.dueDate` đã là `String?` (`BR-11`: `null` là giá trị hợp lệ,
  màn hình chi tiết phải nói "không có hạn" chứ không để trống).
- **Không bump `_version`, không thêm nhánh `onUpgrade`** — vì không có cột nào
  mới. (Trả lời cả hai phần của câu hỏi, không chỉ một.)
- `toMap`/`fromMap`: không đổi.
- Các cấu trúc dẫn xuất mới (`ContactTotals`, `DebtFigures`, `ContactLedgerView`,
  `DebtDetailView`) là **record + `typedef`**, không phải `@freezed` — chúng là
  giá trị tính ra trong bộ nhớ, không lưu, không `toMap`, giống
  `LedgerSummary` đang có. Vì vậy **không cần `build_runner`** trong lát cắt này.

## data/repositories

**Không thêm, không sửa method nào.**

Và một quyết định cần nói rõ, vì hai method đúng-tên đã tồn tại và rất dễ bị gọi:

⛔ **Không dùng `DebtRepository.getByContact(contactId)` và
`PaymentRepository.getByDebt(debtId)`** trong lát cắt này.

Lý do không phải hiệu năng mà là tính đúng. Gọi chúng nghĩa là phải có một
`AsyncNotifier` mới khoá theo id để giữ kết quả — tức một **cache thứ hai** cho dữ
liệu mà `debtsProvider`/`paymentsProvider` đã giữ. Cache đó không biết khi
`PaymentsNotifier.add` chạy ở nơi khác, nên số dư trên màn hình sẽ đứng yên: đúng
là hỏng REQ-7 / `AC-OVW-02-08`. Cả hai màn hình lọc từ danh sách đã nạp trong bộ
nhớ (`PaymentRepository.getAll` đã ghi rõ vì sao nạp cả bảng: vài KB ở quy mô cá
nhân, và nó tránh N+1 query mỗi dòng).

Một điều lát cắt này **dựa vào** ở repository: `DebtRepository.getAll()` sắp
`date DESC, created_at DESC`, `PaymentRepository.getAll()` cũng vậy. Nhờ đó
provider chỉ cần **phân hoạch ổn định**, không phải sắp lại (REQ-3, REQ-10). Đây
là một phụ thuộc ngầm dễ vỡ im lặng nếu ai đổi `orderBy`, nên phải có test
provider ghim thứ tự (xem `tasks.md`).

## utils/debt_calc.dart

### Hàm đã có, dùng lại nguyên

`paid`, `remaining`, `status`, `isOverdue`, `daysOverdue`, `dateOnly`,
`totalReceivable`, `totalPayable`, `netBalance`, `contactBalance`.

Ba tính chất mà lát cắt này **phụ thuộc** và không được sửa:

- `remaining` **âm khi trả dư**, không kẹp về 0 (`BR-15`) → REQ-6.1.
- `_sumRemaining` chỉ cộng khi `left > 0`, nên khoản đã tất toán và khoản trả dư
  **không** đóng góp vào tổng (`BR-22`) → REQ-6. Đây chính là chỗ REQ-6 và
  REQ-6.1 cùng đúng mà không mâu thuẫn: một hàm cộng tổng bỏ qua khoản đó, một
  hàm khác trả về số âm của riêng khoản đó.
- `isOverdue` trả `false` khi `settled` và so sánh **theo ngày** → REQ-4.1,
  REQ-4.2 (`BR-16`, `BR-20`).

### Hàm dẫn xuất MỚI — hai hàm, cả hai chỉ thêm vào

**1. `contactTotals` — hai tổng thành phần và số dư ròng, cùng một lần**

```dart
/// Hai tổng thành phần và số dư ròng của **một** đối tác.
typedef ContactTotals = ({int receivable, int payable, int net});

static ContactTotals contactTotals(
  int contactId,
  Iterable<Debt> debts,
  Iterable<Payment> payments,
) {
  final theirs = debts.where((d) => d.contactId == contactId);
  final receivable = totalReceivable(theirs, payments);
  final payable = totalPayable(theirs, payments);
  return (receivable: receivable, payable: payable, net: receivable - payable);
}
```

Vì sao cần hàm mới thay vì gọi ba hàm cũ ở provider: quy tắc hai con số
(`BR-21`, REQ-2) buộc **số dư ròng và hai tổng thành phần cùng nằm trên một màn
hình**. Nếu provider tự viết `receivable - payable` thì đó là một phép tính tiền
nằm ngoài `debt_calc.dart` — sai rule 2 — và tệ hơn: nó tạo cơ hội để tiêu đề
lệch với hai dòng ngay bên dưới nó. Trả cả ba từ **một** hàm làm cho
`net == receivable - payable` đúng **theo cấu trúc**, không phải theo kỷ luật.

`contactBalance` **giữ nguyên** (dòng danh sách đối tác đang dùng, và file đó
thuộc lát cắt khác). Ràng buộc "hai màn hình không được ra hai con số khác nhau"
(`BF-OVW-02` mục 9) được ghim bằng một test khẳng định
`contactTotals(...).net == contactBalance(...)` trên cùng dữ liệu, chứ không bằng
một refactor chạm vào code người khác đang sửa.

**2. `figures` — mọi giá trị dẫn xuất của một khoản, một lần đi qua payments**

```dart
/// Mọi giá trị dẫn xuất mà một dòng khoản nợ / một header chi tiết cần.
typedef DebtFigures = ({
  int paid,
  int remaining, // ÂM khi trả dư — không bao giờ kẹp về 0 (BR-15)
  DebtStatus status,
  bool isOverdue,
  int daysOverdue, // 0 khi không quá hạn
});

static DebtFigures figures(
  Debt debt,
  Iterable<Payment> payments,
  DateTime today,
);
```

Hai lý do:

- **Đúng**: một dòng khoản nợ cần 5 giá trị dẫn xuất. Nếu widget nhận `Debt` +
  cả danh sách `payments` thì `build()` phải gọi `DebtCalc` 5 lần — và chỉ cách
  một lần review là có người viết `principal - paid` ngay tại đó. Nhận **một
  record** thì widget không còn gì để tính. `DebtStatusBadge` đã theo đúng nguyên
  tắc này (nó nhận `status`/`isOverdue`/`daysOverdue`, không nhận `Debt`).
- **Nhanh**: `remaining`, `status`, `isOverdue`, `daysOverdue` mỗi hàm tự gọi
  `paid`, nên 5 lần gọi là ~5 lượt đi qua toàn bộ `payments` cho **mỗi** khoản.
  `figures` gọi `paid` một lần rồi suy ra phần còn lại → REQ-3.3 / `EC-04`.

Bắt buộc: `figures` phải **định nghĩa theo các hàm đã có** (hoặc theo đúng cùng
công thức) và cho **cùng câu trả lời**; test phải khẳng định điều đó trên mọi case
biên, nếu không nó chính là "hai chỗ tính cùng một số theo hai cách".

### Cái KHÔNG thêm: hàm trộn khoản nợ và lần trả theo thời gian

`BF-OVW-02` Main Flow bước 4–5 tách hai cấp — sổ liệt kê **khoản nợ**, các lần trả
nằm trong chi tiết khoản — và **không `AC-*` nào** yêu cầu một feed hợp nhất. Nên
lát cắt này không thêm helper nào cho việc đó.

Ghi thêm cho lát cắt sau, nếu feed hợp nhất được chốt (Open Questions #3): nó
**cũng không thuộc `debt_calc.dart`**. Trộn hai danh sách đã nạp theo `date`
(chuỗi `yyyy-MM-dd`, so sánh được như text) là ghép trình bày, không phải tính
tiền — chỗ của nó là một `Provider` dẫn xuất, và `debt_calc.dart` chỉ nên nhận
thêm hàm khi có một **con số** mới cần công thức.

## providers/app_providers.dart

Thêm vào cuối mục "Derived summaries". Cả hai là **`Provider` dẫn xuất** watch các
`AsyncNotifier` đã có — theo decision tree đây là case 3, **không** phải case 2.
Tuyệt đối không thêm `AsyncNotifier` nào query `SUM(...)` hay `getByContact`.

```dart
typedef DebtLine = ({Debt debt, DebtFigures figures});

typedef ContactLedgerView = ({
  Contact contact,
  ContactTotals totals,
  List<DebtLine> outstanding, // status != settled, date DESC
  List<DebtLine> settled,     // status == settled, date DESC
});

/// Sổ của một đối tác. `AsyncData(null)` = đối tác không còn tồn tại (EC-08).
final contactLedgerProvider = Provider.autoDispose
    .family<AsyncValue<ContactLedgerView?>, int>((ref, contactId) { ... });

typedef DebtDetailView = ({
  Debt debt,
  Contact contact,
  DebtFigures figures,
  List<Payment> payments, // date DESC, created_at DESC
});

/// Chi tiết một khoản. `AsyncData(null)` = khoản (hoặc đối tác của nó) không còn.
final debtDetailProvider = Provider.autoDispose
    .family<AsyncValue<DebtDetailView?>, int>((ref, debtId) { ... });
```

Bốn quyết định trong hai provider này:

1. **Chờ đủ cả ba nguồn** (`contactsProvider`, `debtsProvider`,
   `paymentsProvider`) theo đúng khuôn của `ledgerSummaryProvider`:
   `isLoading` → `AsyncLoading`; `hasError` → `AsyncError` (kiểm cả ba). Một số dư
   tính khi `paymentsProvider` chưa nạp **không lỗi** — nó ra một con số hợp lý và
   sai, hiện mọi khoản như chưa trả đồng nào (REQ-1.2).
2. **`AsyncData(null)` cho "không còn tồn tại", không phải `AsyncError`.** Nhờ đó
   màn hình phân biệt được "đã bị xoá" (rời màn hình) với "đọc lỗi" (hiện lỗi), và
   REQ-9.1 đúng miễn phí: `AsyncLoading`/`AsyncError` không bao giờ bị hiểu thành
   đã xoá.
3. **Phân hoạch, không sắp lại.** `status == DebtStatus.settled` → nhóm `settled`,
   còn lại → `outstanding`. `debtsProvider` đã theo `date DESC, created_at DESC`
   nên thứ tự trong mỗi nhóm tự đúng (REQ-3). `outstanding` theo định nghĩa có
   `remaining > 0` (vì `status == settled ⟺ remaining <= 0`) — đó là điều làm cho
   việc render dòng ở phần dưới an toàn.
4. **`.autoDispose`** cho cả hai. `docs/state.md` nói đừng thêm mặc định, và điều
   đó đúng cho 4 notifier toàn cục; nhưng một `family` khoá theo id thì tích luỹ
   **một entry cho mỗi đối tác / mỗi khoản từng mở** trong phiên, và mỗi entry còn
   sống sẽ tính lại mỗi lần có ai ghi một lần trả. Đây là "expensive **và** đúng
   phạm vi một màn hình" — đúng ngoại lệ mà `state.md` mô tả. Xin xác nhận:
   Open Questions #5.

`today` lấy bằng `todayDateOnly()` **bên trong** provider, giống
`ledgerSummaryProvider` — kèm hệ quả đã biết: app mở qua nửa đêm giữ "hôm nay" cũ
tới khi có gì đó invalidate (Open Questions #6).

**`ref.invalidate`: không cần chỗ nào trong lát cắt này.** Luồng chỉ đọc, không có
mutation. Hai cascade mà `docs/state.md` bắt rà đã được xử lý sẵn ở
`ContactsNotifier.delete` (invalidate `debtsProvider` + `paymentsProvider`) và
`DebtsNotifier.delete` (invalidate `paymentsProvider`); vì hai provider mới chỉ
`watch` các notifier đó, chúng nhận thay đổi tự động — đó cũng chính là cơ chế làm
REQ-7 / `AC-OVW-02-08` đúng mà không cần một dòng invalidate nào.

## features/`contact_ledger`/

```
lib/features/contact_ledger/
  contact_ledger_screen.dart          (mới) — sổ của một đối tác
  debt_detail_screen.dart             (mới) — chi tiết một khoản nợ
  widgets/contact_balance_header.dart (mới) — số dư ròng + câu chữ + hai tổng
  widgets/debt_line_row.dart          (mới) — một dòng khoản nợ
  widgets/debt_amount_summary.dart    (mới) — gốc / đã trả / còn lại
  widgets/payment_row.dart            (mới) — một lần trả
```

Không widget nào vào `core/widgets/` — cả 4 chỉ dùng trong lát cắt này. Dùng lại
từ `core/widgets/`: `MoneyText`, `DebtStatusBadge`, `ContactAvatar`,
`AppEmptyState`. Màu/type qua `context.colors` / `context.text`, spacing qua
`AppSpacing` — không `Color()`/`TextStyle` literal.

### `ContactLedgerScreen({required int contactId})`

`ConsumerStatefulWidget` (cần một field `_leaving` để không hẹn hai lần `pop`).
Nhận **`contactId`**, không nhận object `Contact` (REQ-13) — giữ object là giữ một
bản chụp sẽ cũ ngay khi tên đối tác được sửa ở nơi khác.

- AppBar `title`: `Text(contact.name, maxLines: 1, overflow: ellipsis)` — nêu tên
  đúng một chỗ, và ellipsis đặt tay chứ không tin mặc định của AppBar (REQ-8).
- Body: `ref.watch(contactLedgerProvider(contactId)).when(...)`
  - `loading` → `CircularProgressIndicator` (không phải trạng thái rỗng —
    "đang tải" và "không có gì" là hai chuyện khác nhau).
  - `error` → `AppEmptyState(icon: Icons.error_outline, title: 'Không đọc được sổ
    của người này', message: '$error')` — cùng khuôn `contacts_screen.dart`.
  - `data == null` → xem "Rời màn hình" dưới.
  - `data` có khoản nợ → `ContactBalanceHeader` + danh sách hai nhóm.
  - `data` không có khoản nợ nào → `AppEmptyState` của REQ-11.
- Danh sách: **một** `ListView.builder` trên một list phẳng đã ghép sẵn
  (`header-nhóm` / `dòng-khoản`), để dòng dựng lazy và các tổng không bị tính lại
  theo dòng (REQ-3.3). Việc ghép list này là xếp phần tử, không phải tính tiền.
- Header nhóm: `Còn nợ · {n} khoản` rồi `Đã tất toán · {n} khoản`. Không toggle,
  không ẩn nhóm thứ hai — `AF-02` tồn tại chính vì khoản đã tất toán là bằng
  chứng "tôi đã trả rồi".

**Rời màn hình khi đối tác không còn (REQ-9, `EC-08`).** Hai đường, cần cả hai:

- `ref.listen(contactLedgerProvider(contactId), ...)` trong `build` — bắt trường
  hợp bị xoá **trong lúc** màn hình đang mở.
- Nhánh `data == null` của `.when` — bắt trường hợp **đã** null ở frame đầu
  (`ref.listen` không phát cho giá trị đầu tiên).

Cả hai gọi cùng một hàm: nếu `_leaving` thì thôi; đặt `_leaving = true`, rồi
`WidgetsBinding.instance.addPostFrameCallback` → `if (!mounted) return;` →
`if (Navigator.of(context).canPop()) Navigator.of(context).pop();`. Không
`Navigator.pop` trong `build`. Frame duy nhất trước khi pop render một
`AppEmptyState` trung tính ("Đối tác không còn trong sổ") — **không** render số dư
(REQ-9). Chỉ nhánh `AsyncData(null)` mới rời màn hình; `AsyncLoading`/`AsyncError`
thì không (REQ-9.1).

`DebtDetailScreen` dùng đúng cơ chế này cho khoản nợ bị xoá ở nơi khác
(`BF-DEBT-02` sẽ xoá từ chính màn hình đó).

### `ContactBalanceHeader`

Nhận `ContactTotals` + `ContactAvatar` + số khoản đã tất toán. Không nhận
`payments`, không tính gì.

- Số dư ròng: `MoneyText(amount: totals.net, signed: true, size: MoneySize.display)`
  — **một** `display` duy nhất trên màn hình. `signed: true` (không truyền
  `direction`) vì đây là số bù trừ, dấu tự mang chiều.
- Câu chữ ngay trên số dư, bốn nhánh:

| Điều kiện | Câu chữ |
|---|---|
| `net > 0` | `Bạn đang được nợ` |
| `net < 0` | `Bạn đang nợ` |
| `net == 0` và (`receivable > 0` \|\| `payable > 0`) | `Hai chiều đang bù trừ vừa khít` |
| `net == 0` và cả hai tổng bằng 0 (mọi khoản đã tất toán) | `Đã tất toán toàn bộ — không ai còn nợ ai` |

Hai chuỗi đầu và chuỗi thứ ba **giống nguyên văn** `overview_screen.dart`, có chủ
ý: hai màn hình nói cùng một chuyện thì phải nói cùng một câu. Chuỗi thứ tư là
mới — `overview_screen` hiện chưa phân biệt được nó, và đó là một "Known gap" đã
ghi của `BF-OVW-01`, không phải việc của lát cắt này.

- Hai tổng thành phần (REQ-2): render **khi và chỉ khi**
  `receivable > 0 && payable > 0`. Hai card cạnh nhau, nhãn `Phải thu` /
  `Phải trả`, số bằng `MoneyText(amount: ..., direction: lend|borrow,
  size: MoneySize.large)`. Với `net == 0` thì điều kiện này đúng cho đúng trường
  hợp `EC-02`: người dùng thấy `0 đ` **kèm** hai con số còn sống, nên không đọc
  thành "sạch nợ" (REQ-2.1).
- Dưới câu chữ nhánh 4: `{n} khoản đã tất toán vẫn còn trong sổ` (REQ-12).

### `DebtLineRow`

Nhận `DebtLine` (tức `Debt` + `DebtFigures` đã tính) + `VoidCallback onTap`.
Không nhận `payments`. Bố cục theo khuôn "amount row" của design skill: identity →
context → amount → chevron.

- Leading: icon chiều — `Icons.call_made` (`lend`) / `Icons.call_received`
  (`borrow`), có `semanticLabel` `'phải thu'` / `'phải trả'`.
- Giữa: `formatDisplayDate(debt.date)`, ghi chú (1 dòng, ellipsis), hạn trả
  `dd/MM` qua `formatDisplayDateShort` khi `dueDate != null` — khi `null` thì
  **không render gì**, không dấu gạch.
- Badge: `DebtStatusBadge(status:, isOverdue:, daysOverdue:)` từ `figures`. Widget
  này đã tự ưu tiên *quá hạn* trên *trả một phần* (`BR-19`) → REQ-4 không cần
  logic mới, chỉ cần **truyền đúng** `isOverdue`.
- Số tiền — hai nhánh, và đây là chỗ dễ sai nhất của cả lát cắt:

| Nhóm | Render | Vì sao |
|---|---|---|
| Còn nợ (`remaining > 0`) | `MoneyText(amount: figures.remaining, direction: debt.direction, size: MoneySize.medium)` | Dấu suy từ chiều + màu + icon + nhãn badge = bốn cách mã hoá (REQ-3.1, REQ-3.2) |
| Đã tất toán (`remaining <= 0`) | `MoneyText(amount: figures.remaining, direction: debt.direction, muted: true, size: MoneySize.medium)` | Vẫn truyền `direction` — xem ghi chú dưới |

> ✅ **Sửa 2026-08-22 — đoạn này từng nói ngược.** Bản đầu của design cảnh báo
> rằng `MoneyText` làm `amount.abs()` rồi lấy dấu từ `direction`, nên
> `MoneyText(amount: -200000, direction: lend)` ra `+200.000 đ`, trái
> `AC-OVW-02-07` — và nó chọn cách **tránh**: bỏ `direction` ở nhánh đã tất
> toán, cộng một lớp `Semantics` bọc ngoài để chữa `semanticsLabel` bị suy sai.
>
> Bug đó **đã được sửa tại gốc** trong `money_text.dart`: widget giờ tính
> `_signedValue = chiều × số tiền` và suy **cả** dấu, màu lẫn `semanticsLabel`
> từ đó. Nên cách tránh không còn cần thiết, và lớp `Semantics` bọc ngoài cũng
> vậy — nó chỉ tồn tại để chữa một bug không còn.
>
> Ghi lại nguyên văn lý do thay vì xoá trắng, vì đây là loại lệch tài liệu
> nguy hiểm nhất: một spec dạy lát cắt sau "tránh" một thứ đã lành sẽ được tuân
> theo, và chỗ tránh đó không có gì báo là vô nghĩa.
>
> **Vẫn đúng**: `PaymentRow` và dòng *Đã trả* thì **có** bọc `Semantics`, nhưng
> vì lý do khác — một lần trả **không có chiều riêng**, nên nó cố tình truyền
> `direction: null`, và khi đó `MoneyText` suy nhãn từ dấu, đọc thành "phải thu".

### `DebtDetailScreen({required int debtId})`

`ConsumerStatefulWidget`, `ref.watch(debtDetailProvider(debtId))`, cùng cơ chế rời
màn hình ở trên. Push từ `DebtLineRow.onTap`:
`Navigator.push(MaterialPageRoute(builder: (_) => DebtDetailScreen(debtId: line.debt.id)))`.

Nội dung (REQ-5):

- AppBar: `Chi tiết khoản nợ`; dưới header ghi tên đối tác (1 dòng, ellipsis).
- `DebtAmountSummary`: ba dòng
  - **Gốc** — `MoneyText(amount: debt.principal, direction: debt.direction, size: large)`
  - **Đã trả** — `MoneyText(amount: figures.paid, muted: true, size: large)` (số
    lịch sử, trung tính)
  - **Còn lại** — dòng chính, `MoneySize.display`, ba nhánh:

| `remaining` | Render | REQ |
|---|---|---|
| `> 0` | `MoneyText(amount: remaining, direction: debt.direction, size: display)` | REQ-5 |
| `== 0` | `MoneyText(amount: 0, muted: true, size: display)` + badge *đã tất toán* | REQ-5 |
| `< 0` | `MoneyText(amount: remaining, muted: true, size: display)` → `−200.000 đ` + khối ghi chú *trả dư* | REQ-6.1 |

  Khối ghi chú *trả dư* nói thẳng cái mà `EC-05` yêu cầu phải nhất quán: tiêu đề
  `Đã trả dư`, nội dung `Số còn lại là số âm, và số dư của {tên} không tính khoản
  này.` — một câu, hai sự thật, người dùng không phải tự nối. Không tính
  `-remaining` ở `build()`: `formatMoney` đã tự in dấu U+2212 nên không cần đảo
  dấu ở đâu cả.
- `DebtStatusBadge` từ `figures` — *quá hạn* thắng ở đây y như ở dòng danh sách.
- Ngày phát sinh: `formatDisplayDate(debt.date)`. Hạn trả:
  `formatDisplayDate(dueDate)` khi có, **`Không có hạn`** khi `null` (`BR-11` —
  không có hạn là giá trị hợp lệ và phổ biến, phải nói ra chứ không để trống).
- Ghi chú: hiện khi có, không render dòng trống khi `null`.
- Danh sách lần trả (REQ-10): `ListView`/`Column` các `PaymentRow`, thứ tự
  `date DESC` lấy sẵn từ `DebtDetailView.payments`. Header `Các lần trả · {n}
  lần`.

### `PaymentRow`

Nhận `Payment`. Trái: `formatDisplayDate(payment.date)` + ghi chú (ellipsis).
Phải: `MoneyText(amount: payment.amount, muted: true)`, bọc `Semantics` như trên.

Vì sao lần trả render **trung tính, không có dấu và không có chiều**: một lần trả
không có chiều riêng, nó thừa chiều của khoản cha (`docs/domain_model.md`). Nếu
render `+300.000 đ` theo chiều `lend` thì nó đọc như một khoản phải thu **mới**,
trong khi thực tế nó **giảm** khoản phải thu. Số trung tính cạnh nhãn *trả ngày
…* là cách duy nhất không nói sai điều gì.

### Điều hướng — ba chỗ, cả ba bằng `Navigator.push(MaterialPageRoute(...))`

Không router package, không tab mới trong `_RootShell`.

1. **Đường vào (REQ-13)** — `lib/features/contacts/contacts_screen.dart`, một
   việc duy nhất: thêm `onTap` cho `_ContactRow` và đẩy
   `ContactLedgerScreen(contactId: contact.id)`. `BF-CT-01` đã dành sẵn `onTap`
   (nó dùng `onLongPress` cho menu sửa/xoá kèm ghi chú "tapping a row opens that
   person's ledger (BF-OVW-02)"), nên đây là điền vào một chỗ trống có chủ ý, không
   phải thay đổi hành vi. Một task riêng, đánh dấu rõ (T14).
2. **Sổ → chi tiết khoản** — `DebtLineRow.onTap` trong
   `contact_ledger_screen.dart`.

3. **Sổ → form ghi nợ cho chính người này (REQ-14, `AF-03`)** — thêm
   2026-09-05, sau khi `BF-DEBT-01` đã ship. `FloatingActionButton.extended`
   (*Ghi nợ*, tooltip *Ghi khoản nợ cho người này*) và `actionLabel`/`onAction`
   của `AppEmptyState` REQ-11 cùng gọi `_recordDebt()`, đẩy
   `DebtEntryScreen(initial: (contactId: widget.contactId, principal: null,
   date: null, dueDate: null, note: null))`. Không có gì mới ở tầng nào khác:
   `DebtDraft` đã tồn tại cho `AF-02` của `BF-DEBT-02`, và form tự resolve
   `contactId` trên danh sách sống (nên đối tác vừa bị xoá được form báo, không
   phải màn này). FAB ẩn khi chưa có `contact` và khi `settleSelectionMode` —
   cùng luật với `contacts_screen.dart`. Danh sách thêm `AppSpacing.fabClearance`
   ở đáy.

   *Lịch sử*: lát cắt 2026-08-22 **cố tình** để trống chỗ này ("một nút không làm
   gì tệ hơn không có nút", Open Questions #2) vì `BF-DEBT-01` chưa land. Khoảng
   trống đó giữ `BF-OVW-02` ở `🟡` hai tuần dù 18/18 task xong — review
   2026-08-29 (`F-001`) chỉ ra listing đã hứa "theo từng người" trong lúc đó.
   Nửa "ghi lần trả" của `AC-OVW-02-08` không cần việc gì: `DebtDetailScreen` có
   *Ghi lần trả* từ khi `BF-PAY-01` ship.

### Trạng thái rỗng — bốn loại, bốn câu chữ, không được trùng

| # | Trường hợp | Ở đâu | Câu chữ |
|---|---|---|---|
| 0 | Sổ trống toàn cục (**không** thuộc lát cắt này) | `contacts_screen.dart` | `Chưa có ai trong sổ` / `Thêm người đầu tiên để bắt đầu ghi nợ.` |
| 1 | Đối tác chưa có khoản nợ nào (REQ-11, `EC-01`) | `ContactLedgerScreen` | `Chưa có khoản nợ nào với {tên}` / `Ghi khoản nợ đầu tiên cho {tên} để bắt đầu theo dõi.` |
| 2 | Mọi khoản đã tất toán (REQ-12, `EC-03`) | `ContactBalanceHeader` — **không** phải `AppEmptyState`, vì danh sách không rỗng | `Đã tất toán toàn bộ — không ai còn nợ ai` / `{n} khoản đã tất toán vẫn còn trong sổ` |
| 3 | Khoản nợ chưa có lần trả nào (REQ-10.1) | `DebtDetailScreen` | `Chưa có lần trả nào` / `Khoản này chưa được trả đồng nào.` |

Loại 2 **cố tình không phải** một trạng thái rỗng: số dư là 0 nhưng lịch sử còn
đó, và ẩn nó đi để hiện một ô rỗng là xoá đúng thứ có giá trị nhất (`AF-02`). Bốn
chuỗi tiêu đề phải khác nhau từng đôi một — có test khẳng định (T13), vì dùng lại
câu chữ giữa các trường hợp này là **defect**, không phải chuyện văn phong: câu
"chưa có gì" đặt vào chỗ "đã tất toán xong" đọc thành mất dữ liệu.

## API Contract

**N/A — offline-only.** App này không có backend, và lát cắt này không cần một
byte nào rời khỏi máy. Xem
[adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md).

## Error Handling

- **Không có method imperative nào trong lát cắt này.** Luồng chỉ đọc
  (`BF-OVW-02` mục 7): không `add`/`edit`/`delete`, nên **không cần** `try/catch` +
  `AppToast` ở đây. Không `Either`, không `Failure`.
- Repository throw `DatabaseException` → `AsyncNotifier.build()` tự bắt vào
  `AsyncValue.error` → hai `Provider` mới chuyển tiếp thành `AsyncError` (kiểm cả
  ba nguồn) → screen render nhánh `error` bằng `AppEmptyState(icon:
  Icons.error_outline, ...)`. Không nuốt lỗi thành trạng thái rỗng: "đọc không
  được" và "không có gì" là hai câu trả lời khác nhau.
- **Thao tác phá huỷ: không có trong lát cắt này.** Khi `BF-DEBT-02` thêm xoá
  khoản nợ / xoá lần trả từ `DebtDetailScreen`, xác nhận phải nêu **cái gì và bao
  nhiêu** (`BR-09`, `BR-17`) — số khoản, số tiền còn lại, và với đối tác có nợ hai
  chiều thì **cả hai** con số, vì một số dư ròng 0 có thể đang che hai khoản 5
  triệu còn sống (`BR-21`). Cơ chế rời màn hình ở REQ-9 đã lo phần "sau khi xoá
  thì đi đâu".
- `if (!context.mounted) return;` / `if (!mounted) return;` sau mọi `await` và
  trong mọi `addPostFrameCallback` trước khi dùng `BuildContext`.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-OVW-02-01` | REQ-1, REQ-1.1 | `debt_calc.dart` — `contactTotals(...).net`; `contact_balance_header.dart` — `MoneyText(signed: true, display)` + câu chữ |
| `AC-OVW-02-01` | REQ-1.2 | `app_providers.dart` — `contactLedgerProvider` chờ đủ 3 nguồn trước khi trả `AsyncData` |
| `AC-OVW-02-01` | REQ-3, REQ-3.1 | `contactLedgerProvider` — phân hoạch `outstanding`/`settled`; `contact_ledger_screen.dart` — hai nhóm; `debt_line_row.dart` — chiều + còn lại + badge |
| `AC-OVW-02-01` | REQ-13 | `contacts_screen.dart` — `_ContactRow.onTap` → `Navigator.push(ContactLedgerScreen(contactId:))` |
| `AC-OVW-02-02` | REQ-2, REQ-3.2 | `debt_calc.dart` — `contactTotals` trả cả `receivable` và `payable`; `contact_balance_header.dart` — hai card `Phải thu`/`Phải trả`; `debt_line_row.dart` — icon chiều + dấu |
| `AC-OVW-02-03` | REQ-2.1 | `contact_balance_header.dart` — nhánh câu chữ `Hai chiều đang bù trừ vừa khít` + hai tổng vẫn render khi `net == 0` |
| `AC-OVW-02-04` | REQ-11 | `contact_ledger_screen.dart` — `AppEmptyState` loại 1, câu chữ nêu tên đối tác |
| `AC-OVW-02-05` | REQ-3, REQ-12 | `contactLedgerProvider.settled` không bị ẩn; `contact_balance_header.dart` — nhánh câu chữ `Đã tất toán toàn bộ…` |
| `AC-OVW-02-06` | REQ-4, REQ-4.1, REQ-4.2 | `DebtCalc.figures` — `isOverdue`/`daysOverdue`; `debt_line_row.dart` → `DebtStatusBadge` (đã ưu tiên *quá hạn*) |
| `AC-OVW-02-07` | REQ-6 | `DebtCalc.contactTotals` qua `_sumRemaining` (`left > 0`) — khoản trả dư không vào tổng nào |
| `AC-OVW-02-07` | REQ-6.1 | `debt_amount_summary.dart` — nhánh `remaining < 0`: `MoneyText(muted)` ra `−200.000 đ` + khối ghi chú *Đã trả dư* |
| `AC-OVW-02-08` (nửa "cập nhật ngay") | REQ-7 | Hai `Provider` dẫn xuất watch `debtsProvider`/`paymentsProvider` — không cache thứ hai, không `getByContact` |
| `AC-OVW-02-09` | REQ-5, REQ-10 | `debtDetailProvider.payments`; `debt_detail_screen.dart` + `payment_row.dart` — ngày + số tiền từng lần |
| `AC-OVW-02-09`, `AC-OVW-02-04` | REQ-10.1 | `debt_detail_screen.dart` — trạng thái rỗng loại 3, câu chữ riêng |
| ⚠️ `EC-04` (chưa có `AC-*`) | REQ-3.3 | `DebtCalc.figures` (một lượt qua `payments`) + `ListView.builder` trên list phẳng |
| ⚠️ `EC-07` (chưa có `AC-*`) | REQ-8 | `contact_ledger_screen.dart` — AppBar title `maxLines: 1` + ellipsis; số dư ở dòng riêng nên không bị đẩy |
| ⚠️ `EC-08` (chưa có `AC-*`) | REQ-9, REQ-9.1 | `contactLedgerProvider`/`debtDetailProvider` trả `AsyncData(null)`; screen `ref.listen` + nhánh `data == null` → `pop` sau frame, không pop khi loading/error |

Ba dòng `EC-*` cuối bảng là các `REQ` không trace được về `AC-*` nào — đề nghị bổ
sung `AC-OVW-02-10` cho `EC-08` (requirements.md, Open Questions #1). Chúng vẫn
được thiết kế đầy đủ ở đây vì `BF-OVW-02` mục 6 yêu cầu hành vi đó; chỉ là tầng
nghiệm thu còn thiếu mã.
