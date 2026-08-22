# Requirements — `debt_entry`

> **Nghiệp vụ**: [`BF-DEBT-01` — Ghi khoản nợ (hai chiều)](../../docs/business_specs/BF-DEBT-01-ghi-khoan-no.md)
> **Phủ các tiêu chí**: `AC-DEBT-01-01` … `AC-DEBT-01-08` (cả 8)
> **Để lại cho lát cắt sau**: không còn `AC-*` nào — nhưng **Main Flow bước 9**
> ("hiển thị nó trong sổ của đối tác đó") cần màn hình sổ theo đối tác, thuộc
> `BF-OVW-02`. Xem Out of Scope và Open Questions.

## Overview

Lát cắt này là **màn hình ghi một khoản nợ** và đường vào nó: form với chiều nợ
là trường đầu tiên, chọn/tạo đối tác, nhập số tiền có phân cách nghìn ngay khi
gõ, ngày phát sinh, hạn trả tuỳ chọn, ghi chú — rồi ghi một hàng vào `debts` qua
`DebtsNotifier.add(...)` đã có sẵn.

**Dừng ở đâu**: dừng ngay sau khi lưu xong — báo thành công và đóng form. Không
xây màn hình chi tiết đối tác để xem khoản vừa ghi (`BF-OVW-02`), không sửa/xoá
khoản nợ (`BF-DEBT-02`), không ghi lần trả (`BF-PAY-01`), không badge quá hạn
(`BF-DEBT-03`). Không có model mới, không đổi schema, không thêm provider.

## User Stories

- Là **người dùng**, tôi muốn **ghi một khoản vừa cho ai đó vay trong vài giây**
  để **không phải nhớ trong đầu tới lúc về nhà**.
- Là **người dùng**, tôi muốn **ghi cả khoản tôi đi vay trong cùng một cuốn sổ**
  để **không phải nhớ riêng phần "tôi nợ ai" ở chỗ khác**.
- Là **người dùng**, tôi muốn **tạo được đối tác ngay tại chỗ chọn đối tác** để
  **không phải thoát ra, tạo đối tác, rồi bắt đầu lại từ đầu**.
- Là **người dùng**, tôi muốn **hệ thống bắt tôi chọn chiều nợ thay vì đoán hộ**
  để **số dư của người đó không bị sai dấu toàn bộ**.

## Acceptance Criteria (EARS)

**REQ-1**: WHEN người dùng mở luồng ghi nợ THEN hệ thống SHALL hiển thị chiều nợ
là trường **đầu tiên** của form, **không có giá trị nào được chọn sẵn**.

**REQ-1.1**: WHEN hiển thị bộ chọn chiều THEN hệ thống SHALL viết đủ cả hai nhãn
chữ *Tôi cho vay* và *Tôi đi vay* — không truyền đạt chiều bằng riêng màu hoặc
riêng icon.

**REQ-2**: WHEN người dùng lưu với chiều *Tôi cho vay*, một đối tác và một số
tiền hợp lệ THEN hệ thống SHALL tạo đúng **một** khoản nợ `direction = lend`,
`principal` = số đã nhập (`int` đồng, dương), và tổng **phải thu** tăng đúng bằng
`principal` trong khi tổng phải trả không đổi.

**REQ-3**: WHEN người dùng lưu với chiều *Tôi đi vay* THEN hệ thống SHALL tạo
đúng một khoản nợ `direction = borrow`, và tổng **phải trả** tăng đúng bằng
`principal` trong khi tổng phải thu không đổi.

**REQ-4**: IF người dùng bấm lưu mà chưa chọn chiều nợ THEN hệ thống SHALL không
ghi gì vào cơ sở dữ liệu, chỉ ra **chiều nợ** là phần còn thiếu ngay tại bộ chọn
chiều, và SHALL không suy luận chiều từ bất kỳ dữ liệu nào khác (đối tác, số dư
cũ, khoản gần nhất).

**REQ-5**: WHILE người dùng đang gõ số tiền, hệ thống SHALL hiển thị lại giá trị
đó có phân cách nghìn ngay trên ô nhập.

**REQ-6**: IF giá trị ở ô số tiền phân giải ra `≤ 0` hoặc rỗng THEN hệ thống
SHALL báo lỗi **ngay tại ô nhập** (không đợi tới lúc bấm lưu) và mọi lần bấm lưu
sau đó SHALL không tạo khoản nợ nào.

**REQ-6.1**: WHILE người dùng gõ số tiền, ô nhập SHALL chỉ nhận chữ số — dấu trừ
và dấu thập phân không nhập được — và SHALL giới hạn 15 chữ số, để một giá trị
hàng chục tỷ vẫn nhập được mà không có cách nào tràn khỏi `int`.

