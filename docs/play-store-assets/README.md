# Ảnh Store Listing — CH Play

**Nguồn sự thật cho phần ẢNH của store listing.** Phần CHỮ (tên app, mô tả,
vi-VN + en-US) ở [../play-store-listing/README.md](../play-store-listing/README.md),
không lặp lại ở đây.

## Cách tổ chức

Mỗi lần **thay ảnh trên Console** thì tạo thư mục `v<versionName>/` mới, copy
**toàn bộ** bộ ảnh (kể cả ảnh không đổi) vào đó, rồi sửa ảnh cần sửa. Không
sửa đè lên thư mục cũ — thư mục cũ là bản lưu trữ, cần khi Google hỏi tại sao
listing đổi.

Đặt tên theo `versionName` đầy đủ (`v1.0.0`), **không** theo major — ảnh chụp
đổi theo UI, mà UI đổi cả ở bản PATCH (đợt redesign `7a278c9` không thêm tính
năng nào nhưng làm mọi ảnh cũ lỗi thời).

```
docs/play-store-assets/
  README.md                ← file này
  v1.0.0/
    candidates/            ← ảnh dev, CHƯA dùng được (xem dưới)
    icon-512.png                  ← sinh bằng tool/generate_store_assets.dart
    feature-graphic-1024x500.png  ← sinh bằng tool/generate_store_assets.dart
```

## Bộ ảnh theo version

| Version | Trạng thái | Ngày | Ghi chú |
|---|---|---|---|
| [`v1.0.0/`](v1.0.0/) | 🟡 Có icon + feature graphic; **thiếu screenshot** | 2026-08-29 | Hai ảnh bắt buộc đã sinh bằng `tool/generate_store_assets.dart`; screenshot vẫn là ảnh nháp trong `candidates/` |

### Đã có

| File | Kích thước | Sinh bằng |
|---|---|---|
| `v1.0.0/icon-512.png` | 512×512, 6 KB | `flutter test tool/generate_store_assets.dart` |
| `v1.0.0/feature-graphic-1024x500.png` | 1024×500, 124 KB | cùng lệnh trên |

🔴 **Không sửa tay hai file này.** Chúng được vẽ bằng code, cùng nguyên tắc với
launcher icon (`tool/generate_app_icon.dart`). Muốn đổi thì sửa tool rồi chạy
lại — sửa PNG bằng tay là làm mất khả năng tái tạo, và lần sau sẽ không ai biết
ảnh đang chạy trên store được tạo ra thế nào.

**Cả hai đã là PNG colour type 2 (truecolour, KHÔNG có alpha channel)** — đúng
thứ Play Console cần, và tool tự ghi PNG ở dạng đó chứ không nhờ
`toByteData(png)` của Flutter (luôn ra RGBA). Kiểm lại bất cứ lúc nào:

```bash
node -e "const b=require('fs').readFileSync('docs/play-store-assets/v1.0.0/icon-512.png'); console.log('colourType', b[25], '— phải là 2')"
```

## 🟡 `v1.0.0/candidates/` — ảnh nháp, đừng upload

6 ảnh chụp từ emulator trong lúc kiểm tra đợt redesign 2026-08-29
(`emulator-5554`, 1080×2400). Dùng để **đối chiếu giao diện**, chưa dùng được
cho store vì hai lý do:

1. **Dữ liệu quá nghèo.** Sổ chỉ có 2 đối tác (`Chị Tư`, `Chú Năm`) và 2 khoản
   nợ. Ảnh store nên cho thấy app lúc **đang được dùng thật**: 6–8 đối tác,
   nhiều trạng thái khác nhau (chưa trả / trả một phần / đã tất toán / quá hạn
   / sắp tới hạn) để badge và màu có gì để thể hiện.
2. **Tỉ lệ khung hình cần kiểm tra.** 1080×2400 là **9:20**, cao hơn 9:16.
   Play Console nêu yêu cầu tỉ lệ cho screenshot điện thoại — **thử upload một
   ảnh trước**; nếu bị từ chối thì chụp lại trên emulator 1080×1920, hoặc chèn
   nền cho đủ 1080×1920. Ghi kết quả thật vào đây khi biết, đừng để phải thử
   lại lần sau.

