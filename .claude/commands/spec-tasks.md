---
description: /spec-tasks <feature_name> — chia design.md thành task nhỏ, có thứ tự (Gate 3)
---

**Precondition**: `specs/<feature_name>/design.md` tồn tại và đã duyệt (hỏi lại
nếu không chắc).

## Bước 1 — Đọc bối cảnh

Đọc `specs/<feature_name>/design.md` và
[docs/testing.md](../../docs/testing.md) (mocktail + `ProviderContainer`
overrides pattern của dự án).

## Bước 2 — Sinh tasks.md

Copy `specs/_templates/tasks.md` vào `specs/<feature_name>/tasks.md`. Mỗi task:

- Đủ nhỏ để hoàn thành trong **1 lượt** `/spec-implement`.
- Có checkbox `[ ]`, ID (`T1`, `T2`...), layer, đường dẫn file cụ thể sẽ
  tạo/sửa, và tham chiếu `→ REQ-x`.
- Thứ tự cố định: `data/models` → `data/db` (migration) → `data/repositories`
  → `utils` (nếu có logic tính toán) → `providers` → `features`
  (screen/widgets) → test → wire-up (nav entry point, `build_runner` nếu có
  `@freezed` mới/sửa).
- Task cuối cùng LUÔN là: `dart analyze` + `flutter test` (+ `build_runner`
  nếu cần) — tất cả pass.

**Nếu feature có bất kỳ phép tính tiền hay trạng thái nợ**: phải có ít nhất 1
task test riêng cho `utils/debt_calc.dart` với các case biên — trả một phần,
trả đúng bằng số còn lại, **trả dư**, khoản nợ 0 đồng, và cả hai chiều
`lend`/`borrow`. Test qua widget không thay được test này.

Test task bám theo [docs/testing.md](../../docs/testing.md) — mocktail cho
repository/service, `ProviderContainer` với override cho notifier/provider,
sqflite ffi in-memory cho repository.

Giữ nguyên mục "## Session Log" trống ở cuối file.

## Bước 3 — DỪNG

In toàn bộ `tasks.md`. Không tự động chạy `/spec-implement`.
