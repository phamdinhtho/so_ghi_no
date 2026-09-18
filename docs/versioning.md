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
   `com.soghino.so_ghi_no`.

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

### `1.4.0+6` — MINOR, dự kiến `BF-PAY-03`, **chưa bump**

Chia một số tiền cho nhiều khoản (tester #2). `specs/split_payment/` code **1/19**.
Bump lúc tính năng land, không bump trước.

## Đã phát hành

### ~~`1.3.0+5`~~ — ✅ ĐÃ UPLOAD lên **Closed testing** (Alpha) 2026-09-17 — MINOR, `BF-DEBT-05`

| | |
|---|---|
| File | `play-store-assets/v1.3.0/so_ghi_no-1.3.0+5.aab` (49.9 MB) · sha256 `2b930073af18e5a7484faf4e48eaa02da5e22e9505b2a86fd43c5c75bf1ab1b5` |
| Build từ | commit `cabba53` = **tag git `v1.3.0+5`** (annotated) |
| Chữ ký | ✅ `jar verified` · keystore release `CN=So Ghi No` |
| Trong manifest | `package=com.soghino.so_ghi_no` · `versionCode=5` · `versionName=1.3.0` · 3 quyền như `1.2.0+4`, **không** `INTERNET` |
| Test | 829/829 · `dart analyze` sạch |
| Bấm tay máy ảo | ✅ **đạt** — Pixel_Tablet, bản debug từ `ba43e2c`: lối vào *Chọn để xoá* · chọn tất cả · hộp xác nhận 2 khoản (có ô xoá đối tác, đang tắt) rồi 1 khoản (không có ô) · Huỷ giữ tích · xoá 1 khoản · xoá kèm đối tác (màn tự rời, toast sống qua route) · back thoát **chế độ**, không thoát màn |
| Release notes | ✅ [play-store-listing/v1.3.0.md](play-store-listing/v1.3.0.md) — vi-VN 425/500 · en-US 473/500 |
| Upload | ✅ **2026-09-17** — Closed testing, track **Alpha**. Console ghi: `5 (1.3.0)` · *Bắt đầu phát hành đầy đủ* |

Xoá nhiều khoản đã xong (tiếp nối câu hỏi tester #3). `specs/delete_settled/` **18/18**,
code land ở `ba43e2c`. Bump **sau** khi tính năng land, đúng bài học của `1.2.0+4`.

📌 **Đây là bản đầu tiên có tag git.** Ba bản trước (`1.0.0+2`, `1.1.0+3`, `1.2.0+4`)
chưa có tag; commit nguồn chỉ ghi được chắc chắn cho `1.2.0+4` (`390907f`).

📌 **Số này từng ghi cho `BF-PAY-03`** (chia một số tiền cho nhiều khoản, tester #2),
khi đó chưa bump. `BF-DEBT-05` land trước nên lấy số; `BF-PAY-03` (code **1/19**)
sang **`1.4.0+6`**. Cùng kiểu đổi nội dung như `1.2.0+4` — cả hai đều MINOR nên bậc
không đổi.

### ~~`1.2.0+4`~~ — ✅ ĐÃ UPLOAD lên **Closed testing** 2026-09-15, **chờ Google duyệt**

| | |
|---|---|
| File | `play-store-assets/v1.2.0/so_ghi_no-1.2.0+4.aab` (49.9 MB) |
| Build từ | commit `390907f` |
| Chữ ký | ✅ `jar verified` · keystore release `CN=So Ghi No` |
| Trong manifest | `package=com.soghino.so_ghi_no` · `versionCode=4` · `versionName=1.2.0` · 3 quyền như `1.1.0+3`, **không** `INTERNET` |
| Test | 767/767 · `dart analyze` sạch |
| Bấm tay máy ảo | ⛔ **bỏ** theo quyết định chủ dự án 2026-09-15 — ngoại lệ có lý do ở [release-checklist.md](release-checklist.md) bước 3b |
| Release notes | ✅ [play-store-listing/v1.2.0.md](play-store-listing/v1.2.0.md) — vi-VN 343/500 · en-US 403/500 |
| Upload | ✅ **2026-09-15** — Closed testing, **chờ Google duyệt**. Bản **đầu tiên** nằm trong cửa sổ 14 ngày |

Nội dung so với `1.1.0+3`:

| Nội dung | Bậc | Nguồn |
|---|---|---|
| `BF-OVW-05` — Sổ nợ thu gọn người đã sạch nợ, sổ đối tác thu gọn khoản đã tất toán; khoản trả dư có đoạn riêng luôn hiện | **MINOR** | `specs/collapse_settled/` · phản hồi tester **#3** |
| TalkBack chạm đúp mở được nhóm thu gọn | nằm trong `BF-OVW-05` | lỗi tìm ra lúc viết test |
| `DebtCalc.splitOrder` | không đổi hành vi — chưa có caller | T1 của `specs/split_payment/` |

📌 **Lịch sử của số này.** Bump 2026-09-15 **trước** khi có code, ban đầu dành cho
`BF-PAY-03`; cùng ngày đổi nội dung thành `BF-OVW-05` vì nhỏ và chắc kịp hạn
(commit `be0d674`). Số vẫn đúng vì cả hai đều MINOR. `BF-PAY-03` (tester #2) sang
**`1.3.0+5`**. Giữa lúc bump và lúc có code, docs cấm build — một `1.2.0` không có gì
mới sẽ tiêu mất `versionCode 4` cho một bản tester không thấy khác gì.

📌 Bảng nhịp phát hành từng ghi `1.1.1+4` cho ô ngày 7–9, theo giả định bản đó chỉ
sửa lỗi. Nội dung thật là tính năng nên bậc là MINOR — cùng bài học `1.0.1+3` →
`1.1.0+3`: bậc lấy theo thứ lớn nhất trong bản.

### ~~`1.1.0+3`~~ — ✅ ĐÃ LÊN **Closed testing** 2026-09-07, Google đã duyệt

| | |
|---|---|
| File | `play-store-assets/v1.1.0/so_ghi_no-1.1.0+3.aab` (49.9 MB) |
| Chữ ký | ✅ `jar verified` · keystore release `CN=So Ghi No` |
| Trong manifest | `versionCode=3` · `versionName=1.1.0` · 3 quyền như `1.0.0+2`, không `INTERNET` |
| Test | 724/724 · `dart analyze` sạch · đã bấm tay trên emulator API 37 (ghi nợ từ sổ, sửa, xoá) |
| Upload | ✅ **2026-09-07** — Closed testing, Google đã duyệt, tester tải được |
| Phản hồi tester | ✅ có — một tester hỏi cách **tất toán nhiều khoản cùng lúc**; xem ghi chú dưới |

Năm thứ, so với `1.0.0+2` — bản trước đó trên Closed testing:

| Nội dung | Bậc | Nguồn |
|---|---|---|
| `BF-PAY-02` — tất toán nhiều khoản cùng lúc | **MINOR** | `specs/all_settle/` |
| Sửa lỗi tràn dòng khoản nợ | PATCH | `3c8d284` |
| `BF-OVW-02` `AF-03` — nút *Ghi nợ* ngay trong sổ của một người (đóng `🟡` → `✅`) | **MINOR** | `specs/contact_ledger/` T19–T21, 2026-09-05 |
| Cài đặt: "mỗi file xuất là một bản chụp" (review `F-009`) | PATCH | `backup_section.dart`, 2026-09-05 |
| `BF-DEBT-02` **bấm tới được** — nút *Sửa khoản nợ* trên chi tiết khoản nợ (T13 `specs/debt_edit/` bị chặn từ 2026-08-22, chưa ai gỡ; `1.0.0+2` ship màn Sửa/Xoá không có đường vào) | **MINOR** (người dùng thấy nút mới) | `specs/contact_ledger/` T22, 2026-09-05 |

📌 **Từng ghi ở đây là `1.0.1+3` (PATCH), và đã đổi.** Lúc đó bản kế tiếp chỉ có
mỗi lỗi tràn dòng. Khi `BF-PAY-02` land vào cùng chuyến, bậc version lấy theo
thứ **lớn nhất** trong bản chứ không theo thứ có trước — người dùng thấy một
thao tác mới (chọn nhiều khoản, tất toán một lần), và theo bảng semver ở trên
"người dùng thấy hành vi khác đi" thì không phải PATCH. `versionCode` vẫn là
`3`: nó chỉ cần tăng nghiêm ngặt, không liên quan tới bậc semver.

Lỗi tràn dòng: `DebtLineRow` đặt hai ngày trong một `Row` không có `Flexible`
nào, nên với số 8 chữ số bên cạnh và đủ cả ngày phát sinh lẫn hạn trả, Flutter
vẽ sọc `RIGHT OVERFLOWED BY` ngang dòng.

Release notes soạn sẵn:
[play-store-listing/v1.1.0.md](play-store-listing/v1.1.0.md).

✅ **Đã lấp đúng ô ngày 3–5** của bảng nhịp phát hành
([play-production-application.md](play-production-application.md)), và lấp bằng
**cả hai loại**: lỗi tràn dòng là thứ *tự tìm ra*, còn `BF-PAY-02` là thứ **tester
nói ra**. Google chấm hai loại đó ở hai ô khác nhau (3.2 vs 3.1), và bản này có đủ.

📌 **Ghi cho đúng, vì Google đối chiếu được với dữ liệu track của họ.**
`BF-PAY-02` vốn đã nằm ở roadmap **v1.3** ([roadmap_version.md](roadmap_version.md))
từ trước. Phản hồi của tester **không sinh ra** tính năng — nó **kéo tính năng lên
trước hai version** và quyết định nội dung bản kế tiếp. Mốc thời gian khớp và kiểm
được: `1.0.0+2` lên track 2026-08-29 → commit `7792eb1` (`BF-PAY-02`) 2026-09-01 →
`1.1.0+3` phát hành 2026-09-07. Đừng viết thành *"tester yêu cầu nên tôi nghĩ ra
tính năng này"* — đó là chỗ dễ bị bắt lỗi nhất khi họ đọc lịch sử track.

### ~~`1.0.0+2`~~ — ✅ ĐÃ UPLOAD lên **Closed testing** 2026-08-29

`pubspec.yaml` đã bump 2026-08-29. Bundle đã build và verify:

| | |
|---|---|
| File | `play-store-assets/v1.0.0/so_ghi_no-1.0.0+2.aab` (49.8 MB) |
| Chữ ký | ✅ `jar verified` · `CN=So Ghi No` |
| Trong manifest | `package=com.soghino.so_ghi_no` · `versionCode=2` · `versionName=1.0.0` |
| Track dự kiến | **Closed testing** (bắt buộc — xem [release-checklist.md](release-checklist.md) § A1) |

📌 **Vì sao bắt đầu từ `+2` chứ không `+1`.** Các APK sideload debug-signed
phát tay 2026-08-24 → 2026-08-29 đều mang `versionCode 1`. Play đếm riêng trên
track của nó nên `+1` vẫn upload được — nhưng khi đối chiếu về sau sẽ có hai
thứ khác hẳn nhau cùng mang số 1. Bỏ `+1` đi là cách rẻ nhất để số trên Play
luôn có nghĩa duy nhất.

📌 Các bản sideload đó khác Play **cả chữ ký lẫn `applicationId`** — xem cảnh
báo đầu [release-checklist.md](release-checklist.md).

## Changelog / lịch sử release

Bảng này là **bản ghi có thẩm quyền** về việc `versionCode` nào tương ứng
`versionName` nào — điền **sau khi Google duyệt**, không phải lúc build.

| versionName | versionCode | Track | Ngày Google duyệt | Nội dung |
|---|---|---|---|---|
| `1.0.0` | `2` | **Closed testing** | đã upload 2026-08-29 | Bản đầu tiên — toàn bộ scope v1.0 + v1.1 + v1.2. ⚠️ Còn lỗi tràn dòng khoản nợ, sửa ở `1.1.0+3` |
| `1.1.0` | `3` | **Closed testing** | 2026-09-07 | `BF-PAY-02` tất toán nhiều khoản (**tester yêu cầu**) · `BF-OVW-02` `AF-03` nút *Ghi nợ* trong sổ đối tác · `BF-DEBT-02` bấm tới được · câu "bản chụp" ở Cài đặt · sửa lỗi tràn dòng |
| `1.2.0` | `4` | **Closed testing** | đã upload 2026-09-15, **chờ duyệt** | `BF-OVW-05` thu gọn thứ đã xong (**tester #3 hỏi, upload cùng ngày**) |
| `1.3.0` | `5` | **Closed testing** (Alpha) | đã upload 2026-09-17 (tag `v1.3.0+5`), *Bắt đầu phát hành đầy đủ* | `BF-DEBT-05` xoá nhiều khoản đã xong (phần còn lại của câu hỏi tester #3) |

## Liên quan

- [release-checklist.md](release-checklist.md) — quy trình phát hành
- [roadmap_version.md](roadmap_version.md) — version nào gồm tính năng gì
- [feature-status.md](feature-status.md) — `BF-*` nào đã ship
