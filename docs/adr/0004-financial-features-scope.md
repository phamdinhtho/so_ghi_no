# ADR-0004 — App này KHÔNG cung cấp tính năng tài chính: ranh giới và bằng chứng

- **Ngày**: 2026-09-05
- **Trạng thái**: Accepted — tổng hợp lại các quyết định **đã áp dụng** khi khai
  App content cho bản `1.0.0+2` (2026-08-29, xem
  [../release-checklist.md](../release-checklist.md) § A6). Không có quyết định
  mới ở đây; cái mới là **một chỗ duy nhất** để trả lời câu hỏi.
- **Cần rà thêm**: Pháp chế (nếu có) đọc mục "Ranh giới" một lần. Tôi không phải
  luật sư; phần dẫn chính sách Play là đọc từ Console và policy công khai tại
  thời điểm viết.
- **Nguồn**: finding `F-003` trong `review-specs-so-ghi-no-20260829.md`.

## Bối cảnh

App nằm trong danh mục **Tài chính** trên Google Play — vì đó là nơi người dùng
đi tìm một app ghi nợ. Nhưng danh mục đó nằm ngay cạnh những chính sách nặng
nhất của store: app cho vay cá nhân (yêu cầu công bố thông tin, có nước đòi giấy
phép), ví điện tử, cổng thanh toán, theo dõi tín dụng. Console hỏi thẳng ở mục
*Financial features*: "app của bạn có cung cấp tính năng tài chính nào không?",
và câu trả lời đó Google **soi lại được**.

Lý do vì sao câu trả lời là **"Không"** đang rải ở ba nơi:
`release-checklist.md` § A6 (bảng bốn ô dễ tick nhầm + thẻ *Khoản vay*),
`play-production-application.md` (luận điểm đơn Production), và lý do
`BF-CT-02` chưa được viết. Ai mới vào — hoặc chính chủ dự án sáu tháng sau, khi
`BF-DEBT-04` (lãi suất) tới lượt — phải dò 3–4 file để biết ranh giới nằm ở đâu.
Đây là chỗ đó.

## Quyết định

**App này ghi lại các khoản nợ đã xảy ra ngoài đời giữa người dùng và người họ
quen. Nó không tạo ra khoản vay, không môi giới, không giữ tiền, không chuyển
tiền, không tính lãi, không chấm điểm ai, không nối với tổ chức nào.**

Khai báo trên Play Console: *"Ứng dụng của tôi không cung cấp tính năng tài
chính nào"*, không tick ô con nào. Thẻ: *Tài chính cá nhân · Sổ tay · Tài
chính*. **Không bao giờ** chọn thẻ *Khoản vay*, *Ngân hàng trên thiết bị di
động*, *Thanh toán qua thiết bị di động*, *Đầu tư*, *Tiền mã hoá*.

### Ranh giới — trả lời từng câu Console hay hỏi

