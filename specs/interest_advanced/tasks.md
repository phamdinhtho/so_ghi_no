# Tasks — `interest_advanced`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-DEBT-04`](../../docs/business_specs/BF-DEBT-04-lai-suat.md) · Lát trước:
> [`interest_core`](../interest_core/tasks.md)
>
> Làm theo tầng **data → calc → draft → UI**. Có `@freezed` đổi ở T1 nên phải `dart run build_runner build`.

⚠️ **Test hồi quy quan trọng nhất là T5**: viết lại `interestBalance` thành vòng lặp sự kiện **không được
đổi một con số nào** của lát 1. Toàn bộ `debt_calc_interest_test.dart` và
`debt_calc_interest_regression_test.dart` phải xanh **không sửa**. Đỏ ở đâu thì đó là lỗi của lát này.

- [x] T1: `InterestStart` + 4 trường mới của `InterestTerms` (`compound`, `startsFrom`, `overdueRatePpm`, `overdueRateUnit`) với `@Assert` cho 3 bất biến; `toMap`/`fromMap`; `build_runner`; test model: bất biến bị vi phạm → `AssertionError`, mặc định = lát 1 | layer: data/models | files: `lib/data/models/interest_terms.dart`, `test/data/models/interest_terms_test.dart` (mới) | → REQ-1.2, REQ-3.1, REQ-9
- [x] T2: `AppDatabase._version = 3`, `_addAdvancedInterest` dùng chung cho `_onCreate` và `_onUpgrade`; test nâng cấp **v2 → v3** giữ dòng lát 1 và cho mặc định, và bảng cài mới **giống hệt** bảng nâng cấp | layer: data/db | files: `lib/data/db/app_database.dart`, `test/data/app_database_upgrade_test.dart` | → REQ-9
- [x] T3: `DebtRepository` đọc/ghi 4 cột mới (thêm/đổi/gỡ tuỳ chọn); test khứ hồi sqflite ffi | layer: data/repositories | files: `lib/data/repositories/debt_repository.dart` (nếu cần), `test/data/repositories/debt_repository_test.dart` | → REQ-9
- [x] T4: Sao lưu: ghi khoá mới **chỉ khi khác mặc định** (khoản lát 1 ra đúng byte cũ), decode thiếu = mặc định, sai/vi phạm bất biến → `BackupError`; test khứ hồi qua SQLite | layer: data/backup | files: `lib/data/backup/backup_codec.dart`, `test/data/backup_codec_test.dart`, `test/data/repositories/backup_repository_test.dart` | → REQ-9.1
- [x] T5: Viết lại `interestBalance` thành vòng lặp sự kiện (state `P`, `C`, `U`, `nextCap`); **cả bộ test lát 1 xanh không sửa**; thêm test lãi kép (`AC-24`: `G × ((1+r)³ − 1)` cho 3 tháng tròn; không kép cho cùng số liệu nhỏ hơn) và trả một phần (`AC-53`: C trước, U sau, rồi gốc; phần đã trả không nhập gốc) | layer: utils | files: `lib/utils/debt_calc.dart`, `test/utils/debt_calc_interest_test.dart`, `test/utils/debt_calc_advanced_test.dart` (mới) | → REQ-1, REQ-1.1, REQ-4
- [x] T6: Lãi quá hạn riêng và mốc *từ hạn trả* trong engine; test `AC-07` (lãi 0 tới hết ngày hạn, chạy từ ngày sau, n ngày ⇒ n ngày), `AC-25` (đoạn trong hạn theo r₁, sau hạn theo r₂, **ranh giới hạn hôm nay**), trả trước hạn khi mốc *từ hạn trả* (trừ gốc, không lãi), hai chiều, trả dư với kép, thiếu hạn trả → `StateError` | layer: utils | files: `lib/utils/debt_calc.dart`, `test/utils/debt_calc_advanced_test.dart` | → REQ-2, REQ-3
- [x] T7: `DebtCalc.projectedInterest` (dựng `Debt` tạm rồi gọi `interestBalance`); test: **khớp từng số** với `interestBalance` của khoản thật cùng điều khoản (kép, quá hạn, từ hạn trả) | layer: utils | files: `lib/utils/debt_calc.dart`, `test/utils/debt_calc_advanced_test.dart` | → REQ-7
- [x] T8: `InterestDraft` thêm `compound`, `compoundAgreed`, `startsFrom`, `overdueRateText`, `overdueUnit`, `advancedCount`, `advancedError(dueDate)`, `summaryChips()`; `toTerms()` áp mọi điều kiện; `fromTerms`; test `AC-54`, `-55`, `-57`, khứ hồi mọi tổ hợp hợp lệ | layer: features | files: `lib/features/interest_core/interest_draft.dart`, `test/features/interest_core/interest_draft_test.dart` | → REQ-1.2, REQ-3.1, REQ-5.1, REQ-6
- [x] T9: `InterestAdvancedScreen` — nhóm *Lãi nâng cao*: lãi kép (mờ khi cố định) + xác nhận + cảnh báo; lãi quá hạn (ẩn khi *từ hạn trả*, cảnh báo trần); mốc; trả draft qua `pop` (cả nút back); widget test kể cả dark | layer: features | files: `lib/features/interest_core/interest_advanced_screen.dart` (mới), `test/features/interest_core/interest_advanced_screen_test.dart` (mới) | → REQ-5, REQ-5.1, REQ-5.2, REQ-5.3
- [x] T10: `InterestSection`: nút nâng cao + badge + chip tóm tắt (chỉ khi `isOn`), "Cố định" mờ khi kép, xem trước theo tuỳ chọn, cảnh báo lãi quá hạn, lỗi thiếu hạn trả; `describeInterestTerms` đủ tuỳ chọn; test | layer: features | files: `lib/features/interest_core/interest_section.dart`, `test/features/interest_core/interest_section_test.dart` | → REQ-5, REQ-6, REQ-7, REQ-8
- [x] T11: Nối vào `debt_entry_screen` và `debt_edit_screen`: chặn lưu khi `advancedError`, khoá sau lần trả đầu (`AC-58`), lưu đủ 4 trường; test | layer: features (wire-up) | files: `lib/features/debt_entry/debt_entry_screen.dart`, `lib/features/debt_edit/debt_edit_screen.dart`, `test/features/interest_core/*` | → REQ-3.1, REQ-5.1, REQ-8
- [x] T12: Docs: `BR-65` thêm câu thứ tự C → U → P; `BF-DEBT-04` trạng thái; `feature-status`; `specs/README`; `CLAUDE.md` số test | files: docs | → tất cả
- [x] T13: `dart analyze` sạch + `dart format` + `flutter test` toàn bộ + bấm tay trên máy ảo | files: — | → tất cả

