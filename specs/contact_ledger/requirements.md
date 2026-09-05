# Requirements — `contact_ledger`

> **Nghiệp vụ**: [`BF-OVW-02`](../../docs/business_specs/BF-OVW-02-so-no-theo-doi-tac.md)
> — Sổ nợ theo đối tác
> **Phủ các tiêu chí**: `AC-OVW-02-01`, `-02`, `-03`, `-04`, `-05`, `-06`, `-07`,
> `-09`, và **một nửa** `-08` (xem Overview)
> **Để lại cho lát cắt sau**: nửa còn lại của `AC-OVW-02-08` — hành vi *ghi* lần
> trả thuộc [`BF-PAY-01`](../../docs/business_specs/BF-PAY-01-ghi-lan-tra-no.md);
> `AF-03` (form ghi nợ / ghi trả) thuộc `BF-DEBT-01` / `BF-PAY-01`

## Overview

Lát cắt này dựng **hai màn hình chi tiết** mà `BF-OVW-02` Main Flow bước 2–5 mô
tả: `ContactLedgerScreen` (sổ của một đối tác — số dư ròng, hai tổng thành phần,
danh sách khoản nợ) và `DebtDetailScreen` (một khoản nợ — gốc / đã trả / còn lại
/ ngày / hạn / ghi chú + toàn bộ lần trả của nó). Danh sách đối tác ở
`lib/features/contacts/contacts_screen.dart` đã tồn tại và **không** thuộc lát
cắt này; ở đây chỉ nối một cú chạm từ dòng đối tác sang màn hình mới.

Luồng **chỉ đọc** (`BF-OVW-02` mục 7). Không có form nào trong lát cắt này. Về
`AC-OVW-02-08`, lát cắt này chịu trách nhiệm **nửa "cập nhật ngay"**: mọi con số
trên hai màn hình phải là giá trị dẫn xuất từ provider đang được `watch`, nên khi
`BF-PAY-01` ghi một lần trả thì màn hình này đổi số không cần rời đi. Nửa "ghi
lần trả" là của `BF-PAY-01`.

Cái *vì sao* nằm ở file `BF-OVW-02` mục 1 — không chép lại ở đây.

## User Stories

- Là **người dùng**, tôi muốn mở sổ của đúng một người trong lúc đang nói chuyện
  với họ để trả lời được "còn nợ bao nhiêu" bằng một con số.
- Là **người dùng**, tôi muốn thấy **từng khoản và từng lần trả có ngày tháng**
  để khi có tranh chấp thì có bằng chứng, không chỉ có số dư.
- Là **người dùng có nợ hai chiều với cùng một người**, tôi muốn thấy **cả hai
  tổng thành phần** để không bị con số bù trừ làm hiểu sai là đã hết nợ.
- Là **người dùng đã trả xong một khoản**, tôi muốn khoản đó **vẫn xem được** để
  chứng minh "tôi đã trả rồi".

## Acceptance Criteria (EARS)

**REQ-1**: WHEN người dùng mở sổ của một đối tác THEN hệ thống SHALL hiển thị tên
đối tác đó và **số dư ròng của riêng người đó**, kèm chiều thể hiện bằng dấu và
bằng chữ — không chỉ bằng màu.

**REQ-1.1**: WHEN số dư ròng của đối tác được hiển thị THEN nó SHALL là giá trị do
`utils/debt_calc.dart` trả về, và SHALL bằng đúng con số mà danh sách đối tác và
màn hình tổng quan hiển thị cho cùng dữ liệu — không có phép tính tiền thứ hai ở
notifier, ở SQL hay trong `build()`.

**REQ-1.2**: WHILE bất kỳ nguồn nào trong ba nguồn (đối tác / khoản nợ / lần trả)
còn đang tải, hệ thống SHALL hiển thị trạng thái đang tải và SHALL **không** hiển
thị một số dư tính trên dữ liệu chưa đủ.

**REQ-2**: IF đối tác vừa còn khoản *phải thu* chưa tất toán vừa còn khoản *phải
trả* chưa tất toán (cả hai tổng thành phần đều lớn hơn 0) THEN hệ thống SHALL
hiển thị **cả hai tổng thành phần** bên cạnh số dư ròng.

**REQ-2.1**: IF số dư ròng bằng 0 mà cả hai tổng thành phần đều lớn hơn 0 THEN
câu chữ đi kèm SHALL nói rõ đây là **bù trừ**, và SHALL **không** dùng chữ "sạch
nợ" hay "đã tất toán".

