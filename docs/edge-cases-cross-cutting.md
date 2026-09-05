# Edge case xuyên tính năng — app *đã định* cư xử thế nào

Mỗi `BF-*` có mục 6 (Edge Cases) của riêng nó. File này gom những tình huống
**cắt ngang nhiều tính năng** — thời gian, tiền biên, dữ liệu mất giữa chừng,
file — thành các câu chuyện ngắn, để khi có bug *"ơ, lúc X thì sao"* người sửa
mở một file và biết app **đã quyết** làm gì, thay vì đoán rồi sửa theo ý mình.

Quy ước:

- **Cite** dẫn về luật (`BR-*`) hoặc edge case (`BF-* EC-nn`) — nguồn sự thật
  vẫn ở đó; file này chỉ chỉ đường. Nếu hai chỗ lệch, **file gốc đúng**, sửa
  file này.
- **Đã test?** — tên test (trong `test/`) chứng minh hành vi. `Chưa` nghĩa là
  hành vi được spec nhưng chưa có test gọi tên nó → ứng viên cho lần thêm test
  kế tiếp. `n/a` = không test được bằng `flutter test`.
- Ngày tạo 2026-09-05, từ task T-015 của review 2026-08-29. Khi thêm một `EC`
  chạm ≥ 2 tính năng, thêm một dòng ở đây.

## A. Thời gian và ranh giới ngày

| # | Câu chuyện | App sẽ làm gì | Cite | Đã test? |
|---|---|---|---|---|
| A1 | Khoản đến hạn **hôm nay**. Người dùng mở app lúc 23:00 | *Sắp tới hạn, còn 0 ngày*. **Chưa** quá hạn. Ngày mai mới quá hạn | `BR-20`; `BF-DEBT-03` EC-01 | `debt_calc_test` "hạn trả ĐÚNG HÔM NAY -> chưa quá hạn"; `debt_calc_due_soon_test` "AC-DEBT-03-02" |
| A2 | App **đang mở** lúc 23:58, để đó qua 00:30 | Badge/bộ lọc đổi **tự động** khi qua nửa đêm — không cần mở lại app. `currentDateProvider` có timer tới 00:00:01 và `refresh()` khi resume | `BF-DEBT-03` EC-08; `BF-OVW-03` EC-09; `BF-OVW-01` EC-08 | `ledger_summary_test` "due today becomes overdue tomorrow" (đổi ngày, không đổi giờ thật). Timer nửa đêm: **Chưa** (cần fake clock) |
| A3 | Ghi nợ lúc 23:58, `date` là hôm nay; 2 phút sau đã là hôm sau | `date` giữ 23:58-ngày-hôm-đó (`yyyy-MM-dd` theo giờ máy lúc ghi). Không có "đồng bộ" nào để lệch với. Đúng như người dùng thấy trên đồng hồ | Rule 12 `CLAUDE.md`; review G-17 | n/a (hành vi định nghĩa, không có nhánh) |
| A4 | Trả **hết** nhưng **muộn** 10 ngày | Không quá hạn, không sắp tới hạn — đã tất toán thì thoát mọi cảnh báo hạn. Không có nhãn "đã trả muộn" | `BR-16`; `BF-DEBT-03` EC-06; `BF-OVW-03` EC-06 | `debt_calc_due_soon_test` "a debt settled late is neither overdue nor due soon"; "AC-DEBT-03-06" |
| A5 | Trả **dư** một khoản sắp tới hạn | Tất toán → thoát cảnh báo hạn. `remaining` **âm**, không kẹp | `BR-15`, `BR-16`; `BF-DEBT-03` EC-05 | `debt_calc_test` "trả dư cũng thoát cảnh báo hạn"; "TRẢ DƯ -> ... không bị kẹp về 0" |
| A6 | Hạn trả **đúng 7 ngày** nữa | **Là** sắp tới hạn (`<=`, không `<`). Cửa sổ 7 ngày là hằng số, không cấu hình | `BR-37`; `BF-DEBT-03` EC-02 | `debt_calc_due_soon_test` "the window is seven days, and that is a fixed constant" |
| A7 | Quá hạn **400 ngày** | Vẫn chỉ là *quá hạn N ngày*. Không có bậc "quá hạn rất lâu", không đổi màu | `BF-DEBT-03` EC-09 | `debt_calc_test` "hạn hôm qua thì quá hạn 1 ngày" (biên dưới); biên lớn: **Chưa** |
| A8 | Ghi bù sổ cũ: hạn trả **đã qua** ngay lúc tạo | Hợp lệ, quá hạn ngay, **không cảnh báo** — ghi bù là việc thật | `BF-DEBT-01` EC-05, AF-02 | `debt_entry_validation_test` (kiểm không chặn): **Chưa** gọi tên rõ |
| A9 | Hạn trả **trước** ngày phát sinh | Cảnh báo (gần chắc nhập lẫn), **cho lưu** nếu xác nhận | `BF-DEBT-01` EC-04 | `debt_entry_validation_test` |
| A10 | Ngày trả **ở tương lai** | Cho lưu, và **tính ngay** vào đã trả. Không có trạng thái "đã hẹn" | `BF-PAY-01` EC-05 | **Chưa** |
| A11 | Người dùng bay sang Nhật (lệch múi giờ) | Mọi ngày theo giờ máy **đang dùng**. Thông báo nhắc hạn nổ 8:00 sáng **ở nơi đang ở**. Không có múi giờ "gốc" của khoản nợ | `BF-RMD-01` EC-09; rule 12 | `reminder_schedule_test` (giờ địa phương): một phần; đổi múi giờ giữa chừng: n/a |
| A12 | Người dùng **đổi giờ máy về 3 ngày trước** rồi ghi nợ | `date` là ngày ảo (quá khứ); quá hạn/sắp tới hạn tính theo ngày ảo đó. **App không phát hiện, không cảnh báo.** Không có server để đối chiếu → là **giới hạn local-only đã chấp nhận** (X-09, T-016 hướng C — xem ghi chú dưới bảng) | Rule 12; review G-13; `BF-DEBT-01` EC-05 (không phân biệt "ghi bù" với "đổi giờ") | n/a — không phân biệt được với A8 bằng dữ liệu |
| A13 | Tắt máy qua đêm, sáng mở lại | Timer nửa đêm có thể **không nổ** (process bị treo). `refresh()` chạy khi app resume → ngày đúng ngay khi thấy màn hình | `CurrentDateNotifier.refresh` docstring | **Chưa** (cần test lifecycle) |

