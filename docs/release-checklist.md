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

## 🔴 Đọc trước: bản sideload đã phát tay không còn đường nâng cấp

Ngày **2026-08-29** có **hai** thay đổi, và mỗi thay đổi tự nó đã đủ cắt đứt
đường cập nhật từ bản sideload cũ sang bản Play:

| | Trước | Sau |
|---|---|---|
| Chữ ký release | debug key, cert `89e1826c…` | keystore thật, `CN=So Ghi No` |
| `applicationId` | `com.giaothoatech.so_ghi_no` | **`com.soghino.so_ghi_no`** |

Chữ ký khác → Android từ chối cập nhật đè. `applicationId` khác → với hệ điều
hành đó là **một app hoàn toàn khác**: bản Play sẽ cài **song song**, biểu
tượng thứ hai trên màn hình, và dữ liệu trong app cũ **app mới không đọc được**
(mỗi package có vùng nhớ riêng).

Nên với ai đã cài APK phát tay trước 2026-08-29:

- [ ] Bảo họ mở app **cũ** → **Cài đặt → Dữ liệu → Xuất sổ ra file**, giữ file
      đó lại.
- [ ] Cài bản mới (Play hoặc APK mới) → **Nhập sổ từ file**.
- [ ] Gỡ app cũ **sau khi** đã xác nhận sổ hiện đủ trong app mới, không phải
      trước.

Đây đúng là tình huống `BF-EXP-01`/`BF-EXP-02` sinh ra để cứu — và là lần đầu
chúng thật sự được dùng đúng mục đích.

📌 Nếu chưa đưa APK cho ai thì mục này miễn phí, bỏ qua.

⏳ **Cửa sổ đổi `applicationId` đóng lại ngay khi upload bản đầu tiên lên
Play.** Sau đó nó vĩnh viễn không đổi được. Nếu còn phân vân về tên package,
phân vân bây giờ.

---

## Phần A — Setup 1 lần

### A1. Tài khoản Play Console

- [x] Tài khoản đã có và đã xác minh danh tính — dùng chung với `so_cham_cong`
      (đăng ký 2026-07-20, xác minh 2026-07-23). **Không tốn thêm $25**; phí
      $25 là một lần cho mỗi tài khoản nhà phát triển, không phải mỗi app.

- [x] **❓ ĐÃ TRẢ LỜI 2026-08-29: yêu cầu tính THEO TỪNG APP, không theo tài
      khoản.** Chủ dự án xác nhận trên Console sau khi tạo app.

      Nghĩa là quyền Production mà `so_cham_cong` giành được **không dùng lại
      cho Sổ Ghi Nợ**. App này phải chạy lại từ đầu: **closed testing, ≥12
      tester opt-in, ≥14 ngày liên tục**, rồi mới nộp đơn xin Production.

      **Timeline thực tế: ≥ 3 tuần** kể từ ngày bản closed testing đầu tiên
      được Google duyệt (không phải từ ngày upload). Cộng thời gian tuyển đủ
      12 người và thời gian xét đơn.

      🔴 **Bài học đắt nhất của `so_cham_cong`, và nó áp thẳng vào đây:**
      Google **không chấm bộ đếm 14 ngày** — bộ đếm chỉ là điều kiện để được
      bấm nút. Thứ họ chấm là **vòng lặp phản hồi → cập nhật**: trong 14 ngày
      đó có nhận feedback không, và có **đẩy bản cập nhật để giải quyết nó
      không**. Vòng 1 của app kia trượt vì đẩy **0** bản; vòng 2 đậu ngay
      trong ngày nộp vì đẩy **4** bản.

      ⚠️ **Hệ quả trực tiếp cho Sổ Ghi Nợ: đừng ship hết mọi thứ vào bản đầu.**
      App hiện đã xong toàn bộ scope v1.0 + v1.1 + v1.2. Nếu upload một bản
      hoàn chỉnh rồi ngồi im 14 ngày thì đó **đúng là kịch bản đã trượt**.
      Phải **cố ý giữ lại việc để phát hành trong lúc test** — xem
      [play-production-application.md](play-production-application.md)
      § Kế hoạch nhịp phát hành.

      Bộ câu trả lời **đã được Google duyệt** của `so_cham_cong` nằm ở
      `../../so_cham_cong/so_cham_cong_app/docs/play-production-application.md`
      — bản chuyển sang app này ở
      [play-production-application.md](play-production-application.md).

