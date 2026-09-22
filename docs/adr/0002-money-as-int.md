# ADR-0002 — Tiền là `int` đồng, không bao giờ là `double`

- **Ngày**: 2026-08-22
- **Trạng thái**: Accepted

## Bối cảnh

Dart mặc định gợi ý `double` cho "số có thể lớn/có phần thập phân", và sqflite
`REAL` là kiểu tự nhiên khi nghĩ tới "tiền". App này cộng, trừ và so sánh tiền ở
gần như mọi màn hình.

## Quyết định

Mọi giá trị tiền là `int`, đơn vị **đồng** (VND), cột sqflite kiểu `INTEGER`.
Không `double`, không `num`, không `Decimal` từ package ngoài.

## Lý do

1. **`double` sai với tiền, và sai một cách khó thấy.** `0.1 + 0.2 != 0.3` là
   dạng nhẹ. Dạng thật ở app này: cộng 20 lần trả rồi so `remaining == 0` để
   quyết định `settled`. Với `double`, phép so đó thất bại ở những bộ dữ liệu
   trông hoàn toàn bình thường, và triệu chứng là "khoản nợ đã trả hết nhưng vẫn
   hiện còn 0 đồng" — người dùng báo lỗi mà không ai reproduce được.
2. **VND không có đơn vị nhỏ hơn đồng đang dùng thực tế.** Không cần phần thập
   phân, nên cái giá thường phải trả để dùng `int` (nhân/chia theo đơn vị nhỏ
   nhất) ở đây bằng không.
3. **`int` của Dart là 64-bit** trên native. Giới hạn ~9.2 tỷ tỷ đồng. Không
   phải là ràng buộc thật.
4. **`Decimal` (package)** đúng về toán học nhưng thêm một dependency, một kiểu
   phải serialize, và một lớp chuyển đổi ở mọi biên — trả giá cho một bài toán
   (phần thập phân) mà ta không có.

## Hệ quả

- `Debt.principal`, `Payment.amount`, và mọi giá trị dẫn xuất (`paid`,
  `remaining`, `balance`, `netPosition`) là `int`.
- Cột sqflite `INTEGER`. Đọc ra bằng `as int`, không `as num` rồi `toInt()` —
  cái sau che mất việc ai đó đã ghi `REAL` vào cột.
- **Không chia tiền** trừ khi có lý do rõ ràng. `~/` trên tiền làm mất đồng lẻ;
  nếu buộc phải chia (vd. chia đều một khoản), phải ghi rõ phần dư đi đâu.
- `.claude/commands/review.md` kiểm điều này như một mục riêng, vì `double` lọt
  vào qua một tham số hàm là chuyện xảy ra âm thầm.
- **Ngoại lệ hẹp, thêm 2026-09-21**: *lãi tích luỹ* của khoản có lãi
  ([0005](0005-interest-model.md), `BR-54`) giữ 4 số thập phân của đồng, biểu diễn bằng
  **`int` đơn vị 0,0001 đồng** — vẫn không `double`/`num`/`Decimal`. Chỉ giá trị **dẫn
  xuất** lãi có đơn vị này; gốc, `Payment.amount`, cột `INTEGER` trong DB vẫn là đồng
  nguyên. Phải có kiểu/tên riêng (không dùng chung `int` trần với đồng) để một số 0,0001
  đồng không bị cộng nhầm với một số đồng — đó là chỗ bug sẽ nằm.
- Nếu app cần hỗ trợ một loại tiền **có** phần thập phân (USD...), ADR này phải
  viết lại — không được "tạm dùng double cho trường hợp đó".
