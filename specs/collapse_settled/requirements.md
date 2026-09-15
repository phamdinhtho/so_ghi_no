# Requirements — `collapse_settled`

> **Nghiệp vụ**: [`BF-OVW-05` — Gọn sổ: thu gọn thứ đã xong](../../docs/business_specs/BF-OVW-05-thu-gon-thu-da-xong.md)
> **Phủ các tiêu chí**: `AC-OVW-05-01` … `-11` (cả 11)
> **Để lại cho lát cắt sau**: không còn `AC-*` nào.
>
> Không có folder `lib/features/collapse_settled/` — đây là thay đổi xuyên hai màn
> đã có (Sổ nợ, sổ của một đối tác), cùng kiểu với ví dụ `due_date_badge` trong
> khuôn mẫu.

## Overview

Thu gọn **những thứ đã xong** dưới một dòng có đếm ở hai chỗ: Sổ nợ gom **người**
đã sạch nợ, sổ của một đối tác gom **khoản** đã tất toán. Mở ra bằng một chạm,
mở app lên thì thu gọn lại, và đang tìm kiếm thì không gom (`BR-47`). "Đã xong"
theo đúng định nghĩa `BR-48`.

**Dừng ở hiển thị.** Không đổi schema, không thêm model, không có thao tác ghi hay
xoá nào — mọi thứ đọc từ dữ liệu đã có. Vì sao tính năng tồn tại: xem `BF-OVW-05`.

Nằm trong bản app **`1.2.0+4`** (roadmap v1.3), làm trước `split_payment` để kịp
cửa sổ 14 ngày của closed testing — xem [docs/versioning.md](../../docs/versioning.md).

## User Stories

- Là **người dùng**, tôi muốn **thấy những người còn nợ ngay trên cùng**, để **không
  phải cuộn qua cả đống người đã trả xong** mới tới người cần đòi.
- Là **người dùng**, tôi muốn **phần đã xong vẫn còn đó và đếm được**, để **biết sổ
  không mất ai** và mở lại được khi cần làm bằng chứng.
- Là **người dùng**, tôi muốn **gõ tên một người là ra người đó**, để **không phải
  nhớ họ đã trả xong hay chưa** mới biết đi tìm ở đâu.

## Acceptance Criteria (EARS)

### Định nghĩa "đã xong" — dùng chung cho cả hai màn

**REQ-1**: WHEN hệ thống xét một **khoản nợ** THEN khoản đó SHALL là "đã xong" khi
và chỉ khi trạng thái là `đã tất toán` **và** số còn lại **đúng bằng 0** (không âm).

**REQ-1.1**: IF khoản nợ đang `chưa trả` hoặc `trả một phần` THEN khoản đó SHALL
**không** phải "đã xong", bất kể có quá hạn hay không.

**REQ-1.2**: IF khoản nợ đã tất toán **nhưng trả dư** (số còn lại âm) THEN khoản đó
SHALL **không** phải "đã xong".

**REQ-2**: WHEN hệ thống xét một **đối tác** THEN đối tác đó SHALL là "đã sạch nợ"
khi và chỉ khi họ có **ít nhất một** khoản nợ **và mọi** khoản của họ, ở **cả hai
chiều** `lend` và `borrow`, đều "đã xong" theo `REQ-1`.

**REQ-2.1**: IF đối tác **chưa có khoản nợ nào** THEN họ SHALL **không** phải "đã
sạch nợ" — kể cả khi hệ thống hiện đang ghi nhãn "sạch nợ" cạnh tên họ.

**REQ-2.2**: IF đối tác còn nợ ở **cả hai chiều** và hai chiều **bù trừ nhau về 0**
THEN họ SHALL **không** phải "đã sạch nợ". Quyết định dựa trên **từng khoản**, không
bao giờ dựa trên **số dư ròng**.

### Sổ nợ

**REQ-3**: WHILE bộ lọc là *tất cả* và ô tìm kiếm trống, hệ thống SHALL hiện các đối
tác **không** "đã sạch nợ" ở phần chính, và gom mọi đối tác "đã sạch nợ" vào **một**
nhóm đặt **sau** phần chính.

**REQ-3.1**: WHILE nhóm đang thu gọn, hệ thống SHALL hiện **một** dòng ghi rõ **số
người** trong nhóm, chạm vào thì mở ra.

**REQ-3.2**: IF không có đối tác nào "đã sạch nợ" trong danh sách đang xem THEN hệ
thống SHALL **không** hiện dòng nhóm nào — kể cả dòng ghi "0 người".

**REQ-4**: WHEN người dùng chạm dòng nhóm THEN hệ thống SHALL mở nhóm ra và hiện đủ
từng đối tác trong đó, mỗi dòng mở được sổ của người đó như mọi đối tác khác; chạm
lần nữa thì thu gọn lại, dòng đếm vẫn còn.

**REQ-5**: WHEN màn Sổ nợ được dựng lại sau khi **mở lại app** THEN nhóm SHALL ở
trạng thái **thu gọn** — trạng thái mở không được ghi nhớ.

**REQ-6**: WHILE ô tìm kiếm có từ khoá, hệ thống SHALL **không** gom: mọi đối tác
khớp từ khoá hiện ra như nhau trong cùng một danh sách, kể cả người "đã sạch nợ".

**REQ-7**: IF mọi đối tác có khoản nợ đều "đã sạch nợ" THEN hệ thống SHALL nói rõ ở
phần chính là **không còn ai nợ**, bằng câu **khác** câu của sổ trống, và vẫn hiện
dòng nhóm kèm số người.

