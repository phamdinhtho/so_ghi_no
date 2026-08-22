# Requirements — `payment_entry`

> **Nghiệp vụ**: [`BF-PAY-01` — Ghi lần trả nợ](../../docs/business_specs/BF-PAY-01-ghi-lan-tra-no.md)
> **Phủ các tiêu chí**: `AC-PAY-01-01`, `-02`, `-03`, `-04`, `-05`, `-06`,
> `-07`, `-08` (toàn bộ)
> **Để lại cho lát cắt sau**: không còn `AC-*` nào. Nhưng lát cắt này **không**
> dựng màn hình *Chi tiết khoản nợ* — đó là `BF-DEBT-01` / `BF-OVW-02`; xem
> "Out of Scope" và "Open Questions".

## Overview

Lát cắt này là toàn bộ đường ghi và xoá một `Payment`: form nhập lần trả (điền
sẵn số còn lại), cảnh báo trả dư, cảnh báo ngày trả bất thường, danh sách các
lần trả của một khoản nợ, và xác nhận xoá một lần trả. Nó **dừng ở** các thành
phần nhận `debtId` và được một màn hình khác mở ra — nó không dựng màn hình
*Chi tiết khoản nợ*, không đổi schema, và không sửa cách các tổng ở `Tổng quan` /
`Sổ nợ` được hiển thị (chúng tự đúng lại, vì đều là `Provider` dẫn xuất watch
`paymentsProvider`). Vì sao tính năng này tồn tại: xem file `BF-PAY-01`.

## User Stories

- Là **người dùng**, tôi muốn **ghi từng lần người ta trả tôi (hoặc tôi trả
  người ta)** để **lúc nào cũng biết chính xác khoản đó còn lại bao nhiêu**, chứ
  không chỉ "còn nợ" / "hết nợ".
- Là **người dùng**, tôi muốn **nhập được số tiền lớn hơn số còn lại** để **ghi
  đúng thực tế khi người ta trả chẵn tiền**, và tôi muốn hệ thống nói cho tôi
  biết dư bao nhiêu thay vì lặng lẽ bỏ phần dư đi.
- Là **người dùng**, tôi muốn **xoá được lần trả tôi ghi sai** và **biết trước số
  còn lại sẽ đổi thành bao nhiêu** để **không phá số dư mà không hay biết**.

## Acceptance Criteria (EARS)

**REQ-1**: WHEN form ghi lần trả của một khoản nợ mở ra THEN hệ thống SHALL hiển
thị số tiền **gốc**, số **đã trả** và số **còn lại** của khoản nợ đó lấy từ
`DebtCalc`, kèm chiều nợ (`lend` = phải thu / `borrow` = phải trả) thể hiện bằng
dấu và nhãn chữ, không chỉ bằng màu.

**REQ-2**: WHEN form mở ra và số còn lại của khoản nợ **dương** THEN hệ thống
SHALL điền sẵn ô số tiền đúng bằng số còn lại đó ở dạng đã nhóm hàng nghìn, và ô
đó SHALL vẫn sửa được.

**REQ-2.1**: IF số còn lại của khoản nợ **≤ 0** (đã tất toán, hoặc đã trả dư)
THEN hệ thống SHALL để ô số tiền **trống** — không điền `0`, không điền số âm —
và SHALL nói rõ khoản này **đã tất toán**, kèm số dư ra nếu số còn lại đang âm,
trước khi cho ghi tiếp.

**REQ-3**: IF ô số tiền trống, bằng `0`, hoặc không phải số nguyên dương THEN hệ
thống SHALL chặn ngay tại ô nhập bằng thông báo lỗi **inline** cạnh ô đó (không
phải toast) và SHALL không gọi lưu.

**REQ-3.1**: WHILE người dùng đang nhập số tiền, hệ thống SHALL chỉ nhận chữ số
(bàn phím số, không có phím thập phân) và SHALL định dạng nhóm hàng nghìn ngay
khi gõ; giá trị đưa xuống tầng dữ liệu SHALL là `int` đồng.

**REQ-4**: WHEN người dùng xác nhận lưu một lần trả có số tiền **nhỏ hơn** số
còn lại THEN hệ thống SHALL tạo một `Payment` thuộc đúng khoản nợ đó, và số còn
lại / trạng thái của khoản nợ SHALL được tính lại thành `trả một phần`.

**REQ-5**: IF tổng đã trả sau khi lưu **≥** số tiền gốc THEN hệ thống SHALL hiển
thị khoản nợ là `đã tất toán`; và khi tổng đã trả **đúng bằng** gốc, số còn lại
SHALL đúng bằng `0`.

**REQ-6**: IF số tiền nhập **lớn hơn** số còn lại THEN hệ thống SHALL cảnh báo
trước khi lưu, nêu **chính xác số dư ra là bao nhiêu**, và SHALL cho lưu khi
người dùng xác nhận — không chặn.

