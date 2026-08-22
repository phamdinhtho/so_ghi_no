<!--
TEMPLATE — specs/<feature_name>/design.md
Tạo bởi /spec-design <feature_name>, sau khi requirements.md đã duyệt.

QUAN TRỌNG: dự án này KHÔNG dùng Clean Architecture (domain/data/presentation)
và KHÔNG dùng riverpod_generator/@riverpod codegen — xem CLAUDE.md's "Rules" và
.claude/commands/new-controller.md. Layer thật của dự án (layer-first, xem
docs/architecture.md):

  data/models          @freezed class; MỌI trường tiền là int đồng
  data/db              app_database.dart — schema. Đổi schema thì bump _version
                       VÀ thêm nhánh onUpgrade, cả hai, luôn luôn
  data/repositories    class cụ thể, CRUD-only, KHÔNG interface trừu tượng,
                       KHÔNG import Riverpod, KHÔNG tính toán tiền
  utils/debt_calc.dart NƠI DUY NHẤT tính tiền: paid/remaining/status/isOverdue/
                       các tổng. Hàm thuần, không Flutter, không DB
  providers/           tất cả trong app_providers.dart: Provider (DI),
                       AsyncNotifier (data từ repo), StateProvider (UI state),
                       Provider (giá trị dẫn xuất, watch các cái trên)
  features/<name>/     <name>_screen.dart + widgets/ — KHÔNG router package,
                       Navigator.push(MaterialPageRoute(...)) hoặc thêm tab vào
                       app.dart's _RootShell
  core/widgets/        App*/MoneyText... dùng lại ở 2+ screen
  core/theme/          nơi DUY NHẤT được có Color()/TextStyle() literal

Đừng thêm domain/ entity, usecase, abstract repository interface, hay @riverpod
annotation — nếu thấy cần, DỪNG và hỏi thay vì tự thêm.

Bỏ phần "Ví dụ đã điền" ở cuối khi tạo file thật.
-->

# Design — `<feature_name>`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> `BF-<NHÓM>-<NN>` (thay bằng link thật tới file trong
> [docs/business_specs/](../../docs/business_specs/README.md))
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md)

## data/models

- Model nào mới/sửa? `@freezed` cho model mới.
- **Trường tiền nào?** Khẳng định rõ nó là `int` đồng (`BR-01`).
- Cột DB mới? Tên cột, kiểu, và **có bump `_version` + thêm nhánh `onUpgrade`
  không** — trả lời cả hai, không chỉ một.
- `toMap`/`fromMap` cần thêm/sửa gì?

## data/repositories

- Repository nào mới/sửa? Method signature cụ thể (class thật, không interface):

```dart
class <Name>Repository {
  <Name>Repository(this._db);
  final AppDatabase _db;

  Future<List<X>> getAll() async { ... }
  Future<X> create({ ... }) async { ... }
  // CRUD-only. KHÔNG có getRemaining/getTotal/getOverdue — đó là debt_calc.
}
```

## utils/debt_calc.dart

- Feature này dùng hàm nào đã có? (`remaining`, `status`, `isOverdue`,
  `totalReceivable`, `contactBalance`, ...)
- Có cần hàm dẫn xuất **mới** không? Nếu có: chữ ký hàm, công thức, và nó phải
  có test riêng (`/spec-tasks` sẽ ép điều này).
- Nếu feature không tính tiền: ghi "N/A".

⛔ Nếu design này tính tiền ở bất cứ đâu **ngoài** file này — trong SQL, trong
notifier, trong `build()` của widget — thì nó sai. Hai chỗ tính cùng một số dư
theo hai cách là kiểu bug tốn nhất của app này.

## providers/app_providers.dart

- Provider nào mới/sửa, loại nào (theo decision tree ở
  `.claude/commands/new-controller.md`)?
- Provider nào cần `ref.invalidate` khi mutation này chạy? Hai trường hợp bắt
  buộc rà: xoá `Contact` → cascade sang `debtsProvider` + `paymentsProvider`;
  ghi/xoá `Payment` → mọi thứ hiển thị số dư hoặc trạng thái.
- Giá trị dẫn xuất là `Provider` watch các `AsyncNotifier` — **không** phải một
  `AsyncNotifier` query lại DB để lấy `SUM(...)`.

## features/`<feature_name>`/

