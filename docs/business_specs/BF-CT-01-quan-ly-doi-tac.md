# BF-CT-01 — Quản lý đối tác

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`

## 1. Business Goal

Mọi khoản nợ đều gắn với một **người**, và câu hỏi người dùng hỏi thường xuyên
nhất không phải "khoản nợ nào" mà "người này còn nợ tôi bao nhiêu". Đối tác là
trục để gom sổ lại cho dễ đọc.

Điều quan trọng về mặt nghiệp vụ: đối tác **không có vai cố định**. Cùng một
người vừa có thể nợ người dùng vừa được người dùng nợ. Mô hình hoá họ thành
"con nợ" hay "chủ nợ" là sai ngay từ đầu và sẽ phải làm lại.

## 2. Preconditions

- Không có. Đây là luồng đầu tiên người dùng chạm tới trên một sổ trống.

## 3. Main Flow

1. Người dùng mở danh sách đối tác.
2. Hệ thống hiển thị từng đối tác kèm **số dư ròng** và **chiều** của số dư đó.
3. Người dùng chọn thêm đối tác.
4. Người dùng nhập tên (bắt buộc), và tuỳ chọn số điện thoại, ghi chú.
5. Người dùng xác nhận lưu.
6. Hệ thống lưu đối tác và hiển thị trong danh sách với số dư 0.

## 4. Alternative Flows

- **AF-01 — Tạo nhanh trong luồng ghi nợ** (thay cho bước 3–5). Người dùng đang
  ghi nợ và người cần ghi chưa có trong sổ: chỉ nhập tên, hệ thống tạo đối tác
  rồi trả về luồng ghi nợ. Các trường tuỳ chọn bổ sung sau. Xem `BF-DEBT-01`
  AF-01.
- **AF-02 — Sửa thông tin đối tác** (tách ở bước 2). Sửa tên, điện thoại, ghi
  chú. Không ảnh hưởng bất kỳ khoản nợ hay số dư nào.
- **AF-03 — Xoá đối tác** (tách ở bước 2). Xem EC-03 và EC-04 — đây là luồng
  nguy hiểm nhất trong toàn app.

## 5. Business Rules

- **BR-05** — Chỉ tên là bắt buộc.
- **BR-06** — Cho phép trùng tên.
- **BR-07** — Đối tác không có vai cố định; có thể có nợ cả hai chiều cùng lúc.
- **BR-08** — Đối tác sạch nợ vẫn giữ trong sổ, không tự xoá.
- **BR-09** — Xoá đối tác xoá theo toàn bộ khoản nợ và lần trả của họ; xác nhận
  phải nêu số lượng và số tiền sẽ mất.
- **BR-21** — Số dư đối tác bù trừ hai chiều để hiển thị, nhưng không tự tất toán
  khoản đối ứng.

## 6. Edge Cases

- **EC-01 — Tên trống hoặc chỉ có khoảng trắng**: từ chối, nêu rõ tên là bắt
  buộc. Khoảng trắng đầu/cuối bị cắt trước khi kiểm.
- **EC-02 — Trùng tên với đối tác đã có**: **cho lưu** (BR-06). Hệ thống có thể
  nói "đã có người tên này trong sổ" để người dùng tự quyết, nhưng không chặn.
  Chặn ở đây là buộc người dùng bịa tên giả cho người thật.
- **EC-03 — Xoá đối tác đang còn nợ**: xác nhận phải nêu **số khoản nợ và tổng
  số tiền** sẽ mất theo, ví dụ *"Xoá Nguyễn Văn A và 3 khoản nợ (1.250.000 đ)?"*.
  Một câu "Bạn có chắc không?" trơn là không đủ ở đây: không có hoàn tác, và
  không có bản sao ở đâu cả để lấy lại (BR-23, BR-24).
- **EC-04 — Xoá đối tác có nợ cả hai chiều**: xác nhận phải nêu **cả hai** con số
  (phải thu và phải trả), không chỉ số dư đã bù trừ. Số dư bù trừ 0 đồng không có
  nghĩa là không mất gì — nó có thể đang che hai khoản 5 triệu.
- **EC-05 — Sổ chưa có đối tác nào**: trạng thái rỗng phải giải thích app dùng để
  làm gì trong một câu và đặt hành động chính ở nơi dễ chạm. Đây là màn hình đầu
  tiên người dùng thấy.
- **EC-06 — Tên rất dài**: lưu bình thường, hiển thị cắt gọn. Tên không được đẩy
  số tiền ra khỏi dòng — số tiền là thông tin quan trọng hơn tên đầy đủ.
- **EC-07 — Rất nhiều đối tác** (hàng trăm): danh sách vẫn phải mở nhanh. Mặc
  định sắp xếp theo **số dư giảm dần theo giá trị tuyệt đối**, không phải theo
  chữ cái — người dùng đi tìm con số lớn, không đi tìm chữ "A".

## 7. Postconditions

- Tạo thành công: đối tác có trong sổ với số dư 0, sẵn sàng để gắn khoản nợ.
- Sửa thành công: thông tin đối tác đổi; không khoản nợ, lần trả hay số dư nào
  bị ảnh hưởng.
- Xoá thành công: đối tác cùng toàn bộ khoản nợ và lần trả của họ **biến mất
  hoàn toàn và không hoàn tác được**; tổng phải thu / phải trả của sổ giảm tương
  ứng.
- Huỷ: không có gì đổi.

## 8. Acceptance Criteria

- **AC-CT-01-01**
  - **Given** sổ đang trống
  - **When** người dùng tạo một đối tác chỉ với tên
  - **Then** đối tác có trong sổ với số dư 0, không đòi thêm thông tin nào

- **AC-CT-01-02**
  - **Given** sổ đã có một đối tác tên "Anh Tuấn"
  - **When** người dùng tạo thêm một đối tác cũng tên "Anh Tuấn"
  - **Then** cả hai cùng tồn tại như hai đối tác độc lập

- **AC-CT-01-03**
  - **Given** người dùng đang tạo đối tác
  - **When** nhập tên chỉ gồm khoảng trắng và bấm lưu
  - **Then** hệ thống không lưu và nêu rõ tên là bắt buộc

- **AC-CT-01-04**
  - **Given** đối tác A đang nợ người dùng 1.000.000 qua 3 khoản
  - **When** người dùng chọn xoá A
  - **Then** xác nhận nêu đúng **3 khoản** và đúng **1.000.000 đ** sẽ mất theo

- **AC-CT-01-05**
  - **Given** đối tác A nợ người dùng 5.000.000 và người dùng nợ A 5.000.000 —
    số dư ròng bằng 0
  - **When** người dùng chọn xoá A
  - **Then** xác nhận nêu **cả hai** con số, không chỉ nói số dư là 0

- **AC-CT-01-06**
  - **Given** đối tác A còn nợ và người dùng đã xác nhận xoá A
  - **When** xem tổng phải thu của sổ
  - **Then** tổng giảm đúng bằng phần A đang nợ, và không còn khoản nợ hay lần
    trả nào của A tồn tại trong sổ

- **AC-CT-01-07**
  - **Given** đối tác A đã trả hết toàn bộ nợ
  - **When** xem danh sách đối tác
  - **Then** A vẫn có trong danh sách với số dư 0, không bị tự xoá

- **AC-CT-01-08**
  - **Given** sổ có nhiều đối tác với số dư khác nhau, cả hai chiều
  - **When** mở danh sách đối tác mà không đổi cách sắp xếp
  - **Then** đối tác có số dư lớn nhất **theo giá trị tuyệt đối** nằm trên cùng,
    bất kể chiều

- **AC-CT-01-09**
  - **Given** người dùng đang điền form thêm hoặc sửa đối tác
  - **When** người dùng huỷ
  - **Then** sổ không đổi và không có bản nháp nào được lưu

- **AC-CT-01-10**
  - **Given** một thao tác ghi (thêm/sửa/xoá) thất bại
  - **When** hệ thống báo lỗi
  - **Then** lỗi được hiển thị và form đang mở **không** bị đóng — dữ liệu người
    dùng vừa nhập còn nguyên

- **AC-CT-01-11**
  - **Given** đối tác A đang nợ người dùng 1.000.000 **và** người dùng đang nợ A
    1.000.000 — số dư ròng bằng 0, cả hai khoản còn sống
  - **When** người dùng xem A trong danh sách đối tác
  - **Then** hệ thống **không** hiển thị A là "sạch nợ"; nó nêu rõ đây là bù trừ
    và cho thấy quy mô thật đằng sau số 0

## 9. Liên quan

- `BF-DEBT-01` — **được dùng bởi**: luồng ghi nợ nhúng luồng tạo nhanh (AF-01)
  và cần đối tác làm điều kiện.
- `BF-OVW-02` — **mở rộng**: sổ nợ theo đối tác là màn hình chi tiết của một dòng
  trong danh sách này.
- `BF-CT-02` — ❌ **đã bỏ** (2026-09-05). Trường số điện thoại từng tồn tại vì
  nó; **giữ lại** vì vẫn có ích để phân biệt hai người trùng tên (BR-06) và để
  người dùng tự gọi bằng app điện thoại của họ — app **không** gọi/SMS thay họ
  ([ADR-0004](../adr/0004-financial-features-scope.md) hàng 7).
- `BF-EXP-01` — **bị ảnh hưởng** (v1.2): xoá đối tác là mất dữ liệu không hoàn
  tác, nên đường sao lưu là biện pháp giảm nhẹ duy nhất cho EC-03/EC-04.
