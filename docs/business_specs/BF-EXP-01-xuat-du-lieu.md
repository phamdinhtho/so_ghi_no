# BF-EXP-01 — Xuất toàn bộ sổ ra file

> **Version**: v1.2 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`,
> `Debt`, `Payment` và cài đặt. Không thêm khái niệm mới.

## 1. Business Goal

App đã nói với người dùng **"mất máy là mất sổ"** ngay trên màn Cài đặt từ v1.0.
Cho tới khi tính năng này xong, đó là một lời cảnh báo **không kèm giải pháp** —
app thừa nhận nó sẽ làm mất dữ liệu và không đưa ra đường nào để tránh.

`BR-24` gọi đây là **nghĩa vụ của sản phẩm**, không phải tính năng phụ. Một sổ nợ
offline không có đường sao lưu là một sổ nợ hứa sẽ mất: máy vỡ, máy mất, gỡ app
để cài lại, đổi điện thoại — bốn chuyện thường, và cả bốn hiện đang mất sạch.

Người dùng cần đúng một thứ: **một file mà họ tự giữ được**, và ngày nào đó nạp
lại được (`BF-EXP-02`).

## 2. Preconditions

- Không có điều kiện nào về dữ liệu: sổ trống cũng xuất được (xem `AF-02`).
- Trên máy có ít nhất một chỗ nhận file (chat, mail, ổ đĩa, ứng dụng ghi chú).
  Không có thì vẫn lưu được ra file, xem `EC-05`.
- **Không** cần mạng. Việc dựng file là hoàn toàn cục bộ; nơi người dùng gửi nó
  tới là chuyện của ứng dụng khác.

## 3. Main Flow

1. Người dùng chọn xuất dữ liệu ở màn Cài đặt.
2. Hệ thống đọc toàn bộ sổ và dựng một file duy nhất.
3. Hệ thống hiện **tóm tắt những gì có trong file**: bao nhiêu đối tác, bao nhiêu
   khoản nợ, bao nhiêu lần trả, và có kèm tài khoản nhận tiền hay không.
4. Người dùng xem tóm tắt và chọn chia sẻ.
5. Hệ thống mở khay chia sẻ của hệ điều hành với file đó.
6. Người dùng chọn nơi giữ: gửi cho chính mình qua chat/mail, lưu vào ổ đĩa, cắm
   sang máy khác — kênh nào cũng được.
7. Hệ thống trao file cho ứng dụng đó và kết thúc; **sổ không thay đổi gì**.

Bước 3 không phải trang trí, và nó là bước dễ bị bỏ nhất. Một thông báo "đã xuất
xong!" trên một file **rỗng** là kết cục tệ nhất của cả tính năng này: người dùng
tin là mình đã có bản sao lưu, cất file đi, và chỉ phát hiện ra sự thật vào đúng
cái ngày họ cần nó. Con số ở bước 3 là cách duy nhất họ đối chiếu được với sổ đang
mở.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 6) Người dùng **lưu file về máy** thay vì gửi đi đâu.
  Hợp lệ và phổ biến nhất. Kết thúc như bước 7.
- **AF-02** — (tách ở bước 2) Sổ đang trống. Hệ thống **vẫn xuất**, nhưng tóm tắt
  ở bước 3 nói rõ file không có dòng nào. Không chặn: chặn ở đây dạy người dùng
  rằng nút này "thỉnh thoảng không chạy", còn một file rỗng có nhãn rõ ràng thì
  vô hại.
- **AF-03** — (tách ở bước 6) Người dùng huỷ ở khay chia sẻ. Không có gì rời máy,
  không có gì thay đổi. Xem `EC-06`.

## 5. Business Rules

- **BR-24** — Người dùng phải luôn có đường tự xuất dữ liệu ra file; đây là nghĩa
  vụ của sản phẩm.
- **BR-29** — Bản xuất được phép rời khỏi máy: cả sổ, cho **chính người dùng**.
  Ngoại lệ có phạm vi của `BR-23`.
- **BR-31** — Xuất là đường mà `BF-EXP-02` mời người dùng đi qua **trước khi**
  ghi đè sổ. Tính năng này vì thế cũng là cơ chế hoàn tác của tính năng kia.
- **BR-01** / **BR-33** — Mọi giá trị tiền trong file là số nguyên đồng, không
  phần thập phân.
- **BR-03** — Chiều nợ ghi thành thuộc tính riêng trong file, **không** ghi bằng
  dấu của số tiền.
- **BR-18** — Trạng thái và số dư là **dẫn xuất**, nên **không** có trong file.
  Xem `EC-01`.

## 6. Edge Cases

- **EC-01 · giá trị dẫn xuất** — File chứa **chỉ dữ liệu được lưu**: đối tác,
  khoản nợ, lần trả, cài đặt. Nó **không** chứa số còn lại, trạng thái, số ngày
  quá hạn hay bất kỳ tổng nào. Ghi chúng vào là tạo ra nguồn sự thật thứ hai, và
  một bản khôi phục có thể **mâu thuẫn với chính file sinh ra nó** (`BR-18`).
- **EC-02 · tài khoản nhận tiền** — Bộ *(ngân hàng, số tài khoản, chủ tài khoản)*
  của `BF-SET-03` **có** trong file. Bỏ sót nó nghĩa là người dùng khôi phục xong
  vẫn phải gõ lại số tài khoản của chính mình — đúng con số mà `BF-SET-03` tồn tại
  để họ không phải gõ lại.
- **EC-03 · ghi chú có ký tự đặc biệt** — Ghi chú chứa dấu phẩy, dấu ngoặc kép,
  xuống dòng, emoji đều phải ra vào nguyên vẹn. Đây là lý do chính của quyết định
  ở mục 10.
- **EC-04 · sổ rất lớn** — Vài nghìn dòng. Việc dựng file không được đóng băng
  giao diện, và không có giới hạn số dòng nào bị áp âm thầm.
- **EC-05 · không có ứng dụng nào nhận file** — Hệ thống vẫn lưu ra file và nói
  rõ **đã lưu ở đâu**, thay vì báo một lỗi mà người dùng không làm gì được.
- **EC-06 · huỷ ở khay chia sẻ** — Không báo lỗi. Huỷ là một lựa chọn hợp lệ.
- **EC-07 · xuất nhiều lần** — Mỗi bản xuất là một file **riêng**, tên có ngày,
  không ghi đè bản trước. Người dùng giữ được nhiều mốc thời gian. Mỗi file là
  một **bản chụp** tại lúc xuất; app không lưu lịch sử sửa, nên các file cũ là
  cách duy nhất xem lại sổ trước khi sửa — màn Cài đặt nói rõ điều đó ngay dưới
  nút xuất (2026-09-05, review `F-009`). **Không** gọi đó là audit trail: file là
  của người dùng, sửa được, không có chữ ký.

Bốn tình huống tiền bắt buộc — **trả một phần**, **trả dư**, **trả sau hạn**,
**một người nợ hai chiều** — đều **không phải trường hợp riêng** ở đây, và đó
chính là điểm: file ghi các **lần trả** đúng như đã lưu, nên cả bốn tự khớp khi
khôi phục. Nếu tính năng này cần biết tới bất kỳ tình huống nào trong bốn cái đó,
tức là nó đang xuất giá trị dẫn xuất — vi phạm `EC-01`.

## 7. Postconditions

- Thành công: một file đã được trao cho ứng dụng người dùng chọn. **Sổ không thay
  đổi** — không dòng nào được thêm, sửa, xoá.
- Huỷ ở bước xem tóm tắt hoặc ở khay chia sẻ: không có gì rời máy, không gì đổi.
- App **không** lưu lịch sử "đã xuất lúc nào" và **không** nhắc người dùng xuất
  lại. Đó là tính năng khác, cần mã `BF-` riêng — xem mục 10.

## 8. Acceptance Criteria

- **AC-EXP-01-01**
  - **Given** một sổ có đối tác, khoản nợ và lần trả
  - **When** người dùng xuất dữ liệu
  - **Then** file chứa **toàn bộ** đối tác, khoản nợ và lần trả đang có, không
    thiếu dòng nào và không áp giới hạn nào
- **AC-EXP-01-02**
  - **Given** file vừa được dựng
  - **When** người dùng xem trước khi chia sẻ
  - **Then** họ thấy số lượng đối tác, khoản nợ, lần trả trong file, và biết file
    có kèm tài khoản nhận tiền hay không
- **AC-EXP-01-03**
  - **Given** một khoản nợ đã được trả một phần
  - **When** file được dựng
  - **Then** file chứa **các lần trả** đã lưu, và **không** chứa số còn lại,
    trạng thái hay bất kỳ tổng nào
- **AC-EXP-01-04**
  - **Given** người dùng đã khai tài khoản nhận tiền
  - **When** file được dựng
  - **Then** ngân hàng, số tài khoản và chủ tài khoản đều có trong file
- **AC-EXP-01-05**
  - **Given** một khoản nợ chiều `đi nợ` và một khoản chiều `cho nợ`
  - **When** file được dựng
  - **Then** chiều của từng khoản là một thuộc tính riêng, và **mọi** số tiền
    trong file đều dương
- **AC-EXP-01-06**
  - **Given** một ghi chú chứa dấu phẩy, dấu ngoặc kép và ký tự xuống dòng
  - **When** file được dựng rồi đọc lại
  - **Then** ghi chú giống **từng ký tự** với bản trong sổ
- **AC-EXP-01-07**
  - **Given** sổ đang trống
  - **When** người dùng xuất dữ liệu
  - **Then** hệ thống vẫn tạo file, và tóm tắt nói rõ file không có dòng nào
- **AC-EXP-01-08**
  - **Given** người dùng đã xuất dữ liệu, một lần hoặc nhiều lần
  - **When** kiểm tra lại sổ
  - **Then** không đối tác, khoản nợ, lần trả hay cài đặt nào bị thay đổi
- **AC-EXP-01-09**
  - **Given** người dùng xuất dữ liệu hai lần trong cùng một ngày
  - **When** cả hai file được giữ lại
  - **Then** hai file **không** ghi đè lẫn nhau
- **AC-EXP-01-10**
  - **Given** mọi luồng của tính năng này
  - **When** file được dựng
  - **Then** không có lời gọi mạng nào, và app không cần quyền truy cập mạng

## 9. Liên quan

- `BF-EXP-02` — **cặp không thể tách**. Một file xuất ra mà không nạp lại được
  chỉ là một file. Định dạng do file này quyết định và `BF-EXP-02` phải đọc được
  đúng nó.
- `BF-SET-03` — nguồn của `EC-02`. Bộ tài khoản nhận tiền phải nằm trong bản xuất.
- `BF-RMD-02` — cùng chạm việc "dữ liệu ra khỏi máy" nhưng là **hai đường khác
  nhau, cố tình không dùng chung** (`BR-29`): file này là *cả sổ* cho *chính
  người dùng*, phiếu nhắc nợ là *một khoản nợ* cho *người khác*. Dùng chung một
  đường xuất là cách nhanh nhất để một ngày nào đó cả sổ đi ra ngoài.
- `BF-SET-01` — nơi hiển thị câu "mất máy là mất sổ" từ v1.0. Khi tính năng này
  xong, câu đó phải được viết lại: nó không còn là cảnh báo suông.

## 10. Điểm cần chốt

- **Định dạng: JSON, không CSV — và đây là chỗ sửa lại roadmap.**
  [roadmap_version.md](../roadmap_version.md) đoán `csv`. Đoán sai, vì ba lý do:
  (a) đây là **ba bảng có quan hệ** cộng thêm cài đặt, nên CSV là 4 file hoặc 1
  file dẹt không nạp lại được; (b) `EC-03` — ghi chú có dấu phẩy, ngoặc kép và
  xuống dòng là đúng những thứ escaping của CSV làm sai, và làm sai **âm thầm**;
  (c) JSON **không cần thêm dependency nào**, CSV thì cần.
  Cái đánh đổi mất đi: mở được bằng Excel. Chấp nhận, vì mục đích ở đây là **khôi
  phục sang máy khác**, không phải phân tích số liệu. Muốn có bản đọc được bằng
  mắt thì đó là một `BF-` khác.
- **Có nhắc người dùng sao lưu định kỳ không?** Bản này **không**. Nó hữu ích thật
  (một sổ nợ 2 năm không có bản sao lưu là một rủi ro thật), nhưng cần lưu "lần
  xuất cuối" — dữ liệu mới, và có thể cả thông báo — nên nó là `BF-` riêng, làm
  sau khi cặp `EXP` chạy được.
- **Có mã hoá file không?** Bản này **không**. File chứa tên người và số tiền, và
  người dùng sẽ tự chọn chỗ giữ nó. Thêm mật khẩu là thêm một cách mất sạch dữ
  liệu — quên mật khẩu bản sao lưu thì bản sao lưu không còn tồn tại. Nếu mở thì
  phải mở cùng `BF-SET-02` (khoá ứng dụng), không mở lẻ.
