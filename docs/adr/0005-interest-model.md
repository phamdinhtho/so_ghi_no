# ADR-0005 — Lãi suất (`BF-DEBT-04`): mô hình riêng, tính bằng int, không nhập gốc

- **Ngày**: 2026-09-05
- **Trạng thái**: **Proposed** — viết trước để khi `BF-DEBT-04` tới lượt (v2.0+)
  không ai "chỉ thêm một cột". Bốn câu ở mục "Quyết định" có câu trả lời **đề
  xuất**; chủ dự án chốt rồi đổi sang Accepted. Pháp chế rà mục "Trần lãi" khi
  tới lượt implement, không cần bây giờ.
- **Đã chốt trước đó**: chủ dự án — *"có, mặc định 0"* (ghi trong review
  2026-08-29, `F-005`). ADR này không mở lại câu "có hay không"; nó trả lời
  "có thì hình dạng như thế nào".
- **Nguồn**: `F-005`; [../domain_model.md](../domain_model.md) § "Cố tình
  KHÔNG có"; [0004-financial-features-scope.md](0004-financial-features-scope.md)
  hàng 4.

## Bối cảnh

Hôm nay `Debt` có `principal`, `date`, `dueDate`; `remaining = principal −
Σ payments`, và **mọi phép tính tiền nằm trong một file** (`debt_calc`, rule 2
của `CLAUDE.md`). Không có khái niệm lãi ở đâu cả, và `domain_model.md` nói rõ
đó là quyết định: *"Sinh lãi cần lịch tính, ngày chốt, cách làm tròn — một mô
hình riêng, không phải một cột thêm vào `Debt`."*

Câu "có, mặc định 0" nghe như "thêm `interest_rate` mặc định 0 là xong". Đó
chính là cái bẫy ADR này tồn tại để chặn, vì:

- Lãi là **hàm của thời gian**: số còn nợ hôm nay khác ngày mai dù không ai trả
  gì. Toàn bộ app hiện nay giả định `remaining` chỉ đổi khi có `Payment`.
- Lãi đụng `double` ở mọi ngả: "1,5%/tháng" là số thập phân, chia cho 30 ngày
  là số thập phân, nhân với gốc ra số lẻ. ADR-0002 cấm `double` cho tiền — cấm
  cả trong tham số hàm và biến cục bộ.
- Lãi có **luật**: Bộ luật Dân sự 2015 Điều 468 đặt trần 20%/năm cho vay dân
  sự; phần vượt trần **vô hiệu**. Điều 466 khoản 5 có quy tắc lãi trên nợ quá
  hạn. Một app "ghi sổ" bắt đầu **tính** lãi là tiến gần hơn tới ranh giới ở
  ADR-0004.

## Quyết định

### Q1 — Lãi nhập gốc (compound) hay không? → **Không.** Lãi đơn trên gốc.

`interest = principal × rate × periods`, tính trên **gốc còn lại**, không tính
lãi trên lãi. Đề xuất vì: (a) BLDS 2015 không cho lãi nhập gốc trừ khi có thoả
thuận rõ, và app không có chỗ nào ghi "hai bên đã thoả thuận nhập gốc"; (b) lãi
kép trên một app cá nhân là công thức để hai người quen cãi nhau bằng số app
tính ra — số mà chính họ không tự tính lại được bằng máy tính bỏ túi. **Nếu
người dùng không tự kiểm được con số, app không nên tự tin đưa ra nó.**

### Q2 — Làm tròn → **int đồng, làm tròn xuống, tại mỗi kỳ, không giữ phần lẻ.**

- Lãi suất lưu là **int phần mười nghìn** (basis point ×10): `15_000` = 1,5%.
  Không phải `double 0.015`, không phải `String "1.5"`. Đủ độ phân giải cho mọi
  lãi suất dân sự người ta nói ra miệng; **không** đủ để mô phỏng ngân hàng —
  và đó là chủ ý.