### A2. ✅ Keystore release — XONG 2026-08-29

- [x] Keystore tạo tại `android/upload-keystore.jks`, alias `upload`, RSA 2048,
      hạn 10000 ngày (≈ 2053).
      `CN=So Ghi No, OU=Development, O=So Ghi No, L=HoChiMinh, ST=HoChiMinh, C=VN`.
      Mật khẩu **sinh ngẫu nhiên 32 ký tự**, ghi thẳng vào `key.properties`
      mà không đi qua màn hình — nên nó **không nằm trong lịch sử hội thoại
      hay log nào**.
- [x] `android/key.properties` đã tạo, `storeFile=../upload-keystore.jks`
      (đường dẫn tương đối từ `android/app/`, giống `so_cham_cong`).
      Cả `key.properties` lẫn `*.jks` đã nằm trong `.gitignore`.
- [x] `android/app/build.gradle.kts` đã wire `signingConfigs.release` đọc từ
      `key.properties`, và bỏ `getByName("debug")`.
- [x] Verify: `jarsigner -verify` trên `.aab` ra `jar verified` +
      `CN=So Ghi No`. **Dấu hiệu còn sai là `CN=Android Debug`.**
      📌 Cảnh báo `certificate chain is invalid (PKIX path building failed)`
      là **bình thường** với keystore tự ký, không phải dấu hiệu sai key.

- [x] **Backup `.jks` + `key.properties` ra ngoài máy này — XONG 2026-08-29.**
      Chủ dự án sao lưu cả hai file lên **ổ đĩa đám mây**, tức đã tách khỏi máy
      này thật sự: hỏng ổ, format, hay mất máy đều không mất khoá.

      📌 Sao lưu **cả hai** file là đúng, không thừa. `.jks` không có
      `key.properties` thì vẫn thiếu mật khẩu để mở, mà mật khẩu là chuỗi ngẫu
      nhiên 32 ký tự không ai nhớ được. Chúng chỉ có giá trị khi đi cùng nhau.

      ⚠️ Đổi lại: `key.properties` là **plaintext**, nên giờ mật khẩu ký app
      nằm trên ổ đám mây ở dạng đọc được. Chấp nhận được với tài khoản cá nhân
      có 2FA. Nếu muốn chặt hơn, `so_cham_cong` gộp hai file thành **một archive
      mã hoá AES-256** rồi mới upload, và giữ passphrase ở password manager —
      tách nơi giữ *file* khỏi nơi giữ *chìa*.

      🔁 **Sao lưu là ảnh chụp một thời điểm.** Nếu sau này đổi mật khẩu hoặc
      tạo khoá mới thì phải upload lại — không có gì tự đồng bộ.

      ℹ️ Bật **Play App Signing** lúc tạo release (mặc định bật) thì mất
      `upload-keystore.jks` **không** mất app — xin Google cấp lại khoá upload
      được, phiền nhưng không chết. Khoá ký thật do Google giữ. Chỉ khi **tắt**
      Play App Signing thì mất `.jks` mới là mất khả năng cập nhật vĩnh viễn.

#### Build release giờ **fail** nếu thiếu `key.properties`

Cố tình, và đã kiểm cả hai nhánh:

| Lệnh | Không có `key.properties` |
|---|---|
| `flutter build appbundle --release` | ❌ fail sau 3s, kèm câu chỉ đúng mục này |
| `flutter build apk --debug`, `flutter run` | ✅ vẫn chạy bình thường |

Không có fallback về debug key, vì một bản release ký nhầm debug key **cài và
chạy hoàn hảo** — nó chỉ không bao giờ cập nhật được từ Play. Lỗi đó sẽ nổ ra
vài tháng sau, trên máy người khác, dưới dạng mất dữ liệu.

⚠️ Kiểm tra nằm ở `gradle.startParameter`, **không** đặt trong
`buildTypes.release { }`. Block đó chạy ở **configuration phase** của mọi lệnh
gradle, kể cả debug — đặt `throw` trong đó thì clone mới không `flutter run`
được. Bản đầu tiên viết đúng sai chỗ này.

### A3. Tạo app trong Console

