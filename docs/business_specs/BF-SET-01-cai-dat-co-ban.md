# BF-SET-01 — Cài đặt cơ bản

> **Version**: v1.0 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — cài đặt

## 1. Business Goal

Hai thứ người dùng thực sự cần điều chỉnh ở v1.0: **giao diện sáng/tối** và **ký
hiệu đơn vị tiền**. Ngoài ra, đây là nơi đặt các thông tin mà người dùng cần
biết về app — quan trọng nhất là *dữ liệu của bạn nằm trên máy này và chỉ ở đây*.

Điều cuối cùng đó không phải chuyện làm màu: người dùng phải hiểu **mất máy là
mất sổ** trước khi họ ghi 200 khoản nợ vào đây, không phải sau (BR-24).

## 2. Preconditions

- Không có.

## 3. Main Flow

1. Người dùng mở cài đặt.
2. Hệ thống hiển thị các nhóm cài đặt: giao diện, đơn vị tiền, thông tin về app.
3. Người dùng đổi một cài đặt.
4. Hệ thống áp dụng **ngay**, không cần bấm lưu và không cần mở lại app.
5. Cài đặt được giữ lại sau khi tắt app.

## 4. Alternative Flows

- **AF-01 — Theo hệ thống** (tách ở bước 3). Giao diện có ba lựa chọn: sáng, tối,
  và **theo hệ thống** — mặc định là theo hệ thống.

## 5. Business Rules

- **BR-04** — Đổi đơn vị tiền chỉ đổi **nhãn hiển thị**. Nó **không** quy đổi bất
  kỳ con số nào đã lưu và không cho phép trộn hai đơn vị trong một sổ.
- **BR-23** — Dữ liệu không rời khỏi máy; cài đặt cũng vậy.
- **BR-24** — Người dùng cần được cho biết mất máy là mất sổ.

## 6. Edge Cases

- **EC-01 — Đổi đơn vị tiền khi sổ đã có dữ liệu**: hệ thống **không** quy đổi tỷ
  giá và phải nói rõ điều đó. Người dùng đổi từ `đ` sang `$` sẽ thấy `1.000.000 $`
  chứ không phải khoảng 40 `$` — nếu không nói trước, đây là cách nhanh nhất để
  người dùng mất niềm tin vào mọi con số trong app.
- **EC-02 — Hệ thống đổi giữa sáng/tối trong lúc app đang mở**, với cài đặt "theo
  hệ thống": app đổi theo ngay, không cần mở lại.
- **EC-03 — Cài đặt được ghi bởi một bản app mới hơn**: bản cũ đọc không hiểu thì
  dùng giá trị mặc định, không hỏng. Không được để một giá trị lạ làm app không
  mở được.
- **EC-04 — Cỡ chữ hệ thống rất lớn**: mọi hàng cài đặt vẫn đọc được, nhãn không
  bị cắt mất chữ.

## 7. Postconditions

- Cài đặt mới có hiệu lực ngay trên toàn app và còn nguyên sau khi tắt/mở lại.
- **Không** có dữ liệu nghiệp vụ nào (đối tác, khoản nợ, lần trả) bị thay đổi bởi
  bất kỳ cài đặt nào ở đây. Đây là ranh giới quan trọng: cài đặt không được là
  đường vòng để sửa dữ liệu.

## 8. Acceptance Criteria

- **AC-SET-01-01**
  - **Given** người dùng đang ở cài đặt
  - **When** đổi giao diện sang tối
  - **Then** app chuyển sang giao diện tối ngay, không cần mở lại

- **AC-SET-01-02**
  - **Given** người dùng đã chọn giao diện tối
  - **When** tắt app và mở lại
  - **Then** app vẫn ở giao diện tối

- **AC-SET-01-03**
  - **Given** cài đặt giao diện đang là "theo hệ thống"
  - **When** hệ điều hành chuyển từ sáng sang tối
  - **Then** app chuyển theo mà không cần mở lại

- **AC-SET-01-04**
  - **Given** sổ có một khoản nợ 1.000.000 và đơn vị tiền đang là `đ`
  - **When** người dùng đổi đơn vị tiền sang một đơn vị khác
  - **Then** con số vẫn là 1.000.000 với ký hiệu mới, **không** bị quy đổi tỷ
    giá, và hệ thống đã nói rõ điều này trước khi đổi

- **AC-SET-01-05**
  - **Given** người dùng mở cài đặt lần đầu
  - **When** xem phần thông tin về app
  - **Then** có nói rõ dữ liệu chỉ nằm trên máy này và mất máy là mất dữ liệu

- **AC-SET-01-06**
  - **Given** người dùng đổi bất kỳ cài đặt nào ở đây
  - **When** xem lại tổng quan số dư
  - **Then** mọi con số nghiệp vụ không đổi

- **AC-SET-01-07**
  - **Given** bảng cài đặt chứa một mã đơn vị tiền mà bản app hiện tại không nhận ra
  - **When** người dùng mở app
  - **Then** app vẫn mở bình thường và mọi số tiền hiển thị bằng ký hiệu mặc
    định — **không** có số tiền nào biến mất

- **AC-SET-01-08**
  - **Given** cỡ chữ hệ thống được đặt rất lớn
  - **When** người dùng mở cài đặt
  - **Then** mọi hàng cài đặt vẫn đọc được và nhãn không bị cắt mất chữ

## 9. Liên quan

- `BF-OVW-01`, `BF-OVW-02` — **bị ảnh hưởng**: ký hiệu đơn vị tiền dùng ở mọi chỗ
  hiển thị số tiền.
- `BF-EXP-01` — **liên quan** (v1.2): lời cảnh báo "mất máy là mất sổ" ở đây chỉ
  có giá trị khi người dùng có đường sao lưu thật. Cho tới lúc đó nó là một lời
  cảnh báo không có giải pháp — chấp nhận ở v1.0, nhưng là lý do BF-EXP-01 không
  được lùi mãi.
- `BF-SET-02` — **mở rộng** (v1.3): khoá ứng dụng sẽ nằm cùng nhóm cài đặt này.
