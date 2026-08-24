# BF-SET-03 — Tài khoản nhận tiền của tôi

> **Version**: v1.1 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — không thêm
> khái niệm mới; đây là **cài đặt của người dùng**, không phải `Contact`

## 1. Business Goal

Để nhắc nợ bằng mã QR (`BF-RMD-02`) thì app phải biết **tiền chảy về đâu**. Đích
đó là tài khoản ngân hàng của **chính người dùng** — không phải của đối tác.

Người dùng khai một lần, dùng cho mọi lần nhắc nợ sau đó. Không phải gõ lại số
tài khoản mỗi lần, và quan trọng hơn: không phải gõ lại **đúng** mỗi lần. Số tài
khoản gõ tay 14 chữ số vào ô chat là chỗ sai chính tả tốn tiền nhất trong toàn bộ
việc cho vay mượn.

App vẫn dùng được đầy đủ nếu để trống mục này — chỉ riêng nhắc nợ bằng QR là chưa
bật được.

## 2. Preconditions

- Người dùng có một tài khoản ngân hàng Việt Nam nhận được chuyển khoản nhanh
  (NAPAS 247). Ví điện tử/tài khoản nước ngoài ngoài phạm vi.
- Ngân hàng đó có trong danh mục sẵn trong app (`BR-28`).
- Không cần mạng, không cần đăng nhập ngân hàng, không cần app ngân hàng cài trên
  máy — đây chỉ là khai thông tin.

## 3. Main Flow

1. Người dùng mở phần cài đặt tài khoản nhận tiền.
2. Hệ thống hiện các ô: ngân hàng, số tài khoản, tên chủ tài khoản.
3. Người dùng chọn ngân hàng từ danh mục.
4. Người dùng nhập số tài khoản.
5. Người dùng nhập tên chủ tài khoản.
6. Người dùng lưu.
7. Hệ thống kiểm tra hợp lệ, lưu lại, và hiện **bản xem trước đúng như con nợ sẽ
   thấy** — gồm mã QR và bản chữ của cả ba thông tin.
8. Hệ thống báo đã lưu.

Bước 7 không phải trang trí. Sai một chữ số trong số tài khoản là lỗi **không có
gì phát hiện được về sau**: phiếu nhắc nợ vẫn sinh ra bình thường, mã QR vẫn quét
được, tiền chỉ đơn giản là không tới. Bản xem trước là lần duy nhất người dùng
đối chiếu được với thẻ/app ngân hàng đang cầm trên tay.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 3) Người dùng không tìm thấy ngân hàng của mình trong
  danh mục. Hệ thống cho tìm theo tên và tên viết tắt, và nếu vẫn không có thì
  nói rõ là **app chưa hỗ trợ ngân hàng đó**, không để người dùng tưởng mình tìm
  sai. Luồng kết thúc, mục cài đặt vẫn trống.
- **AF-02** — (tách ở bước 2) Đã khai trước đó. Các ô điền sẵn giá trị hiện tại;
  luồng chạy tiếp như sửa. Nhập lại vào cùng ba trường đó, không tạo thêm bản thứ
  hai — người dùng chỉ có **một** tài khoản nhận tiền trong app.
- **AF-03** — (tách ở bước 6) Người dùng xoá thông tin đã khai. Hệ thống xác nhận
  rồi xoá, và nói rõ hệ quả: nhắc nợ bằng QR sẽ không dùng được nữa cho tới khi
  khai lại. Không xoá kèm bất kỳ khoản nợ nào.

## 5. Business Rules

- **BR-25** — Tài khoản khai ở đây là tài khoản **người nhận tiền** ở khoản
  `cho nợ`; đó là lý do nó thuộc người dùng chứ không thuộc đối tác.
- **BR-26** — Bản xem trước phải có bản chữ của cả ba thông tin, không chỉ mã QR.
- **BR-23** — Thông tin này nằm trong máy như mọi dữ liệu khác, không đồng bộ,
  không sao lưu ra ngoài.
- **BR-27** — Nó **chỉ** rời máy khi đi kèm một phiếu nhắc nợ do người dùng chủ
  động chia sẻ.
- **BR-28** — Danh mục ngân hàng nằm trong app, không tải về.

## 6. Edge Cases

- **EC-01** — Số tài khoản có khoảng trắng, dấu chấm hoặc gạch ngang (người dùng
  copy từ app ngân hàng). Hệ thống bỏ ký tự phân cách, giữ chữ số, và hiện lại
  giá trị đã làm sạch để người dùng thấy nó đã được sửa.
- **EC-02** — Số tài khoản chứa chữ cái. Một số ngân hàng có tài khoản dạng chữ +
  số, nên hệ thống **không** chặn chữ cái; chỉ chặn rỗng và chặn ký tự không phải
  chữ/số.
- **EC-03** — Chưa chọn ngân hàng mà bấm lưu. Hệ thống từ chối và nói rõ vì sao:
  không có ngân hàng thì không sinh được mã QR.
- **EC-04** — Tên chủ tài khoản có dấu tiếng Việt. Được lưu và hiện nguyên dấu.
  Nếu chuẩn mã QR không mang được dấu thì đó là việc của phần sinh mã, **không**
  được ép người dùng gõ không dấu.
