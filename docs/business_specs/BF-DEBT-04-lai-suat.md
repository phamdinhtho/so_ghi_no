# BF-DEBT-04 — Lãi suất

> **Version**: v2.0 (kéo sớm, sau `BF-PAY-03`) · **Trạng thái**: 🟡 **lát cắt 1 (lãi cơ bản) và lát 2 (lãi nâng cao: lãi kép, lãi quá hạn suất riêng, mốc từ hạn trả) code xong 2026-09-21** — `specs/interest_core/` (33 `AC-*`) và `specs/interest_advanced/` (12 `AC-*`); lát 3–4 (phí + giải ngân · lịch trả) **chưa làm**. **Chưa upload** trước khi chủ dự án rà xong khai báo Play và pháp chế (⚖️)
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`, `Payment`; mục "Cố tình KHÔNG có" **đổi** vì tính năng này

## 1. Business Goal

Nhiều khoản cho vay / đi vay giữa người quen có **thoả thuận lãi** ("1,5% một
tháng"). Hôm nay người dùng chỉ ghi được số gốc, nên phải tự nhẩm lãi ngoài app rồi
ghi tay thành một khoản khác — sổ lệch với thứ hai bên đã thoả thuận, và mỗi lần
hỏi "hôm nay tôi phải trả bao nhiêu" là một lần bấm máy tính.

Tính năng này cho người dùng **ghi lãi suất của một khoản** và để app **tính lãi
tích luỹ đến hôm nay**, tách rõ **gốc** và **lãi**, theo cách người dùng tự kiểm lại
được bằng máy tính bỏ túi. App **không** là bên cho vay và **không** phán thoả thuận
đúng hay sai luật — nó ghi và tính theo đúng điều người dùng đã nhập.

📌 Nguồn: yêu cầu của tester 2026-09-21. Câu "có tính lãi, mặc định 0" đã được chủ
dự án chốt từ review 2026-08-29 (`F-005`); hình dạng ở
[ADR-0005](../adr/0005-interest-model.md) (Accepted 2026-09-21).

📌 **Phạm vi chốt 2026-09-21 (chủ dự án)**: lãi **không bắt buộc, mặc định 0%** · nhập
theo **tháng hoặc năm** · **ba cách tính** (giảm dần · cố định · có nhập gốc/lãi kép) ·
**kỳ hạn** số tháng · **lãi quá hạn suất riêng** · **ba loại phí** (trả trước hạn · phạt chậm ·
bảo hiểm) · **số tiền giải ngân** · **lịch trả nợ theo kỳ** (trả gốc đều · trả góp đều) ·
**nút làm tròn** kết quả cuối, lãi giữ 4 số thập phân. Đây là **một tính năng nghiệp vụ lớn**;
khi tới `/spec-new` nên tách thành nhiều `specs/<lát cắt>/` (xem mục 10).

## 2. Preconditions

- Khoản nợ đã tồn tại (hoặc đang được tạo) — lãi là thuộc tính **của một khoản**,
  không phải của đối tác.
- Người dùng nhập được **lãi suất** và **đơn vị kỳ** của nó (xem mục 10).
- Người dùng ghi rõ hoặc chọn được **kỳ hạn vay theo số tháng** (`BR-63`) — **chỉ khi lãi
  suất > 0**; khoản để 0% (mặc định) không hỏi kỳ hạn.

## 3. Main Flow

1. Người dùng tạo khoản nợ (hoặc mở sửa khoản chưa có lần trả nào). Lãi suất **mặc định
   0% và không bắt buộc** (`BR-52`); muốn tính lãi thì người dùng nhập lãi suất **lớn hơn 0**.
2. Khi lãi suất > 0, người dùng **ghi rõ hoặc chọn kỳ hạn** theo số tháng (gợi ý 6 · 12 · 24 · 36 · 60, hoặc nhập số
   khác) (`BR-63`); hạn trả của khoản tự điền theo ngày phát sinh cộng kỳ hạn.
3. Người dùng nhập lãi suất **kèm đơn vị tháng hoặc năm** (vd. *2,78%/tháng*) (`BR-64`),
   chọn **cách tính**: *cố định trên dư nợ ban đầu* hoặc *giảm dần theo nợ hiện tại*
   (`BR-53`), và chọn mốc bắt đầu tính: *từ ngày phát sinh* (mặc định) hoặc *từ hạn trả*
   (`BR-59`).
4. Nếu lãi suất quy ra trên 20%/năm, hệ thống cảnh báo một lần (`BR-58`); người dùng
   xác nhận và lưu.
5. Hệ thống lưu khoản với kỳ hạn, lãi suất và mốc đã chọn.
6. Khi người dùng xem khoản, hệ thống hiện **gốc còn lại**, **lãi tích luỹ đến hôm nay**
   (chính xác 4 số thập phân) thành hai số riêng (`BR-54`, `BR-55`, `BR-57`), kèm **lãi
   dự kiến cả kỳ hạn** và **tổng phải trả khi đáo hạn** gồm gốc + lãi dự kiến + phí (`BR-63`, `BR-70`), cùng
   **số tiền tất toán hôm nay** (`BR-69`).
7. Người dùng bấm **nút làm tròn** nếu muốn: kết quả cuối hiện thành đồng nguyên
   (`BR-62`); bấm lại thì về chính xác 4 số thập phân.
8. Người dùng ghi một lần trả; hệ thống trừ vào **lãi trước, gốc sau** (`BR-56`) và
   hiện lại hai số.

## 4. Alternative Flows

- **AF-01** — (tách ở bước 1) Người dùng để lãi suất ở mặc định **0%** (không nhập gì): khoản hoạt động **y hệt hôm
  nay** (`BR-52`). Đây là mặc định.
- **AF-02** — (tách ở bước 2) Người dùng chọn *từ hạn trả* (lãi phạt trễ): trước hạn
  lãi bằng 0; từ ngày sau hạn lãi mới bắt đầu chạy. Khoản không có hạn trả thì không
  chọn được mốc này.
- **AF-03** — (tách ở bước 1, khoản đã có lãi) Người dùng **tắt lãi** hoặc **đổi lãi
  suất** cho khoản chưa có lần trả nào: cho phép, và lãi được tính lại từ đầu theo
  giá trị mới (vì chưa có lịch sử nào bị viết lại). Sau lần trả đầu tiên: xem EC-06.
- **AF-04** — (tách ở bước 3) Người dùng chọn cách *có nhập gốc (lãi kép)*: phải **xác nhận
  hai bên đã thoả thuận nhập lãi vào gốc** và thấy cảnh báo (`BR-65`); cách này chỉ có trả tự do.
- **AF-05** — (tách ở bước 3) Người dùng nhập thêm **lãi suất quá hạn** riêng, theo tháng hoặc
  năm; để trống thì lãi tiếp tục theo lãi suất trong hạn (`BR-66`).
- **AF-06** — (tách ở bước 5) Người dùng thêm **phí**: trả trước hạn (x%), phạt chậm (số cố
  định), bảo hiểm (số cố định, chọn cách thu). Không thêm thì không có phí (`BR-67`).
- **AF-07** — (tách ở bước 3) Người dùng chọn **phương thức trả** *gốc đều* hoặc *góp đều*
  (nếu cách tính cho phép): hệ thống hiện **lịch trả dự kiến** từng kỳ và **kỳ kế tiếp cần
  trả** (`BR-71`–`BR-73`). Không chọn = trả tự do, không lịch.
- **AF-08** — (tách ở bước 5) Phí bảo hiểm chọn **khấu trừ khi giải ngân**: hệ thống hiện
  **số thực nhận** = gốc − phí; số phải trả vẫn tính trên đủ gốc (`BR-76`).

## 5. Business Rules

- **BR-52** — không có lãi là mặc định, hành vi cũ nguyên vẹn.
- **BR-53** — lãi đơn, không nhập gốc; chọn một trong hai cách: giảm dần theo gốc còn lại, hoặc cố định trên gốc ban đầu.
- **BR-54** — tính theo ngày, giữ 4 số thập phân, không làm tròn từng ngày.
- **BR-55** — lãi tích luỹ là dẫn xuất, không lưu.
- **BR-56** — trả lãi trước, gốc sau.
- **BR-57** — gốc và lãi luôn hiện riêng.
- **BR-58** — cảnh báo vượt 20%/năm, không chặn.
- **BR-59** — mốc bắt đầu tính **và cách tính lãi** chọn lúc tạo lãi; khoá sau lần trả đầu tiên.
- **BR-60** — áp dụng cả hai chiều; tổng gộp gốc + lãi từng chiều.
- **BR-61** — khoản có lãi chỉ tất toán khi hết cả gốc lẫn lãi.
- **BR-62** — làm tròn chỉ ở kết quả cuối, chỉ khi người dùng bấm nút; chỉ là hiển thị.
- **BR-63** — kỳ hạn số tháng do người dùng ghi rõ hoặc chọn; cho hạn trả mặc định và lãi dự kiến cả kỳ.
- **BR-64** — lãi suất nhập theo tháng hoặc năm, nhớ đơn vị đã nhập; năm = 12 × tháng; trần 20% xét theo năm.
- **BR-65** — lãi kép là cách tính thứ ba; nhập gốc mỗi tháng tròn; phải xác nhận thoả thuận.
- **BR-66** — lãi quá hạn suất riêng, tuỳ chọn; để trống = tiếp tục suất trong hạn.
- **BR-67** — ba loại phí, tuỳ chọn, hiện riêng; phí trả trước hạn trừ ngay trong lần trả.
- **BR-68** — thứ tự trả phí → lãi → gốc.
- **BR-69** — số tiền tất toán hôm nay gồm phí, lãi, gốc, phí trả trước hạn.
- **BR-70** — tổng chi phí = gốc + lãi + phí, tách ba số, dự kiến khi chưa tất toán.
- **BR-71** — phương thức trả: tự do (mặc định) · gốc đều · góp đều; ràng buộc theo cách tính.
- **BR-72** — lịch trả là dẫn xuất, không lưu; lần trả vẫn ghi tự do.
- **BR-73** — kỳ = tháng tròn; kỳ cuối = hạn trả; phần lệch làm tròn dồn kỳ cuối.
- **BR-74** — trả thêm gốc: giảm tiền mỗi kỳ hoặc giảm số tháng, chọn lúc tạo.
- **BR-75** — kỳ trễ chỉ đánh dấu; lãi quá hạn và phí phạt chỉ sau hạn trả cuối.
- **BR-76** — số tiền giải ngân: phí bảo hiểm cộng vào số phải trả hoặc khấu trừ khi giải ngân.
- **BR-77** — hai tầng cơ bản/nâng cao; mặc định nâng cao = hành vi cơ bản; thứ đã bật không bị ẩn.
- Kế thừa: **BR-01** (tiền là số nguyên; lãi là **ngoại lệ hẹp** 4 số thập phân), **BR-03** (chiều ở thuộc tính), **BR-14**
  (trả một phần), **BR-15** (trả dư → số âm, cảnh báo không kẹp), **BR-18** (trạng thái
  dẫn xuất), **BR-21** (bù trừ hiển thị, không tự tất toán).

## 6. Edge Cases

- **EC-01** — **Lãi suất bằng 0** hoặc để trống: coi như không có lãi (AF-01), không
  tạo trạng thái "có lãi 0%" lửng lơ. → giống hệt khoản không lãi.
- **EC-02** — **Trả một phần chỉ đủ lãi**: gốc **không đổi**, lãi tích luỹ về 0 rồi tiếp
  tục chạy từ hôm sau. Người dùng thấy gốc giữ nguyên, lãi về 0 (`BR-14`, `BR-56`).
- **EC-03** — **Trả dư** (vượt cả gốc lẫn lãi): gốc thành số **âm**, lãi **dừng** từ ngày
  đó, có cảnh báo, không kẹp về 0 (`BR-15`). Không tính lãi trên số âm.
- **EC-04** — **Trả sau hạn / trả muộn**: với lãi *từ hạn trả*, lãi đã chạy từ hôm sau
  hạn đến ngày trả. Trả hết cả gốc lẫn lãi thì tất toán và thoát cảnh báo hạn kể cả khi
  trả muộn (`BR-61`, `BR-20`).
- **EC-05** — **Cùng một người nợ cả hai chiều, cả hai đều có lãi**: mỗi khoản tính
  riêng theo chiều của nó; số dư đối tác bù trừ để **hiển thị** nhưng gốc/lãi mỗi bên
  vẫn thấy được, và hai khoản đối ứng **không** tự tất toán nhau (`BR-21`, `BR-60`).
- **EC-06** — **Đổi lãi suất / cách tính / mốc tính khi đã có lần trả**: **không cho** đổi. Hệ thống
  nói rõ lý do (đổi là viết lại lịch sử các lần trả đã áp vào lãi/gốc); người dùng muốn
  đổi thì xoá lần trả hoặc ghi một khoản mới.
- **EC-07** — **Xoá / sửa một lần trả cũ** của khoản có lãi: lãi và gốc tính lại từ đầu
  theo các lần trả còn lại (vì lãi là dẫn xuất, `BR-55`). Xác nhận xoá nêu rõ việc này
  đổi cả số lãi.
- **EC-08** — **Ngày phát sinh ở tương lai** hoặc **ngày xem trước ngày bắt đầu tính**:
  lãi bằng 0, không âm.
- **EC-09** — **Gốc nhỏ, lãi suất nhỏ** (lãi mỗi ngày dưới 1 đồng): lãi vẫn tích luỹ **đúng
  từng phần đồng** (vd. 0,3288 đồng/ngày) chứ không bị làm tròn về 0. Nút làm tròn (`BR-62`)
  chỉ gom lại ở kết quả cuối.
- **EC-12** — **Kỳ hạn để trống, bằng 0 hoặc âm khi lãi suất > 0**: không lưu được khoản; nói rõ
  cần ghi hoặc chọn số tháng ≥ 1 (`BR-63`). Người dùng bỏ lãi thì khoản lưu như thường.
- **EC-13** — **Sửa hạn trả bằng tay** khác với ngày phát sinh cộng kỳ hạn: hạn trả là thứ
  người dùng quyết; hệ thống hiện lại kỳ hạn tương ứng để hai con số không mâu thuẫn ngầm
  (chi tiết ở mục 10).
- **EC-14** — **Trả xong trước kỳ hạn** (trả sớm): lãi chỉ tính tới ngày trả hết (`BR-61`);
  lãi dự kiến cả kỳ chỉ là dự kiến, không phải số phải trả.
- **EC-15** — **Lãi cố định + trả bớt gốc**: lãi mỗi ngày sau đó **vẫn tính trên gốc ban
  đầu**, không giảm. Màn hình nói rõ khoản này đang tính "cố định trên dư nợ ban đầu" để
  người dùng không tưởng là lỗi (`BR-53`).
- **EC-16** — **Lãi cố định + trả hết cả gốc lẫn lãi trước kỳ hạn**: tất toán, lãi dừng
  (`BR-61`). "Cố định" nghĩa là **gốc đem nhân không giảm**, không nghĩa là phải trả đủ cả
  kỳ (EC-14).
- **EC-17** — **Nhập theo tháng hoặc năm**: 2,78%/tháng và 33,36%/năm cho **cùng** kết quả;
  hiện lại đúng đơn vị đã nhập; 2,78%/tháng quy ra 33,36%/năm nên **có** cảnh báo vượt trần
  (`BR-64`, `BR-58`).
- **EC-18** — **Lãi suất ≤ 0, hoặc nhiều hơn 4 số thập phân của %**: không lưu, nói rõ giới
  hạn; không tự làm tròn thầm số người dùng đã nhập.
- **EC-19** — **Lãi kép + trả một phần**: lần trả áp vào **lãi trước** (cả phần đã nhập gốc
  lẫn chưa nhập), rồi mới tới gốc. Phần lãi đã trả thì không nhập gốc nữa (`BR-65`, `BR-56`).
- **EC-20** — **Lãi quá hạn suất riêng nhưng trả xong đúng hạn**: lãi quá hạn không bao giờ
  chạy. Trả **đúng ngày hạn** chưa phải quá hạn (`BR-20`, `BR-66`).
- **EC-21** — **Mốc *từ hạn trả* + lãi quá hạn riêng**: không kết hợp; khi mốc là *từ hạn
  trả*, không hiện ô lãi quá hạn riêng vì lãi suất duy nhất đã là lãi quá hạn (`BR-66`).
- **EC-22** — **Phí trả trước hạn khi trả đúng ngày hạn hoặc sau hạn**: không tính (trước
  hạn nghĩa là ngày trả **nhỏ hơn** hạn trả, `BR-67`).
- **EC-23** — **Phí phạt chậm rồi trả muộn xong**: phí đã phát sinh **không mất** khi trả
  hết; nó nằm trong số tất toán, và tất toán chỉ khi hết cả gốc, lãi lẫn phí (`BR-61`).
- **EC-24** — **Trả dư khi khoản có phí**: phí và lãi trả trước, gốc sau (`BR-68`); phần dư
  sau cùng là số âm trên gốc như `BR-15`, không kẹp về 0.
- **EC-25** — **Khoản lãi 0% hoặc lãi kép chọn phương thức có lịch**: không được — lãi 0% không
  có kỳ hạn để chia kỳ, lãi kép không có "lãi mỗi kỳ" để trả; chỉ có trả tự do (`BR-71`).
- **EC-26** — **Trả sớm hơn ngày thanh toán, hoặc trả nhiều hơn số một kỳ**: các lần trả vẫn
  ghi tự do; phần dư áp sang kỳ kế tiếp theo `BR-72`. Nếu phần dư là **gốc trả thêm** thì lịch
  tính lại theo `BR-74`.
- **EC-27** — **Trả thiếu một kỳ**: kỳ đó *trả một phần* (`BR-14`); kỳ sau vẫn theo lịch và
  phần thiếu được bù bằng số trả tiếp theo (áp kỳ cũ nhất trước). Qua ngày thanh toán thì kỳ
  đó bị đánh dấu trễ, không sinh lãi quá hạn hay phí phạt (`BR-75`).
- **EC-28** — **Tháng ngắn** (ngày thanh toán 31 rơi vào tháng 30 hoặc 28 ngày): lấy ngày cuối
  tháng; các kỳ sau quay lại đúng ngày cũ nếu tháng đó có (`BR-73`).
- **EC-29** — **Số thực nhận khi khấu trừ phí lớn hơn hoặc bằng gốc**: không lưu được; phí khấu
  trừ phải nhỏ hơn gốc để số thực nhận dương (`BR-02`, `BR-76`).
- **EC-30** — **Đổi phương thức trả / cách xử lý trả thêm gốc / cách thu phí bảo hiểm** khi đã
  có lần trả: không cho, cùng lý do EC-06.
- **EC-10** — **Xoá nhiều khoản đã xong** (`BF-DEBT-05`) có khoản có lãi: xác nhận nêu
  tổng gốc **và** lãi đã trả theo từng chiều; khoản có lãi vẫn chỉ vào lựa chọn khi đã
  xong theo `BR-48` (mở rộng bởi `BR-61`).
- **EC-11** — **Nhập lại từ file sao lưu** (`BF-EXP-02`): file cũ không có lãi nhập vào
  thành khoản không lãi; file mới có lãi mà bản app cũ đọc thì **bị từ chối** — đúng thiết
  kế, không phải lỗi.

## 7. Postconditions

- **Thành công**: khoản lưu kèm lãi suất và mốc bắt đầu; hiển thị gốc, lãi tích luỹ đến
  hôm nay riêng biệt; không có con số lãi nào được lưu sẵn (`BR-55`).
- **Người dùng huỷ giữa đường**: khoản (nếu đang tạo) không được tạo, hoặc khoản đang sửa
  giữ nguyên lãi cũ; không có lãi "nửa vời".
- **Không bật lãi**: không có gì đổi so với hôm nay.

## 8. Acceptance Criteria

- **AC-DEBT-04-01** — Không bật lãi = hành vi cũ
  - **Given** một khoản lãi suất 0% (mặc định), có gốc và các lần trả bất kỳ
  - **When** hệ thống tính số còn lại, trạng thái, quá hạn, các tổng
  - **Then** kết quả **y hệt** trước khi có tính năng lãi (mọi số, mọi trạng thái)
- **AC-DEBT-04-02** — Lãi theo tháng tròn + ngày lẻ, giữ 4 số thập phân
  - **Given** khoản gốc 100.000đ, lãi 1%/tháng, cách *giảm dần*, tính từ ngày phát sinh 21/09/2026, chưa trả
  - **When** xem khoản ngày 21/12/2026 (đúng 3 tháng tròn), rồi ngày 01/01/2027 (3 tháng tròn + 10 ngày lẻ — ngày cuối tháng đếm là 30, nên 31/12 mới là 9 ngày lẻ), chưa bấm nút làm tròn
  - **Then** lần đầu lãi = **3.000,0000đ**; lần sau lãi = 3.000 + 10 × (1.000 ÷ 30) = **3.333,3333đ**; cả hai khớp phép tính tay theo `BR-53`/`BR-54`, sai số không quá 0,0001đ mỗi phép chia
- **AC-DEBT-04-03** — Không lãi trên lãi
  - **Given** khoản có lãi tích luỹ, chưa ai trả, qua nhiều kỳ
  - **When** xem lãi ở hai ngày khác nhau
  - **Then** lãi mỗi ngày chỉ phụ thuộc **gốc** (gốc còn lại hay gốc ban đầu tuỳ cách tính, `BR-53`), không phụ thuộc lãi đã tích luỹ
- **AC-DEBT-04-04** — Trả lãi trước, gốc sau
  - **Given** khoản gốc G, lãi tích luỹ L > 0
  - **When** ghi một lần trả P với 0 < P ≤ L
  - **Then** gốc vẫn là G; lãi còn L − P
- **AC-DEBT-04-05** — Trả vượt lãi thì vào gốc
  - **Given** như trên
  - **When** ghi lần trả P với L < P ≤ L + G
  - **Then** lãi về 0, gốc còn G − (P − L)
- **AC-DEBT-04-06** — Trả dư thì âm và lãi dừng
  - **Given** khoản có lãi
  - **When** ghi lần trả P > L + G
  - **Then** gốc là số **âm** bằng −(P − L − G), lãi **không** chạy tiếp từ ngày đó, có cảnh báo trả dư, không kẹp về 0
- **AC-DEBT-04-07** — Lãi phạt trễ chạy từ hạn
  - **Given** khoản có lãi *từ hạn trả*, hạn là ngày D
  - **When** xem khoản vào ngày ≤ D, rồi vào ngày D + n (n ≥ 1)
  - **Then** lãi bằng 0 ở ngày ≤ D (đến hạn hôm nay chưa quá hạn — `BR-16`); từ D + 1 lãi chạy đủ n ngày
- **AC-DEBT-04-08** — Tất toán cần hết cả gốc lẫn lãi
  - **Given** khoản có lãi, gốc đã trả hết nhưng còn lãi
  - **When** xem trạng thái
  - **Then** khoản **chưa** tất toán; khi trả nốt lãi thì tất toán và lãi dừng
- **AC-DEBT-04-09** — Cảnh báo vượt trần nhưng cho lưu
  - **Given** người dùng nhập lãi suất quy ra > 20%/năm
  - **When** lưu
  - **Then** có cảnh báo nêu Điều 468 và "không tư vấn pháp luật", người dùng xác nhận thì **vẫn lưu được**; nhập ≤ 20%/năm thì **không** cảnh báo
- **AC-DEBT-04-10** — Khoá đổi sau lần trả đầu tiên
  - **Given** khoản có lãi và đã có ít nhất một lần trả
  - **When** người dùng cố đổi lãi suất, đơn vị lãi suất, cách tính lãi hoặc mốc bắt đầu tính
  - **Then** bị từ chối kèm lý do; chưa có lần trả thì đổi được
- **AC-DEBT-04-11** — Hai chiều đều tính lãi
  - **Given** một khoản cho vay có lãi và một khoản đi vay có lãi cùng đối tác
  - **When** xem số dư đối tác
  - **Then** mỗi khoản có gốc/lãi riêng theo chiều của nó, số dư hiển thị bù trừ, hai khoản vẫn còn sống (`BR-21`)
- **AC-DEBT-04-12** — Gốc và lãi hiện riêng
  - **Given** khoản có lãi
  - **When** hiện số còn lại ở danh sách, chi tiết, phiếu nhắc nợ
  - **Then** luôn có **hai** số (gốc, lãi), không có nơi nào chỉ hiện một tổng gộp
- **AC-DEBT-04-13** — Ngày biên
  - **Given** ngày xem ≤ ngày bắt đầu tính
  - **When** xem khoản
  - **Then** lãi = 0, không âm
- **AC-DEBT-04-14** — Sao lưu giữ nguyên lãi
  - **Given** khoản có lãi, đã xuất ra file
  - **When** nhập lại vào máy trống
  - **Then** lãi suất, kỳ hạn, mốc tính và các lần trả khôi phục đủ; lãi tích luỹ tính ra **cùng số** (tới 4 số thập phân) cho cùng một ngày xem
- **AC-DEBT-04-15** — Nút làm tròn chỉ ở kết quả cuối
  - **Given** khoản có lãi tích luỹ lẻ (vd. 1.234,5678đ)
  - **When** người dùng bấm nút làm tròn
  - **Then** kết quả cuối hiện thành đồng nguyên **một lần trên tổng** (vd. 1.235đ), không phải cộng các số đã làm tròn từng ngày; bấm lại thì về 1.234,5678đ; **không có dữ liệu nào bị lưu hay đổi** (`BR-62`)
- **AC-DEBT-04-16** — Kỳ hạn bắt buộc, chọn hoặc ghi rõ
  - **Given** người dùng nhập lãi suất > 0 cho một khoản
  - **When** bỏ trống kỳ hạn, hoặc nhập 0 / số âm
  - **Then** không lưu được và nói cần số tháng ≥ 1; chọn một mốc gợi ý hoặc nhập số tháng ≥ 1 thì lưu được (`BR-63`); còn lãi suất 0% thì **không** hỏi kỳ hạn và lưu bình thường (`BR-52`)
- **AC-DEBT-04-17** — Kỳ hạn cho hạn trả và lãi dự kiến
  - **Given** khoản phát sinh ngày D, kỳ hạn N tháng, lãi suất r, gốc G, chưa trả
  - **When** xem khoản
  - **Then** hạn trả mặc định là D cộng N tháng (tháng không có ngày đó thì lấy ngày cuối tháng); hiện **lãi dự kiến cả kỳ** tính từ D tới hạn trả và **tổng phải trả khi đáo hạn** = G + lãi dự kiến + phí dự kiến (`BR-70`); hai số này đổi nhãn "dự kiến" khi khoản đã có lần trả
- **AC-DEBT-04-18** — Không có phần lẻ ở nơi không phải lãi
  - **Given** khoản có lãi
  - **When** xem gốc ban đầu, số tiền của các lần trả, file xuất
  - **Then** tất cả vẫn là **đồng nguyên**; chỉ giá trị lãi tích luỹ (và tổng phải trả dẫn xuất từ nó) mới có phần thập phân (`BR-01` ngoại lệ hẹp)
- **AC-DEBT-04-19** — Giảm dần theo nợ hiện tại
  - **Given** khoản gốc G, cách tính *giảm dần*; ngày t người dùng trả P > lãi tích luỹ L, nên gốc còn G′ < G
  - **When** xem lãi phát sinh n ngày sau t
  - **Then** lãi n ngày bằng n × (lãi một ngày tính trên **G′**)
- **AC-DEBT-04-20** — Cố định trên dư nợ ban đầu
  - **Given** như trên nhưng cách tính *cố định*
  - **When** xem lãi phát sinh n ngày sau t
  - **Then** lãi n ngày bằng n × (lãi một ngày tính trên **G**), **không giảm** dù gốc còn G′; và **lớn hơn** kết quả của AC-DEBT-04-19
- **AC-DEBT-04-21** — Hai cách bằng nhau khi chưa trả gốc
  - **Given** hai khoản cùng gốc, lãi suất, ngày bắt đầu, chỉ khác cách tính; chưa lần trả nào
  - **When** xem lãi ở cùng một ngày
  - **Then** hai số **bằng nhau**; chỉ tách ra sau lần trả đầu tiên vào gốc
- **AC-DEBT-04-22** — Nhập theo tháng hoặc năm
  - **Given** hai khoản chỉ khác đơn vị nhập: 2,78%/tháng và 33,36%/năm
  - **When** xem lãi ở cùng một ngày
  - **Then** hai số **bằng nhau**; mỗi khoản hiện lại đúng đơn vị đã nhập; cả hai đều có cảnh báo vượt trần lúc nhập (`BR-64`, `BR-58`)

- **AC-DEBT-04-23** — Ví dụ dư nợ giảm dần, tháng tròn *(theo phương án (b), mục 10 điểm 4)*
  - **Given** khoản còn gốc 20.000.000đ, lãi 2%/tháng, cách *giảm dần*
  - **When** xem lãi một tháng tròn, rồi người dùng trả thêm 5.000.000đ **vào gốc** (sau khi lãi tới lúc đó đã trả) và xem lãi một tháng tròn tiếp theo
  - **Then** tháng đầu lãi **400.000đ**; sau khi gốc còn 15.000.000đ, tháng sau lãi **300.000đ** (giảm 100.000đ). Với cách *cố định* thì vẫn **400.000đ**
- **AC-DEBT-04-24** — Lãi kép nhập gốc theo tháng
  - **Given** khoản gốc G, lãi r/tháng, cách *có nhập gốc*, người dùng đã xác nhận thoả thuận nhập gốc, đúng 3 tháng tròn, chưa trả
  - **When** xem lãi tích luỹ
  - **Then** lãi bằng **G × ((1 + r)³ − 1)**, giữ 4 số thập phân; chưa xác nhận thoả thuận thì **không chọn được** cách này, và khi chọn có cảnh báo nêu app không tư vấn pháp luật (`BR-65`)
- **AC-DEBT-04-25** — Lãi quá hạn suất riêng
  - **Given** khoản có lãi suất trong hạn r₁ và lãi suất quá hạn r₂ ≠ r₁, hạn trả là D
  - **When** xem lãi ở ngày ≤ D, rồi ở ngày D + n (n ≥ 1) chưa tất toán
  - **Then** lãi tới hết ngày D tính theo r₁; từ D + 1 tính theo r₂; để trống r₂ thì cả hai đoạn theo r₁ (`BR-66`)
- **AC-DEBT-04-26** — Phí trả trước hạn trừ ngay trong lần trả
  - **Given** khoản có phí trả trước hạn 2%, gốc còn 10.000.000đ, không còn lãi hay phí cũ, ngày trả nhỏ hơn hạn trả
  - **When** người dùng trả 5.100.000đ
  - **Then** phí **100.000đ**, gốc giảm **5.000.000đ** (vì g + 2%·g = 5.100.000), gốc còn 5.000.000đ; trả đúng ngày hạn hoặc sau hạn thì **không** có phí này (`BR-67`)
- **AC-DEBT-04-27** — Số tiền tất toán không chỉ là gốc
  - **Given** khoản gốc còn G, lãi tích luỹ L, phí trả trước hạn x%, phí phạt chậm còn nợ F, hôm nay trước hạn trả
  - **When** xem số tiền tất toán hôm nay
  - **Then** bằng **F + L + G × (1 + x%)**; trả đúng số này thì khoản **tất toán**, không còn phí treo (`BR-69`)
- **AC-DEBT-04-28** — Phí phạt chậm và phí bảo hiểm
  - **Given** khoản có phí phạt chậm cố định F₁ và phí bảo hiểm cố định F₂
  - **When** xem khoản vào ngày ≤ hạn trả, rồi vào ngày sau hạn trả chưa tất toán
  - **Then** F₂ đã ghi từ lúc tạo, F₁ **chưa có** ở ngày ≤ hạn; từ ngày sau hạn F₁ có **đúng một lần**; cả hai hiện ở dòng **phí**, tách khỏi gốc và lãi (`BR-67`, `BR-57`)
- **AC-DEBT-04-29** — Thứ tự phí → lãi → gốc
  - **Given** khoản còn phí F, lãi L, gốc G
  - **When** ghi lần trả P với 0 < P ≤ F, rồi với F < P ≤ F + L, rồi với P > F + L
  - **Then** lần đầu chỉ giảm phí; lần hai hết phí rồi giảm lãi, gốc không đổi; lần ba hết phí và lãi rồi mới giảm gốc (`BR-68`)
- **AC-DEBT-04-30** — Tổng chi phí tách ba số
  - **Given** khoản vay 30.000.000đ, tổng lãi dự kiến 8.000.000đ, tổng phí dự kiến 2.000.000đ
  - **When** xem tổng chi phí
  - **Then** hiện **ba số riêng** 30.000.000 · 8.000.000 · 2.000.000 và tổng **40.000.000đ**, ghi nhãn "dự kiến" cho lãi và phí phía sau khi chưa tất toán (`BR-70`)
- **AC-DEBT-04-31** — Phí mặc định không có
  - **Given** khoản để lãi suất 0% và không thêm phí nào
  - **When** xem khoản
  - **Then** không có dòng lãi, phí hay tổng chi phí nào; hành vi như `AC-DEBT-04-01`

- **AC-DEBT-04-32** — Trả gốc đều
  - **Given** gốc 12.000.000đ, lãi 2%/tháng, cách *giảm dần*, phương thức *trả gốc đều*, kỳ hạn 12 tháng
  - **When** xem lịch dự kiến
  - **Then** mỗi kỳ gốc **1.000.000đ**; lãi kỳ 1 = **240.000đ**, kỳ 2 = 220.000đ, …, kỳ 12 = 20.000đ; tổng kỳ 1 = **1.240.000đ** và giảm dần; tổng lãi cả kỳ = **1.560.000đ**; dư nợ sau kỳ 12 = 0
- **AC-DEBT-04-33** — Trả góp đều
  - **Given** gốc G, lãi r/tháng, cách *giảm dần*, phương thức *trả góp đều*, kỳ hạn N tháng
  - **When** xem lịch dự kiến
  - **Then** mọi kỳ có **cùng tổng A = G × r ÷ (1 − (1 + r)^−N)** (kỳ cuối có thể lệch do làm tròn); lãi mỗi kỳ = dư nợ đầu kỳ × r nên **giảm dần**, gốc mỗi kỳ **tăng dần**; dư nợ sau kỳ N = 0; tổng lãi = N × A − G
- **AC-DEBT-04-34** — Ràng buộc phương thức theo cách tính
  - **Given** người dùng đang tạo khoản
  - **When** chọn cách *có nhập gốc*, hoặc lãi suất 0%, rồi thử chọn phương thức có lịch; hoặc chọn cách *cố định* rồi chọn *trả góp đều*
  - **Then** các lựa chọn không hợp lệ bị chặn kèm lý do; cách *cố định* chỉ có *trả tự do* hoặc *gốc đều* (`BR-71`)
- **AC-DEBT-04-35** — Lịch dẫn xuất, lần trả vẫn tự do
  - **Given** khoản có lịch, 12 kỳ, mỗi kỳ tổng T
  - **When** người dùng ghi các lần trả lệch (một lần 0,5T, một lần 2T, một lần ngoài ngày thanh toán)
  - **Then** các lần trả **đều được ghi** như hôm nay; "kỳ đã trả" suy ra từ tổng đã trả áp từ kỳ cũ nhất; không có dữ liệu lịch nào được lưu (`BR-72`)
- **AC-DEBT-04-36** — Trả thêm gốc: giảm tiền kỳ hoặc giảm số tháng
  - **Given** khoản có lịch, còn 8 kỳ, người dùng trả thêm một khoản gốc ngoài lịch
  - **When** khoản chọn *giảm tiền mỗi kỳ*, hoặc chọn *giảm số tháng*
  - **Then** cách đầu: vẫn 8 kỳ, số mỗi kỳ **giảm** và tính lại từ kỳ kế tiếp; cách sau: số mỗi kỳ **giữ nguyên**, số kỳ **ít hơn 8** (`BR-74`)
- **AC-DEBT-04-37** — Kỳ trễ chỉ đánh dấu
  - **Given** khoản có lịch, kỳ 3 chưa trả đủ, đã qua ngày thanh toán kỳ 3 nhưng chưa tới hạn trả cuối
  - **When** xem khoản
  - **Then** kỳ 3 bị **đánh dấu trễ**; **không** có lãi quá hạn và **không** có phí phạt chậm; chỉ sau hạn trả cuối mới có (`BR-75`, `BR-66`, `BR-67`)
- **AC-DEBT-04-38** — Số tiền giải ngân, phí bảo hiểm khấu trừ
  - **Given** khoản gốc 10.000.000đ, phí bảo hiểm 1.000.000đ chọn *khấu trừ khi giải ngân*
  - **When** xem khoản
  - **Then** **số thực nhận 9.000.000đ**; số phải trả tính trên **10.000.000đ** gốc và **không** cộng thêm 1.000.000đ phí; lãi tính trên 10.000.000đ; tổng chi phí **có tính** 1.000.000đ phí; chọn *cộng vào số phải trả* thì thực nhận 10.000.000đ và số phải trả cộng thêm 1.000.000đ (`BR-76`, `BR-70`)
- **AC-DEBT-04-39** — Lịch không đổi hành vi khoản trả tự do
  - **Given** khoản có lãi ở phương thức *trả tự do* (mặc định)
  - **When** xem khoản
  - **Then** **không** có lịch, không có "kỳ kế tiếp"; mọi số như `AC-DEBT-04-02`, `-19`, `-20` (`BR-71`)

- **AC-DEBT-04-40** — Tầng cơ bản đủ để lưu
  - **Given** người dùng nhập lãi suất > 0, chọn kỳ hạn và cách tính, **không** mở tầng nâng cao
  - **When** lưu khoản
  - **Then** khoản lưu **hoàn chỉnh** với mặc định nâng cao (không lãi kép, không lãi quá hạn riêng, mốc từ ngày phát sinh, không phí, trả tự do) và lãi tính như `AC-DEBT-04-02` (`BR-77`)
- **AC-DEBT-04-41** — Lãi 0% không hiện gì của hai tầng
  - **Given** người dùng tạo khoản và để lãi suất ở mặc định 0%
  - **When** nhìn phần nhập
  - **Then** chỉ có ô lãi suất; **không** hỏi kỳ hạn, cách tính hay tuỳ chọn nâng cao (`BR-52`, `BR-77`)
- **AC-DEBT-04-42** — Thứ đã bật không bị ẩn
  - **Given** khoản đã bật phí bảo hiểm và phương thức *gốc đều* trong tầng nâng cao
  - **When** tầng nâng cao đang đóng, ở màn nhập lẫn màn xem khoản; rồi mở lại khoản đó
  - **Then** luôn thấy **tóm tắt từng mục đang bật** và **số mục đang bật**; các giá trị nguyên như đã lưu (`BR-77`)
- **AC-DEBT-04-43** — Phí còn nợ không bị gập
  - **Given** khoản còn phí F > 0
  - **When** xem số còn lại hôm nay
  - **Then** F hiện **cùng chỗ với gốc và lãi** ở tầng cơ bản, không chỉ trong phần chi tiết đã gập (`BR-57`, `BR-77`)

- **AC-DEBT-04-44** — Số tiền tất toán và tất toán xét trên số làm tròn *(bổ sung khi mở `/spec-new interest_core`)*
  - **Given** khoản còn gốc 1.000.000đ và lãi tích luỹ hôm nay 1.234,5678đ (số tất toán chính xác 1.001.234,5678đ)
  - **When** xem số tiền tất toán hôm nay, rồi ghi lần trả 1.001.235đ; hoặc 1.001.234đ; hoặc 1.001.236đ
  - **Then** số tất toán hiện 1.001.234,5678đ (1.001.235đ khi bấm làm tròn). Trả **1.001.235đ** → **tất toán**, không cảnh báo trả dư. Trả **1.001.234đ** → còn **1đ**, chưa tất toán. Trả **1.001.236đ** → **trả dư 1đ** có cảnh báo (`BR-62`, `BR-69`, `BR-15`)
- **AC-DEBT-04-45** — Sửa tay hạn trả *(bổ sung)*
  - **Given** khoản có lãi, kỳ hạn 12 tháng, hạn trả tự điền theo kỳ hạn
  - **When** người dùng sửa tay hạn trả sang một ngày khác
  - **Then** hạn trả giữ **đúng ngày người dùng nhập**; lãi dự kiến cả kỳ tính theo hạn trả thực; kỳ hạn hiện "≈ n tháng" để hai con số không mâu thuẫn ngầm (`BR-63`)
- **AC-DEBT-04-46** — Xoá nhiều khoản đã xong có lãi *(bổ sung)*
  - **Given** đối tác có khoản có lãi đã tất toán, đang được chọn để xoá (`BF-DEBT-05`)
  - **When** hộp xác nhận xoá hiện ra
  - **Then** nêu số khoản, số lần trả, và **tổng gốc cùng tổng lãi đã trả, tách theo chiều**; khoản có lãi chỉ vào lựa chọn khi đã xong theo `BR-48`/`BR-61`
- **AC-DEBT-04-47** — Nhập file sao lưu cũ *(bổ sung)*
  - **Given** file sao lưu do bản app **chưa có lãi** xuất ra
  - **When** nhập vào bản có lãi
  - **Then** mọi khoản trở thành khoản **không lãi** (0%), số dư và trạng thái như cũ; và bản app cũ đọc file có lãi thì **bị từ chối** với thông báo rõ (`EC-11`, `BR-52`)
- **AC-DEBT-04-48** — Tất toán nhiều khoản có lãi *(bổ sung)*
  - **Given** người dùng chọn tất toán nhiều khoản (`BF-PAY-02`), trong đó có khoản có lãi
  - **When** xác nhận
  - **Then** mỗi khoản có lãi nhận lần trả bằng **số tiền tất toán hôm nay đã làm tròn về đồng nguyên** (`BR-69`, `BR-62`), và **tất cả đều thành đã tất toán**
- **AC-DEBT-04-49** — Tổng quan gộp gốc và lãi từng chiều *(bổ sung)*
  - **Given** một khoản cho vay có lãi, một khoản đi vay có lãi, một khoản đã tất toán, một khoản trả dư
  - **When** xem Tổng quan
  - **Then** **phải thu** = gốc + lãi còn lại của các khoản cho vay chưa xong; **phải trả** tương tự cho đi vay; khoản đã tất toán **không** đóng góp và khoản trả dư **không** trừ vào tổng (`BR-60`, `BR-21`, `BR-22`)
- **AC-DEBT-04-50** — Sau kỳ hạn lãi chạy tiếp, trả sớm thì dừng *(bổ sung)*
  - **Given** khoản có lãi, kỳ hạn 6 tháng, chưa trả hết
  - **When** xem ở ngày sau hạn trả; và ở một khoản khác đã trả hết trước hạn
  - **Then** khoản đầu: lãi **vẫn chạy tiếp** cùng lãi suất tới khi tất toán; khoản sau: lãi **dừng** ở ngày trả hết, lãi dự kiến cả kỳ chỉ là dự kiến (`BR-63`, `BR-61`)
- **AC-DEBT-04-51** — Xoá hoặc sửa lần trả cũ thì lãi tính lại *(bổ sung)*
  - **Given** khoản có lãi và có nhiều lần trả
  - **When** người dùng xoá hoặc sửa một lần trả cũ
  - **Then** lãi và gốc **tính lại từ đầu** theo các lần trả còn lại; hộp xác nhận xoá nêu rõ việc này **đổi cả số lãi** (`BR-55`, `BR-17`)

- **AC-DEBT-04-52** — Lãi suất không hợp lệ bị từ chối tại chỗ nhập *(bổ sung)*
  - **Given** người dùng đang nhập lãi suất
  - **When** nhập 0, số âm, hoặc số có hơn 4 số thập phân của % (vd. 2,78912)
  - **Then** 0 hoặc trống nghĩa là **không lãi** (`BR-52`), số âm bị từ chối ngay tại ô nhập; số quá 4 số thập phân **không được nhập thêm**, và app **không** tự làm tròn thầm số người dùng đã gõ (`BR-64`, `EC-18`)

- **AC-DEBT-04-53** — Lãi kép: trả một phần *(bổ sung khi mở `/spec-new interest_advanced`)*
  - **Given** khoản *có nhập gốc* đã chạy vài tháng, có lãi **đã nhập gốc** và lãi **chưa nhập**
  - **When** ghi một lần trả P
  - **Then** P trả vào **lãi trước** — phần đã nhập gốc rồi tới phần chưa nhập — rồi mới tới gốc; phần lãi đã trả **không nhập gốc nữa**, nên lãi các tháng sau tính trên gốc nhỏ hơn (`BR-65`, `BR-56`)
- **AC-DEBT-04-54** — Lãi kép chỉ đi với giảm dần *(bổ sung)*
  - **Given** người dùng chọn *có nhập gốc*
  - **When** thử chọn cách *cố định*, hoặc ngược lại đang *cố định* thì thử bật lãi kép
  - **Then** lựa chọn kia **hiện mờ kèm lý do**, không biến mất, và không lưu được tổ hợp đó (`BR-65`, `BR-77`)
- **AC-DEBT-04-55** — Lãi quá hạn không đi với mốc *từ hạn trả* *(bổ sung)*
  - **Given** khoản chọn mốc *từ hạn trả*
  - **When** mở tuỳ chọn nâng cao
  - **Then** **không** có ô lãi quá hạn riêng (lãi suất duy nhất đã là lãi quá hạn); đổi mốc sang *từ hạn trả* thì lãi quá hạn đã nhập bị bỏ (`BR-66`, `EC-21`)
- **AC-DEBT-04-56** — Cảnh báo trần cho cả lãi quá hạn *(bổ sung)*
  - **Given** lãi trong hạn ≤ 20%/năm nhưng lãi quá hạn quy ra > 20%/năm
  - **When** lưu
  - **Then** có cảnh báo nêu rõ **lãi quá hạn** vượt trần và vẫn cho lưu (`BR-66`, `BR-58`)
- **AC-DEBT-04-57** — Mốc *từ hạn trả* cần có hạn trả *(bổ sung)*
  - **Given** khoản chọn mốc *từ hạn trả*
  - **When** người dùng xoá hạn trả rồi lưu
  - **Then** không lưu, nói cần có hạn trả (kỳ hạn hoặc gõ tay) hoặc đổi mốc về *từ ngày phát sinh* (`BR-59`, `BR-11`)
- **AC-DEBT-04-58** — Khoá cả tuỳ chọn nâng cao sau lần trả đầu tiên *(bổ sung)*
  - **Given** khoản đã có lần trả và có lãi kép, mốc *từ hạn trả* hoặc lãi quá hạn
  - **When** người dùng cố đổi các thứ đó
  - **Then** bị từ chối kèm lý do, giống lãi suất và cách tính (`BR-59`, `EC-06`, `EC-30`)
- **AC-DEBT-04-59** — Sao lưu giữ nguyên tuỳ chọn nâng cao *(bổ sung)*
  - **Given** khoản có lãi kép, mốc *từ hạn trả* và lãi quá hạn, đã xuất ra file
  - **When** nhập lại; hoặc nhập file không có các khoá đó
  - **Then** khôi phục đủ, lãi tính ra cùng số; file thiếu khoá thì mặc định *không kép · từ ngày phát sinh · không lãi quá hạn riêng* (`EC-11`, `BR-52`)
- **AC-DEBT-04-60** — Công tắc "Hiện 4 số sau dấu phẩy" ở Cài đặt, mặc định tắt *(bổ sung theo yêu cầu chủ dự án 2026-09-21)*
  - **Given** người dùng mở Cài đặt lần đầu (hoặc sau khi khôi phục file cũ chưa có công tắc)
  - **When** xem mục *Hiển thị lãi*
  - **Then** có một công tắc **tắt**; bật thì được **nhớ** qua các lần mở app; hiện dòng giải thích rằng chỉ đổi cách hiển thị (`BR-62`)
- **AC-DEBT-04-61** — Công tắc chi phối mọi chỗ hiện lãi *(bổ sung)*
  - **Given** khoản có lãi lẻ dưới đồng (ví dụ 1.234,5666)
  - **When** công tắc **tắt**, rồi **bật**, và xem: xem trước, chi tiết khoản, dòng trong sổ, phiếu nhắc nợ, hộp xoá nhiều khoản
  - **Then** tắt: mọi nơi hiện **đồng nguyên** (1.235); bật: mọi nơi hiện **đủ 4 số**; nút *Làm tròn* của màn chi tiết/xem trước **bắt đầu từ công tắc** và chỉ lật cho màn đó, không ghi vào cài đặt (`BR-62`)
- **AC-DEBT-04-62** — Công tắc chỉ đổi cách hiện *(bổ sung)*
  - **Given** một khoản có lãi và các lần trả
  - **When** đổi công tắc
  - **Then** số còn lại, trạng thái, số tất toán và số lưu **không đổi** (`BR-55`); file sao lưu mang giá trị công tắc, chỉ ghi khi bật; giá trị lạ đọc ra tắt chứ không từ chối file

## 9. Liên quan

- `BF-DEBT-01` / `BF-DEBT-02` — **mở rộng**: form tạo/sửa khoản thêm phần lãi; khoá đổi lãi sau lần trả đầu tiên.
- `BF-PAY-01` / `BF-PAY-02` / `BF-PAY-03` — **bị ảnh hưởng**: mỗi lần trả áp vào lãi trước gốc sau; "tất toán" phải trả cả lãi; cách chia một số tiền cho nhiều khoản phải nói rõ phần vào lãi.
- `BF-DEBT-03` / `BF-RMD-01` — **bị ảnh hưởng**: mốc "đến hạn/quá hạn", và lãi phạt trễ chạy từ hạn.
- `BF-OVW-01` / `BF-OVW-02` — **bị ảnh hưởng**: các tổng và số dư đối tác gộp gốc + lãi từng chiều (`BR-60`).
- `BF-RMD-02` — **bị ảnh hưởng**: phiếu nhắc nợ hiện gốc và lãi riêng (`BR-57`).
- `BF-EXP-01` / `BF-EXP-02` — **bị ảnh hưởng**: định dạng file có thêm lãi; bản cũ đọc file mới bị từ chối.
- `BF-DEBT-05` — **bị ảnh hưởng**: xác nhận xoá nêu cả lãi (EC-10).
- `BF-RMD-01` — **có thể mở rộng** (chưa chốt): nhắc hạn **theo từng kỳ** của lịch, không chỉ theo hạn trả cuối — xem mục 10.
- `BF-RMD-02` — thêm: phiếu nhắc nợ hiện **gốc, lãi, phí** riêng và số tiền tất toán hôm nay (`BR-57`, `BR-67`, `BR-69`).

## 10. Điểm cần chốt

📌 **Đã chốt 2026-09-21 (chủ dự án)**: không làm tròn từng ngày, giữ 4 số thập phân, có nút
làm tròn kết quả cuối (`BR-54`, `BR-62`); khoản có lãi có kỳ hạn số tháng, ghi rõ hoặc chọn
(`BR-63`); lãi suất nhập theo **tháng hoặc năm**, vd. 2,78%/tháng (`BR-64`); mỗi khoản chọn
**cách tính lãi** — cố định trên dư nợ ban đầu hoặc giảm dần theo nợ hiện tại (`BR-53`, `BR-59`).
Câu "sai số làm tròn" và "đơn vị nhập lãi suất" trước đây ở mục này **đã hết** vì các quyết định đó.

✅ **Bảy điểm dưới đây đã chốt 2026-09-21 bằng cách chủ dự án đồng ý với toàn bộ đề xuất** của
từng điểm (điểm 5 hiểu là *chấp nhận*: xoá lần trả cuối thì khoản mở lại và lãi chạy lại từ ngày
cũ). Chữ ở dưới giữ nguyên để thấy lý do; kết quả đã ghi vào `BR-53`…`BR-75`. Điểm 4(c) và ba
mục ⚖️ (điểm 4(c), 6(c) và phần pháp chế/Play cuối mục) vẫn do chủ dự án tự rà trước khi upload,
không chặn spec/code. Phần giao diện: nâng cao là **màn riêng**; số hiện đủ 4 chữ số thập phân như
mock, xét lại được ở `/spec-design` ([mock](../ui-mockups/interest-form.html)).

1. **Tất toán xét trên số nào** — điểm quan trọng nhất, do thay đổi 4 số thập phân sinh ra.
   Người dùng chỉ trả được **đồng nguyên**, nhưng lãi có thể còn 1.234,5678đ: trả 1.235đ thì
   dư 0,4322đ, trả 1.234đ thì thiếu 0,5678đ — không bao giờ ra đúng 0. Đề xuất: **tất toán và
   "trả dư" luôn xét trên số đã làm tròn gần nhất về đồng** (kể cả khi người dùng chưa bấm nút);
   nút làm tròn chỉ đổi cách **hiện**. Khi đó trả đúng số nút làm tròn hiện ra thì tất toán,
   và dư/thiếu dưới 0,5đ không bị coi là trả dư hay còn nợ. Phần trả vượt lãi trừ vào gốc
   theo số chính xác. Nếu không chốt điều này thì `BR-61` không kiểm được.
2. **Nút làm tròn** — (a) kiểu: **gần nhất** (đề xuất, đúng nghĩa thường của "làm tròn")
   hay xuống (có lợi người nợ, ADR-0005 bản gốc); (b) phạm vi: một công tắc chung cho mọi
   khoản có lãi trên màn hình (đề xuất) hay từng khoản; (c) có nhớ lựa chọn lần sau không
   (đề xuất: **không nhớ**, mặc định luôn là chính xác 4 số thập phân).
3. **Sau kỳ hạn thì lãi có chạy tiếp không, và kỳ hạn với hạn trả khác nhau thế nào.**
   Đề xuất: (a) lãi **chạy tiếp cùng lãi suất** tới khi tất toán (sổ ghi thực tế, và
   `BR-16` đã lo phần "quá hạn"); lãi quá hạn suất khác (BLDS 466 khoản 5) **để ngoài**
   phạm vi, ⚖️ ghi nhận sau. (b) **hạn trả là nguồn duy nhất** cho mọi phép so ngày; kỳ hạn
   là công cụ nhập giúp điền hạn trả. Sửa tay hạn trả thì lãi dự kiến tính theo hạn trả thực
   và kỳ hạn hiện "≈ n tháng" (EC-13). (c) cuối tháng: 31/1 cộng 1 tháng = ngày cuối tháng 2.
4. **Cách tính lãi — ba chi tiết còn lại.**
   (a) **Mặc định khi tạo khoản**: đề xuất **giảm dần theo nợ hiện tại** (không gây bất ngờ
   khi trả bớt gốc, có lợi người nợ), hoặc bắt người dùng **chọn rõ**, không có mặc định.
   (b) **Quy tháng ra ngày.** ADR-0005 Q4 dùng `× 12 / 365`, nên 1 tháng lịch **không** cho
   đúng 2,78% (tháng 28 ngày ≈ 2,56%, tháng 31 ngày ≈ 2,83%) — người dùng bấm máy tính
   "10.000.000 × 2,78% = 278.000" sẽ thấy app lệch. Đề xuất: **tháng tròn tính đúng lãi
   tháng**, ngày lẻ tính **lãi tháng ÷ 30**; lãi nhập theo năm thì lãi tháng = năm ÷ 12. Kiểm
   tay được và khớp kỳ hạn số tháng (`BR-63`), nhưng **thay `× 12 / 365` của ADR-0005** — cần
   chủ dự án chốt trước khi viết `debt_calc`; `AC-DEBT-04-02` đang dùng công thức cũ.
   **Ví dụ bạn đưa (20.000.000 × 2% = 400.000đ/tháng) đúng là cách (b)** — cách `× 12 / 365`
   cho 394.520đ với 30 ngày — nên tôi nghiêng về (b) và `AC-DEBT-04-23` viết theo (b).
   (c) ⚖️ **Cố định và trần 20%/năm**: cảnh báo `BR-58` xét trên lãi suất **nhập vào**, nhưng
   khi đã trả bớt gốc mà lãi vẫn tính trên gốc ban đầu thì lãi thực trên nợ còn lại **cao
   hơn** con số đó — pháp chế cân nhắc có cần cảnh báo riêng.
5. **"Ngày đang xem" và khoản đã tất toán.** Lãi dừng khi tất toán (`BR-61`) — nhưng nếu
   người dùng **xoá lần trả cuối** để sửa lỗi nhập, khoản mở lại và lãi chạy lại từ ngày
   cũ (EC-07). Chấp nhận, hay cần khoá?
6. **Phí — ba chi tiết.** (a) Phí trả trước hạn **trừ ngay trong lần trả** (`BR-67`): trả
   5.100.000đ với phí 2% thì 100.000đ là phí, 5.000.000đ vào gốc — đúng cách ngân hàng thu
   và cho phép số tiền tất toán trả một lần là hết nợ, nhưng người dùng sẽ thấy "gốc giảm ít
   hơn số tôi trả". Đồng ý? (b) Phí phạt chậm: **số cố định một lần** (đề xuất) hay theo % và
   theo thời gian trễ? (c) Thứ tự trả **phí → lãi → gốc** (`BR-68`) — đề xuất; ⚖️ chủ dự án
   xác nhận với pháp chế.
7. **Lịch trả và giải ngân — bốn chi tiết.** (a) **Trả thêm gốc** (`BR-74`): mặc định
   *giảm tiền mỗi kỳ* (đề xuất — giữ số tháng và hạn trả, không phải đổi hạn) hay *giảm số
   tháng* (tiết kiệm lãi hơn nhưng hạn trả phải đổi)? (b) **Kỳ trễ** (`BR-75`): chỉ đánh dấu,
   lãi quá hạn/phí phạt sau hạn cuối (đề xuất) hay tính theo từng kỳ trễ? (c) **Nhắc hạn theo
   từng kỳ** (`BF-RMD-01`): trong phạm vi này hay để sau (đề xuất: để sau, vì đổi cả thông báo
   hệ thống)? (d) **Giải ngân**: lãi tính trên **gốc hợp đồng**, không trên số thực nhận
   (`BR-76`) — đúng theo cách người ta ghi "nợ 10 cầm 9", nhưng đẩy lãi thực tế lên; đồng ý?

**Đề xuất cách chia khi tới `/spec-new`** (không đổi BF này — vẫn một mã, một file): tách
`specs/` thành 4 lát cắt độc lập, mỗi lát ship được riêng, theo thứ tự phụ thuộc:
(1) *lãi cơ bản*: mặc định 0%, tháng/năm, giảm dần/cố định, kỳ hạn, 4 số thập phân, nút làm
tròn, tách gốc/lãi; (2) *lãi nâng cao*: lãi kép có xác nhận, lãi quá hạn suất riêng;
(3) *phí và giải ngân*: ba loại phí, thứ tự trả, tổng chi phí, số tất toán, số thực nhận;
(4) *lịch trả nợ*: gốc đều/góp đều, trả thêm gốc, kỳ trễ. Lát (1) là bắt buộc trước; ba lát
sau có thể đổi thứ tự hoặc để sang bản sau mà không phải làm lại lát (1).

Ngoài ra, việc **pháp chế và Play**, chủ dự án tự rà, không chặn spec/code:

- **Pháp chế và Play (⚖️, chủ dự án tự rà).** (a) Điều 468 còn hiệu lực, trần 20%/năm chưa
   đổi; (b) thứ tự lãi trước gốc sau (Điều 466); (c) khai báo Financial features trên Play
   và hàng 4 của [ADR-0004](../adr/0004-financial-features-scope.md) đang ghi "không tính
   lãi" — **phải sửa trước khi upload**, kể cả Closed testing. Không chặn viết spec/code,
   chặn **upload**.