- [x] ✅ **XONG 2026-08-29.** Tạo app mới: tên **Sổ Ghi Nợ**, ngôn ngữ mặc định **Tiếng Việt (vi-VN)**,
      loại **Ứng dụng**, **Miễn phí**.

      🔴 Ba thứ **không đổi được sau khi tạo/phát hành**:
      - **`applicationId`** — hiện là `com.soghino.so_ghi_no`
        (`android/app/build.gradle.kts:71`). Xác nhận đây là tên muốn giữ
        **vĩnh viễn** trước khi upload bản đầu tiên.
      - **Ngôn ngữ mặc định** của listing.
      - **Miễn phí → trả phí** (một chiều: free không đổi sang paid được).

### A4. ✅ Chính sách quyền riêng tư — URL đã có 2026-08-29

- [x] ✅ **XONG 2026-08-29 — URL công khai:**
      <https://so-ghi-no-lyart.vercel.app>

      Đã kiểm bằng cách mở thật: đọc được, **không cần đăng nhập**, có cả
      tiếng Việt lẫn tiếng Anh trên một trang, footer đúng
      `com.soghino.so_ghi_no`.

      Nội dung: [privacy-site/index.html](privacy-site/index.html) — **nguồn
      sự thật duy nhất**. Deploy: [privacy-site/README.md](privacy-site/README.md).

      ⚠️ `CLAUDE.md` từng ghi *"không privacy policy — vì không gửi gì đi đâu
      cả"*. Câu đó đúng về **bản chất app**, nhưng Play Console vẫn **bắt điền
      một URL** cho mọi app, kể cả app không thu thập gì. Đã sửa lại câu đó
      trong `CLAUDE.md`.

- [ ] Dán URL trên vào **Play Console → Grow users → Store presence → Store
      settings → Privacy policy**.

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

### A6. App content — bộ khai báo bắt buộc

🔴 **Phải điền đủ trước khi tạo được BẤT KỲ release nào**, kể cả Internal /
Closed testing. Không phải việc "làm sau khi upload".

Cột bên phải là câu trả lời của `so_cham_cong` — app đó đã qua review thật,
nên nó là mốc đối chiếu, **không phải bản để copy mù**: hai app khác nhau ở
đúng những chỗ đáng chú ý nhất.

| Mục | Sổ Ghi Nợ | so_cham_cong (để đối chiếu) |
|---|---|---|
| **Độ tuổi mục tiêu** | **Chỉ `18 tuổi trở lên`** | Giống |
| **Quảng cáo** | **Không chứa quảng cáo** | Giống |
| **Chính sách quyền riêng tư** | `https://so-ghi-no-lyart.vercel.app` | Vercel, tương tự |
| **Data safety** | **Không thu thập, không chia sẻ gì cả** | ⚠️ Khác hẳn — app đó khai 5/5 nhóm thông tin cá nhân |
| **App access** (quyền truy cập) | **Mọi chức năng đều dùng được, không cần đăng nhập** | ⚠️ Khác — app đó phải khai tài khoản demo cho reviewer |
| **Content rating** (IARC) | "Mọi loại ứng dụng khác" → mức thấp nhất | Giống |
| **Financial features** | **Không** — xem lưu ý dưới | Không |
| Government / News / COVID-19 / Sức khoẻ | **Không** cho tất cả | Giống |
| **Danh mục** (Store settings) | **Tài chính** | Năng suất |

#### Vì sao chọn `18 tuổi trở lên` và KHÔNG tick gì khác

Tick bất kỳ ô nào **từ 12 tuổi trở xuống** sẽ kéo app vào **Families Policy**
của Google Play: luật riêng về quảng cáo, về dữ liệu, phải qua chương trình
*Designed for Families*, và bộ câu hỏi xếp hạng nội dung khắt khe hơn. Rất
nhiều việc, đổi lại **không được gì** — app ghi nợ không dành cho trẻ em.

Ô `13-17` cũng thêm một lớp bảo vệ trẻ vị thành niên, cũng không cần.

⚠️ Console cảnh báo chọn 18+ "có thể hạn chế phạm vi cung cấp". Điều đó đúng
nhưng nhỏ: nghĩa là app không hiện với tài khoản trẻ em / tài khoản bị quản lý
bởi Family Link. Đây là đối tượng app này vốn không nhắm tới.

Ba bước sau của trình hướng dẫn (**Chi tiết ứng dụng**, **Quảng cáo**, **Sự
hiện diện trong Cửa hàng Play**) đều hỏi cùng một ý theo ba cách: *nội dung /
hình ảnh / mô tả của app có nhắm tới hoặc thu hút trẻ em không?* → **Không**
cho cả ba. Giữ câu trả lời nhất quán; Console đối chiếu chúng với nhau.