> **Về A12 / X-09 (T-016)** — đề xuất chốt **hướng C**: không thêm cảnh báo, không
> thêm EC, chỉ ghi ở đây. Lý do: (1) app **không thể** phân biệt "đổi giờ máy"
> với "ghi bù sổ cũ" (A8) — cả hai đều là một `date` trong quá khứ, và A8 là
> use case được spec ủng hộ; (2) cảnh báo "giờ máy có vẻ lạ" cần một mốc so
> sánh, mốc duy nhất là `createdAt` lần mở trước — sai khi người dùng thật sự
> không mở app 3 tuần; (3) người đổi giờ máy về quá khứ là người **cố ý**, và
> đây là sổ của chính họ. Nếu chủ dự án muốn hướng A (một câu trong Cài đặt),
> câu đó là *"App dùng giờ máy của bạn để ghi ngày."* — đủ, và không cần test.

## B. Tiền ở biên

| # | Câu chuyện | App sẽ làm gì | Cite | Đã test? |
|---|---|---|---|---|
| B1 | Nợ 500k, trả 700k | Cảnh báo dư 200k, **cho lưu**. `remaining = −200.000`, hiện dấu trừ U+2212. Khoản tất toán. Tổng phải thu **không** trừ 200k của người khác | `BR-15`, `BR-22`; `BF-PAY-01` EC-02; `BF-OVW-01` EC-05 | `debt_calc_test`, `payment_math_test`, `money_text_test` "số âm dùng U+2212", `ledger_summary_test` "số âm KHÔNG bị trừ vào tổng" |
| B2 | Trả **đúng bằng** số còn lại | Tất toán, còn 0, không cảnh báo | `BF-PAY-01` EC-01 | `payment_math_test` "payment bằng remaining -> settled, còn 0" |
| B3 | Nợ 3 khoản, khách đưa 200k "trừ chung" | **Không có** cấn chung. Một `Payment` thuộc đúng một `Debt`; người dùng ghi 3 lần trả, hoặc dùng *tất toán nhiều khoản* nếu trả **hết** cả 3 | `BR-13`; `domain_model.md` § "Cố tình KHÔNG có"; `BF-PAY-02` EC-01 | n/a (không có nhánh); `settle_confirm_dialog_test` cho PAY-02 |
| B4 | Sửa gốc **xuống dưới** tổng đã trả | Thành trả dư (âm), cảnh báo, cho lưu — thường là dấu hiệu sửa nhầm chỗ | `BF-DEBT-02` EC-01 | `principal_change_status_test` "hạ gốc thành tất toán..." |
| B5 | A nợ tôi 3tr, tôi nợ A 5tr | Hiện **cả ba**: phải thu 3tr · phải trả 5tr · ròng −2tr. Hai khoản **vẫn sống**, không tự bù | `BR-21`; `BF-OVW-02` EC-02 | `contact_totals_boundaries_test`; `ledger_summary_test` "net âm khi người dùng nợ nhiều hơn" |
| B6 | Số ròng của A **= 0** do bù trừ vừa khít | Không phải "sạch nợ": vẫn hai khoản sống; xoá A vẫn phải nêu **cả hai** con số | `BF-OVW-02` EC-02; `BF-CT-01` EC-04 | `delete_contact_dialog_test`; `contact_totals_boundaries_test` |
| B7 | Số tiền **hàng chục tỷ** | Lưu bình thường (`int` 64-bit). Dòng hiển thị co/cắt, không tràn | `BF-DEBT-01` EC-03; `BF-OVW-01` EC-06 | `amount_line_layout_test` |
| B8 | Nhập **1 đồng** | Hợp lệ — biên dưới, không phải "vô lý" | `BR-02` | `debt_entry_validation_test` "1 đồng là HỢP LỆ" |
| B9 | Xoá lần trả làm khoản từ tất toán quay về **còn nợ**, và nó đã quá hạn | Quá hạn hiện lại ngay. Không có gì "nhớ" là đã từng tất toán | `BR-18`; `BF-PAY-01` EC-07 | `principal_change_status_test` "settled -> partial (BR-18)" |

