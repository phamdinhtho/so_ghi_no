# Requirements — `debt_edit`

> **Nghiệp vụ**: [`BF-DEBT-02` — Sửa / xoá khoản nợ](../../docs/business_specs/BF-DEBT-02-sua-xoa-khoan-no.md)
> **Phủ các tiêu chí**: `AC-DEBT-02-01` … `AC-DEBT-02-08` (cả 8)
> **Để lại cho lát cắt sau**: không còn `AC-*` nào — nhưng xem "Open Questions",
> có 3 Edge Case trong file `BF-*` chưa có `AC-*` tương ứng.

## Overview

Lát cắt này dựng **màn hình sửa một khoản nợ đã có** và **luồng xoá** nó. Nó
nhận một `debtId`, cho sửa 4 trường mà `BF-DEBT-02` Main Flow bước 4 liệt kê
(số gốc, ngày phát sinh, hạn trả, ghi chú), và dựng đường chữa cho khoản ghi sai
chiều (`AF-02`) vì `BR-10` không cho đổi chiều tại chỗ.

**Dừng ở đâu**: không dựng màn hình *chi tiết* khoản nợ (Main Flow bước 1–2 —
đó là `BF-OVW-02`), không dựng form ghi nợ (đó là `specs/debt_entry/`; lát cắt
này **dùng lại** widget form đó ở chế độ sửa), và không sửa/xoá một *lần trả*
(`BF-PAY-01` AF-04). Số còn lại và trạng thái không được lưu ở đâu — chúng là
dẫn xuất (`BR-18`), nên "tính lại sau khi sửa" ở đây nghĩa là **không làm gì
thêm ngoài việc ghi số gốc mới**.

## User Stories

- Là **người dùng**, tôi muốn **sửa số gốc của một khoản nợ tôi vừa gõ nhầm số
  0** để **con số tổng trong sổ đáng tin lại**.
- Là **người dùng**, tôi muốn **biết phải làm gì khi ghi sai chiều nợ** để
  **không bế tắc ở một ô chọn bị vô hiệu hoá mà không có lời giải thích**.
- Là **người dùng**, tôi muốn **biết mình sắp mất bao nhiêu lần trả trước khi
  xoá một khoản nợ** để **không phá mất phần công sức lớn nhất mình đã ghi**.

## Acceptance Criteria (EARS)

### Mở form sửa & chiều nợ bất biến

**REQ-1**: WHEN người dùng mở luồng sửa một khoản nợ THEN hệ thống SHALL hiển
thị form với `principal`, `date`, `dueDate`, `note` điền sẵn bằng giá trị đang
lưu, và chiều nợ ở dạng **chỉ đọc** (kèm nhãn hoặc icon, không chỉ màu).

**REQ-1.1**: WHILE form sửa đang mở, hệ thống SHALL hiển thị ngay cạnh chiều nợ
chỉ đọc một câu nói rõ rằng chiều nợ không đổi được **và** cách chữa là *xoá
khoản này rồi ghi lại đúng chiều* — làm mờ ô chọn mà không giải thích là chưa
đạt (`AF-02`).

**REQ-1.2**: WHEN người dùng chọn hành động chữa chiều nợ ở REQ-1.1 THEN hệ
thống SHALL hiện xác nhận xoá của REQ-6 trước, và sau khi xoá xong SHALL mở
luồng ghi khoản nợ mới với đối tác / số gốc / ngày / hạn trả / ghi chú điền sẵn
và **chiều nợ chưa chọn** — hệ thống không được đoán chiều (`BF-DEBT-01`
`AC-DEBT-01-03`).

### Lưu bản sửa

**REQ-2**: WHEN người dùng lưu form sửa và mọi kiểm tra đã qua THEN hệ thống
SHALL ghi đúng 4 trường `principal` / `date` / `dueDate` / `note` của khoản nợ
đó, và SHALL giữ nguyên `id`, `contactId`, `direction`, `createdAt` cùng **toàn
bộ lần trả** của nó.

**REQ-2.1**: WHEN bản sửa đã lưu THEN hệ thống SHALL **không** ghi số còn lại
hay trạng thái xuống DB; hai giá trị đó SHALL được tính lại từ số gốc mới và các
lần trả sẵn có, ở một chỗ duy nhất.

**REQ-2.2**: IF số gốc mới lớn hơn tổng đã trả **và** tổng đã trả > 0 THEN trạng
thái SHALL là `trả một phần`, và khoản nợ SHALL được tính lại vào tổng *phải
thu* (`lend`) hoặc *phải trả* (`borrow`) theo đúng chiều của nó — kể cả khi
trước lúc sửa nó đang là `đã tất toán`.

