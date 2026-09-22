# Roadmap theo version

Nguồn sự thật cho việc **scope**: một tính năng thuộc version nào. Mã tính năng
và mô tả nghiệp vụ ở [business_specs/README.md](business_specs/README.md); file
này chỉ trả lời "khi nào".

Trạng thái hiện tại (2026-08-22): **chưa phát hành**, nhưng v1.0 gần đủ —
6/7 tính năng đã ship, còn `BF-PAY-01` (ghi lần trả nợ). Chạy
`node scripts/spec-status.js` để có số thật thay vì tin dòng này.

Nhắc lại một điều đã đúng và vẫn đúng: **v1.0 không phải phiên bản phát hành
được.** Nó là phiên bản *dùng được*. Trước khi phát hành còn cần icon, tên app,
signing — và quan trọng hơn cả, `BF-EXP-01` (xuất dữ liệu ra file) ở v1.2, vì
đến giờ `BF-SET-01` đã hiển thị dòng "mất máy là mất sổ" cho người dùng mà
**chưa có giải pháp nào đi kèm**.

## v1.0 — sổ nợ dùng được

Mục tiêu: một người ghi và tra được nợ hai chiều mà không cần gì khác.

| Mã | Tính năng |
|---|---|
| `BF-CT-01` | Quản lý đối tác |
| `BF-DEBT-01` | Ghi khoản nợ (hai chiều) |
| `BF-DEBT-02` | Sửa / xoá khoản nợ |
| `BF-PAY-01` | Ghi lần trả nợ |
| `BF-OVW-01` | Tổng quan số dư |
| `BF-OVW-02` | Sổ nợ theo đối tác |
| `BF-SET-01` | Cài đặt cơ bản |

**Thứ tự làm** — không phải thứ tự bảng trên, mà theo phụ thuộc dữ liệu.

Thứ tự **thực tế đã làm**, và nó khác dự kiến ban đầu ở một chỗ:

`BF-CT-01` → `BF-OVW-01` → `BF-DEBT-01` → `BF-OVW-02` → `BF-SET-01` →
`BF-DEBT-02` → `BF-PAY-01`

Dự kiến ban đầu đặt `BF-PAY-01` **trước** `BF-OVW-02`, và **đó là sai** — phát
hiện lúc chia việc: đường vào của "ghi lần trả" là **màn hình chi tiết khoản
nợ**, mà màn hình đó do `BF-OVW-02` dựng. Làm `BF-PAY-01` trước thì nó không có
chỗ để gắn vào, hoặc phải dựng tạm một màn hình rồi bỏ.

Bài học cho các version sau: thứ tự theo phụ thuộc **dữ liệu** là chưa đủ — còn
phải theo phụ thuộc **đường vào**. Một tính năng ghi dữ liệu luôn cần một màn
hình để bấm vào, và màn hình đó thường thuộc tính năng *đọc*.

Hai lý do khác vẫn đúng như dự kiến: `BF-OVW-01` (tổng quan) là tổng hợp của mọi
thứ nên làm sớm thì phải viết lại — thực tế đã làm sớm và đúng là phải sửa ba
bug trong nó khi các lát cắt sau land. Và `BF-DEBT-02` (sửa/xoá) cần đứng sau
một lát cắt có lần trả, vì cách sửa số gốc ảnh hưởng tới trạng thái chỉ có nghĩa
khi đã có lần trả để tính lại.

Không có trong v1.0, và là quyết định chứ không phải bỏ sót: hạn trả **được lưu**
(`BF-DEBT-01` AC-05) nhưng cảnh báo quá hạn chỉ hiện dưới dạng một con số đếm ở
tổng quan. Badge và thông báo là v1.1.

## v1.1 — hạn trả

| Mã | Tính năng |
|---|---|
| `BF-DEBT-03` | ✅ Cảnh báo hạn trả — sắp tới hạn (7 ngày) + quá hạn |
| `BF-RMD-01` | ✅ Nhắc hạn trả nợ (thông báo) — bản đơn giản |
| `BF-OVW-03` | ✅ Tìm kiếm & lọc sổ nợ |
| `BF-SET-03` | ✅ Tài khoản nhận tiền của tôi |
| `BF-RMD-02` | ✅ Phiếu nhắc nợ có mã QR chuyển tiền |

