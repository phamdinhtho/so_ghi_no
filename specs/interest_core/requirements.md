# Requirements — `interest_core`

> **Nghiệp vụ**: [`BF-DEBT-04` — Lãi suất](../../docs/business_specs/BF-DEBT-04-lai-suat.md)
> **Phủ các tiêu chí** (lát cắt 1 — *lãi cơ bản*): `AC-DEBT-04-01`…`-06`, `-08`…`-23`,
> `-40`, `-41`, `-44`…`-52` (đủ 33 tiêu chí).
> **Để lại cho lát cắt sau**: `-07` (mốc *từ hạn trả*) · `-24`, `-25` (lãi kép, lãi quá hạn) ·
> `-26`…`-31`, `-38` (phí, giải ngân) · `-32`…`-37`, `-39` (lịch trả) · `-42`, `-43` (tầng
> nâng cao — chưa có nội dung nên chưa có gì để ẩn/hiện).
>
> Đặt tên theo mẫu `all_settle`/`delete_settled`: phần riêng của lãi (ô nhập, chip kỳ hạn, xem
> trước, nút làm tròn) sống ở `lib/features/interest_core/`; nó phủ lên `debt_entry`,
> `debt_edit`, `contact_ledger`, `payment_entry`. Chốt chỗ đặt file ở `design.md`.

## Overview

Cho người dùng ghi **lãi suất** (tháng hoặc năm, mặc định 0%) cho một khoản nợ, với **kỳ hạn**
số tháng và **hai cách tính** — *giảm dần theo nợ hiện tại* hoặc *cố định trên dư nợ ban đầu*.
App tính **lãi tích luỹ đến hôm nay** như một giá trị **dẫn xuất**, giữ 4 số thập phân, tách
riêng khỏi gốc, có nút **làm tròn** ở kết quả cuối. Mỗi lần trả áp **lãi trước, gốc sau**.
Khoản để 0% (mặc định, và mọi khoản đang có) chạy **y hệt hôm nay**.

**Dừng ở lãi cơ bản**: mốc bắt đầu tính luôn là *từ ngày phát sinh*; chưa có lãi kép, lãi quá
hạn riêng, phí, giải ngân, lịch trả, và chưa có lối vào "tuỳ chọn nâng cao" (chưa có nội dung).
Vì sao tính năng tồn tại: xem `BF-DEBT-04`. Thiết kế dữ liệu: [ADR-0005](../../docs/adr/0005-interest-model.md),
ngoại lệ hẹp của tiền-là-`int`: [ADR-0002](../../docs/adr/0002-money-as-int.md).

Roadmap: **sau `BF-PAY-03`** ([roadmap_version.md](../../docs/roadmap_version.md)). ⚖️ **Chưa upload**
cho tới khi chủ dự án rà xong pháp chế và khai báo Play (ADR-0004 hàng 4).

## User Stories

- Là **người cho vay**, tôi muốn **ghi lãi 2,78%/tháng kỳ hạn 12 tháng cho một khoản** để
  **biết hôm nay người đó phải trả tôi bao nhiêu, gốc bao nhiêu, lãi bao nhiêu**.
- Là **người dùng**, tôi muốn **để lãi ở 0% mà không bị hỏi gì thêm** để **ghi những khoản
  không lãi nhanh như cũ**.
- Là **người dùng**, tôi muốn **tự kiểm lại số lãi bằng máy tính bỏ túi** để **không phải tin
  mù vào app** — nên tháng tròn phải ra đúng lãi tháng.
- Là **người dùng**, tôi muốn **chọn lãi cố định trên gốc ban đầu hoặc giảm dần theo gốc còn
  lại** để **ghi đúng thoả thuận của hai bên**.
- Là **người dùng**, tôi muốn **bấm làm tròn để ra số đồng nguyên** để **biết số tiền cần
  chuyển thật**, mà không làm sai số lãi bên dưới.

## Acceptance Criteria (EARS)