### Số gốc không hợp lệ

**REQ-3**: IF số gốc trong form ≤ 0 hoặc rỗng THEN hệ thống SHALL báo lỗi **ngay
tại ô nhập** và SHALL không gọi lưu (`BR-02`).

**REQ-3.1**: WHEN hệ thống từ chối số gốc ≤ 0 THEN câu lỗi SHALL chỉ sang hành
động **xoá khoản nợ**, và SHALL không đề nghị hạ gốc về 0 như một cách bỏ khoản
nợ — một khoản 0 đồng là rác và vẫn hiện trong mọi danh sách (`EC-02`).

### Hạ số gốc xuống dưới tổng đã trả

**REQ-4**: IF số gốc mới **nhỏ hơn** tổng đã trả THEN hệ thống SHALL cảnh báo
trước khi lưu, nêu rõ số còn lại sẽ thành **âm bao nhiêu**, nêu khả năng người
dùng đang muốn sửa một *lần trả* chứ không phải số gốc, và SHALL chỉ lưu khi
người dùng xác nhận (`EC-01`).

**REQ-4.1**: WHEN người dùng xác nhận cảnh báo REQ-4 THEN số còn lại SHALL đúng
bằng `gốc mới − tổng đã trả` (một số **âm**), trạng thái SHALL là `đã tất toán`,
và hệ thống SHALL **không** kẹp số còn lại về 0 (`BR-15`).

**REQ-4.2**: WHILE một khoản nợ có số còn lại âm, hệ thống SHALL không trừ số âm
đó vào tổng phải thu / phải trả của sổ (`BR-22`).

### Hạn trả

**REQ-5**: WHEN người dùng xoá hạn trả của một khoản đang quá hạn và lưu THEN
khoản nợ SHALL không còn xuất hiện trong bất kỳ danh sách hay số đếm quá hạn nào
— "không có hạn" nghĩa là không thể quá hạn (`BR-11`, `EC-04`).

**REQ-5.1**: WHEN người dùng đặt hạn trả thành một ngày **trước hôm nay** trên
một khoản chưa tất toán THEN khoản nợ SHALL xuất hiện trong danh sách quá hạn
ngay sau khi lưu, và hệ thống SHALL không cảnh báo (`EC-03`).

**REQ-5.2**: WHILE trường hạn trả đang rỗng, hệ thống SHALL không tự gán một hạn
trả mặc định (`BR-11`).

### Xoá khoản nợ

**REQ-6**: WHEN người dùng chọn xoá khoản nợ THEN hệ thống SHALL hiện xác nhận
nêu rõ **cái gì và bao nhiêu** sẽ mất: số tiền gốc kèm chiều nợ, **số lần trả**
sẽ mất theo (số đếm thật của khoản đó), tổng tiền của các lần trả đó, và rằng
không hoàn tác được (`AF-01`, `EC-05`).

**REQ-6.1**: IF khoản nợ chưa có lần trả nào THEN xác nhận SHALL nói rõ điều đó
bằng câu chữ riêng, SHALL không hiển thị "0 lần trả".

**REQ-6.2**: WHEN người dùng xác nhận xoá THEN hệ thống SHALL xoá khoản nợ và
**toàn bộ** lần trả của nó, và mọi tổng / số dư đang hiển thị SHALL cập nhật
ngay, không cần khởi động lại app.

**REQ-6.3**: WHEN một khoản *phải thu* bị xoá THEN tổng phải thu SHALL giảm đúng
bằng **số còn lại** của khoản đó ngay trước khi xoá và tổng phải trả SHALL không
đổi; đối xứng cho một khoản *phải trả*.

**REQ-6.4**: WHEN xoá thành công THEN hệ thống SHALL đưa người dùng ra khỏi màn
hình của khoản vừa xoá, SHALL không hiển thị tiếp chi tiết của một khoản không
còn tồn tại.

### Thứ tự thời gian, đồng thời, và huỷ

**REQ-7**: IF ngày phát sinh mới **sau** ngày của ít nhất một lần trả đã ghi
THEN hệ thống SHALL cảnh báo, nêu số lần trả sớm hơn ngày đó, nhưng SHALL cho
lưu khi người dùng xác nhận (`EC-06`).

**REQ-7.1**: IF cả REQ-4 và REQ-7 cùng thoả THEN hệ thống SHALL hiện **một** hộp
cảnh báo nêu cả hai điều, không hai hộp liên tiếp.

