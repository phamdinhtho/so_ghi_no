# Nội dung Store Listing — CH Play

**Nguồn sự thật cho phần CHỮ của store listing.** Sửa ở đây trước, paste sang
Play Console sau — **không bao giờ** sửa thẳng Console rồi để file này lỗi
thời. Diff của các file trong thư mục này chính là lịch sử thay đổi listing,
và đó là thứ cần có khi Google hỏi tại sao listing đổi.

Phần **ẢNH** ở [../play-store-assets/](../play-store-assets/README.md).
Quy trình phát hành: [../release-checklist.md](../release-checklist.md).

## Một file cho mỗi version

| File | Nội dung | Trạng thái |
|---|---|---|
| [v1.0.0.md](v1.0.0.md) | Bản đầu tiên lên Play | 🔒 Đã upload `1.0.0+2` lên Closed testing 2026-08-29 |
| [v1.1.0.md](v1.1.0.md) | `BF-PAY-02` + sửa lỗi tràn dòng | 🔒 Đã upload `1.1.0+3` lên Closed testing 2026-09-07; chỉ có ô "Có gì mới" là mới |
| [v1.2.0.md](v1.2.0.md) | `BF-OVW-05` thu gọn thứ đã xong | 🔒 Đã upload `1.2.0+4` lên Closed testing 2026-09-15, chờ duyệt; chỉ có ô "Có gì mới" là mới |
| [v1.3.0.md](v1.3.0.md) | `BF-DEBT-05` xoá nhiều khoản đã xong | 🔒 Đã upload `1.3.0+5` lên Closed testing 2026-09-17; chỉ có ô "Có gì mới" là mới |
| [v1.4.0.md](v1.4.0.md) | `BF-DEBT-04` lát 1+2 — lãi suất | 🟢 Đã upload `1.4.0+6` lên Closed testing (Alpha) 2026-09-22; chỉ có ô "Có gì mới" là mới |
| [privacy-policy.md](privacy-policy.md) | Chính sách quyền riêng tư | 🟢 Đã deploy <https://so-ghi-no-lyart.vercel.app> 2026-08-29; file này là con trỏ tới [../privacy-site/index.html](../privacy-site/index.html) (nguồn sự thật duy nhất) |

**Khi phát hành version mới**: tạo file mới, đổi 🟢 sang nó, hạ file cũ xuống
🔒 — **giữ lại, đừng xoá**.

## Cấu hình ngôn ngữ trên Console

| | |
|---|---|
| Ngôn ngữ mặc định | **Tiếng Việt (vi-VN)** — chọn lúc tạo app, **không đổi được** |
| Ngôn ngữ bổ sung | **English (en-US)** |
| Đường dẫn sửa | **Grow users** → **Store presence** → **Main store listing** |

Dropdown chọn ngôn ngữ **chỉ hiện khi app đã có ≥2 ngôn ngữ**. Thêm qua
*Manage translations → Select languages → Add or remove languages*. Tab en-US
khi vừa tạo sẽ **trống hoàn toàn**, phải điền lại cả 3 ô chữ.

Mỗi ngôn ngữ có **App name riêng** (giới hạn 30 ký tự cho từng ngôn ngữ) và
bộ ảnh riêng — nhưng ngôn ngữ phụ kế thừa được ảnh của ngôn ngữ mặc định.

## Các ô có giới hạn — đếm bằng KÝ TỰ

| Ô | Giới hạn |
|---|---|
| App name | 30 |
| Short description | 80 |
| Full description | 4000 |
| Release notes ("Có gì mới") | 500 |

🔴 **`wc -c` đếm BYTE, không phải ký tự.** Tiếng Việt có dấu chiếm 2–3 byte
mỗi chữ, nên đếm bằng byte sẽ tưởng tên app dài 39/30 trong khi thật ra đúng
28/30. Đếm đúng:

```bash
node -e "console.log([...'Sổ Ghi Nợ: Cho vay, nhắc hạn'].length)"
```

## Nguyên tắc viết cho app này

1. **Nói thẳng "không thu thập gì" — đó là tính năng, không phải chú thích.**
   App offline-only, không tài khoản, không đồng bộ (`adr/0003-offline-only.md`).
   Với một app quản lý tiền và tên người quen, đây là điểm bán mạnh nhất.
2. **Kèm theo là nói thẳng cái giá của nó**: mất máy là mất sổ, trừ khi tự
   xuất file. Đây là `BR-24`, app đã nói câu đó với người dùng ngay trong màn
   Cài đặt — listing mà giấu đi thì listing đang hứa một thứ app không hứa.
3. **Chỉ mô tả tính năng đã ship.** Đối chiếu
   [../feature-status.md](../feature-status.md) trước khi viết, đừng lấy từ
   [../roadmap_version.md](../roadmap_version.md) — roadmap là dự định.
4. **Không hứa gì về chiều nợ bằng màu.** Ảnh chụp có xanh/đỏ, nhưng chữ mô tả
   phải tự đứng được (cùng lý do `MoneyText` luôn kèm dấu và nhãn).
