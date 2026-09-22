# Requirements — `interest_advanced`

> **Nghiệp vụ**: [`BF-DEBT-04` — Lãi suất](../../docs/business_specs/BF-DEBT-04-lai-suat.md)
> **Phủ các tiêu chí** (lát cắt 2 — *lãi nâng cao*): `AC-DEBT-04-07`, `-24`, `-25`, `-42`,
> `-53`…`-59` (12 tiêu chí).
> **Đã có từ lát 1** (`specs/interest_core/`): mọi thứ còn lại của lãi cơ bản.
> **Để lại cho lát cắt sau**: `-26`…`-31`, `-38`, `-43` (phí, giải ngân) · `-32`…`-37`, `-39`
> (lịch trả).
>
> Sống ở `lib/features/interest_core/` (cùng thư mục lát 1 — cùng một khối giao diện lãi) và
> `utils/debt_calc.dart`. Không có folder `lib/features/interest_advanced/`: đó là **phần mở
> rộng** của khối lãi, không phải một tính năng riêng.

## Overview

Thêm **tầng nâng cao** của lãi (`BR-77`) sau **một nút** ở thẻ Lãi suất: *lãi kép* (nhập lãi vào
gốc mỗi tháng tròn, có ô xác nhận thoả thuận), *lãi quá hạn suất riêng*, và mốc bắt đầu tính
*từ hạn trả* (lãi phạt trễ). Người dùng không mở nút này vẫn lưu được một khoản hoàn chỉnh —
mặc định của mọi mục nâng cao là hành vi của lát 1 (`BR-77` (a)).

**Dừng ở lãi.** Phí, giải ngân và lịch trả là hai lát sau và sẽ thêm hai nhóm vào **chính màn nâng
cao này**. Lát này chỉ dựng màn với nhóm *Lãi nâng cao*.

Đảo một quyết định cũ có chủ đích: `ADR-0005` Q1 từng loại lãi kép; nay được thêm lại kèm điều
kiện xác nhận thoả thuận (`BR-65`, xem ADR § "Sửa đổi 2026-09-21").

## User Stories

- Là **người cho vay có thoả thuận nhập lãi vào gốc**, tôi muốn **chọn lãi kép** để **số app tính
  khớp thoả thuận**, và bị **hỏi xác nhận** để **không lỡ chọn nhầm một thứ có thể vô hiệu**.
- Là **người dùng**, tôi muốn **đặt lãi suất riêng cho thời gian quá hạn** để **ghi đúng khoản có
  lãi phạt trễ cao hơn lãi trong hạn**.
- Là **người dùng**, tôi muốn **chỉ tính lãi từ sau hạn trả** để **ghi khoản không lãi trong hạn,
  chỉ phạt khi trễ**.
- Là **người dùng thường**, tôi muốn **không thấy những tuỳ chọn này** cho tới khi tôi mở ra, để
  **ghi khoản 2%/tháng vẫn nhanh như cũ**.

## Acceptance Criteria (EARS)

Chiều nợ: mọi `REQ` áp dụng cho cả `lend` và `borrow` như nhau; `debt_calc` không đọc `direction`.

### Tính lãi (`debt_calc`)

**REQ-1**: WHILE khoản có cách *có nhập gốc*, lãi mỗi ngày SHALL tính trên **gốc còn lại cộng lãi
đã nhập gốc chưa trả**; lãi tới mỗi **tháng tròn** (30 ngày theo quy ước 30/360, kể từ mốc bắt đầu
tính) SHALL được **nhập vào gốc**, còn phần lẻ chưa đủ một tháng thì chưa nhập (`BR-65`).

**REQ-1.1**: WHEN có lần trả THEN hệ thống SHALL trả **lãi đã nhập gốc trước, rồi lãi chưa nhập,
rồi gốc** (`BR-56`, `EC-19`); phần lãi đã trả SHALL không nhập gốc nữa.

**REQ-1.2**: IF cách tính là *cố định* THEN hệ thống SHALL **không** cho bật lãi kép — bất biến ở
model và ở màn hình (`BR-65`).

