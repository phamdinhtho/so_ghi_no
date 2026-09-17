# Requirements — `delete_settled`

> **Nghiệp vụ**: [`BF-DEBT-05` — Xoá nhiều khoản đã xong](../../docs/business_specs/BF-DEBT-05-xoa-nhieu-khoan-da-xong.md)
> **Phủ các tiêu chí**: `AC-DEBT-05-01` … `-18` (cả 18)
> **Để lại cho lát cắt sau**: không còn `AC-*` nào.
>
> Đặt tên theo mẫu `all_settle`: hộp xác nhận + thao tác xoá dự kiến sống ở
> `lib/features/delete_settled/`, còn phần chọn phủ lên màn sổ của một đối tác
> (`lib/features/contact_ledger/`). Chốt chỗ đặt file ở `design.md`.

## Overview

Ở sổ của **một** đối tác, cho người dùng bật chế độ chọn để xoá, tích từng khoản hoặc
chọn tất cả trong nhóm **đã xong** (`BR-48`), rồi xoá trong **một** thao tác. Trước
đó phải qua một hộp xác nhận nêu cái gì sẽ mất và mời xuất sổ ra trước. Khi các khoản
đang chọn là mọi khoản của người đó, hộp xác nhận hỏi thêm có xoá luôn đối tác không.

**Dừng ở sổ của một đối tác.** Không có chọn để xoá ở Sổ nợ hay ở chi tiết khoản nợ,
không đổi schema (cascade khoá ngoại đã có), không thêm dependency. Vì sao tính năng
tồn tại: xem `BF-DEBT-05`.

Roadmap v1.3, **chưa xếp thứ tự** so với `split_payment` — xem
[docs/roadmap_version.md](../../docs/roadmap_version.md).

## User Stories

- Là **người dùng**, tôi muốn **chọn tất cả khoản đã trả xong của một người và xoá
  một lần**, để **không phải mở từng khoản đi hết đường sửa → xoá hai chục lần**.
- Là **người dùng**, tôi muốn **thấy trước chính xác bao nhiêu khoản, bao nhiêu lần
  trả sẽ mất**, để **không xoá nhầm thứ mình còn cần làm bằng chứng**.
- Là **người dùng**, tôi muốn **được mời xuất sổ ra trước khi xoá**, để **vẫn lấy lại
  được nếu sau này hối hận**.
- Là **người dùng**, tôi muốn **khoản còn nợ và khoản trả dư không bao giờ bị cuốn
  vào**, để **không mất tiền chỉ vì bấm "chọn tất cả"**.

## Acceptance Criteria (EARS)

### Lối vào & chế độ chọn

**REQ-1**: WHILE sổ của đối tác đang mở có ít nhất một khoản **đã xong**
(`ContactLedgerView.settled` không rỗng) **và** chế độ chọn để tất toán đang tắt, hệ
thống SHALL hiện một lối vào chế độ chọn để xoá.

**REQ-1.1**: IF đối tác không có khoản nào đã xong — kể cả khi họ **có** khoản trả dư
THEN hệ thống SHALL **không** hiện lối vào đó.

**REQ-2**: WHEN người dùng bật chế độ chọn để xoá THEN hệ thống SHALL **mở** nhóm "Đã
tất toán" nếu nó đang thu gọn, và SHALL hiện ô chọn ở **mỗi** khoản trong nhóm đó.

**REQ-2.1**: WHILE chế độ chọn để xoá đang bật, khoản **còn nợ** (chưa trả, trả một
phần, kể cả quá hạn, ở cả chiều `lend` lẫn `borrow`) và khoản **trả dư** SHALL không
có ô chọn và SHALL không chọn được bằng bất kỳ cách nào — kể cả "chọn tất cả".

**REQ-2.2**: IF một khoản đã xong có hạn trả đã qua (tất toán muộn) THEN hệ thống SHALL
vẫn hiện ô chọn cho nó như mọi khoản đã xong khác, không kèm cảnh báo hạn nào.

