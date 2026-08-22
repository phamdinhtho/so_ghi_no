# Tasks — `contacts`

> Design: [design.md](design.md) · Nghiệp vụ:
> [BF-CT-01](../../docs/business_specs/BF-CT-01-quan-ly-doi-tac.md)
>
> Không có task `data/models`, `data/db` hay `providers` — design.md xác định
> không cần thay đổi gì ở các tầng đó. Task cuối luôn là `dart analyze` +
> `flutter test`.

- [x] T1: Test repository — `create`/`getAll` cắt khoảng trắng tên, cho trùng tên, và **cascade 2 tầng khi xoá contact** (contact → debts → payments), chạy trên sqflite ffi in-memory | layer: test | files: `test/data/repositories/contact_repository_test.dart` (mới) | → REQ-2.2, REQ-4.3
- [x] T2: `ContactFormSheet({Contact? initial})` — dùng cho cả thêm và sửa; validate tên inline; cảnh báo mềm trùng tên; `try/catch` + `AppToast.error` không đóng sheet khi lỗi | layer: features | files: `lib/features/contacts/widgets/contact_form_sheet.dart` (mới) | → REQ-2, REQ-2.1, REQ-2.2, REQ-2.3, REQ-3, REQ-3.1, REQ-5
- [x] T3: `DeleteContactDialog` — nhận số liệu đã tính sẵn, 4 nhánh câu chữ khác nhau, nhánh hai chiều nêu cả hai con số, nút xoá dùng `scheme.error` | layer: features | files: `lib/features/contacts/widgets/delete_contact_dialog.dart` (mới) | → REQ-4, REQ-4.1, REQ-4.2
- [x] T4: Gắn vào `contacts_screen.dart` — FAB mở form; `onLongPress` mỗi dòng mở menu Sửa/Xoá; tính `debtCount`/`receivable`/`payable` bằng `DebtCalc` tại chỗ xử lý sự kiện; empty state có `actionLabel` | layer: features | files: `lib/features/contacts/contacts_screen.dart` | → REQ-1, REQ-4.3, REQ-4.4
- [x] T5: Widget test `ContactFormSheet` — tên chỉ khoảng trắng bị chặn với lỗi inline; tên trùng vẫn lưu được; form sửa điền sẵn giá trị cũ | files: `test/features/contacts/contact_form_sheet_test.dart` (mới) | → REQ-2.1, REQ-2.3, REQ-3.1
- [x] T6: Widget test `DeleteContactDialog` — 4 nhánh câu chữ; **nhánh nợ hai chiều bù nhau bằng 0 vẫn nêu cả hai con số** (đây là case dễ làm sai nhất); nêu đúng số khoản nợ | files: `test/features/contacts/delete_contact_dialog_test.dart` (mới) | → REQ-4.1, REQ-4.2
- [x] T7: `dart analyze` + `flutter test` — tất cả pass. Không cần `build_runner` (không có class `@freezed` mới/sửa)

## Session Log

- **2026-08-22** — T1..T7 xong trong một session, 7/7 task, feature hoàn tất.
  Ba việc lệch khỏi `design.md`, đều ghi lại vì chúng là bài học chứ không phải
  tiểu tiết:
  1. **Bug thật trong `ContactFormSheet`, do T5 bắt được**: `_duplicateNotice`
     ban đầu gọi `ref.read(contactsProvider)` từ trong `build`. Widget này
     không `watch` provider đó, nên read thấy nó chưa được subscribe và trả
     `AsyncLoading` — cảnh báo trùng tên **không bao giờ hiện**, và không có
     lỗi nào. Sửa: `ref.watch` trong `build`, truyền list xuống hàm. Đúng
     Rule "ref.watch trong build, ref.read trong method" — đây là lý do rule đó
     tồn tại.
  2. **Dependency ghim cứng chặn cả T1**: `sqflite_common_ffi` bị ghim
     `2.3.4+4` (dấu `^` bị mất khi chạy `flutter pub add`), và bản đó import
     `package:sqlite3/open.dart` mà sqlite3 3.5.x không còn ship. Toàn bộ suite
     không compile. Đã đổi mọi dependency sang caret và ghi lý do vào
     `pubspec.yaml`. Cũng sửa `docs/testing.md`: import đúng là
     `sqflite_common_ffi/sqflite_ffi.dart`, không phải `.../sqflite_common_ffi.dart`.
  3. `_ContactRow` dùng `onLongPress` cho menu Sửa/Xoá, **không** `onTap` —
     `onTap` để dành cho `BF-OVW-02` (mở sổ của người đó). Đã ghi trong
     design.md, nhắc lại ở đây vì lát cắt sau sẽ cần biết.

  Số test: 77 pass toàn repo (12 repository + 12 dialog + 11 form + 42 cũ).

- **2026-08-22, sau khi ship** — sửa một bug **chỉ phát hiện được khi đi qua
  giao diện thật**, không test nào phủ vì tôi chưa từng nghĩ tới case này ở tầng
  dòng danh sách:

  `_ContactRow` kiểm `balance == 0` rồi in **"sạch nợ"**. Nhưng `balance` là số
  dư **đã bù trừ**, nên một đối tác đang nợ 1tr **và** được nợ 1tr đọc thành hết
  nợ — trong khi màn Tổng quan cùng lúc nói đúng là "bù trừ vừa khít". Hai màn
  hình mâu thuẫn về cùng một người, đúng cái `BR-21` cảnh báo, và đúng cái
  `DeleteContactDialog` được dựng để tránh — chỉ là dòng danh sách làm ngược lại.

  Sửa bằng cách dùng lại `classifyOverview` (cùng hàm màn Tổng quan dùng) trên
  `DebtCalc.contactTotals` của từng đối tác: `sạch nợ` chỉ khi thật sự không còn
  gì, `bù trừ` kèm số gộp khi net bằng 0 mà hai chiều còn sống. Một hàm phân
  loại cho cả sổ và cho một người — hai màn hình không thể lệch nữa.

  Thêm `test/features/contacts/contacts_screen_test.dart` (7 test) khoá case này.
  `AC-CT-01-07` vẫn đạt (đối tác trả hết vẫn ở trong sổ, số dư 0) — file `BF-CT-01`
  **không** phân biệt "tất toán" với "bù trừ", đó là khoảng trống nghiệp vụ nên
  ghi vào Open Questions của `requirements.md` thay vì im lặng.
