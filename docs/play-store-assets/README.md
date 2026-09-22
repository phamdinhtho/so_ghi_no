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
    phone/                        ← 1080×2400, chụp trên AVD Pixel 7
    tablet/                       ← 1440×2560, chụp trên AVD Pixel Tablet
    icon-512.png                  ← sinh bằng tool/generate_store_assets.dart
    feature-graphic-1024x500.png  ← sinh bằng tool/generate_store_assets.dart
```

## Bộ ảnh theo version

| Version | Trạng thái | Ngày | Ghi chú |
|---|---|---|---|
| [`v1.0.0/`](v1.0.0/) | ✅ **Đủ để upload** | 2026-08-29 | Icon + feature graphic + 6 ảnh [`phone/`](v1.0.0/phone/) + 6 ảnh [`tablet/`](v1.0.0/tablet/). 🔴 **Icon 512 + feature graphic được vẽ lại 2026-09-21** (quyển sổ + $ + bút, nền xanh lá) — bản đang chạy trên Play Console vẫn là bản cũ (hai mũi tên, indigo) **cho đến khi upload lại**. Ảnh chụp `phone/` `tablet/` chưa chụp lại nên vẫn hiện icon cũ nếu có chỗ nào lộ ra |
| `v1.1.0/` | ✅ **Đã phát hành** (chỉ có `.aab`) | build 2026-09-05 · lên track 2026-09-07 | `so_ghi_no-1.1.0+3.aab` (gitignore). **Không có ảnh mới** — listing v1.1.0 giữ nguyên icon/graphic/screenshot của v1.0.0 (chỉ đổi "Có gì mới"), nên không tạo bộ ảnh thứ hai để rồi lệch |
| `v1.2.0/` | ✅ **Đã upload**, chờ duyệt (chỉ có `.aab`) | build + upload 2026-09-15 | `so_ghi_no-1.2.0+4.aab` (gitignore). Không có ảnh mới — `BF-OVW-05` không đổi listing, chỉ đổi "Có gì mới" |
| [`v1.4.0/`](v1.4.0/) | 🟡 **Ảnh phone đã chụp, CHƯA upload** | 2026-09-21 | Icon + feature graphic + 8 ảnh [`phone/`](v1.4.0/phone/), **không có `tablet/`** (chủ dự án bỏ qua). Tên `v1.4.0` là **theo roadmap** — `pubspec.yaml` vẫn `1.3.0+5`, chưa bump, chưa có `.aab`. 🔴 **Có ảnh khoản nợ có lãi** → không upload trước khi rà xong khai báo Play + pháp chế (ADR-0004 hàng 4) |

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

## ✅ `v1.0.0/tablet/` — 6 ảnh tablet, dùng được

Chụp 2026-08-29 trên AVD `Pixel_Tablet` (Android 15), **1440×2560 portrait**,
bản release `com.soghino.so_ghi_no`.

🔴 **1440×2560, KHÔNG phải 1600×2560.** Đây là chỗ tài liệu này từng ghi sai.
Độ phân giải mặc định của Pixel Tablet là 2560×1600 — tỉ lệ **16:10**, xoay dọc
ra 5:8, mà Play Console chỉ nhận **16:9 hoặc 9:16**. Ảnh chụp thẳng từ máy sẽ bị
từ chối. Phải ép display trước khi chụp:

```bash
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
"$ADB" -s emulator-5554 shell wm size 1440x2560     # 9:16 chuẩn
"$ADB" -s emulator-5554 shell wm density 420        # ≈549×975 dp
# accelerometer_rotation phải tắt TRƯỚC, nếu không máy tự quay lại ngang
"$ADB" -s emulator-5554 shell settings put system accelerometer_rotation 0
"$ADB" -s emulator-5554 shell settings put system user_rotation 0
```

📌 `wm size` đặt lại chiều **tự nhiên** của màn. Sau lệnh đó `user_rotation 0`
mới là dọc — trước đó thì `0` là ngang. Đây là lý do dễ mất 10 phút nhất.

Một bộ này nộp được cho **cả ô 7" lẫn ô 10"**: mọi cạnh nằm trong 320–3840 (7")
và 1080–7680 (10").

| File | Màn | Cho thấy điều gì |
|---|---|---|
| `01-tong-quan-light.png` | Tổng quan | Hero +9.900.000 đ, tách phải thu / phải trả, 2 khoản quá hạn + 2 sắp tới hạn |
| `02-so-no-light.png` | Sổ nợ | 7 đối tác, chip lọc, cả hai chiều nợ, một dòng "sạch nợ" |
| `03-so-doi-tac-light.png` | Sổ một đối tác | 2 khoản quá hạn kèm số ngày |
| `04-chi-tiet-khoan-no-light.png` | Chi tiết khoản nợ | **Trả một phần**: gốc / đã trả / còn lại + 2 lần trả + badge quá hạn |
| `05-phieu-nhac-no-light.png` | Phiếu nhắc nợ | **Có mã QR** — đúng thứ ảnh nháp `04` còn thiếu |
| `06-cai-dat-light.png` | Cài đặt | Tài khoản nhận tiền + QR "quét thử một lần" |

⚠️ **Còn thiếu ảnh dark mode.** Chưa chụp được vì một phiên khác đang chạy
`flutter run` lên cùng `emulator-5554` và ghi đè dữ liệu giữa chừng.

### Dựng lại dữ liệu demo

Dữ liệu trong 6 ảnh trên sinh bằng [`demo-data.gen.js`](demo-data.gen.js) —
7 đối tác, 9 khoản nợ, 4 lần trả, phủ đủ 5 trạng thái (chưa trả / trả một phần /
tất toán / quá hạn / sắp tới hạn) và **cả hai chiều nợ**. Tên người là tên bịa.

```bash
node docs/play-store-assets/demo-data.gen.js > demo.json
"$ADB" -s emulator-5554 push demo.json /sdcard/Download/demo.json
# rồi trong app: Cài đặt → Nhập sổ từ file → chọn file
```

📌 Từ v1.4.0 script tính mọi ngày **tương đối** theo một mốc "hôm nay" truyền vào
(`node demo-data.gen.js 2026-09-21 > demo.json`, mặc định 2026-09-21) — chạy với
ngày của chính máy ảo là mọi trạng thái (quá hạn 9 và 24 ngày, sắp tới hạn, tất
toán, trả một phần) tự đúng. Bản cũ ghi ngày tuyệt đối nên mỗi lần chụp lại lại
phải sửa tay. File ra là `format` 2 (có 2 khoản **có lãi**, cố ý ≤ 20%/năm để ảnh
không có cảnh báo vượt trần).

📌 Dùng chính đường nhập/xuất của app chứ không ghi thẳng vào sqflite: schema
luôn đúng, và `BackupRepository.restore` chạy trong **một transaction**.
Bơm DB bằng tay chỉ làm được khi máy cài bản **debug** (`run-as`); bản release
thì `adb root` bị chặn.

## ✅ `v1.0.0/phone/` — 6 ảnh điện thoại, dùng được

Chụp 2026-08-29 trên AVD **Pixel 7** (`emulator-5556`, `sdk_gphone16k_x86_64`),
**1080×2400 gốc máy, density 420, không override**.

| File | Màn | Cho thấy điều gì |
|---|---|---|
| `01-tong-quan-light.png` | Tổng quan | Hero +9.900.000 đ, tách phải thu / phải trả, 2 quá hạn + 2 sắp tới hạn |
| `02-so-no-light.png` | Sổ nợ | 7 đối tác, cả hai chiều, một người `sạch nợ`, đủ chip lọc |
| `03-so-doi-tac-light.png` | Sổ của một đối tác | 2 khoản cùng người, cả hai quá hạn với số ngày khác nhau |
| `04-chi-tiet-khoan-no-light.png` | Chi tiết khoản nợ | Gốc / đã trả / còn lại, badge quá hạn, lịch sử 2 lần trả |
| `05-phieu-nhac-no-light.png` | Phiếu nhắc nợ | **Mã QR chuyển khoản thật** + tên ngân hàng + nội dung — thứ khác biệt nhất của app |
| `06-so-no-dark.png` | Sổ nợ, chế độ tối | Cho thấy app có dark mode |

### 🟡 Tỉ lệ 9:20 — quyết định có chủ ý, chưa được Console xác nhận

Ảnh giữ nguyên **1080×2400 (9:20)**, tức **không** ép về 9:16 như bộ `tablet/`.
Chốt bởi chủ dự án 2026-08-29 sau khi so hai bản:

| | 9:20 (đang dùng) | 9:16 ép bằng `wm size 1080x1920` |
|---|---|---|
| Danh sách Sổ nợ | đủ **7 đối tác**, gọn | chỉ ~5,5 dòng, **dòng cuối bị cắt ngang** |
| FAB | nằm ở vùng trống | **đè lên số tiền** của một dòng |

Lý do tin là 9:20 vẫn được nhận: lỗi Console **đã xác nhận** ở ô tablet là
**16:10** — tỉ lệ **RỘNG hơn** 9:16. Còn 9:20 **CAO hơn** 9:16, tức lệch theo
hướng ngược lại, và gần như mọi ảnh store của app Android hiện nay đều cỡ
9:19.5–9:21.

⚠️ **Vẫn là suy luận, không phải bằng chứng.** Nếu Console từ chối ô screenshot
điện thoại: chụp lại ở **1080×1920** bằng đúng cách của mục `tablet/`
(`wm size` + `wm density`, nhớ `wm size reset` sau khi xong), rồi **ghi kết quả
thật vào đây** để lần sau khỏi phải đoán lại.
## 🟡 `v1.4.0/phone/` — 8 ảnh điện thoại, CHƯA upload

Chụp 2026-09-21 trên AVD `sdk_gphone16k_x86_64` (**1080×2400 gốc, density 420, không
override**), bản debug, dữ liệu demo từ [`demo-data.gen.js`](demo-data.gen.js) nhập qua
*Cài đặt → Nhập sổ từ file*. Thanh trạng thái chuẩn hoá bằng chế độ demo của SystemUI
(9:41, pin đầy, không biểu tượng thông báo, ẩn chỉ báo di động — xem "Cách chụp lại").

| File | Màn | Cho thấy điều gì |
|---|---|---|
| `01-tong-quan-light.png` | Tổng quan | +15.634.000 đ, phải thu 33.734.000 / phải trả 18.100.000, 2 quá hạn + 2 sắp tới hạn |
| `02-so-no-light.png` | Sổ nợ | 6 đối tác + "Đã sạch nợ · 1 người", cả hai chiều |
| `03-so-doi-tac-light.png` | Sổ một đối tác | 2 khoản cùng người, quá hạn 24 và 9 ngày |
| `04-chi-tiet-khoan-no-light.png` | Chi tiết khoản nợ | Trả một phần: gốc 12.000.000 / đã trả 5.500.000 / còn lại 6.500.000, quá hạn 9 ngày |
| `05-phieu-nhac-no-light.png` | Phiếu nhắc nợ | Mã QR chuyển khoản thật (tài khoản demo) |
| `06-so-no-dark.png` | Sổ nợ, chế độ tối | Có dark mode |
| `07-chi-tiet-co-lai-light.png` | Chi tiết khoản **có lãi** (mới) | 1,5%/tháng · 12 tháng: gốc còn lại 15.600.000 + lãi tích luỹ 234.000 = tất toán hôm nay 15.834.000 |
| `08-form-lai-suat-light.png` | Form ghi nợ, thẻ **Lãi suất** (mới) | Kỳ hạn, cách tính, xem trước 150.000 / 1.800.000 / 11.800.000 (đồng nguyên), nút Tuỳ chọn nâng cao |

Số ở `07` tính tay được: 20.000.000 × 1,5% × 2 tháng = 600.000 lãi, trả 5.000.000 thì
600.000 vào lãi trước, 4.400.000 xuống gốc → 15.600.000; tháng thứ ba 15.600.000 × 1,5% =
234.000.

- **Không có `tablet/`** — chủ dự án bỏ qua bộ tablet lần này. Ô tablet trên Console giữ
  nguyên bộ [`v1.0.0/tablet/`](v1.0.0/tablet/) (chưa hiện tính năng lãi).
- Ảnh là PNG RGBA thô từ `screencap` (colour type 6), **giống bộ `v1.0.0/`** đã dùng được;
  chỉ icon + feature graphic mới phải không có alpha (đã kiểm: colour type 2).
- Icon + feature graphic là bản **vẽ lại 2026-09-21** (quyển sổ + $ + bút), copy từ
  `v1.0.0/` — chưa upload lên Console.
- `03` có tiêu đề bị cắt "Trần Quốc …" (thanh tiêu đề chật khi tên dài) — hành vi thật của
  app, cùng dữ liệu demo với bộ cũ. Muốn gọn hơn thì đổi tên demo ngắn lại rồi chụp lại.

## Cách chụp lại

```bash
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
"$ADB" -s emulator-5554 exec-out screencap -p > screenshot-1.png
```

Chuẩn bị trước khi chụp: nhập dữ liệu demo đủ dày, và chụp **cả hai theme**
(sáng cho ảnh chính, một ảnh tối để cho thấy app có dark mode).

Thanh trạng thái sạch (đúng 9:41, pin đầy, không thông báo) — chế độ demo của SystemUI:

```bash
"$ADB" shell settings put global sysui_demo_allowed 1
for c in "-e command enter" "-e command clock -e hhmm 0941" \
         "-e command battery -e level 100 -e plugged false" \
         "-e command network -e wifi show -e level 4 -e fully true" \
         "-e command network -e mobile hide" \
         "-e command notifications -e visible false"; do
  "$ADB" shell am broadcast -a com.android.systemui.demo $c