**REQ-2.3**: WHILE chế độ chọn để xoá đang bật, chạm vào một khoản đã xong SHALL bật /
tắt chọn khoản đó, **không** mở chi tiết khoản — mở chi tiết giữa chừng là bỏ rơi lựa
chọn đang có.

**REQ-3**: WHILE chế độ chọn để xoá đang bật, hệ thống SHALL hiện **số khoản đang
chọn** và một thao tác **chọn tất cả**.

**REQ-3.1**: WHEN người dùng chọn tất cả THEN hệ thống SHALL chọn **đúng** mọi khoản
trong nhóm đã xong của **đối tác đang mở** — không khoản còn nợ, không khoản trả dư,
không khoản của đối tác nào khác.

**REQ-3.2**: IF chưa khoản nào đang chọn THEN thao tác xoá SHALL bị vô hiệu, và hệ
thống SHALL **không** mở hộp xác nhận cho 0 khoản.

**REQ-4**: WHILE chế độ chọn để tất toán (`BF-PAY-02`) đang bật, hệ thống SHALL không
hiện lối vào chế độ chọn để xoá; WHILE chế độ chọn để xoá đang bật, hệ thống SHALL
không hiện lối vào chế độ chọn để tất toán. Không dòng nào có ô chọn cho cả hai việc
cùng lúc.

**REQ-5**: WHEN người dùng thoát chế độ chọn để xoá — bằng thao tác thoát, bằng nút
back của hệ thống, hay rời màn — THEN hệ thống SHALL bỏ **mọi** lựa chọn và SHALL
không xoá gì; bật lại thì không khoản nào đang chọn.

**REQ-5.1**: WHILE chế độ chọn để xoá đang bật, nút back của hệ thống SHALL thoát
**chế độ**, không thoát **màn** — cùng hành vi với chế độ chọn để tất toán.

### Hộp xác nhận

**REQ-6**: WHEN người dùng chọn xoá với ít nhất một khoản đang chọn THEN hệ thống SHALL
hiện hộp xác nhận nêu: **số khoản** sẽ xoá, **tổng số lần trả** của các khoản đó sẽ mất
theo, và rằng thao tác **không hoàn tác được**.

**REQ-6.1**: Hộp xác nhận SHALL nêu **tổng gốc tách theo chiều**: một dòng cho các khoản
`lend`, một dòng cho các khoản `borrow`, mỗi dòng có **nhãn chiều** (không chỉ màu —
Rule 4). Chiều không có khoản nào đang chọn thì không hiện dòng của chiều đó. Hệ thống
SHALL **không** hiện tổng gộp hay hiệu của hai chiều. Tổng gốc tính trong
`utils/debt_calc.dart` (Rule 2).

**REQ-6.2**: Hộp xác nhận SHALL có lựa chọn **xuất sổ ra trước**. WHEN người dùng chọn
nó THEN hệ thống SHALL chạy luồng xuất của `BF-EXP-01`, rồi hiện lại **đúng** hộp xác
nhận này với lựa chọn giữ nguyên — dù xuất thành công, thất bại hay bị huỷ giữa
chừng — và SHALL **không** tự xoá sau khi xuất.

**REQ-6.3**: WHEN hệ thống dựng hộp xác nhận (kể cả lần hiện lại sau `REQ-6.2`) THEN mọi
con số SHALL tính trên những khoản đang chọn **còn tồn tại và còn đã xong** ở thời điểm
đó. Khoản không còn thoả SHALL bị bỏ khỏi lựa chọn và SHALL không bị xoá.

**REQ-7**: IF các khoản đang chọn là **mọi** khoản của đối tác — không còn khoản còn nợ,
không có khoản trả dư, và mọi khoản đã xong đều đang chọn — THEN hộp xác nhận SHALL có
thêm lựa chọn **xoá luôn đối tác**, **mặc định tắt**.

**REQ-7.1**: IF đối tác còn **bất kỳ** khoản nào không nằm trong lựa chọn — còn nợ, trả
dư, hay đã xong mà không tích — THEN hộp xác nhận SHALL **không** có lựa chọn xoá đối
tác.

**REQ-8**: WHEN người dùng huỷ hộp xác nhận THEN hệ thống SHALL không xoá gì, SHALL giữ
chế độ chọn để xoá, và SHALL giữ nguyên lựa chọn.