**REQ-3**: WHEN sổ của một đối tác mở THEN hệ thống SHALL liệt kê **mọi** khoản nợ
của đối tác đó, chia hai nhóm — "còn nợ" trước, "đã tất toán" sau — mỗi nhóm sắp
theo ngày phát sinh giảm dần; khoản đã tất toán SHALL không bị ẩn sau một bộ lọc.

**REQ-3.1**: WHEN một dòng khoản nợ được render THEN nó SHALL hiển thị chiều nợ,
**số còn lại** của khoản đó và trạng thái của khoản đó.

**REQ-3.2**: WHEN chiều nợ hiển thị trên một dòng THEN nó SHALL được mã hoá bằng
ít nhất hai thứ ngoài màu (dấu `+`/`−` và nhãn hoặc icon), để phân biệt được hai
chiều ngay khi nhìn mà không phải mở từng khoản.

**REQ-3.3**: WHILE đối tác có rất nhiều khoản nợ, hệ thống SHALL dựng dòng theo
kiểu lazy (chỉ dòng đang thấy) và SHALL **không** tính lại các tổng theo từng
dòng.

**REQ-4**: IF một khoản chưa tất toán có hạn trả và hạn đó **trước** ngày hôm nay
THEN dòng của khoản đó SHALL hiển thị trạng thái *quá hạn*, kể cả khi khoản đó
đang ở trạng thái *trả một phần*.

**REQ-4.1**: IF hạn trả của một khoản đúng bằng ngày hôm nay THEN hệ thống SHALL
**không** hiển thị *quá hạn* cho khoản đó.

**REQ-4.2**: IF một khoản đã tất toán mà hạn trả đã qua THEN hệ thống SHALL
**không** hiển thị *quá hạn* cho khoản đó.

**REQ-5**: WHEN người dùng chọn một khoản nợ trong sổ của đối tác THEN hệ thống
SHALL mở chi tiết khoản đó, hiển thị: gốc, đã trả, còn lại, ngày phát sinh, hạn
trả (hoặc nói rõ *không có hạn* khi khoản không có hạn), ghi chú, và trạng thái.

**REQ-6**: IF một khoản của đối tác đã **trả dư** THEN số dư của đối tác SHALL
**không** bị số âm của khoản đó kéo xuống — khoản đã tất toán không đóng góp vào
tổng nào.

**REQ-6.1**: WHEN chi tiết của một khoản đã trả dư mở THEN "còn lại" SHALL hiển
thị là **số âm**, không kẹp về 0, kèm một nhãn bằng chữ nói rõ khoản đó đã trả
dư. REQ-6 và REQ-6.1 SHALL cùng đúng trên cùng một bộ dữ liệu.

**REQ-7**: WHILE người dùng đang ở một trong hai màn hình này, WHEN một lần trả
của đối tác đó được ghi, sửa hoặc xoá ở bất kỳ đâu trong app THEN số dư, hai tổng
thành phần, số còn lại và trạng thái của khoản SHALL cập nhật ngay trên màn hình
đang mở, không cần rời đi rồi vào lại.

**REQ-8**: IF tên đối tác dài hơn chỗ dành cho nó THEN hệ thống SHALL cắt gọn tên
(một dòng, ellipsis) và SHALL **không** đẩy số dư ra khỏi màn hình.

**REQ-9**: IF đối tác đang mở (hoặc khoản nợ đang mở) không còn tồn tại trong dữ
liệu THEN hệ thống SHALL rời màn hình đó, và SHALL **không** hiển thị số dư của
một người hay một khoản không còn tồn tại.

**REQ-9.1**: IF nguồn dữ liệu đang ở trạng thái *đang tải* hoặc *lỗi* THEN hệ
thống SHALL **không** coi đó là "đã bị xoá" và SHALL không rời màn hình.

**REQ-10**: WHEN chi tiết một khoản nợ mở THEN hệ thống SHALL liệt kê **toàn bộ**
lần trả của khoản đó, mỗi lần kèm **ngày** và **số tiền**, sắp theo ngày giảm
dần.

**REQ-10.1**: IF khoản nợ chưa có lần trả nào THEN hệ thống SHALL hiển thị câu
chữ riêng cho trường hợp đó, khác câu chữ của REQ-11 và REQ-12.

