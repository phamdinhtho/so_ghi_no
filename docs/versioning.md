# Quản lý version

## Format

`pubspec.yaml` giữ **một** dòng, và nó là nguồn sự thật duy nhất:

```yaml
version: 1.0.0+1
#        ^^^^^ ^
#        |     └── versionCode  (Android: số nguyên, chỉ tăng)
#        └──────── versionName  (người dùng thấy: MAJOR.MINOR.PATCH)
```

📌 **Chỉ một chỗ.** `so_cham_cong` phải đồng bộ thêm `APP_VERSION` trong
`env/dev.json` + `env/prod.json` và đã quên bước đó vài lần. App này không có
`env/`, không có `--dart-define-from-file`, không có màn hỗ trợ gửi kèm số
phiên bản — nên đừng thêm cơ chế thứ hai. Nếu sau này cần hiển thị version
trong app, đọc thẳng từ bundle (`package_info_plus`) chứ đừng hardcode.

## Luật cứng của Google Play — ràng buộc kỹ thuật, không phải quy ước

1. **`versionCode` phải tăng nghiêm ngặt.** Upload bản có `versionCode` bằng
   hoặc nhỏ hơn bản đã có trên track → Console từ chối thẳng.
2. **`versionCode` không tái sử dụng được**, kể cả khi bản cũ đã bị gỡ khỏi
   track. Nó là danh tính thật của một lần upload.
3. **`versionName` được phép lặp** — Play không kiểm tra. Đó là lý do tên file
   `.aab` lưu trữ **bắt buộc** có `versionCode`.
4. **`applicationId` không đổi được sau khi phát hành.** Hiện là
   `com.giaothoatech.so_ghi_no`.

## Quy tắc semver cho app này

Ranh giới lấy theo cùng chuẩn mà `CLAUDE.md` dùng để quyết định "có cần spec
không": **nếu người dùng thấy hành vi khác đi**, nó không phải PATCH.

| Bậc | Khi nào | Ví dụ trong repo này |
|---|---|---|
| **MAJOR** | Đổi mô hình nghiệp vụ, hoặc buộc người dùng học lại | Thêm khái niệm thứ tư cạnh Contact/Debt/Payment; đổi ý nghĩa màu chiều nợ |
| **MINOR** | Thêm tính năng người dùng thấy được | `BF-RMD-01` nhắc hạn · `BF-EXP-01` xuất file · `BF-OVW-03` tìm kiếm |
| **PATCH** | Sửa lỗi, đổi giao diện **không đổi hành vi** | Đợt redesign 2026-08-29 (`7a278c9`) — cùng màn, cùng thao tác, chỉ khác cách vẽ |

⚠️ **Đổi schema DB không tự động là MAJOR**, nhưng **luôn** phải bump
`_version` trong `data/db/app_database.dart` **và** thêm nhánh `onUpgrade`
(`CLAUDE.md` rule 6). Hai số này độc lập nhau: `_version` của DB không liên
quan gì tới `versionCode` của Play.

🔴 **Migration chạy trên máy người dùng có dữ liệu thật là rủi ro nghiêm trọng
nhất của app này**, vì không có bản sao ở đâu (offline-only, `allowBackup=false`).
`so_cham_cong` từng né phát hành cập nhật suốt 14 ngày closed test **chỉ vì**
sợ migration `1→4` — và chính quyết định né đó làm họ trượt đơn Production.
Bài học: đừng né migration, hãy test nó. Cách rẻ nhất ở đây là dùng
`BF-EXP-01` xuất sổ trước khi thử.

## Cách bump

```bash
# Sửa pubspec.yaml — cách chuẩn, để số nằm trong git
version: 1.1.0+2
```

Hoặc ghi đè lúc build mà không đụng file (dùng khi build thử):

```bash
flutter build appbundle --release --build-name=1.1.0 --build-number=2
```

Kiểm tra số thật sự nằm trong bundle:

```bash
# .aab KHÔNG đọc được bằng `aapt2 dump badging`
cat build/app/intermediates/merged_manifest/release/*/AndroidManifest.xml \
  | grep -o 'versionCode="[0-9]*"\|versionName="[^"]*"'
```

## Đang chờ phát hành

### `1.0.0+1` — bản đầu tiên lên Play, **chưa upload**

`pubspec.yaml` đang ở đúng số này. Không cần bump trước lần upload đầu.

⚠️ Nhưng **versionCode 1 đã bị "tiêu" ở ngoài Play**: các APK sideload
debug-signed phát tay từ 2026-08-24 → 2026-08-29 đều mang `versionCode 1`.
Play không biết và không quan tâm (nó đếm riêng trên track của nó), nhưng
**bạn** sẽ nhầm khi đối chiếu về sau. Cân nhắc lên Play bằng `1.0.0+2` để số
trên Play không đụng số đã phát tay.

📌 Chữ ký của các bản sideload đó **khác** chữ ký Play — xem cảnh báo đầu
[release-checklist.md](release-checklist.md).

## Changelog / lịch sử release

Bảng này là **bản ghi có thẩm quyền** về việc `versionCode` nào tương ứng
`versionName` nào — điền **sau khi Google duyệt**, không phải lúc build.

| versionName | versionCode | Track | Ngày Google duyệt | Nội dung |
|---|---|---|---|---|
| — | — | — | — | *chưa có bản nào trên Play* |

## Liên quan

- [release-checklist.md](release-checklist.md) — quy trình phát hành
- [roadmap_version.md](roadmap_version.md) — version nào gồm tính năng gì
- [feature-status.md](feature-status.md) — `BF-*` nào đã ship