#### ⚠️ `Financial features` — chỗ duy nhất phải nghĩ

**Chọn: "Ứng dụng của tôi không cung cấp tính năng tài chính nào."**
Không tick ô con nào.

Đây là khai báo Google có thể soi lại, nên lý do cần sẵn — và lý do mạnh nhất
**không phải lập luận mà là bằng chứng kỹ thuật**, kiểm trong merged manifest
của chính bản `1.0.0+2` sắp upload:

```
android.permission.POST_NOTIFICATIONS
android.permission.VIBRATE
com.soghino.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
```

**Không có `android.permission.INTERNET`.** Một app không có quyền INTERNET
thì **về mặt kỹ thuật không thể** là bên cho vay, ví điện tử, cổng thanh toán,
sàn giao dịch hay dịch vụ chuyển tiền — nó không liên lạc được với máy chủ nào.
`pubspec.yaml` cũng không có thư viện thanh toán hay mạng nào.

Bốn ô dễ bị tick nhầm nhất, và vì sao **không** tick:

| Ô | Vì sao không |
|---|---|
| **Thanh toán bằng điện thoại và ví điện tử** | `BF-RMD-02` chỉ **vẽ một ảnh QR tĩnh** theo chuẩn EMVCo/NAPAS từ số tài khoản người dùng tự gõ (`BF-SET-03`). App không giữ tiền, không khởi tạo giao dịch, không tích hợp cổng thanh toán nào. Thanh toán — nếu xảy ra — diễn ra **hoàn toàn trong app ngân hàng của người quét**. Về chức năng, nó tương đương viết số tài khoản ra giấy |
| **Bên trực tiếp cho cá nhân vay** / **Bên hỗ trợ khoản vay** | App **ghi lại** những khoản vay đã xảy ra ngoài đời giữa người dùng và người quen. Nó không tạo ra khoản vay, không môi giới, không tính lãi, không kết nối người lạ với nhau |
| **Huy động vốn cộng đồng và tổ chức hụi/họ** | Ô này đáng đọc kỹ vì hụi/họ là khái niệm Việt Nam. Nhưng mô hình dữ liệu của app là **nợ song phương** giữa hai người (`Contact` · `Debt` · `Payment`) — không có khái niệm quỹ chung, vòng, hay thành viên góp. Xem [domain_model.md](domain_model.md) |
| **Theo dõi và báo cáo tín dụng** | Ô này nói về điểm tín dụng và tổ chức thông tin tín dụng (CIC, credit bureau). App không kết nối tới bất kỳ tổ chức nào và không chấm điểm ai — nó chỉ ghi sổ riêng của một người |

📌 Danh mục **Tài chính** là nơi người dùng thật sự đi tìm một app ghi nợ, nên
chọn nó dù nó nằm gần các chính sách tài chính hơn. `so_cham_cong` chọn "Năng
suất" vì nó là app chấm công — hoàn cảnh khác, đừng bắt chước ở điểm này.

#### Thẻ (tags) — chọn 3, không phải 5

Console cho tối đa 5 và nói rõ thẻ ảnh hưởng tới **nhóm app ngang hàng dùng để
so sánh**. Thẻ thừa không phải miễn phí: nó kéo app vào một nhóm nó không thuộc
về, rồi bị đo bằng thước của nhóm đó.

| Thẻ | Danh mục | Vì sao |
|---|---|---|
| **Tài chính cá nhân** | Tài chính | Chính xác nhất. Đây đúng là thứ app làm |
| **Sổ tay** | Năng suất | Cũng đúng theo nghĩa đen — app là một cuốn sổ. Và nó đặt app cạnh thứ người dùng **đang dùng thay thế**: mô tả trong listing viết thẳng *"currently track it in a notes app or not at all"* |
| **Tài chính** | Tài chính | Thẻ cha, khớp danh mục đã chọn |

🔴 **TUYỆT ĐỐI KHÔNG chọn thẻ `Khoản vay`.**

Nó nằm ngay trong danh sách, thuộc nhóm Tài chính, và nghe rất hợp với một app
ghi nợ. Nhưng chọn nó là **tự mâu thuẫn với khai báo vừa gửi** ở mục Financial
features ("không cung cấp tính năng tài chính nào"), và có thể đẩy app vào diện
xét theo **chính sách app cho vay cá nhân** của Google — bộ chính sách có yêu
cầu công bố thông tin riêng, và ở một số nước còn đòi giấy phép.