- Screen/widget nào mới/sửa — đường dẫn file cụ thể.
- Composed từ `core/widgets` nào (xem [docs/widgets.md](../../docs/widgets.md))?
- Hiển thị tiền: dùng `MoneyText` / `formatMoney`, **không** `toString()`.
- **Chiều nợ hiển thị bằng gì?** Phải nhiều hơn màu — dấu, nhãn, hoặc icon.
- Entry point điều hướng: tab mới trong `_RootShell` (`app.dart`), hay
  `Navigator.push(MaterialPageRoute(...))` từ screen nào?
- Trạng thái rỗng: có bao nhiêu loại rỗng khác nhau trong feature này, và câu
  chữ của từng loại khác nhau thế nào? (chưa có dữ liệu ≠ lọc không ra kết quả)

## API Contract

**N/A — offline-only.** App này không có backend. Nếu design thấy cần gọi mạng →
DỪNG, đọc [docs/adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md);
đó là thay đổi kiến trúc, không phải chi tiết feature.

## Error Handling

- Repository có thể throw gì? Notifier method nào là imperative (không tự
  capture lỗi vào `AsyncValue.error`) → UI phải `try/catch` +
  `AppToast.error(...)`. Dự án này **không** dùng `Either`/`Failure`.
- Thao tác nào là **phá huỷ** (xoá đối tác / khoản nợ / lần trả)? Xác nhận phải
  nêu **cái gì và bao nhiêu** sẽ mất, không phải "Bạn có chắc không?" —
  `BR-09`, `BR-17`.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-<NHÓM>-<NN>-01` | REQ-1 | `<file>` — `<thành phần cụ thể>` |

Giữ đủ cả 3 cột: chuỗi `AC-* → REQ-x → file` là thứ trả lời được câu "tiêu chí
nghiệm thu này nằm ở dòng code nào".

---

## Ví dụ đã điền (feature `due_date_badge`, xem requirements.md mẫu)

### data/models

Không cần — `Debt.dueDate` đã tồn tại từ v1.0, kiểu `String?` (`yyyy-MM-dd`).
Không đổi schema, không bump `_version`.

### data/repositories

Không cần — `DebtRepository.getAll()` đã trả `due_date`. Không thêm method; đặc
biệt **không** thêm `getOverdue()`, vì "quá hạn" là dẫn xuất và phụ thuộc cả
`payments` (một khoản đã tất toán thì không quá hạn) — một câu SQL trên riêng
bảng `debts` không trả lời đúng được.

### utils/debt_calc.dart

Dùng lại nguyên `DebtCalc.isOverdue(debt, payments, today)` và
`DebtCalc.daysOverdue(...)`. Không cần hàm mới — cả REQ-2.2 (đến hạn hôm nay
chưa quá hạn) và REQ-3 (đã tất toán thì không quá hạn) đã nằm trong `isOverdue`.

### providers/app_providers.dart

Không cần provider mới. Widget nhận `debt` + danh sách `payments` qua tham số từ
screen đã watch `debtsProvider`/`paymentsProvider` — không tự đọc provider trong
một widget dòng danh sách.

### features/`due_date_badge`/

> Không có folder `lib/features/due_date_badge/` riêng — đây là thay đổi nhỏ
> xuyên nhiều màn hình đã có. `specs/due_date_badge/` vẫn hợp lệ vì nó là một
> lát cắt độc lập.

- `lib/core/widgets/debt_status_badge.dart` (mới) — nhận `DebtStatus` +
  `isOverdue` + `daysOverdue`, tự chọn nhãn/màu. Ưu tiên *quá hạn* (REQ-2.1,
  `BR-19`). Màu từ `context.colors.overdue`.
- `lib/features/contacts/widgets/debt_row.dart` — thêm badge + hạn trả `dd/MM`
  (REQ-1); không render gì khi `dueDate == null` (REQ-1.1).

Chiều nợ ở dòng này vẫn do `MoneyText(direction: ...)` lo — badge không mang
thông tin chiều, để hai thứ không mâu thuẫn nhau.

### API Contract

N/A — offline-only.

### Error Handling

Không có — thuần render, không thao tác ghi nào.

### Requirements Traceability

| AC | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-DEBT-03-01` | REQ-1, REQ-1.1 | `debt_row.dart` — dòng hạn trả `dd/MM` |
| `AC-DEBT-03-02`, `-03` | REQ-2, REQ-2.2 | `DebtCalc.isOverdue` + `debt_status_badge.dart` |
| `AC-DEBT-03-04` | REQ-2.1 | `debt_status_badge.dart` — thứ tự ưu tiên nhãn |
| `AC-DEBT-03-05` | REQ-3 | `DebtCalc.isOverdue` trả `false` khi `settled` |
