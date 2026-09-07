# Design — `split_payment`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-PAY-03`](../../docs/business_specs/BF-PAY-03-chia-mot-so-tien-cho-nhieu-khoan.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

Lát cắt này **không tạo ra dữ liệu kiểu mới**. Nó là một màn hình quyết định
*bao nhiêu tiền cho khoản nào*, rồi ghi ra đúng thứ `BF-PAY-01` vẫn ghi: N cái
`Payment`, mỗi cái thuộc một `Debt` (`BR-13`, `BR-42`). Mọi thứ khó nằm ở **cách
chia**, và cách chia là phép tính tiền — nên nó ở `debt_calc`, không ở đâu khác.

📌 **Cách chia đã chốt là theo tỉ lệ số còn lại** (`BR-46`), không phải vét dần.
Xem "Ba điểm đã chốt" ở cuối file trước khi đọc `suggestSplit` — thuật toán này
có hai hệ quả người dùng thấy ngay, và cả hai đều là lựa chọn có chủ đích.

## data/models

**Không có model mới, không đổi schema, không bump `_version`.**

- `Payment` đã có sẵn trường `note` (`PaymentsNotifier.add(..., String? note)`),
  nên `REQ-13` **không cần cột mới** — đây là lý do phương án "ghi chú tự điền"
  rẻ đến mức đáng làm.
- Mọi giá trị tiền trong lát cắt này là `int` **đồng** (`BR-01`,
  [ADR-0002](../../docs/adr/0002-money-as-int.md)): số tiền nhận, từng phần chia,
  số chưa phân bổ, số dư ra. Không `double`, không `num`, kể cả biến cục bộ và
  giá trị trung gian trong lúc chia.

Trạng thái soạn thảo của màn (`SplitDraft` dưới đây) là **record typedef**, không
phải `@freezed` model: nó là state phiên làm việc, không phải thứ được lưu — cùng
loại với `DebtLine`, `ContactTotals`, `SettleTotals` đang có.

## data/repositories

**Không có repository mới, không thêm method nào.**

`PaymentRepository.create(debtId:, amount:, date:, note:)` đã đủ, và đường ghi đi
qua `PaymentsNotifier.add(...)` y như `BF-PAY-01` và `BF-PAY-02`. Đặc biệt
**không** thêm `createMany()` hay `splitPayment()` vào repository: repository là
CRUD-only, còn "chia thế nào" là nghiệp vụ.

⚠️ Không có transaction bao N lần ghi. Đó là **cố ý** và giống `BF-PAY-02`
`AF-05`: một lần trả đã ghi là một giao dịch thật, rollback nó là xoá lịch sử.
Xem Error Handling.

## utils/debt_calc.dart

Dùng lại, không sửa: `remaining`, `figures`, `status`, `isOverdue`, `isDueSoon`,
`daysUntilDue`, `remainingAfter`, `overpayBy`, `contactTotals`.

**Ba hàm thuần mới** — tất cả đều là phép tính tiền nên bắt buộc ở đây, và cả ba
đều phải có test riêng:

```dart
/// Thứ tự của `BR-45`: quá hạn → sắp tới hạn → ngày phát sinh cũ nhất.
/// Chỉ trả khoản CÒN NỢ của đúng một chiều; khoản đã tất toán không có mặt.
///
/// Đây là thứ tự NHÌN, không phải thứ tự ưu tiên trả — chia là theo tỉ lệ
/// (`BR-46`). Tên hàm dễ làm người đọc tưởng ngược lại, nên nói thẳng ở đây:
/// nó chỉ quyết định dòng nào hiện trước, và khoản nào nhận phần lẻ.
static List<Debt> splitOrder({
  required Iterable<Debt> debts,
  required Iterable<Payment> payments,
  required DebtDirection direction,
  required DateTime today,
});

/// Chia `amount` **theo tỉ lệ số còn lại** (`BR-46`):
///
///     share_i = floor(amount × remaining_i / totalRemaining)
///
/// rồi phần lẻ còn thừa (tối đa N−1 đồng) cộng vào khoản **đầu tiên theo
/// [splitOrder] còn chỗ nhận** — "còn chỗ" vì không phần chia nào được vượt
/// `remaining` của khoản đó. Trả `debtId -> số đồng`, kể cả khoản nhận 0 (màn
/// hình vẫn phải hiện dòng đó để người dùng sửa được — `EC-06`).
///
/// Tổng các giá trị bằng ĐÚNG `amount` khi `amount ≤ totalRemaining`; gọi hàm
/// này với `amount` lớn hơn là lỗi lập trình — `REQ-8` bắt giải quyết phần dư
/// trước khi tới đây.
///
/// ⚠️ `amount × remaining_i` tràn `int` 64-bit ở giá trị đủ lớn (10 tỉ × 10 tỉ
/// = 1e20 > 9,2e18). Nhân/chia trung gian bằng `BigInt` rồi đưa về `int` —
/// `BigInt` chỉ là **bước tính**, không phải kiểu của tiền, nên `BR-01` vẫn
/// nguyên: mọi thứ vào và ra đều là `int` đồng.
static Map<int, int> suggestSplit({
  required Iterable<Debt> debts,
  required Iterable<Payment> payments,
  required DebtDirection direction,
  required DateTime today,
  required int amount,
});

/// `amount` trừ tổng đã phân bổ. Âm nghĩa là người dùng gõ thừa.
/// Là hàm ở đây chứ không phải một dòng `fold` trong provider, vì nó là phép
/// cộng tiền — và quy tắc 2 của dự án không có ngoại lệ cho phép cộng dễ.
static int unallocated(int amount, Map<int, int> allocation);
```

