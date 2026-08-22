---
description: /spec-new <feature_name> — tạo requirements.md cho 1 feature mới (Gate 1)
---

`<feature_name>` phải là snake_case và TRÙNG tên folder `lib/features/<feature_name>/`
mà tính năng này sẽ sống trong đó. Nếu tính năng nhỏ, xuyên nhiều features có sẵn
thay vì 1 folder riêng — vẫn đặt tên mô tả rõ phạm vi (xem ví dụ `due_date_badge`
trong `specs/_templates/requirements.md`).

## Bước 1 — Làm rõ yêu cầu

Nếu tôi chưa mô tả rõ tính năng trong hội thoại này, hỏi: nó làm gì, tác động
tới khái niệm nghiệp vụ nào (`Contact` / `Debt` / `Payment` — xem
[docs/domain_model.md](../../docs/domain_model.md)), tại sao cần.

Đọc [docs/roadmap_version.md](../../docs/roadmap_version.md) và
[docs/feature-status.md](../../docs/feature-status.md)'s "Known gaps" — tính năng
này đã được scope ở version nào chưa? Nếu nó đã có mô tả nghiệp vụ ở
[docs/domain_model.md](../../docs/domain_model.md), **không chép lại** — link sang
mục tương ứng và chỉ viết phần requirements riêng cho lát cắt implementation này.

⚠️ **Bắt buộc kiểm 3 điều với mọi feature chạm tới tiền hoặc trạng thái nợ** —
đây là 3 chỗ dự án này dễ sai nhất, xem [docs/domain_model.md](../../docs/domain_model.md):

1. **Chiều nợ**: requirement có phân biệt rõ `lend` (họ nợ mình — phải thu) và
   `borrow` (mình nợ họ — phải trả) chưa? Một requirement viết "khoản nợ" chung
   chung mà không nói chiều nào là **chưa xong**.
2. **Trả một phần**: hành vi khi khoản nợ mới trả một phần (`partial`) là gì?
   Đừng chỉ mô tả trạng thái "đã trả hết" / "chưa trả".
3. **Trả dư / trả quá hạn**: `Payment.amount` > số còn lại thì sao? Trả sau
   `dueDate` thì sao? Nếu feature không quan tâm, ghi rõ vào Out of Scope.

## Bước 2 — Tạo requirements.md

Copy `specs/_templates/requirements.md` (bỏ phần "Ví dụ đã điền" ở cuối, đó chỉ
để tham khảo chất lượng) vào `specs/<feature_name>/requirements.md`, điền nội
dung thật: Overview, User Stories, Acceptance Criteria theo EARS (REQ-1, REQ-1.1,
REQ-2...), Out of Scope, Open Questions.

## Bước 3 — DỪNG, chờ duyệt

In toàn bộ nội dung `requirements.md` vừa tạo, kèm mục "Open Questions" tách
riêng (kể cả khi trống — ghi rõ "không có" thay vì bỏ qua). **KHÔNG** tự động
tạo `design.md` hay chạy `/spec-design`. Chờ tôi xác nhận hoặc yêu cầu sửa.
