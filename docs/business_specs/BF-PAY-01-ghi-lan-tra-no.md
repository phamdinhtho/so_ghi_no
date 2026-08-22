# BF-PAY-01 — Ghi lần trả nợ

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Payment`

## 1. Business Goal

Nợ ngoài đời hiếm khi trả một lần. Người ta trả 200k hôm nay, 300k tuần sau, rồi
"để tháng sau nốt". Nếu sổ chỉ có hai trạng thái *chưa trả* / *đã trả*, người
dùng buộc phải tự nhớ phần lệch — và phần đó chính là phần hay tranh chấp.

Tính năng này cho phép ghi từng lần trả, để lúc nào cũng trả lời được chính xác
"khoản này còn lại bao nhiêu" và "đã trả những lần nào", thay vì chỉ "còn nợ hay
hết nợ".

## 2. Preconditions

- Tồn tại một khoản nợ để trả.
- Khoản nợ đó chưa tất toán (nếu đã tất toán, xem AF-02).

## 3. Main Flow

1. Người dùng mở một khoản nợ đang còn.
2. Hệ thống hiển thị số tiền gốc, số đã trả và **số còn lại**.
3. Người dùng chọn ghi một lần trả.
4. Hệ thống hiển thị form với số tiền **điền sẵn bằng số còn lại** — trả nốt là
   trường hợp phổ biến nhất.
5. Người dùng giữ nguyên hoặc sửa số tiền, chọn ngày trả (mặc định hôm nay), ghi
   chú nếu cần.
6. Người dùng xác nhận lưu.
7. Hệ thống lưu lần trả, cập nhật số còn lại và trạng thái của khoản nợ.
8. Nếu số còn lại về 0 hoặc âm, hệ thống hiển thị khoản nợ là **đã tất toán**.

## 4. Alternative Flows

- **AF-01 — Trả dư** (tách ở bước 5). Người dùng nhập số tiền lớn hơn số còn
  lại. Hệ thống **cảnh báo và nêu rõ số dư ra là bao nhiêu**, nhưng cho lưu nếu
  người dùng xác nhận (BR-15). Khoản nợ thành `đã tất toán` với số còn lại âm.
- **AF-02 — Trả thêm cho khoản đã tất toán** (tách ở bước 1). Hợp lệ về nghiệp
  vụ (nhập bù một lần trả bị bỏ sót), nhưng hệ thống phải nói rõ khoản này đã
  tất toán trước khi cho ghi tiếp, vì nhiều khi người dùng đang mở sai khoản.
- **AF-03 — Trả muộn** (tách ở bước 5). Ngày trả sau hạn trả. Cho lưu, không
  cảnh báo (BR-16). Sau khi tất toán, khoản nợ thoát khỏi mọi cảnh báo quá hạn
  kể cả khi nó từng quá hạn.
- **AF-04 — Xoá một lần trả đã ghi**. Người dùng ghi sai. Hệ thống xác nhận,
  nêu rõ số còn lại sẽ đổi thành bao nhiêu, rồi xoá (BR-17).

## 5. Business Rules

- **BR-01**, **BR-02** — Số tiền trả là số nguyên đồng và phải dương.
- **BR-13** — Một lần trả thuộc đúng một khoản nợ.
- **BR-14** — Trả nhiều lần là trường hợp thường; phải có trạng thái "trả một phần".
- **BR-15** — Trả dư được phép: cảnh báo, không chặn, không kẹp số còn lại về 0.
- **BR-16** — Trả sau hạn được phép và không bị chặn.
- **BR-17** — Xoá một lần trả phải xác nhận.
- **BR-18** — Trạng thái khoản nợ là dẫn xuất từ tổng đã trả.
- **BR-22** — Khoản đã tất toán không đóng góp vào tổng; khoản trả dư không trừ
  vào tổng của người khác.

## 6. Edge Cases

- **EC-01 — Trả đúng bằng số còn lại**: khoản nợ thành `đã tất toán`, số còn lại
  đúng 0. Đây là ranh giới hay sai nhất: điều kiện phải là "đã trả ≥ gốc", không
  phải "> gốc".
- **EC-02 — Trả dư**: số còn lại âm, trạng thái `đã tất toán`. Hệ thống **không**
  được kẹp số còn lại về 0 (BR-15) — làm vậy là làm mất tiền của người dùng một
  cách im lặng, và người dùng không có cách nào biết.
- **EC-03 — Nhiều lần trả nhỏ**: 10 lần trả 100k cho khoản 1.000.000 phải ra
  đúng số còn lại 0, không lệch đồng nào. Đây là lý do BR-01 tồn tại.
- **EC-04 — Ngày trả trước ngày phát sinh khoản nợ**: gần như chắc chắn nhập sai.
  Cảnh báo, cho lưu nếu xác nhận.
- **EC-05 — Ngày trả ở tương lai**: cho lưu (hẹn trả / đã chuyển khoản chờ về),
  nhưng nó **được tính ngay** vào số đã trả. Nếu sau này cần phân biệt "đã hẹn"
  với "đã nhận", đó là một tính năng khác, không phải một nhánh của luồng này.
- **EC-06 — Khoản nợ bị xoá trong lúc form trả đang mở**: khi lưu, hệ thống báo
  khoản nợ không còn tồn tại; không tạo lần trả mồ côi.
- **EC-07 — Xoá lần trả làm khoản nợ từ `đã tất toán` quay về `còn nợ`, và nó đã
  quá hạn**: khoản nợ xuất hiện lại trong danh sách quá hạn. Đúng, không phải lỗi
  — nhưng xác nhận xoá phải nói trước điều này.

## 7. Postconditions

- Thành công: khoản nợ có thêm một lần trả; số còn lại giảm đúng bằng số tiền
  trả; trạng thái khoản nợ được tính lại; tổng phải thu / phải trả của sổ và số
  dư của đối tác đổi tương ứng.
- Tất toán: khoản nợ rời khỏi mọi tổng còn-nợ và mọi cảnh báo hạn, nhưng **vẫn
  nằm trong sổ** như một dòng lịch sử (BR-08 cùng tinh thần).
- Người dùng huỷ: không có gì đổi.

## 8. Acceptance Criteria

- **AC-PAY-01-01**
  - **Given** một khoản nợ gốc 1.000.000 chưa trả đồng nào
  - **When** ghi một lần trả 300.000
  - **Then** số còn lại là 700.000 và trạng thái là `trả một phần`

- **AC-PAY-01-02**
  - **Given** một khoản nợ gốc 1.000.000 đã trả 700.000
  - **When** ghi một lần trả **đúng** 300.000
  - **Then** số còn lại là 0 và trạng thái là `đã tất toán`

- **AC-PAY-01-03**
  - **Given** một khoản nợ gốc 1.000.000 chưa trả đồng nào
  - **When** ghi một lần trả 1.200.000 và xác nhận cảnh báo trả dư
  - **Then** trạng thái là `đã tất toán` và số còn lại là **−200.000**, không
    phải 0

- **AC-PAY-01-04**
  - **Given** một khoản nợ *phải thu* gốc 1.000.000 đã trả dư thành −200.000, và
    một khoản *phải thu* khác của người khác còn 500.000
  - **When** xem tổng phải thu của sổ
  - **Then** tổng là 500.000 — khoản trả dư không kéo tổng xuống 300.000

- **AC-PAY-01-05**
  - **Given** một khoản nợ đã quá hạn và chưa trả
  - **When** ghi một lần trả tất toán nó, với ngày trả **sau** hạn
  - **Then** khoản nợ không còn xuất hiện trong bất kỳ danh sách quá hạn nào

- **AC-PAY-01-06**
  - **Given** một khoản nợ gốc 1.000.000 đã tất toán bằng 10 lần trả 100.000
  - **When** xem số còn lại
  - **Then** số còn lại đúng bằng 0

- **AC-PAY-01-07**
  - **Given** một khoản nợ đã tất toán bằng đúng một lần trả
  - **When** người dùng xoá lần trả đó và xác nhận
  - **Then** khoản nợ trở lại trạng thái `chưa trả` với số còn lại bằng số gốc

- **AC-PAY-01-08**
  - **Given** người dùng mở form ghi lần trả cho một khoản còn lại 450.000
  - **When** form hiện ra
  - **Then** số tiền được điền sẵn 450.000 và người dùng sửa được

- **AC-PAY-01-09**
  - **Given** một khoản nợ **đã tất toán**
  - **When** người dùng mở luồng ghi lần trả cho nó
  - **Then** hệ thống nói rõ khoản này đã tất toán **trước khi** cho ghi tiếp

- **AC-PAY-01-10**
  - **Given** người dùng đang ghi một lần trả
  - **When** ngày trả được chọn **trước** ngày phát sinh của khoản nợ
  - **Then** hệ thống cảnh báo nhưng vẫn cho lưu nếu người dùng xác nhận

- **AC-PAY-01-11**
  - **Given** người dùng đang ghi một lần trả
  - **When** ngày trả được chọn ở **tương lai**
  - **Then** lần trả được lưu và **được tính ngay** vào số đã trả

- **AC-PAY-01-12**
  - **Given** khoản nợ đang mở form ghi lần trả bị xoá ở nơi khác
  - **When** người dùng bấm lưu
  - **Then** hệ thống báo khoản nợ không còn tồn tại và **không** tạo lần trả mồ côi

## 9. Liên quan

- `BF-DEBT-01` — **phụ thuộc**: phải có khoản nợ trước khi có lần trả.
- `BF-DEBT-02` — **tương tác**: xoá khoản nợ xoá theo mọi lần trả của nó.
- `BF-OVW-01`, `BF-OVW-02` — **bị ảnh hưởng**: mọi tổng và số dư tính lại sau
  luồng này.
- `BF-DEBT-03` — **tương tác**: tất toán làm khoản nợ thoát khỏi cảnh báo quá
  hạn; xoá lần trả có thể đưa nó trở lại.