**REQ-11**: IF đối tác chưa có khoản nợ nào THEN hệ thống SHALL hiển thị trạng
thái rỗng mời ghi khoản nợ đầu tiên **cho chính người đó** (câu chữ có nêu tên
người đó), và câu chữ này SHALL khác trạng thái rỗng toàn cục của sổ ("chưa có ai
trong sổ").

**REQ-12**: IF đối tác có khoản nợ nhưng **mọi khoản đã tất toán** THEN số dư
SHALL là 0, danh sách SHALL vẫn hiện các khoản đã tất toán, và câu chữ đi kèm
SHALL khác **cả** REQ-11 (chưa có khoản nào) **và** REQ-2.1 (bù trừ).

**REQ-13**: WHEN người dùng chạm một dòng đối tác trong danh sách sổ nợ THEN hệ
thống SHALL mở sổ của đúng đối tác đó, truyền **`contactId`** (không truyền object
`Contact`), để màn hình luôn đọc dữ liệu mới nhất chứ không giữ một bản chụp cũ.

**REQ-14** (`AF-03`, thêm 2026-09-05): WHEN người dùng đang ở sổ của một đối tác
THEN hệ thống SHALL có một hành động **thấy được** (nút có nhãn chữ + tooltip,
không phải cử chỉ ẩn) để ghi một khoản nợ mới cho **chính người đó**.

**REQ-14.1**: WHEN hành động ở REQ-14 được chọn THEN hệ thống SHALL mở đúng form
ghi khoản nợ của `BF-DEBT-01` với **đối tác đã chọn sẵn** là người đang xem, và
**chiều nợ còn trống** (không đoán chiều — `AC-DEBT-01-03`). Chỉ truyền
`contactId`, không truyền object `Contact` (cùng lý do REQ-13).

**REQ-14.2**: IF đối tác chưa tải xong, hoặc không còn tồn tại, hoặc người dùng
đang ở chế độ chọn để tất toán (`BF-PAY-02`) THEN hành động ở REQ-14 SHALL
**không hiện** — một form mở ra cho "không ai" tệ hơn không có nút.

**REQ-14.3**: WHEN trạng thái rỗng của REQ-11 hiển thị THEN nó SHALL kèm cùng
hành động đó ngay trong trạng thái rỗng (chỗ đã để trống có chủ ý từ lát cắt
2026-08-22).

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-1.1 | `AC-OVW-02-01` | `BR-01`, `BR-04`; một công thức duy nhất, dùng chung với `BF-OVW-01` (mục 9) |
| REQ-1.2 | `AC-OVW-02-01`, `AC-OVW-02-08` | `docs/state.md` — chờ đủ mọi nguồn trước khi báo một tổng |
| REQ-2 | `AC-OVW-02-02`, `AC-OVW-02-03` | `BR-07`, `BR-21`; Main Flow bước 3, `AF-01` |
| REQ-2.1 | `AC-OVW-02-03` | `EC-02` — "0 đ" một mình bị đọc thành sạch nợ |
| REQ-3 | `AC-OVW-02-01`, `AC-OVW-02-05` | `AF-02` — khoản đã tất toán là bằng chứng, phải xem được |
| REQ-3.1 | `AC-OVW-02-01` | Main Flow bước 4 |
| REQ-3.2 | `AC-OVW-02-01`, `AC-OVW-02-02` | `AF-01`, `BR-03`; chiều không bao giờ chỉ là màu |
| REQ-3.3 | `EC-04` | ⚠️ **không trace được về `AC-*` nào** — Open Questions #1 |
| REQ-4 | `AC-OVW-02-06` | `BR-14`, `BR-19`, `EC-06` — quá hạn thắng *trả một phần* |
| REQ-4.1 | `AC-OVW-02-06` | `BR-20` — đến hạn hôm nay chưa phải quá hạn |
| REQ-4.2 | `AC-OVW-02-05`, `AC-OVW-02-06` | `BR-16` — tất toán thì thoát cảnh báo hạn |
| REQ-5 | `AC-OVW-02-07`, `AC-OVW-02-09` | Main Flow bước 5; `BR-11` cho hạn trả `null` |
| REQ-6 | `AC-OVW-02-07` | `BR-22`, `EC-05` |
| REQ-6.1 | `AC-OVW-02-07` | `BR-15`, `EC-05` — không kẹp về 0 |
| REQ-7 | `AC-OVW-02-08` | Nửa "cập nhật ngay"; nửa "ghi lần trả" là `BF-PAY-01` |
| REQ-8 | `EC-07` | ⚠️ **không trace được về `AC-*` nào** — Open Questions #1 |
| REQ-9, REQ-9.1 | `EC-08` | ⚠️ **không trace được về `AC-*` nào** — Open Questions #1 |
| REQ-10 | `AC-OVW-02-09` | Main Flow bước 5 |
| REQ-10.1 | `AC-OVW-02-09`, `AC-OVW-02-04` | Trạng thái rỗng thứ ba, câu chữ riêng |
| REQ-11 | `AC-OVW-02-04` | `EC-01` |
| REQ-12 | `AC-OVW-02-05`, `AC-OVW-02-03` | `EC-03`; phải khác cả `EC-01` và `EC-02` |
| REQ-13 | `AC-OVW-02-01` | "When người dùng **mở sổ của A**" — đây là đường vào đó |
| REQ-14, REQ-14.1 | `AC-OVW-02-08` (nửa "ghi nợ"), Main Flow bước 6, `AF-03` | Postcondition là của `BF-DEBT-01`; màn hình này hiện số mới ngay (REQ-7). Chiều trống: `AC-DEBT-01-03` |
| REQ-14.2 | — | Hệ quả của `EC-08` (đối tác không còn) và của `BF-PAY-02` REQ-4 (chế độ chọn); không có `AC-*` riêng, giữ bằng widget test |
| REQ-14.3 | `AC-OVW-02-04` | `EC-01` — trạng thái rỗng "mời ghi khoản đầu tiên" giờ có nút để làm đúng việc nó mời |

Ba `REQ` trace về `EC-*` mà không có `AC-*` tương ứng: đó là dấu hiệu file
`BF-OVW-02` **thiếu tiêu chí nghiệm thu**, không phải scope creep — cả ba đều là
hành vi người dùng thấy được và đều do `BF-OVW-02` mục 6 yêu cầu. Nêu ở Open
Questions #1.

## Out of Scope

- **Form ghi nợ / ghi lần trả** (`AF-03`, `BF-DEBT-01`, `BF-PAY-01`). Lát cắt này
  không thêm nút mở form và không thêm màn hình form. Nó chỉ đảm bảo mọi số trên
  hai màn hình là dẫn xuất từ provider đang `watch`, để nửa "cập nhật ngay" của
  `AC-OVW-02-08` đúng ngay khi `BF-PAY-01` land. Xem Open Questions #2.
- **Sửa / xoá khoản nợ, xoá lần trả** (`BF-DEBT-02`). Khi land, xác nhận phải nêu
  **cái gì và bao nhiêu** (`BR-09`, `BR-17`) — quy tắc rời màn hình ở REQ-9 đã lo
  phần "sau khi xoá".
- **Sửa / xoá đối tác** từ màn hình này (`BF-CT-01`).
- **Lọc theo chiều và theo trạng thái, tìm kiếm trong sổ** — `BF-OVW-03` (v1.1).
  Vì vậy REQ-3 dùng hai nhóm cố định, không dùng bộ lọc: một bộ lọc mặc định ẩn
  khoản đã tất toán sẽ phá đúng cái mà `AF-02` tồn tại để bảo vệ.
- **Một feed hợp nhất trộn khoản nợ và lần trả theo thời gian.** Không `AC-*` nào
  của `BF-OVW-02` yêu cầu, và Main Flow bước 4–5 tách rõ hai cấp. Xem Open
  Questions #3 (tài liệu design skill nói khác).
- **Nhãn "trả muộn" cho một lần trả** (`payment.date` sau `dueDate`). `BR-16` cho
  phép và không chặn; cảnh báo hạn là `BF-DEBT-03` (v1.1).
- **Phân trang** danh sách khoản nợ. REQ-3.3 chỉ yêu cầu dựng dòng lazy.
- **Đổi đơn vị tiền.** `formatMoney` còn hardcode `đ` — known gap của `BF-SET-01`,
  không sửa ở đây.

Rà bốn ranh giới tiền bắt buộc (`/spec-new` bước 3) — cả bốn **đều trong phạm
vi**; ghi ra để rõ là đã rà, không phải bỏ sót:

- **Trả một phần**: REQ-3.1 (số còn lại) + REQ-4 (quá hạn thắng badge *trả một
  phần*).
- **Trả đúng bằng số còn lại**: khoản chuyển sang nhóm "đã tất toán" của REQ-3,
  còn lại 0, và thoát cảnh báo hạn theo REQ-4.2.
- **Trả dư**: REQ-6 (không kéo tổng của đối tác) + REQ-6.1 (chi tiết hiện số âm).
- **Nợ hai chiều cùng một người**: REQ-2, REQ-2.1, REQ-3.2.

## Open Questions

1. **`BF-OVW-02` thiếu `AC-*` cho ba edge case của chính nó.** `EC-04` (rất nhiều
   khoản), `EC-07` (tên rất dài) và `EC-08` (đối tác bị xoá lúc màn hình đang mở)
   không có tiêu chí nghiệm thu nào, nên REQ-3.3 / REQ-8 / REQ-9 chỉ trace được về
   mã `EC-*`. `EC-08` là cái đáng thêm nhất — đề nghị bổ sung `AC-OVW-02-10`
   ("Given người dùng đang xem sổ của A · When A bị xoá ở nơi khác · Then hệ thống
   rời khỏi màn hình đó"). Cần chốt trước khi implement: nếu không thêm thì ba REQ
   này về hình thức là scope creep.
2. **Thứ tự land so với `BF-PAY-01` / `BF-DEBT-01`.** Roadmap là `BF-DEBT-01` →
   `BF-PAY-01` → `BF-OVW-02`, nhưng `docs/feature-status.md` cho thấy cả hai đều
   chưa làm. Nếu chúng land **trước** lát cắt này thì thêm một task wire-up: nút
   *ghi nợ cho người này* trên trạng thái rỗng REQ-11 và nút *ghi lần trả* trên
   chi tiết khoản. Nếu land **sau**, `AC-OVW-02-08` chỉ nghiệm thu được nửa phần
   và `AC-OVW-02-04` chỉ có câu chữ mời, chưa có nút. Chốt cái nào?
3. **Mâu thuẫn tài liệu.** `.claude/skills/so-ghi-no-design/guidelines.md` (bảng
   "Chi tiết đối tác") mô tả màn hình này là *"a chronological ledger of that
   contact's debts and payments interleaved"*, còn `BF-OVW-02` Main Flow bước 4–5
   tách hai cấp: sổ liệt kê **khoản nợ**, các lần trả nằm trong chi tiết khoản.
   Lát cắt này theo `BF-*` (nguồn sự thật). Cần chốt: sửa `guidelines.md`, hay
   thêm một `AC-*` cho feed hợp nhất ở một lát cắt sau?
4. **`MoneyText` không render được số tiền âm có `direction`.**
   `lib/core/widgets/money_text.dart` lấy `amount.abs()` rồi suy dấu từ
   `direction`, nên `MoneyText(amount: -200000, direction: lend)` ra `+200.000 đ`
   — **trái `AC-OVW-02-07`**. `design.md` chọn cách tránh (compose ở call site,
   không truyền `direction` cho số âm) để không chạm một widget dùng chung. Có
   muốn sửa thẳng `MoneyText` cho giữ dấu không? Đây là quyết định của chủ dự án,
   không phải của một spec đơn lẻ.
5. **`.autoDispose` cho hai provider `family`.** `docs/state.md` nói *"Nothing uses
   `.autoDispose` today… don't add it by default"*, nhưng một `family` khoá theo id
   thì tích luỹ một entry cho mỗi đối tác / khoản từng mở trong phiên. Xin xác
   nhận dùng `.autoDispose` cho hai provider mới (lý do ở `design.md`).
6. **Ranh giới nửa đêm.** `todayDateOnly()` được đọc bên trong provider, nên một
   app mở qua nửa đêm vẫn dùng "hôm nay" cũ cho tới khi có gì đó invalidate —
   giống hệt `ledgerSummaryProvider` hiện tại. Chấp nhận (nhất quán với code đã
   có) hay cần một cơ chế làm mới?
7. **Hai tổng thành phần: hiện có điều kiện hay hiện luôn?** Lát cắt này chọn
   **có điều kiện** (chỉ khi cả hai chiều còn nợ), đúng chữ của Main Flow bước 3.
   Phương án "hiện luôn, một bên là 0 đ" giữ layout ổn định hơn nhưng thêm nhiễu
   cho đối tác chỉ có nợ một chiều. Xác nhận lựa chọn có điều kiện?
