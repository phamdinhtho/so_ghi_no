---
description: /spec-design <feature_name> — tạo design.md map đúng kiến trúc thật của dự án (Gate 2)
---

**Precondition**: `specs/<feature_name>/requirements.md` tồn tại. Nếu không chắc
tôi đã duyệt nó chưa (không có xác nhận rõ ràng trong hội thoại), hỏi lại trước
khi tiếp tục.

## Bước 1 — Đọc bối cảnh

Đọc `specs/<feature_name>/requirements.md` **và file `BF-*` mà nó link tới**
(spec nghiệp vụ là nguồn sự thật về *làm cái gì*; design chỉ quyết *làm thế nào*),
cộng:
[docs/conventions.md](../../docs/conventions.md),
[docs/state.md](../../docs/state.md),
[docs/architecture.md](../../docs/architecture.md), và
[docs/domain_model.md](../../docs/domain_model.md) (bắt buộc nếu feature chạm
tới `Contact`/`Debt`/`Payment` hoặc bất kỳ giá trị tiền nào).

## Bước 2 — Sinh design.md

Copy `specs/_templates/design.md` vào `specs/<feature_name>/design.md`, điền map
đúng layer THẬT của dự án (layer-first, KHÔNG phải Clean Architecture):

- `data/models`, `data/repositories` — class cụ thể, CRUD-only, không interface
  trừu tượng, không import Riverpod (xem `.claude/commands/new-feature.md`).
- `providers/app_providers.dart` — `Provider`/`AsyncNotifier`/`StateProvider` theo
  decision tree ở `.claude/commands/new-controller.md`. **TUYỆT ĐỐI không đề xuất
  `@riverpod`/`riverpod_generator`** — dự án này không dùng codegen cho provider.
- `features/<feature_name>/` — screen + widgets, không router package.
- API Contract: **luôn** là "N/A — offline-only". Nếu design thấy cần gọi mạng →
  DỪNG, xem `docs/adr/0003-offline-only.md` trước khi đề xuất bất cứ điều gì.
- Error Handling: `try/catch` + `AppToast` (không phải `Either`/`Failure`).
- Requirements Traceability: bảng REQ-x → file/thành phần cụ thể. Giữ luôn cột
  `AC-*` từ `requirements.md` để chuỗi `AC-* → REQ-x → file` liền mạch — đó là
  thứ trả lời được câu "tiêu chí nghiệm thu này nằm ở dòng code nào".

**Không được** thêm `domain/` entity, usecase, hay abstract repository interface.
Nếu thấy requirements thực sự cần 1 trong các thứ đó (vd. logic quá phức tạp để
nhét vào 1 notifier) → DỪNG, giải thích tại sao, hỏi tôi thay vì tự quyết — đây là
thay đổi kiến trúc, không phải quyết định của 1 spec đơn lẻ.

## Bước 3 — Bắt buộc với mọi design chạm tới tiền

Ghi rõ trong design.md:

- Mọi giá trị tiền là `int` **đồng** — không `double`, không `num`. Xem `BR-01`
  trong
  [docs/business_specs/BR-registry.md](../../docs/business_specs/BR-registry.md)
  và [docs/adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md).
- Nếu feature hiển thị hay tính số dư: nêu rõ công thức dùng, và nó lấy từ
  `utils/debt_calc.dart` chứ không tự tính lại trong widget/notifier. Hai chỗ
  tính cùng một số dư theo hai cách là kiểu bug tốn nhất của app này.

## Bước 4 — Phát hiện thiếu sót

Nếu `requirements.md` thiếu, mơ hồ, hoặc mâu thuẫn với 1 convention đã có (vd. đòi
hỏi 1 pattern mà `docs/conventions.md` cấm) → DỪNG và hỏi tôi, không tự bịa ra
quyết định.

## Bước 5 — DỪNG, chờ duyệt

In toàn bộ `design.md`, chờ tôi duyệt trước khi chạy `/spec-tasks`.
