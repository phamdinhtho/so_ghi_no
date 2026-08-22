# BF-OVW-02 — Sổ nợ theo đối tác

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`, `Debt`, `Payment`

## 1. Business Goal

Đây là màn hình người dùng mở ra khi **đang nói chuyện với chính người đó**. Nó
phải trả lời được hai câu, theo đúng thứ tự đó:

1. "Anh còn nợ tôi bao nhiêu?" — một con số.
2. "Sao lại ra số đó?" — từng khoản, từng lần trả, theo thời gian.

Câu thứ hai là lý do app này tồn tại thay vì một dòng ghi trong ứng dụng ghi chú.
Khi có tranh chấp, thứ giải quyết được không phải số dư mà là **lịch sử**: mượn
ngày nào, trả ngày nào, bao nhiêu.

## 2. Preconditions

- Tồn tại một đối tác trong sổ.

## 3. Main Flow

1. Người dùng chọn một đối tác từ danh sách.
2. Hệ thống hiển thị tên đối tác và **số dư ròng** của riêng người đó, kèm chiều
   bằng chữ.
3. Nếu đối tác có nợ cả hai chiều, hệ thống hiển thị thêm hai tổng thành phần —
   số dư bù trừ một mình là không đủ để hiểu (BR-21).
4. Hệ thống liệt kê các khoản nợ của đối tác đó theo thời gian, mỗi khoản kèm
   chiều, số còn lại và trạng thái.
5. Người dùng chọn một khoản nợ để xem chi tiết: gốc, đã trả, còn lại, ngày, hạn
   trả, ghi chú và toàn bộ các lần trả của nó.
6. Từ đây người dùng ghi thêm khoản nợ mới cho người này, hoặc ghi một lần trả.

## 4. Alternative Flows

- **AF-01 — Đối tác có nợ cả hai chiều** (tách ở bước 3). Danh sách phải cho phân
  biệt hai chiều ngay khi nhìn, không buộc người dùng mở từng khoản để biết chiều.
- **AF-02 — Xem cả khoản đã tất toán** (tách ở bước 4). Mặc định danh sách ưu tiên
  khoản còn nợ, nhưng khoản đã tất toán **phải xem được** — đó chính là bằng
  chứng "tôi đã trả rồi" (BR-08 cùng tinh thần).
- **AF-03 — Ghi nợ hoặc ghi trả ngay từ màn hình này** (tách ở bước 6). Đường
  ngắn nhất, vì lúc mở màn hình này người dùng thường đang ở cạnh người đó.

## 5. Business Rules

- **BR-01** — Mọi con số là số nguyên đồng.
- **BR-07** — Đối tác có thể có nợ cả hai chiều cùng lúc.
- **BR-14** — Trả một phần là trường hợp thường; trạng thái phải thể hiện được.
- **BR-18**, **BR-19** — Trạng thái là dẫn xuất; quá hạn thắng các trạng thái khác.
- **BR-21** — Số dư đối tác là bù trừ để hiển thị, không phải tất toán khoản đối ứng.
- **BR-22** — Khoản đã tất toán không đóng góp vào tổng.

## 6. Edge Cases

- **EC-01 — Đối tác chưa có khoản nợ nào**: trạng thái rỗng mời ghi khoản nợ đầu
  tiên **cho chính người này**, không phải một câu chung chung. Khác hẳn trạng
  thái rỗng của sổ trống.
- **EC-02 — Đối tác có nợ hai chiều bù nhau vừa khít**: số dư 0. Phải nói rõ là
  bù trừ và vẫn hiện hai tổng thành phần — nếu chỉ hiện "0 đ" thì người dùng
  tưởng đã sạch nợ với người này, trong khi có hai khoản còn sống.
- **EC-03 — Mọi khoản của đối tác đã tất toán**: số dư 0, nhưng danh sách còn
  lịch sử. Câu chữ phải khác EC-01.
- **EC-04 — Đối tác có rất nhiều khoản nợ**: danh sách vẫn mở nhanh và cuộn mượt.
- **EC-05 — Có khoản trả dư**: số dư của đối tác không bị con số âm của khoản đó
  kéo xuống (BR-22), nhưng khi mở khoản đó ra thì số còn lại **vẫn hiện là âm**.
  Hai điều này cùng đúng và không mâu thuẫn — phải nhất quán ở cả hai chỗ.
- **EC-06 — Một khoản vừa quá hạn vừa trả một phần**: hiển thị là **quá hạn**
  (BR-19), vì đó là cái cần hành động.
- **EC-07 — Tên đối tác rất dài**: cắt gọn tên, không đẩy số dư ra khỏi màn hình.
- **EC-08 — Đối tác bị xoá ở nơi khác trong lúc màn hình này đang mở**: hệ thống
  đưa người dùng ra khỏi màn hình, không hiển thị số dư của một người không còn
  tồn tại.

## 7. Postconditions

- Luồng **chỉ đọc**: xem sổ không làm đổi gì.
- Nếu người dùng ghi nợ hoặc ghi trả từ đây (AF-03), postcondition là của
  `BF-DEBT-01` / `BF-PAY-01`, và màn hình này phải hiện số mới ngay.

## 8. Acceptance Criteria

- **AC-OVW-02-01**
  - **Given** đối tác A có hai khoản *phải thu* còn 700.000 và 300.000
  - **When** người dùng mở sổ của A
  - **Then** số dư của A là 1.000.000 theo chiều phải thu, và cả hai khoản đều
    có trong danh sách

- **AC-OVW-02-02**
  - **Given** đối tác A nợ người dùng 1.000.000 và người dùng nợ A 400.000
  - **When** người dùng mở sổ của A
  - **Then** số dư là 600.000 theo chiều phải thu, **và** cả hai tổng thành phần
    (1.000.000 và 400.000) đều hiển thị

- **AC-OVW-02-03**
  - **Given** đối tác A nợ người dùng 500.000 và người dùng nợ A 500.000
  - **When** người dùng mở sổ của A
  - **Then** số dư là 0, hệ thống nói rõ đó là bù trừ, và hai khoản vẫn hiện ở
    trạng thái còn nợ

- **AC-OVW-02-04**
  - **Given** đối tác A chưa có khoản nợ nào
  - **When** người dùng mở sổ của A
  - **Then** màn hình mời ghi khoản nợ đầu tiên cho A, với câu chữ khác trạng
    thái sổ trống toàn cục

- **AC-OVW-02-05**
  - **Given** đối tác A có một khoản đã tất toán và không còn khoản nào khác
  - **When** người dùng mở sổ của A
  - **Then** số dư là 0, khoản đã tất toán vẫn xem được, và câu chữ khác trường
    hợp A chưa có khoản nào

- **AC-OVW-02-06**
  - **Given** một khoản của A vừa quá hạn vừa mới trả một phần
  - **When** người dùng xem danh sách khoản nợ của A
  - **Then** khoản đó hiển thị trạng thái **quá hạn**

- **AC-OVW-02-07**
  - **Given** đối tác A có một khoản *phải thu* gốc 1.000.000 đã trả 1.200.000
  - **When** người dùng xem số dư của A rồi mở khoản đó ra
  - **Then** số dư của A không tính khoản đó vào phần còn nợ, nhưng chi tiết
    khoản đó hiển thị số còn lại là **−200.000**

- **AC-OVW-02-08**
  - **Given** người dùng đang xem sổ của A
  - **When** người dùng ghi một lần trả cho một khoản của A
  - **Then** số dư của A và trạng thái khoản đó cập nhật ngay trên màn hình này

- **AC-OVW-02-09**
  - **Given** một khoản nợ của A có 3 lần trả
  - **When** người dùng mở chi tiết khoản đó
  - **Then** cả 3 lần trả hiển thị kèm ngày và số tiền của từng lần

- **AC-OVW-02-10**
  - **Given** người dùng đang mở sổ của đối tác A
  - **When** A bị xoá ở nơi khác
  - **Then** hệ thống đưa người dùng ra khỏi màn hình, **không** hiển thị số dư
    của một người không còn tồn tại, và **không** hiểu trạng thái đang tải thành
    đã xoá

## 9. Liên quan

- `BF-CT-01` — **mở rộng**: đây là màn hình chi tiết của một dòng trong danh sách
  đối tác.
- `BF-DEBT-01`, `BF-PAY-01` — **được gọi từ đây** qua AF-03, và là nguồn của mọi
  dữ liệu hiển thị.
- `BF-DEBT-02` — **được gọi từ đây**: sửa/xoá khoản nợ bắt đầu từ chi tiết khoản.
- `BF-OVW-01` — **liên quan**: cùng dùng một bộ công thức số dư; hai màn hình
  không được ra hai con số khác nhau cho cùng một dữ liệu.
- `BF-OVW-03` — **mở rộng** (v1.1): lọc theo chiều và theo trạng thái trong sổ này.