## Session Log

- 2026-09-21: requirements → design → tasks → implement cùng phiên, theo yêu cầu chủ dự án ("làm nốt các phần còn lại").
- 2026-09-21: bấm tay trên máy ảo (DB v2 → v3 nâng cấp thật): xem trước kép 2.682.417,9452 = 10.000.000 × (1,02¹² − 1); lưu; sổ hiện gốc 10.000.000 + lãi 612.080; trả 1.000.000 → lãi 612.080 trả trước, 387.920 xuống gốc (`AC-53`); màn sửa khoá kèm lý do. **Tìm ra hai lỗi mà test đơn vị không thấy, đã sửa và có test hồi quy**: (1) xem trước nói "Nhập số tiền…" khi lãi kép chưa tick xác nhận (`toTerms()` null bị hiểu là thiếu số tiền); (2) tiêu đề nút "Tuỳ chọn nâng cao" bị cắt "…" khi có số đếm (`Flexible` + `Spacer` chia đôi chỗ trống). Cũng thêm: không xoá được Hạn trả của khoản đã khoá mà mốc *từ hạn trả* (nếu không `interestBalance` ném `StateError`); sao lưu từ chối khoản *từ hạn trả* không có hạn trả.
- **Chưa bấm tay trên máy ảo**: mốc *từ hạn trả* và lãi quá hạn (đã có test đơn vị + widget), sao lưu xuất/nhập với tuỳ chọn nâng cao, dark mode.