**REQ-8**: WHEN một thao tác làm đối tác chuyển trạng thái — tất toán khoản cuối,
xoá lần trả, sửa số tiền gốc, xoá khoản — THEN hệ thống SHALL đưa đối tác vào hoặc
ra khỏi nhóm **ngay**, và số đếm của dòng nhóm SHALL đổi theo, không cần mở lại màn.

### Sổ của một đối tác

**REQ-9**: WHILE người dùng xem sổ của một đối tác, hệ thống SHALL hiện các khoản
**không** "đã xong" ở phần chính, và gom mọi khoản "đã xong" vào một nhóm thu gọn có
dòng ghi rõ **số khoản**, theo đúng quy tắc của `REQ-3.2`, `REQ-4`, `REQ-5`.

**REQ-9.1**: IF một khoản đã tất toán nhưng trả dư THEN hệ thống SHALL hiện khoản đó
ở **ngoài** nhóm thu gọn, luôn thấy được, và số đếm của nhóm SHALL **không** tính nó.

### Không đổi gì ngoài hiển thị

**REQ-10**: WHEN nhóm được mở hay thu gọn THEN mọi tổng ở Tổng quan, số dư của từng
đối tác, và số người / số khoản / số lần trả trong sổ SHALL **không** đổi.

**REQ-10.1**: WHEN nhóm đang thu gọn THEN Sổ nợ SHALL **không** coi đó là đang lọc —
dòng "đang xem bao nhiêu trên tổng bao nhiêu" của `BF-OVW-03` SHALL chỉ hiện khi có
tìm kiếm hoặc bộ lọc khác *tất cả*, như trước.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-OVW-05-01`, `-06` | `BR-48` định nghĩa khoản "đã xong" |
| REQ-1.1 | `AC-OVW-05-06` | `EC-03` — trả một phần luôn ở phần chính |
| REQ-1.2 | `AC-OVW-05-04` | `BR-48`, `BR-15` — trả dư không bị thu gọn |
| REQ-2 | `AC-OVW-05-01`, `-10` | `BR-48`, `EC-05` — xét cả hai chiều |
| REQ-2.1 | `AC-OVW-05-03` | `EC-01` — bẫy: nhãn "sạch nợ" hiện đang dùng chung cho "chưa có khoản" |
| REQ-2.2 | `AC-OVW-05-11` | bẫy số dư ròng; AC thêm 2026-09-15 theo Open Question 1 |
| REQ-3, REQ-3.1 | `AC-OVW-05-01` | `BR-47` |
| REQ-3.2 | `AC-OVW-05-01` | ca phủ định của `-01`; `AF-02` — các bộ lọc khác đã tự loại người sạch nợ nên nhóm rỗng, không hiện |
| REQ-4 | `AC-OVW-05-01` | "mở được bằng một chạm"; `AF-03` |
| REQ-5 | `AC-OVW-05-02` | `BR-47`, `AF-04` |
| REQ-6 | `AC-OVW-05-05` | `BR-47`, `AF-01` |
| REQ-7 | `AC-OVW-05-08` | `EC-06` |
| REQ-8 | `AC-OVW-05-07` | `AF-05`, `EC-07` |
| REQ-9 | `AC-OVW-05-06` | |
| REQ-9.1 | `AC-OVW-05-04` | "khoản trả dư cũng không bị thu gọn trong sổ của họ" |
| REQ-10 | `AC-OVW-05-09` | `BR-34`, `EC-08` |
| REQ-10.1 | `AC-OVW-05-09` | thu gọn không phải lọc — không bật dòng "bao nhiêu trên tổng bao nhiêu" |

## Out of Scope

- **Không xoá, không ẩn hẳn, không lưu trữ.** Không có thao tác ghi nào (`BR-08`).
- **Không thu gọn danh sách lần trả** trong chi tiết một khoản — xem Open Questions.
- **Không đổi nhãn "sạch nợ"** cạnh tên đối tác chưa có khoản nào; nhãn đó giữ như
  cũ, lát cắt này chỉ không **gom** họ (`REQ-2.1`).
- **Không ghi nhớ** trạng thái mở/thu gọn ở đâu cả — không cài đặt, không bảng mới.
- **Không đổi thứ tự** trong phần chính của Sổ nợ (vẫn xếp theo số tiền lớn nhất)
  và của sổ đối tác.
- **Không đổi chế độ "Chọn để tất toán"** (`BF-PAY-02`): nhóm thu gọn chỉ chứa thứ đã
  xong, vốn không có gì để chọn.

Bốn tình huống bắt buộc rà với mọi feature chạm trạng thái nợ — **đã rà, đều nằm
trong phạm vi**:

| Tình huống | Ở đâu |
|---|---|
| Trả một phần | `REQ-1.1` — luôn ở phần chính |
| Trả dư | `REQ-1.2`, `REQ-9.1` — không bao giờ bị thu gọn |
| Trả sau hạn | Khoản trả xong muộn là "đã xong" như mọi khoản khác (`BR-16`); không có hành vi riêng nên không có `REQ` riêng |
| Cùng người nợ hai chiều | `REQ-2`, `REQ-2.2` — xét từng khoản ở cả hai chiều, không dùng số dư ròng |

## Open Questions

1. ✅ **ĐÃ XONG 2026-09-15** — `REQ-2.2` (bù trừ về 0) từng chỉ trace gián tiếp về
   `-10`. Chủ dự án duyệt, đã thêm `AC-OVW-05-11` vào `BF-OVW-05`. Không còn `REQ-x`
   nào mồ côi hay gián tiếp.

2. 🟡 **Không chặn lát cắt** — "lịch sử nợ" tester nói có phải **danh sách lần trả**
   trong một khoản không? Hỏi lại tester song song. Nếu đúng thì làm lát cắt sau;
   lát cắt này giữ nguyên phạm vi (Out of Scope đã ghi).
