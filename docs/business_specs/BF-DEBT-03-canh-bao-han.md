# BF-DEBT-03 — Cảnh báo hạn trả

> **Version**: v1.1 · **Trạng thái**: ✅ đã ship
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`,
> `Payment`. **Không** thêm dữ liệu; đây là một trạng thái **dẫn xuất** mới.

## 1. Business Goal

Hôm nay một khoản nợ trong app chỉ có hai tình trạng về hạn: **ổn**, hoặc **đã
quá hạn**. Không có gì ở giữa.

Nghĩa là app chỉ nói cho người dùng biết khi **đã muộn**. Và đòi tiền sau hạn khó
hơn nhắc trước hạn rất nhiều — không phải vì kỹ thuật mà vì xã hội: một lời nhắc
*"mai tới hạn nhé"* là nhắc; cùng lời đó ba ngày sau là đòi.

Tính năng này thêm trạng thái **sắp tới hạn**, để người dùng nhìn thấy khoản nợ
**trước** khi nó thành vấn đề. Nó cũng chốt con số mà `BF-OVW-03` mục 10 cố tình
hoãn lại: **"sắp" là bao nhiêu ngày** (`BR-37`).

## 2. Preconditions

- Có ít nhất một khoản nợ **có hạn trả**. Hạn trả là tuỳ chọn (`BR-11`), nên
  người dùng không ghi hạn thì tính năng này không có gì để nói — và **không**
  được tự gán hạn để có cái mà cảnh báo.
- Không cần quyền, không cần mạng, không cần cài đặt.

## 3. Main Flow

1. Người dùng mở app.
2. Hệ thống tính, theo **ngày hôm nay**, khoản nào **sắp tới hạn** (`BR-37`).
3. Hệ thống hiện trạng thái đó trên khoản nợ, cùng **còn bao nhiêu ngày**.
4. Hệ thống hiện ở Tổng quan **bao nhiêu khoản** sắp tới hạn.
5. Người dùng chạm vào con số đó.
6. Hệ thống mở Sổ nợ đã lọc còn những đối tác có khoản sắp tới hạn.
7. Người dùng vào khoản nợ và làm việc cần làm — nhắc nợ, hoặc ghi lần trả.

Bước 5 và 6 là **điều kiện để bước 4 được phép tồn tại**. Một con số đếm không dẫn
tới đâu là thông tin gây lo mà không cho hành động — app đã có đúng một cái như
vậy suốt v1.0 (số khoản quá hạn ở Tổng quan), và `BF-OVW-03` vừa sửa nó. Thêm một
con số nữa mà không có đường đi tiếp là lặp lại lỗi vừa sửa.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 2) Không khoản nào sắp tới hạn. Tổng quan **không**
  hiện dòng nào về việc đó. Một dòng "0 khoản sắp tới hạn" là một dòng chiếm chỗ
  để nói không có gì.
- **AF-02** — (tách ở bước 3) Khoản đó **cũng** đã quá hạn. Chỉ hiện **quá hạn**
  (`BR-38`) — "sắp tới hạn" lúc đó là thông tin cũ.
- **AF-03** — (tách ở bước 7) Người dùng nhắc nợ ngay từ đây. Đường vào là
  `BF-RMD-02`, và đây là lý do tính năng đó nên có trước tính năng này.

## 5. Business Rules

- **BR-37** — Sắp tới hạn = còn **≤ 7 ngày**, chưa quá hạn, chưa tất toán. Cửa sổ
  cố định, không phải cài đặt.
- **BR-38** — Thứ tự ưu tiên: đã tất toán → quá hạn → sắp tới hạn → trả một phần
  → chưa trả. Chỉ hiện **một** trạng thái.
- **BR-20** — So sánh **theo ngày**, bỏ giờ. Đến hạn **hôm nay chưa** quá hạn —
  nên hôm nay là **sắp tới hạn, còn 0 ngày**. Xem `EC-01`.
- **BR-16** — Khoản đã tất toán thoát mọi cảnh báo hạn, kể cả trả muộn.
- **BR-11** — Không có hạn là giá trị hợp lệ và phổ biến; **không** tự gán hạn.
- **BR-14** — Khoản trả một phần vẫn còn dư nên **vẫn** được cảnh báo hạn.
- **BR-18** — Trạng thái là dẫn xuất, không lưu. "Sắp tới hạn" cũng vậy.
- **BR-34** — Cảnh báo không đổi các tổng tiền.

## 6. Edge Cases

- **EC-01 · đến hạn hôm nay** — Là **sắp tới hạn, còn 0 ngày**, **không** phải quá
  hạn (`BR-20`). Đây là ranh giới dự án này sai nhiều nhất, và sai về phía nào
  cũng tệ: sớm một ngày là buộc tội người ta trả muộn khi họ chưa muộn.
- **EC-02 · đúng 7 ngày nữa** — **Là** sắp tới hạn (cửa sổ tính cả đầu mút). 8
  ngày thì không.
- **EC-03 · vừa quá hạn 1 ngày** — Chỉ hiện **quá hạn** (`AF-02`, `BR-38`).
- **EC-04 · trả một phần, sắp tới hạn** — Hiện **sắp tới hạn** (`BR-38` đặt nó
  trên "trả một phần"), vì cái người dùng cần hành động là cái hạn.
- **EC-05 · trả dư, sắp tới hạn** — Trả dư nghĩa là đã tất toán (`BR-15` số còn
  lại ≤ 0), nên **thoát** cảnh báo hoàn toàn. Không cảnh báo hạn cho một khoản
  người ta đã trả quá.
- **EC-06 · trả hết đúng hôm sắp tới hạn** — Rời cảnh báo **ngay**, không đợi
  ngày hôm sau.
- **EC-07 · không có hạn trả** — Không cảnh báo, và **không** hiện dòng nào nói
  "không có hạn". `BR-11`.
- **EC-08 · qua nửa đêm** — Một khoản còn 8 ngày phải thành "còn 7 ngày" **khi qua
  nửa đêm**, không cần mở lại app. Cùng cơ chế `BF-OVW-03` `EC-09` đã dùng.
- **EC-09 · hạn ở quá khứ xa** — Quá hạn 400 ngày vẫn chỉ là quá hạn; không có
  bậc "quá hạn rất lâu". Một bậc nữa là thêm màu mà không thêm việc phải làm.
- **EC-10 · một đối tác có cả khoản quá hạn và khoản sắp tới hạn** — Xuất hiện ở
  **cả hai** bộ lọc. Không gộp: hai khoản khác nhau, hai việc khác nhau.

## 7. Postconditions

- Không dòng dữ liệu nào thay đổi. Đây là trạng thái dẫn xuất, tính lại mỗi lần
  đọc (`BR-18`).
- Các tổng tiền không đổi (`BR-34`).
- Cảnh báo tự đúng lại khi sang ngày mới, không cần người dùng làm gì.

## 8. Acceptance Criteria

- **AC-DEBT-03-01**
  - **Given** một khoản còn 5 ngày tới hạn, chưa trả hết
  - **When** người dùng xem khoản đó
  - **Then** khoản hiện là **sắp tới hạn**, kèm **còn 5 ngày**
- **AC-DEBT-03-02**
  - **Given** một khoản đến hạn **hôm nay**
  - **When** người dùng xem khoản đó
  - **Then** khoản hiện là **sắp tới hạn** (còn 0 ngày), **không** phải quá hạn
- **AC-DEBT-03-03**
  - **Given** một khoản còn đúng 7 ngày và một khoản còn 8 ngày
  - **When** người dùng xem cả hai
  - **Then** khoản 7 ngày là sắp tới hạn; khoản 8 ngày **không**
- **AC-DEBT-03-04**
  - **Given** một khoản đã quá hạn 2 ngày
  - **When** người dùng xem khoản đó
  - **Then** khoản hiện **quá hạn**, và **không** hiện sắp tới hạn
- **AC-DEBT-03-05**
  - **Given** một khoản sắp tới hạn đã được trả một phần
  - **When** người dùng xem khoản đó
  - **Then** khoản hiện **sắp tới hạn**, không phải "trả một phần"
- **AC-DEBT-03-06**
  - **Given** một khoản sắp tới hạn vừa được trả hết, hoặc trả dư
  - **When** người dùng xem khoản đó
  - **Then** khoản **không còn** cảnh báo hạn nào
- **AC-DEBT-03-07**
  - **Given** một khoản **không có hạn trả**
  - **When** người dùng xem khoản đó
  - **Then** không có cảnh báo hạn nào, và không hạn nào được tự gán
- **AC-DEBT-03-08**
  - **Given** hai khoản sắp tới hạn của hai đối tác khác nhau
  - **When** người dùng xem Tổng quan
  - **Then** Tổng quan cho biết có **2 khoản** sắp tới hạn
- **AC-DEBT-03-09**
  - **Given** không khoản nào sắp tới hạn
  - **When** người dùng xem Tổng quan
  - **Then** **không** có dòng nào về việc đó
- **AC-DEBT-03-10**
  - **Given** Tổng quan đang báo có khoản sắp tới hạn
  - **When** người dùng chạm vào đó
  - **Then** Sổ nợ mở ra, đã lọc còn những đối tác có khoản sắp tới hạn, và bộ lọc
    **thấy rõ là đang bật**
- **AC-DEBT-03-11**
  - **Given** một đối tác có một khoản quá hạn và một khoản sắp tới hạn
  - **When** người dùng xem hai bộ lọc đó
  - **Then** đối tác xuất hiện ở **cả hai**
- **AC-DEBT-03-12**
  - **Given** một khoản còn 8 ngày tới hạn
  - **When** sang ngày mới
  - **Then** khoản đó trở thành sắp tới hạn mà **không** cần mở lại app

## 9. Liên quan

- `BF-OVW-03` — **nơi cảnh báo hạ cánh.** Bộ lọc *sắp tới hạn* là bộ lọc thứ năm,
  và nó chỉ hợp lệ vì `BR-37` đã chốt con số — xem mục 10 của `BF-OVW-03`, chỗ
  hoãn lại chính câu hỏi đó.
- `BF-RMD-02` — việc người dùng làm **sau khi** thấy cảnh báo. Đây là lý do
  `BF-RMD-02` nên có trước: một cảnh báo không có việc gì đi kèm chỉ là một lời lo.
- `BF-RMD-01` — bước tiếp: để **máy** nhắc thay vì đợi người dùng mở app. Khi có
  nó, con số 7 ngày của `BR-37` bớt quan trọng, vì cảnh báo không còn phụ thuộc
  việc người dùng có mở app hay không.
- `BF-DEBT-01` — nơi hạn trả được ghi vào, và nơi `BR-11` (hạn là tuỳ chọn) được
  quyết định.
- `BF-OVW-01` — thẻ đếm ở Tổng quan; tính năng này thêm một dòng vào đó và **phải**
  làm nó bấm được.

## 10. Điểm cần chốt

- **7 ngày, cố định — đã chốt, xem `BR-37`.** Lý do đáng nhắc lại vì nó là lý do
  *sản phẩm* chứ không phải con số cho đẹp: cảnh báo này chỉ được **nhìn thấy khi
  người dùng mở app**, nên cửa sổ phải rộng hơn nhịp mở app của họ. Với người mở
  mỗi tuần một lần, cửa sổ 3 ngày là vô hình.
- **Có nên có bậc "quá hạn rất lâu" không?** **Không** — `EC-09`. Thêm một bậc là
  thêm một màu mà không thêm việc phải làm, và làm loãng bậc đang có.
- **Có nên cho tắt cảnh báo cho từng khoản không?** Bản này **không**. Nó nghe hợp
  lý ("khoản này tôi biết rồi") nhưng là dữ liệu mới trên `Debt`, đổi schema, và
  một khoản nợ bị tắt cảnh báo là một khoản nợ sẽ bị quên đúng theo cách app này
  tồn tại để tránh.
