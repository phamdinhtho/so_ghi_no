# Design — `all_settle`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> `BF-PAY-02` (thay bằng link thật tới file trong
> [docs/business_specs/](../../docs/business_specs/README.md))
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md)

## data/models

**Không cần model mới.** Tính năng này chỉ kết hợp các khái niệm đã có:

- `Debt` — để biết còn lại bao nhiêu qua `DebtCalc.remaining`.
- `Payment` — để tạo hàng loạt qua `PaymentsNotifier.add`.
- `DebtDirection` — để hiển thị chiều đúng trên mỗi dòng chọn.
- `DebtStatus` — để phân biệt `settled` (không chọn được) với `open`/`partial`.

Không có trường tiền nào mới — amount của mỗi payment là `int` đồng, bằng đúng
`DebtCalc.remaining(debt, payments)`, vốn đã trả về `int` (`BR-01`).

## data/db

**Không đổi schema.** Không thêm bảng, không thêm cột, không bump `_version` và
không cần nhánh `onUpgrade`. Mỗi payment tạo ra là một hàng trong bảng `payments`
đã tồn tại, ghi bởi `PaymentsNotifier.add` → `PaymentRepository.create`.

## data/repositories

**Không thêm method.** `PaymentRepository.create` đã thỗi tấp cho tạo một payment.
Tính năng này gọi `PaymentsNotifier.add` — một lần cho mỗi khoản được chọn — và
trust vào cascade invalidation của provider (xem [state.md](../../docs/state.md),
"Writing a payment needs no invalidation").

## utils/debt_calc.dart

**Dùng lại nguyên**, không thêm hàm mới:

- `DebtCalc.remaining(debt, payments)` — để lấy số còn lại của từng khoản chọn.
- `DebtCalc.figures(debt, payments, today)` — để biết `status` (để lọc ra
  khoản `settled` không cho chọn).
- `DebtCalc.netBalance(khoản đã chọn, payments)` — số signed cho
  `settle_selection_bar`, hiển thị bằng `MoneyText(signed: true)`.
- `DebtCalc.totalReceivable` / `totalPayable` trên **đúng tập khoản đã chọn** —
  hai figure cho `settle_confirm_dialog` (xem lý do ở mục dialog bên dưới).
  *(Bản design đầu ghi "không dùng trực tiếp ở đây"; T4 sửa lại.)*

Cả ba đều là hàm sẵn có, **không thêm hàm mới**, và widget không tự cộng: tổng
được tính ở màn hình rồi truyền xuống dưới dạng `int`. Mỗi payment amount vẫn
luôn bằng `remaining` của khoản nó thuộc về — các tổng ở trên thuần **hiển thị**,
không phải một luật tiền mới. Khoản trả dư không bao giờ được chọn (`EC-02`) nên
không có số âm nào lọt vào hai figure.

**Rõ ràng: không có phép tính tiền nào diễn ra ngoài `DebtCalc`.**

## providers/app_providers.dart

**Một `StateProvider<bool>` mới** cho chế độ chọn ở màn hình Sổ nợ:

```dart
final settleSelectionModeProvider = StateProvider<bool>((ref) => false);
```

- Là `StateProvider` (UI state, không persist) — theo decision tree ở
  `.claude/commands/new-controller.md`, đây là trường hợp 4: "in-memory UI state
  that's just a settable value".
- Reset về `false` khi người dùng thoát màn hình hoặc bấm hủy.
- `contacts_screen.dart` và `contact_ledger_screen.dart` đều watch provider này
  để bật/tắt chế độ chọn.

**Một `Provider` dẫn xuất** để tính tổng tạm tính của các khoản đang chọn — nhưng
chỉ cần thiết ở màn hình Chi tiết khoản nợ (Sổ nợ theo đối tác), vì ở đó ta biết
đúng `contactId`. Ở màn hình Sổ nợ (danh sách đối tác), tổng là tổng các khoản
được chọn trên **nhiều đối tác**, nên nó được tính trong widget state.

Chi tiết:

- `settleSelectionModeProvider` — bool, bật/tắt chọn nhiều khoản.
- Ở `ContactLedgerScreen`: một `StateProvider<Set<int>>` tạm thời (mang theo
  `contactId`) để lưu các `debtId` đang được chọn. Dùng `Provider` thường (không
  `AsyncNotifier`) vì đây là UI state cục bộ, không cần loading/error. Provider
  này tính tổng `remaining` của các khoản được chọn qua `DebtCalc`.
- Ở `ContactsScreen`: một `StateProvider<Set<int>>` tương tự nhưng mang theo
  toàn bộ sổ — vì Sổ nợ liệt kê tất cả đối tác, chọn được ở nhiều đối tác khác nhau.