Đơn vị lãi: viết **"đơn vị vạn"** = 0,0001 đồng (`BR-54`). Chiều nợ: mọi `REQ` dưới đây áp dụng
cho **cả** `lend` (phải thu) **và** `borrow` (phải trả) như nhau (`BR-60`); chỗ nào hiện số thì
theo `MoneyText`, có dấu và nhãn chiều (rule 4).

### Nhập & lưu

**REQ-1**: WHILE form thêm/sửa khoản nợ đang mở, hệ thống SHALL hiện một ô **lãi suất** mặc
định **0**, đơn vị **Tháng**, và chọn được **Năm**.

**REQ-1.1**: IF lãi suất là 0 hoặc trống THEN hệ thống SHALL **không** hiện kỳ hạn, cách tính,
xem trước hay bất cứ thứ gì khác của tính năng lãi, và SHALL lưu khoản **không tạo điều khoản
lãi** — dữ liệu và mọi con số y hệt trước khi có tính năng này.

**REQ-2**: WHEN người dùng nhập lãi suất > 0 THEN hệ thống SHALL hiện: **kỳ hạn** (chip
`6 · 12 · 24 · 36 · 60` và ô nhập số tháng khác), **cách tính** (*giảm dần theo nợ hiện tại* — mặc
định — hoặc *cố định trên dư nợ ban đầu*), và **xem trước**.

**REQ-2.1**: IF lãi suất > 0 mà kỳ hạn trống, bằng 0 hoặc âm THEN hệ thống SHALL **không lưu**
và nói cần ghi hoặc chọn số tháng ≥ 1.

**REQ-2.2**: IF lãi suất ≤ 0, hoặc có hơn **4 số thập phân** của %, THEN hệ thống SHALL từ
chối tại ô nhập và **không** tự làm tròn thầm.

**REQ-2.3**: WHEN chọn hoặc nhập kỳ hạn N THEN hệ thống SHALL điền **hạn trả** = ngày phát sinh
cộng N tháng (tháng không có ngày đó thì lấy ngày cuối tháng) và hiện *"Đáo hạn dd/MM/yyyy"*.

**REQ-2.4**: IF người dùng sửa tay hạn trả THEN hệ thống SHALL giữ **đúng ngày họ nhập**, tính
lãi dự kiến theo hạn trả thực, và hiện kỳ hạn dạng *"≈ n tháng"*.

**REQ-3**: WHEN người dùng lưu khoản có lãi THEN hệ thống SHALL lưu **khoản nợ và điều khoản
lãi trong một giao dịch** — thành công cả hai, hoặc không gì cả.

**REQ-3.1**: IF khoản đã có ít nhất một lần trả THEN hệ thống SHALL **không cho đổi** lãi suất,
đơn vị lãi suất hoặc cách tính, và nói rõ lý do; IF chưa có lần trả nào THEN cho đổi và lãi được
tính lại từ đầu.

**REQ-4**: WHEN lãi suất quy ra **năm** vượt **20%/năm** (hằng có tên, kèm điều luật và ngày
kiểm) THEN hệ thống SHALL hiện **một** cảnh báo nêu BLDS 2015 Điều 468 và *"app không tư vấn
pháp luật"* — bằng token `error` (không phải đỏ/xanh của tiền) — nhưng **vẫn cho lưu**. IF ≤ 20%
THEN không cảnh báo.

**REQ-4.1**: 2,78%/tháng và 33,36%/năm SHALL cho **cùng kết quả**, và khoản hiện lại đúng
**đơn vị người dùng đã nhập**.

### Tính lãi (`debt_calc`)

**REQ-5**: Lãi tích luỹ SHALL là **giá trị dẫn xuất**, không lưu, tính trong `utils/debt_calc.dart`
(rule 2), bằng **kiểu riêng** đơn vị vạn (`int`, không `double`), phân biệt với đồng nguyên để
không bao giờ cộng nhầm.

**REQ-5.1**: Lãi SHALL đếm thời gian sao cho **mỗi tháng tròn kể từ ngày phát sinh = đúng lãi
tháng** (20.000.000đ × 2% = 400.000đ dù tháng 28 hay 31 ngày), **ngày lẻ = lãi tháng ÷ 30**, và
cộng hai đoạn liền nhau **bằng đúng** đoạn gộp (chọn quy ước đếm ở `design.md`).