**REQ-6.1**: WHEN một lần trả dư đã được lưu THEN số còn lại của khoản nợ SHALL
là **số âm** ở mọi nơi nó xuất hiện (tính toán và hiển thị), và hệ thống SHALL
**không** kẹp nó về `0` ở bất kỳ tầng nào.

**REQ-7**: WHILE một khoản nợ có số còn lại âm, hệ thống SHALL không để số âm đó
làm giảm tổng phải thu / tổng phải trả của sổ hay số dư của một đối tác khác —
khoản trả dư đóng góp `0` vào tổng, không đóng góp một số âm.

**REQ-8**: IF ngày trả **sau** `dueDate` của khoản nợ THEN hệ thống SHALL cho lưu
và SHALL **không** cảnh báo; và khi lần trả đó làm khoản nợ thành `đã tất toán`,
khoản nợ SHALL biến mất khỏi mọi danh sách và bộ đếm quá hạn.

**REQ-8.1**: IF ngày trả ở **tương lai** THEN hệ thống SHALL cho lưu, không cảnh
báo, và SHALL tính lần trả đó vào số đã trả **ngay** — không có trạng thái trung
gian "đã hẹn".

**REQ-9**: IF ngày trả **trước** ngày phát sinh của khoản nợ THEN hệ thống SHALL
cảnh báo và chỉ lưu khi người dùng xác nhận.

**REQ-10**: WHEN một khoản nợ được trả bằng nhiều lần trả nhỏ THEN số còn lại
SHALL bằng gốc trừ đúng tổng các lần trả, không lệch một đồng — mọi giá trị tiền
trên đường đi SHALL là `int` đồng.

**REQ-11**: WHEN các lần trả của một khoản nợ được hiển thị THEN hệ thống SHALL
liệt kê từng lần trả với ngày, số tiền và ghi chú, mới nhất trước, mỗi dòng có
hành động **xoá**.

**REQ-11.1**: IF khoản nợ chưa có lần trả nào THEN hệ thống SHALL hiển thị trạng
thái rỗng nói rõ "chưa ghi lần trả nào" và mời ghi lần trả đầu tiên — khác câu
chữ với trạng thái "khoản nợ không còn tồn tại".

**REQ-12**: WHEN người dùng chọn xoá một lần trả THEN hệ thống SHALL hỏi xác nhận
nêu rõ **số tiền của lần trả đó** và **số còn lại sẽ đổi thành bao nhiêu** — chứ
không phải "Bạn có chắc không?".

**REQ-12.1**: IF việc xoá làm khoản nợ chuyển từ `đã tất toán` về còn nợ THEN xác
nhận SHALL nói rõ điều đó, VÀ IF khoản nợ đó sẽ đồng thời **quá hạn** trở lại
THEN xác nhận SHALL nói luôn là nó sẽ xuất hiện lại trong danh sách quá hạn.

**REQ-13**: WHEN người dùng xác nhận xoá THEN hệ thống SHALL xoá lần trả đó và số
còn lại / trạng thái của khoản nợ SHALL được tính lại ngay — xoá lần trả duy nhất
của một khoản đã tất toán SHALL trả khoản đó về `chưa trả` với số còn lại bằng
gốc.

