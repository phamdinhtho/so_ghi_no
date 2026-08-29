# Build APK để cài trực tiếp lên máy (sideload)

Cho việc dùng riêng, **không** qua Google Play. Quy trình lên Play ở
[release-checklist.md](release-checklist.md).

> 🔴 **Cập nhật 2026-08-29.** File này từng nói app *"không cần keystore thật"*
> — đúng khi chỉ sideload, sai từ lúc quyết định lên Play. Đã xử lý: keystore
> thật đã tạo và wire xong, `applicationId` đã đổi sang `com.soghino.so_ghi_no`.
>
> Hệ quả cho **APK phát tay trước ngày đó**: chúng vừa khác chữ ký vừa khác
> package, nên không nâng cấp lên bản mới được bằng bất kỳ cách nào. Đường đi
> duy nhất là xuất sổ ra file rồi nhập lại — xem mục *Hai thay đổi 2026-08-29*
> ở dưới.

## Lệnh

```bash
flutter build apk --release --split-per-abi
```

Ra 3 file ở `build/app/outputs/flutter-apk/`. Chọn **một**:

| File | Kích thước | Dùng cho |
|---|---|---|
| `app-arm64-v8a-release.apk` | ~19 MB | **hầu hết điện thoại hiện nay** — chọn cái này |
| `app-armeabi-v7a-release.apk` | ~17 MB | máy cũ, CPU 32-bit |
| `app-x86_64-release.apk` | ~20 MB | emulator, gần như không có điện thoại nào |

Không dùng `flutter build apk` (không `--split-per-abi`): nó gộp cả 3 kiến trúc
vào một file 55 MB, tức máy nào cũng phải tải phần code của hai kiến trúc nó
không bao giờ chạy.

Cài: copy sang máy rồi bật *"Cài ứng dụng không rõ nguồn"*, hoặc
`adb install <đường dẫn>`.

## Chạy thử bản release trước khi đưa cho ai

```bash
flutter build apk --release --split-per-abi
adb install -r build/app/outputs/flutter-apk/app-x86_64-release.apk   # emulator
adb logcat -c && adb shell am start -n com.soghino.so_ghi_no/.MainActivity
adb logcat -d | grep -iE "FATAL|AndroidRuntime|Exception"
```

Đừng bỏ bước này. Release dùng AOT và **tắt hết `assert`**, nên có những thứ chỉ
vỡ ở release: icon bị tree-shake mất, một `assert` đang âm thầm giữ invariant,
một code path chỉ chạy khi không có debugger.

## Kiểm APK đã build (không chỉ đọc source)

```bash
AAPT="$ANDROID_HOME/build-tools/<version>/aapt2"
$AAPT dump badging app-arm64-v8a-release.apk | grep -E "label|uses-permission"
```

Với app này kết quả đúng phải là **đúng ba dòng này và không hơn** (cập nhật
2026-08-24, khi `BF-RMD-01` land):

```
uses-permission: name='android.permission.POST_NOTIFICATIONS'
uses-permission: name='android.permission.VIBRATE'
uses-permission: name='com.soghino.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
application-label:'Sổ Ghi Nợ'
```

Từng dòng, và vì sao nó được phép ở đó:

| Quyền | Ai thêm | Vì sao chấp nhận |
|---|---|---|
| `POST_NOTIFICATIONS` | **tôi khai** trong manifest | `BF-RMD-01`. Xin đúng một lần, lúc người dùng bật công tắc. Từ chối thì tính năng tắt và không hỏi lại (`BR-41`) |
| `VIBRATE` | **`flutter_local_notifications` tự thêm** | Quyền *normal*: cấp lúc cài, **không** hộp thoại, không chạm dữ liệu nào. Rung khi có thông báo là hành vi đúng, nên giữ |
| `...DYNAMIC_RECEIVER_NOT_EXPORTED` | AndroidX tự thêm | Self-permission cho broadcast receiver nội bộ, không phải quyền người dùng |

⚠️ **`VIBRATE` chính là lý do mục này tồn tại.** Nó xuất hiện mà không ai viết
dòng nào — một dependency tự thêm quyền vào manifest, và việc merge diễn ra **lúc
build**, không lúc review diff. Lần này nó vô hại; lần sau có thể không.

Hai thứ phải **KHÔNG** có, và cả hai đều là quyết định có chủ ý:

- **`android.permission.INTERNET`** — [adr/0003-offline-only.md](adr/0003-offline-only.md).
  Cả `share_plus`, `file_picker`, `qr_flutter`, `pdf` đều không cần nó.
- **`android.permission.SCHEDULE_EXACT_ALARM`** — thông báo dùng chế độ hẹn *gần
  đúng*, nên lệch được vài phút. Quyền kia bị Google Play hạn chế cho báo thức,
  hẹn giờ và lịch; một lời nhắc nợ không thuộc nhóm đó.

### Và kiểm luôn cờ backup — danh sách quyền KHÔNG đủ

```bash
$AAPT dump xmltree app-arm64-v8a-release.apk --file AndroidManifest.xml | grep -i backup
adb shell dumpsys package com.soghino.so_ghi_no | grep -i "flags=["
```

Phải thấy `allowBackup=false`, và trong flags của hệ thống **không** có
`ALLOW_BACKUP`.

Vì sao phải kiểm riêng: Android Auto Backup **bật mặc định** và đẩy dữ liệu app
lên Google Drive **mà không cần app xin quyền nào**. App này từng làm đúng điều
đó cho tới 2026-08-22 trong khi màn Cài đặt nói "không gửi đi đâu". Một danh
sách quyền sạch không chứng minh được lời hứa về quyền riêng tư.