**REQ-8**: IF khoản nợ đang sửa không còn tồn tại lúc lưu (đối tác của nó đã bị
xoá ở nơi khác) THEN hệ thống SHALL báo khoản nợ đã bị xoá, SHALL **không** tạo
lại nó, và SHALL đưa người dùng ra khỏi form (`EC-07`).

**REQ-9**: WHEN người dùng huỷ form sửa THEN sổ SHALL không đổi và SHALL không
có bản nháp nào được lưu.

**REQ-10**: IF thao tác lưu hoặc xoá thất bại THEN hệ thống SHALL hiện thông báo
lỗi và SHALL giữ nguyên dữ liệu người dùng đã điền.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1, REQ-1.1, REQ-1.2 | `AC-DEBT-02-02` | `BR-10` + `AF-02`; REQ-1.2 còn dựa vào `AC-DEBT-01-03` (không đoán chiều) |
| REQ-2, REQ-2.1 | `AC-DEBT-02-01`, `AC-DEBT-02-08` | `BR-18` — trạng thái là dẫn xuất |
| REQ-2.2 | `AC-DEBT-02-01`, `AC-DEBT-02-08` | nhánh `trả một phần` (`BR-14`) ở cả hai chiều |
| REQ-3, REQ-3.1 | `AC-DEBT-02-04` | `BR-02`, `EC-02` |
| REQ-4, REQ-4.1 | `AC-DEBT-02-03` | `EC-01`, `BR-15` — remaining **âm**, không kẹp |
| REQ-4.2 | `AC-DEBT-02-03` | `BR-22` |
| REQ-5, REQ-5.2 | `AC-DEBT-02-05` | `BR-11`, `EC-04` |
| REQ-5.1 | **không có `AC-*`** (`EC-03`) | xem Open Question Q2 |
| REQ-6, REQ-6.1 | `AC-DEBT-02-06` | `EC-05`, Rule 10 của `CLAUDE.md` |
| REQ-6.2, REQ-6.3, REQ-6.4 | `AC-DEBT-02-07` | cascade sang `Payment`; nói rõ cả hai chiều |
| REQ-7, REQ-7.1 | **không có `AC-*`** (`EC-06`) | xem Open Question Q2 |
| REQ-8 | **không có `AC-*`** (`EC-07`) | xem Open Question Q2 |
| REQ-9 | **không có `AC-*`** (§7 Postconditions) | xem Open Question Q2 |
| REQ-10 | **không có `AC-*`** (§7 Postconditions) | xem Open Question Q2 |

## Out of Scope

- **Màn hình chi tiết khoản nợ** (Main Flow bước 1–2: gốc / đã trả / còn lại /
  ngày / hạn / ghi chú / danh sách lần trả) — thuộc `BF-OVW-02`. Lát cắt này chỉ
  là **đích đến** của nút *Sửa* / *Xoá* ở đó, và nhận vào một `debtId`.
- **Form ghi nợ**: do `specs/debt_entry/` (`BF-DEBT-01`) dựng. Lát cắt này dùng
  lại đúng widget đó ở chế độ sửa — **không** dựng form thứ hai song song.
- **Sửa / xoá một lần trả** — `BF-PAY-01` AF-04. Kể cả khi cảnh báo REQ-4 nói
  rằng đó có thể là điều người dùng thật sự muốn, lát cắt này không dựng đường đó.
- **Đổi đối tác của khoản nợ**: Main Flow bước 4 không liệt kê `contactId` trong
  các trường sửa được, nên lát cắt này không cho sửa. Xem Open Question Q1 —
  đây là chỗ file `BF-*` tự mâu thuẫn.
- **Không thêm provider mới, không sửa `lib/providers/app_providers.dart`**:
  `DebtsNotifier.edit(Debt)` và `.delete(int)` đã tồn tại, và `delete` đã
  `ref.invalidate(paymentsProvider)`.
- **Không đổi schema**, nên không bump `_version`, không thêm nhánh `onUpgrade`.
- **Không hiển thị badge quá hạn / số ngày quá hạn** — đó là `BF-DEBT-03` (v1.1).
  REQ-5 và REQ-5.1 chỉ nói về việc khoản nợ **vào / ra** tập quá hạn cho đúng.
- Không có undo, không lưu bản nháp form.

### Ba chỗ dễ sai — đã rà, không im lặng