App **ghi lại** khoản vay đã xảy ra ngoài đời; nó **không cho vay**. Thẻ này mô
tả cái thứ hai.

Cùng lý do, tránh: `Ngân hàng trên thiết bị di động` · `Thanh toán qua thiết bị
di động` · `Đầu tư` · `Tiền mã hóa`.

📌 **Đã cân nhắc và loại: `Quyền riêng tư và bảo mật`.** Hấp dẫn vì "không thu
thập gì" là điểm bán mạnh nhất của app. Nhưng thẻ đó dành cho **công cụ** bảo
mật (VPN, trình quản lý mật khẩu) — app này *riêng tư*, chứ không *bán sự riêng
tư*. Chọn nó là tự đặt mình cạnh một nhóm app nó không cạnh tranh.

🔁 **Nếu sau này thêm bất cứ thứ gì chạm mạng hoặc chạm giao dịch thật**, phải
quay lại khai lại mục này **trước khi** upload bản đó. Sự vắng mặt của quyền
INTERNET đang là chỗ dựa của cả khai báo này — xem
[build-sideload.md](build-sideload.md) § kiểm quyền sau khi thêm dependency.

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

   📌 Trạng thái 2026-09-17: **829/829 pass** (2026-09-15: 767/767 · 2026-09-05: 724/724 · 2026-09-01: 711/711).

   ⚠️ **Test xanh không chứng minh feature bấm tới được.** 2026-09-05 phát hiện
   `BF-DEBT-02` (sửa/xoá khoản nợ) đã ✅ và đã lên Closed testing trong
   `1.0.0+2` mà **không có nút nào dẫn tới** — 720 test vẫn xanh. Thêm bước
   **3b**: trước khi build, cài bản debug lên máy ảo và **bấm tay** qua từng
   `BF-*` mà release notes nhắc tới (xem
   [feature-status.md](feature-status.md) Known gaps, `BF-DEBT-02`).

   📌 **Ngoại lệ có ghi lại — `1.2.0+4` (2026-09-15):** chủ dự án quyết bỏ 3b, chỉ
   dựa vào test. Chấp nhận được **với lát cắt đó** vì `BF-OVW-05` không thêm đường
   vào nào (nhóm thu gọn hiện tự động) và widget test dựng đúng hai màn thật. Không
   phải tiền lệ cho tính năng có nút/màn mới — `BF-PAY-03` thêm cả hai.

   ✅ **`1.3.0+5` (2026-09-17) làm lại 3b đầy đủ** — `BF-DEBT-05` có lối vào mới. Chạy
   bằng `adb` + `uiautomator dump` (tìm nút theo `content-desc`, không đoán toạ độ —
   form Ghi nợ đổi bố cục sau khi chọn chiều, toạ độ cứng nhập nhầm ô). Chi tiết đã đi
   qua: [versioning.md](versioning.md) mục `1.3.0+5`.

   Trước đó là 696/697, và cái fail duy nhất là một quả bom hẹn giờ:
   `debt_edit_screen_test.dart` không ghim `currentDateProvider` trong khi
   fixture có hạn trả `01/09/2026`, nên từ 2026-08-25 badge chuyển thành
   "sắp tới hạn" và đè "trả một phần" (`BR-38`) — test **tự hết fail rồi fail
   lại** theo ngày hệ thống. Đã sửa bằng cách ghim clock về `2026-08-10`.
   Bài học giữ lại: **mọi test chạm hạn trả phải override `currentDateProvider`**;
   một fixture dùng ngày thật là một test sẽ đỏ vào một ngày không ai đoán được.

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

   6b. [ ] **Tag git** vào **đúng commit đã build** (cây làm việc sạch lúc build):
      ```bash
      git tag -a "v<versionName>+<versionCode>" <commit> -F <ghi-chú>
      ```
      Ghi chú của tag nêu sha256 của `.aab`, chữ ký, manifest, số test. Tag là thứ
      trả lời được "bản trên Play build từ code nào" — `.aab` không vào git, còn
      `versionName` thì Play cho phép lặp. Thêm 2026-09-17; `v1.3.0+5` là tag đầu tiên.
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
| Ngày | 2026-09-28 |
| Đã lên Play? | 🟡 **Closed testing (Alpha)** — 5 bản đều đã duyệt: `1.0.0+2` (29/08) · `1.1.0+3` (07/09) · `1.2.0+4` (15/09) · `1.3.0+5` (17/09) · `1.4.0+6` (22/09). Chưa có Production |
| `pubspec.yaml` | ✅ `1.4.0+6` (`BF-DEBT-04` lát 1–2, lãi suất) — đã upload Closed testing 2026-09-22. Bản kế tiếp (`BF-PAY-03` hoặc `BF-DEBT-04` lát 3–4) chưa làm |
| Ký release bằng | ✅ keystore thật `CN=So Ghi No` (2026-08-29), đã backup lên cloud |
| `applicationId` | `com.soghino.so_ghi_no` — đổi từ `com.giaothoatech.*` 2026-08-29, **chốt được tới lúc upload** |
| Tài khoản Console | ✅ có sẵn, đã xác minh (dùng chung `so_cham_cong`) |
| Quyền Production | 🔴 **BỊ TỪ CHỐI 2026-09-25** (nộp 2026-09-23) — "cần thử nghiệm thêm": tester không tương tác đủ + chưa thấy vòng phản hồi → cập nhật. Phải test thêm **≥14 ngày** với tester thật rồi nộp lại (≈ sau 2026-10-09). Xem khối "ĐƠN VÒNG 1 BỊ TỪ CHỐI" bên dưới |
| App trong Console | ✅ đã tạo 2026-08-29 |
| Privacy policy URL | ✅ https://so-ghi-no-lyart.vercel.app (Vercel, 2026-08-29) |
| Tính năng | v1.0 + v1.1 + v1.2 của roadmap đã ship, cộng `BF-PAY-02` lấy sớm từ v1.3 (xem [feature-status.md](feature-status.md)) |