`splitOrder` **không** nhận `DebtLine` (typedef ở `app_providers.dart`) —
`debt_calc.dart` là hàm thuần, không Flutter, không Riverpod, và không được biết
tới tầng provider.

**Ba bất biến mà test phải ép**, vì cả ba đều là chỗ tiền biến mất mà không ai kêu:

1. `sum(suggestSplit(...).values) == amount` với mọi `amount ≤ totalRemaining` —
   kể cả khi chia lẻ (`BR-43`).
2. `share_i ≤ remaining_i` với **mọi** khoản, kể cả khoản vừa nhận phần lẻ.
3. Không `share_i` nào âm, và `amount == 0` trả map toàn số 0 chứ không ném lỗi.

## providers/app_providers.dart

Thêm vào `app_providers.dart`, đặt ngay dưới nhóm `settle*` của `BF-PAY-02` để hai
tính năng anh em nằm cạnh nhau.

```dart
/// Bản nháp của một lần chia. Record chứ không phải class: state phiên làm việc.
typedef SplitDraft = ({
  int contactId,
  DebtDirection direction,
  int amount,                 // đồng, luôn ≥ 0
  Map<int, int> allocation,   // debtId -> đồng; khoản nhận 0 VẪN có mặt (EC-06)
  String note,
  bool noteTouched,           // người dùng đã đụng vào ô ghi chú chưa (REQ-13.1)
});

/// Notifier chứ không phải StateProvider: các chuyển trạng thái có logic thật
/// (điền lại từ đầu, bỏ tích một khoản, sửa tay một ô) — decision tree case 3
/// ở `.claude/commands/new-controller.md`.
class SplitDraftNotifier extends Notifier<SplitDraft?> { ... }
final splitDraftProvider =
    NotifierProvider<SplitDraftNotifier, SplitDraft?>(SplitDraftNotifier.new);

/// Những con số cái bar dưới màn hiển thị.
typedef SplitTotals = ({int amount, int allocated, int unallocated, int rows});
final splitTotalsProvider = Provider<SplitTotals>((ref) { ... });
```

Method của `SplitDraftNotifier`, tất cả đều **thuần in-memory**, không chạm DB:

| Method | Làm gì | REQ |
|---|---|---|
| `start({contactId, direction, amount})` | Dựng nháp mới, gọi `DebtCalc.suggestSplit`, điền ghi chú mặc định | REQ-3, REQ-13 |
| `setAmount(int)` | Đổi số tiền nhận, **không** chia lại đè lên số người dùng đã gõ | REQ-3.1, `EC-10` |
| `toggle(int debtId)` | Bỏ tích → phần chia về 0 và **không** tự chuyển sang khoản khác | REQ-5 |
| `setShare(int debtId, int amount)` | Sửa tay một ô; không sắp lại theo gợi ý | REQ-6 |
| `setNote(String)` | Đặt `noteTouched = true` | REQ-13.1 |
| `clear()` | Xoá nháp khi rời màn | REQ-11 |

**Không** `.autoDispose` — `docs/state.md` nói thẳng "đừng thêm autoDispose theo
mặc định", và `BF-PAY-02` giải quyết đúng vấn đề này bằng cách xoá state **cả lúc
vào lẫn lúc ra** (`toggleSettleMode`). Làm y hệt: `start()` luôn dựng nháp từ số
0, `clear()` gọi ở `dispose` của screen.

**Invalidation**: không cần `ref.invalidate` gì cả. `PaymentsNotifier.add` đã tự
gán lại `state = AsyncData(...)`, và mọi số dư/tổng/trạng thái là `Provider` đang
`watch` nó — đây chính là cascade "ghi `Payment` → mọi thứ hiển thị số dư" ở
[docs/state.md](../../docs/state.md), và nó đã được nối sẵn. `settle_action.dart`
cũng không invalidate gì, cùng lý do.