Đây là cách **chứng minh** [adr/0003-offline-only.md](adr/0003-offline-only.md)
bằng artifact chứ không bằng lời: app không chỉ *chọn* không gọi mạng, nó **không
thể** gọi. Nếu một ngày `INTERNET` xuất hiện ở đây thì có thứ gì đã kéo một
dependency mạng vào — kiểm trước khi phát hành.

## Chữ ký: từ 2026-08-29 là keystore thật, KHÔNG còn debug key

Bốn mục ở đây trước kia mô tả một thế giới không còn tồn tại — chúng nói app
đang ký bằng debug key và `BF-EXP-01` chưa có. Cả hai đều đã sai. Thay bằng:

```kotlin
// android/app/build.gradle.kts — rút gọn
signingConfigs { create("release") { /* đọc từ android/key.properties */ } }
buildTypes { release { signingConfig = signingConfigs.getByName("release") } }
```

- Keystore: `android/upload-keystore.jks`, `CN=So Ghi No`, hạn ≈2053.
- `android/key.properties` chứa mật khẩu, **đã gitignore**, không commit.
- **Build release thiếu `key.properties` sẽ fail** — không có fallback về debug
  key. Debug build (`flutter run`) vẫn chạy bình thường không cần file đó.
- Chi tiết + lý do: [release-checklist.md](release-checklist.md) § A2.

Kiểm nhanh một bản build bất kỳ:

```bash
jarsigner -verify -certs <file.apk hoặc .aab> | grep -E "jar verified|CN="
```

Phải ra `CN=So Ghi No`. **Ra `CN=Android Debug` là còn sai.**

## ⚠️ Hai thay đổi 2026-08-29 cắt đứt đường nâng cấp từ bản cũ

Ngoài chữ ký, `applicationId` cũng đổi:
`com.giaothoatech.so_ghi_no` → **`com.soghino.so_ghi_no`**.

Với Android, package khác nghĩa là **app khác hẳn** — bản mới cài **song song**
với bản cũ, không phải đè lên, và **không đọc được dữ liệu của bản cũ**.

Nên với ai đã cài APK phát tay **trước 2026-08-29**, đường duy nhất là đi vòng
qua file:

1. Mở app **cũ** → **Cài đặt → Dữ liệu → Xuất sổ ra file**, giữ file lại.
2. Cài bản mới → **Nhập sổ từ file**.
3. Gỡ app cũ **sau khi** đã xác nhận sổ hiện đủ, không phải trước.

`BF-EXP-01`/`BF-EXP-02` **đã ship** (xem [feature-status.md](feature-status.md))
— đây đúng là tình huống chúng sinh ra để cứu.

## Rủi ro lớn hơn, và nó không liên quan tới chữ ký

**Mất máy là mất sổ.** Không có bản nào trên server, `allowBackup=false` nên
Android Auto Backup cũng không giữ hộ. App đã nói câu này với người dùng ở màn
Cài đặt từ v1.0.

Khác với trước: giờ lời cảnh báo đó **có kèm giải pháp** — *Cài đặt → Dữ liệu →
Xuất sổ ra file*. Nói với mọi người nhận APK rằng họ phải tự làm việc đó; app
không tự sao lưu hộ ai, và đó là chủ ý.

## Sideload vs Play — dùng lệnh nào

| | Sideload | Play |
|---|---|---|
| Lệnh | `flutter build apk --release --split-per-abi` | `flutter build appbundle --release` |
| File | 3 × `.apk` (~17–21 MB) | 1 × `.aab` (~50 MB, Google tự tách) |
| Chữ ký | keystore thật (giống nhau) | keystore thật, rồi Google ký lại bằng khoá của họ |

Cả hai giờ dùng **cùng một** keystore, nên bản sideload mới và bản Play có cùng
`applicationId` nhưng **khác chữ ký cuối** (Play App Signing ký lại). Vẫn không
cập nhật chéo được — đừng trộn hai đường phân phối cho cùng một người.
## Kiểm lại sau khi thêm dependency — đã làm cho `BF-RMD-02`

2026-08-24, `BF-RMD-02` thêm `share_plus` (kéo theo cả họ `url_launcher`), `pdf`
và `qr_flutter`. Đây đúng là tình huống mục trên nói tới, nên đã build lại và
kiểm APK:

```
uses-permission: name='com.soghino.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
application-label:'Sổ Ghi Nợ'
allowBackup=false · fullBackupContent=false
```

**Không** có `INTERNET`, cờ backup nguyên vẹn. Điều này quan trọng vì
`share_plus` *nghe như* một thứ cần mạng: nó không cần — nó chỉ đưa một file cho
app khác qua `Intent`, còn app kia mới là bên gửi đi.

Làm lại đúng bước này ở **mọi** lần thêm dependency. Một package có thể tự thêm
quyền và cờ vào manifest, và merge diễn ra lúc build, không lúc review diff.

**2026-08-24, `BF-RMD-01`** — thêm `flutter_local_notifications` + `timezone` +
`flutter_timezone`. Kết quả: một quyền tôi khai (`POST_NOTIFICATIONS`) và **một
quyền plugin tự thêm** (`VIBRATE`). Xem bảng ở mục trên.

Lần này build còn **hỏng thẳng** trước cả bước kiểm quyền:

```
:app:checkReleaseAarMetadata
> Dependency ':flutter_local_notifications' requires core library desugaring
```

Sửa ở [../android/app/build.gradle.kts](../android/app/build.gradle.kts):
`isCoreLibraryDesugaringEnabled = true` + `coreLibraryDesugaring(...desugar_jdk_libs)`.
Đây là **trường hợp tốt**: nó hỏng ồn ào lúc build. Loại đáng lo là loại build
xong mà sai trên máy thật.