**Phần A xong hết.** Đã đẩy **2 bản** lên Closed testing: `1.0.0+2` (2026-08-29)
và `1.1.0+3` (2026-09-07, Google đã duyệt, tester tải được).

✅ **Bản thứ hai sửa theo phản hồi tester** — một người hỏi cách tất toán nhiều
khoản cùng lúc, và `BF-PAY-02` được kéo từ roadmap v1.3 lên. Đó đúng là vòng lặp
*phản hồi → cập nhật* mà Google chấm, và là thứ đánh trượt `so_cham_cong` vòng 1.
Chi tiết + bản nháp cho ô 1.4 / 3.1 của đơn:
[play-production-application.md](play-production-application.md) — **viết lại lúc
còn nhớ, đừng đợi tới lúc nộp.**

✅ **Đủ 12 tester — đồng hồ đang chạy.** Console 2026-09-15: 12 người opt-in
liên tục **6 ngày**, tức bắt đầu ≈ 2026-09-09. Ngày thứ 14 ≈ **2026-09-23**.

✅ **2026-09-23 — đủ 14 ngày, 12 tester vẫn còn nguyên (không rớt ai xuống dưới
ngưỡng).** Đã bấm **"Đăng ký truy cập vào kênh phát hành công khai"** trên
Play Console — cả 9 ô đã soạn và paste, xem
[play-production-application.md](play-production-application.md).

✅ **Đã nộp — 2026-09-23, 10:24** → **bị từ chối 2026-09-25** (xem khối ngay dưới).
Nguyên văn email + kế hoạch vòng 2 ở
[play-production-application.md](play-production-application.md) § "Vòng 1 bị từ chối".

🔴 **ĐƠN VÒNG 1 BỊ TỪ CHỐI — 2026-09-25 (thứ Sáu).** Email Google: *"More testing
required to access Google Play production"*. Lý do họ nêu: (1) tester **không
tương tác** với app trong closed test; (2) chưa theo best practice — **thu thập
và xử lý phản hồi bằng bản cập nhật**. Yêu cầu: test thêm **14 ngày** với tester
thật rồi mới nộp lại. Console cũng cho thấy bộ đếm chỉ còn *"12 người opt-in liên
tục 3 ngày"* (streak bắt đầu lại ≈ 25/09) → nếu không ai rời nữa, đủ 14 ngày ≈
**2026-10-09**.

Bài học: docs từng viết "12/12 · 14/14 ngày" là **điều kiện để bấm nút**, không
phải điều kiện để đậu. Google chấm mức tương tác và vòng phản hồi. 3 bản đã ship
(`1.2.0+4`, `1.3.0+5`, `1.4.0+6`) đều do phản hồi tester, nhưng Google không thấy
đủ bằng chứng tester *dùng* app.

