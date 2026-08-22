<!--
TEMPLATE — specs/<feature_name>/tasks.md
Tạo bởi /spec-tasks <feature_name>, sau khi design.md đã duyệt.
Mỗi task đủ nhỏ để hoàn thành trong 1 lượt /spec-implement.

Khuôn dòng task PHẢI giữ đúng, vì scripts/spec-status.js đếm bằng regex trên
đầu dòng:

  - [ ] T1: <việc> | layer: <layer> | files: <path> | → REQ-x

Task con thụt lề không được đếm — đó là chủ ý, nhưng nó cũng có nghĩa là đừng
đặt một task thật ở dạng thụt lề, nó sẽ biến mất khỏi báo cáo.
-->

# Tasks — `<feature_name>`

> Design: [design.md](design.md) · Nghiệp vụ: `BF-<NHÓM>-<NN>`
> (thay bằng link thật tới file trong
> [docs/business_specs/](../../docs/business_specs/README.md))
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories →
> utils → providers → features → test → wire-up. Task cuối luôn là
> `dart analyze` + `flutter test` (+ `build_runner` nếu có `@freezed` mới/sửa).

- [ ] T1: `<việc>` | layer: data/models | files: `<path>` | → REQ-x
- [ ] T2: `<việc>` | layer: data/db (bump `_version` + nhánh `onUpgrade`) | files: `lib/data/db/app_database.dart` | → REQ-x
- [ ] T3: `<việc>` | layer: data/repositories | files: `<path>` | → REQ-x
- [ ] T4: `<việc>` | layer: utils | files: `lib/utils/debt_calc.dart` | → REQ-x
- [ ] T5: `<việc>` | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-x
- [ ] T6: `<việc>` | layer: features | files: `<path>` | → REQ-x
- [ ] T7: Test cho `<phần>` | files: `<path>_test.dart` | → REQ-x
- [ ] T8: Wire-up (nav entry point / build_runner nếu cần) | files: `<path>`
- [ ] T9: `dart analyze` + `flutter test` (+ `build_runner build --delete-conflicting-outputs`
      nếu có class `@freezed` mới/sửa) — tất cả pass

**Nếu feature có bất kỳ phép tính tiền hoặc trạng thái nợ**: phải có một task
test riêng cho `utils/debt_calc.dart` phủ các case biên — trả một phần, trả
**đúng bằng** số còn lại, **trả dư**, và **cả hai chiều** `lend`/`borrow`. Test
qua widget không thay được test này: một widget test xanh vẫn có thể đang hiển
thị đẹp một con số sai.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có). Giúp `/spec-implement` không có `task_id` biết nên tiếp
> tục từ đâu khi mở lại sau vài ngày.

- *(chưa có)*

---

## Ví dụ đã điền (feature `due_date_badge`)

- [ ] T1: Thêm `DebtStatusBadge` — nhận status + isOverdue + daysOverdue, ưu tiên nhãn *quá hạn* | layer: core/widgets | files: `lib/core/widgets/debt_status_badge.dart` (mới) | → REQ-2, REQ-2.1
- [ ] T2: Hiển thị hạn trả `dd/MM` trên dòng khoản nợ; không render gì khi `dueDate` null | layer: features | files: `lib/features/contacts/widgets/debt_row.dart` | → REQ-1, REQ-1.1
- [ ] T3: Gắn `DebtStatusBadge` vào dòng khoản nợ | layer: features | files: `lib/features/contacts/widgets/debt_row.dart` | → REQ-2, REQ-3
- [ ] T4: Unit test `DebtCalc.isOverdue` — đến hạn hôm nay chưa quá hạn, quá hạn hôm qua thì có, đã tất toán thì không, trả dư thì không, `dueDate` null thì không, cả hai chiều | files: `test/utils/debt_calc_overdue_test.dart` (mới) | → REQ-2.2, REQ-3
- [ ] T5: Widget test `DebtStatusBadge` — khoản trả một phần mà quá hạn hiện nhãn *quá hạn* | files: `test/core/widgets/debt_status_badge_test.dart` (mới) | → REQ-2.1
- [ ] T6: `dart analyze` + `flutter test` pass (không có model `@freezed` mới nên không cần `build_runner`)

## Session Log

- *(chưa có)*
