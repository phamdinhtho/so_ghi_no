# Design — `collapse_settled`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-OVW-05`](../../docs/business_specs/BF-OVW-05-thu-gon-thu-da-xong.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

Lát cắt này **chỉ đổi hiển thị**. Nó không ghi gì, không tính số tiền nào mới — nó
chỉ **phân nhóm** những dòng đã có. Nhưng phân nhóm dựa trên một câu hỏi về trạng
thái nợ ("đã xong chưa?"), và câu hỏi đó thuộc `debt_calc`, không thuộc màn hình.

## data/models

**Không có model mới, không đổi schema, không bump `_version`.** Mọi thứ cần đã có:
`Debt`, `Payment`, và trạng thái dẫn xuất từ `DebtCalc`. Không có giá trị tiền mới
nào — mọi số tiền vẫn là `int` đồng như cũ (`BR-01`).

## data/repositories

**Không có gì.** Không đọc thêm, không ghi.

## utils/debt_calc.dart

Dùng lại: `remaining`, `status`, `figures`.

**Hai hàm thuần mới**, cả hai đều phải có test riêng:

```dart
/// `BR-48` — a debt that is finished and can be folded away: settled **and not
/// overpaid**. Exactly `remaining == 0`.
///
/// Not `status == settled`: that is also true for an overpaid debt, whose
/// negative remaining is money still hanging between two people (`BR-15`) and
/// must stay in plain sight.
static bool isDone(Debt debt, Iterable<Payment> payments) =>
    remaining(debt, payments) == 0;

/// `BR-48` — a contact whose book can be folded away: **at least one** debt,
/// and every one of them, in **both** directions, [isDone].
///
/// Pass that contact's debts only. Decided debt by debt, **never** from the net
/// balance: two live debts cancelling to zero (`OverviewState.nettedToZero`) are
/// not a settled contact (`REQ-2.2`, `AC-OVW-05-11`).
static bool isContactDone(
  Iterable<Debt> theirDebts,
  Iterable<Payment> payments,
);
```

`remaining == 0` là chính xác vì `principal` luôn dương (`BR-02`): số còn lại bằng 0
nghĩa là đã trả **đúng bằng** gốc — không phải "chưa trả gì".

⛔ **Hai cách viết sai mà test phải bắt**, vì cả hai đều có sẵn trong code để bắt chước:

| Viết sai | Vì sao nhìn có vẻ đúng | Hậu quả |
|---|---|---|
| `status == DebtStatus.settled` | Là cách `contactLedgerProvider` đang chia hai nhóm | Gom luôn khoản **trả dư** (`REQ-1.2`) |
| `totals.net == 0` / `OverviewState.allSettled` | Là cách `_ContactRow` đang quyết nhãn "sạch nợ" | Gom luôn người **chưa có khoản** (`REQ-2.1`) và người **bù trừ về 0** (`REQ-2.2`) |

## providers/app_providers.dart

### Sổ nợ — `ledgerRowsProvider`

Thêm một trường vào `LedgerView`:

```dart
typedef LedgerView = ({
  List<LedgerRow> rows,         // phần chính
  List<LedgerRow> settledRows,  // MỚI — nhóm thu gọn; rỗng khi đang tìm kiếm
  int total,                    // không đổi
  bool filtering,               // không đổi — REQ-10.1
});
```

Trong vòng lặp dựng dòng, sau khi một đối tác đã qua tìm kiếm và bộ lọc:

- ô tìm kiếm **trống** và `DebtCalc.isContactDone(theirDebts, payments)` → vào
  `settledRows`;
- còn lại → vào `rows` như cũ.

Không có nhánh riêng cho bộ lọc: các bộ lọc khác *tất cả* **đã tự loại** người sạch nợ
trước bước này (`totals.receivable > 0`, `hasOverdue`...), nên `settledRows` tự rỗng và
không có dòng nhóm nào hiện (`REQ-3.2`, `AF-02`). Viết thêm một điều kiện cho bộ lọc là
viết lại một điều đã đúng.

`rows` giữ nguyên cách xếp (số tiền lớn nhất trước). `settledRows` **không** xếp lại:
mọi người trong đó có số dư 0, xếp theo số tiền là vô nghĩa, nên giữ thứ tự của
`contactsProvider`.

`filtering` **không** đổi công thức: thu gọn không phải lọc, nên dòng "bao nhiêu trên
tổng bao nhiêu" không được bật lên vì có nhóm (`REQ-10.1`).

**Trạng thái mở của nhóm** — provider mới, đặt cạnh `ledgerFilterProvider`:

```dart
/// Whether the "Đã sạch nợ" group in Sổ nợ is open — `BR-47`.
/// In memory only: starts closed on every launch, like the filter (`BR-35`).
final ledgerSettledExpandedProvider = StateProvider<bool>((ref) => false);
```

`StateProvider` vì đây là một giá trị đặt được, không có logic chuyển trạng thái —
decision tree case 3. Cùng họ với `ledgerFilterProvider` và `ledgerSearchProvider`:
view state của Sổ nợ, sống trong bộ nhớ, mất khi mở lại app.