`BF-RMD-01` sẽ cần `flutter_local_notifications` + `timezone` +
`flutter_timezone`. **Chưa thêm vào `pubspec.yaml`** — dependency của một feature
do spec của feature đó thêm, không thêm trước. Một dependency nằm đó 3 tháng
không ai dùng vẫn phải nâng version, vẫn làm chậm build, và vẫn xuất hiện trong
mọi lần rà soát bảo mật.

### Thứ tự trong v1.1, và vì sao `BF-RMD-02` đi trước `BF-RMD-01`

`BF-SET-03` → `BF-RMD-02` → **`BF-OVW-03`** → `BF-DEBT-03` → `BF-RMD-01`.

**Sửa lại 2026-08-24: `BF-OVW-03` đi TRƯỚC `BF-DEBT-03`,** đổi so với thứ tự
ghi ở dòng trên lúc đầu. Hai lý do, và lý do thứ hai là chính:

- `BF-OVW-03` **đóng nốt `BF-OVW-01`**, đang treo `🟡` từ v1.0 vì đúng một
  thứ: bước 5 "chạm vào một tổng → danh sách đã lọc". Nó không chờ gì khác.
- `BF-DEBT-03` làm cảnh báo hạn, và cảnh báo cần **chỗ để hạ cánh**. Làm nó
  trước sẽ sinh ra thêm một con số đếm không dẫn tới đâu — đúng cái vấn đề mà
  `BF-OVW-03` mục 1 đang mô tả: Tổng quan nói "có 3 khoản quá hạn" mà không nói
  khoản nào, nên người dùng biết có vấn đề và không có đường đi tới việc phải làm.

Đây là **lần thứ hai** cùng một bài học: thứ tự theo phụ thuộc dữ liệu là không
đủ, phải xét cả **phụ thuộc đường vào**. Lần đầu là `BF-PAY-01` đặt trước
`BF-OVW-02` — mà đường vào ghi lần trả lại nằm ở màn hình `BF-OVW-02` dựng.

Hai mã `RMD` **không** phụ thuộc nhau dù cùng nhóm: `BF-RMD-01` là máy nhắc
chủ nợ, `BF-RMD-02` là chủ nợ nhắc con nợ. `BF-RMD-02` đứng trước vì:

- **Đường vào đã sẵn.** Nó sống ở màn chi tiết khoản nợ (`BF-OVW-02`, đã ship)
  và đọc số đã trả từ `BF-PAY-01` (đã ship). Không chờ gì cả.
- **Không thêm quyền nào.** Sinh QR và vẽ phiếu là tính toán cục bộ; `BF-RMD-01`
  cần `POST_NOTIFICATIONS` + lịch trình chạy nền, tức bề mặt hệ điều hành rộng
  hơn nhiều và chỉ kiểm thật được trên máy thật.
- **Giá trị lớn hơn.** Biết mình đang bị nợ không phải vấn đề — sổ đã nói rồi.
  Phần khó là **đòi**, và `BF-RMD-02` là mã duy nhất trong cả roadmap chạm vào đó.

`BF-RMD-02` + `BF-SET-03` cần `qr_flutter` + `share_plus` (+ `pdf` cho
`AF-03`). `share_plus` cũng là dependency của `BF-EXP-01` ở v1.2 — nhưng
**đừng dùng chung một đường xuất**: một cái gửi **một khoản** cho **người khác**,
cái kia gửi **cả sổ** cho **chính người dùng** (`BR-27`).

## v1.2 — sao lưu (bắt buộc)

| Mã | Tính năng |
|---|---|
| `BF-EXP-01` | Xuất dữ liệu ra file |
| `BF-EXP-02` | Nhập lại từ file sao lưu |

⚠️ **Không được lùi hai mã này quá v1.2.** App offline không có đường sao lưu là
app hứa sẽ làm mất dữ liệu: mất máy là mất sổ, không có bản nào trên server để
lấy lại (`BR-23`, `BR-24`,
[adr/0003-offline-only.md](adr/0003-offline-only.md)). Và `BF-SET-01` đã hiển
thị lời cảnh báo "mất máy là mất sổ" từ v1.0 — cho tới khi `BF-EXP-01` xong, đó
là một lời cảnh báo không kèm giải pháp.

