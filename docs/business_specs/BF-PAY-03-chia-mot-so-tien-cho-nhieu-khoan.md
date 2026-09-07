# BF-PAY-03 — Chia một số tiền cho nhiều khoản

> **Version**: v1.3 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Debt`, `Payment`

## 1. Business Goal

Ngoài đời người ta trả tiền theo **số tiền có trong tay**, không theo từng khoản
nợ. Một người vay ba lần rồi đưa 400.000 — số đó không khớp khoản nào, và sổ hiện
tại bắt người dùng tự chia: mở từng khoản, tự cộng trừ, tự nhớ đã trừ tới đâu.
Chính chỗ tự cộng trừ đó là chỗ sai, và nó sai âm thầm.

Tính năng này nhận **một số tiền** rồi chia cho các khoản của cùng một người:
app đề xuất cách chia, người dùng sửa lại cho khớp thực tế, và sổ ghi đúng những
gì đã thoả thuận. `BF-PAY-01` trả cho **một** khoản, `BF-PAY-02` trả **trọn** nhiều
khoản — đây là ô còn trống ở giữa: **một số tiền lẻ, nhiều khoản**.

📌 Nguồn: phản hồi tester 2026-09-07 — *"người nợ đang có nhiều khoản, họ thanh
toán một số tiền khác thì sao? chẳng lẽ phải bấm tất toán từng khoản đơn lẻ?"*

## 2. Preconditions

- Người dùng đang ở **sổ của một đối tác** (`BF-OVW-02`).
- Đối tác đó có **ít nhất hai khoản còn nợ** ở **cùng một chiều**. Một khoản thì
  `BF-PAY-01` đã đủ và ngắn hơn.

## 3. Main Flow

1. Người dùng mở sổ của một đối tác và chọn hành động "Chia một số tiền".
2. Hệ thống hỏi **số tiền nhận được** (và hỏi **chiều nợ** nếu người đó đang có nợ
   cả hai chiều — `AF-01`).
3. Người dùng nhập số tiền.
4. Hệ thống liệt kê các khoản **còn nợ** của chiều đó theo thứ tự `BR-45`, **tự tích
   chọn và điền sẵn** phần chia **theo tỉ lệ số còn lại** (`BR-46`), và hiển thị
   **số chưa phân bổ**.
5. Người dùng tích thêm hoặc bỏ tích từng khoản, và sửa số tiền của từng khoản.
6. Hệ thống cập nhật **số chưa phân bổ** sau mỗi lần sửa, và cho biết còn thiếu hay
   đã đủ.
7. Hệ thống điền sẵn **một ô ghi chú dùng chung cho cả lần chia**, dạng *"Chia từ
   400.000 ngày 07/09"*; người dùng sửa hoặc xoá được.
8. Người dùng xác nhận khi số chưa phân bổ bằng 0 (`BR-43`).
9. Hệ thống tạo **một lần trả cho mỗi khoản có phần chia lớn hơn 0**, ngày trả là
   hôm nay, mỗi lần trả mang đúng nội dung ô ghi chú ở bước 7.
10. Hệ thống cập nhật số còn lại, trạng thái từng khoản và các tổng, rồi quay về sổ
    của đối tác.

## 4. Alternative Flows

- **AF-01 — Đối tác có nợ ở cả hai chiều** (tách ở bước 2). Hệ thống chỉ chào những
  chiều có **từ 2 khoản còn nợ trở lên**: cả hai chiều đủ điều kiện thì bắt chọn
  **trước khi** liệt kê; chỉ một chiều đủ thì dùng luôn chiều đó và **không hỏi**.
  Không có lựa chọn "cả hai" — tiền một người trả cho mình không trừ được vào tiền
  mình nợ họ (`BR-44`, `BR-21`).
- **AF-02 — Số tiền lớn hơn tổng còn nợ** (tách ở bước 4). Hệ thống chia hết mọi
  khoản mà vẫn còn dư. Hệ thống **nêu rõ dư bao nhiêu** và buộc người dùng chọn một
  trong hai: **giảm số tiền nhận xuống**, hoặc đặt phần dư vào **một khoản cụ thể**
  (khoản đó thành trả dư, số còn lại âm — `BR-15`). Không có đường thứ ba, vì phần
  dư không có chỗ nào trong sổ để sống (`BR-43`).

  📌 **Lựa chọn mặc định là giảm số tiền nhận** (chốt 2026-09-07). Một số lớn hơn
  tổng còn nợ hầu hết là **gõ nhầm** — thừa một số 0 — chứ không phải trả dư thật.
  Đặt phần dư vào một khoản vẫn làm được nhưng phải **chủ động chọn**, vì nó tạo ra
  một khoản có số còn lại âm và đó phải là việc cố ý.
- **AF-03 — Bỏ tích hết mọi khoản** (tách ở bước 5). Không còn khoản nào nhận tiền;
  hệ thống vô hiệu nút xác nhận và nói rõ vì sao. Không lưu gì.
- **AF-04 — Người dùng tự chia toàn bộ** (tách ở bước 5). Người dùng xoá hết số app
  điền sẵn và gõ lại theo thoả thuận thật ("số này trả cho khoản tháng 7"). Hệ thống
  **không** tự sắp lại theo thứ tự gợi ý sau đó — gợi ý chỉ chạy một lần ở bước 4
  (`BR-45`).
- **AF-05 — Huỷ giữa chừng** (tách ở bất kỳ bước nào từ 3 đến 7). Không có lần trả
  nào được tạo, không có gì đổi.
- **AF-06 — Lỗi khi lưu một phần** (tách ở bước 8). Một số lần trả tạo được, một số
  thất bại (ví dụ khoản bị xoá ở nơi khác giữa chừng). Hệ thống **giữ lại** những
  lần trả đã tạo và báo lỗi nêu rõ khoản nào chưa ghi được — cùng lý do với
  `BF-PAY-02` `AF-05`: một lần trả đã ghi là một giao dịch thật, xoá nó đi là xoá
  lịch sử.

## 5. Business Rules

- **BR-01** — Mọi phần chia là số nguyên đồng; không có phần thập phân ở bất kỳ đâu.
- **BR-02** — Số tiền nhận được phải dương.
- **BR-13** — Mỗi lần trả thuộc đúng một khoản; không có lần trả trải trên nhiều khoản.
- **BR-14** — Khoản đang `trả một phần` là trường hợp thường; phần chia gợi ý tính
  trên **số còn lại**, không phải số gốc.
- **BR-15** — Trả dư được phép, có cảnh báo, và số còn lại thành âm — không kẹp về 0.
- **BR-16** — Trả sau hạn được phép và không bị chặn.
- **BR-18** — Trạng thái từng khoản là dẫn xuất, tự cập nhật sau khi lần trả được ghi.
- **BR-22** — Khoản đã tất toán không đóng góp vào tổng, và khoản trả dư không trừ
  vào khoản khác.
- **BR-42** — Một lần chia vẫn tạo **N lần trả riêng lẻ**; sổ không có khái niệm
  "lần trả gộp".
- **BR-43** — Tổng các phần chia phải **đúng bằng** số tiền nhận; còn dư chưa phân
  bổ thì không cho lưu.
- **BR-44** — Một lần chia chỉ chạm khoản của **một đối tác** và **một chiều nợ**.
- **BR-45** — Thứ tự khoản: **quá hạn → sắp tới hạn → cũ nhất**. Quyết định thứ tự
  hiển thị và nơi dồn phần lẻ, **không** quyết định ai được trả trước.
- **BR-46** — Phần chia gợi ý tính **theo tỉ lệ số còn lại**, làm tròn xuống tới
  đồng, phần lẻ dồn vào khoản đầu còn chỗ; là đề xuất, không phải ràng buộc.

## 6. Edge Cases

- **EC-01 — Khoản đang `trả một phần`**: phần chia gợi ý cho khoản đó tối đa bằng
  **số còn lại**. Người dùng thấy số còn lại, không phải số gốc (`BR-14`).
- **EC-02 — Trả dư một khoản cụ thể**: chỉ xảy ra khi người dùng **cố ý** gõ cho một
  khoản nhiều hơn số còn lại của nó. Hệ thống cảnh báo nêu rõ dư bao nhiêu cho khoản
  nào, cho lưu nếu xác nhận; khoản đó thành `đã tất toán` với số còn lại âm (`BR-15`).
- **EC-03 — Trả sau hạn**: không chặn, không cảnh báo. Khoản tất toán rồi thì thoát
  mọi cảnh báo hạn kể cả khi trả muộn (`BR-16`).
- **EC-04 — Cùng một người có nợ cả hai chiều**: bắt chọn chiều trước (`AF-01`). Hệ
  thống không tự bù trừ, và số dư hiển thị của đối tác vẫn là số bù trừ như cũ
  (`BR-21`) — hai chuyện khác nhau.
- **EC-05 — Chỉ còn đúng một khoản còn nợ**: không có gì để chia. Hệ thống dẫn người
  dùng sang `BF-PAY-01` thay vì mở một màn chia có đúng một dòng.
- **EC-06 — Số tiền quá nhỏ so với tổng còn nợ**: sau khi làm tròn xuống, một số
  khoản nhận **0 đồng**. Những khoản đó **không** sinh lần trả nào (bước 9), nhưng
  vẫn hiện trong danh sách với phần chia 0 để người dùng thấy và sửa được.
- **EC-07 — Phần lẻ khi chia tỉ lệ**: mọi phần là số nguyên đồng (`BR-01`), làm tròn
  **xuống**; phần còn thừa (tối đa N−1 đồng với N khoản) dồn vào khoản **đầu tiên còn
  chỗ nhận** theo `BR-45` — "còn chỗ" vì phần chia của một khoản không được vượt số
  còn lại của nó. Không làm tròn lên ở đâu cả, và tổng khớp tuyệt đối (`BR-43`).
- **EC-08 — Khoản bị xoá ở nơi khác trong lúc đang chia**: khoản đó bị bỏ qua khi
  lưu, hệ thống báo rõ, và các lần trả khác vẫn được giữ (`AF-06`).
- **EC-09 — Ngày trả**: mặc định hôm nay, không cho sửa — giống `BF-PAY-02`. Cần một
  ngày khác thì ghi bằng `BF-PAY-01`.
- **EC-10 — Người dùng sửa số tiền nhận sau khi đã chia tay**: hệ thống **không** tự
  chia lại đè lên số người dùng đã gõ; nó chỉ cập nhật lại **số chưa phân bổ** để
  người dùng thấy mình đang thừa hay thiếu (`AF-04`, `BR-45`).

## 7. Postconditions

- **Thành công**: mỗi khoản có phần chia lớn hơn 0 nhận đúng một lần trả bằng đúng
  phần chia đó, ngày hôm nay. Số còn lại, trạng thái từng khoản, số dư đối tác và
  các tổng ở màn khác cập nhật ngay. Tổng các lần trả vừa tạo bằng đúng số tiền nhận.
- **Huỷ giữa chừng**: không có lần trả nào được tạo, sổ không đổi.
- **Lỗi một phần** (`AF-06`): các lần trả đã ghi được giữ nguyên, lỗi được nêu rõ
  kèm tên khoản chưa ghi được.

## 8. Acceptance Criteria

- **AC-PAY-03-01**
  - **Given** một đối tác có 3 khoản cho vay còn nợ: 500.000 (12/07), 300.000 (03/08),
    200.000 (21/08) — tổng còn nợ 1.000.000, không khoản nào có hạn trả
  - **When** người dùng chia một số tiền 400.000 và giữ nguyên đề xuất của hệ thống
  - **Then** ba khoản nhận lần lượt **200.000 · 120.000 · 80.000** (tỉ lệ 5:3:2),
    tổng đúng 400.000, và **không khoản nào tất toán** — cả ba vẫn còn nợ (`BR-46`)

- **AC-PAY-03-02**
  - **Given** ba khoản còn nợ **100.000 mỗi khoản** (tổng 300.000), trong đó khoản
    03/08 **đã quá hạn**
  - **When** người dùng chia 100.000 và giữ nguyên đề xuất
  - **Then** khoản quá hạn 03/08 **nằm trên cùng** danh sách (`BR-45`) và nhận
    **33.334**; hai khoản kia nhận 33.333 — phần lẻ 1 đồng dồn vào khoản đầu, tổng
    đúng 100.000. Thứ tự **không** làm khoản quá hạn được trả nhiều hơn phần tỉ lệ
    của nó (`BR-46`)

- **AC-PAY-03-03**
  - **Given** hệ thống đã điền sẵn 300.000 cho khoản A và 100.000 cho khoản B
  - **When** người dùng bỏ tích khoản A
  - **Then** số chưa phân bổ tăng lại đúng 300.000, nút xác nhận bị vô hiệu, và không
    có lần trả nào được tạo cho tới khi phân bổ đủ

- **AC-PAY-03-04**
  - **Given** người dùng đã nhập số tiền nhận 400.000
  - **When** người dùng sửa tay thành 250.000 cho khoản A và 150.000 cho khoản B
  - **Then** số chưa phân bổ bằng 0 và hệ thống cho lưu; hai lần trả được tạo đúng
    bằng hai số người dùng đã gõ, không phải theo đề xuất ban đầu

- **AC-PAY-03-05**
  - **Given** tổng còn nợ của đối tác là 1.000.000
  - **When** người dùng nhập số tiền nhận 1.200.000
  - **Then** hệ thống nêu rõ dư 200.000 và **không cho lưu** cho tới khi người dùng
    đặt phần dư vào một khoản cụ thể hoặc giảm số tiền nhận xuống

- **AC-PAY-03-06**
  - **Given** một đối tác có **2 khoản cho vay** còn nợ và **2 khoản đi vay** còn nợ
  - **When** người dùng mở màn chia
  - **Then** hệ thống bắt chọn chiều trước, và chỉ liệt kê khoản của chiều đã chọn;
    không khoản nào của chiều kia nhận tiền
  - **Và** nếu chiều đi vay chỉ có **1** khoản còn nợ thì hệ thống **không hỏi** — nó
    dùng luôn chiều cho vay, vì mở màn chia cho đúng một dòng là thứ `AC-PAY-03-10`
    sinh ra để tránh

- **AC-PAY-03-07**
  - **Given** một khoản đang `trả một phần`, gốc 1.000.000 đã trả 600.000
  - **When** khoản đó xuất hiện trong màn chia
  - **Then** phần chia đề xuất cho nó không vượt quá **400.000** — số còn lại, không
    phải số gốc

- **AC-PAY-03-08**
  - **Given** người dùng đã phân bổ đủ và bấm xác nhận
  - **When** một trong các khoản đã bị xoá ở nơi khác
  - **Then** các lần trả cho những khoản còn lại vẫn được ghi, và hệ thống nêu rõ
    khoản nào không ghi được — không lần trả nào đã ghi bị xoá đi

- **AC-PAY-03-09**
  - **Given** người dùng đang ở giữa màn chia với các số đã điền
  - **When** người dùng huỷ
  - **Then** không có lần trả nào được tạo và mọi khoản giữ nguyên số còn lại

- **AC-PAY-03-10**
  - **Given** một đối tác chỉ còn **một** khoản còn nợ
  - **When** người dùng mở sổ của người đó
  - **Then** không có đường vào chia một số tiền — ghi lần trả cho khoản đó đi qua
    `BF-PAY-01` (`EC-05`)

- **AC-PAY-03-11**
  - **Given** người dùng đang nhập số tiền nhận được
  - **When** người dùng nhập số 0, số âm, hoặc số có phần thập phân
  - **Then** hệ thống từ chối **ngay tại chỗ nhập**, không đợi tới lúc lưu
    (`BR-01`, `BR-02`)

- **AC-PAY-03-12**
  - **Given** người dùng đã phân bổ đủ và xác nhận
  - **When** các lần trả được tạo
  - **Then** mọi lần trả mang ngày **hôm nay**, và màn chia không có chỗ chọn ngày
    khác (`EC-09`)

- **AC-PAY-03-13**
  - **Given** người dùng chia 400.000 cho hai khoản vào ngày 07/09
  - **When** các lần trả được tạo mà người dùng **không** sửa ô ghi chú
  - **Then** cả hai lần trả mang cùng ghi chú *"Chia từ 400.000 ngày 07/09"*; nếu
    người dùng có sửa ô đó thì cả hai mang nội dung đã sửa, **kể cả khi để trống**

📌 **`AC-PAY-03-10`, `-11`, `-12` được thêm 2026-09-07**, sau khi
`specs/split_payment/requirements.md` phát hiện ba `REQ-x` không trace về đâu được.
Ba hành vi đó **đã có** trong file này từ đầu, nhưng nằm ở `EC-05` / `BR-01,02` /
`EC-09` — tức là đã nghĩ tới nhưng chưa đưa thành tiêu chí nghiệm thu. Bài học giữ
lại: bảng trace của tầng dưới là thứ **kiểm tra ngược** tầng trên, không chỉ là thủ
tục chép mã.

## 9. Liên quan

- `BF-PAY-01` — **mở rộng**: cùng tạo lần trả theo `BR-13`, nhưng ở đây một thao tác
  sinh nhiều lần trả. Là lối thoát khi chỉ còn một khoản (`EC-05`) và khi cần ngày
  trả khác hôm nay (`EC-09`).
- `BF-PAY-02` — **anh em, không thay thế nhau**: `BF-PAY-02` trả **trọn** nhiều khoản
  (số tiền do sổ quyết định), `BF-PAY-03` chia **một số tiền lẻ** (số tiền do người
  trả quyết định). Hai câu hỏi khác nhau của cùng một người dùng.
- `BF-OVW-02` — **phụ thuộc**: đường vào nằm trong sổ của một đối tác; số dư đối tác
  cập nhật ngay sau khi chia.
- `BF-DEBT-03` — **phụ thuộc**: thứ tự gợi ý `BR-45` dùng đúng khái niệm quá hạn và
  sắp tới hạn của tính năng này (`BR-37`, `BR-20`).
- `BF-OVW-01` — **bị ảnh hưởng**: tổng phải thu / phải trả và số dư ròng đổi ngay.
- `BF-RMD-01` — **bị ảnh hưởng**: khoản nào tất toán sau khi chia thì thông báo đã
  hẹn của nó phải bị huỷ (`BR-40`).

## 10. Điểm cần chốt

- **Chưa cho chia across nhiều đối tác** (`BR-44`). Đúng cho ca tester vừa nêu (một
  người đưa tiền), nhưng ca "nhóm đi ăn chung, một người trả hộ cả nhóm" thì không
  phủ. Để mở, chưa làm — nếu tester hỏi tiếp thì đây là chỗ mở rộng tự nhiên.
- **Đường vào**: hiện chốt là sổ của một đối tác. Có nên có thêm ở màn Sổ nợ tổng
  không? Nghiêng về **không** — ở đó chưa biết tiền của ai, mà `BR-44` bắt phải biết
  trước.

📌 **Ba điểm đã chốt 2026-09-07** và đã chuyển vào thân file, không còn là câu hỏi:

| Điểm | Chốt | Nằm ở đâu |
|---|---|---|
| Ghi chú tự điền cho N lần trả | **Có**, một ô dùng chung, **sửa được** trước khi lưu | Main Flow bước 7 · `AC-PAY-03-13` |
| Tên hiển thị của thao tác | **"Chia một số tiền"** — trung tính cho cả hai chiều, vì chiều `borrow` là người dùng **đi trả** chứ không phải nhận | Main Flow bước 1 |
| Phần dư khi số tiền vượt tổng nợ | Mặc định gợi ý **sửa lại số tiền**; đặt vào một khoản là lựa chọn phụ | `AF-02` |
| **Cách chia** | **Theo tỉ lệ số còn lại**, không phải vét dần | `BR-46` · `AC-PAY-03-01`, `-02` |
| Khi nào hỏi chiều | Chỉ chào chiều có **≥ 2 khoản còn nợ**; một chiều đủ thì không hỏi | `AF-01` · `AC-PAY-03-06` |

⚠️ **Về "cách chia": chủ dự án chốt tỉ lệ sau khi được nêu rõ hệ quả** — trả một
phần tổng nợ thì không khoản nào tất toán, và khoản quá hạn không được trả trước.
`AC-PAY-03-01` và `-02` đã được viết lại theo số của cách tỉ lệ; bản cũ mô tả cách
vét dần. Xem `BR-45` để biết luật thứ tự đổi nghĩa thế nào.