| # | Câu hỏi | Trả lời | Vì sao | Đối chiếu |
|---|---|---|---|---|
| 1 | App có phải **bên trực tiếp cho cá nhân vay** không? | **Không** | App không cấp tiền cho ai. Khoản "cho nợ" trong app là khoản người dùng đã tự đưa tiền/hàng ngoài đời rồi ghi lại. App không có tiền để cho vay và không có kênh nào để chuyển | [domain_model.md](../domain_model.md) — `Debt` là *bản ghi*; A6 hàng "Bên trực tiếp cho cá nhân vay" |
| 2 | App có phải **bên hỗ trợ / môi giới khoản vay** không? | **Không** | Hai bên của mỗi khoản nợ đã quen nhau trước khi mở app. App không có danh bạ chung, không có "người lạ", không có khớp lệnh. Không có tài khoản nên không có ai ngoài chủ máy nhìn thấy sổ | ADR-0003 (không tài khoản, không đồng bộ); `BR-23` |
| 3 | App có **thanh toán bằng điện thoại / ví điện tử** không? | **Không** | `BF-RMD-02` chỉ **vẽ một ảnh QR tĩnh** (chuẩn EMVCo/NAPAS) từ số tài khoản người dùng tự gõ vào `BF-SET-03`. App không giữ tiền, không khởi tạo giao dịch, không tích hợp cổng nào. Nếu tiền có chuyển, nó chuyển **trong app ngân hàng của người quét**. Tương đương viết số tài khoản ra giấy | `BR-25`, `BR-28` (danh mục BIN nằm trong app, không tải về); A6 hàng "Thanh toán bằng điện thoại" |
| 4 | App có **tính lãi / phí trả chậm** không? | **Không** (v1.x) | Mô hình không có khái niệm lãi — `remaining = principal − Σ payments`, không có cột lãi, không có lịch tính. `BF-DEBT-04` (v2.0+) **chưa có** và **phải mở lại ADR này trước khi viết** — xem "Hệ quả" | [domain_model.md](../domain_model.md) § "Cố tình KHÔNG có"; `BR-01` |
| 5 | App có **huy động vốn cộng đồng / tổ chức hụi-họ** không? | **Không** | Mô hình dữ liệu là **nợ song phương**: `Contact` · `Debt` · `Payment`. Không có quỹ chung, không có vòng, không có thành viên góp. Một `Payment` cũng không trải trên nhiều khoản (`domain_model.md`) | ADR-0001 (hai bảng debts + payments); A6 hàng "Huy động vốn" |
| 6 | App có **theo dõi / báo cáo tín dụng** không? | **Không** | Không kết nối CIC hay tổ chức thông tin tín dụng nào, không chấm điểm, không công khai ai nợ ai. Sổ là của **một** người và chỉ người đó thấy | ADR-0003; `BR-23`; review § 9 hàng "Công khai người nợ" |
| 7 | App có **đòi nợ thuê / liên hệ người thân của người nợ** không? | **Không** | Hai kênh nhắc duy nhất: `BF-RMD-01` nhắc **chính người dùng** trên máy họ; `BF-RMD-02` là phiếu người dùng **tự tay** gửi, một phiếu một khoản (`BR-27`). Không có kênh SMS/gọi tự động — `BF-CT-02` **đã bỏ** 2026-09-05 (`F-004`) | `BR-27`; [permissions-manifest.md](../permissions-manifest.md) — `SEND_SMS` thuộc nhóm *phải vắng mặt* |
| 8 | App có phải **ngân hàng / đầu tư / tiền mã hoá** không? | **Không** | Không có gì để nói thêm: không tài khoản, không số dư thật, không thị trường | — |

### Bằng chứng kỹ thuật — thứ mạnh hơn mọi lập luận

Merged manifest của bản đã upload chỉ có ba quyền, và **không có
`android.permission.INTERNET`**:

```
android.permission.POST_NOTIFICATIONS
android.permission.VIBRATE
com.soghino.so_ghi_no.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
```

Một app không có quyền INTERNET **về mặt kỹ thuật không thể** là bên cho vay,
ví, cổng thanh toán, sàn, hay dịch vụ chuyển tiền — nó không nói chuyện được với
máy chủ nào. `pubspec.yaml` không có thư viện mạng hay thanh toán nào. Bảng
quyền và cách kiểm lại nằm ở [permissions-manifest.md](../permissions-manifest.md).

## Lý do

1. **Đúng bản chất.** App là một cuốn sổ. Mọi thứ nó "biết" về một khoản nợ là
   do người dùng gõ vào. Nó không có thẩm quyền, không có tiền, không có đối
   tác thứ ba nào.
2. **Khai "Không" là khai thật, và có bằng chứng.** Không phải chọn câu trả lời
   dễ; là chọn câu trả lời mà manifest chứng minh được. Nếu một ngày manifest
   không chứng minh được nữa (xuất hiện `INTERNET`), câu trả lời phải đổi.
3. **Tick nhầm một ô là tự đưa mình vào bộ chính sách không thuộc về mình.**
   Thẻ *Khoản vay* nghe hợp với "app ghi nợ", nhưng nó mô tả *người cho vay*,
   không mô tả *người ghi sổ*. Chọn nó là mâu thuẫn với khai báo Financial
   features vừa gửi, và có thể kéo app vào chính sách app cho vay cá nhân.
4. **Một chỗ để hỏi.** Mỗi lần thêm tính năng chạm tiền, người làm cần đối
   chiếu một bảng, không phải đọc lại ba file.

## Hệ quả