**Việc cho vòng 2 (14 ngày):**
1. Đứng trên 12 tester, **có người dư** (mời thêm 5+) — một người rời là đếm lại.
2. Xin tester **dùng thật hằng ngày** (thêm khoản nợ, ghi trả) và **gửi phản hồi**
   qua kênh Console/email; ghi lại từng phản hồi + bản nào xử lý nó.
3. Ship ≥2 bản cập nhật mới trong cửa sổ này, mỗi bản trả lời một phản hồi cụ thể.
   Ứng viên: `BF-PAY-03`, `BF-DEBT-04` lát 3–4. Vẫn phải bấm tay trên máy ảo.
4. Ô 1.4 / 3.1 của đơn mới: nêu số lượt phản hồi, bản cập nhật, và việc bộ đếm bị
   reset ở vòng 1.

🔴 **Đường găng bây giờ đổi thành hai thứ khác:**

1. ✅ **Đã có một bản trong cửa sổ 14 ngày**: `1.2.0+4` (`BF-OVW-05`) upload
   2026-09-15 ≈ ngày thứ 7, **chờ duyệt**. Bản chưa duyệt chưa tới máy tester — nếu
   tới ≈ 20/09 vẫn "đang xem xét" thì ghi lại ở
   [play-production-application.md](play-production-application.md).
2. **Đứng đúng ngưỡng 12/12, không dư ai.** Một người rời nhóm là bộ đếm về 0. Mời
   thêm 2–3 người ngay.