- **EC-05** — Người dùng khai tài khoản của **người khác** (ví dụ tài khoản vợ/
  chồng). Hệ thống cho phép — nó không có cách nào biết, và đây là nhu cầu thật.
  Không kiểm tra khớp tên với bất kỳ thứ gì.
- **EC-06** — Thông tin bị xoá **sau khi** đã gửi phiếu nhắc nợ cho ai đó. Các
  phiếu đã gửi không thay đổi được — chúng là ảnh/PDF đã nằm ở máy người khác.
  Hệ thống nói điều này ra lúc xác nhận xoá.

Bốn tình huống tiền bắt buộc — **trả một phần**, **trả dư**, **trả sau hạn**,
**một người có nợ hai chiều** — đều **ngoài phạm vi** file này: tính năng này
không đọc, không tính và không hiển thị bất kỳ số tiền nào. Chúng được trả lời ở
`BF-RMD-02`, nơi số tiền thật sự lên phiếu.

## 7. Postconditions

- Thành công: app có đúng một bộ *(ngân hàng, số tài khoản, chủ tài khoản)*, và
  `BF-RMD-02` sinh được phiếu có mã QR.
- Huỷ giữa đường: không có gì thay đổi, kể cả giá trị cũ nếu đang sửa.
- Sau `AF-03`: không còn tài khoản nào; nhắc nợ vẫn dùng được nhưng **không có**
  mã QR (xem `BF-RMD-02` `AF-02`), và toàn bộ khoản nợ nguyên vẹn.

## 8. Acceptance Criteria

- **AC-SET-03-01**
  - **Given** người dùng chưa khai tài khoản nhận tiền
  - **When** họ chọn ngân hàng, nhập số tài khoản và tên chủ tài khoản rồi lưu
  - **Then** app ghi nhận đủ ba thông tin, và tính năng nhắc nợ bằng mã QR trở
    nên khả dụng
- **AC-SET-03-02**
  - **Given** người dùng vừa nhập xong thông tin tài khoản
  - **When** hệ thống lưu
  - **Then** người dùng thấy ngay bản xem trước **giống cái con nợ sẽ nhận**, gồm
    mã QR và bản chữ của tên ngân hàng, số tài khoản, chủ tài khoản
- **AC-SET-03-03**
  - **Given** người dùng nhập số tài khoản có khoảng trắng hoặc dấu phân cách
  - **When** họ lưu
  - **Then** giá trị được làm sạch còn chữ và số, và giá trị đã làm sạch được
    hiện lại cho người dùng thấy
- **AC-SET-03-04**
  - **Given** người dùng chưa chọn ngân hàng
  - **When** họ lưu
  - **Then** hệ thống từ chối và nêu lý do là không sinh được mã QR khi thiếu
    ngân hàng
- **AC-SET-03-05**
  - **Given** người dùng đã khai tài khoản trước đó
  - **When** họ mở lại mục cài đặt này
  - **Then** cả ba ô hiện giá trị hiện tại, và lưu lần nữa **thay thế** bộ cũ chứ
    không tạo bộ thứ hai
- **AC-SET-03-06**
  - **Given** người dùng đã khai tài khoản và đã từng chia sẻ phiếu nhắc nợ
  - **When** họ xoá thông tin tài khoản và xác nhận
  - **Then** app không còn tài khoản nhận tiền, **không** khoản nợ nào bị ảnh
    hưởng, và lời xác nhận đã nói rõ các phiếu đã gửi không thu hồi được

## 9. Liên quan

- `BF-RMD-02` — **người tiêu thụ duy nhất** của dữ liệu này. Không có
  `BF-RMD-02` thì tính năng này không có mục đích; đó là lý do hai file cùng
  version.
- `BF-SET-01` — cùng nằm trong màn cài đặt, cùng lưu ở nơi lưu cài đặt. Nhưng
  khác bản chất: `BF-SET-01` đổi cách app **hiển thị**, còn file này thêm **dữ
  liệu của người dùng** — mất nó là mất thông tin, không chỉ mất một lựa chọn.
- `BF-EXP-01` — khi có xuất dữ liệu, bộ thông tin này phải nằm trong bản xuất.
  Bỏ sót nó thì người dùng khôi phục sổ xong vẫn phải gõ lại số tài khoản.
- `BF-CT-01` — **cố tình không** mở rộng. Lưu tài khoản của *đối tác* là một tính
  năng khác (để người dùng trả nợ chiều `đi nợ`), cần mã `BF-` riêng, và trộn hai
  thứ vào một chỗ là cách nhanh nhất để lấy sai đầu tài khoản (`BR-25`).

## 10. Điểm cần chốt

- **Danh mục ngân hàng lấy tới mức nào?** Đủ ~40 ngân hàng phổ biến, hay toàn bộ
  danh mục NAPAS (~60)? Danh mục dài hơn thì phải tìm kiếm được, và mỗi dòng là
  một mã BIN không kiểm chứng được offline nếu chép sai.
- **Có cần cho khai nhiều tài khoản không?** Bản này chốt **một**. Nhiều tài khoản
  buộc mỗi lần nhắc nợ phải chọn, tức thêm một chỗ chọn sai. Chỉ mở nếu có nhu cầu
  thật.