**REQ-7**: WHEN mở form THEN hệ thống SHALL đặt ngày phát sinh mặc định là **hôm
nay**; IF người dùng chọn một ngày trong quá khứ THEN hệ thống SHALL lưu bình
thường và **không** cảnh báo.

**REQ-8**: IF người dùng lưu mà không nhập hạn trả THEN hệ thống SHALL lưu
`dueDate = null` và SHALL **không** tự gán một hạn mặc định nào.

**REQ-8.1**: WHEN đã có hạn trả trên form THEN hệ thống SHALL cho xoá nó trở về
"không có hạn" mà không phải bỏ cả form.

**REQ-9**: IF hạn trả sớm hơn ngày phát sinh THEN hệ thống SHALL cảnh báo ngay
tại chỗ **và** hỏi xác nhận khi bấm lưu; IF người dùng xác nhận THEN hệ thống
SHALL vẫn lưu đúng hai ngày đã nhập — không tự sửa, không chặn cứng.

**REQ-10**: WHEN người dùng đang ở bước chọn đối tác và nhập một tên chưa có
trong sổ THEN hệ thống SHALL cho tạo đối tác đó ngay tại chỗ (chỉ cần tên) và
quay lại form với đối tác đó **đã được chọn**, giữ nguyên mọi trường đã điền.

**REQ-11**: WHEN người dùng ghi một khoản chiều ngược lại cho một đối tác đang có
nợ THEN hệ thống SHALL tạo một khoản độc lập — không sửa, không tất toán, không
bù trừ khoản cũ ở tầng dữ liệu — và số dư hiển thị của đối tác đó SHALL là phần
bù trừ hai chiều.

**REQ-12**: IF đối tác đã chọn không còn tồn tại vào lúc lưu THEN hệ thống SHALL
báo đối tác không còn tồn tại, giữ nguyên mọi dữ liệu đã điền, và chỉ bỏ trống
riêng trường đối tác để người dùng chọn lại.

**REQ-13**: IF người dùng thoát khi form đã điền dở THEN hệ thống SHALL hỏi xác
nhận có nêu rõ **cái gì sẽ mất** (số tiền và đối tác đã điền); IF người dùng xác
nhận bỏ THEN hệ thống SHALL không lưu bản nháp nào.

