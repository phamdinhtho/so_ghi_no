# BF-EXP-02 — Nhập lại sổ từ file sao lưu

> **Version**: v1.2 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`,
> `Debt`, `Payment` và cài đặt. Không thêm khái niệm mới.

## 1. Business Goal

`BF-EXP-01` cho người dùng một file. Tính năng này là thứ **làm file đó có nghĩa**
— không có nó, bản xuất chỉ là một tệp nằm im mà không ai lấy lại được gì từ đó.

Hai tình huống thật, và cả hai là lý do người dùng yêu cầu tính năng này: **máy
mới** (đổi điện thoại, hoặc cài lại sau khi gỡ) và **máy khác** (chuyển sổ sang
máy dự phòng). Cả hai đều là: đây là file của tôi, hãy làm cho sổ trên máy này
giống đúng nó.

Đây cũng là tính năng **phá huỷ nhất** trong cả app — nó xoá cả sổ — nên phần lớn
spec dưới đây là về việc **không làm mất dữ liệu của người dùng theo cách họ không
lường được**.

## 2. Preconditions

- Người dùng có một file do `BF-EXP-01` của **cùng app này** tạo ra.
- Trên máy có cách chọn file (trình quản lý tệp của hệ điều hành).
- **Không** cần mạng.

## 3. Main Flow

1. Người dùng chọn nhập dữ liệu ở màn Cài đặt.
2. Người dùng chọn file từ trình chọn tệp của hệ điều hành.
3. Hệ thống đọc và kiểm tra **toàn bộ** file, **chưa ghi gì cả**.
4. Hệ thống hiện những gì **sẽ vào**: bao nhiêu đối tác, khoản nợ, lần trả, có
   kèm tài khoản nhận tiền hay không, và file được xuất ngày nào.
5. Hệ thống hiện những gì **sẽ mất**: đúng số đối tác, khoản nợ, lần trả đang có
   trong sổ hiện tại.
6. Nếu sổ hiện tại không rỗng, hệ thống **mời người dùng xuất sổ hiện tại ra
   trước** (`BR-31`).
7. Người dùng xác nhận.
8. Hệ thống xoá sổ hiện tại và ghi nội dung file vào, **trong một giao dịch duy
   nhất**.
9. Hệ thống báo đã xong, kèm số dòng đã nhập.

Bước 3 và bước 8 là hai nửa của cùng một cam kết: **kiểm hết trước, rồi ghi một
lần**. Đọc file dần rồi ghi dần là cách tạo ra một cuốn sổ nửa cũ nửa mới —
người dùng không biết đã mất gì, không biết đã được gì, và không có cách nào gỡ
(`BR-32`).

Bước 5 và bước 6 là hai thứ khác nhau, và cần cả hai. Bước 5 nói **cái gì và bao
nhiêu** sẽ mất — một lời xác nhận "Bạn có chắc không?" là vô nghĩa ở đây. Bước 6
mới là thứ thực sự cứu được người dùng: nó biến một thao tác **không hoàn tác
được** thành hoàn tác được, và nó tốn của họ đúng một lần bấm.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 5) Sổ hiện tại **đang trống**. Không có gì để mất, nên
  bỏ bước 5 và bước 6. Vẫn xác nhận ở bước 7 — đây vẫn là ghi dữ liệu.
- **AF-02** — (tách ở bước 6) Người dùng chọn xuất sổ hiện tại ra trước. Hệ thống
  chạy `BF-EXP-01`, rồi **quay lại đúng bước 6** với file nhập vẫn đang chờ.
  Không bắt họ chọn lại file — bắt chọn lại là phạt người dùng vì đã cẩn thận.
- **AF-03** — (tách ở bước 2) Người dùng huỷ ở trình chọn tệp. Kết thúc, không có
  gì thay đổi.
- **AF-04** — (tách ở bước 7) Người dùng không xác nhận. Sổ hiện tại **nguyên
  vẹn**, file nhập bị bỏ.

## 5. Business Rules

- **BR-30** — Nhập là **thay thế toàn bộ**, không trộn. Không có chế độ trộn, và
  đó là quyết định nghiệp vụ chứ không phải giới hạn kỹ thuật — xem mục 10.
- **BR-31** — Sổ không rỗng thì phải nêu **cái gì và bao nhiêu** sẽ mất, và phải
  mời xuất ra trước.
- **BR-32** — Hợp lệ **toàn bộ** trước khi ghi dòng đầu tiên. Không nhập một phần.
- **BR-33** — Tiền là số nguyên đồng. Một giá trị tiền có phần thập phân làm **cả
  file** bị từ chối; **không** làm tròn.
- **BR-02** — Số tiền trong file phải dương. Số 0 hoặc số âm là file sai.
- **BR-03** — Chiều nợ đọc từ thuộc tính chiều. Một số tiền âm là **dữ liệu sai**,
  không phải "nợ chiều ngược lại".
- **BR-13** — Mỗi lần trả thuộc đúng một khoản nợ. Một lần trả trỏ tới khoản nợ
  không có trong file là file sai.
- **BR-09** — Xoá đối tác kéo theo khoản nợ và lần trả của họ. Ở đây điều đó áp
  cho **toàn bộ** sổ cũ.
- **BR-18** — Trạng thái và số dư là dẫn xuất. File không chứa chúng, và nếu có
  thì bị **bỏ qua**, không đọc — xem `EC-02`.

## 6. Edge Cases

- **EC-01 · file không phải của app này** — Ảnh, PDF, file JSON của app khác. Hệ
  thống từ chối và nói rõ **đây không phải file sao lưu của Sổ Ghi Nợ**, chứ không
  báo một lỗi kỹ thuật. Sổ không đổi.
- **EC-02 · file có sẵn giá trị dẫn xuất** — Một file được sửa tay, có thêm "số
  còn lại". Hệ thống **bỏ qua** các trường đó và tính lại từ các lần trả. Tin vào
  một số dư ghi trong file là để cho một file sai định nghĩa lại số tiền
  (`BR-18`).
- **EC-03 · file từ bản app mới hơn** — Từ chối, và nói rõ **cần cập nhật app**.
  Đoán ý một định dạng chưa biết là cách âm thầm làm mất những trường mà bản này
  chưa hiểu.
- **EC-04 · tiền có phần thập phân** — `BR-33`. Cả file bị từ chối, nêu rõ dòng
  nào. Không làm tròn, kể cả `.0`.
- **EC-05 · lần trả trỏ tới khoản nợ không tồn tại** — File sai (`BR-13`). Từ
  chối cả file, **không** âm thầm bỏ dòng đó: bỏ một lần trả là đổi số dư của một
  khoản nợ, và người dùng sẽ không biết.
- **EC-06 · khoản nợ trỏ tới đối tác không tồn tại** — Cùng cách xử lý.
- **EC-07 · file rỗng đúng định dạng** — Hợp lệ. Nhập vào cho ra **sổ trống**, và
  bước 4/5 phải nói rõ điều đó trước khi xác nhận. Đây là ca dễ gây mất dữ liệu
  nhất mà vẫn "đúng luật", nên con số ở bước 4 phải hiện cả khi nó là 0.
- **EC-08 · file bị cắt ngang** — Tải dở, copy dở. Từ chối cả file. `BR-32` khiến
  đây là ca **an toàn**: không có gì được ghi.
- **EC-09 · trùng tên đối tác trong file** — Hợp lệ (`BR-06`). Nhập thành **hai
  đối tác riêng**. Đây chính là lý do không trộn được — xem `BR-30`.
- **EC-10 · nhập giữa lúc đang xem một khoản nợ** — Sau khi nhập, các mã trong sổ
  hoàn toàn khác. Màn hình đang mở phải nhận ra khoản nợ nó đang xem không còn và
  thoát ra, đúng như khi khoản đó bị xoá.
- **EC-11 · lỗi khi đang ghi** — Hết pin, hết dung lượng. Giao dịch phải rollback:
  **hoặc** sổ cũ nguyên vẹn, **hoặc** sổ mới đầy đủ, không có trạng thái thứ ba.

Bốn tình huống tiền bắt buộc: **trả một phần**, **trả dư**, **trả sau hạn**, **nợ
hai chiều** — cả bốn tự khớp, vì file chứa các **lần trả** thật và trạng thái được
tính lại sau khi nhập (`EC-02`). Cách duy nhất làm sai bốn cái này là đọc một số
dư có sẵn trong file, mà `EC-02` cấm.

## 7. Postconditions

- Thành công: sổ trở thành **đúng** nội dung file — không nhiều hơn, không ít hơn.
  Sổ cũ không còn. Cài đặt (gồm tài khoản nhận tiền) cũng theo file.
- Huỷ ở bất kỳ bước nào trước bước 8: sổ hiện tại **nguyên vẹn tuyệt đối**.
- File bị từ chối: sổ hiện tại nguyên vẹn, và người dùng biết **vì sao** bị từ
  chối, không chỉ biết là thất bại.
- Sau `AF-02`: người dùng có một file của sổ cũ **trước khi** nó bị ghi đè.

## 8. Acceptance Criteria

- **AC-EXP-02-01**
  - **Given** một file sao lưu hợp lệ và một sổ đang trống
  - **When** người dùng nhập file đó
  - **Then** sổ chứa đúng số đối tác, khoản nợ và lần trả có trong file
- **AC-EXP-02-02**
  - **Given** một sổ đang có dữ liệu và một file sao lưu hợp lệ
  - **When** người dùng nhập file đó và xác nhận
  - **Then** sổ cũ **không còn dòng nào**, và sổ mới đúng bằng nội dung file
- **AC-EXP-02-03**
  - **Given** một sổ đang có 3 đối tác, 5 khoản nợ, 8 lần trả
  - **When** hệ thống hỏi xác nhận trước khi nhập
  - **Then** lời xác nhận nêu **đúng ba con số đó** là những gì sẽ mất
- **AC-EXP-02-04**
  - **Given** một sổ đang có dữ liệu
  - **When** hệ thống hỏi xác nhận trước khi nhập
  - **Then** người dùng được mời xuất sổ hiện tại ra trước khi ghi đè
- **AC-EXP-02-05**
  - **Given** người dùng chọn xuất sổ hiện tại ra trước
  - **When** việc xuất hoàn tất
  - **Then** họ quay lại đúng bước xác nhận, **không** phải chọn lại file nhập
- **AC-EXP-02-06**
  - **Given** một file có một số tiền chứa phần thập phân
  - **When** người dùng thử nhập
  - **Then** **cả file** bị từ chối, không dòng nào được ghi, và không giá trị nào
    bị làm tròn
- **AC-EXP-02-07**
  - **Given** một file có một lần trả trỏ tới khoản nợ không tồn tại
  - **When** người dùng thử nhập
  - **Then** cả file bị từ chối, và sổ hiện tại nguyên vẹn
- **AC-EXP-02-08**
  - **Given** một file không phải bản sao lưu của app này
  - **When** người dùng chọn nó
  - **Then** hệ thống nói rõ đó không phải file sao lưu của Sổ Ghi Nợ, và sổ hiện
    tại nguyên vẹn
- **AC-EXP-02-09**
  - **Given** một file từ bản app mới hơn
  - **When** người dùng thử nhập
  - **Then** hệ thống từ chối và cho biết cần cập nhật app
- **AC-EXP-02-10**
  - **Given** một file trong đó một khoản nợ đã được trả một phần
  - **When** nhập xong
  - **Then** số còn lại và trạng thái của khoản đó được **tính lại** từ các lần
    trả, không lấy từ bất kỳ trường nào trong file
- **AC-EXP-02-11**
  - **Given** một file có hai đối tác **trùng tên**
  - **When** nhập xong
  - **Then** sổ có **hai** đối tác riêng biệt
- **AC-EXP-02-12**
  - **Given** một file có kèm tài khoản nhận tiền
  - **When** nhập xong
  - **Then** tài khoản nhận tiền trong Cài đặt đúng bằng của file
- **AC-EXP-02-13**
  - **Given** người dùng huỷ ở bước xác nhận
  - **When** kiểm tra lại sổ
  - **Then** không đối tác, khoản nợ, lần trả hay cài đặt nào bị thay đổi
- **AC-EXP-02-14**
  - **Given** một file rỗng nhưng đúng định dạng
  - **When** hệ thống hỏi xác nhận
  - **Then** người dùng được cho biết file **không có dòng nào**, trước khi họ
    đồng ý xoá sổ hiện tại

## 9. Liên quan

- `BF-EXP-01` — **cặp không thể tách**, và ở đây là quan hệ hai chiều: `BF-EXP-01`
  quyết định định dạng, còn tính năng này **gọi lại** `BF-EXP-01` ở `AF-02` để làm
  cơ chế hoàn tác cho chính mình.
- `BF-SET-03` — tài khoản nhận tiền đi theo file (`AC-EXP-02-12`).
- `BF-PAY-01` — nguồn của các lần trả trong file, và lý do `AC-EXP-02-10` phải
  tính lại chứ không đọc sẵn.
- `BF-OVW-02` / `BF-CT-01` — các màn hình phải chịu được việc **mọi mã trong sổ
  đổi hết** dưới chân chúng (`EC-10`).
- `BF-SET-02` — nếu sau này có khoá ứng dụng, nhập dữ liệu là một trong những
  thao tác phải nằm sau lớp khoá đó.

## 10. Điểm cần chốt

- **"Ghi đè hay trộn?" — đã chốt: GHI ĐÈ, và không có chế độ trộn.**
  Câu hỏi này được roadmap đánh dấu là phải chốt trước khi viết code, nên chốt ở
  đây. Lý do quyết định là `BR-06`: app **cho phép** hai đối tác trùng tên, nên
  "hai dòng này có phải cùng một người" là câu hỏi **không quyết định được**. Trộn
  chỉ có hai kết cục và cả hai đều tệ: nhân đôi mọi người, hoặc âm thầm gộp hai
  người khác nhau thành một — và cái thứ hai **cộng dồn nợ của hai người**, tức
  làm sai tiền mà không báo gì. Ghi đè thì giải thích được trong một câu và cho ra
  cùng một kết quả mọi lần chạy. Chi phí của nó — mất sổ hiện tại — được trả bằng
  `BR-31`, và đó là lý do `AF-02` tồn tại.
- **Có nên cho nhập chọn lọc (chỉ một đối tác) không?** Bản này **không**. Nó là
  "trộn" đội tên khác, và mang đúng vấn đề trên. Nếu có nhu cầu thật thì nó là một
  `BF-` riêng, và phải trả lời được câu hỏi trùng tên trước.
- **Có nên tự nhập khi phát hiện file sao lưu lúc mở app lần đầu?** Bản này
  **không**. Một app tự ghi vào sổ mà không ai bấm gì là điều tệ nhất một sổ nợ có
  thể làm, kể cả khi sổ đang trống.
