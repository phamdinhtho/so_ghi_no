# BF-RMD-01 — Thông báo nhắc hạn trả

> **Version**: v1.1 · **Trạng thái**: 📄 có spec
> **Phạm vi**: **bản đơn giản** — xem mục 10 cho danh sách những gì cố tình cắt.
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`,
> `Payment`. Không thêm dữ liệu nghiệp vụ; thêm **một cài đặt**.

## 1. Business Goal

`BF-DEBT-03` cho người dùng thấy khoản nào sắp tới hạn — **khi họ mở app**. Đó là
giới hạn thật của nó: ai mở app mỗi tuần một lần thì thấy cảnh báo mỗi tuần một
lần, và một cửa sổ 7 ngày vừa đủ để lọt qua giữa hai lần mở.

Tính năng này đảo chiều: **máy nhắc người dùng**, thay vì đợi người dùng đi tìm.

Đó cũng là tính năng đầu tiên app **xin một quyền**. Nên phần lớn spec dưới đây
không nói về việc gửi thông báo — nó nói về việc **không lạm dụng** cái quyền vừa
xin: nhắc trước chứ không đòi sau (`BR-39`), huỷ ngay khi hết lý do (`BR-40`), và
im lặng chấp nhận nếu bị từ chối (`BR-41`).

## 2. Preconditions

- Có ít nhất một khoản nợ **có hạn trả** (`BR-11`) và **chưa tất toán**. Không có
  thì không có gì để hẹn.
- Hệ điều hành cho phép thông báo, và người dùng **đã đồng ý**. Xem `AF-02`.
- **Không** cần mạng: mọi lịch hẹn là cục bộ trên máy.

## 3. Main Flow

1. Người dùng mở Cài đặt và bật **Nhắc hạn trả**.
2. Hệ thống xin quyền thông báo của hệ điều hành.
3. Người dùng đồng ý.
4. Hệ thống hẹn lịch cho **từng khoản nợ còn hạn**: một lần **7 ngày trước hạn**,
   một lần **đúng ngày tới hạn** (`BR-39`).
5. Đến giờ, hệ điều hành hiện thông báo nêu **tên đối tác** và **số tiền còn lại**.
6. Người dùng chạm vào thông báo và app mở ra.
7. Người dùng vào khoản nợ và làm việc cần làm — nhắc nợ (`BF-RMD-02`), hoặc ghi
   lần trả.

Bước 5 nêu **số còn lại**, không phải số gốc. Cùng lý do `BF-RMD-02` `EC-01`: một
lời nhắc đòi 1tr của người đã trả 600k vừa sai số vừa xúc phạm, và ở đây nó còn
hiện lên màn hình khoá.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 1) Người dùng **tắt** tính năng. Hệ thống huỷ **toàn bộ**
  lịch đã hẹn. Không giữ lại cái nào "cho chắc".
- **AF-02** — (tách ở bước 3) Người dùng **từ chối** quyền. `BR-41`: công tắc trở
  về **tắt**, hệ thống nói một lần rằng cần quyền đó, và **không hỏi lại**. Cảnh báo
  trong app vẫn nguyên.
- **AF-03** — (tách ở bước 4) Khoản nợ có hạn **trong vòng 7 ngày** nên mốc "7 ngày
  trước" đã ở quá khứ. Bỏ mốc đó, chỉ hẹn mốc ngày tới hạn. Không hẹn một lịch ở
  quá khứ — hệ điều hành sẽ bắn nó **ngay lập tức**, và một thông báo nổ đúng lúc
  người dùng vừa bấm lưu là một app hỏng.
- **AF-04** — (tách ở bước 4) Khoản nợ có hạn **đã qua**. Không hẹn gì (`BR-39`).

## 5. Business Rules

- **BR-39** — Chỉ hai mốc: 7 ngày trước hạn, và ngày tới hạn. Không nhắc sau khi
  đã quá hạn.
- **BR-40** — Huỷ lịch ngay khi khoản tất toán, bị xoá, hoặc đổi hạn.
- **BR-41** — Bị từ chối quyền thì im lặng tắt; không hỏi lại; cảnh báo trong app
  không đổi.
- **BR-37** — Mốc "7 ngày trước" **là** thời điểm khoản vào cửa sổ *sắp tới hạn*.
  Hai con số này phải là **một**; hai cửa sổ lệch nhau là app tự nói hai điều khác
  nhau về cùng một khoản nợ.
- **BR-16** — Khoản đã tất toán thoát mọi cảnh báo hạn, kể cả trả muộn.
- **BR-14** — Khoản trả một phần vẫn còn dư nên **vẫn** được nhắc, với số **còn
  lại**.
- **BR-11** — Không có hạn thì không nhắc, và **không** tự gán hạn để có cái mà
  nhắc.
- **BR-20** — So sánh theo ngày. Nhắc "tới hạn hôm nay" vào đúng ngày đó, và đó
  **chưa** phải quá hạn.
- **BR-23** — Nội dung thông báo nằm hoàn toàn trên máy. Không dịch vụ đẩy, không
  máy chủ, không tài khoản.

## 6. Edge Cases

- **EC-01 · trả hết trước khi thông báo nổ** — `BR-40`. Lịch bị huỷ. Đây là ca
  quan trọng nhất của cả tính năng: một lời nhắc trả khoản **đã trả** làm hỏng
  niềm tin vào **mọi** thông báo sau đó.
- **EC-02 · trả một phần** — Vẫn nhắc, và số tiền trong thông báo là số **còn
  lại**, tính lại lúc hẹn lịch.
- **EC-03 · trả dư** — Đã tất toán (`BR-15`), nên huỷ như `EC-01`.
- **EC-04 · đổi hạn trả** — Huỷ lịch cũ, hẹn lịch mới. Không được để lại lịch của
  hạn cũ; nó sẽ nổ vào một ngày không còn ý nghĩa gì.
- **EC-05 · xoá khoản nợ / xoá đối tác** — Huỷ toàn bộ lịch của các khoản liên
  quan. Xoá đối tác kéo theo khoản nợ (`BR-09`), nên kéo theo cả lịch.
- **EC-06 · nhập lại sổ từ file** (`BF-EXP-02`) — Mọi mã khoản nợ đổi hết. Phải
  **huỷ sạch** rồi hẹn lại từ đầu. Giữ lịch cũ là giữ những thông báo trỏ tới các
  khoản nợ không còn tồn tại.
- **EC-07 · nhiều khoản cùng ngày** — Mỗi khoản một thông báo. Chấp nhận trong bản
  này; xem mục 10.
- **EC-08 · người dùng tắt thông báo ở Cài đặt hệ thống** — App không biết và
  không cần biết. Công tắc trong app vẫn bật, lịch vẫn hẹn, hệ điều hành đơn giản
  không hiện. Không dò trạng thái quyền để hiện cảnh báo — đó là `BR-41` dưới dạng
  khác.
- **EC-09 · đổi giờ / đổi múi giờ** — Lịch hẹn theo **giờ địa phương**, nên bay
  sang múi giờ khác thì thông báo vẫn nổ lúc 8 giờ sáng **ở nơi đang ở**.
- **EC-10 · khoản nợ không có hạn** — Không hẹn gì. `BR-11`.

## 7. Postconditions

- Bật: mọi khoản nợ còn hạn và chưa tất toán đều có lịch ở các mốc hợp lệ của
  `BR-39`.
- Tắt (`AF-01`) hoặc bị từ chối quyền (`AF-02`): **không còn lịch nào**.
- Mọi nhánh: **không dòng dữ liệu nghiệp vụ nào thay đổi**. Tính năng này chỉ đọc
  sổ và ghi **một** cài đặt.
- Số tiền trong thông báo là số **còn lại** tại thời điểm hẹn lịch.

## 8. Acceptance Criteria

- **AC-RMD-01-01**
  - **Given** một khoản `cho nợ` còn 20 ngày tới hạn, chưa trả hết
  - **When** người dùng bật nhắc hạn và đồng ý quyền
  - **Then** có **hai** lịch được hẹn: một ở 7 ngày trước hạn, một ở ngày tới hạn
- **AC-RMD-01-02**
  - **Given** một khoản còn 3 ngày tới hạn
  - **When** hệ thống hẹn lịch
  - **Then** chỉ hẹn **một** lịch — ngày tới hạn. Không lịch nào ở quá khứ
- **AC-RMD-01-03**
  - **Given** một khoản đã **quá hạn**
  - **When** hệ thống hẹn lịch
  - **Then** **không** lịch nào được hẹn cho khoản đó
- **AC-RMD-01-04**
  - **Given** một khoản **không có hạn trả**
  - **When** hệ thống hẹn lịch
  - **Then** không lịch nào được hẹn, và không hạn nào được tự gán
- **AC-RMD-01-05**
  - **Given** một khoản đang có lịch hẹn
  - **When** khoản đó được trả hết, hoặc trả dư
  - **Then** toàn bộ lịch của nó bị **huỷ**
- **AC-RMD-01-06**
  - **Given** một khoản đang có lịch hẹn
  - **When** hạn trả của nó được sửa
  - **Then** lịch cũ bị huỷ và lịch mới được hẹn theo hạn mới
- **AC-RMD-01-07**
  - **Given** một khoản đang có lịch hẹn
  - **When** khoản đó bị xoá, hoặc đối tác của nó bị xoá
  - **Then** lịch của nó bị huỷ
- **AC-RMD-01-08**
  - **Given** một khoản gốc 1.000.000 đã trả 600.000, sắp tới hạn
  - **When** thông báo được dựng
  - **Then** nội dung nêu **400.000** — số còn lại, không phải số gốc
- **AC-RMD-01-09**
  - **Given** người dùng **từ chối** quyền thông báo
  - **When** hệ thống nhận kết quả
  - **Then** công tắc về **tắt**, không lịch nào được hẹn, app **không hỏi lại**,
    và cảnh báo hạn trong app vẫn hoạt động đầy đủ
- **AC-RMD-01-10**
  - **Given** nhắc hạn đang bật với nhiều lịch đã hẹn
  - **When** người dùng tắt nó
  - **Then** **mọi** lịch bị huỷ
- **AC-RMD-01-11**
  - **Given** nhắc hạn đang bật
  - **When** người dùng nhập lại sổ từ file (`BF-EXP-02`)
  - **Then** mọi lịch cũ bị huỷ và lịch mới được hẹn theo sổ mới
- **AC-RMD-01-12**
  - **Given** nhắc hạn đang bật
  - **When** người dùng tắt app rồi mở lại
  - **Then** công tắc vẫn **bật** — đây là cài đặt, không phải trạng thái tạm
    (khác `BR-35`, và khác vì nó là lựa chọn của người dùng chứ không phải một
    lát cắt đang xem)

## 9. Liên quan

- `BF-DEBT-03` — **cùng một cửa sổ 7 ngày** (`BR-37`). Hai con số này phải là một;
  lệch nhau là app tự nói hai điều khác nhau về cùng một khoản nợ.
- `BF-RMD-02` — việc người dùng làm **sau khi** nhận thông báo. Không có nó thì
  thông báo chỉ là một lời lo lúc 8 giờ sáng.
- `BF-EXP-02` — `EC-06`. Nhập lại sổ đổi hết mã khoản nợ, nên phải hẹn lại từ đầu.
- `BF-DEBT-02` — sửa/xoá khoản nợ là nơi `BR-40` được thi hành.
- `BF-SET-01` — công tắc sống trong màn Cài đặt, lưu ở bảng cài đặt key/value nên
  **không đổi schema**.
- `BF-OVW-03` — chỗ thông báo *nên* dẫn tới (bộ lọc *sắp tới hạn*). Bản này chưa
  làm — xem mục 10.

## 10. Điểm cần chốt — và những gì BẢN ĐƠN GIẢN NÀY CỐ TÌNH CẮT

Chủ dự án chốt làm **bản đơn giản trước** (2026-08-24). Ghi ra để lần sau không ai
đọc đây rồi tưởng là bỏ sót:

- **CẮT — thông báo dẫn thẳng tới danh sách đã lọc.** Chạm vào thông báo chỉ **mở
  app** ở màn hình mặc định. Deep-link vào bộ lọc *sắp tới hạn* của `BF-OVW-03` là
  đúng đắn và là việc nên làm tiếp, nhưng nó là một tầng điều hướng-từ-thông-báo
  riêng.
- **CẮT — gộp nhiều khoản cùng ngày thành một thông báo.** `EC-07`: mỗi khoản một
  thông báo. Với một cuốn sổ vài chục khoản mà nhiều khoản cùng hạn thì đây sẽ
  thành vấn đề thật, và lúc đó lời giải là một thông báo tóm tắt kiểu *"3 khoản sắp
  tới hạn"*. Bản đó cần nội dung tính **tại thời điểm nổ**, mà lịch cục bộ thì nội
  dung **cố định lúc hẹn** — nên nó là bài toán khác hẳn, không phải một tuỳ chọn
  thêm.
- **CẮT — cho chọn giờ nhận thông báo.** Cố định **8 giờ sáng**. Buổi sáng để người
  dùng còn cả ngày mà xử lý. Đây là thứ **đầu tiên** nên cho cấu hình nếu có ai
  hỏi — khác `BR-37` (cửa sổ 7 ngày), vì giờ thức giấc là thứ người ta **có** ý
  kiến rõ ràng.
- **Hẹn lịch KHÔNG chính xác tuyệt đối, và đó là chủ ý.** Dùng chế độ hẹn "gần
  đúng" của Android, nên thông báo có thể lệch vài phút tới vài chục phút. Đổi lại:
  **không cần quyền `SCHEDULE_EXACT_ALARM`** — một quyền bị Google Play hạn chế và
  chỉ dành cho báo thức, hẹn giờ, lịch cuộc gọi. Một lời nhắc nợ không cần chính
  xác tới phút, và xin một quyền hạn chế cho nó là sai cả về kỹ thuật lẫn về chính
  sách.