- **Chiều nợ**: `lend` (phải thu) và `borrow` (phải trả) được sửa **giống nhau**,
  và bất biến trong cả hai chiều (REQ-1, `BR-10`). Chỗ hai chiều khác nhau là
  tổng nào bị ảnh hưởng: REQ-2.2 và REQ-6.3 nói rõ từng chiều.
- **Trả một phần**: REQ-2.2 là nhánh `partial`, kể cả đường `đã tất toán → trả
  một phần` khi tăng gốc (`AC-DEBT-02-08`).
- **Trả dư / trả quá hạn**: trả dư **có** trong phạm vi — REQ-4 tạo ra nó bằng
  cách hạ gốc (`EC-01`), và REQ-4.1/4.2 giữ số còn lại âm, không kẹp. Trả
  **quá hạn** không bị lát cắt này chạm tới: khoản đã tất toán thoát cảnh báo
  hạn là hành vi sẵn có (`BR-16`); REQ-5/5.1 chỉ đổi dữ liệu đầu vào của nó.

## Open Questions

- **Q1 — File `BF-*` tự mâu thuẫn về việc sửa đối tác.** §1 Business Goal nói ba
  lỗi thường gặp là "nhầm số 0, **chọn sai người**, chọn sai chiều", và gọi tính
  năng này là đường chữa duy nhất. Nhưng Main Flow bước 4 chỉ cho sửa *số gốc,
  ngày phát sinh, hạn trả, ghi chú* — không có đối tác, và không có `AC-*` nào
  về nó. Vậy sai đối tác chữa bằng gì? Hai lựa chọn: (a) thêm `contactId` vào
  các trường sửa được — rẻ, vì đổi `contact_id` không phá lần trả nào (lần trả
  gắn vào `debtId`, không vào contact); (b) coi `AF-02` là đường chung cho cả
  sai chiều và sai người — nhưng đường đó **xoá mọi lần trả**, một giá quá đắt
  cho việc chọn nhầm tên. Tạm implement theo Main Flow (không cho sửa đối tác)
  và chờ chốt.
- **Q2 — 5 REQ không trace về `AC-*` nào.** REQ-5.1 (`EC-03`), REQ-7 + REQ-7.1
  (`EC-06`), REQ-8 (`EC-07`), REQ-9 và REQ-10 (§7 Postconditions). Không phải
  scope creep: cả 5 đều đã được viết ra trong file `BF-*`, chỉ là ở mục Edge
  Cases / Postconditions chứ không ở mục 8 Acceptance Criteria. Đề nghị bổ sung
  `AC-DEBT-02-09` (EC-03), `-10` (EC-06), `-11` (EC-07) vào file nghiệp vụ để
  chuỗi trace liền mạch. Tôi **không** tự sửa file `BF-*`.
- **Q3 — `AF-02` điền sẵn tới đâu?** Đề xuất ở REQ-1.2: điền sẵn đối tác, số
  gốc, ngày, hạn trả, ghi chú; **để trống chiều nợ**. Cần xác nhận. Việc này cần
  `DebtEntryScreen` nhận một tham số "giá trị ban đầu" — `specs/debt_entry/` đã
  **cố ý hoãn** tham số đó cho lát cắt nào cần tới, nên nó thuộc phạm vi ở đây;
  xem `design.md` mục "Phụ thuộc vào `specs/debt_entry/`". Lát cắt đó cũng chưa
  tách một widget form gộp (form nằm trong `DebtEntryScreen`), nên cần thống
  nhất với chủ lát cắt đó xem tách `DebtForm` hay chỉ dùng lại các widget lá.
- **Q4 — Ranh giới của cảnh báo REQ-4.** Đề xuất: chỉ cảnh báo khi
  `gốc mới < tổng đã trả` (số còn lại thành âm). Trường hợp
  `gốc mới == tổng đã trả` (còn lại đúng 0, thành `đã tất toán`) là hợp lệ và
  phổ biến → **không** cảnh báo. Cần xác nhận, vì `EC-01` chỉ nói "xuống dưới
  tổng đã trả".
- **Q5 — `EC-07` phát hiện thế nào?** `DebtRepository.update` trả `void`, nên
  sửa một dòng đã bị xoá là một no-op **im lặng** — không có lỗi nào để bắt.
  Lát cắt này phát hiện bằng cách theo dõi `debtsProvider` (chi tiết ở
  `design.md`). Muốn chắc hơn thì `update` phải trả số dòng bị ảnh hưởng **và**
  `DebtsNotifier.edit` phải throw khi bằng 0 — cả hai đụng file dùng chung
  (`lib/providers/app_providers.dart`), nên là một quyết định riêng, không phải
  của lát cắt này.