### Sổ đối tác — `contactLedgerProvider`

`ContactLedgerView` hiện chia **hai** nhóm theo `status`. Đổi thành **ba**:

```dart
typedef ContactLedgerView = ({
  Contact contact,
  ContactTotals totals,
  List<DebtLine> outstanding,  // không đổi: chưa trả + trả một phần
  List<DebtLine> overpaid,     // MỚI — đã tất toán nhưng trả dư, luôn hiện (REQ-9.1)
  List<DebtLine> settled,      // ĐỔI NGHĨA — chỉ còn khoản isDone, sẽ bị thu gọn
});
```

Thứ tự quyết định: `DebtCalc.isDone` → `settled`; không xong mà `status == settled` →
`overpaid`; còn lại → `outstanding`. Cả ba giữ thứ tự của `debtsProvider` như hôm nay.

⚠️ **Ba chỗ đang đọc `view.settled` phải sửa cùng lúc**, nếu không sẽ lệch âm thầm:

| Chỗ | Hôm nay | Sau |
|---|---|---|
| `contact_ledger_screen.dart:231` — điều kiện sổ trống | `outstanding.isEmpty && settled.isEmpty` | thêm `&& overpaid.isEmpty` — không thì một người **chỉ** có khoản trả dư bị báo "chưa có khoản nợ nào" |
| `:267` — `debtCount` truyền vào thẻ số dư | `outstanding + settled` | `outstanding + overpaid + settled` |
| `:268` — `settledCount`, in ra *"N khoản đã tất toán vẫn còn trong sổ"* | `settled.length` | `settled.length + overpaid.length` — khoản trả dư **vẫn là** đã tất toán, câu đó không được tụt số |

`outstanding` giữ nguyên nghĩa, nên mọi chỗ khác dùng nó — `canSettle` của `BF-PAY-02`,
điều kiện đường vào `BF-PAY-03` (T18 của `split_payment`) — không bị ảnh hưởng.

**Trạng thái mở của nhóm** ở sổ đối tác là **state cục bộ của màn**, không phải provider:
một `bool _settledExpanded = false` trong `_ContactLedgerScreenState`, đổi bằng
`setState`. Quy tắc 7 cho phép `setState` với state UI cục bộ, và ở đây nó còn **đúng
hơn** provider: một `StateProvider` app-scoped sẽ mang trạng thái "đang mở" từ sổ của
Nam sang sổ của Hùng. Mở màn mới là thu gọn lại; mở lại app cũng vậy (`REQ-5`).

**Invalidation**: không cần gì. Cả hai provider đã `watch` `debtsProvider` và
`paymentsProvider`, nên tất toán, xoá lần trả, sửa gốc, xoá khoản đều dựng lại nhóm
**ngay** (`REQ-8`) — không có cache thứ hai nào để làm mới.

## features/ — hai màn đã có + một widget dùng chung

Không có folder `lib/features/collapse_settled/`.

### `lib/core/widgets/app_collapse_header.dart` (mới)

Dòng nhóm **dùng ở 2 màn** nên thuộc `core/widgets` (`docs/widgets.md`).

```dart
class AppCollapseHeader extends StatelessWidget {
  const AppCollapseHeader({
    super.key,
    required this.label,     // "Đã sạch nợ · 3 người" — màn gọi tự dựng câu
    required this.expanded,
    required this.onToggle,
  });
}
```

- Icon: `AppIcons.chevronRight` khi thu gọn, `AppIcons.dropdown` khi mở — có sẵn trong
  registry, không thêm glyph.
- Cả dòng là vùng chạm, không chỉ cái mũi tên (`REQ-4` "một chạm").
- `Semantics(button: true, expanded: expanded)` để TalkBack đọc được trạng thái mở —
  xem mục Accessibility của `docs/widgets.md`.
- Widget **không** tự giữ state và **không** tự đếm: màn truyền câu có sẵn con số.

### `lib/features/contacts/contacts_screen.dart` — Sổ nợ

Danh sách đổi từ "một mảng `rows`" thành một mảng item phẳng, cùng kiểu `_items()` mà sổ
đối tác đang dùng:

```
[ ...rows ]                                   // phần chính
[ _AllClearItem ]            nếu rows rỗng mà settledRows không rỗng  (REQ-7)
[ AppCollapseHeader ]        nếu settledRows không rỗng               (REQ-3.1)
[ ...settledRows ]           nếu đang mở                               (REQ-4)
```

Dòng người sạch nợ dùng lại nguyên `_ContactRow` — chạm vào mở sổ như mọi người khác.
Ở chế độ "Chọn để tất toán" họ tự không có checkbox vì không có khoản còn nợ, không cần
sửa gì.

🔴 **Sửa điều kiện trạng thái rỗng — đây là regression nếu quên.** Hôm nay:

```dart
child: data.rows.isEmpty ? AppEmptyState('Không có đối tác nào khớp' ...) : ListView...
```