### ✏️ Sửa lại hai chỗ dòng này từng đoán sai

**Định dạng: JSON, không `csv`.** Đoán ban đầu là CSV. Sai, vì (a) đây là ba
bảng **có quan hệ** cộng cài đặt, nên CSV là 4 file hoặc 1 file dẹt không nạp lại
được; (b) ghi chú của người dùng có dấu phẩy, ngoặc kép và ký tự xuống dòng — đúng
những thứ escaping của CSV làm sai, và làm sai **âm thầm**; (c) JSON dùng
`dart:convert` nên **không thêm dependency**, CSV thì thêm. Mất đi: mở được bằng
Excel — chấp nhận, vì mục đích là khôi phục sang máy khác, không phải phân tích.

**"Ghi đè hay trộn?" đã chốt: GHI ĐÈ.** Xem `BF-EXP-02` mục 10 cho lý do đầy
đủ; tóm lại là `BR-06` cho trùng tên nên "cùng một người" là **không quyết định
được**, và nhánh xấu của trộn là **cộng dồn nợ của hai người khác nhau** mà không
báo gì.

Dependency: `share_plus` (đã có từ `BF-RMD-02`) + một trình chọn tệp cho
`BF-EXP-02`. `BF-EXP-02` vẫn khó hơn `BF-EXP-01` nhiều, nhưng lý do đã đổi:
không còn là "chưa chốt nghiệp vụ" mà là nó **phá huỷ dữ liệu**, nên phần lớn công
sức nằm ở `BR-31`/`BR-32` — kiểm hết trước, ghi một lần, và mời xuất ra trước
khi ghi đè.

## v1.3 — riêng tư & tiện dụng

| Mã | Tính năng |
|---|---|
| `BF-SET-02` | Khoá ứng dụng (PIN / sinh trắc học) |
| `BF-CT-02` | ❌ ~~Nhắc nợ qua gọi điện / SMS~~ — **đã bỏ 2026-09-05**, xem [business_specs/README.md](business_specs/README.md) |
| `BF-PAY-02` | ✅ Tất toán nhiều khoản cùng lúc — **ship sớm trong app `1.1.0`** |
| `BF-PAY-03` | 📄 Chia một số tiền cho nhiều khoản — **thêm 2026-09-07 từ phản hồi tester**, spec 3 gate xong, code 1/19 |
| `BF-OVW-05` | ✅ Gọn sổ: thu gọn thứ đã xong — **thêm và code xong 2026-09-15 từ phản hồi tester**, đi cùng app `1.2.0+4` |
| `BF-DEBT-05` | ✅ Xoá nhiều khoản đã xong — **thêm và code xong 2026-09-17**, tiếp nối `BF-OVW-05` §10; vào app **`1.3.0+5`** (tag `v1.3.0+5`, build + đã upload Closed testing (Alpha) 2026-09-17); `BF-PAY-03` sang `1.4.0+6` |

**`BF-PAY-02` ra khỏi hàng trước lượt của nó (2026-09-01), và đó là chủ ý.**
Nó là tính năng duy nhất trong bucket này **không thêm dependency, không đổi
schema, không thêm màn hình** — chỉ là một lớp chọn phủ lên hai màn đã có. Trong
14 ngày Closed testing thì "có gì để phát hành tuần này" quan trọng hơn thứ tự
bucket, và ngồi im 14 ngày chính là thứ đánh trượt `so_cham_cong` vòng 1 (xem
[release-checklist.md](release-checklist.md)). `BF-SET-02` vẫn nguyên lượt — nó
đụng Android side, không phải thứ đẩy vội giữa đợt test. `BF-CT-02` **đã bỏ**
2026-09-05: `BF-RMD-02` đã làm việc của nó qua khay chia sẻ mà không cần quyền
gọi/SMS nào.

**`BF-OVW-05` chen lên trước `BF-PAY-03` (2026-09-15), và đó là chủ ý.** Tester hỏi
"có xoá lịch sử nợ không"; chủ dự án xác định nhu cầu thật là **sổ gọn**, không phải
**mất dữ liệu**, nên tính năng là **thu gọn** (`BR-47`, `BR-48`), không phải xoá —
`BR-08` nguyên vẹn. Nó làm trước vì **nhỏ hơn nhiều**: không ghi tiền, không hộp
thoại phá huỷ, không đổi schema. Trong khi cửa sổ 14 ngày của closed testing chưa có
bản cập nhật nào và hạn mềm là ≈ 20/09, một tính năng nhỏ chắc kịp đáng hơn một tính
năng lớn có thể trượt. `BF-PAY-03` (T1 đã xong) đi ngay sau.

