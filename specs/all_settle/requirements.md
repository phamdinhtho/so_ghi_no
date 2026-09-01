# Requirements — `all_settle`

> **Nghiệp vụ**: [`BF-PAY-02` — Tất toán nhiều khoản cùng lúc](../../docs/business_specs/BF-PAY-02-tat-toan-nhieu-khoan-cung-luc.md)
> **Phủ các tiêu chí**: `AC-PAY-02-01`, `-02`, `-03`, `-04`, `-05`, `-06`,
> `-07`, `-08`
> **Để lại cho lát cắt sau**: không còn `AC-*` nào.

## Overview

Tính năng tích nhanh: chọn nhiều khoản còn nợ và tạo một `Payment` cho từng khoản
với amount bằng đúng số còn lại, tất toán cùng lúc trong một thao tác. Lật cắt
này cung cấp giao diện chọn nhiều khoản ở **Sổ nợ** (danh sách đối tác) và **Chi
tiết khoản nợ** (danh sách khoản của một đối tác), và nút "Tất toán" để thực hiện
hành động. **Dừng ở chế độ chọn + nút Tất toán** — không thay đổi schema, không
thêm model mới. Mỗi payment được tạo qua `PaymentsNotifier.add` hiện có. Link về
`BF-PAY-01` `requirements.md` để biết payment amount = remaining, ngày trả = hôm
nay, và trạng thái tự động cập nhật.

## User Stories

- Là **người dùng**, tôi muốn **chọn nhiều khoản nợ cùng lúc và tất toán hết** để
  **không phải mở từng khoản ghi trả riêng lẻ khi cần thanh sổ nhanh**.
- Là **người dùng**, tôi muốn **thấy tổng số còn lại của các khoản đã chọn trước
  khi xác nhận** để **biết chính xác mình sẽ trả bao nhiêu**.
- Là **người dùng**, tôi muốn **hủy chọn mà không tạo payment nào** để **không
  lo sợ bấm nhầm**.

## Acceptance Criteria (EARS)

**REQ-1**: WHEN người dùng bật "Chọn để tất toán" ở Sổ nợ hoặc Chi tiết khoản nợ
THEN hệ thống SHALL hiển thị checkbox cho mỗi khoản nợ **còn nợ** (chưa tất
toán), và SHALL **ẩn** checkbox cho khoản đã tất toán.

**REQ-2**: WHEN người dùng chọn ít nhất một khoản nợ còn nợ THEN hệ thống SHALL
hiển thị nút "Tất toán" kèm **tổng số còn lại** của tất cả khoản được chọn, được
tính bằng `DebtCalc.remaining` và hiển thị bằng `MoneyText(signed: true)`.

**REQ-2.1**: IF người dùng bỏ chọn một khoản THEN tổng tạm tính SHALL cập nhật
ngay — giảm đúng bằng `remaining` của khoản đó.

**REQ-2.2**: IF không có khoản nào được chọn THEN nút "Tất toán" SHALL bị vô hiệu.

**REQ-3**: WHEN người dùng bấm "Tất toán" THEN hệ thống SHALL tạo một `Payment`
cho **mỗi** khoản đã chọn, với amount bằng `DebtCalc.remaining` của khoản đó và
ngày trả là hôm nay, và SHALL lưu toàn bộ qua `PaymentsNotifier.add`.

**REQ-3.1**: IF một khoản bị xoá trong lúc đang chọn (giữa lúc bấm "Tất toán")
THEN hệ thống SHALL bỏ qua khoản đó, vẫn tạo payment cho các khoản còn lại, và
báo lỗi bằng `AppToast.error`.

**REQ-4**: WHEN người dùng hủy ở bất kỳ thời điểm nào trước khi bấm "Tất toán"
THEN hệ thống SHALL **không tạo bất kỳ `Payment` nào** và trở về chế độ danh sách
thường.

**REQ-5**: WHEN tất cả các khoản được chọn đã nhận payment THEN trạng thái của
chúng SHALL chuyển thành `đã tất toán` và mọi tổng số dư trên các màn hình khác
`Sổ nợ` / `Tổng quan` SHALL cập nhật ngay — vì các tổng là `Provider` dẫn xuất
watch `paymentsProvider` (`BR-18`, `BR-22`).

**REQ-6**: WHEN một khoản đã tất toán THEN checkbox của nó SHALL không xuất hiện
(`AC-PAY-02-03`), để người dùng không thể chọn lại một khoản đã xong.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-PAY-02-03` | checkbox chỉ cho còn nợ |
| REQ-2 | `AC-PAY-02-05` | tổng tạm tính = tổng remaining, `BR-22` |
| REQ-2.1 | `AC-PAY-02-08` | cập nhật ngay khi bỏ chọn |
| REQ-2.2 | — | UI-only, không có AC riêng |
| REQ-3 | `AC-PAY-02-01`, `AC-PAY-02-02`, `AC-PAY-02-04` | một payment cho mỗi khoản |
| REQ-3.1 | `AC-PAY-02-03` (EC-07) | khoản bị xoá giữa chừng |
| REQ-4 | `AC-PAY-02-07` | hủy không tạo payment |
| REQ-5 | `AC-PAY-02-01`, `AC-PAY-02-06` | tổng cập nhật ngay |
| REQ-6 | `AC-PAY-02-03` | khoản tất toán không chọn được |

## Out of Scope

- **Không thay đổi schema** — không thêm cột `settled_at`, không thêm bảng mới.
  `Payment` mô hình đã tồn tại đầy đủ.
- **Không tự động bù trừ hai chiều** — `lend` và `borrow` của cùng một người vẫn
  là hai giao dịch riêng (`BR-21`).
- **Không cho sửa ngày trả** — mặc định hôm nay, không có picker ngày. Nếu cần
  ngày khác, dùng `BF-PAY-01`.
- **Không trả dư** — vì amount luôn bằng `remaining` (số dương), một khoản đã
  trả dư sẽ không được chọn (`EC-02` / `AF-04`).
- **Không rollback khi một payment thất bại** — các payment đã tạo giữ nguyên
  (`AF-05`); lỗi báo qua `AppToast.error`.

## Open Questions

*(không có — tính năng chỉ kết hợp các thành phần đã có: `DebtCalc`, `PaymentsNotifier`,
`ContactLedgerView` / `LedgerView`. Không thêm model, không thêm repository method.)*