Sau khi tách, một cuốn sổ **ai cũng đã trả xong** có `rows` rỗng — và màn sẽ hiện *"Không
có đối tác nào khớp — đang bị thu hẹp bởi từ khoá hoặc bộ lọc"*, một câu **sai** trên một
cuốn sổ không hề bị lọc. Điều kiện phải thành `rows.isEmpty && settledRows.isEmpty`.

**Ba trạng thái rỗng**, câu chữ khác nhau:

| Khi nào | Hiện gì |
|---|---|
| `total == 0` | Như cũ: "Chưa có ai trong sổ" |
| `rows` và `settledRows` đều rỗng (đang lọc/tìm) | Như cũ: "Không có đối tác nào khớp" |
| `rows` rỗng, `settledRows` **không** rỗng | **Mới** — `_AllClearItem`: "Không còn ai nợ" + "Mọi khoản đã tất toán", đặt **trên** dòng nhóm. Không dùng `AppEmptyState` toàn màn, vì dòng nhóm bên dưới phải thấy được |

Nhãn nhóm: `'Đã sạch nợ · ${settledRows.length} người'`.

### `lib/features/contact_ledger/contact_ledger_screen.dart` — sổ đối tác

```
[ _BalanceItem ]
[ Còn nợ · N khoản ] [ ...outstanding ]                    // như cũ
[ Trả dư · N khoản ] [ ...overpaid ]      nếu có — MỚI, luôn hiện (REQ-9.1)
[ AppCollapseHeader "Đã tất toán · N khoản" ]   nếu settled không rỗng
[ ...settled ]                            nếu _settledExpanded
```

Mục **"Trả dư"** là một đoạn riêng, luôn mở, không checkbox. Nó làm đúng việc `BR-15` đòi:
một khoản có số còn lại âm là một điều bất thường đáng thấy, không phải một dòng lẫn vào
đám đã xong. Số âm trên dòng vẫn do `MoneyText` vẽ như hôm nay.

Nhãn nhóm: `'Đã tất toán · ${settled.length} khoản'` — **không** tính khoản trả dư.

## API Contract

**N/A — offline-only.** Không có gì chạm mạng.

## Error Handling

**Không có thao tác nào có thể lỗi.** Không ghi, không xoá, không `await` mới. Lỗi đọc dữ
liệu vẫn đi qua `AsyncValue.error` của hai provider như hôm nay. Không có thao tác phá
huỷ nào nên không có hộp xác nhận.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-OVW-05-01` | REQ-1, REQ-2, REQ-3, REQ-3.1, REQ-3.2, REQ-4 | `DebtCalc.isContactDone` → `ledgerRowsProvider.settledRows` · `AppCollapseHeader` · `contacts_screen.dart` |
| `AC-OVW-05-02` | REQ-5 | `ledgerSettledExpandedProvider` (in-memory) · `_settledExpanded` (state của màn) |
| `AC-OVW-05-03` | REQ-2.1 | `DebtCalc.isContactDone` — `theirDebts.isNotEmpty` |
| `AC-OVW-05-04` | REQ-1.2, REQ-9.1 | `DebtCalc.isDone` (`remaining == 0`) · `ContactLedgerView.overpaid` · đoạn "Trả dư" |
| `AC-OVW-05-05` | REQ-6 | `ledgerRowsProvider` — không gom khi ô tìm kiếm có chữ |
| `AC-OVW-05-06` | REQ-1, REQ-1.1, REQ-9 | `ContactLedgerView.settled` · `contact_ledger_screen.dart` `_items()` |
| `AC-OVW-05-07` | REQ-8 | cả hai provider `watch` `debtsProvider` + `paymentsProvider` |
| `AC-OVW-05-08` | REQ-7 | `_AllClearItem` + điều kiện rỗng mới trong `contacts_screen.dart` |
| `AC-OVW-05-09` | REQ-10, REQ-10.1 | không provider tổng nào bị đụng · `LedgerView.filtering` giữ nguyên công thức |
| `AC-OVW-05-10` | REQ-2 | `DebtCalc.isContactDone` — xét mọi khoản ở cả hai chiều |
| `AC-OVW-05-11` | REQ-2.2 | `DebtCalc.isContactDone` — theo từng khoản, **không** theo `totals.net` |

---

## Điểm phải chốt trước khi sang `/spec-tasks`

*(không có)* — design không cần lệch requirements hay convention nào. Hai chỗ đáng để ý
khi duyệt, cả hai là **quyết định trong phạm vi design**, không phải câu hỏi mở:

1. **Hai cơ chế giữ trạng thái mở khác nhau** — `StateProvider` ở Sổ nợ, `setState` ở sổ
   đối tác. Cố ý: Sổ nợ là **một** màn sống suốt phiên trong `IndexedStack`, cùng họ với
   bộ lọc; sổ đối tác là **nhiều** màn, và một provider chung sẽ mang trạng thái mở từ
   người này sang người khác.
2. **Thêm một đoạn "Trả dư"** mà requirements không đặt tên. `REQ-9.1` chỉ nói khoản trả
   dư phải ở ngoài nhóm và luôn thấy; một đoạn có tiêu đề là cách rẻ nhất để nó không
   trông như lạc chỗ trong phần "Còn nợ" — mà thật ra nó **không** còn nợ.