**REQ-5.2**: WHILE ngày xem ≤ ngày phát sinh, lãi SHALL bằng 0, không âm.

**REQ-6**: WHILE khoản có cách *giảm dần*, lãi mỗi đoạn SHALL tính trên **gốc còn lại** của đoạn
đó; WHILE cách *cố định*, trên **gốc ban đầu** cho tới khi khoản tất toán hoặc trả dư.

**REQ-6.1**: WHILE chưa có lần trả nào, hai cách SHALL cho **cùng một số**.

**REQ-6.2**: Lãi SHALL **không** tính trên lãi: lãi mỗi ngày chỉ phụ thuộc gốc, không phụ thuộc lãi
đã tích luỹ.

**REQ-6.3**: WHILE khoản chưa tất toán, lãi SHALL **chạy tiếp cùng lãi suất sau kỳ hạn**; IF khoản
đã trả hết trước kỳ hạn THEN lãi **dừng** ở ngày trả hết.

**REQ-7**: WHEN có lần trả THEN hệ thống SHALL áp **lãi tích luỹ trước, gốc sau**: trả chỉ đủ lãi
thì gốc **không đổi**; trả vượt lãi thì phần vượt trừ gốc theo số chính xác.

**REQ-7.1**: IF tổng trả vượt cả gốc lẫn lãi THEN gốc SHALL là số **âm** (không kẹp về 0), lãi SHALL
**dừng** từ ngày đó, và có cảnh báo trả dư (`BR-15`).

**REQ-8**: Khoản có lãi SHALL chỉ **đã tất toán** khi số còn phải trả (gốc + lãi tích luỹ) **làm tròn
gần nhất về đồng** bằng 0; **trả dư** khi số đó **< 0**; **còn nợ** khi **> 0** — xét trên số đã làm
tròn **kể cả khi người dùng chưa bấm nút**. Khoản đã tất toán SHALL thoát mọi cảnh báo hạn kể cả
khi trả muộn (`BR-16`, `BR-19`).

**REQ-8.1**: Khoản **không** có điều khoản lãi SHALL đi qua đường tính **cũ nguyên vẹn** — mọi
`DebtCalc` hiện có SHALL cho **cùng kết quả từng bit** khi không có lãi (test hồi quy).

**REQ-8.2**: Xoá hoặc sửa một lần trả cũ SHALL làm lãi và gốc **tính lại từ đầu**; hộp xác nhận
xoá lần trả của khoản có lãi SHALL nói rõ việc đó đổi **cả số lãi**.

### Hiển thị

**REQ-9**: Lãi SHALL hiện **4 chữ số thập phân** (dấu `,`; nghìn dấu `.`; U+00A0 trước `đ`;
U+2212 cho số âm), qua bộ định dạng ở `utils/number_format.dart` (không tự viết tay).

**REQ-9.1**: WHILE nút **Làm tròn** bật, kết quả cuối SHALL hiện **đồng nguyên, làm tròn gần nhất
(từ 0,5 lên), một lần trên tổng**; tắt thì về 4 số thập phân. Nút là **trạng thái UI cục bộ**, một
công tắc chung cho mọi khoản có lãi trên màn, **không nhớ** giữa các lần vào; không lưu, không
đổi phép tính.

**REQ-10**: Màn chi tiết khoản có lãi SHALL hiện **gốc còn lại**, **lãi tích luỹ đến hôm nay**
(hai số riêng), **số tiền tất toán hôm nay** (gốc + lãi), **lãi dự kiến cả kỳ** và **tổng phải trả
khi đáo hạn** (nhãn *dự kiến* khi đã có lần trả), cùng chiều nợ bằng dấu + nhãn + mũi tên.

**REQ-10.1**: Mọi nơi hiện số còn lại của khoản có lãi (dòng khoản, chi tiết, phiếu nhắc nợ) SHALL
hiện **cả gốc lẫn lãi**, không bao giờ chỉ một tổng gộp (`BR-57`).

