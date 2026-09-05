# Permissions — đối chiếu Manifest thật vs spec

**Nguồn sự thật duy nhất** cho "app này xin những quyền nào, vì sao, do ai thêm".

Bảng này dựng từ ba đầu vào, theo thứ tự ưu tiên khi tranh cãi:

1. **APK đã build** — `aapt2 dump badging <file>.apk | grep uses-permission`. Đây
   là thứ cuối cùng người dùng cài vào máy thật. Hai nguồn dưới phải khớp nó.
2. **`android/app/src/main/AndroidManifest.xml`** — những gì *tôi* khai bằng tay
   (chỉ `POST_NOTIFICATIONS` ở thời điểm 2026-08-29).
3. **Quyền do dependency tự thêm lúc build** — không có trong source, chỉ xuất
   hiện sau khi Gradle merge manifest. Hai quyền ở dưới (`VIBRATE`,
   `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`) thuộc nhóm này.

Một dependency có thể tự thêm quyền **lúc build**, không lúc review diff. Vì vậy
mỗi khi thêm/sửa dependency, bắt buộc chạy lại `aapt2 dump badging` (xem
[build-sideload.md § "Kiểm APK đã build"](build-sideload.md)) rồi đối chiếu bảng
này. Nếu có quyền mới xuất hiện, thêm dòng + commit riêng — **đừng** để nó lẫn
vào commit của feature.

## Bảng hiện tại

| # | Quyền | Ai thêm | Tại sao có | Bị Google Play hạn chế? | `BF-*` yêu cầu |
|---|---|---|---|---|---|
| 1 | `android.permission.POST_NOTIFICATIONS` | **dev khai bằng tay** trong `AndroidManifest.xml:14` | Android 13+ yêu cầu runtime cho local notification. App xin đúng một lần khi người dùng bật công tắc nhắc hạn; từ chối thì tính năng tắt, không hỏi lại (`BR-41`) | Không — normal/dangerous permission thường | `BF-RMD-01` |
| 2 | `android.permission.VIBRATE` | **`flutter_local_notifications` tự thêm** lúc manifest merge | Rung khi thông báo nổ. Quyền *normal* — cấp lúc cài, **không** hiện hộp thoại, không chạm dữ liệu nào | Không | `BF-RMD-01` |
| 3 | `com.soghino.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | **AndroidX core tự thêm** | Self-permission cho broadcast receiver nội bộ (Android 13+ yêu cầu receiver đăng ký runtime phải khai permission này). Không phải quyền người dùng — app tự cấp cho chính nó | Không | (nền tảng) |

## Quyền **phải vắng mặt** vĩnh viễn

| Quyền | Lý do phải vắng | Nếu xuất hiện nghĩa là |
|---|---|---|
| `android.permission.INTERNET` | [adr/0003-offline-only.md](adr/0003-offline-only.md) — app không bao giờ gọi mạng. `share_plus`/`file_picker`/`qr_flutter`/`pdf` đều không cần | Có dependency mới đã kéo network vào — dừng, kiểm, có thể vi phạm ADR |
| `android.permission.SCHEDULE_EXACT_ALARM` | Google Play hạn chế cho báo thức / hẹn giờ / lịch. Nhắc nợ **không** thuộc nhóm đó, và chấp nhận lệch vài phút | Có ai đó đã đổi từ inexact sang exact alarm — dừng, đối chiếu `BF-RMD-01` |
| `android.permission.SEND_SMS` | Cổng tin nhắn SMS — bị Google Play hạn chế rất nặng, và liên quan chính sách chống spam (NĐ 91/2020) | Có ai đó đang làm lại `BF-CT-02` (SMS nhắc nợ) — mã này **đã bỏ** 2026-09-05, không có lý do hợp lệ nào cho quyền này |
| `android.permission.READ_PHONE_STATE` / `READ_PHONE_NUMBERS` / `CALL_LOG` | Bị Google Play hạn chế — cần khai báo use-case rất chặt | App lấy SĐT khách nợ = vi phạm BR-23, ngoài phạm vi |
| `android.permission.USE_BIOMETRIC` | Hiện tại app không có khoá (chưa ship `BF-SET-02`). Khi ship sẽ cần, đó là chuyện của lúc đó | Có ai đang thử ship PIN/biometric mà chưa qua spec |

## Cách cập nhật bảng này

```bash
# Sau khi thêm/sửa dependency, build lại rồi chạy
flutter build apk --release --split-per-abi
AAPT="$ANDROID_HOME/build-tools/<version>/aapt2"
$AAPT dump badging build/app/outputs/flutter-apk/app-arm64-v8a-release.apk \
  | grep -E "uses-permission|application-label"
```

Nếu thấy dòng `uses-permission` không có trong bảng:

1. **Dừng**, đừng commit feature nếu nó chưa rõ vì sao có quyền đó.
2. Tìm dependency nào khai nó (`./gradlew :app:processReleaseManifest
   --info | grep <tên quyền>`).
3. Nếu quyền hợp lệ: thêm dòng vào bảng, ghi rõ BF-* nào yêu cầu (nếu
   không có BF-* nào yêu cầu, **dừng** — có gì đó lệch).
4. Nếu quyền không hợp lệ: dùng
   `<uses-permission android:name="..." tools:node="remove" />` trong
   `AndroidManifest.xml` để tước khỏi manifest merge.

## Một số chỗ dễ quên đối chiếu

- **Cờ backup** (`allowBackup`, `fullBackupContent`, `dataExtractionRules`):
  xem [build-sideload.md](build-sideload.md) mục "Và kiểm luôn cờ backup".
  Không phải permission nhưng cùng tầng quan trọng, và cũng cần kiểm mỗi build.
- **`<queries>` block** trong `AndroidManifest.xml:67-72`: dành cho package
  visibility (Android 11+). Có thể thêm khi cần mở Intent tới app khác — đã có
  cho `PROCESS_TEXT`. Nếu thêm Intent filter mới, có thể cần khai `<queries>`
  tương ứng; nếu thiếu, `Intent.resolveActivity` trả `null` ở runtime.
- **`applicationId`** (`com.soghino.so_ghi_no`) thuộc `build.gradle.kts`,
  không thuộc `AndroidManifest.xml`. Đổi nó = cắt đứt đường nâng cấp từ bản
  cũ, xem [release-checklist.md § A2](release-checklist.md).
- **Permission chạy trên emulator vs máy thật**: emulator Android 13+ vẫn
  hỏi `POST_NOTIFICATIONS`. Một số máy thật cũ hơn API 33 không cần — đừng
  dựa vào đó để bỏ qua manifest.

---

**Cập nhật cuối**: 2026-09-05 — đối chiếu merged manifest của bundle
`so_ghi_no-1.1.0+3.aab`: đúng 3 quyền trong bảng, không có gì mới, không có
`INTERNET`. (Lần đầu tạo 2026-08-29, đối chiếu APK `app-arm64-v8a-release.apk`
build 2026-08-24.)
**Lần đối chiếu kế tiếp**: khi thêm/sửa dependency, hoặc khi ship
`BF-SET-02` (sẽ thêm `USE_BIOMETRIC`) hoặc bất kỳ feature nào có thể đụng
permission.
