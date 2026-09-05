# Requirements — `contacts`

> **Nghiệp vụ**: [BF-CT-01](../../docs/business_specs/BF-CT-01-quan-ly-doi-tac.md)
> — Quản lý đối tác
> **Phủ các tiêu chí**: `AC-CT-01-01` .. `AC-CT-01-08` (toàn bộ)
> **Để lại cho lát cắt sau**: không còn

## Overview

Lát cắt này hoàn thiện việc quản lý đối tác: danh sách, thêm, sửa, xoá. **Dừng ở
danh sách** — chạm vào một đối tác để xem sổ nợ của họ là `BF-OVW-02`
(`specs/contact_ledger/`), không thuộc đây.

Phần đã có sẵn từ foundation, đã kiểm bằng cách đọc code
(`lib/features/contacts/contacts_screen.dart`):

| Đã có | Chưa có |
|---|---|
| Danh sách đối tác kèm số dư ròng + nhãn chiều | Thêm đối tác |
| Sắp xếp theo `|số dư|` giảm dần (`AC-CT-01-08`) | Sửa đối tác |
| Trạng thái rỗng khi chưa có ai | Xoá đối tác + hộp xác nhận có số liệu |
| Hiện "sạch nợ" khi số dư 0 (`AC-CT-01-07`) | Gán `colorIndex` cho đối tác mới |

Nói cách khác: phần **đọc** đã xong, toàn bộ phần **ghi** chưa có.

## User Stories

- Là người dùng, tôi muốn thêm một người vào sổ chỉ bằng cái tên, để không bị
  chặn lại bởi những thông tin tôi chưa có.
- Là người dùng, tôi muốn sửa lại tên hoặc số điện thoại đã ghi sai, mà không
  ảnh hưởng gì tới các khoản nợ của người đó.
- Là người dùng, tôi muốn khi xoá một người thì biết rõ mình đang mất bao nhiêu,
  vì không có cách nào lấy lại.

## Acceptance Criteria (EARS)

**REQ-1**: WHEN người dùng mở màn hình danh sách đối tác THEN hệ thống SHALL
cung cấp một hành động thêm đối tác mới ngay trên màn hình đó.

**REQ-2**: WHEN người dùng lưu một đối tác mới chỉ có tên THEN hệ thống SHALL tạo
đối tác đó và không yêu cầu bất kỳ trường nào khác.

**REQ-2.1**: IF tên sau khi cắt khoảng trắng đầu/cuối là chuỗi rỗng THEN hệ thống
SHALL không lưu và hiển thị lỗi **ngay tại ô nhập tên**, không phải dưới dạng
toast.

**REQ-2.2**: WHEN hệ thống lưu tên đối tác THEN hệ thống SHALL cắt khoảng trắng
đầu/cuối trước khi lưu.

**REQ-2.3**: IF tên vừa nhập trùng với tên một đối tác đã có THEN hệ thống SHALL
vẫn cho lưu, và hiển thị một ghi chú không chặn cho biết trong sổ đã có người
tên đó.

**REQ-2.4**: WHEN hệ thống tạo một đối tác mới THEN hệ thống SHALL tự gán
`colorIndex` sao cho hai đối tác tạo liên tiếp nhau không cùng màu.

**REQ-3**: WHEN người dùng sửa một đối tác THEN hệ thống SHALL cho sửa tên, số
điện thoại và ghi chú, và SHALL không làm thay đổi khoản nợ, lần trả hay số dư
nào của người đó.

**REQ-3.1**: WHEN người dùng mở form sửa THEN hệ thống SHALL điền sẵn các giá trị
hiện tại của đối tác.

**REQ-4**: WHEN người dùng chọn xoá một đối tác THEN hệ thống SHALL yêu cầu xác
nhận, và hộp xác nhận SHALL nêu **số lượng khoản nợ** sẽ bị xoá theo.

**REQ-4.1**: IF đối tác đó còn nợ chưa tất toán THEN hộp xác nhận SHALL nêu số
tiền còn nợ kèm chiều của nó.

**REQ-4.2**: IF đối tác đó có nợ **cả hai chiều** THEN hộp xác nhận SHALL nêu
**cả hai** con số riêng biệt, chứ không chỉ số dư đã bù trừ.