**REQ-10.2**: Tổng quan, số dư đối tác và các tổng khác SHALL gộp **gốc + lãi** của khoản chưa xong
**theo từng chiều**, giữ nguyên `BR-21`/`BR-22`: khoản đã tất toán không đóng góp, khoản trả dư
không trừ vào tổng.

### Thanh toán

**REQ-11**: WHEN mở form ghi lần trả cho khoản có lãi THEN số tiền SHALL điền sẵn bằng **số tiền
tất toán hôm nay đã làm tròn về đồng nguyên**, vẫn sửa được; cảnh báo trả dư (`BR-15`) SHALL xét
trên số đã làm tròn (`REQ-8`). Số tiền trả vẫn là `int` đồng (`BR-01`, `BR-02`).

**REQ-11.1**: WHEN tất toán nhiều khoản cùng lúc (`BF-PAY-02`) THEN mỗi khoản có lãi SHALL nhận lần
trả bằng số tiền tất toán hôm nay đã làm tròn, và tất cả thành **đã tất toán**.

**REQ-11.2**: Số tiền và mã QR trên phiếu nhắc nợ (`BF-RMD-02`) của khoản có lãi SHALL dùng số tiền
tất toán **đã làm tròn về đồng nguyên** (chuyển khoản chỉ nhận đồng nguyên), kèm bản chữ gồm **gốc,
lãi, tổng**.

**REQ-11.3**: Hộp xác nhận xoá nhiều khoản đã xong (`BF-DEBT-05`) SHALL nêu thêm **tổng lãi đã trả
theo từng chiều**; khoản có lãi chỉ vào lựa chọn khi đã xong theo `REQ-8`.

### Dữ liệu & sao lưu

**REQ-12**: Hệ thống SHALL thêm bảng `interest_terms` (0..1 với `debts`; xoá khoản thì xoá điều
khoản) và SHALL **bump `_version` lên 2 kèm nhánh `onUpgrade`** tạo bảng (rule 6): máy đã cài giữ
nguyên dữ liệu, mọi khoản cũ = không lãi. Không thêm cột vào `debts`.

**REQ-13**: File sao lưu SHALL mang thêm điều khoản lãi (`backupFormatVersion` → 2). File `format`
1 (không lãi) SHALL nhập được, mọi khoản thành không lãi; bản app cũ đọc file `format` 2 SHALL
**từ chối** với thông báo rõ (kiểm tra `format > backupFormatVersion` đã có).

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-1.1 | `AC-DEBT-04-01`, `-41` | BR-52, BR-77(b) |
| REQ-2 | `AC-DEBT-04-16`, `-40` | |
| REQ-2.1 | `AC-DEBT-04-16` | |
| REQ-2.2 | `AC-DEBT-04-52` | EC-18; AC bổ sung ở gate này |
| REQ-2.3, REQ-2.4 | `AC-DEBT-04-17`, `-45` | EC-13 |
| REQ-3 | `AC-DEBT-04-40` | lưu hoàn chỉnh, all-or-nothing |
| REQ-3.1 | `AC-DEBT-04-10` | AF-03, EC-06 |
| REQ-4, REQ-4.1 | `AC-DEBT-04-09`, `-22` | BR-58, BR-64 |
| REQ-5 | `AC-DEBT-04-18`, `-02` | ADR-0002 ngoại lệ hẹp |
| REQ-5.1, REQ-5.2 | `AC-DEBT-04-02`, `-13`, `-23` | BR-54 |
| REQ-6, REQ-6.1 | `AC-DEBT-04-19`, `-20`, `-21`, `-23` | BR-53 |
| REQ-6.2 | `AC-DEBT-04-03` | |
| REQ-6.3 | `AC-DEBT-04-50` | |
| REQ-7, REQ-7.1 | `AC-DEBT-04-04`, `-05`, `-06` | BR-14, BR-15, BR-56 |
| REQ-8 | `AC-DEBT-04-08`, `-44` | BR-61, BR-62 |
| REQ-8.1 | `AC-DEBT-04-01` | hồi quy — test quan trọng nhất |
| REQ-8.2 | `AC-DEBT-04-51` | |
| REQ-9, REQ-9.1 | `AC-DEBT-04-02`, `-15` | BR-62 |
| REQ-10, REQ-10.1 | `AC-DEBT-04-12`, `-17` | BR-57, BR-63 |
| REQ-10.2 | `AC-DEBT-04-11`, `-49` | BR-21, BR-22, BR-60 |
| REQ-11 | `AC-DEBT-04-44` | |
| REQ-11.1 | `AC-DEBT-04-48` | |
| REQ-11.2 | `AC-DEBT-04-12`, `-44` | |
| REQ-11.3 | `AC-DEBT-04-46` | |
| REQ-12 | `AC-DEBT-04-01`, `-14` | rule 6 |
| REQ-13 | `AC-DEBT-04-14`, `-47` | EC-11 |

