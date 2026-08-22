---
description: /spec-implement <feature_name> [task_id] — implement đúng 1 task
---

## Bước 1 — Xác định task

Nếu không có `task_id`, tìm task `[ ]` đầu tiên (chưa tick) trong
`specs/<feature_name>/tasks.md`, theo đúng thứ tự trong file (không nhảy cóc
sang task sau nếu task trước còn `[ ]`, trừ khi user chỉ định `task_id` rõ ràng).

## Bước 2 — Đọc bối cảnh trước khi code

Đọc `specs/<feature_name>/requirements.md`, `design.md`, `tasks.md`, và mục
"Rules" trong [CLAUDE.md](../../CLAUDE.md). Nếu task này chạm tới tiền hoặc
trạng thái nợ, đọc thêm các mã `BR-*` mà `design.md` dẫn, ở
[docs/business_specs/BR-registry.md](../../docs/business_specs/BR-registry.md).

Implement **ĐÚNG 1 TASK** — không tiện tay làm luôn task kế tiếp dù đơn giản.

## Bước 3 — Definition of Done

1. Code tuân thủ Rules trong CLAUDE.md (repository pattern, tiền là `int` đồng,
   `@freezed` cho model mới, `const`, `context.mounted` guard sau `await`,
   dispose controller/subscription, không `dynamic` tuỳ tiện...).
2. `dart analyze` không lỗi.
3. Test liên quan đến task này pass (`flutter test <path>` nếu biết rõ file, không
   cần chạy toàn bộ suite cho mỗi task nhỏ).
4. Tick `[x]` task đó trong `tasks.md`, kèm 1 ghi chú ngắn NẾU có quyết định lệch
   khỏi `design.md` (vd. đặt helper ở chỗ khác vì lý do X).
5. **Nếu đây là task CUỐI CÙNG của feature** (sau khi tick, không còn task `[ ]`
   nào): cập nhật **hai** chỗ, không phải một —
   - `docs/feature-status.md`: đổi trạng thái mã `BF-*` tương ứng và điền con trỏ
     code thật.
   - `docs/business_specs/README.md`: đổi trạng thái dòng đó sang `✅ đã ship`
     **chỉ khi** lát cắt này phủ hết `AC-*` của mã đó. Nếu còn `AC-*` chưa làm,
     giữ `📄` và ghi rõ còn thiếu tiêu chí nào.

   Đây là bước duy nhất chặn hai file đó lệch với code; bỏ qua là chúng lệch
   ngay. Nếu feature không map vào mã `BF-*` nào (vd. refactor thuần), ghi 1
   dòng và bỏ qua bước này.

## Bước 4 — Nếu buộc phải lệch design.md

DỪNG, giải thích rõ tại sao design.md hiện tại không đi được, chờ tôi quyết định.
Chỉ sửa `design.md` nếu tôi đồng ý với hướng lệch đó — không tự sửa design.md rồi
tiếp tục code trong cùng 1 lượt.

## Bước 5 — Cập nhật Session Log & báo cáo

Thêm 1 dòng vào `tasks.md`'s "## Session Log": task nào vừa xong, còn lại bao
nhiêu, có gì cần lưu ý cho lượt sau. Báo cáo ngắn gọn đã làm gì, rồi hỏi tôi có
muốn tiếp tục task kế tiếp không (không tự động chạy tiếp).
