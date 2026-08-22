# BF-OVW-01 — Tổng quan số dư

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — giá trị dẫn xuất

## 1. Business Goal

Đây là câu người dùng mở app để hỏi: *"tính chung lại, tôi đang được nợ hay đang
nợ, và bao nhiêu?"* Nếu phải cộng nhẩm qua nhiều màn hình mới trả lời được thì
app đã thất bại ở việc chính của nó.

Giá trị nằm ở chỗ **một con số duy nhất, đọc được trong một giây**, rồi mới tới
chi tiết. Sai lầm phổ biến của các app cùng loại là bày sáu con số cùng cỡ chữ —
kết quả là người dùng không đọc con nào.

## 2. Preconditions

- Không có. Sổ trống cũng phải hiển thị được (xem EC-01).

## 3. Main Flow

1. Người dùng mở app.
2. Hệ thống hiển thị **số dư ròng** của toàn sổ như thông tin nổi bật nhất, kèm
   chiều của nó bằng chữ.
3. Ngay dưới, hệ thống hiển thị hai tổng thành phần: **tổng phải thu** và **tổng
   phải trả**, cùng cỡ với nhau và nhỏ hơn số dư ròng.
4. Hệ thống hiển thị phần **cần chú ý**: các khoản quá hạn (nếu có).
5. Người dùng chạm vào một phần bất kỳ để đi tới danh sách chi tiết tương ứng.

## 4. Alternative Flows

- **AF-01 — Sổ chỉ có một chiều** (tách ở bước 3). Người dùng chỉ cho vay, chưa
  bao giờ đi vay. Tổng phải trả bằng 0. Vẫn hiển thị cả hai tổng, không ẩn tổng
  bằng 0 — ẩn đi thì lần đầu nó xuất hiện người dùng sẽ tưởng là lỗi.
- **AF-02 — Số dư ròng bằng 0 nhưng sổ không trống** (tách ở bước 2). Hai chiều
  bù nhau vừa khít. Hệ thống phải nói rõ đây là **bù trừ**, không phải "sạch nợ"
  — hai khoản 5 triệu đối ứng rất khác với không nợ gì (BR-21).

## 5. Business Rules

- **BR-01** — Mọi con số là số nguyên đồng.
- **BR-04** — Không cộng hai đơn vị tiền khác nhau vào một tổng.
- **BR-19**, **BR-20** — Quá hạn thắng trạng thái khác, và so sánh theo ngày:
  khoản đến hạn hôm nay chưa phải quá hạn.
- **BR-21** — Số dư ròng là bù trừ **để hiển thị**, không phải tất toán.
- **BR-22** — Khoản đã tất toán không đóng góp vào tổng; khoản trả dư không trừ
  vào tổng.

## 6. Edge Cases

- **EC-01 — Sổ hoàn toàn trống**: không hiển thị "0 đ" như một con số thật. Đây là
  màn hình đầu tiên của người dùng mới — nó phải giải thích app làm gì trong một
  câu và đặt hành động đầu tiên ở giữa màn hình.
- **EC-02 — Số dư ròng bằng 0 do bù trừ**: phân biệt rõ với EC-01. Hai trạng thái
  này **không được dùng chung một câu chữ**: một cái là "chưa có gì", một cái là
  "có nợ hai chiều, đang bằng nhau".
- **EC-03 — Không có khoản nào quá hạn**: phần "cần chú ý" nói đó là tin tốt, hoặc
  không hiện. Không được hiện một danh sách rỗng kèm hình minh hoạ "chưa có dữ
  liệu" — đọc như mất dữ liệu.
- **EC-04 — Mọi khoản nợ đều đã tất toán**: cả ba con số bằng 0, nhưng sổ có lịch
  sử. Phải khác với EC-01 về câu chữ, và phải còn đường vào lịch sử.
- **EC-05 — Có khoản trả dư**: tổng phải thu **không** bị con số âm của khoản đó
  kéo xuống (BR-22). Đây là ranh giới hay bị làm sai nhất ở màn hình này.
- **EC-06 — Số tiền rất lớn**: con số nổi bật phải co lại hoặc cắt gọn thay vì
  tràn. Số dư hàng chục tỷ là hợp lệ.
- **EC-07 — Khoản không có hạn trả**: không bao giờ tính vào quá hạn, dù đã tồn
  tại rất lâu (BR-11).