**`BF-PAY-03` vào roadmap từ phản hồi tester, không từ kế hoạch (2026-09-07).**
Tester hỏi: người nợ có nhiều khoản mà trả một số tiền không khớp khoản nào thì làm
sao — hiện phải mở từng khoản gõ tay. `BF-PAY-01` trả cho **một** khoản, `BF-PAY-02`
trả **trọn** nhiều khoản; ô còn trống ở giữa là **một số tiền lẻ, nhiều khoản**. Nó
nằm cùng bucket v1.3 vì cùng tính chất với `BF-PAY-02`: không thêm dependency, không
đổi schema, không thêm khái niệm — nhưng **có** thêm màn hình, nên đắt hơn `BF-PAY-02`
một bậc. Xếp vào ô ngày 7–9 của bảng nhịp phát hành
([play-production-application.md](play-production-application.md)); nếu ship thì bậc
là **MINOR**, xem [versioning.md](versioning.md) § Đang chờ.

`BF-SET-02` cần `local_auth` + `crypto`, và `local_auth` **bắt buộc**
`MainActivity` kế thừa `FlutterFragmentActivity` — ghi lại ở đây vì nó là một
thay đổi phía Android dễ quên và lỗi của nó chỉ hiện ra trên máy thật.

Sổ nợ là dữ liệu nhạy cảm về mặt xã hội (ai nợ ai bao nhiêu), nên khoá ứng dụng
là tính năng riêng tư thật, không phải trang trí.

## v2.0+ — cần bàn lại mô hình trước

| Mã | Tính năng |
|---|---|
| `BF-DEBT-04` | Lãi suất và phí (3 cách tính, lãi quá hạn, 3 loại phí) — **kéo sớm 2026-09-21** từ yêu cầu tester; **lát cắt 1 (lãi cơ bản) và lát 2 (lãi nâng cao) code xong 2026-09-21**, lát 3–4 (phí/giải ngân · lịch trả) chưa làm; [ADR-0005](adr/0005-interest-model.md) đã Accepted, file `BF-*` đã viết, làm **sau `BF-PAY-03`** (`1.4.0+6`). Đổi schema + `backupFormatVersion` nên là bậc **MINOR** lớn; chưa upload trước khi rà xong Play/pháp chế |
| `BF-EXP-03` | Ảnh chứng từ kèm khoản nợ |
| `BF-OVW-04` | Nhiều sổ độc lập |

Cả ba (trừ `BF-DEBT-04`, đã có ADR Accepted) đang **cố tình nằm ngoài** mô hình dữ liệu — xem "Cố tình KHÔNG có trong
mô hình" ở [domain_model.md](domain_model.md). Không cái nào là "thêm một cột":

- **Lãi suất** cần lịch tính, ngày chốt, quy tắc làm tròn — một mô hình riêng.
- **Nhiều sổ** đổi mọi truy vấn và mọi con số tổng trong app.
- **Ảnh chứng từ** đưa file nhị phân vào bài toán sao lưu, tức là đổi luôn phạm
  vi `BF-EXP-01`.

Khi một trong ba tới lượt: viết **ADR trước**, file `BF-*` sau.

## Nguyên tắc scope

1. **Một version phát hành được là một version dùng được một mình.** v1.0 không
   phụ thuộc v1.1 để có ích.
2. **Dependency đi cùng feature**, không thêm trước (xem ghi chú ở v1.1).
3. **Tính năng chưa tới lượt thì chỉ có mã + một dòng scope**, không có file
   `BF-*`. Spec viết 6 tháng trước khi code sẽ lệch với quyết định lúc code, và
   cái lệch đó âm thầm — không có compiler nào báo.
4. **Đổi scope thì sửa file này trước**, rồi mới sửa bảng ở
   `business_specs/README.md`. Hai chỗ đó phải khớp; đây là chỗ chốt.