**REQ-4.3**: WHEN người dùng xác nhận xoá THEN hệ thống SHALL xoá đối tác cùng
toàn bộ khoản nợ và lần trả của họ, và SHALL làm mọi tổng của sổ được tính lại
ngay mà không cần mở lại app.

**REQ-4.4**: WHEN người dùng huỷ hộp xác nhận THEN hệ thống SHALL không thay đổi
gì.

**REQ-5**: IF một thao tác ghi (thêm/sửa/xoá) thất bại THEN hệ thống SHALL hiển
thị lỗi qua `AppToast.error` và SHALL không đóng form đang mở.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-2 | `AC-CT-01-01` | tạo chỉ với tên, số dư 0 |
| REQ-2.1, REQ-2.2 | `AC-CT-01-03` | `EC-01`: cắt khoảng trắng trước khi kiểm |
| REQ-2.3 | `AC-CT-01-02` | `BR-06`, `EC-02`: cảnh báo mềm, không chặn |
| REQ-2.4 | — | xem Open Questions (1) |
| REQ-3, REQ-3.1 | `AC-CT-01-01` | `AF-02`; xem Open Questions (2) |
| REQ-4 | `AC-CT-01-04` | `BR-09`, `EC-03` |
| REQ-4.1 | `AC-CT-01-04` | |
| REQ-4.2 | `AC-CT-01-05` | `BR-21`, `EC-04` — số dư 0 có thể che hai khoản lớn |
| REQ-4.3 | `AC-CT-01-06` | cascade 2 tầng + invalidate provider |
| REQ-4.4 | — | xem Open Questions (2) |
| REQ-5 | — | xem Open Questions (2) |
| *(đã có sẵn)* | `AC-CT-01-07` | code hiện tại đã hiện "sạch nợ", không tự xoá |
| *(đã có sẵn)* | `AC-CT-01-08` | code hiện tại đã sắp theo `|số dư|` giảm dần |

## Out of Scope

- **Không** làm màn hình chi tiết đối tác / sổ nợ của một người — đó là
  `BF-OVW-02` (`specs/contact_ledger/`). Lát cắt này chỉ thêm hành động sửa/xoá
  vào **danh sách**.
- **Không** làm tìm kiếm hay lọc danh bạ — đó là `BF-OVW-03` (v1.1).
- **Không** nhập danh bạ từ hệ điều hành. Không có mã `BF-*` nào cho việc này.
- **Không** dùng số điện thoại để gọi/SMS — `BF-CT-02` từng giữ việc đó và **đã
  bị bỏ** (2026-09-05). Ở đây nó chỉ là một trường được lưu.
- Bốn tình huống tiền mà `/spec-new` bắt rà, và vì sao lát cắt này không xử lý
  chúng: feature này **không tạo hay sửa bất kỳ khoản nợ hay lần trả nào**, nên
  trả một phần / trả dư / trả quá hạn không phát sinh. Nợ **hai chiều cùng một
  người** thì có phát sinh, và được xử lý ở REQ-4.2 — đó là chỗ duy nhất trong
  feature này mà chiều nợ có ý nghĩa.

## Open Questions

1. **`colorIndex` gán thế nào?** File `BF-CT-01` không nói. `avatarPalette` có 8
   màu và màu chỉ để phân biệt người, không mang nghĩa. REQ-2.4 chọn cách rẻ
   nhất: `số đối tác hiện có % 8`, đảm bảo hai người tạo liên tiếp khác màu.
   Không cố tránh trùng màu toàn cục — với 20 người thì trùng là chắc chắn, và
   trùng màu không gây hại gì. **Giả định này đã chốt để đi tiếp**; nếu sai thì
   sửa một dòng.

2. **Ba REQ không trace về `AC-*` nào** — REQ-4.4 (huỷ thì không đổi gì), REQ-5
   (lỗi ghi hiện qua toast), REQ-3.1 (form sửa điền sẵn giá trị cũ). Đây không
   phải scope creep: chúng là hệ quả trực tiếp của mục "Postconditions" và
   "Error Handling" trong `BF-CT-01`, chỉ là file đó **không viết chúng thành
   `AC-*`**. Đúng ra nên bổ sung `AC-CT-01-09` (huỷ) và `AC-CT-01-10` (lỗi ghi)
   vào file nghiệp vụ. Chưa làm, vì sửa file `BF-*` là việc cần bạn duyệt —
   **ghi lại ở đây để không mất**.