## features/`split_payment`/

Folder mới `lib/features/split_payment/`:

| File | Vai trò |
|---|---|
| `split_payment_screen.dart` | Màn chia. Nhận `contactId`, mở qua `Navigator.push(MaterialPageRoute(...))` từ sổ đối tác |
| `split_action.dart` | Xác nhận + vòng ghi N lần trả. **Bản song sinh của `all_settle/settle_action.dart`** — cùng hình dạng, cùng cách báo lỗi |
| `widgets/split_row.dart` | Một dòng khoản: checkbox · ngày · số còn lại · ô nhập phần chia |
| `widgets/split_summary_bar.dart` | Bar dưới: số tiền nhận · đã phân bổ · **chưa phân bổ** · nút *Chia* |
| `widgets/split_direction_choice.dart` | Hỏi chiều khi cần (REQ-1.2). Không dùng lại `debt_entry/widgets/direction_picker.dart` vì câu chữ khác: ở đó là "khoản nợ này chiều nào", ở đây là "tiền này thuộc chiều nào" |
| `widgets/split_confirm_dialog.dart` | Xác nhận trước khi ghi, nêu **cái gì và bao nhiêu**; gộp luôn cảnh báo trả dư của `REQ-8.1` |

Dùng lại từ `core/widgets`: `MoneyText`, `AppCard`, `AppSectionHeader`,
`DebtStatusBadge`, `AppToast`, `ContactAvatar`.

**Một task refactor đi kèm**: chuyển `lib/features/debt_entry/widgets/amount_field.dart`
sang `lib/core/widgets/amount_field.dart` và sửa import của `debt_entry`. Nó làm
đúng thứ `REQ-2` cần (số nguyên, báo lỗi ngay khi gõ) và giờ dùng ở 2 screen, mà
[docs/widgets.md](../../docs/widgets.md) nói widget dùng ở 2+ screen thuộc `core/`.
Chép ô nhập tiền thứ hai là cách hai chỗ validate tiền bắt đầu lệch nhau.

**Hiển thị tiền**: mọi con số qua `MoneyText`/`formatMoney`, không `toString()`.

**Chiều nợ**: bằng `MoneyText(direction: ...)` như mọi nơi — dấu + nhãn + icon,
**không chỉ màu** (quy tắc 4). Màn này còn có một chỗ nữa phải nói rõ chiều: tiêu
đề, vì cùng một màn phục vụ cả "họ trả tôi" lẫn "tôi trả họ".

**Đường vào** — `contact_ledger_screen.dart`, cạnh "Chọn để tất toán":

```
[ Chia một số tiền ]   [ Chọn để tất toán ]
```

Điều kiện hiện nút (REQ-1, REQ-1.1): **tồn tại một chiều có ≥ 2 khoản còn nợ**.
Không phải "≥ 2 khoản còn nợ" nói chung — một người nợ 1 khoản `lend` và 1 khoản
`borrow` có 2 khoản còn nợ nhưng không có gì để chia ở cả hai chiều.

Hỏi chiều hay không (REQ-1.2, REQ-1.3): **chỉ chào những chiều có ≥ 2 khoản còn
nợ**. Cả hai đủ điều kiện → hỏi. Một chiều đủ → dùng luôn, không hỏi. Nhờ vậy màn
chia không bao giờ mở ra với đúng một dòng.

**Trạng thái rỗng** — màn này có **hai** loại rỗng, câu chữ phải khác nhau:

| Loại | Khi nào | Câu |
|---|---|---|
| Chưa nhập số tiền | Vừa mở màn | "Nhập số tiền đã nhận để bắt đầu chia" — không phải lỗi |
| Bỏ tích hết (`AF-03`, REQ-7) | Người dùng bỏ hết | "Chưa chọn khoản nào — số tiền chưa được phân bổ", nút *Chia* mờ |

Loại thứ ba — "người này không có khoản nào để chia" — **không tồn tại trong màn
này**, vì đường vào đã bị ẩn từ trước (REQ-1.1). Ghi ra để rõ là đã rà.

## API Contract

**N/A — offline-only.** Không có gì trong lát cắt này chạm mạng.

## Error Handling

- `PaymentsNotifier.add` là **method imperative** → lỗi **không** tự vào
  `AsyncValue.error`. `split_action.dart` phải `try/catch` quanh **từng** lần ghi
  và báo bằng `AppToast` (quy tắc 9).
- **Không rollback** (`AF-06`, REQ-10). Ghi được 3 trong 5 thì 3 cái đó ở lại, và
  toast nói đúng số đã ghi — y hệt `settle_action.dart`. Chỉ báo lỗi **đầu tiên**;
  một toast liệt kê 5 lỗi DB giống nhau không nói thêm gì so với con số.