**REQ-14**: IF lưu hoặc xoá thất bại — kể cả trường hợp khoản nợ đã bị xoá trong
lúc form đang mở — THEN hệ thống SHALL hiển thị lỗi bằng `AppToast.error`, giữ
form đang mở, và SHALL **không** tạo lần trả mồ côi.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-PAY-01-08` | Main Flow bước 2. `BF-PAY-01` không có `AC-*` riêng cho việc hiển thị *gốc* và *đã trả* — xem Open Questions |
| REQ-2 | `AC-PAY-01-08` | điền sẵn = số còn lại, vẫn sửa được |
| REQ-2.1 | `AC-PAY-01-08` | `AF-02`; `AF-02` không có `AC-*` riêng — xem Open Questions |
| REQ-3, REQ-3.1 | `AC-PAY-01-01` | `BR-01`, `BR-02` — số nguyên đồng và phải dương |
| REQ-4 | `AC-PAY-01-01` | `BR-14` — trạng thái `trả một phần` |
| REQ-5 | `AC-PAY-01-02` | `EC-01`, `BR-18` — điều kiện là `đã trả ≥ gốc`, không phải `>` |
| REQ-6, REQ-6.1 | `AC-PAY-01-03` | `AF-01`, `EC-02`, `BR-15` — cảnh báo, không chặn, không kẹp |
| REQ-7 | `AC-PAY-01-04` | `BR-22` |
| REQ-8 | `AC-PAY-01-05` | `AF-03`, `BR-16`, `BR-20` |
| REQ-8.1 | — | `EC-05` chưa có `AC-*` — xem Open Questions |
| REQ-9 | — | `EC-04` chưa có `AC-*` — xem Open Questions |
| REQ-10 | `AC-PAY-01-06` | `EC-03`, `BR-01` |
| REQ-11 | `AC-PAY-01-07` | phải có chỗ chạm được vào hành động xoá thì `AC-07` mới thực hiện được |
| REQ-11.1 | `AC-PAY-01-07` | trạng thái rỗng của danh sách đó |
| REQ-12, REQ-12.1 | `AC-PAY-01-07` | `AF-04`, `EC-07`, `BR-17` |
| REQ-13 | `AC-PAY-01-07` | `BR-18` — tính lại sau khi xoá |
| REQ-14 | — | `EC-06` chưa có `AC-*` — xem Open Questions |

Ba REQ không trace về `AC-*` nào (REQ-8.1, REQ-9, REQ-14) đều bám vào một `EC-*`
có thật trong `BF-PAY-01` mà **mục 8 của chính file đó chưa dựng tiêu chí nghiệm
thu tương ứng**. Đây là thiếu ở tầng nghiệp vụ, không phải scope creep — nêu rõ
ở Open Questions thay vì lặng lẽ giữ.

## Out of Scope

- **Màn hình *Chi tiết khoản nợ*** — thuộc `BF-DEBT-01` / `BF-OVW-02`. Lát cắt
  này chỉ cung cấp các thành phần nhận `debtId`; điểm mở form là một task
  wire-up phụ thuộc màn hình đó (xem Open Questions).
- **Sửa một lần trả đã ghi.** `PaymentsNotifier.edit` đã tồn tại trong code
  nhưng `BF-PAY-01` không có `AC-*` nào cho việc sửa — chỉ có ghi (`AF-01..03`)
  và xoá (`AF-04`). Lát cắt này không dùng tới nó.
- **Badge quá hạn và số ngày quá hạn** — `BF-DEBT-03`, v1.1. REQ-8 chỉ yêu cầu
  khoản đã tất toán **thoát khỏi** bộ đếm quá hạn đang có ở `Tổng quan`.
- **Nhắc hạn / thông báo đẩy** (`BF-RMD-01`), **xuất dữ liệu** (`BF-EXP-01`),
  **đổi đơn vị tiền** (`BF-SET-01` AC-04 — `formatMoney` còn hardcode `đ`).
- **Một lần trả trải trên nhiều khoản nợ** — `BR-13` cấm; không có phân bổ.
- **Tự động bù trừ hai khoản ngược chiều của cùng một người** — `BR-21`; số dư
  chỉ bù trừ để hiển thị, không được sinh ra một lần trả từ đó.
- Đã rà và **có xử lý** trong lát cắt này (ghi ra để rõ là đã rà soát, không phải
  bỏ sót): trả một phần (REQ-4), trả dư (REQ-6, REQ-6.1, REQ-7), trả quá hạn
  (REQ-8), và **cả hai chiều** `lend`/`borrow` — một `Payment` không có chiều
  riêng, nó thừa chiều của khoản nợ cha, mọi công thức trong `DebtCalc` chạy y
  như nhau cho hai chiều, và REQ-1 lo phần hiển thị chiều.

## Open Questions

1. **Điểm mở form chưa tồn tại.** Thứ tự trong `docs/roadmap_version.md` là
   `BF-CT-01` → `BF-DEBT-01` → `BF-PAY-01`, nhưng `lib/features/` hiện chỉ có
   `overview/`, `contacts/`, `settings/` — chưa có màn hình chi tiết khoản nợ để
   gắn nút "Ghi lần trả". Đề xuất: implement T1–T12 độc lập (các thành phần nhận
   `debtId`, test được đầy đủ) và để task wire-up chạy sau khi
   `BF-DEBT-01`/`BF-OVW-02` có màn hình đó. **Cần chốt**: đồng ý để lát cắt này
   tạm thời không có đường đi tới từ UI đang chạy, hay muốn một entry point tạm ở
   `contacts_screen.dart`?
2. **`BF-PAY-01` mục 8 thiếu 4 tiêu chí** so với mục 4 và mục 6 của chính nó:
   `AF-02` (trả thêm cho khoản đã tất toán), `EC-04` (ngày trả trước ngày phát
   sinh nợ), `EC-05` (ngày trả tương lai), `EC-06` (khoản nợ bị xoá khi form đang
   mở). Lát cắt này vẫn implement chúng theo mục 4/6 (REQ-2.1, REQ-9, REQ-8.1,
   REQ-14). **Cần chốt**: có thêm `AC-PAY-01-09..-12` vào file nghiệp vụ để chuỗi
   trace liền mạch không?
3. **Hiển thị *gốc* / *đã trả* ngay trong form** (REQ-1) bám Main Flow bước 2 và
   không có `AC-*`. Nếu muốn form gọn hơn (chỉ hiện *còn lại*), nói trước khi
   implement T4.
4. **Cảnh báo trả dư (REQ-6) và cảnh báo ngày trả bất thường (REQ-9) có gộp một
   bước xác nhận không?** Đề xuất: gộp — một dialog liệt kê mọi cảnh báo đang có,
   một lần xác nhận. Hai dialog liên tiếp cho một lần lưu là chỗ người dùng bấm
   bừa, và cảnh báo trả dư là cảnh báo không được phép bấm bừa.
