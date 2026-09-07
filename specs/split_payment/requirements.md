# Requirements — `split_payment`

> **Nghiệp vụ**: [`BF-PAY-03` — Chia một số tiền cho nhiều khoản](../../docs/business_specs/BF-PAY-03-chia-mot-so-tien-cho-nhieu-khoan.md)
> **Phủ các tiêu chí**: `AC-PAY-03-01`, `-02`, `-03`, `-04`, `-05`, `-06`, `-07`,
> `-08`, `-09`, `-10`, `-11`, `-12`, `-13`
> **Để lại cho lát cắt sau**: không còn `AC-*` nào.

## Overview

Nhận **một số tiền** từ một đối tác rồi chia cho các khoản còn nợ của chính người
đó: hệ thống điền sẵn theo thứ tự ưu tiên (`BR-45`), người dùng tích chọn và sửa
lại, và mỗi khoản có phần chia lớn hơn 0 nhận **một lần trả riêng** (`BR-42`).

**Dừng ở một màn hình chia trong sổ của một đối tác.** Không đổi schema, không
thêm model, không thêm khái niệm — mọi lần trả tạo qua đường `Payment` đã có của
`BF-PAY-01`. Vì sao tính năng này tồn tại: xem file `BF-PAY-03`, đừng chép lại.

## User Stories

- Là **người dùng**, tôi muốn **đưa vào một số tiền vừa nhận rồi chia cho các
  khoản của người đó trong một màn hình**, để **không phải mở từng khoản và tự
  cộng trừ** — chỗ tự cộng trừ là chỗ tôi hay sai mà không biết mình sai.
- Là **người dùng**, tôi muốn **sửa lại cách hệ thống chia**, để **sổ ghi đúng
  thoả thuận thật** khi người trả nói rõ "số này trả cho khoản tháng 7".
- Là **người dùng**, tôi muốn **thấy còn bao nhiêu chưa phân bổ**, để **biết mình
  đã chia hết chưa** thay vì tự nhẩm.

## Acceptance Criteria (EARS)

**REQ-1**: WHEN người dùng mở sổ của một đối tác có **từ 2 khoản còn nợ trở lên ở
cùng một chiều** THEN hệ thống SHALL hiển thị đường vào "Chia một số tiền".

**REQ-1.1**: IF đối tác đó có **ít hơn 2 khoản còn nợ** THEN hệ thống SHALL không
hiển thị đường vào đó — một khoản thì `BF-PAY-01` đã đủ và ngắn hơn.

**REQ-1.2**: IF **cả hai chiều** đều có từ 2 khoản còn nợ trở lên THEN hệ thống SHALL
bắt chọn chiều **trước khi** liệt kê khoản, và SHALL chỉ liệt kê khoản của chiều đã
chọn. Không có lựa chọn "cả hai chiều".

**REQ-1.3**: IF chỉ **một** chiều có từ 2 khoản còn nợ trở lên THEN hệ thống SHALL
dùng luôn chiều đó và SHALL không hỏi — hỏi rồi mở màn chia cho một dòng là đúng thứ
`REQ-1.1` tránh.

**REQ-2**: WHEN người dùng nhập số tiền nhận được THEN hệ thống SHALL chỉ chấp nhận
**số nguyên dương**, đơn vị đồng.

**REQ-3**: WHEN danh sách khoản hiện ra lần đầu THEN hệ thống SHALL tự tích chọn mọi
khoản còn nợ của chiều đã chọn và điền sẵn phần chia **theo tỉ lệ số còn lại** của
từng khoản (`BR-46`), xếp theo thứ tự **quá hạn → sắp tới hạn → cũ nhất** (`BR-45`).

**REQ-3.1**: IF phép chia tỉ lệ không ra số nguyên đồng THEN hệ thống SHALL làm tròn
**xuống** từng phần và dồn phần lẻ còn thừa vào khoản **đầu tiên còn chỗ nhận** theo
thứ tự trên; tổng các phần chia SHALL luôn bằng đúng số tiền nhận.

**REQ-3.2**: IF một khoản đang ở trạng thái `trả một phần` THEN phần chia đề xuất
cho khoản đó SHALL không vượt quá **số còn lại**, không phải số tiền gốc.

**REQ-4**: WHILE người dùng đang ở màn chia, hệ thống SHALL hiển thị **số chưa phân
bổ** = số tiền nhận − tổng các phần đã chia, và cập nhật nó sau **mỗi** thay đổi.

**REQ-5**: WHEN người dùng bỏ tích một khoản THEN hệ thống SHALL đặt phần chia của
khoản đó về 0 và cộng lại vào số chưa phân bổ, và SHALL **không** tự chia lại phần
đó cho khoản khác.

**REQ-6**: WHEN người dùng sửa tay phần chia của một khoản THEN hệ thống SHALL giữ
nguyên số người dùng gõ và SHALL **không** sắp lại theo thứ tự gợi ý — gợi ý chỉ
chạy một lần ở `REQ-3`.

