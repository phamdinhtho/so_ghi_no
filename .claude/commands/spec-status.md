---
description: /spec-status — tổng quan tiến độ mọi feature spec
---

## Bước 0 — Chạy script đếm trước

```bash
node scripts/spec-status.js
```

Script **đếm** checkbox, không **đọc hiểu** — nó chính xác hơn việc tự đọc 20
file rồi cộng nhẩm. Lấy con số từ script làm nguồn sự thật cho cột
`tasks done/total`; phần suy luận bên dưới mới là việc của bạn. Nếu số của bạn
lệch số của script, script đúng.

## Bước 1 — Quét specs/

Với mỗi `specs/<feature_name>/` (bỏ qua `_templates/`): xác định phase hiện tại
theo file nào tồn tại —

| File tồn tại | Phase |
|---|---|
| chỉ `requirements.md` | requirements (chờ duyệt design) |
| + `design.md` | design (chờ duyệt tasks) |
| + `tasks.md`, chưa task nào `[x]` | tasks generated (chưa implement) |
| + có ít nhất 1 `[x]`, chưa hết | implementing |
| tất cả task `[x]` | done |

In bảng: `feature | phase | tasks done/total | task kế tiếp (task [ ] đầu tiên)`.

## Bước 2 — Đối chiếu với code thật

So `specs/*/` với `lib/features/*/`:

- `lib/features/<name>/` tồn tại nhưng không có `specs/<name>/` tương ứng →
  cảnh báo "có code, không có spec" (có thể do tính năng này có trước khi áp
  dụng workflow này, hoặc bị bỏ qua — không phải lỗi tự động, chỉ để tôi biết).
- `specs/<name>/` có `tasks.md` với task `[x]` nhưng
  `lib/features/<name>/` không tồn tại → cảnh báo "spec nói đã implement
  nhưng không thấy code" (có thể task đó không tạo folder feature riêng, như
  ví dụ `due_date_badge` — kiểm tra design.md's "features/" section trước khi
  báo là bất thường thật sự).

## Bước 3 — Đối chiếu feature-status.md

`docs/feature-status.md` được cập nhật **bằng tay** ở task cuối của mỗi feature
(xem `.claude/commands/spec-implement.md` bước 3.5) — nên nó là file dễ lệch
nhất trong repo. Nếu 1 feature `done` theo `tasks.md` nhưng `feature-status.md`
vẫn ghi chưa xong (hoặc ngược lại), báo rõ đó là **lệch tài liệu**, và nói dòng
nào cần sửa. Đừng tự sửa trong `/spec-status` — đây là lệnh chỉ-đọc.
