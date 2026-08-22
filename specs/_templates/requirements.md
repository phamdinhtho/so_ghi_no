<!--
TEMPLATE — specs/<feature_name>/requirements.md
Tạo bởi /spec-new <feature_name>. Feature name = snake_case, TRÙNG tên folder
lib/features/<feature_name>/ mà tính năng này sẽ sống trong đó.

QUAN TRỌNG — hai tầng spec, đừng nhầm:

  docs/business_specs/BF-*.md   nghiệp vụ, lâu dài, KHÔNG nhắc code
  specs/<feature>/              implementation, theo session, CÓ nhắc code

File này thuộc tầng dưới. Nó KHÔNG chép lại nội dung BF-* — nó link sang, rồi
chỉ viết phần riêng của lát cắt implementation này, và trace từng REQ-x về
AC-* của file BF-* đó. Một BF-* có thể chia thành nhiều specs/<feature>/.

Bỏ phần "Ví dụ đã điền" ở cuối khi tạo file thật.
-->

# Requirements — `<feature_name>`

> **Nghiệp vụ**: `BF-<NHÓM>-<NN>` — `<tên tính năng>`
> (thay bằng link thật tới file trong
> [docs/business_specs/](../../docs/business_specs/README.md))
> **Phủ các tiêu chí**: `AC-<NHÓM>-<NN>-01`, `-02`, ...
> **Để lại cho lát cắt sau**: `AC-<NHÓM>-<NN>-05`, ... *(hoặc "không còn")*

## Overview

1 đoạn ngắn: lát cắt implementation này làm gì và **dừng ở đâu**. Cái "vì sao"
đã có ở file `BF-*` — đừng chép lại, link là đủ.

## User Stories

- Là **người dùng**, tôi muốn **<goal>** để **<benefit>**.

## Acceptance Criteria (EARS)

Mỗi tiêu chí có ID để `tasks.md` tham chiếu ngược (`→ REQ-x`). Dùng đúng 1
trong 3 dạng EARS:

- `WHEN <sự kiện> THEN hệ thống SHALL <hành vi>`
- `IF <điều kiện> THEN hệ thống SHALL <hành vi>`
- `WHILE <trạng thái> hệ thống SHALL <hành vi>`

Khác gì với `AC-*` ở file `BF-*`? `AC-*` là nghiệm thu **nghiệp vụ** (Given/When/
Then, không nhắc màn hình). `REQ-x` dưới đây là hành vi **hệ thống** cụ thể mà
code phải có, đủ chi tiết để `design.md` map vào file thật.

**REQ-1**: WHEN ... THEN hệ thống SHALL ...
**REQ-1.1**: IF ... THEN hệ thống SHALL ... *(sub-case của REQ-1)*
**REQ-2**: ...

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-<NHÓM>-<NN>-01` | |
| REQ-2 | `AC-<NHÓM>-<NN>-02`, `-03` | |

Một `REQ-x` không trace về `AC-*` nào là **scope creep**, hoặc dấu hiệu file
`BF-*` thiếu một tiêu chí. Cả hai đều phải nói ra ở "Open Questions", không
được lặng lẽ giữ.

## Out of Scope

- Liệt kê rõ những gì lát cắt này **không** làm, để tránh scope creep khi
  implement (xem `.claude/commands/review.md`'s "Spec Compliance").
- Với feature chạm tới tiền: nếu **không** xử lý trả dư / trả một phần / trả
  quá hạn / nợ hai chiều cùng người, phải ghi ở đây. Im lặng về chúng bị coi
  là chưa rà soát, không phải là "ngoài phạm vi".

## Open Questions

- Câu hỏi chưa có câu trả lời — liệt kê ở đây, đừng tự đoán rồi viết vào
  Acceptance Criteria. `/spec-new` sẽ DỪNG và chờ trả lời trước khi sang
  `/spec-design`. Nếu không có câu hỏi nào, ghi rõ "*(không có)*" — đừng để
  trống gây hiểu nhầm là chưa rà soát.

---

## Ví dụ đã điền (chuẩn chất lượng — feature thật trong roadmap v1.1)

> Nghiệp vụ: `BF-DEBT-03` — Hạn trả & cảnh báo quá hạn.
> Feature name: `due_date_badge`.

### Overview

`Debt.dueDate` đã được lưu từ v1.0 (`BF-DEBT-01` AC-05) nhưng chưa hiển thị ở
đâu ngoài màn hình chi tiết khoản nợ. Lát cắt này hiển thị hạn trả và trạng
thái quá hạn ở các nơi khoản nợ xuất hiện dưới dạng một dòng danh sách. **Dừng
ở hiển thị** — phần thông báo đẩy thuộc `BF-RMD-01`, không thuộc lát cắt này.

### Acceptance Criteria

**REQ-1**: WHEN một dòng khoản nợ được render và khoản đó có `dueDate` THEN hệ
thống SHALL hiển thị hạn trả đó dưới dạng `dd/MM`.

**REQ-1.1**: IF khoản nợ không có `dueDate` THEN hệ thống SHALL không hiển thị
chỗ trống nào cho hạn trả — không phải hiển thị dấu gạch hay "—".

**REQ-2**: WHEN một khoản nợ chưa tất toán và `dueDate` sớm hơn ngày hôm nay
THEN hệ thống SHALL hiển thị badge *quá hạn* kèm số ngày quá hạn.

**REQ-2.1**: IF khoản nợ đó cũng đang ở trạng thái `trả một phần` THEN hệ thống
SHALL hiển thị badge *quá hạn*, không phải badge *trả một phần*.

**REQ-2.2**: IF `dueDate` đúng bằng ngày hôm nay THEN hệ thống SHALL KHÔNG hiển
thị badge *quá hạn*.

**REQ-3**: WHEN một khoản nợ đã tất toán THEN hệ thống SHALL không hiển thị
badge *quá hạn* kể cả khi `dueDate` đã qua.

### Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-1.1 | `AC-DEBT-03-01` | |
| REQ-2, REQ-2.2 | `AC-DEBT-03-02`, `AC-DEBT-03-03` | ranh giới "đến hạn hôm nay" |
| REQ-2.1 | `AC-DEBT-03-04` | BR-19: quá hạn thắng |
| REQ-3 | `AC-DEBT-03-05` | BR-16 |

### Out of Scope

- Không gửi thông báo đẩy — đó là `BF-RMD-01`.
- Không thêm cách lọc "chỉ xem quá hạn" — đó là `BF-OVW-03`.
- Không xử lý trả dư ở lát cắt này: một khoản trả dư là `đã tất toán`, nên
  REQ-3 đã phủ nó. Ghi ra để rõ là đã rà soát, không phải bỏ sót.

### Open Questions

*(không có — dữ liệu đã có sẵn trong DB từ v1.0, đây thuần là việc hiển thị)*