## C. Dữ liệu biến mất giữa chừng

| # | Câu chuyện | App sẽ làm gì | Cite | Đã test? |
|---|---|---|---|---|
| C1 | Form ghi nợ đang mở; đối tác bị xoá ở nơi khác | Lưu → báo *đối tác không còn*; **giữ** dữ liệu đã điền để chọn lại | `BF-DEBT-01` EC-07; `BF-DEBT-02` EC-07 | **Chưa** (chỉ có `payment_orphan_guard_test` cho PAY) |
| C2 | Form trả đang mở; khoản nợ bị xoá | Lưu → báo lỗi; **không tạo lần trả mồ côi** | `BF-PAY-01` EC-06 | `payment_orphan_guard_test` |
| C3 | Đang tích chọn tất toán; một khoản bị xoá | Tạo payment cho các khoản còn; khoản mất bị bỏ qua + báo | `BF-PAY-02` EC-07 | **Chưa** |
| C4 | Đang xem sổ của A; A bị xoá | Màn hình phải thoát/hiện rỗng, không giữ dòng chết | `BF-OVW-02` EC-08; `BF-OVW-03` EC-10 | `contact_ledger_screen_test`: một phần |
| C5 | Xoá đối tác còn nợ | Hộp xác nhận nêu **số khoản + tổng tiền** (cả hai chiều nếu có). Cascade xoá debts + payments. **Không hoàn tác.** Cứu duy nhất: file đã xuất trước đó | `BF-CT-01` EC-03/04; `BR-23`, `BR-24`; rule 10 | `delete_contact_dialog_test` |
| C6 | App **crash** ngay sau bấm Lưu | sqflite đã ghi (một transaction). Mở lại → đúng số. Không có "ghi dở" | `BR-32` (nhập); review E-01 | n/a |
| C7 | Bấm Lưu **hai lần** nhanh | Nút vô hiệu từ lần bấm đầu (`_saving`/`_busy`), bật lại sau xong/lỗi. Đúng **một** bản ghi. Đã rà 5 màn ghi/sửa | Review G-02; T-007 kết luận | **Chưa** có test spam-tap gọi tên (hành vi có, test không) |

## D. File xuất / nhập