✅ **`1.3.0+5` = `BF-DEBT-05`** (xoá nhiều khoản đã xong, phần còn lại của câu hỏi
tester #3) — **đã build + verify + bấm tay máy ảo, đã upload Closed testing (Alpha)
2026-09-17** ≈ ngày thứ 9. Console ghi `5 (1.3.0)` · *Bắt đầu phát hành đầy đủ*. Đây
là **bản thứ hai trong cửa sổ 14 ngày**, cách `1.2.0+4` hai ngày.

⚠️ **Còn mở:** lúc upload `1.2.0+4` vẫn đang chờ duyệt, và chưa ghi lại Console đã
**thay thế** nó hay **xếp hàng sau** nó. Xem trang release của track Alpha rồi ghi kết
quả vào đây. Thay thế cũng không mất gì cho tester: `1.3.0+5` chứa luôn nội dung của
`1.2.0+4` — nhưng với đơn Production thì hai bản **đều tới máy tester** và một bản bị
thay trước khi duyệt là hai thứ khác nhau.

⚠️ **Sau đó là `1.4.0+6` = `BF-PAY-03`** chia một số tiền cho nhiều khoản (tester #2),
code 1/19. **Không** được bỏ bấm tay trên máy ảo: nó thêm cả nút lẫn màn mới. Đừng ship
một bản rỗng chỉ để cho có.

📌 Kế hoạch nhịp phát hành trong 14 ngày ở
[play-production-application.md](play-production-application.md) — đọc trước
khi upload, vì nó quyết định đậu hay trượt.

---

## ❓ "Đã cài được rồi mà tìm trên CH Play không thấy" — đúng như thiết kế

Hỏi lần đầu 2026-09-07. **Không phải lỗi tên app, icon hay mô tả** — đừng sửa
ba thứ đó để chữa triệu chứng này.

App đang ở **Closed testing**, và track đó Google **cố tình giấu khỏi mặt tiền
cửa hàng**: không có trong kết quả tìm kiếm, không có trong danh mục Tài chính,
không có ở trang nhà phát triển. Với người ngoài, app **không tồn tại**; nó chỉ
tồn tại với ai cầm **link opt-in**.

| Đường vào | Hoạt động không |
|---|---|
| Gõ "Sổ Ghi Nợ" vào ô tìm kiếm của CH Play | ❌ Không với **người ngoài** — chỗ này Google đảm bảo. Còn trên chính máy/tài khoản **đã cài**, Play *đôi khi* vẫn hiện vì app nằm trong thư viện của bạn — hành vi của client, **không** được đảm bảo, đừng dựa vào (xem mục đối chiếu `so_cham_cong` dưới) |
| Link opt-in (Console → Closed testing → Testers) | ✅ Đường chính thức, và là đường duy nhất để tester vào lần đầu |
| `play.google.com/store/apps/details?id=com.soghino.so_ghi_no` | ✅ **chỉ** với tài khoản Google đã opt-in. Tài khoản khác thấy *"Không tìm thấy mục này"* |
| Play → ảnh đại diện → **Quản lý ứng dụng và thiết bị → Quản lý** | ✅ Có — đây là danh sách app trên máy, không phải tìm kiếm |

**Bao giờ mới tìm được?** Sau khi lên **Production** và Google index xong (vài
giờ → vài ngày, không tức thì). Trước mốc đó, đổi tên / icon / mô tả **không**
làm app hiện ra sớm hơn một giây nào.

⚠️ **Đừng chuyển sang Open testing chỉ để được hiện trong tìm kiếm.** Open
testing hiện công khai thật, nhưng nó **không thay thế** yêu cầu 12 tester ×
14 ngày trên **closed** testing để xin Production (§ A1) — và mở cửa công khai
giữa lúc đợt test còn dở là tự chuốc đánh giá 1 sao từ người không được mời.

📌 **Thứ đáng lo là chuyện khác, và chỉ tới lượt khi lên Production**: "sổ ghi
nợ" là cụm chung, đã có app cạnh tranh, mà app mới thì gần như không có xếp
hạng. Lúc đó mới là lúc bàn tên và mô tả — và tên hiện tại đã tính trước phần
nào: `Sổ Ghi Nợ: Cho vay, nhắc hạn` (28/30) cố ý gắn thêm hai truy vấn người ta
thật sự gõ. Xem [play-store-listing/v1.0.0.md](play-store-listing/v1.0.0.md).

### "Nhưng `so_cham_cong` thì tài khoản tester tìm ra được, cả trước khi lên công khai"

Hỏi 2026-09-07. Đã kiểm, và câu trả lời **không phải "bạn nhớ nhầm"** — nhưng
cũng không phải "closed testing tìm được". Phải tách làm hai vế:

| Vế | Ai đảm bảo | Áp vào Sổ Ghi Nợ |
|---|---|---|
| Người **chưa** opt-in không tìm ra app đang closed testing | ✅ Google, thành văn | Đúng tuyệt đối. Không listing nào chữa được |
| Người **đã** opt-in và **đã cài** thì tìm ra | ❌ Không ai — app đã ở trong thư viện của tài khoản đó, và Play hay hiện lại đồ trong thư viện. Hành vi client, đổi theo phiên bản, không thành văn | Có thể ra, có thể không. **Không phải chỗ để kết luận app hỏng** |

📌 Đã loại một giả thuyết: `so_cham_cong` **không** hề chạy Open testing (track
duy nhất cho phép tìm công khai trước Production). Docs của nó chỉ có Internal +
Closed rồi thẳng lên Production **2026-08-24** —
`../../so_cham_cong/so_cham_cong_app/docs/play-production-application.md`. Nên
giai đoạn 23/07 → 24/08 nó ở **đúng** hoàn cảnh Sổ Ghi Nợ đang ở.

📌 **"Top 10" thì chắc chắn thuộc về sau 24/08.** Xếp hạng chỉ tồn tại với app
nằm trong chỉ mục công khai. Và đừng suy ra Sổ Ghi Nợ sẽ vào top tương tự:
*"chấm công"* là truy vấn hẹp, *"sổ ghi nợ"* / *"ghi nợ"* đông hơn, còn app vừa
lên Production thì bắt đầu từ 0 lượt cài, 0 đánh giá. Đó **mới** là lúc tên, mô
tả ngắn và icon có tác dụng thật — không phải bây giờ.

🔬 **Phép thử dứt điểm, 1 phút, đáng làm trước khi sửa bất cứ thứ gì:** nhờ một
người **không** có trong danh sách tester mở
`play.google.com/store/apps/details?id=com.soghino.so_ghi_no`. Họ thấy *"Không
tìm thấy mục này"* ⇒ track đang đúng như thiết kế, listing không hỏng. Chỉ khi
chính **bạn** mở link đó mà cũng lỗi thì mới có chuyện thật để sửa.

🔴 Và nhắc lại vì rất dễ nhầm ở đây: quyền Production mà `so_cham_cong` giành
được **không dùng lại được** cho app này. Google tính **theo từng app** — xem
§ A1. App này vẫn phải tự chạy 12 tester × 14 ngày từ đầu.
