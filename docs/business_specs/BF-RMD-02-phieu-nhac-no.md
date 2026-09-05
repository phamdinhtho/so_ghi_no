# BF-RMD-02 — Phiếu nhắc nợ có mã QR chuyển tiền

> **Version**: v1.1 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`,
> `Payment`, `Contact`; **không** thêm khái niệm mới. Phiếu là **dẫn xuất**, không
> lưu.

## 1. Business Goal

Nhắc nợ là phần khó nhất của việc cho vay, và nó khó vì **xã hội**, không vì kỹ
thuật. Gõ "cho mình xin lại 400k nhé" vào ô chat là một lời đòi tiền do chính
người dùng viết, kèm một dãy số tài khoản gõ tay và một con số mà người kia không
có cách nào đối chiếu.

Tính năng này đổi lời đòi tiền thành **một tờ giấy**: khoản nợ này bao nhiêu, đã
trả bao nhiêu, còn lại bao nhiêu, và một mã QR quét là chuyển được. Người dùng
gửi một tấm ảnh thay vì viết một câu; con nợ quét thay vì gõ số tài khoản. Cả hai
bớt phải nói câu khó nói, và số tiền thì không ai gõ sai.

Đây cũng là tính năng đầu tiên biến sổ nợ từ **chỗ ghi chép** thành **thứ dùng
được với người khác**. Trước nó, cả app chỉ có ích cho đúng một người.

## 2. Preconditions

- Có ít nhất một khoản nợ **chiều `cho nợ`** còn số dư dương (`BR-25`).
- Người dùng đã khai tài khoản nhận tiền (`BF-SET-03`) — nếu chưa thì xem
  `AF-02`, phiếu vẫn ra nhưng không có mã QR.
- Trên máy có ít nhất một ứng dụng nhận được ảnh (chat, mail, ghi chú). Không có
  thì phiếu vẫn lưu được ra file.
- **Không** cần mạng: sinh mã QR và vẽ phiếu là tính toán cục bộ (`BR-27`).

## 3. Main Flow

1. Người dùng mở một khoản nợ chiều `cho nợ` còn dư và chọn nhắc nợ.
2. Hệ thống dựng phiếu: tên đối tác, số tiền **còn lại**, số gốc, số đã trả, ngày
   phát sinh, hạn trả (nếu có), và mã QR chuyển tiền vào tài khoản của người dùng
   với số tiền bằng số còn lại.
3. Hệ thống hiện phiếu cho người dùng xem, **trước** khi có bất kỳ thứ gì rời máy.
4. Người dùng xem lại và chọn chia sẻ.
5. Hệ thống mở khay chia sẻ của hệ điều hành với phiếu dạng **ảnh**.
6. Người dùng chọn kênh nào cũng được — chat, mail, in ra, lưu về máy.
7. Hệ thống trao ảnh cho ứng dụng đó và kết thúc; sổ nợ **không đổi**.

Bước 3 là một cửa, không phải một màn hình xem cho vui: phiếu mang tên một người
thật và số tài khoản thật, và một khi đã gửi thì không thu hồi được. Đây là lần
duy nhất người dùng dừng lại được.

Bước 7 nói rõ điều dễ tưởng ngược: **nhắc nợ không phải một nghiệp vụ ghi sổ.**
Nó không tạo lần trả, không đổi trạng thái, không đổi hạn. Gửi mười lần thì sổ
vẫn y nguyên.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 6) Người dùng chọn **lưu về máy / in** thay vì gửi cho
  ai. Hợp lệ và có thật: cầm tờ giấy đi đòi, hoặc giữ làm bằng chứng đã nhắc. Kết
  thúc như bước 7.
- **AF-02** — (tách ở bước 2) Chưa khai tài khoản nhận tiền. Hệ thống vẫn dựng
  phiếu **đầy đủ phần số tiền** nhưng **không có mã QR**, và mời người dùng khai
  tài khoản để lần sau có QR. Không chặn — một tờ nhắc nợ không QR vẫn hơn không
  có gì, và chặn ở đây là bắt người dùng đi làm việc khác giữa lúc đang muốn nhắc
  một người.
- **AF-03** — (tách ở bước 2) Người dùng chọn dạng **PDF** thay vì ảnh. Cùng nội
  dung, cùng luồng. Ảnh là mặc định vì nó **hiện ngay trong khung chat**, còn PDF
  là tệp phải bấm mở — nhưng PDF in đẹp hơn và trông chính thức hơn, nên có chỗ
  dùng thật.
- **AF-04** — (tách ở bước 2) Đối tác này có nợ **cả hai chiều** với người dùng.
  Hệ thống nhắc **riêng người dùng** trước khi chia sẻ rằng họ cũng đang nợ người
  này, kèm số tiền. Phiếu **không** bù trừ (`BR-21`) và không nhắc gì tới khoản
  chiều kia. Người dùng chọn gửi hay không rồi luồng chạy tiếp.

## 5. Business Rules

- **BR-25** — Mã QR mã hoá tài khoản của **người nhận tiền**; với khoản `cho nợ`
  đó là người dùng. Nhắc nợ **không áp dụng** cho khoản `đi nợ`.
- **BR-26** — Mọi thông tin trên phiếu phải có bản chữ đọc được cạnh mã QR.
- **BR-27** — Phiếu được phép rời máy: người dùng chủ động, một phiếu một khoản
  nợ, không mang dữ liệu đối tác khác. Ngoại lệ có phạm vi của `BR-23`.
- **BR-01** — Số tiền trên phiếu và trong mã QR là số nguyên đồng, không thập phân.
- **BR-03** — Số tiền trên phiếu luôn dương; chiều nợ nằm ở việc phiếu này chỉ
  tồn tại cho khoản `cho nợ`.
- **BR-14** — Số tiền cần đòi là số **còn lại**, không phải số gốc — trả nhiều lần
  là trường hợp thường.
- **BR-15** — Khoản đã trả dư có số còn lại **âm**: không có gì để nhắc, xem
  `EC-02`.
- **BR-16** / **BR-20** — Khoản đã tất toán không nhắc được, kể cả khi trả muộn.
  Quá hạn tính theo ngày; đến hạn hôm nay chưa phải quá hạn.
- **BR-21** — Phiếu **không** bù trừ hai chiều. Xem `AF-04`.
- **BR-28** — Mã ngân hàng dùng để sinh QR lấy từ danh mục trong app.

## 6. Edge Cases

Bốn tình huống tiền bắt buộc, trả lời hết:

- **EC-01 · trả một phần** — Đã trả 600k trên khoản 1tr. Phiếu ghi số cần đòi là
  **400k**, và hiện cả *gốc 1tr · đã trả 600k · còn lại 400k*. Mã QR mang **400k**.
  Đây là ca dễ sai nhất và cũng đắt nhất: một phiếu đòi 1tr của người đã trả 600k
  vừa sai số vừa xúc phạm người ta, và người dùng chỉ biết sau khi đã gửi.
- **EC-02 · trả dư** — Đã trả 1.2tr trên khoản 1tr. Không có gì để nhắc; hệ thống
  **không cho** tạo phiếu và nói rõ *người này đã trả dư 200k* — tức là người dùng
  có thể đang nợ lại họ, không phải ngược lại.
- **EC-03 · trả sau hạn** — Khoản quá hạn nhưng vừa trả hết hôm qua. Đã tất toán
  nên không nhắc được (`BR-16`); phiếu nhắc nợ không tồn tại cho khoản đã xong.
- **EC-04 · nợ hai chiều** — Xem `AF-04`. Nhắc theo **khoản**, không theo người,
  nên chiều nợ trên mỗi phiếu là rõ ràng; nhưng người dùng được cảnh báo trước.

Còn lại:

- **EC-05** — Khoản nợ **không có hạn trả** (`BR-11`). Phiếu bỏ hẳn dòng hạn trả,
  **không** ghi "không có hạn" và tuyệt đối không tự bịa một hạn.
- **EC-06** — Tên đối tác rất dài, hoặc nhiều dòng. Phiếu vẫn phải đọc được: tên
  bị cắt gọn còn số tiền và tài khoản **không bao giờ** bị cắt.
- **EC-07** — Nội dung chuyển khoản không mang được dấu tiếng Việt (giới hạn của
  chuẩn QR). Hệ thống tự bỏ dấu **trong mã QR**, nhưng phần chữ trên phiếu giữ
  nguyên dấu. Người dùng không phải gõ không dấu (`BF-SET-03` `EC-04`).
- **EC-08** — Số tiền còn lại rất lớn, vượt giới hạn một lần chuyển của ngân hàng.
  App **không** biết giới hạn đó và không đoán; QR vẫn mang đủ số. Bên ngân hàng
  sẽ báo, và bản chữ (`BR-26`) cho phép chuyển nhiều lần bằng tay.
- **EC-09** — Khoản nợ bị **xoá hoặc trả hết** trong lúc màn xem phiếu đang mở.
  Hệ thống không để chia sẻ một phiếu đã sai: phiếu được dựng lại hoặc màn hình
  đóng, kèm lý do.
- **EC-10** — Không có ứng dụng nào nhận ảnh. Hệ thống vẫn cho lưu ra file và nói
  rõ đã lưu ở đâu, thay vì báo một lỗi mà người dùng không làm gì được.
- **EC-11** — Người dùng huỷ ở khay chia sẻ của hệ điều hành. Không có gì rời máy,
  không có gì thay đổi, không báo lỗi — huỷ là một lựa chọn hợp lệ.

## 7. Postconditions

- Thành công: một ảnh (hoặc PDF) đã được trao cho ứng dụng người dùng chọn. **Sổ
  nợ không thay đổi** — không lần trả mới, không đổi trạng thái, không đổi hạn.
- Huỷ ở bước xem trước hoặc ở khay chia sẻ: không có gì rời máy, không gì thay đổi.
- Sau `AF-02`: phiếu đã chia sẻ không có mã QR; tài khoản nhận tiền vẫn chưa khai.
- Ở mọi nhánh: app **không** lưu lịch sử "đã nhắc lúc nào". Đó là tính năng khác,
  cần mã `BF-` riêng — xem mục 10.

## 8. Acceptance Criteria

- **AC-RMD-02-01**
  - **Given** một khoản `cho nợ` gốc 1.000.000 đã trả 600.000, và người dùng đã
    khai tài khoản nhận tiền
  - **When** người dùng tạo phiếu nhắc nợ cho khoản đó
  - **Then** phiếu ghi số cần đòi là **400.000**, hiện đủ cả gốc / đã trả / còn
    lại, và mã QR mang số tiền **400.000**
- **AC-RMD-02-02**
  - **Given** một khoản `cho nợ` đã trả dư 200.000
  - **When** người dùng thử nhắc nợ khoản đó
  - **Then** hệ thống không tạo phiếu và cho biết khoản này đã trả dư 200.000
- **AC-RMD-02-03**
  - **Given** một khoản đã tất toán, kể cả tất toán muộn sau hạn
  - **When** người dùng xem khoản đó
  - **Then** không có đường nào tạo được phiếu nhắc nợ
- **AC-RMD-02-04**
  - **Given** một khoản chiều **`đi nợ`** (người dùng đang nợ đối tác)
  - **When** người dùng xem khoản đó
  - **Then** không có đường nào tạo phiếu nhắc nợ, vì người nhận tiền không phải
    người dùng
- **AC-RMD-02-05**
  - **Given** người dùng **chưa** khai tài khoản nhận tiền
  - **When** họ tạo phiếu cho một khoản `cho nợ` còn dư
  - **Then** phiếu vẫn được tạo với đầy đủ phần số tiền, **không** có mã QR, và
    người dùng được mời khai tài khoản
- **AC-RMD-02-06**
  - **Given** một phiếu đã dựng xong và đang hiện cho người dùng xem
  - **When** người dùng chưa chọn chia sẻ
  - **Then** chưa có gì rời khỏi máy
- **AC-RMD-02-07**
  - **Given** người dùng đã chia sẻ phiếu cho một khoản nợ, một lần hoặc nhiều lần
  - **When** kiểm tra lại khoản nợ đó
  - **Then** số gốc, các lần trả, số còn lại, trạng thái và hạn trả **không đổi**
- **AC-RMD-02-08**
  - **Given** một khoản `cho nợ` **không có hạn trả**
  - **When** phiếu được tạo
  - **Then** phiếu không có dòng hạn trả nào, và không hạn nào được tự gán
- **AC-RMD-02-09**
  - **Given** một đối tác vừa nợ người dùng vừa được người dùng nợ
  - **When** người dùng tạo phiếu cho khoản chiều `cho nợ`
  - **Then** người dùng được cho biết họ cũng đang nợ người này và bao nhiêu,
    nhưng số tiền trên phiếu **không** bị bù trừ
- **AC-RMD-02-10**
  - **Given** mọi luồng của tính năng này ở mọi nhánh
  - **When** phiếu và mã QR được sinh ra
  - **Then** không có lời gọi mạng nào, và app không cần quyền truy cập mạng
- **AC-RMD-02-11**
  - **Given** một phiếu có mã QR
  - **When** người dùng xem phiếu
  - **Then** tên ngân hàng, số tài khoản, chủ tài khoản, số tiền và nội dung
    chuyển khoản đều hiện dạng chữ đọc được, không chỉ nằm trong mã QR

## 9. Liên quan

- `BF-SET-03` — **phụ thuộc bắt buộc để có QR**, không bắt buộc để có phiếu. Đây
  là lý do `AF-02` tồn tại thay vì một precondition cứng.
- `BF-PAY-01` — nguồn của số "đã trả", tức nguồn của con số duy nhất mà `EC-01`
  nói là dễ sai nhất. Không có `BF-PAY-01` thì phiếu chỉ biết số gốc.
- `BF-OVW-02` — **đường vào**. Phiếu nhắc nợ thuộc về một khoản nợ, nên nó sống ở
  màn chi tiết khoản nợ. Không có màn đó thì tính năng này không có chỗ bấm — đúng
  cái bẫy thứ tự roadmap đã gặp ở `BF-PAY-01`.
- `BF-RMD-01` — **khác tính năng, dễ nhầm vì cùng nhóm mã.** `BF-RMD-01` là hệ
  thống nhắc **người dùng** rằng có khoản tới hạn (thông báo trên máy, cần quyền
  thông báo). File này là người dùng nhắc **đối tác**, do người dùng chủ động, và
  **không cần quyền thông báo**. Hai cái độc lập, làm cái nào trước cũng được.
- `BF-CT-02` — nhắc nợ qua gọi/SMS. Cùng mục đích, khác kênh. File này rộng hơn:
  khay chia sẻ của hệ điều hành phủ mọi kênh gửi được ảnh, nên `BF-CT-02` có thể
  co lại hoặc bỏ. → **Đã bỏ 2026-09-05**, đúng như dự đoán ở đây (review `F-004`).
- `BF-EXP-01` — cùng chạm `BR-27` (dữ liệu ra khỏi máy) nhưng ở quy mô khác:
  `BF-EXP-01` xuất **cả sổ** cho **chính người dùng**, file này xuất **một khoản**
  cho **người khác**. Đừng dùng chung một đường.
- `BF-CT-01` — cung cấp tên đối tác in trên phiếu.

## 10. Điểm cần chốt

- **Mã QR có nên khoá cứng số tiền?** Bản này chốt **có** (bằng số còn lại), vì
  đúng ý "quét là chuyển". Rủi ro: một số app ngân hàng không cho sửa số đã khoá,
  nên con nợ muốn **trả một phần** sẽ bị chặn — mà `BR-14` nói trả một phần là
  trường hợp thường. Cần thử trên app ngân hàng thật rồi chốt lại; nếu bị chặn thì
  đổi sang QR không mang số tiền, hoặc cho người dùng chọn.
- **Nội dung chuyển khoản ghi gì?** Phải giúp người dùng nhận ra tiền này của ai
  khi nó về tài khoản. Chốt sơ bộ: tên đối tác + tham chiếu khoản nợ, không dấu.
  Cần xem giới hạn độ dài của chuẩn QR trước khi chốt hẳn.
- **Có lưu lịch sử "đã nhắc" không?** Bản này **không**. Nó hữu ích (biết đã nhắc
  mấy lần, lần cuối khi nào) nhưng là dữ liệu mới, bảng mới, đổi schema — và trộn
  vào đây làm một tính năng chỉ-đọc thành một tính năng có ghi. Nếu cần thì mở
  `BF-` riêng.
- **Phiếu có nên in số dư tổng của đối tác?** Bản này **không** — `BR-27` giới hạn
  phiếu ở dữ liệu của **một** khoản nợ. In tổng là gửi cho người khác một phần bức
  tranh tài chính của người dùng.
