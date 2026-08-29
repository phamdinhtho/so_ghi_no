# Checklist phát hành lên CH Play (Google Play)

Danh sách thao tác để đưa Sổ Ghi Nợ lên Google Play — tách 2 phần: việc làm
**1 lần duy nhất** (tài khoản, ký, listing) và việc làm **mỗi lần release**.
Tick từng dòng, **đừng xoá dòng đã tick** — giữ lại làm bằng chứng đã làm gì
cho lần sau.

Cấu trúc bộ tài liệu này chuyển từ `so_cham_cong` sang (repo đó đã lên
Production thật ngày 2026-08-24). Chỗ nào **khác** thì ghi rõ vì sao khác —
hai app không cùng hình dạng, và copy nguyên checklist của một app có backend
sang một app offline-only là cách nhanh nhất để làm sai.

Liên quan: [versioning.md](versioning.md) · [roadmap_version.md](roadmap_version.md) ·
[play-store-listing/README.md](play-store-listing/README.md) ·
[play-store-assets/README.md](play-store-assets/README.md) ·
[build-sideload.md](build-sideload.md)

---

## 🔴 Đọc trước: bản sideload đang phát tay là một cái bẫy

Trạng thái **2026-08-29**: `android/app/build.gradle.kts` vẫn ký release bằng
**debug key** (`signingConfigs.getByName("debug")` — TODO nguyên bản của
template Flutter). Mọi APK đã build tới giờ mang cert
`89e1826c1c9a6ac223baffdb2895a59684105cc899d56770abe5329afc25b19e`, lấy từ
`C:\Users\Admin\.android\debug.keystore`.

Hệ quả khi lên Play: bản trên Play sẽ ký bằng **khoá khác**. Android **không
cho cập nhật đè khi chữ ký khác nhau**. Ai đang cài bản sideload sẽ:

1. không nhận được bản Play như một bản cập nhật;
2. phải **gỡ rồi cài lại** — mà gỡ là **mất sạch sổ**, vì app này offline-only
   (`adr/0003-offline-only.md`), `android:allowBackup="false"`, không có bản
   nào ở đâu khác.

**Việc phải làm theo thứ tự này:**

- [ ] Tạo keystore release thật (mục A2 dưới) **trước khi phát tay thêm một
      APK nào nữa**.
- [ ] Với người đã cài bản debug-signed: bảo họ vào **Cài đặt → Dữ liệu →
      Xuất sổ ra file** và giữ file đó, **trước** khi gỡ để cài bản Play. Rồi
      **Nhập sổ từ file** sau khi cài lại. Đây đúng là tình huống `BF-EXP-01`
      sinh ra để cứu.

📌 Nếu chưa đưa APK cho ai thì mục này miễn phí — chỉ cần làm A2 trước.

---

## Phần A — Setup 1 lần

### A1. Tài khoản Play Console

- [x] Tài khoản đã có và đã xác minh danh tính — dùng chung với `so_cham_cong`
      (đăng ký 2026-07-20, xác minh 2026-07-23). **Không tốn thêm $25**; phí
      $25 là một lần cho mỗi tài khoản nhà phát triển, không phải mỗi app.

- [ ] **❓ CÂU HỎI QUYẾT ĐỊNH CẢ TIMELINE — kiểm tra đầu tiên, trước khi làm gì khác.**

      `so_cham_cong` đã phải chạy **closed testing 12 tester × 14 ngày × 2
      vòng** rồi mới được cấp quyền Production (nộp lần 1 trượt 10/08, lần 2
      duyệt 24/08). Câu hỏi: yêu cầu đó tính **theo tài khoản** hay **theo
      từng app**?

      | Nếu theo tài khoản | Nếu theo từng app |
      |---|---|
      | Sổ Ghi Nợ lên thẳng Production được | Phải chạy lại 12 tester × 14 ngày |
      | Timeline: vài ngày | Timeline: **≥ 3 tuần** |

      **Cách kiểm tra** — tạo app mới trong Console rồi vào **Test and release
      → Production**. Nếu nút *Create new release* bật sẵn thì là theo tài
      khoản; nếu Console lại hiện 3 điều kiện gạch đầu dòng (*xuất bản bản
      closed testing · đủ 12 tester opt-in · chạy ≥14 ngày*) thì là theo app.

      🔴 **Đừng đoán và đừng lên kế hoạch trước khi biết.** Ghi kết quả vào
      đây ngay khi thấy — nó quyết định mọi mốc thời gian còn lại.

      Nếu hoá ra **theo từng app**: bộ câu trả lời **đã được Google duyệt**
      cho `so_cham_cong` nằm ở
      `../../so_cham_cong/so_cham_cong_app/docs/play-production-application.md`
      — dùng làm mẫu, đừng viết lại từ đầu. Bài học đắt nhất trong đó:
      Google **không chấm bộ đếm 14 ngày**, họ chấm **vòng lặp phản hồi →
      cập nhật**. Vòng 1 trượt vì suốt 14 ngày không đẩy bản cập nhật nào.

