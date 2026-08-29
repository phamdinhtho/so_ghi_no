# Build APK để cài trực tiếp lên máy (sideload)

Cho việc dùng riêng, **không** qua Google Play. Nếu sau này phát hành lên Play
thì đọc mục "Khi nào cần keystore thật" ở cuối — nhưng ở trạng thái hiện tại
(2026-08-22) app **không** cần nó.

> 🔴 **Cập nhật 2026-08-29 — câu trên không còn đủ.** Đã quyết định đưa app lên
> Play ([release-checklist.md](release-checklist.md)). Từ lúc đó, mọi APK
> sideload ký bằng **debug key** trở thành một cái bẫy: bản trên Play sẽ ký
> bằng khoá khác, Android **không cho cập nhật đè khi chữ ký khác nhau**, nên
> người đang cài bản sideload phải **gỡ rồi cài lại** — và gỡ là **mất sạch
> sổ** (offline-only, `allowBackup="false"`, không có bản sao ở đâu).
>
> **Tạo keystore release trước khi phát tay thêm APK nào** — mục A2 của
> checklist. Với người đã cài bản debug-signed: bảo họ **Cài đặt → Dữ liệu →
> Xuất sổ ra file** trước khi gỡ.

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
adb logcat -c && adb shell am start -n com.giaothoatech.so_ghi_no/.MainActivity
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
uses-permission: name='com.giaothoatech.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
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
adb shell dumpsys package com.giaothoatech.so_ghi_no | grep -i "flags=["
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

## Chữ ký: hiện đang dùng debug key, và với sideload thì **không sao**

`android/app/build.gradle.kts` vẫn giữ `TODO` mặc định của Flutter:

```kotlin
release {
    signingConfig = signingConfigs.getByName("debug")
}
```

Nghe như một chỗ chưa làm xong, nhưng với sideload thì nó ổn:

- Debug cert trên máy này hạn đến **2056**, nên không có chuyện hết hạn.
- Chữ ký **ổn định** giữa các lần build, nên nâng cấp vá tại chỗ và **dữ liệu
  không mất**. Đã kiểm thật: cài bản release lên trên bản debug, sổ nợ còn nguyên.

## ⚠️ Một rủi ro thật, và cách chặn tốn 2.6 KB

Debug keystore là **file cục bộ của máy này**:

```
C:\Users\Admin\.android\debug.keystore
```

Nếu file đó bị xoá, hoặc bạn build trên **máy khác**, Android SDK sinh một key
mới → chữ ký khác → hệ thống **từ chối nâng cấp** → phải gỡ app để cài lại → và
vì `BF-EXP-01` (xuất dữ liệu) chưa có, **gỡ là mất toàn bộ sổ nợ**.

**Cách chặn: sao lưu đúng một file đó.** 2.6 KB. Mật khẩu là `android` (mặc định
công khai của debug keystore, không phải bí mật). Giữ nó cùng chỗ bạn giữ các bản
sao lưu khác, và mọi lần build sau — trên máy nào — vẫn ra cùng một chữ ký.

## Rủi ro lớn hơn, và nó không liên quan tới chữ ký

Ngay cả khi chữ ký ổn định: **mất máy là mất sổ.** Không có bản nào trên server,
và `BF-EXP-01` chưa tồn tại nên chưa có đường tự xuất dữ liệu ra file.

App **đã nói câu này với người dùng** ở màn Cài đặt từ v1.0. Cho tới khi
`BF-EXP-01` xong, đó là một lời cảnh báo **không kèm giải pháp** — xem
[roadmap_version.md](roadmap_version.md) v1.2. Nếu bạn định ghi nợ thật vào app
ngay, đây là việc nên làm trước tính năng nào khác.

## Khi nào cần keystore thật

Chỉ khi phát hành lên Google Play. Lúc đó:

1. `keytool -genkey -v -keystore <đường-dẫn>.jks -keyalg RSA -keysize 2048 -validity 10000 -alias <alias>`
2. `android/key.properties` trỏ tới nó, và **gitignore file đó** — nó chứa mật khẩu.
3. Sửa `buildTypes.release.signingConfig` trỏ sang config mới.
4. Build `appbundle` (`.aab`) thay vì `apk` — Play yêu cầu vậy.

⚠️ Chuyển sang keystore thật **đổi chữ ký**, nên máy nào đang cài bản debug-key
sẽ không nâng cấp được. Làm việc này **trước khi** có người dùng thật, hoặc sau
khi `BF-EXP-01` đã cho họ đường sao lưu.

Mất mật khẩu keystore thật = vĩnh viễn không cập nhật được app đó trên Play.
Không có đường khôi phục.

## Kiểm lại sau khi thêm dependency — đã làm cho `BF-RMD-02`

2026-08-24, `BF-RMD-02` thêm `share_plus` (kéo theo cả họ `url_launcher`), `pdf`
và `qr_flutter`. Đây đúng là tình huống mục trên nói tới, nên đã build lại và
kiểm APK:

```
uses-permission: name='com.giaothoatech.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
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