**REQ-2**: WHERE khoản có **lãi suất quá hạn riêng**, lãi từ **ngày sau hạn trả** trở đi SHALL tính
theo lãi suất đó (theo cùng cách tính đã chọn); ngày đến hạn **hôm nay** SHALL chưa tính lãi quá hạn
(`BR-66`, `BR-20`). IF để trống THEN toàn bộ tiếp tục theo lãi suất trong hạn.

**REQ-3**: WHERE mốc bắt đầu tính là **từ hạn trả**, lãi SHALL bằng 0 cho tới hết ngày hạn trả và
chạy từ ngày sau đó; các lần trả **trước hạn** SHALL trừ vào gốc mà không sinh lãi (`BR-59`, `AC-07`).

**REQ-3.1**: IF mốc là *từ hạn trả* THEN khoản SHALL có hạn trả — không có thì **không lưu** và nói rõ
(`BR-11`, `AC-57`); và SHALL **không** có lãi suất quá hạn riêng, vì lãi suất duy nhất đã là lãi quá
hạn (`BR-66`, `AC-55`). Đổi mốc sang *từ hạn trả* SHALL bỏ lãi quá hạn đã nhập.

**REQ-4**: Kết quả SHALL dùng chung một cơ chế đếm thời gian và làm tròn của lát 1: một chia nguyên
mỗi đoạn (`BR-54`), đoạn cắt tại **mỗi ranh giới** (tháng tròn, ngày hạn trả, ngày trả) nên cộng
lại **khớp**; khoản không dùng tuỳ chọn nào SHALL cho **cùng từng số** với lát 1 (hồi quy).

### Nhập & lưu

**REQ-5**: Ở thẻ Lãi suất, WHILE lãi suất > 0, hệ thống SHALL hiện **một nút "Tuỳ chọn nâng cao"** mở
**màn riêng**; WHILE lãi 0% SHALL không hiện nút (`BR-77`(b)). Màn có nhóm *Lãi nâng cao* gồm: lãi
kép (kèm ô **xác nhận thoả thuận nhập gốc**, bắt buộc), lãi quá hạn riêng (cùng đơn vị tháng/năm,
`BR-64`), mốc bắt đầu tính.

**REQ-5.1**: IF người dùng bật lãi kép mà **chưa** tick xác nhận THEN hệ thống SHALL **không lưu** và
nói rõ; SHALL hiện **cảnh báo** lãi trên lãi có thể không đòi được theo luật và *app không tư vấn
pháp luật* — cảnh báo, **không chặn** (`BR-65`, `BR-58`).

**REQ-5.2**: WHILE lãi suất quá hạn quy ra **năm** vượt 20% (hằng có tên của lát 1) THEN hệ thống SHALL
hiện cảnh báo **nêu rõ đó là lãi quá hạn**, vẫn cho lưu (`BR-66`, `AC-56`).

**REQ-5.3**: Lựa chọn không hợp lệ SHALL **hiện mờ kèm lý do**, không biến mất (`BR-77`).

**REQ-6**: Khi tầng nâng cao đóng, hệ thống SHALL vẫn hiện **chip tóm tắt từng mục đang bật** và **số
mục đang bật** cạnh nút; thứ đã bật SHALL không bao giờ bị ẩn, kể cả khi mở lại khoản để sửa
(`BR-77`(c), `AC-42`). Mặc định của mọi mục = hành vi lát 1.

**REQ-7**: Xem trước ở thẻ Lãi suất SHALL phản ánh các tuỳ chọn: lãi kép (lãi cả kỳ lớn hơn lãi đơn),
lãi quá hạn (chỉ đoạn sau hạn), *từ hạn trả* (nói **chưa có lãi trước hạn** và hiện lãi một tháng
sau hạn) — vẫn qua `DebtCalc`, không tính ở widget (rule 2).

**REQ-8**: Sau **lần trả đầu tiên**, hệ thống SHALL **không cho đổi** lãi kép, lãi quá hạn và mốc
(cùng lãi suất, đơn vị, cách tính), hiện chúng chỉ đọc kèm lý do (`BR-59`, `EC-06`, `AC-58`).

### Dữ liệu & sao lưu