| # | Câu chuyện | App sẽ làm gì | Cite | Đã test? |
|---|---|---|---|---|
| D1 | Nhập file **từ bản app mới hơn** | Từ chối, nói *cần cập nhật app*. Không đoán | `BF-EXP-02` EC-03 | `backup_codec_test` "a file from a newer format tells the user to update" |
| D2 | File **bị cắt ngang** (copy dở) | Từ chối cả file; **không ghi gì** — kiểm hết trước, ghi một lần | `BR-32`; `BF-EXP-02` EC-08 | `backup_repository_test` "EC-08 — truncated text is refused, and nothing is partial" |
| D3 | File có `remaining` viết tay | **Bỏ qua** trường dẫn xuất, tính lại từ gốc + lần trả | `BR-18`; `BF-EXP-02` EC-02 | `backup_codec_test` |
| D4 | File có tiền `.0` | Từ chối — không làm tròn im lặng | `BR-33`; `BF-EXP-02` EC-04 | `backup_codec_test` "rejects a .0 double too" |
| D5 | Nhập lại sổ khi đang có **thông báo hẹn** | Huỷ sạch lịch cũ, hẹn lại từ đầu — mã khoản nợ đã đổi hết | `BF-RMD-01` EC-06 | `reminder_schedule_test`: một phần |
| D6 | Xuất **nhiều lần** | Mỗi lần một file riêng, tên có ngày. File là **snapshot** — giữ file cũ là cách duy nhất xem lại lịch sử sửa sổ (không có audit log) | `BF-EXP-01` EC-07; review F-009; T-014 | n/a |
| D7 | Đổi máy, quên xuất trước khi gỡ app | **Mất sạch, không cứu được.** Cảnh báo đã ở Cài đặt từ lần mở đầu | `BR-24`; `BF-SET-01` AC-05 | `settings_screen_test` (có câu cảnh báo) |
| D8 | Cài đặt được ghi bởi bản app mới hơn (downgrade) | Giá trị không hiểu → mặc định, không hỏng | `BF-SET-01` EC-03 | `settings_repository_test` "bảng rỗng -> giá trị mặc định" (gần) |

## E. Người thứ ba và kênh ra ngoài

| # | Câu chuyện | App sẽ làm gì | Cite | Đã test? |
|---|---|---|---|---|
| E1 | Sửa số nợ **sau khi** đã gửi phiếu nhắc | Phiếu cũ ở máy người nhận giữ số cũ; sổ có số mới. App không thu hồi, không cảnh báo. Chấp nhận (P3) | Review G-05; `BR-27` | n/a |
| E2 | Tạo phiếu cho khoản đã **trả dư** | Không cho tạo; nói rõ *đã trả dư 200k* | `BF-RMD-02` EC-02 | `reminder_slip_test` "AC-RMD-02-02 — an overpaid debt produces no slip" |
| E3 | Phiếu cho khoản **trả một phần** | Số đòi = **còn lại**; hiện gốc · đã trả · còn lại; QR mang số còn lại | `BF-RMD-02` EC-01 | `reminder_slip_test` |
| E4 | Chia sẻ phiếu **nhầm chat** | App không biết và không thể biết. Phiếu chỉ mang **một** khoản của **một** người — thiệt hại bị giới hạn bởi thiết kế | `BR-27` (c) | n/a |
| E5 | Người trong sổ yêu cầu **xoá thông tin của họ** | Người dùng xoá đối tác (C5) — xoá trọn. File đã xuất trước đó người dùng phải tự xoá | ADR-0006 § 3 | `delete_contact_dialog_test` cho phần trong app |
| E6 | Người dùng tắt thông báo ở **Cài đặt hệ thống** | App không dò, không cảnh báo; công tắc trong app vẫn bật, OS không hiện | `BR-41`; `BF-RMD-01` EC-08 | `reminder_section_test`: một phần |

## Danh sách "Chưa" — ứng viên test kế tiếp, theo giá trị

1. **A2/A13** — timer nửa đêm + `refresh()` khi resume (fake clock). Chỗ đã sai
   một lần (2026-08-22).
2. **C7** — spam-tap nút Lưu ở `payment_form_sheet` và `debt_entry_screen`
   (hành vi có, chưa có test giữ nó).
3. **C1/C3** — orphan guard cho DEBT và PAY-02 (PAY-01 đã có mẫu).
4. **A10** — ngày trả tương lai tính ngay vào đã trả.
5. **A7** — quá hạn rất lớn không đổi nhãn (test rẻ).
