# BF-DEBT-01 — Ghi khoản nợ (hai chiều)

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`

## 1. Business Goal

Người dùng cần ghi lại một lần phát sinh nợ ngay lúc nó xảy ra — đang đứng ở quán,
vừa đưa tiền cho ai đó, vừa mượn tiền của ai đó. Nếu việc ghi không xong trong
vài giây thì họ sẽ không ghi, và một cuốn sổ ghi thiếu còn tệ hơn không có sổ:
nó tạo cảm giác đã kiểm soát trong khi số liệu sai.

Giá trị cốt lõi là ghi được **cả hai chiều** trong cùng một cuốn sổ. Các sổ chỉ
ghi "ai nợ tôi" buộc người dùng nhớ riêng phần "tôi nợ ai" ở chỗ khác — và đó là
phần dễ gây mất mặt nhất khi quên.

## 2. Preconditions

- Đã có ít nhất một đối tác trong sổ, **hoặc** người dùng tạo được đối tác mới
  ngay trong luồng ghi nợ (xem AF-01).
- Không cần đăng nhập, không cần mạng.

## 3. Main Flow

1. Người dùng mở luồng ghi nợ.
2. Hệ thống hiển thị form với **chiều nợ** là lựa chọn đầu tiên, chưa chọn sẵn
   giá trị nào.
3. Người dùng chọn chiều: *Tôi cho vay* hoặc *Tôi đi vay*.
4. Người dùng chọn đối tác.
5. Người dùng nhập số tiền.
6. Hệ thống hiển thị số tiền đã nhập dưới dạng có phân cách nghìn, ngay khi
   người dùng gõ.
7. Người dùng chọn ngày phát sinh (mặc định là hôm nay) và, nếu muốn, hạn trả và
   ghi chú.
8. Người dùng xác nhận lưu.
9. Hệ thống lưu khoản nợ và hiển thị nó trong sổ của đối tác đó.

## 4. Alternative Flows

- **AF-01 — Tạo đối tác ngay trong luồng** (tách ở bước 4). Người dùng chưa có
  đối tác cần ghi: nhập tên mới ngay tại chỗ chọn đối tác, hệ thống tạo đối tác
  đó rồi nhập lại Main Flow ở bước 5. Không bắt người dùng thoát ra tạo đối tác
  trước rồi vào lại — đó là lúc họ bỏ dở.
- **AF-02 — Ghi bù sổ cũ** (tách ở bước 7). Người dùng chọn ngày phát sinh trong
  quá khứ để nhập lại các khoản đã có từ trước khi dùng app. Hợp lệ, không cảnh
  báo (BR-12).
- **AF-03 — Ghi khoản chiều ngược lại cho người đã có nợ** (tách ở bước 3). Đối
  tác đang nợ người dùng, giờ người dùng đi vay chính người đó. Hệ thống tạo
  khoản nợ mới độc lập, **không** bù trừ vào khoản cũ (BR-21).

## 5. Business Rules

- **BR-01** — Số tiền là số nguyên đồng, không có phần thập phân.
- **BR-02** — Số tiền phải dương; 0 và số âm bị từ chối ngay tại chỗ nhập.
- **BR-03** — Chiều nợ là một thuộc tính riêng, không phải dấu của số tiền.
- **BR-07** — Cùng một đối tác có thể có nợ cả hai chiều.
- **BR-11** — Hạn trả tuỳ chọn; hệ thống không tự gán hạn mặc định.
- **BR-12** — Ngày phát sinh bắt buộc, được phép ở quá khứ.
- **BR-21** — Không tự bù trừ khoản đối ứng.

## 6. Edge Cases

- **EC-01 — Chưa chọn chiều nợ**: người dùng điền hết phần còn lại rồi bấm lưu.
  Hệ thống không lưu, chỉ rõ chiều nợ là phần còn thiếu. Không được đoán chiều
  theo bất cứ suy luận nào — đoán sai làm sai dấu toàn bộ số dư của người đó.
- **EC-02 — Số tiền bằng 0 hoặc âm**: chặn tại chỗ nhập, không đợi tới lúc bấm
  lưu (BR-02).
- **EC-03 — Số tiền rất lớn** (hàng chục tỷ): vẫn lưu bình thường. Hiển thị phải
  co lại hoặc cắt gọn, không được tràn khỏi dòng.
- **EC-04 — Hạn trả trước ngày phát sinh**: hệ thống **cảnh báo** vì gần như
  chắc chắn là nhập lẫn hai ngày, nhưng **cho lưu** nếu người dùng vẫn xác nhận
  (có thoả thuận trả trước hạn ghi sổ thật). Không chặn cứng.
- **EC-05 — Hạn trả trong quá khứ**: hợp lệ, và khoản nợ quá hạn ngay khi vừa
  tạo. Xảy ra thật khi ghi bù sổ cũ (AF-02). Không cảnh báo.
- **EC-06 — Thoát giữa lúc điền**: hệ thống hỏi xác nhận trước khi bỏ dữ liệu đã
  điền. Mất một form đã điền dở là lý do người dùng bỏ ghi lần sau.
- **EC-07 — Đối tác bị xoá ở nơi khác trong lúc form đang mở**: khi lưu, hệ thống
  báo đối tác không còn tồn tại và giữ nguyên dữ liệu đã điền để người dùng chọn
  lại đối tác, không xoá trắng form.

## 7. Postconditions

- Thành công: sổ có thêm một khoản nợ ở trạng thái `chưa trả` (BR-18); tổng phải
  thu hoặc phải trả tăng đúng bằng số tiền gốc; số dư của đối tác đổi tương ứng.
- Người dùng huỷ: sổ không đổi, không có bản nháp nào được lưu.
- Trong mọi trường hợp: không có dữ liệu nào rời khỏi máy (BR-23).

## 8. Acceptance Criteria

- **AC-DEBT-01-01**
  - **Given** người dùng đang ghi một khoản nợ và đã chọn chiều *Tôi cho vay*
  - **When** lưu với số tiền 1.000.000 cho đối tác A
  - **Then** tổng **phải thu** tăng 1.000.000, tổng phải trả không đổi

- **AC-DEBT-01-02**
  - **Given** người dùng đang ghi một khoản nợ và đã chọn chiều *Tôi đi vay*
  - **When** lưu với số tiền 1.000.000 cho đối tác A
  - **Then** tổng **phải trả** tăng 1.000.000, tổng phải thu không đổi

- **AC-DEBT-01-03**
  - **Given** một form ghi nợ đã điền đủ đối tác, số tiền và ngày
  - **When** người dùng bấm lưu mà **chưa chọn chiều nợ**
  - **Then** hệ thống không lưu và chỉ ra chiều nợ là phần còn thiếu

- **AC-DEBT-01-04**
  - **Given** người dùng đang nhập số tiền
  - **When** nhập 0 hoặc một giá trị âm
  - **Then** hệ thống từ chối ngay tại chỗ nhập, không cho tiếp tục tới bước lưu

- **AC-DEBT-01-05**
  - **Given** người dùng đang ghi một khoản nợ
  - **When** lưu mà **không** nhập hạn trả
  - **Then** khoản nợ được lưu với trạng thái "không có hạn", và không bao giờ
    xuất hiện trong bất kỳ danh sách quá hạn nào

- **AC-DEBT-01-06**
  - **Given** đối tác A đang nợ người dùng 1.000.000
  - **When** người dùng ghi thêm một khoản *Tôi đi vay* 400.000 với chính A
  - **Then** cả hai khoản đều còn sống ở trạng thái `chưa trả`, và số dư của A
    hiển thị 600.000 theo chiều phải thu

- **AC-DEBT-01-07**
  - **Given** người dùng đang ở bước chọn đối tác và người cần ghi chưa có trong sổ
  - **When** người dùng nhập một tên mới
  - **Then** đối tác đó được tạo và luồng ghi nợ tiếp tục, không bắt người dùng
    thoát ra và bắt đầu lại

- **AC-DEBT-01-08**
  - **Given** người dùng nhập hạn trả **trước** ngày phát sinh
  - **When** bấm lưu
  - **Then** hệ thống cảnh báo nhưng vẫn cho lưu nếu người dùng xác nhận

- **AC-DEBT-01-09**
  - **Given** người dùng đang nhập số tiền
  - **When** người dùng gõ từng chữ số
  - **Then** số tiền hiển thị có phân cách nghìn ngay lúc gõ, không đợi tới lúc lưu

- **AC-DEBT-01-10**
  - **Given** người dùng đã điền dở form ghi nợ
  - **When** người dùng thoát khỏi form
  - **Then** hệ thống hỏi xác nhận trước khi bỏ dữ liệu đã điền

- **AC-DEBT-01-11**
  - **Given** đối tác đang chọn trong form bị xoá ở nơi khác
  - **When** người dùng bấm lưu
  - **Then** hệ thống báo đối tác không còn tồn tại và **giữ nguyên** dữ liệu đã
    điền để người dùng chọn lại đối tác

## 9. Liên quan

- `BF-CT-01` — **phụ thuộc**: luồng này cần đối tác, và nhúng luồng tạo đối tác
  nhanh của BF-CT-01 tại AF-01.
- `BF-PAY-01` — **được mở rộng bởi**: khoản nợ tạo ở đây là đối tượng mà lần trả
  gắn vào.
- `BF-DEBT-02` — **bổ sung**: sửa/xoá chính khoản nợ tạo ở đây, kể cả để sửa
  chiều nhập sai (BR-10 không cho đổi chiều tại chỗ).
- `BF-OVW-01`, `BF-OVW-02` — **bị ảnh hưởng**: mọi tổng và số dư đổi sau luồng này.
- `BF-DEBT-03` — **mở rộng**: hạn trả ghi ở đây là dữ liệu mà cảnh báo quá hạn dùng.

## 10. Điểm cần chốt

- **KPI tốc độ ghi (chốt 2026-09-05, review `F-010` / T-018 hướng A).** Mục 1
  nói "vài giây" — con số cụ thể để đo: **ghi một khoản cho người đã có trong
  sổ tốn ≤ 5 chạm kể từ màn hình đang đứng**, không tính gõ số. Đường ngắn nhất
  hiện có là từ sổ của người đó (`BF-OVW-02` `AF-03`): *Ghi nợ* → chiều → gõ số
  → *Lưu* = **3 chạm**; từ Tổng quan: *Ghi nợ* → chiều → chọn đối tác (2 chạm)
  → gõ số → *Lưu* = **5 chạm**, đúng biên. Giữ bằng widget test đi đúng số chạm
  đó (`test/features/contact_ledger/record_debt_entry_point_test.dart`), không
  đo giây — thời gian phụ thuộc máy và bàn phím, số chạm thì không. Thêm một
  bước bắt buộc vào luồng này là vượt KPI, phải có lý do ghi ở đây.