### Xoá

**REQ-9**: WHEN người dùng xác nhận (không bật xoá luôn đối tác) THEN hệ thống SHALL xoá
mọi khoản đang chọn cùng mọi lần trả của chúng trong **một transaction**. IF bất kỳ phần
nào thất bại THEN SHALL **không** khoản nào bị xoá (`BR-51`).

**REQ-9.1**: IF việc xoá thất bại THEN hệ thống SHALL báo lỗi bằng `AppToast.error`,
SHALL giữ chế độ chọn và giữ nguyên lựa chọn để thử lại.

**REQ-9.2**: WHEN việc xoá thành công THEN hệ thống SHALL thoát chế độ chọn để xoá và
báo bằng `AppToast.success` **số khoản** đã xoá. Mọi tổng tiền — phải thu, phải trả,
quá hạn ở Tổng quan, số dư của đối tác — SHALL **không đổi**; số đếm của nhóm "Đã tất
toán" và của nhóm "Đã sạch nợ" ở Sổ nợ SHALL cập nhật **ngay**, không cần mở lại màn.

**REQ-10**: IF người dùng bật xoá luôn đối tác rồi xác nhận THEN hệ thống SHALL xoá đối
tác — kéo theo mọi khoản và lần trả của họ (`BR-09`) — trong **cùng** thao tác đó, báo
thành công, và đưa người dùng về Sổ nợ.

