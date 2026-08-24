# BF-OVW-03 — Tìm kiếm & lọc sổ nợ

> **Version**: v1.1 · **Trạng thái**: ✅ đã ship
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`,
> `Debt`, `Payment`. Không thêm khái niệm mới; đây là **cách xem**, không phải
> dữ liệu mới.

## 1. Business Goal

Một cuốn sổ 5 đối tác thì cuộn là thấy. Một cuốn sổ 50 đối tác thì không, và app
hiện **không trả lời được hai câu hỏi** mà người dùng hỏi thường xuyên nhất:

- **"X đâu rồi?"** — không có chỗ nào để gõ tên.
- **"ai đang quá hạn?"** — Tổng quan nói *có 3 khoản quá hạn* nhưng không nói
  **khoản nào**. Muốn biết thì phải mở từng đối tác một.

Câu thứ hai là câu đắt. Một con số đếm mà không dẫn tới đâu là thông tin **gây lo
mà không cho hành động**: người dùng biết có vấn đề, biết mình phải làm gì đó, và
không có đường nào đi tới việc đó ngoài mở tay từng người.

Tính năng này cũng **đóng nốt** `BF-OVW-01`: bước 5 của luồng chính bên đó là
*chạm vào một tổng → danh sách đã lọc tương ứng*, và nó đã treo từ v1.0 vì chưa
có cách lọc.

## 2. Preconditions

- Có ít nhất một đối tác trong sổ. Sổ trống thì không có gì để tìm, và ô tìm kiếm
  **không hiện** — xem `AF-01`.
- Không cần gì khác: không mạng, không cài đặt, không quyền.

## 3. Main Flow

1. Người dùng mở Sổ nợ.
2. Hệ thống hiện **toàn bộ** đối tác, không lọc gì (`BR-35`).
3. Người dùng gõ một phần tên vào ô tìm kiếm.
4. Hệ thống thu hẹp danh sách **ngay khi gõ**, không cần bấm tìm.
5. Người dùng chọn một bộ lọc: *tất cả · phải thu · phải trả · sắp tới hạn ·
   quá hạn*. (Chip *sắp tới hạn* land cùng `BF-DEBT-03` — xem mục 10.)
6. Hệ thống thu hẹp thêm — tìm kiếm và bộ lọc áp **đồng thời**.
7. Hệ thống cho biết đang xem **bao nhiêu trên tổng bao nhiêu**.
8. Người dùng chạm một đối tác và vào sổ của người đó.

Bước 7 là bước dễ bỏ và không nên bỏ. Không có nó, một danh sách 3 dòng trong một
cuốn sổ 40 người **trông giống một cuốn sổ 3 người** — cùng cái nhầm mà `BR-35`
tồn tại để tránh, chỉ khác là xảy ra ngay trong lúc dùng thay vì sau khi mở lại
app.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 1) Sổ đang trống. Không hiện ô tìm kiếm và không hiện
  bộ lọc; chỉ hiện trạng thái rỗng sẵn có. Một ô tìm kiếm trên một cuốn sổ trống
  là một điều khiển không thể làm gì.
- **AF-02** — (tách ở bước 5) Người dùng tới đây **từ Tổng quan**, bằng cách chạm
  vào một tổng. Hệ thống mở Sổ nợ với bộ lọc tương ứng **đã chọn sẵn**, và bộ lọc
  đó phải **thấy rõ là đang bật** — nếu không thì danh sách rút gọn lại trông như
  sổ bị thiếu người. Đây là bước 5 của `BF-OVW-01`.
- **AF-03** — (tách ở bước 6) Không có đối tác nào khớp. Xem `EC-01`; đây **không**
  phải lỗi.
- **AF-04** — (tách ở bước 6) Người dùng xoá từ khoá và đặt lại bộ lọc về *tất
  cả*. Danh sách trở lại đầy đủ. Phải làm được trong **một** hành động, không phải
  hai.

## 5. Business Rules

- **BR-34** — Tìm kiếm và lọc chỉ đổi cái người dùng thấy; các tổng ở Tổng quan
  vẫn là tổng của **cả sổ**.
- **BR-35** — Không ghi nhớ bộ lọc qua lần mở app.
- **BR-36** — Tìm kiếm bỏ dấu ở cả hai phía.
- **BR-06** — Hai đối tác trùng tên là hợp lệ, nên một từ khoá **được phép** trả
  về nhiều người giống tên nhau. Không gộp, không "chọn người đúng nhất".
- **BR-07** / **BR-21** — Một đối tác có thể **đồng thời** ở cả *phải thu* và
  *phải trả*. Xem `EC-03`.
- **BR-20** — *Quá hạn* so sánh theo ngày; đến hạn **hôm nay chưa** phải quá hạn.
- **BR-16** — Khoản đã tất toán không bao giờ tính là quá hạn, kể cả khi trả muộn.
- **BR-22** — Khoản đã tất toán không đóng góp vào *phải thu* / *phải trả*, nên
  không đưa đối tác vào hai bộ lọc đó.

## 6. Edge Cases

- **EC-01 · không khớp gì** — Hệ thống nói rõ **không có đối tác nào khớp**, và
  nói rõ đây là do đang tìm/lọc, kèm cách bỏ. Tuyệt đối **không** dùng lại câu
  "Sổ của bạn đang trống": nó khiến người dùng tưởng mất dữ liệu. App đã mắc đúng
  lỗi này hai lần rồi — một lần ở thông báo rỗng của sổ đối tác (v1.0) và một lần
  ở danh mục ngân hàng (`BR-36`).
- **EC-02 · đối tác sạch nợ** — Vẫn còn trong sổ (`BR-08`) và **vẫn tìm được** ở
  bộ lọc *tất cả*, nhưng **không** xuất hiện ở *phải thu*, *phải trả* hay *quá
  hạn*. Tìm lại một người đã trả xong là nhu cầu thật — đó là lý do app này lưu
  lịch sử.
- **EC-03 · nợ hai chiều** — A nợ người dùng 1tr và người dùng nợ A 500k. A xuất
  hiện ở **cả** *phải thu* **và** *phải trả*. Không phải trùng lặp: A thật sự ở cả
  hai phía, và số dư hiển thị của A vẫn bù trừ như cũ (`BR-21`).
- **EC-04 · trả một phần** — Khoản trả một phần vẫn còn dư, nên đối tác đó **có**
  trong *phải thu*/*phải trả*. Số dư dùng để phân loại là số **còn lại**, không
  phải số gốc.
- **EC-05 · trả dư** — Khoản trả dư có số còn lại **âm** (`BR-15`). Nó **không**
  đưa đối tác vào *phải thu*, và **không** trừ vào khoản của người khác (`BR-22`).
  Nếu đối tác chỉ có duy nhất khoản trả dư đó thì họ không ở bộ lọc nào ngoài
  *tất cả*.
- **EC-06 · trả sau hạn** — Khoản quá hạn vừa được trả hết thì đối tác **rời**
  bộ lọc *quá hạn* ngay (`BR-16`).
- **EC-07 · từ khoá chỉ có dấu cách hoặc dấu câu** — Coi như **không có từ khoá**.
  Không trả về danh sách rỗng cho một từ khoá không chứa chữ nào.
- **EC-08 · tên có dấu, gõ không dấu và ngược lại** — `BR-36`. "Nguyen" tìm ra
  "Nguyễn", và "Nguyễn" tìm ra "Nguyen".
- **EC-09 · qua nửa đêm** — Bộ lọc *quá hạn* phải theo ngày hiện tại, nên một
  khoản đến hạn hôm nay sẽ vào bộ lọc **khi qua nửa đêm**, không cần mở lại app.
- **EC-10 · xoá đối tác đang bị lọc ra ngoài** — Xoá một người ở nơi khác thì
  danh sách đã lọc phải cập nhật theo, không giữ lại một dòng đã chết.
- **EC-11 · từ khoá dài hơn mọi tên** — Trả về rỗng theo `EC-01`, không lỗi.

## 7. Postconditions

- Ở mọi nhánh: **không dòng dữ liệu nào thay đổi**. Đây là tính năng chỉ đọc.
- Các tổng ở Tổng quan không đổi khi bộ lọc đổi (`BR-34`).
- Mở lại app: từ khoá trống, bộ lọc về *tất cả* (`BR-35`).

## 8. Acceptance Criteria

- **AC-OVW-03-01**
  - **Given** một sổ có nhiều đối tác
  - **When** người dùng gõ một phần tên của một người
  - **Then** danh sách chỉ còn những đối tác có tên khớp, và cập nhật ngay khi gõ
- **AC-OVW-03-02**
  - **Given** một đối tác tên "Nguyễn Văn A"
  - **When** người dùng gõ "nguyen van"
  - **Then** đối tác đó vẫn được tìm ra
- **AC-OVW-03-03**
  - **Given** một đối tác tên "Nguyen Van A" (không dấu)
  - **When** người dùng gõ "Nguyễn"
  - **Then** đối tác đó vẫn được tìm ra
- **AC-OVW-03-04**
  - **Given** một sổ có đối tác ở cả hai chiều và có đối tác đã sạch nợ
  - **When** người dùng chọn bộ lọc *phải thu*
  - **Then** chỉ những đối tác đang có số dư phải thu hiện ra; người đã sạch nợ
    không hiện
- **AC-OVW-03-05**
  - **Given** một đối tác vừa nợ người dùng vừa được người dùng nợ
  - **When** người dùng xem bộ lọc *phải thu* rồi xem bộ lọc *phải trả*
  - **Then** đối tác đó xuất hiện ở **cả hai**
- **AC-OVW-03-06**
  - **Given** một khoản quá hạn và một khoản đến hạn **hôm nay**
  - **When** người dùng chọn bộ lọc *quá hạn*
  - **Then** chỉ đối tác của khoản quá hạn hiện ra; khoản đến hạn hôm nay **chưa**
    tính là quá hạn
- **AC-OVW-03-07**
  - **Given** một khoản quá hạn vừa được trả hết
  - **When** người dùng chọn bộ lọc *quá hạn*
  - **Then** đối tác đó **không** còn trong danh sách
- **AC-OVW-03-08**
  - **Given** người dùng đang gõ từ khoá và đang bật một bộ lọc
  - **When** cả hai cùng áp
  - **Then** danh sách chỉ còn những đối tác thoả **cả hai** điều kiện
- **AC-OVW-03-09**
  - **Given** một từ khoá không khớp đối tác nào
  - **When** danh sách trở nên rỗng
  - **Then** người dùng thấy thông báo nói rõ **không có ai khớp** và cách bỏ
    tìm/lọc — **không** phải thông báo "sổ đang trống"
- **AC-OVW-03-10**
  - **Given** một sổ 40 đối tác và một bộ lọc chỉ còn 3
  - **When** người dùng xem danh sách
  - **Then** họ thấy rõ đang xem **3 trên 40**, không phải một cuốn sổ 3 người
- **AC-OVW-03-11**
  - **Given** người dùng đang bật bộ lọc và có từ khoá
  - **When** họ tắt app rồi mở lại
  - **Then** sổ hiện **đầy đủ**: không từ khoá, bộ lọc về *tất cả*
- **AC-OVW-03-12**
  - **Given** người dùng đang ở Tổng quan
  - **When** họ chạm vào tổng *phải thu*
  - **Then** Sổ nợ mở ra với bộ lọc *phải thu* đã bật, và bộ lọc đó **thấy rõ là
    đang bật**
- **AC-OVW-03-13**
  - **Given** một bộ lọc và một từ khoá đang áp
  - **When** người dùng xem lại các tổng ở Tổng quan
  - **Then** các tổng vẫn là tổng của **cả sổ**, không đổi theo bộ lọc
- **AC-OVW-03-14**
  - **Given** từ khoá chỉ gồm dấu cách hoặc dấu câu
  - **When** hệ thống áp nó
  - **Then** coi như không có từ khoá, và danh sách **không** rỗng

## 9. Liên quan

- `BF-OVW-01` — **tính năng này đóng nốt nó**. Bước 5 luồng chính bên đó (chạm
  vào một tổng → danh sách đã lọc) treo từ v1.0 vì chưa có cách lọc; `AF-02` và
  `AC-OVW-03-12` ở đây là chính bước ấy.
- `BF-OVW-02` — nơi danh sách đã lọc dẫn tới. Không đổi gì bên đó.
- `BF-DEBT-03` — **quan hệ hai chiều đáng để ý.** Bên đó làm cảnh báo hạn ở tầng
  khoản nợ; bộ lọc *quá hạn* ở đây là **chỗ để cảnh báo đó hạ cánh**. Làm
  `BF-DEBT-03` trước sẽ lại tạo ra một con số không dẫn tới đâu — đúng vấn đề mà
  mục 1 đang mô tả.
- `BF-CT-01` — nguồn tên để tìm.
- `BF-RMD-01` — sau này, một thông báo "3 khoản tới hạn" nên mở đúng danh sách
  đã lọc của tính năng này, chứ không mở vào màn hình chung.

## 10. Điểm cần chốt

- **Tìm kiếm khớp tới đâu?** Bản này chốt **tên đối tác**, và **số điện thoại**
  nếu có. **Không** tìm trong ghi chú của khoản nợ. Lý do: một từ khoá khớp ghi
  chú sẽ trả về một đối tác mà **tên họ không chứa từ đó**, và người dùng không
  hiểu vì sao người này có trong danh sách. Nếu cần tìm theo ghi chú thì đó là
  tìm kiếm **khoản nợ**, một danh sách khác, và là một `BF-` khác.
- **Bộ lọc *quá hạn* có nên gộp cả *sắp tới hạn* không?** ✅ **Đã giải quyết
  2026-08-24 — và câu trả lời là KHÔNG GỘP, mà THÊM một bộ lọc thứ năm.**
  Lúc viết mục này, lý do hoãn là *"sắp" là bao nhiêu ngày chưa chốt*, không phải
  *"bốn là con số đúng"*. `BF-DEBT-03` chốt 7 ngày (`BR-37`), nên điều kiện hoãn
  hết hiệu lực và chip *Sắp tới hạn* land cùng nó. **Không gộp** vào *quá hạn*:
  hai trạng thái loại trừ nhau (`BR-38`) và ứng với hai việc khác nhau — một cái
  là nhắc trước, một cái là đòi sau.