- Mỗi kỳ tính ra một số `int` bằng phép chia nguyên `~/` — **chỗ duy nhất được
  phép `~/` trên tiền**, và chỉ trong `debt_calc`. ADR-0002 cấm `~/` ở nơi
  khác; ở đây nó là định nghĩa của "làm tròn xuống", được viết ra và có test.
- Làm tròn **xuống**, không làm tròn gần nhất: sai lệch luôn có lợi cho **người
  nợ**, và tổng sai lệch tối đa là *số kỳ* đồng — vài chục đồng trên cả khoản.
  Không ai kiện vì thiếu 30 đồng; có người sẽ thắc mắc vì app "tự thêm" 1 đồng.
- Không cộng dồn phần lẻ qua kỳ. Đơn giản hơn, kiểm được bằng tay, và sai số đã
  bị chặn ở trên.

### Q3 — Trần lãi → **Không cấu hình. Cảnh báo khi vượt 20%/năm, cho lưu.**

- App **không chặn** lãi suất trên trần: nó ghi lại thoả thuận của người dùng,
  và người dùng có quyền ghi một thoả thuận sai luật vào sổ của mình (họ vẫn có
  thể đi đòi phần hợp pháp). Chặn là app tự làm trọng tài.
- App **cảnh báo** một lần khi nhập vượt `20%/năm` với câu nêu rõ phần vượt trần
  có thể không đòi được theo BLDS 2015 Điều 468, và ghi rõ *"app không tư vấn
  pháp luật"*. Cùng tinh thần `BR-15`: cảnh báo, không kẹp.
- Con số 20% là **hằng số có tên** trong `debt_calc`, kèm chú thích điều luật
  và ngày kiểm. Không phải cài đặt: một người dùng đổi trần là một người dùng
  tắt cảnh báo cho chính mình, và cảnh báo này tồn tại vì họ.
- ⚖️ Khi tới lượt implement: pháp chế xác nhận Điều 468 còn hiệu lực và mức
  trần chưa đổi. Nếu đổi, đổi hằng số + bump version, không thêm cài đặt.

### Q4 — Ngày bắt đầu tính → **Từ `date` (ngày phát sinh) mặc định; cho chọn "từ hạn trả" khi tạo.**

- Hai kiểu lãi thật ngoài đời: *lãi vay* (tính từ lúc đưa tiền) và *lãi phạt
  trễ* (tính từ lúc quá hạn). Mặc định là kiểu thứ nhất vì nó là nghĩa thường
  của "cho vay có lãi". Kiểu thứ hai là một cờ trên khoản nợ, chọn **lúc tạo**,
  và **không đổi được** sau khi đã có lần trả nào (đổi là viết lại lịch sử).
- Kỳ tính: **theo ngày**, `dateOnly` như mọi so sánh ngày khác trong app (rule
  12). Lãi tháng đổi thành lãi ngày bằng `× 12 / 365` **trong int space** trước
  khi nhân với gốc — thứ tự phép tính được viết cố định trong `debt_calc` và
  có test biên, vì đổi thứ tự là đổi kết quả làm tròn.
- Ngày chốt lãi = **ngày đang xem** (`currentDateProvider`), không lưu. Lãi tích
  luỹ là **giá trị dẫn xuất** như mọi thứ khác — không có cột `accrued_interest`.
  Lưu nó là tạo nguồn sự thật thứ hai (`BR-18` cùng tinh thần).

### Hình dạng dữ liệu (để ADR-0001 và rule 6 không bị vi phạm im lặng)

- **Không** thêm cột vào `debts`. Bảng mới `interest_terms` (1–0..1 với
  `debts`): `debt_id`, `rate_bp10 INTEGER`, `accrues_from TEXT CHECK IN
  ('date','due_date')`, `created_at`. Khoản không có dòng ở đây = lãi 0 =
  **đúng hành vi hôm nay**, không cần migrate dữ liệu cũ. "Mặc định 0" của chủ
  dự án được thoả bằng *sự vắng mặt của một dòng*, không phải một cột `= 0`.