- **Chốt số trước khi ghi**: `split_action` chụp một snapshot `payments` rồi tính
  toàn bộ kế hoạch **trước** lần ghi đầu tiên, giống `_plan()` của `all_settle`.
  Nhờ vậy số đem ghi đúng bằng số vừa hiện trong hộp xác nhận.
- **Thao tác phá huỷ**: lát cắt này **không xoá gì**. Nhưng nó ghi N bản ghi tiền
  cùng lúc, nên hộp xác nhận phải nêu **bao nhiêu khoản, tổng bao nhiêu, và có
  khoản nào thành trả dư không** (`BR-09` cùng tinh thần, `REQ-8.1`).

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-PAY-03-01` | REQ-1, REQ-3, REQ-9, REQ-9.2 | `DebtCalc.suggestSplit` + `split_action.dart` |
| `AC-PAY-03-02` | REQ-3, REQ-3.1 | `DebtCalc.splitOrder` (thứ tự hiển thị) + `suggestSplit` (tỉ lệ, phần lẻ vào khoản đầu còn chỗ) |
| `AC-PAY-03-03` | REQ-4, REQ-5, REQ-7 | `SplitDraftNotifier.toggle` · `splitTotalsProvider` · `split_summary_bar.dart` |
| `AC-PAY-03-04` | REQ-6, REQ-9 | `SplitDraftNotifier.setShare` — không sắp lại sau khi sửa tay |
| `AC-PAY-03-05` | REQ-8, REQ-8.1, REQ-8.2 | `split_payment_screen.dart` (mặc định gợi ý sửa số tiền) + `split_confirm_dialog.dart` (`DebtCalc.overpayBy`) |
| `AC-PAY-03-06` | REQ-1.2, REQ-1.3 | `widgets/split_direction_choice.dart` — chỉ chào chiều có ≥ 2 khoản còn nợ |
| `AC-PAY-03-07` | REQ-3.2 | `DebtCalc.suggestSplit` — trần mỗi khoản là `remaining` |
| `AC-PAY-03-08` | REQ-10 | `split_action.dart` — bỏ qua khoản đã mất, giữ cái đã ghi |
| `AC-PAY-03-09` | REQ-11 | `SplitDraftNotifier.clear()` ở `dispose` |
| `AC-PAY-03-10` | REQ-1, REQ-1.1 | `contact_ledger_screen.dart` — điều kiện hiện nút |
| `AC-PAY-03-11` | REQ-2 | ô nhập số tiền — chặn 0/âm/thập phân ngay tại chỗ gõ |
| `AC-PAY-03-12` | REQ-12 | `split_action.dart` — `toStorageDate(currentDateProvider)`, không có ô chọn ngày |
| `AC-PAY-03-13` | REQ-13, REQ-13.1 | `SplitDraftNotifier.start`/`setNote` → `PaymentsNotifier.add(note:)` |

---

## Ba điểm đã chốt 2026-09-07

| # | Câu hỏi | Chốt | Hệ quả |
|---|---|---|---|
| 1 | Vét dần hay tỉ lệ? | **Tỉ lệ theo số còn lại** | `BR-46` mới · `BR-45` đổi nghĩa · `AC-PAY-03-01`/`-02` viết lại · `suggestSplit` đổi thuật toán |
| 2 | Khi nào hỏi chiều? | Chỉ chào chiều có **≥ 2 khoản còn nợ** | `REQ-1.2`, `REQ-1.3` · `AF-01` · `AC-PAY-03-06` |
| 3 | Ô nhập số tiền | **Chuyển** `amount_field.dart` sang `core/widgets/` | Một task cơ học, đụng `debt_entry` |

⚠️ **Điểm 1 được chốt sau khi hệ quả đã nêu rõ**, và hệ quả đó phải nằm trong đầu
người implement:

- Trả **một phần** tổng nợ thì **không khoản nào tất toán** — mọi khoản cùng lùi
  lại một ít. Sổ vẫn còn đủ số dòng dở dang như trước khi trả.
- Khoản **quá hạn không được trả trước**. `BR-45` vẫn xếp nó lên đầu danh sách,
  nhưng đó thuần là **thứ tự nhìn**, không phải thứ tự tiền. Đây là chỗ dễ viết
  code sai nhất trong lát cắt, vì tên hàm `splitOrder` nghe như thứ tự ưu tiên.
- Người dùng vẫn sửa tay được mọi ô (`REQ-6`), nên ai muốn đóng dứt điểm khoản cũ
  vẫn làm được — chỉ là phải tự gõ.
