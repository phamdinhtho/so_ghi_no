# BF-PAY-02 — Tất toán nhiều khoản cùng lúc

> **Version**: v1.3 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`, `Payment`

## 1. Business Goal

Ghi một lần trả riêng cho **mỗi khoản nợ** là chính xác nhưng chậm khi số lượng
lớn — ví dụ sau Tết trả cả nhóm, hoặc sau một chuyến đi chung thanh sổ với bạn.
Người dùng phải mở từng khoản, gõ "trả hết", bấm lưu, quay lại, lặp lại — mỗi thao
tác là một lượt bấm và một cú xác nhận.

Tính năng này cho phép **chọn nhiều khoản nợ đang còn** và tạo một lần trả cho
mỗi khoản đó, tất toán cùng lúc — một hành động thay vì N lượt. Tất cả những gì
có thể chọn đang còn nợ; các khoản đã tất toán không có chọn.

## 2. Preconditions

- Người dùng đang ở màn hình **Sổ nợ** (`BF-OVW-02`) hoặc **Chi tiết khoản nợ**
  (`BF-PAY-01`).
- Có ít nhất **một khoản nợ còn nợ** (chưa tất toán) để chọn.

## 3. Main Flow

1. Người dùng bật chế độ chọn nhiều khoản (nút "Chọn để tất toán" ở góc trên của
   Sổ nợ hoặc Chi tiết khoản nợ).
2. Hệ thống hiển thị checkbox cho mỗi khoản nợ **còn nợ**, và **ẩn** checkbox cho
   khoản đã tất toán.
3. Người dùng chọn một hoặc nhiều khoản.
4. Hệ thống cập nhật số tiền tạm tính: **tổng số còn lại** của các khoản được chọn.
5. Người dùng bấm "Tất toán" (nút hành động, hiển thị số tiền tạm tính kèm).
6. Hệ thống **tạo một `Payment` cho mỗi khoản đã chọn**, với số tiền bằng đúng số
   còn lại của khoản đó, ngày trả là hôm nay.
7. Hệ thống lưu toàn bộ và quay về chế độ danh sách thường.
8. Nếu **mọi khoản** trong sổ đã tất toán, hệ thống cập nhật Tổng quan thành
   "Mọi khoản nợ đã tất toán" (`OverviewState.allSettled`).

## 4. Alternative Flows

- **AF-01 — Chọn cả sổ** (tách ở bước 2). Nút "Chọn tất cả" chọn mọi khoản còn nợ
  của đối tác (hoặc toàn sổ nếu ở Sổ nợ). Khoản đã tất toán vẫn được bỏ qua.
- **AF-02 — Hủy chọn một phần** (tách ở bước 3, 5). Người dùng bỏ chọn một số
  khoản; tổng tạm tính cập nhật ngay, và chỉ các khoản còn lại được tất toán khi
  bấm "Tất toán".
- **AF-03 — Quay lại màn hình chính** (tách ở bước 5). Người dùng hủy chọn. Hệ
  thống không lưu gì, không tạo `Payment` nào.
- **AF-04 — Tất toán một khoản có trả dư** (tách ở bước 6, `EC-01`). Nếu một khoản
  đã chọn đang có số còn lại âm (trả dư), hệ thống **bỏ qua** khoản đó — không tạo
  thêm `Payment` — vì nó đã `đã tất toán`. Checkbox của khoản đó vẫn hiện hữu nhưng
  được đánh dấu là đã tất toán, không được chọn được.
- **AF-05 — Lỗi khi lưu** (tách ở bước 6). Nếu một `Payment` tạo thành công nhưng
  một `Payment` khác thất bại (ví dụ khoản nợ bị xoá ở nơa khác giữa lúc đang làm),
  hệ thống hiển thị lỗi bằng `AppToast.error` và **giữ lại** các `Payment` đã tạo —
  không rollback, vì một payment thành công là một giao dịch thật, và rollback là
  xoá lịch sử người dùng.

## 5. Business Rules

- **BR-01** — Mỗi `Payment` tạo ra là một số tiền nguyên đồng, bằng đúng số còn
  lại của khoản đó (có thể âm nếu trả dư — nhưng BR-15 cùng tinh thần: trả dư là
  tạo một payment có amount = |remaining|, chứ không phải kéo amount về 0).
- **BR-13** — Một `Payment` thuộc đúng một `Debt`. Tính năng này tạo một `Payment`
  cho **mỗi** khoản đã chọn, không phải một `Payment` trải trên nhiều khoản.
- **BR-15** — Trả dư được phép — nhưng ở đây, vì mỗi payment amount đều bằng đúng
  `remaining` (số dương khi còn nợ), nên một khoản đã trả dư sẽ **không** có payment
  mới tạo ra — nó đã `đã tất toán` rồi.
- **BR-18** — Trạng thái khoản nợ là dẫn xuất từ tổng đã trả; sau khi tạo payment,
  mọi trạng thái tự động cập nhật.
- **BR-22** — Khoản đã tất toán không đóng góp vào tổng; khoản trả dư không trừ vào
  tổng của người khác.

## 6. Edge Cases

- **EC-01 — Khoản được chọn đang ở trạng thái `trả một phần`**: payment được tạo
  với amount = remaining (số dương còn thiếu), khoản thành `đã tật toán`.
- **EC-02 — Khoản được chọn đã `đã tất toán`**: không có checkbox, không thể chọn
  (`AF-04`).
- **EC-03 — Tất toán cho khoản `lend` và `borrow` cùng lúc**: cả hai chiều đều được
  hỗ trợ — một payment cho mỗi chiều. Chiều lấy từ khoản nợ, không đảo ngược.
- **EC-04 — Tất toán các khoản của nhiều đối tác khác nhau**: được phép. Mỗi khoản
  nhận một payment riêng; số tiền tạm tính là tổng số còn lại của **tất cả** các
  khoản được chọn, kể cả các khoản ở hai chiều (dương trừ âm, nhưng hiển thị bằng
  `MoneyText(signed: true)` để tránh nhầm với một khoản lớn).
- **EC-05 — Sổ không có khoản nào còn nợ**: nút "Chọn để tất toán" không hiện hữu,
  hoặc hiện ra nhưng vô hiệu (`BR-22`: mọi khoản đã tất toán rồi).
- **EC-06 — Ngày trả**: mặc định là hôm nay, không có lựa chọn thay đổi ngày — đây
  là tính năng tích nhanh, không phải thay thế cho `BF-PAY-01` (ghi lần trả riêng
  lẻ với ngày tùy chỉnh).
- **EC-07 — Khoản nợ bị xoá trong lúc đang chọn**: khi bấm "Tất toán", hệ thống
  tạo payment cho các khoản còn tồn tại; khoản đã mất bị bỏ qua và thông báo lỗi.

## 7. Postconditions

- Thành công: một `Payment` được tạo cho **mỗi** khoản được chọn, với amount =
  remaining của khoản đó; mọi khoản thành `đã tất toán`, tất cả tổng và số dư trên
  các màn hình khác cập nhật ngay.
- Hủy ở trước khi bấm "Tất toán": không có `Payment` nào được tạo, không có gì đổi.
- Lỗi một phần (AF-05): các payment đã tạo giữ nguyên, lỗi được báo bằng
  `AppToast.error`.

## 8. Acceptance Criteria

- **AC-PAY-02-01**
  - **Given** sổ có 3 khoản còn nợ: A (phải thu 300k), B (phải trả 500k), C (phải thu 200k)
  - **When** người dùng chọn A và C, bấm "Tất toán"
  - **Then** hệ thống tạo một payment cho A với amount = 300.000 và một payment cho C
    với amount = 200.000; A và C thành `đã tật toán`; B vẫn còn nợ

- **AC-PAY-02-02**
  - **Given** một khoản nợ gốc 1.000.000, đã trả 400.000
  - **When** người dùng chọn khoản này và bấm "Tất toán"
  - **Then** hệ thống tạo một payment với amount = 600.000; khoản thành `đã tất toán`
    với số còn lại bằng 0

- **AC-PAY-02-03**
  - **Given** một khoản nợ đã tất toán
  - **When** người dùng mở chế độ chọn
  - **Then** khoản đó **không** có checkbox, không thể được chọn

- **AC-PAY-02-04**
  - **Given** sổ có 2 khoản `lend` còn nợ 300k và 500k, và 1 khoản `borrow` còn
    nợ 200k
  - **When** người dùng chọn cả 3 và bấm "Tất toán"
  - **Then** mỗi khoản nhận một payment bằng số còn lại của nó; không có payment
    nào trải trên nhiều khoản

- **AC-PAY-02-05**
  - **Given** một khoản nợ đang `trả một phần` với remaining 400.000, và một khoản
    khác đã `đã tất toán`
  - **When** người dùng bật chọn, chọn khoản còn nợ và bấm "Tất toán"
  - **Then** tổng tạm tính hiển thị 400.000 — khoản đã tất toán không đóng góp
    (`BR-22`), và chỉ khoản được chọn nhận payment

- **AC-PAY-02-06**
  - **Given** người dùng đang ở Sổ nợ của một đối tác có 2 khoản còn nợ
  - **When** người dùng bật chọn, chọn cả 2 và bấm "Tất toán"
  - **Then** cả hai khoản thành `đã tất toán` và số dư của đối tác cập nhật ngay

- **AC-PAY-02-07**
  - **Given** người dùng đang ở chế độ chọn với 2 khoản được chọn
  - **When** người dùng hủy (quay lại)
  - **Then** không có `Payment` nào được tạo, và danh sách trở về trạng thái thường

- **AC-PAY-02-08**
  - **Given** một khoản nợ còn nợ 500.000 đang được chọn
  - **When** người dùng bỏ chọn nó
  - **Then** tổng tạm tính giảm 500.000 ngay, và khoản đó không nhận payment khi
    người dùng bấm "Tất toán"

## 9. Liên quan

- `BF-PAY-01` — **gắn với**: tạo payment theo cùng một quy tắc (amount = remaining,
  BR-13); nhưng `BF-PAY-01` là một payment một lần — đây là nhiều payment trong một
  thao tác.
- `BF-DEBT-01` — **phụ thuộc**: cần có khoản nợ còn nợ để tất toán.
- `BF-DEBT-02` — **tương tác**: xoá khoản nợ trong lúc đang chọn → khoản đó bị bỏ
  qua (`EC-07`).
- `BF-OVW-01` — **bị ảnh hưởng**: tổng phải thu / phải trả và số dư ròng cập nhật
  ngay sau khi tất toán.
- `BF-OVW-02` — **bị ảnh hưởng**: số dư đối tác và danh sách khoản nợ cập nhật ngay.
- `BF-OVW-03` — **mở rộng**: nút "Chọn để tất toán" xuất hiện ở cả Sổ nợ (đã lọc)
  và Chi tiết khoản nợ.
- `BR-15`, `BR-18`, `BR-22` — luật về trả dư, trạng thái dẫn xuất, và tính toán tổng.

## 10. Điểm cần chốt

- **Ngày trả mặc định hôm nay, không cho sửa.** Đây là tính năng tích nhanh — nếu
  người dùng cần một ngày trả khác, họ dùng `BF-PAY-01` (ghi lần trả riêng). Đây
  cũng là lý do không hỏi ngày ở đây: một form chọn ngày cho mỗi khoản làm tính
  năng tích nhanh biến mất, và ngày hôm nay là 99% trường hợp thực tế.
- **Không tự động bù trừ hai chiều.** Một khoản `lend` 300k và một khoản `borrow`
  300k của cùng một người **không** được gộp thành một payment — chúng là hai
  giao dịch thực sự, và gộp lại sẽ xóa lịch sử (`BR-21`).
- **Payment amount bằng `remaining`, không phải `principal`.** Nếu một khoản đã
  trả một phần thì payment được tạo chỉ bằng phần còn lại, không phải toàn bộ gốc.
  Điều này làm cho `status` chuyển thành `settled` đúng nghĩa, và tránh tạo một
  payment dư thừa số tiền.