**REQ-7**: IF số chưa phân bổ khác 0 THEN hệ thống SHALL vô hiệu hành động xác nhận
và SHALL nêu rõ đang **thiếu** hay **thừa** bao nhiêu.

**REQ-8**: IF số tiền nhận lớn hơn **tổng số còn nợ** của các khoản đang liệt kê
THEN hệ thống SHALL nêu rõ số dư và SHALL yêu cầu người dùng chọn một trong hai:
giảm số tiền nhận xuống, hoặc đặt phần dư vào **một khoản cụ thể**.

**REQ-8.2**: WHEN hệ thống nêu số dư ở `REQ-8` THEN lựa chọn **mặc định** SHALL là
**giảm số tiền nhận**; đặt phần dư vào một khoản SHALL là lựa chọn phụ mà người dùng
phải chủ động chọn.

**REQ-8.1**: WHEN phần chia của một khoản vượt quá số còn lại của khoản đó THEN hệ
thống SHALL cảnh báo nêu rõ **dư bao nhiêu cho khoản nào**, SHALL cho lưu nếu người
dùng xác nhận, và số còn lại của khoản đó SHALL thành **số âm** — tuyệt đối không
kẹp về 0.

**REQ-9**: WHEN người dùng xác nhận và số chưa phân bổ bằng 0 THEN hệ thống SHALL
tạo **một lần trả cho mỗi khoản có phần chia lớn hơn 0**, với số tiền bằng đúng phần
chia của khoản đó.

**REQ-9.1**: IF một khoản có phần chia bằng 0 THEN hệ thống SHALL **không** tạo lần
trả nào cho khoản đó.

**REQ-9.2**: WHEN các lần trả đã được tạo THEN hệ thống SHALL cập nhật số còn lại và
trạng thái của từng khoản, số dư của đối tác, và các tổng ở những màn khác.

**REQ-10**: IF một khoản không còn tồn tại tại thời điểm lưu THEN hệ thống SHALL bỏ
qua khoản đó, SHALL **giữ lại** những lần trả đã tạo thành công, và SHALL báo lỗi
nêu rõ khoản nào chưa ghi được.

**REQ-11**: WHEN người dùng huỷ ở bất kỳ bước nào THEN hệ thống SHALL không tạo lần
trả nào và không thay đổi gì trong sổ.

**REQ-12**: WHEN một lần trả được tạo từ màn này THEN ngày trả SHALL là **hôm nay**,
và lát cắt này SHALL không cho chọn ngày khác.

**REQ-13**: WHEN màn chia mở ra THEN hệ thống SHALL điền sẵn **một ô ghi chú dùng
chung cho cả lần chia**, dạng *"Chia từ &lt;số tiền&gt; ngày &lt;dd/MM&gt;"*.