**REQ-14**: WHEN lưu thành công THEN hệ thống SHALL báo thành công, đóng form, và
số dư của đối tác cùng các tổng ở tab *Tổng quan* SHALL cập nhật mà không cần
khởi động lại app.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-DEBT-01-03` | "chưa chọn sẵn" là điều kiện để AC-03 xảy ra được |
| REQ-1.1 | `AC-DEBT-01-01`, `-02` | `BR-03` + Rule 4: chiều không chỉ bằng màu |
| REQ-2 | `AC-DEBT-01-01` | `BR-01`, `BR-02`, `BR-22` |
| REQ-3 | `AC-DEBT-01-02` | |
| REQ-4 | `AC-DEBT-01-03` | `EC-01` — cấm đoán chiều |
| REQ-5 | — Main Flow bước 6 | **không có `AC-*` tương ứng** → OQ-1 |
| REQ-6 | `AC-DEBT-01-04` | `EC-02`, `BR-02` |
| REQ-6.1 | `AC-DEBT-01-04` | cộng `EC-03` (số rất lớn) |
| REQ-7 | `AC-DEBT-01-01`, `-02` | ngày là dữ liệu bắt buộc để lưu được; `AF-02`, `BR-12`, `EC-05` |
| REQ-8, REQ-8.1 | `AC-DEBT-01-05` | `BR-11` |
| REQ-9 | `AC-DEBT-01-08` | `EC-04` |
| REQ-10 | `AC-DEBT-01-07` | `AF-01`, `BR-05`, `BR-06` |
| REQ-11 | `AC-DEBT-01-06` | `AF-03`, `BR-07`, `BR-21` |
| REQ-12 | — `EC-07` | **không có `AC-*` tương ứng** → OQ-1 |
| REQ-13 | — `EC-06` + mục 7 Postconditions | **không có `AC-*` tương ứng** → OQ-1 |
| REQ-14 | `AC-DEBT-01-01`, `-02`, `-06` | mục 7 Postconditions |

## Out of Scope

- **Không ghi lần trả nào** — đó là `BF-PAY-01`. Nhưng vì tổng phải thu / phải
  trả sau khi ghi nợ do `DebtCalc` tính trên **cả** `payments`, lát cắt này vẫn
  ràng buộc test biên **trả một phần / trả đúng bằng số còn lại / trả dư** ở
  `tasks.md`: câu "tổng tăng đúng bằng `principal`" (REQ-2, REQ-3) phải đúng cả
  khi đối tác đó đã có một khoản đang trả dở hoặc đã trả dư. Ghi ra để rõ là đã
  rà soát, không phải bỏ sót.
- **Không hiển thị trạng thái `trả một phần` / `đã tất toán`** trên form này —
  khoản vừa tạo luôn là `open` (`BR-18`); nơi hiển thị trạng thái là `BF-OVW-02`
  và `BF-DEBT-03`.
- **Không có màn hình sổ theo đối tác** để xem khoản vừa ghi (Main Flow bước 9)
  — `BF-OVW-02`. Lát cắt này dừng ở toast + số dư cập nhật trên tab *Sổ nợ*.
- **Không sửa / xoá / đảo chiều** khoản nợ — `BF-DEBT-02`; `BR-10` cấm đổi chiều
  tại chỗ.
- **Không badge quá hạn, không thông báo nhắc hạn** — `BF-DEBT-03`, `BF-RMD-01`.
  `dueDate` ở đây chỉ được **lưu**.
- **Không màn hình quản lý đối tác đầy đủ** (điện thoại, ghi chú, sửa, xoá) —
  `BF-CT-01`. Ở đây chỉ có tạo nhanh **chỉ-tên** theo `AF-01`.
- Không đổi đơn vị tiền, không nhiều loại tiền trên một sổ (`BR-04`), không lãi
  suất.
- Không có gì rời khỏi máy (`BR-23`) — không thêm dependency mạng nào.

## Open Questions

- **OQ-1 — ba REQ không trace về `AC-*` nào.** REQ-5 (phân cách nghìn khi gõ),
  REQ-12 (`EC-07`) và REQ-13 (`EC-06`) đều được file `BF-DEBT-01` yêu cầu ở mục 3
  và mục 6, nhưng **mục 8 không có `AC-*` nào phủ chúng**. Đây không phải scope
  creep — nó là thiếu tiêu chí nghiệm thu ở tầng nghiệp vụ. Đề xuất thêm vào file
  `BF-*`: `AC-DEBT-01-09` (phân cách nghìn ngay khi gõ), `-10` (đối tác bị xoá
  lúc form đang mở), `-11` (xác nhận trước khi bỏ form điền dở). Cần chốt trước
  khi implement, vì `/review` đọc chính chuỗi trace này.
- **OQ-2 — ngày phát sinh có được ở tương lai không?** BF chỉ nói "mặc định hôm
  nay" (bước 7) và "được phép quá khứ" (`BR-12`, `AF-02`); không nói gì về tương
  lai. Provisional đang dùng trong `design.md`: `lastDate` của date picker = hôm
  nay. Nếu câu trả lời là "được phép", đó là sửa một dòng.
- **OQ-3 — `AC-DEBT-01-05` nói khoản nợ được lưu với "trạng thái không có
  hạn".** Không có `DebtStatus` nào tên như vậy: `DebtStatus` là `open` /
  `partial` / `settled`, và là giá trị **dẫn xuất, không lưu** (`BR-18`). Cách
  hiểu dùng ở đây: "không có hạn" = `dueDate == null`, còn `status` của khoản mới
  là `open`. Xin xác nhận, để hai chữ "trạng thái" không biến thành một cột mới
  trong DB.
- **OQ-4 — hai đường tạo đối tác cùng tồn tại.** `BF-CT-01` vừa được implement
  (`ContactFormSheet` + FAB "Thêm đối tác" trên `ContactsScreen`), nên `AF-01`
  không còn là đường duy nhất — nó là đường **thứ hai**, cố ý rút gọn còn chỉ-tên
  để không bắt người dùng rời form ghi nợ. Xin xác nhận là chấp nhận hai đường
  này (đó là đúng ý `AF-01`), thay vì bắt `AF-01` mở lại `ContactFormSheet`.
- **OQ-5 — `ContactFormSheet.show` trả `Future<bool?>`, không trả `Contact`.**
  `AF-01`/REQ-10 cần **đối tác vừa tạo** để chọn luôn vào form. Hai lựa chọn: (a)
  quick-create riêng trong `ContactPickerSheet` gọi `ContactsNotifier.add`
  (`design.md` đang chọn cái này — không chạm file của `BF-CT-01`); (b) đổi
  `ContactFormSheet.show` thành `Future<Contact?>` để dùng chung một đường tạo.
  (b) sạch hơn về lâu dài nhưng là sửa file `BF-CT-01` sở hữu → cần phối hợp, chứ
  không phải quyết định của spec này.
