---
description: /spec-new <feature_name> — tạo requirements.md cho 1 feature mới (Gate 1)
---

`<feature_name>` phải là snake_case và TRÙNG tên folder `lib/features/<feature_name>/`
mà tính năng này sẽ sống trong đó. Nếu tính năng nhỏ, xuyên nhiều features có sẵn
thay vì 1 folder riêng — vẫn đặt tên mô tả rõ phạm vi (xem ví dụ `due_date_badge`
trong `specs/_templates/requirements.md`).

## Bước 1 — Tìm mã `BF-*` tương ứng

**Đây là bước không được bỏ.** Mọi tính năng đều phải có một mã nghiệp vụ trước
khi có spec implementation. Mở
[docs/business_specs/README.md](../../docs/business_specs/README.md) và xác định
một trong ba trường hợp:

| Tình huống | Làm gì |
|---|---|
| Đã có file `BF-*` (trạng thái 📄) | Đọc nó. `requirements.md` sẽ link về mã đó và trace REQ-x → AC-x. |
| Đã có mã nhưng **chưa có file** (⬜) | DỪNG. Viết file `BF-*` trước (copy `docs/business_specs/_template.md`, đủ 10 mục), rồi mới quay lại `/spec-new`. |
| Chưa có mã nào phù hợp | DỪNG. Bàn với tôi để đặt mã mới + thêm dòng vào bảng danh mục, rồi viết file `BF-*`. |

Lý do cứng rắn ở đây: `specs/<feature>/` là spec **cấp code**, sống theo session.
Nếu nó là nơi duy nhất ghi *vì sao* tính năng tồn tại thì cái "vì sao" đó chết
cùng session. Tầng `BF-*` giữ phần đó.

## Bước 2 — Làm rõ phạm vi lát cắt

Nếu tôi chưa mô tả rõ trong hội thoại này, hỏi: lát cắt implementation này phủ
**những `AC-*` nào** của file `BF-*` đó (một `BF-*` có thể chia thành nhiều
`specs/<feature>/`), và tác động tới khái niệm nghiệp vụ nào (`Contact` / `Debt`
/ `Payment` — xem [docs/domain_model.md](../../docs/domain_model.md)).

Đọc [docs/roadmap_version.md](../../docs/roadmap_version.md) — tính năng này
được scope ở version nào. **Không chép lại** nội dung `BF-*` hay
`domain_model.md` vào `requirements.md` — link sang.

## Bước 3 — Kiểm 3 điều bắt buộc

⚠️ Với mọi feature chạm tới tiền hoặc trạng thái nợ —
đây là 3 chỗ dự án này dễ sai nhất, xem [docs/domain_model.md](../../docs/domain_model.md):

1. **Chiều nợ**: requirement có phân biệt rõ `lend` (họ nợ mình — phải thu) và
   `borrow` (mình nợ họ — phải trả) chưa? Một requirement viết "khoản nợ" chung
   chung mà không nói chiều nào là **chưa xong**.
2. **Trả một phần**: hành vi khi khoản nợ mới trả một phần (`partial`) là gì?
   Đừng chỉ mô tả trạng thái "đã trả hết" / "chưa trả".
3. **Trả dư / trả quá hạn**: `Payment.amount` > số còn lại thì sao? Trả sau
   `dueDate` thì sao? Nếu feature không quan tâm, ghi rõ vào Out of Scope.

## Bước 4 — Tạo requirements.md

Copy `specs/_templates/requirements.md` (bỏ phần "Ví dụ đã điền" ở cuối, đó chỉ
để tham khảo chất lượng) vào `specs/<feature_name>/requirements.md`, điền nội
dung thật: Overview (có link `BF-*`), User Stories, Acceptance Criteria theo EARS
(REQ-1, REQ-1.1, REQ-2...), **bảng trace REQ-x → AC-x**, Out of Scope,
Open Questions.

Mỗi `REQ-x` phải trace về **ít nhất một** `AC-*` của file `BF-*`. Một `REQ-x`
không trace về đâu được là một trong hai thứ: scope creep, hoặc dấu hiệu file
`BF-*` còn thiếu một tiêu chí. Cả hai đều phải nói ra, không được lặng lẽ giữ.

Ngược lại, không cần phủ hết `AC-*` trong một lát cắt — nhưng phải ghi rõ những
`AC-*` nào để lại cho lát cắt sau.

## Bước 5 — DỪNG, chờ duyệt

In toàn bộ nội dung `requirements.md` vừa tạo, kèm mục "Open Questions" tách
riêng (kể cả khi trống — ghi rõ "không có" thay vì bỏ qua). **KHÔNG** tự động
tạo `design.md` hay chạy `/spec-design`. Chờ tôi xác nhận hoặc yêu cầu sửa.
