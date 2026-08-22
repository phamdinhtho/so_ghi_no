# ADR-0001 — Hai bảng `debts` + `payments`, không phải một sổ cái ký hiệu

- **Ngày**: 2026-08-22
- **Trạng thái**: Accepted

## Bối cảnh

Một app ghi nợ có hai cách mô hình hoá phổ biến:

**A. Sổ cái một bảng** (`transactions`): mỗi dòng là một biến động tiền với số
tiền có dấu, gắn với một đối tác. "Ghi nợ 1tr" là `+1.000.000`, "trả 300k" là
`−300.000`. Số dư của đối tác = tổng cộng. Đây là cách phần lớn app "sổ nợ" trên
CH Play làm.

**B. Nợ + lần trả** (`debts` có `payments` con): mỗi khoản nợ là một thực thể có
gốc, hạn, trạng thái; các lần trả treo dưới nó.

## Quyết định

Chọn **B**.

## Lý do

Cách A rẻ hơn và đơn giản hơn, nhưng nó không có chỗ để đặt hai thứ mà app này
coi là tính năng chính:

1. **Hạn trả theo từng khoản.** Trong A, một "lần trả" và một "khoản nợ" là cùng
   một loại dòng, nên `dueDate` không thuộc về đâu cả. Muốn nhắc "khoản 1tr ngày
   5/3 đã quá hạn" thì phải bịa ra quan hệ cha-con — tức là quay về B nhưng
   không có ràng buộc nào bảo vệ.
2. **Trạng thái từng khoản** (`chưa trả` / `trả một phần` / `đã tất toán`). Trong
   A chỉ có số dư tổng của một người; không trả lời được "khoản nào chưa xong".
   Với người dùng thật, "anh A còn nợ 700k" ít hữu ích hơn "khoản mượn hồi tháng
   2 còn 700k, khoản tháng 4 đã trả xong".

Đổi lại, B đắt hơn ở hai chỗ và ta chấp nhận:

- `remaining` phải tính bằng cách tổng hợp `payments` chứ không đọc được trực
  tiếp một cột. Chấp nhận: dữ liệu ở quy mô cá nhân (hàng trăm dòng), và một
  cột `remaining` lưu sẵn là **cột dẫn xuất** — nguồn drift kinh điển khi
  sửa/xoá một `payment`. Xem [../adr/0002-money-as-int.md](0002-money-as-int.md)
  cho lý do liên quan.
- Nhiều truy vấn hơn để dựng một dòng danh sách. Chấp nhận: bù bằng cách nạp cả
  bảng vào bộ nhớ (xem [../state.md](../state.md)) thay vì N+1 query.

## Hệ quả

- Không được thêm cột `remaining`/`status`/`paid` vào `debts`. Chúng là dẫn xuất,
  tính ở `lib/utils/debt_calc.dart`. Nếu sau này hiệu năng thật sự thành vấn đề,
  đó là lúc bàn lại ADR này — không phải lúc lặng lẽ thêm một cột cache.
- Xoá một `debt` phải xoá `payments` của nó (`ON DELETE CASCADE`), và xoá một
  `contact` phải cascade cả hai tầng.
- Mô hình A vẫn là lựa chọn đúng nếu app đổi hướng thành "sổ thu chi" thay vì
  "sổ nợ". Nếu điều đó xảy ra, viết ADR mới thay thế cái này.
