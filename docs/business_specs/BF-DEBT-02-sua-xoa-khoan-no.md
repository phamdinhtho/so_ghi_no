# BF-DEBT-02 — Sửa / xoá khoản nợ

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`

## 1. Business Goal

Ghi nợ diễn ra nhanh, thường là giữa lúc đang làm việc khác, nên **ghi sai là
chuyện thường**: nhầm số 0, chọn sai người, chọn sai chiều. Nếu không sửa được,
người dùng sẽ mất niềm tin vào con số tổng, và một cuốn sổ mà người ta không tin
thì không ai mở nữa.

Đây cũng là đường duy nhất để chữa một khoản **ghi sai chiều**, vì chiều nợ không
được phép đổi tại chỗ (BR-10): phải xoá và ghi lại.

## 2. Preconditions

- Tồn tại một khoản nợ trong sổ.

## 3. Main Flow

1. Người dùng mở một khoản nợ.
2. Hệ thống hiển thị số tiền gốc, đã trả, còn lại, ngày, hạn trả, ghi chú và
   danh sách các lần trả.
3. Người dùng chọn sửa.
4. Hệ thống cho sửa **số tiền gốc, ngày phát sinh, hạn trả, ghi chú** — không
   cho sửa chiều nợ.
5. Người dùng sửa và xác nhận.
6. Hệ thống lưu, tính lại số còn lại và trạng thái theo số gốc mới.

## 4. Alternative Flows

- **AF-01 — Xoá khoản nợ** (tách ở bước 3). Hệ thống xác nhận, nêu rõ **số lần
  trả cũng sẽ mất theo**, rồi xoá cả khoản nợ và các lần trả của nó.
- **AF-02 — Chữa khoản ghi sai chiều** (tách ở bước 4). Người dùng thấy không sửa
  được chiều. Hệ thống chỉ rõ cách chữa là xoá khoản này và ghi lại đúng chiều,
  và đưa được người dùng sang luồng đó. Không được để người dùng bế tắc ở một
  trường bị vô hiệu hoá mà không có lời giải thích.
- **AF-03 — Sửa khoản nợ đã tất toán** (tách ở bước 1). Hợp lệ. Nếu sửa gốc lên
  cao hơn tổng đã trả, khoản nợ quay về `trả một phần`.

## 5. Business Rules

- **BR-01**, **BR-02** — Số gốc là số nguyên đồng và phải dương.
- **BR-10** — Khoản nợ không bao giờ đổi chiều sau khi tạo.
- **BR-11** — Hạn trả tuỳ chọn; xoá hạn trả là hành động hợp lệ.
- **BR-12** — Ngày phát sinh được phép ở quá khứ.
- **BR-18** — Trạng thái là dẫn xuất, nên nó tự đổi khi số gốc đổi.
- **BR-19**, **BR-20** — Quá hạn thắng các trạng thái khác, và so sánh theo ngày.

## 6. Edge Cases

- **EC-01 — Giảm số gốc xuống dưới tổng đã trả**: khoản nợ thành `đã tất toán`
  với số còn lại **âm** — tức là thành trả dư. Cho phép (BR-15 cùng tinh thần),
  nhưng phải cảnh báo, vì thường là dấu hiệu người dùng đang sửa sai chỗ: đúng ra
  họ muốn sửa một lần trả, không phải sửa số gốc.
- **EC-02 — Giảm số gốc về 0 hoặc âm**: từ chối (BR-02). Muốn bỏ khoản nợ thì
  xoá nó, không phải hạ gốc về 0 — một khoản nợ 0 đồng là rác trong sổ và vẫn
  hiện trong mọi danh sách.
- **EC-03 — Thêm hạn trả vào một khoản đã quá hạn tính theo ngày mới**: khoản nợ
  xuất hiện trong danh sách quá hạn ngay sau khi lưu. Đúng.
- **EC-04 — Xoá hạn trả của một khoản đang quá hạn**: khoản nợ rời khỏi danh sách
  quá hạn ngay. Đúng — "không có hạn" nghĩa là không thể quá hạn (BR-11).
- **EC-05 — Xoá khoản nợ đang có nhiều lần trả**: xác nhận phải nêu **số lần trả**
  sẽ mất theo. Người dùng thường không nhớ mình đã ghi bao nhiêu lần trả, và đó
  là phần công sức lớn nhất họ đang mất.
- **EC-06 — Sửa ngày phát sinh thành sau ngày của một lần trả đã ghi**: cảnh báo
  vì thứ tự thời gian trở nên vô lý, nhưng cho lưu — người dùng có thể đang sửa
  dần và sẽ sửa lần trả sau đó.
- **EC-07 — Đối tác của khoản nợ này bị xoá trong lúc form đang mở**: khi lưu, hệ
  thống báo khoản nợ không còn tồn tại (nó đã bị xoá theo đối tác) và không tạo
  lại nó.

## 7. Postconditions

- Sửa thành công: khoản nợ có giá trị mới; **chiều nợ không đổi**; số còn lại và
  trạng thái được tính lại; mọi lần trả của nó giữ nguyên; tổng của sổ và số dư
  đối tác đổi tương ứng.
- Xoá thành công: khoản nợ và **toàn bộ lần trả của nó** biến mất, không hoàn tác
  được; tổng của sổ và số dư đối tác giảm tương ứng.
- Huỷ: không có gì đổi.

## 8. Acceptance Criteria

- **AC-DEBT-02-01**
  - **Given** một khoản nợ gốc 1.000.000 đã trả 300.000
  - **When** người dùng sửa gốc thành 2.000.000
  - **Then** số còn lại là 1.700.000 và trạng thái vẫn là `trả một phần`

- **AC-DEBT-02-02**
  - **Given** một khoản nợ đang mở để sửa
  - **When** người dùng xem các trường sửa được
  - **Then** chiều nợ **không** sửa được, và hệ thống nói rõ cách chữa là xoá rồi
    ghi lại

- **AC-DEBT-02-03**
  - **Given** một khoản nợ gốc 1.000.000 đã trả 800.000
  - **When** người dùng sửa gốc xuống 500.000 và xác nhận cảnh báo
  - **Then** trạng thái là `đã tất toán` và số còn lại là **−300.000**

- **AC-DEBT-02-04**
  - **Given** một khoản nợ đang mở để sửa
  - **When** người dùng sửa số gốc thành 0
  - **Then** hệ thống từ chối và không lưu

- **AC-DEBT-02-05**
  - **Given** một khoản nợ đã quá hạn
  - **When** người dùng xoá hạn trả của nó và lưu
  - **Then** khoản nợ không còn xuất hiện trong danh sách quá hạn

- **AC-DEBT-02-06**
  - **Given** một khoản nợ có 4 lần trả đã ghi
  - **When** người dùng chọn xoá khoản nợ
  - **Then** xác nhận nêu rõ **4 lần trả** cũng sẽ mất theo

- **AC-DEBT-02-07**
  - **Given** một khoản nợ *phải thu* còn 700.000 và người dùng đã xác nhận xoá nó
  - **When** xem tổng phải thu của sổ
  - **Then** tổng giảm đúng 700.000, và không lần trả nào của khoản đó còn tồn tại

- **AC-DEBT-02-08**
  - **Given** một khoản nợ đã tất toán
  - **When** người dùng sửa gốc lên cao hơn tổng đã trả
  - **Then** khoản nợ quay về trạng thái `trả một phần` và tính lại vào tổng của sổ

- **AC-DEBT-02-09**
  - **Given** một khoản nợ đã quá hạn
  - **When** người dùng **thêm** một hạn trả mới muộn hơn hôm nay và lưu
  - **Then** khoản nợ không còn trong danh sách quá hạn

- **AC-DEBT-02-10**
  - **Given** một khoản nợ có ít nhất một lần trả đã ghi
  - **When** người dùng sửa ngày phát sinh thành ngày **sau** ngày của lần trả đó
  - **Then** hệ thống cảnh báo thứ tự thời gian vô lý nhưng vẫn cho lưu

- **AC-DEBT-02-11**
  - **Given** khoản nợ đang mở để sửa bị xoá ở nơi khác (hoặc mất theo đối tác)
  - **When** người dùng bấm lưu
  - **Then** hệ thống báo khoản nợ không còn tồn tại và **không** tạo lại nó

## 9. Liên quan

- `BF-DEBT-01` — **bổ sung**: đây là đường chữa lỗi cho luồng ghi nợ, kể cả lỗi
  sai chiều mà BR-10 không cho sửa tại chỗ.
- `BF-PAY-01` — **tương tác**: xoá khoản nợ xoá theo mọi lần trả; sửa số gốc tính
  lại trạng thái dựa trên các lần trả đã có.
- `BF-CT-01` — **tương tác**: xoá đối tác cũng xoá khoản nợ, theo đường khác
  (EC-07).
- `BF-OVW-01`, `BF-OVW-02` — **bị ảnh hưởng**: mọi tổng và số dư tính lại.
- `BF-DEBT-05` — **được mở rộng**: xoá nhiều khoản **đã xong** trong một thao tác.
  Khoản còn nợ và khoản trả dư vẫn chỉ xoá được theo `AF-01` ở đây.