### A2. 🔴 Keystore release — việc chặn mọi việc khác

- [ ] Tạo keystore:
      ```bash
      keytool -genkey -v -keystore android/upload-keystore.jks \
        -keyalg RSA -keysize 2048 -validity 10000 -alias upload
      ```
- [ ] Tạo `android/key.properties` (**phải nằm trong `.gitignore`**):
      ```properties
      storePassword=...
      keyPassword=...
      keyAlias=upload
      storeFile=upload-keystore.jks
      ```
- [ ] Sửa `android/app/build.gradle.kts`: `signingConfigs` đọc từ
      `key.properties`, và `buildTypes.release` đổi từ
      `getByName("debug")` → `getByName("release")`.
- [ ] Verify: `jarsigner -verify -verbose -certs <file>` phải ra `CN=...` của
      bạn. **Dấu hiệu còn sai là `CN=Android Debug`.**
      📌 Cảnh báo `certificate chain is invalid (PKIX path building failed)`
      là **bình thường** với keystore tự ký, không phải dấu hiệu sai key.
- [ ] **Backup `.jks` + mật khẩu** ra ngoài máy này (ổ đám mây riêng, password
      manager), **không commit vào git**.

      ℹ️ Bật **Play App Signing** lúc tạo release (mặc định bật) thì mất
      `upload-keystore.jks` **không** mất app — xin Google cấp lại khoá upload
      được, phiền nhưng không chết. Khoá ký thật do Google giữ. Chỉ khi **tắt**
      Play App Signing thì mất `.jks` mới là mất khả năng cập nhật vĩnh viễn.

### A3. Tạo app trong Console

- [ ] Tạo app mới: tên **Sổ Ghi Nợ**, ngôn ngữ mặc định **Tiếng Việt (vi-VN)**,
      loại **Ứng dụng**, **Miễn phí**.

      🔴 Ba thứ **không đổi được sau khi tạo/phát hành**:
      - **`applicationId`** — hiện là `com.giaothoatech.so_ghi_no`
        (`android/app/build.gradle.kts:29`). Xác nhận đây là tên muốn giữ
        **vĩnh viễn** trước khi upload bản đầu tiên.
      - **Ngôn ngữ mặc định** của listing.
      - **Miễn phí → trả phí** (một chiều: free không đổi sang paid được).

### A4. Chính sách quyền riêng tư — 🟡 vướng cần xử lý

- [ ] Có **URL công khai** cho chính sách quyền riêng tư.

      ⚠️ `CLAUDE.md` của repo ghi *"không privacy policy — vì không gửi gì đi
      đâu cả"*. Câu đó đúng về **bản chất app**, nhưng Play Console vẫn **bắt
      điền một URL** cho mọi app, kể cả app không thu thập gì. Hai chuyện khác
      nhau: app không cần chính sách để hoạt động, nhưng Play cần một trang để
      trỏ tới.

      Nội dung đã soạn sẵn (rất ngắn, vì thật sự không có gì để khai):
      [play-store-listing/privacy-policy.md](play-store-listing/privacy-policy.md).
      Còn thiếu **chỗ host**. Rẻ nhất: GitHub Pages trên chính repo
      `phamdinhtho/so_ghi_no` (bật Pages cho nhánh `main`, thư mục `/docs`) →
      URL dạng `https://phamdinhtho.github.io/so_ghi_no/privacy-policy`.

- [ ] Điền **Data safety form**. Với app này câu trả lời là **"Không thu thập,
      không chia sẻ dữ liệu nào"** cho mọi mục — và đó là sự thật kiểm chứng
      được: không có `dio`/`http` trong `pubspec.yaml`, một import mạng là
      thay đổi kiến trúc chứ không phải chi tiết feature (`CLAUDE.md`).

      Quyền duy nhất trong Manifest: `POST_NOTIFICATIONS`
      (`android/app/src/main/AndroidManifest.xml:14`) — nhắc hạn trả cục bộ,
      không gửi gì đi đâu. Khai ở mục quyền, **không** khai ở mục thu thập dữ
      liệu.

      📌 Đây là điểm khác lớn nhất so với `so_cham_cong`: app đó có backend,
      có camera/GPS theo ca, phải khai `Location → App activity → thu thập`.
      Ở đây form gần như trống — và **"không thu thập gì" là lợi thế
      marketing**, nên nói thẳng trong mô tả.

### A5. Ảnh & chữ cho store listing

- [ ] Icon 512×512 (khác launcher icon) — **flatten bỏ alpha channel**, Play
      Console báo lỗi mơ hồ *"một số ngôn ngữ gặp lỗi"* với PNG có alpha.