| File | Màn | Build |
|---|---|---|
| `01-tong-quan-light.png` | Tổng quan, sáng | trước khi đổi chip |
| `02-so-no-light.png` | Sổ nợ + chip lọc dạng viên, sáng | bản cuối |
| `03-chi-tiet-khoan-no-light.png` | Chi tiết khoản nợ + badge quá hạn | bản cuối |
| `04-phieu-nhac-no-light.png` | Phiếu nhắc nợ (chưa khai tài khoản → chưa có QR) | bản cuối |
| `05-cai-dat-light.png` | Cài đặt, các nhóm trong thẻ | bản cuối |
| `06-tong-quan-dark.png` | Tổng quan, tối | bản cuối |

📌 `04` chụp lúc **chưa khai tài khoản nhận tiền** nên phiếu **không có mã
QR** — mà QR chính là thứ đáng khoe nhất của màn đó. Khai một tài khoản demo
trong Cài đặt rồi chụp lại.

## Cách chụp lại

```bash
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
"$ADB" -s emulator-5554 exec-out screencap -p > screenshot-1.png
```

Chuẩn bị trước khi chụp: nhập dữ liệu demo đủ dày, và chụp **cả hai theme**
(sáng cho ảnh chính, một ảnh tối để cho thấy app có dark mode).

⚠️ Dữ liệu demo là tên người — **đừng dùng tên thật của người quen**. Ảnh store
là công khai vĩnh viễn.

## Yêu cầu kỹ thuật của Play Console

| Ảnh | Kích thước | Ghi chú |
|---|---|---|
| Icon | 512×512 px | 🔴 **Không được có alpha channel.** PNG có alpha làm Console báo lỗi mơ hồ *"một số ngôn ngữ gặp lỗi"* — `so_cham_cong` mất thời gian vì đúng lỗi này. ✅ Tool ở đây ghi thẳng colour type 2 nên không thể tái diễn. Khác với launcher icon trong `android/app/src/main/res/` |
| Feature graphic | 1024×500 px | Cũng không alpha — cùng tool, cùng đảm bảo |
| Screenshot điện thoại | tối thiểu 2, nên 4–8 | Xem cảnh báo tỉ lệ ở trên |
| Screenshot tablet | 7" + 10" | Chỉ cần nếu khai hỗ trợ tablet. Một bộ Pixel Tablet 1600×2560 portrait dùng chung được cho cả hai ô |

## Lưu trữ file `.aab`

Thư mục `v<versionName>/` cũng là chỗ để bản `.aab` đã upload.

**Đặt tên: `so_ghi_no-<versionName>+<versionCode>.aab`** — ví dụ
`so_ghi_no-1.0.0+2.aab`. Bắt buộc có `versionCode` vì:

- `versionName` **được phép lặp**, `versionCode` thì không — nó mới là danh
  tính thật của một lần upload;
- `versionCode` **không grep ra được từ file**: nó là thuộc tính **số** trong
  binary manifest, không phải chuỗi (`versionName` thì grep được vì nằm trong
  string pool UTF-8). Đặt sai tên là mất luôn thông tin đó.

Bản ghi có thẩm quyền vẫn là bảng changelog trong
[../versioning.md](../versioning.md).

⚠️ **Đổi tên file thì an toàn, sửa nội dung thì không.** Play không quan tâm
tên file — danh tính bundle nằm ở `applicationId` + `versionCode` + chữ ký.
Nhưng giải nén rồi nén lại (hay bất kỳ thao tác sửa byte nào) sẽ **phá chữ ký**
và Console từ chối.

📌 `.aab`/`.apk` đã được `.gitignore` (thêm 2026-08-29) — mỗi bản hàng chục MB,
và commit rồi thì không xoá khỏi git history được nếu không viết lại history.
Play Console cũng giữ mọi bundle từng upload (**Release → App bundle
explorer**), nên bản copy ở đây chỉ là *tiện khi offline*, không phải bản duy
nhất.