Chiều nợ, trả một phần, trả dư, đến hạn hôm nay: phủ ở `REQ-6`…`REQ-8` và `REQ-10.2`.

## Out of Scope

- **Lãi kép, lãi quá hạn suất riêng, mốc *từ hạn trả*, phí, giải ngân, lịch trả, "tuỳ chọn nâng cao"** —
  các lát cắt sau của cùng `BF-DEBT-04`. Lát này không có lối vào nâng cao vì chưa có gì để ẩn.
- **Quá hạn**: badge quá hạn và cảnh báo hạn giữ nguyên `BR-19`/`BR-20`; lãi ở lát này **không** phụ
  thuộc quá hạn (mốc luôn từ ngày phát sinh). Chỉ đổi: "đã tất toán" nay xét cả lãi (`REQ-8`).
- **`BF-PAY-03` (chia một số tiền cho nhiều khoản, đang code 1/19)**: khoản **có lãi không tham
  gia** chia cho tới khi `BF-PAY-03` được cập nhật riêng — xem Open Questions #2.
- **Nhắc hạn theo từng kỳ** (`BF-RMD-01`): chưa có kỳ; để cùng lịch trả.
- Không thêm dependency, không gọi mạng (ADR-0003).

## Open Questions

Chủ dự án cho phép đi thẳng qua các gate; các câu dưới **chọn theo đề xuất, không chặn**, ghi lại để
dễ đổi:

1. ✅ **ĐÃ XONG** — `REQ-2.2` từng không trace về `AC-*` nào (`EC-18` thiếu tiêu chí). Đã thêm
   `AC-DEBT-04-52` vào `BF-DEBT-04`. Cùng lúc thêm `-44`…`-51` cho các hành vi khác lát đầu buộc phải
   làm mà BF chưa có tiêu chí (số tất toán, tổng quan, xoá lần trả cũ, sao lưu file cũ...).
2. 🟡 **`BF-PAY-03` với khoản có lãi**: chia tỉ lệ theo "số còn lại" thì lãi làm số đó đổi theo ngày.
   Chọn **loại khoản có lãi khỏi danh sách chia** (không sai số, không đụng code đang dở); nếu muốn
   chia cả khoản có lãi thì cần `AC` mới trong `BF-PAY-03`.
3. 🟡 **Gốc âm lẻ sau khi tất toán**: trả 1.001.235đ cho số chính xác 1.001.234,5678đ để gốc = −0,4322đ.
   Chọn: khi khoản đã tất toán (`REQ-8`) hiện gốc **0 đ**, không hiện `−0,4322`.
4. 🟡 **Quy ước đếm ngày** (`REQ-5.1`, `BR-54` để ngỏ): chốt ở `design.md`, dự kiến **30/360** vì nó cộng
   được (hai đoạn liền nhau bằng đoạn gộp).
5. 🟡 **Lát cắt này lớn** (đụng `debt_entry`, `debt_edit`, `contact_ledger`, `overview`, `reminder`,
   `payment_entry`, `all_settle`, `delete_settled`, `backup`). Giữ một `specs/` nhưng `tasks.md` chia
   theo tầng (data → calc → provider → UI) để mỗi task nhỏ và chạy được `flutter test`.
6. 🟡 `REQ-12` (cascade `interest_terms`) là hệ quả kỹ thuật của khoá ngoại — không có `AC` nghiệp vụ
   riêng, ghi nhận, không cần thêm.