- **EC-08 — Đổi ngày trong lúc app đang mở qua nửa đêm**: số khoản quá hạn phải
  đúng theo ngày hiện tại lúc đọc, không theo ngày lúc mở app.

## 7. Postconditions

- Đây là luồng **chỉ đọc**: không có gì trong sổ bị thay đổi.
- Sau mọi thao tác ghi nợ, trả nợ, sửa, xoá ở luồng khác, các con số ở đây phải
  phản ánh trạng thái mới ngay, không cần mở lại app.

## 8. Acceptance Criteria

- **AC-OVW-01-01**
  - **Given** sổ có 3.000.000 phải thu và 1.000.000 phải trả, đều còn nợ
  - **When** người dùng xem tổng quan
  - **Then** số dư ròng là 2.000.000 theo chiều phải thu, và hai tổng thành phần
    hiển thị đúng 3.000.000 và 1.000.000

- **AC-OVW-01-02**
  - **Given** sổ có 1.000.000 phải thu và 3.000.000 phải trả
  - **When** người dùng xem tổng quan
  - **Then** số dư ròng là 2.000.000 theo chiều **phải trả**, và chiều được nêu
    bằng chữ chứ không chỉ bằng màu

- **AC-OVW-01-03**
  - **Given** sổ hoàn toàn trống, chưa có đối tác nào
  - **When** người dùng mở app lần đầu
  - **Then** màn hình giải thích app dùng để làm gì và mời tạo khoản nợ đầu tiên,
    không hiển thị "0 đ" như một số dư thật

- **AC-OVW-01-04**
  - **Given** sổ có 5.000.000 phải thu và 5.000.000 phải trả
  - **When** người dùng xem tổng quan
  - **Then** số dư ròng là 0 **và** hệ thống nói rõ đó là bù trừ hai chiều, phân
    biệt được với sổ trống

- **AC-OVW-01-05**
  - **Given** một khoản *phải thu* gốc 1.000.000 đã trả 1.200.000 (trả dư), và
    một khoản *phải thu* khác còn 500.000
  - **When** người dùng xem tổng phải thu
  - **Then** tổng là 500.000, không phải 300.000

- **AC-OVW-01-06**
  - **Given** một khoản nợ có hạn trả đúng **hôm nay** và chưa trả
  - **When** người dùng xem phần cần chú ý
  - **Then** khoản đó **không** được tính là quá hạn

- **AC-OVW-01-07**
  - **Given** một khoản nợ có hạn trả **hôm qua** và chưa trả
  - **When** người dùng xem phần cần chú ý
  - **Then** khoản đó được tính là quá hạn

- **AC-OVW-01-08**
  - **Given** người dùng đang xem tổng quan
  - **When** người dùng ghi thêm một khoản *phải thu* 500.000 ở luồng khác rồi
    quay lại
  - **Then** số dư ròng và tổng phải thu đã tăng 500.000, không cần mở lại app

- **AC-OVW-01-09**
  - **Given** mọi khoản nợ trong sổ đều đã tất toán
  - **When** người dùng xem tổng quan
  - **Then** cả ba con số là 0, câu chữ khác với sổ trống, và vẫn có đường vào
    lịch sử

- **AC-OVW-01-10**
  - **Given** sổ có khoản nợ ở cả hai chiều
  - **When** người dùng chạm vào một tổng thành phần trên tổng quan
  - **Then** hệ thống đưa người dùng tới danh sách chỉ gồm các khoản thuộc chiều đó
  - *(⚠️ Cần cách lọc, tức `BF-OVW-03` ở v1.1. Đặt mã ở đây để Main Flow bước 5
    có chỗ trace về; **chưa** thuộc phạm vi v1.0.)*

## 9. Liên quan

- `BF-DEBT-01`, `BF-DEBT-02`, `BF-PAY-01` — **phụ thuộc**: mọi con số ở đây là
  dẫn xuất từ dữ liệu ba luồng đó tạo ra.
- `BF-OVW-02` — **mở rộng**: chạm vào một tổng ở đây dẫn xuống sổ theo đối tác.
- `BF-DEBT-03` — **mở rộng** (v1.1): phần "cần chú ý" là nơi cảnh báo hạn trả
  hiển thị; ở v1.0 nó chỉ đếm khoản quá hạn.
- `BF-OVW-03` — **mở rộng** (v1.1): tìm kiếm và lọc bắt đầu từ màn hình này.