**REQ-10.1**: IF người dùng **không** bật lựa chọn đó và các khoản vừa xoá là mọi khoản
của đối tác THEN đối tác SHALL còn trong sổ với 0 khoản: sổ của họ hiện trạng thái rỗng,
và Sổ nợ SHALL **không** gom họ vào nhóm "Đã sạch nợ" (`BR-48`).

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-DEBT-05-14` | ca khẳng định của `-14` |
| REQ-1.1 | `AC-DEBT-05-14` | `EC-05`; đối tác chỉ có khoản trả dư cũng không có lối vào |
| REQ-2 | `AC-DEBT-05-15`, `-01` | Main Flow bước 2–3 |
| REQ-2.1 | `AC-DEBT-05-01`, `-02` | `BR-49`, `EC-01`, `EC-02` |
| REQ-2.2 | `AC-DEBT-05-03` | `BR-16`, `EC-03` |
| REQ-2.3 | `AC-DEBT-05-01` | Main Flow bước 4; cùng cách `all_settle` làm |
| REQ-3 | `AC-DEBT-05-01` | Main Flow bước 5, `AF-01` |
| REQ-3.1 | `AC-DEBT-05-01`, `-02` | `AF-01`, `BR-49` "một đối tác" |
| REQ-3.2 | `AC-DEBT-05-18` | `EC-06`; AC thêm 2026-09-17 theo Open Question 1 |
| REQ-4 | `AC-DEBT-05-16` | `EC-07` |
| REQ-5 | `AC-DEBT-05-13` | `AF-05` |
| REQ-5.1 | `AC-DEBT-05-13` | back là một cách thoát của `AF-05` |
| REQ-6 | `AC-DEBT-05-04` | `BR-50` |
| REQ-6.1 | `AC-DEBT-05-05` | `BR-50`, `EC-04`, `BR-21` |
| REQ-6.2 | `AC-DEBT-05-04` | `AF-02`; cùng mẫu với "xuất trước" của `BF-EXP-02` |
| REQ-6.3 | `AC-DEBT-05-17` | `EC-09`; AC thêm 2026-09-17 theo Open Question 1. Kiểm ở tầng provider/action — UI hôm nay chưa tới được |
| REQ-7 | `AC-DEBT-05-07` | `AF-03`, `BR-50` |
| REQ-7.1 | `AC-DEBT-05-10` | `EC-02` hệ quả: có khoản trả dư thì không bao giờ hỏi |
| REQ-8 | `AC-DEBT-05-12` | `AF-04` |
| REQ-9 | `AC-DEBT-05-06`, `-11` | `BR-51` |
| REQ-9.1 | `AC-DEBT-05-11` | `EC-08` |
| REQ-9.2 | `AC-DEBT-05-06` | Main Flow bước 10; `BR-22` — tổng tiền không đổi |
| REQ-10 | `AC-DEBT-05-09` | `AF-03`, `BR-09` |
| REQ-10.1 | `AC-DEBT-05-08` | `EC-10`, `BR-48` |

## Out of Scope

- **Không chọn để xoá ở Sổ nợ** (cấp cả sổ, nhiều đối tác) — `BR-49` chốt một đối tác.
  Dọn cả một người đã sạch nợ thì đã có đường xoá đối tác của `BF-CT-01`.
- **Không chọn để xoá ở chi tiết khoản nợ.**
- **Không xoá hàng loạt khoản còn nợ hay khoản trả dư** — chúng vẫn chỉ xoá từng khoản
  qua `BF-DEBT-02`, và luồng đó **giữ nguyên**.
- **Không đổi schema, không thêm dependency.** Khoá ngoại `ON DELETE CASCADE` đã lo
  phần lần trả; lát cắt này chỉ cần xoá nhiều id trong một transaction.
- **Không có hoàn tác.** Đường lùi duy nhất là file xuất ở `REQ-6.2`.
- **Không có thao tác huỷ nhắc hạn riêng** (`BR-40`): khoản đã xong không còn lịch nhắc
  nào đang hẹn, và kế hoạch nhắc vốn tính lại từ danh sách khoản.
- **Không đổi chế độ chọn để tất toán**, ngoài việc ẩn lối vào của nó khi chế độ chọn để
  xoá đang bật (`REQ-4`).
- **Không đổi câu của trạng thái rỗng** và nhãn "sạch nợ" cạnh đối tác 0 khoản — xem Open
  Question 2.

Bốn tình huống bắt buộc rà với mọi feature chạm trạng thái nợ — **đã rà, đều trong phạm
vi**:

| Tình huống | Ở đâu |
|---|---|
| Trả một phần | `REQ-2.1` — không có ô chọn, chọn tất cả bỏ qua |
| Trả dư | `REQ-1.1`, `REQ-2.1`, `REQ-7.1` — không bao giờ vào lựa chọn, và chặn luôn lựa chọn xoá đối tác |
| Trả sau hạn | `REQ-2.2` — khoản tất toán muộn chọn được như mọi khoản đã xong |
| Cùng người nợ hai chiều | `REQ-2.1` (cả hai chiều), `REQ-6.1` — tổng gốc tách theo chiều, không gộp, không trừ |

## Open Questions

1. ✅ **ĐÃ XONG 2026-09-17** — `REQ-3.2` và `REQ-6.3` từng không trace về `AC-*` nào
   (`BF-DEBT-05` có `EC-06`, `EC-09` mà thiếu tiêu chí). Chủ dự án duyệt, đã thêm
   `AC-DEBT-05-17` (khoản đang chọn mở lại trước khi xác nhận → không đếm, không xoá)
   và `AC-DEBT-05-18` (chưa chọn gì → không có xác nhận). Không còn `REQ-x` nào mồ côi.
   Lưu ý cho `design.md`: hôm nay UI chưa có đường nào để một khoản đổi trạng thái giữa
   lúc đang chọn (`REQ-5` bỏ lựa chọn khi rời màn, chạm dòng chỉ bật/tắt chọn), nên
   `-17` phải test ở tầng provider/action, không bấm tay được.

2. 🟡 **Không chặn lát cắt** — sau `REQ-10.1`, sổ của đối tác hiện câu rỗng có sẵn *"Chưa
   có khoản nợ nào với X · Ghi khoản nợ đầu tiên cho X để bắt đầu theo dõi"*, và Sổ nợ ghi
   nhãn "sạch nợ" cạnh tên họ. Chữ "đầu tiên" hơi sai với người vừa tự xoá lịch sử, nhưng
   không nói sai về dữ liệu còn trong sổ. Đề xuất **giữ nguyên** ở lát cắt này; đổi câu thì
   làm riêng, vì câu đó dùng chung với đối tác vừa thêm.