- **Bốn tính năng phải mở lại ADR này trước khi viết `BF-*`**, vì mỗi cái có thể
  đổi một dòng trong bảng trên:
  - `BF-DEBT-04` — lãi suất (hàng 4). Lãi trên khoản nợ *ghi lại* giữa hai
    người quen không tự nó biến app thành bên cho vay, nhưng nó **đưa app tới
    gần** Bộ luật Dân sự 2015 Điều 468 (trần lãi 20%/năm, cấm lãi nhập gốc trừ
    khi có thoả thuận) và tới câu hỏi "app có tính phí trả chậm không". ADR
    riêng cho lãi ([0005-interest-model.md](0005-interest-model.md)) phải trả
    lời câu đó, và khai báo Financial features phải rà lại **trước khi upload**
    bản chứa nó. **Cập nhật 2026-09-21**: phạm vi `BF-DEBT-04` rộng hơn lúc viết đoạn này —
    thêm lãi kép, lãi quá hạn suất riêng và **ba loại phí** (trả trước hạn, phạt chậm, bảo
    hiểm); xem [0005](0005-interest-model.md) § "Sửa đổi 2026-09-21". Hàng 4 phải đọc lại với
    phạm vi mới (chủ dự án rà, không chặn spec/code, chặn upload).
    **Cập nhật 2026-09-22**: chủ dự án đã rà lại hàng 4 với phạm vi nâng cao trước khi
    upload `1.4.0+6` lên Closed testing (Alpha) — kết luận không đổi: lãi giữa hai người
    quen không tự nó biến app thành bên cho vay, giữ nguyên khai báo "Không cung cấp
    tính năng tài chính". Chưa rà lại lần nữa trước khi lên Production.
  - `BF-CT-02` — nhắc nợ qua SMS/gọi (hàng 7). **Đã bỏ 2026-09-05** (`F-004`).
    Nếu ai muốn hồi sinh ý đó, nó là một mã mới với ADR mới: chạm NĐ 91/2020
    (chống tin nhắn rác) và chính sách quyền SMS/Call log của Play — là P0 theo
    review § 9, và đổi bản chất app từ *ghi* sang *tác động* lên bên thứ ba.
  - `BF-OVW-04` — nhiều sổ. Không đổi hàng nào **nếu** mỗi sổ vẫn là của cùng
    một người trên cùng một máy. Nếu "sổ" bắt đầu có nghĩa là "người khác", hàng
    2 và 6 đổi.
  - **Bất kỳ thứ gì thêm `INTERNET`** — không phải tính năng tài chính theo
    định nghĩa, nhưng xoá luôn bằng chứng kỹ thuật của cả bảng. Là thay đổi
    kiến trúc (ADR-0003), không phải chi tiết feature.
- **Mỗi lần khai lại App content** (bản mới, hoặc Google đổi form): mở bảng
  này, đi từng hàng, và kiểm manifest bằng lệnh ở `permissions-manifest.md`.
  Nếu hàng nào không còn đúng, sửa ADR **trước**, sửa khai báo **sau**.
- **Chữ trên store và trong app phải khớp bảng này.** Listing không được dùng
  từ "cho vay" theo nghĩa app cấp tiền; đang dùng "ghi tiền cho vay" (người
  dùng cho vay, app ghi) — giữ nguyên cách dùng đó. Xem
  [../play-store-listing/](../play-store-listing/README.md).
- **Không phải bằng chứng pháp lý.** App không tự xưng là chứng cứ về khoản
  nợ; privacy site và listing đều nói dữ liệu không có bản sao ở đâu và xoá là
  mất. Giữ nguyên lập trường đó — nó là một phần của ranh giới (không phải dịch
  vụ chứng thực).

## Liên quan

- [0003-offline-only.md](0003-offline-only.md) — không mạng, không tài khoản:
  nền của toàn bộ bảng trên.
- [0006-third-party-personal-data.md](0006-third-party-personal-data.md) — câu
  hỏi kế tiếp mà một reviewer sẽ hỏi sau "có phải tính năng tài chính không":
  "dữ liệu của người nợ thì sao".
- [../release-checklist.md](../release-checklist.md) § A6 — bước khai thật trên
  Console, dẫn về đây.
- [../permissions-manifest.md](../permissions-manifest.md) — bằng chứng kỹ
  thuật và cách kiểm lại.