**REQ-13.1**: WHEN người dùng sửa hoặc xoá ô ghi chú đó THEN hệ thống SHALL dùng
đúng nội dung cuối cùng cho **mọi** lần trả được tạo, **kể cả khi để trống** — không
có lần trả nào mang ghi chú khác lần trả kia trong cùng một lần chia.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-PAY-03-01` | đường vào của luồng chính |
| REQ-1.1 | `AC-PAY-03-10` | `EC-05`; AC thêm 2026-09-07 theo Open Question 1 |
| REQ-1.2 | `AC-PAY-03-06` | `BR-44`, `BR-21` — không tự bù trừ hai chiều |
| REQ-1.3 | `AC-PAY-03-06`, `-10` | chốt 2026-09-07 — chỉ chào chiều có ≥ 2 khoản |
| REQ-2 | `AC-PAY-03-11` | `BR-01`, `BR-02`; AC thêm 2026-09-07 |
| REQ-3 | `AC-PAY-03-01`, `-02` | `BR-46` chia tỉ lệ · `BR-45` thứ tự hiển thị |
| REQ-3.1 | `AC-PAY-03-02` | `EC-07`, `BR-01`, `BR-46` — làm tròn xuống, phần lẻ vào khoản đầu còn chỗ |
| REQ-3.2 | `AC-PAY-03-07` | `BR-14` — trên số còn lại, không phải số gốc |
| REQ-4 | `AC-PAY-03-03` | số chưa phân bổ là thứ người dùng nhìn để biết đã đủ chưa |
| REQ-5 | `AC-PAY-03-03` | |
| REQ-6 | `AC-PAY-03-04` | `BR-45` — gợi ý không phải ràng buộc |
| REQ-7 | `AC-PAY-03-03` | `BR-43` — còn dư thì không cho lưu |
| REQ-8 | `AC-PAY-03-05` | `AF-02` |
| REQ-8.2 | `AC-PAY-03-05` | chốt 2026-09-07 — mặc định là sửa số tiền, vì vượt tổng nợ thường là gõ nhầm |
| REQ-8.1 | `AC-PAY-03-05` | `BR-15` — trả dư cho lưu, số còn lại âm |
| REQ-9, REQ-9.1 | `AC-PAY-03-01`, `-04` | `BR-42`, `BR-13` — N lần trả riêng lẻ |
| REQ-9.2 | `AC-PAY-03-01` | `BR-18`, `BR-22` — trạng thái và tổng là dẫn xuất |
| REQ-10 | `AC-PAY-03-08` | `AF-06` — không rollback lần trả đã ghi |
| REQ-11 | `AC-PAY-03-09` | |
| REQ-12 | `AC-PAY-03-12` | `EC-09`; AC thêm 2026-09-07 |
| REQ-13, REQ-13.1 | `AC-PAY-03-13` | chốt 2026-09-07 — bù lại chỗ `BR-42` đau: sổ không nhớ N lần trả đi cùng nhau, ghi chú thì nhắc được |

## Out of Scope

- **Không chia cho nhiều đối tác cùng lúc** (`BR-44`). Ca "một người trả hộ cả
  nhóm" không được phủ ở lát cắt này.
- **Không có đường vào từ màn Sổ nợ tổng** — ở đó chưa biết tiền của ai, mà `BR-44`
  bắt phải biết trước.
- **Không có khái niệm "lần trả gộp" và không có hoàn tác một lần chia** (`BR-42`).
  Muốn sửa thì xoá từng lần trả bằng đường đã có của `BF-PAY-01`.
- **Không cho chọn ngày trả khác hôm nay** (`REQ-12`). Cần ngày khác thì dùng
  `BF-PAY-01`.
- **Không đổi schema, không thêm bảng, không thêm model.**
- **Không tự động bù trừ hai chiều** — số dư hiển thị của đối tác vẫn bù trừ như cũ
  (`BR-21`), đó là chuyện khác và không đổi ở đây.

Bốn tình huống bắt buộc rà với mọi feature chạm tiền — **đã rà, đều nằm trong phạm
vi**, không cái nào bị bỏ:

| Tình huống | Ở đâu |
|---|---|
| Trả một phần | `REQ-3.2` — đề xuất tính trên số còn lại |
| Trả dư | `REQ-8`, `REQ-8.1` — cảnh báo, cho lưu, số còn lại âm |
| Trả sau hạn | Không chặn, không cảnh báo (`BR-16`); khoản tất toán thoát cảnh báo hạn. Không có `REQ-x` riêng vì **không có hành vi đặc biệt nào** để viết |
| Cùng người nợ hai chiều | `REQ-1.2` — bắt chọn chiều trước |

## Open Questions

*(không còn câu hỏi mở — cả 4 đã chốt 2026-09-07, xem bảng dưới)*

## Quyết định đã chốt

| # | Câu hỏi | Chốt | Hệ quả trong file |
|---|---|---|---|
| 1 | Ba `REQ-x` không trace về `AC-*` nào | Thêm tiêu chí vào `BF-PAY-03` chứ không cắt `REQ` | `AC-PAY-03-10`, `-11`, `-12`; bảng trace hết mồ côi |
| 2 | Có tự điền ghi chú không | **Có**, một ô dùng chung, **sửa được** | `REQ-13`, `REQ-13.1`, `AC-PAY-03-13` |
| 3 | Tên nút | **"Chia một số tiền"** | Giữ nguyên tên đang dùng khắp hai file |
| 4 | Phần dư khi vượt tổng nợ | Mặc định gợi ý **sửa lại số tiền** | `REQ-8`, `REQ-8.2` |
| 5 | Cách chia gợi ý | **Theo tỉ lệ số còn lại**, không vét dần | `REQ-3`, `REQ-3.1`, `BR-46`; `AC-PAY-03-01`/`-02` viết lại |
| 6 | Khi nào hỏi chiều | Chỉ chào chiều có **≥ 2 khoản còn nợ** | `REQ-1.2`, `REQ-1.3` |
| 7 | Ô nhập số tiền | **Chuyển** `amount_field.dart` sang `core/widgets/` | Một task cơ học trong `tasks.md` |

⚠️ **Về câu 5**: chủ dự án chốt chia tỉ lệ **sau khi** được nêu rõ hai hệ quả — trả
một phần tổng nợ thì **không khoản nào tất toán**, và khoản quá hạn **không** được
trả trước dù `BR-45` xếp nó lên đầu. `AC-PAY-03-01` và `-02` đã viết lại theo số của
cách tỉ lệ.

📌 Về câu 3: tên phải trung tính vì chiều `borrow` là người dùng **đi trả**, không
phải nhận — nên mọi tên kiểu "tiền vừa nhận" đều sai một nửa số ca.

📌 Về câu 1, bài học đáng giữ: bảng trace của tầng dưới là thứ **kiểm tra ngược**
tầng nghiệp vụ. Ba hành vi đó đã được nghĩ tới từ đầu nhưng nằm ở `EC-*`/`BR-*`,
không thành tiêu chí nghiệm thu — và chỉ lộ ra khi phải điền cột "Trace về".