done
# xong việc: ... -e command exit
```

📌 Trên Git Bash, `adb push file /sdcard/...` bị đổi thành đường dẫn Windows
(`C:/Program Files/Git/sdcard/...`) — đặt `MSYS_NO_PATHCONV=1` trước lệnh. Trình chọn file
của Android không liệt kê file vừa `push` ở *Recent*: vào ☰ → *Downloads*.

📌 Một ô nhập còn focus sẽ hiện viền ở mép ảnh khi cuộn: chuyển focus sang ô khác nằm
ngoài khung hình (rồi ẩn bàn phím bằng nút Back) trước khi chụp.

⚠️ Dữ liệu demo là tên người — **đừng dùng tên thật của người quen**. Ảnh store
là công khai vĩnh viễn.

## Yêu cầu kỹ thuật của Play Console

| Ảnh | Kích thước | Ghi chú |
|---|---|---|
| Icon | 512×512 px | 🔴 **Không được có alpha channel.** PNG có alpha làm Console báo lỗi mơ hồ *"một số ngôn ngữ gặp lỗi"* — `so_cham_cong` mất thời gian vì đúng lỗi này. ✅ Tool ở đây ghi thẳng colour type 2 nên không thể tái diễn. Khác với launcher icon trong `android/app/src/main/res/` |
| Feature graphic | 1024×500 px | Cũng không alpha — cùng tool, cùng đảm bảo |
| Screenshot điện thoại | tối thiểu 2, nên 4–8 | Xem cảnh báo tỉ lệ ở trên |
| Screenshot tablet | 7" + 10", **bắt buộc** | Console đánh dấu `*` cho cả hai ô — không bỏ qua được. Tỉ lệ phải **16:9 hoặc 9:16**, và cạnh phải nằm trong 320–3840 px (7") / 1080–7680 px (10"). |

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