**REQ-9**: Hệ thống SHALL **bump `_version` lên 3** kèm nhánh `onUpgrade` thêm 4 cột vào
`interest_terms` (`compound`, `starts_from`, `overdue_rate_ppm`, `overdue_rate_unit`) với **mặc định
= hành vi lát 1** — dữ liệu đang có giữ nguyên (rule 6). Bảng của cài mới SHALL giống hệt bảng đã
nâng cấp.

**REQ-9.1**: File sao lưu SHALL mang các khoá mới **chỉ khi khác mặc định**; file thiếu khoá SHALL
nhập được với mặc định; giá trị sai SHALL bị từ chối cả file (`AC-59`, `EC-11`). `backupFormatVersion`
**giữ 2**: chưa có bản phát hành nào dùng `format` 2 (ghi lý do ở code).

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-1.1 | `AC-DEBT-04-24`, `-53` | BR-65, BR-56, EC-19 |
| REQ-1.2 | `AC-DEBT-04-54` | BR-65 |
| REQ-2 | `AC-DEBT-04-25` | BR-66, BR-20 |
| REQ-3, REQ-3.1 | `AC-DEBT-04-07`, `-55`, `-57` | BR-59, EC-21 |
| REQ-4 | `AC-DEBT-04-24`, `-25`, `-07` | hồi quy: `AC-01`…`-23` giữ nguyên |
| REQ-5, REQ-5.3 | `AC-DEBT-04-42`, `-54`, `-55` | BR-77 |
| REQ-5.1 | `AC-DEBT-04-24` | BR-65 (xác nhận) |
| REQ-5.2 | `AC-DEBT-04-56` | BR-66 |
| REQ-6 | `AC-DEBT-04-42` | BR-77(c) |
| REQ-7 | `AC-DEBT-04-24`, `-25`, `-07` | xem trước dùng cùng công thức |
| REQ-8 | `AC-DEBT-04-58` | EC-30 |
| REQ-9, REQ-9.1 | `AC-DEBT-04-59` | rule 6, EC-11 |

## Out of Scope

- **Phí, giải ngân, lịch trả** — lát 3, 4. Màn nâng cao chỉ có nhóm lãi ở lát này.
- **Chuỗi kỳ trễ** (`BR-75`): lãi quá hạn ở lát này chỉ tính **sau hạn trả cuối**; kỳ trễ của lịch thuộc
  lát 4.
- Lãi kép **kết hợp** phương thức trả có lịch: không xảy ra ở lát này (chưa có lịch); ràng buộc
  `BR-71` (kép chỉ trả tự do) thuộc lát 4.
- Chiều nợ, trả một phần, trả dư, đến hạn hôm nay: phủ ở `REQ-1.1`, `REQ-2`, `REQ-3`; không nhánh riêng
  theo chiều nợ.

## Open Questions

Chủ dự án cho phép đi thẳng; chọn theo đề xuất, ghi lại:

1. 🟡 **Trả lãi nào trước trong lãi kép** — `BR-65`/`EC-19` nói "cả phần đã nhập gốc lẫn chưa nhập" mà
   không nói thứ tự. Chọn: **phần đã nhập gốc trước** (cũ nhất trước, và làm gốc tính lãi giảm sớm nhất —
   có lợi người nợ). Thêm vào `BR-65` khi xong lát này.
2. 🟡 **Tháng tròn của lãi kép đếm từ đâu** — chọn: từ **mốc bắt đầu tính** (ngày phát sinh, hoặc ngày hạn
   trả nếu mốc là *từ hạn trả*), theo cùng số ngày 30/360 của lát 1.
3. 🟡 **Xoá hạn trả khi mốc là *từ hạn trả*** — chọn: **chặn lưu** (`REQ-3.1`), không âm thầm đổi mốc.
4. 🟡 **Lãi quá hạn khi khoản có mốc *từ hạn trả*** — chọn: **bỏ ô**, xoá giá trị đã nhập (`REQ-3.1`).
5. 🟡 **`backupFormatVersion` giữ 2** (`REQ-9.1`). Nếu bản có `format` 2 đã tới tay tester thì phải bump —
   chủ dự án xác nhận trước khi upload.