- Bump `_version` **và** `onUpgrade` tạo bảng (rule 6). File xuất `BF-EXP-01`
  bump `backupFormatVersion`; bản app cũ đọc file mới **từ chối** theo EC-03
  của `BF-EXP-02` — đúng như thiết kế, không phải lỗi.
- Trả nợ: mỗi `Payment` trả **lãi trước, gốc sau** (thứ tự thông thường trong
  dân sự, BLDS Điều 466 nếu không có thoả thuận khác — ⚖️ pháp chế xác nhận).
  Thứ tự này là hằng, không phải cài đặt. `remaining` vì thế tách thành
  `remainingPrincipal` và `accruedInterest`; **`MoneyText` và phiếu nhắc nợ
  (`BF-RMD-02`) phải hiện cả hai**, không gộp — người nhận phiếu có quyền biết
  bao nhiêu là gốc.

## Lý do

1. **Người dùng phải tự kiểm lại được con số bằng máy tính bỏ túi.** Lãi đơn,
   làm tròn xuống, kỳ theo ngày — ba lựa chọn đều phục vụ câu này. Một số không
   tự kiểm được là một số sinh tranh cãi giữa hai người quen, và app đứng giữa.
2. **Không làm trọng tài, nhưng không im lặng.** Cảnh báo vượt trần và cho lưu
   là đúng vị trí của một cuốn sổ: nó ghi thoả thuận, không phán thoả thuận.
3. **Mặc định 0 bằng cách không có dòng** giữ cho toàn bộ code hiện tại đúng
   nguyên mà không có nhánh `if (rate == 0)` rải rác.
4. **Giữ ADR-0002 nguyên vẹn.** Nếu lãi ép được `double` vào `debt_calc`, thì
   mọi số ở app này đứng trên nền có thể lệch; trả giá bằng một bảng và một
   quy tắc làm tròn viết ra là rẻ.

## Hệ quả

- Trước khi viết `BF-DEBT-04-*.md`: đọc ADR này + ADR-0004 hàng 4, rà lại khai
  báo Financial features. "Tính lãi trên khoản đã ghi" theo tôi đọc **không**
  biến app thành bên cho vay — nhưng đó là câu ⚖️ pháp chế phải trả lời trước
  khi upload bản chứa nó, không phải sau.
- BR mới đề xuất (đặt số khi viết file `BF-DEBT-04`, sau `BR-41`): *lãi đơn
  không nhập gốc* · *lãi suất là int phần mười nghìn* · *lãi tích luỹ là dẫn
  xuất, không lưu* · *trả lãi trước gốc sau* · *cảnh báo vượt trần, không
  chặn*. Viết vào `BR-registry.md` lúc đó, không phải bây giờ (quy trình
  `business_specs/README.md`: đừng viết trước cho tính năng chưa tới lượt —
  ADR là chỗ giữ quyết định, registry là chỗ giữ luật đang chạy).
- 5 case bắt buộc của `docs/testing.md` phải thêm: **lãi 0 = hành vi cũ y
  nguyên** (test hồi quy quan trọng nhất), làm tròn xuống ở kỳ lẻ, đúng ngày
  bắt đầu tính, trả một phần chỉ đủ lãi (gốc không đổi), trả dư khi có lãi
  (âm trên gốc, lãi dừng).
- `BF-RMD-02` (phiếu), `BF-EXP-01/02` (file), `BF-OVW-01` (tổng) đều đổi phạm
  vi. Đây là lý do nó nằm ở v2.0+, không phải v1.x.

## Liên quan

- [0002-money-as-int.md](0002-money-as-int.md) — ADR này là bài kiểm tra căng
  nhất của ADR đó.
- [0004-financial-features-scope.md](0004-financial-features-scope.md) hàng 4.
- [../domain_model.md](../domain_model.md) § "Cố tình KHÔNG có" — câu gốc.