**Sửa ở T6/T7 — một selection duy nhất, đơn vị là `debtId`.** Bản design đầu đề
xuất hai `StateProvider<Set<int>>` riêng (contact id ở Sổ nợ, debt id ở sổ đối
tác), mỗi cái "cục bộ trong `State`". Không làm vậy, vì hai lý do:

1. Một `StateProvider` **không thể** sống trong `State` của widget — nó là biến
   top-level. Câu đó tự mâu thuẫn.
2. Thứ được tất toán **luôn là một khoản nợ** (`AC-PAY-02-04`: một payment cho
   một khoản, không bao giờ một payment trải trên nhiều khoản). Hai mô hình chọn
   khác nhau rồi cũng phải quy về debt id ở chỗ ghi, và `settleTotalsProvider` sẽ
   phải có hai phiên bản của cùng một phép cộng.

Nên trong `app_providers.dart` có ba thứ, tất cả app-scoped:

- `settleSelectionModeProvider` — `StateProvider<bool>`, bật/tắt chế độ chọn.
- `settleSelectionProvider` — `StateProvider<Set<int>>` **debt id**. Ở Sổ nợ,
  tích một người = tích mọi khoản còn nợ của người đó; ô tích của hàng đối tác
  chỉ hiện dấu check khi **tất cả** khoản của họ đang được chọn.
- `settleTotalsProvider` — `Provider<SettleTotals>` = `(count, receivable,
  payable, net)`, tính bằng `DebtCalc` trên đúng tập đã chọn. Khoản đã bị xoá
  hoặc đã tất toán ở nơi khác tự rơi ra khỏi tổng và khỏi `count` (`EC-07`).
- `outstandingDebtIdsProvider` — `Provider<Map<int, List<int>>>`, khoản còn nợ
  gom theo đối tác. Đây là thứ ô tích ở Sổ nợ thao tác lên.

Vì selection là app-scoped, `toggleSettleMode` **xoá sạch selection ở cả hai
chiều** bật/tắt, để vào chế độ chọn luôn bắt đầu từ trắng (REQ-4).

## features/`all_settle`/

**Không có folder `lib/features/all_settle/` riêng** — đây là một lớp phủ lên
hai màn hình đã có (`contacts_screen.dart` và `contact_ledger_screen.dart`),
giống như `due_date_badge` trong ví dụ mẫu. Widget chọn nhiều khoản và nút "Tất
toán" là **widget dùng chung** vì xuất hiện ở cả hai nơi:

- `lib/features/all_settle/` — chứa các widget dùng chung, **và**
  `settle_action.dart`: `runSettleSelected` (xác nhận → ghi payment → báo kết
  quả), `toggleSettleMode`, `exitSettleMode`, `toggleSettleSelection`. Thêm ở
  T6 vì hai màn hình chạy đúng một chuỗi thao tác; hai bản sao của một vòng lặp
  **ghi tiền** là hai chỗ để chúng lệch nhau.
  - `settle_bar.dart` — thanh hành động hiển thị ở AppBar khi ở chế độ chọn:
    nút "Chọn để tất toán" (bật chọn) / "Xong" + "Tất toán N khoản" (khi đang chọn).
  - `settle_selection_bar.dart` — thanh dọc hiển thị tổng tạm tính + nút "Tất
    toán" khi có khoản được chọn, gắn cuối danh sách khoản nợ.
  - `settle_confirm_dialog.dart` — dialog xác nhận trước khi tạo payment, nêu
    rõ **bao nhiêu khoản** và **tổng tiền** sẽ được tất toán.

Chi tiết widget:

- `settle_bar.dart` (AppBar actions):
  - Trạng thái bình thường: nút "Chọn để tất toán" (`TextButton.icon`).
  - Trạng thái chọn: nút "Xong" (thoát chọn) + nút "Tất toán" (disabled nếu chưa
    chọn khoản nào).
- `settle_selection_bar.dart` (fixed footer hoặc cuối danh sách):
  - Hiển thị "Đang chọn N khoản, tổng X đ" bằng `MoneyText(signed: true)`.
  - Nút "Tất toán" — mở `settle_confirm_dialog.dart`.