- [ ] Feature graphic 1024×500 — cũng flatten bỏ alpha.
- [ ] Screenshot điện thoại (tối thiểu 2, nên 4–8).
- [ ] Chữ: tên app, mô tả ngắn ≤80, mô tả đầy đủ ≤4000, cho **cả vi-VN và
      en-US**.

      → Bản nháp đã soạn:
      [play-store-listing/v1.0.0.md](play-store-listing/v1.0.0.md).
      Ảnh + ghi chú kỹ thuật: [play-store-assets/README.md](play-store-assets/README.md).

      **Quy tắc: sửa file trong repo trước, paste sang Console sau.** Không
      bao giờ sửa thẳng Console rồi để docs lỗi thời — diff của các file đó
      chính là lịch sử thay đổi listing.

---

## Phần B — Mỗi lần release

1. [ ] Xác nhận scope khớp [roadmap_version.md](roadmap_version.md).
2. [ ] Bump version theo [versioning.md](versioning.md).

   📌 **Không có bước 2b như `so_cham_cong`.** App đó phải sửa `APP_VERSION`
   trong `env/dev.json` + `env/prod.json` cho khớp `pubspec.yaml`. App này
   **không có `env/`, không có `--dart-define-from-file`, không có màn liên hệ
   hỗ trợ gửi kèm số phiên bản** — nên `pubspec.yaml` là nơi duy nhất. Đừng
   thêm bước đó vào đây vì thấy repo kia có.

3. [ ] `dart analyze` sạch + `flutter test`.

   📌 Trạng thái 2026-08-29: **696/697 pass**. Test còn lại fail **có sẵn**,
   không phải do thay đổi mới — `debt_edit_screen_test.dart` dùng fixture hạn
   trả `01/09/2026`, rơi vào cửa sổ "sắp tới hạn" nên badge đổi chữ. Nó sẽ
   **tự hết fail rồi fail lại** theo ngày hệ thống. Sửa bằng cách freeze clock
   hoặc đẩy ngày fixture ra xa; cho tới lúc đó, đừng nhầm nó với lỗi mới.

4. [ ] Build **`.aab`**, không phải `.apk`:
      ```bash
      flutter build appbundle --release
      ```
      (Không có `--dart-define-from-file` — xem ghi chú ở bước 2.)

      `.apk` chỉ dùng để sideload — xem [build-sideload.md](build-sideload.md).

5. [ ] Verify chữ ký là **keystore release**, không phải debug:
      ```bash
      jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab
      ```
6. [ ] Lưu `.aab` vào `docs/play-store-assets/v<versionName>/` theo tên
      `so_ghi_no-<versionName>+<versionCode>.aab`. Lý do bắt buộc có
      `versionCode` trong tên:
      [play-store-assets/README.md](play-store-assets/README.md).
7. [ ] Nếu **quyền hoặc data practices đổi** → cập nhật Data safety form
      **trước khi** upload.

   Với app này, thứ duy nhất có thể kích hoạt bước này là một feature tương
   lai chạm mạng hoặc chạm dữ liệu ngoài app. Trong
   [roadmap_version.md](roadmap_version.md) chưa có gì như vậy — nhưng
   `BF-EXP-01`/`BF-EXP-02` (xuất/nhập file) và `share_plus` **đã** đụng tới
   file ngoài app, nên đọc kỹ định nghĩa "thu thập" của Google: dữ liệu người
   dùng **tự chủ động** xuất ra không tính là app thu thập.
8. [ ] Upload lên **Internal testing** trước để tự QA, rồi mới promote.
9. [ ] Điền **release notes** (≤500 ký tự) — soạn trong
      `play-store-listing/v<version>.md` trước, paste sau.
10. [ ] Sau khi Google duyệt: ghi ngày + versionCode vào bảng changelog trong
      [versioning.md](versioning.md).

---

## Trạng thái hiện tại

| | |
|---|---|
| Ngày | 2026-08-29 |
| Đã lên Play? | ❌ Chưa — chưa tạo app trong Console |
| `pubspec.yaml` | `1.0.0+1` |
| Ký release bằng | 🔴 **debug key** — chặn mọi thứ, xem A2 |
| Tài khoản Console | ✅ có sẵn, đã xác minh (dùng chung `so_cham_cong`) |
| Quyền Production | ❓ **chưa biết theo tài khoản hay theo app** — xem A1 |
| Privacy policy URL | 🟡 nội dung xong, **chưa có chỗ host** — xem A4 |
| Tính năng | v1.0 + v1.1 + v1.2 của roadmap đã ship (xem [feature-status.md](feature-status.md)) |

**Thứ tự làm hợp lý nhất:** A1 (biết timeline) → A2 (mở khoá mọi thứ) →
A3 → A4 → A5 → Phần B.