- `settle_confirm_dialog.dart`:
  - Tiêu đề "Tất toán N khoản?" — `AlertDialog`, không phải `AppToast`
    (toast không chờ được câu trả lời).
  - **Hai figure, không phải một tổng net** — sửa so với bản design đầu, thực
    hiện ở T4: chọn một khoản *phải thu* 300k và một khoản *phải trả* 300k thì
    net bằng `0 đ`, và "tổng 0 đ" không mô tả gì cả. Net bằng 0 có thể đang giấu
    hai khoản còn sống (`BR-21`), nên dialog tách lại thành **Thu về** /
    **Trả đi**, mỗi dòng `MoneyText(direction:, showLabel: true)`. Dòng nào bằng
    0 thì không hiện. `settle_selection_bar` vẫn giữ một số signed vì nó là chỉ
    báo chạy theo thao tác, không phải điểm cam kết.
  - Nút "Tất toán" (hành động) và "Huỷ" (TextButton).
  - **Không phải destructive action** — tạo data, không xoá, nên **không** dùng
    màu `scheme.error`. Dùng `FilledButton` thường. Nhưng vẫn nêu rõ *cái gì và
    bao nhiêu* (`Rule 10`) vì không có undo cho cả nhóm.

Modifications to existing screens:

- `contacts_screen.dart`: thêm `settleBar` vào `appBar.actions` khi
  `settleSelectionModeProvider` là `true`; thêm `Checkbox` vào `_ContactRow` khi
  ở chế độ chọn (chỉ cho hàng có `outstanding > 0`).
- `contact_ledger_screen.dart`: tương tự, nhưng checkbox đi kèm với từng
  `DebtLineRow` thay vì từng hàng đối tác.

## features/contact_ledger/widgets/debt_line_row.dart

Thêm một `bool showCheckbox` + `bool isChecked` + `ValueChanged<bool?>? onCheck`
kiểu constructor. Khi `showCheckbox` là `true`, một `Checkbox` nhỏ xuất hiện ở
đầu hàng. Màu checkbox được quyết định bởi `CheckboxTheme` của app theme, không
phải literal.

## Chiều nợ

Hiển thị chiều bằng **icon + màu + dấu** (Rule 4): `DebtLineRow` đã có icon
`lend`/`borrow` ở trước; `MoneyText` với `direction` xuất hiện ở sau đã có. Trong
chế độ chọn, checkbox thêm vào trước icon. Không có thay đổi nào ở đây — các
thành phần đã có đều đúng chiều.

Tổng tạm tính dùng `MoneyText(signed: true)` — dương nghĩa là tổng các khoản
phải thu được chọn lớn hơn, âm nghĩa là phải trả lớn hơn. Đây là đúng màu xanh/đỏ
và có dấu, không chỉ màu.

## API Contract

**N/A — offline-only.** Không có HTTP, không có `dio`. Xem
[docs/adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md).

## Error Handling

- `PaymentsNotifier.add` là imperative method → có thể throw → UI phải
  `try/catch` + `AppToast.error`.
- Khi tạo nhiều payment trong một vòng lặp, nếu payment thứ `k` thứ `i` thất
  bại (ví dụ khoản nợ bị xoá giữa lúc chọn — `EC-07`/`AF-05`), các payment đã
  tạo trước đó **giữ nguyuyên** — không rollback. Lỗi báo qua `AppToast.error`
  kèm thông báo "đã tạo được X trong Y khoản".
- Dialog xác nhận là **không phải** hành động phá huỷ (tạo data, không xoá), nên
  dùng `FilledButton` thường, không dùng `scheme.error`.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-PAY-02-01` | REQ-3 | `settle_confirm_dialog.dart` → `PaymentsNotifier.add` (nhiều lần) |
| `AC-PAY-02-01` | REQ-5 | Provider tự động cập nhật — `paymentsProvider` watch → các `Provider` dẫn xuất recompute |
| `AC-PAY-02-02` | REQ-3 | Mỗi khoản tạo một payment với amount = `DebtCalc.remaining` |
| `AC-PAY-02-03` | REQ-1, REQ-6 | `ContactLedgerScreen` / `ContactsScreen` — checkbox chỉ cho khoản `remaining > 0` |
| `AC-PAY-02-04` | REQ-3 | `PaymentsNotifier.add` gọi một lần cho mỗi khoản, mỗi payment gắn `debtId` riêng |
| `AC-PAY-02-05` | REQ-2 | `settle_selection_bar.dart` tính tổng `remaining` qua `DebtCalc` |
| `AC-PAY-02-06` | REQ-5 | `contactLedgerProvider` watch `paymentsProvider` → tự cập nhật |
| `AC-PAY-02-07` | REQ-4 | `settleSelectionModeProvider` reset về `false` khi hủy |
| `AC-PAY-02-08` | REQ-2.1 | `Set<int>` state provider — bỏ chọn cập nhật tổng ngay |
