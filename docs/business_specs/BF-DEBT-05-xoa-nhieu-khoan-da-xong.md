# BF-DEBT-05 — Xoá nhiều khoản đã xong

> **Version**: v1.3 · **Trạng thái**: ✅ code xong 2026-09-17 (`specs/delete_settled/`, 18/18 `AC-*`) — trong app `1.3.0+5`, đã upload Closed testing (Alpha) 2026-09-17
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`, `Debt`, `Payment`

## 1. Business Goal

`BF-OVW-05` đã thu gọn thứ đã xong để sổ gọn mà không mất gì. Nhưng có người dùng
vẫn muốn **bỏ hẳn** những khoản cũ đã trả sạch: sổ của một người quen lâu năm có
thể có hàng chục khoản như vậy. Hôm nay họ phải xoá **từng khoản một**, mỗi lần
phải mở khoản đó, vào màn sửa rồi mới tới nút xoá. Dọn 20 khoản như thế là 20 lượt
đi hết cả đường đó.

Tính năng này cho người dùng **chọn từng khoản hoặc chọn tất cả** khoản đã xong
trong sổ của một đối tác, rồi xoá trong **một** thao tác. Hộp xác nhận nói rõ cái
gì sẽ mất và mời xuất sổ ra trước, vì đây là mất dữ liệu thật, không hoàn tác được.

📌 Nguồn: chủ dự án 2026-09-17, tiếp nối câu hỏi của tester 2026-09-15 (*"app có
tính năng xoá lịch sử nợ không?"*), là câu hỏi `BF-OVW-05` §10 để lại. Chốt cùng
ngày: `BR-08` cấm **app tự** xoá; **người dùng chủ động** xoá là hợp lệ.

## 2. Preconditions

- Người dùng đang ở sổ của **một** đối tác.
- Đối tác đó có ít nhất **một** khoản **đã xong** (`BR-48`).

## 3. Main Flow

1. Người dùng bật chế độ chọn để xoá.
2. Hệ thống mở nhóm khoản đã tất toán nếu nó đang thu gọn.
3. Hệ thống hiện ô chọn **chỉ** ở các khoản đã xong (`BR-49`).
4. Người dùng chọn một hoặc nhiều khoản.
5. Hệ thống hiện số khoản đang được chọn.
6. Người dùng chọn xoá.
7. Hệ thống hiện xác nhận nêu **cái gì và bao nhiêu** sẽ mất, và mời xuất sổ ra
   trước (`BR-50`).
8. Người dùng xác nhận.
9. Hệ thống xoá các khoản đã chọn cùng **mọi** lần trả của chúng, trong **một**
   thao tác (`BR-51`).
10. Hệ thống thoát chế độ chọn và báo đã xoá bao nhiêu khoản.

## 4. Alternative Flows

- **AF-01 — Chọn tất cả** (tách ở bước 4). Người dùng chọn tất cả. Hệ thống chọn
  mọi khoản đã xong của đối tác này, và chỉ những khoản đó. Nhập lại ở bước 5.
- **AF-02 — Xuất sổ trước** (tách ở bước 7). Người dùng chọn xuất sổ. Hệ thống
  chạy luồng xuất của `BF-EXP-01`, rồi đưa người dùng về **đúng** xác nhận này với
  lựa chọn giữ nguyên. Xuất xong **không** tự xoá: người dùng vẫn phải xác nhận.
- **AF-03 — Xoá luôn đối tác** (tách ở bước 7). Chỉ khi các khoản đang chọn là
  **mọi** khoản của đối tác: xác nhận có thêm lựa chọn xoá luôn đối tác, **mặc
  định không chọn** (`BR-50`). Người dùng bật lựa chọn đó và xác nhận. Hệ thống xoá
  cả đối tác (`BR-09`) và đưa người dùng về Sổ nợ.
- **AF-04 — Huỷ ở xác nhận** (tách ở bước 8). Không xoá gì. Nhập lại ở bước 4, lựa
  chọn giữ nguyên để người dùng sửa lại.
- **AF-05 — Thoát chế độ chọn** (tách ở bước 4 hoặc 6). Hệ thống bỏ mọi lựa chọn,
  không xoá gì, và trở về danh sách thường.

## 5. Business Rules

- **BR-08** — App không tự xoá đối tác đã sạch nợ; người dùng chủ động xoá là hợp lệ.
- **BR-09** — Xoá đối tác xoá theo mọi khoản và lần trả của họ, xác nhận nêu số
  lượng và số tiền (áp cho `AF-03`).
- **BR-15** — Trả dư giữ số còn lại âm; không được làm mất nó một cách im lặng.
- **BR-16** — Khoản tất toán muộn đã thoát mọi cảnh báo hạn.
- **BR-22** — Khoản đã tất toán không đóng góp vào tổng phải thu / phải trả.
- **BR-48** — "Đã xong" nghĩa là đã tất toán **và không trả dư**.
- **BR-49** — Chỉ khoản đã xong, trong sổ của một đối tác, mới được chọn để xoá nhiều.
- **BR-50** — Xác nhận xoá nhiều nêu số khoản, số lần trả, tổng gốc **tách theo
  chiều**, và mời xuất sổ ra trước; còn 0 khoản thì hỏi xoá luôn đối tác, mặc định
  không.
- **BR-51** — Xoá nhiều khoản là một thao tác: xoá hết, hoặc không xoá gì.

## 6. Edge Cases

- **EC-01 — Khoản trả một phần hoặc chưa trả**: không có ô chọn, chọn tất cả bỏ
  qua nó. Muốn xoá thì xoá từng khoản theo `BF-DEBT-02`, nơi xác nhận nói rõ nó
  còn nợ.
- **EC-02 — Khoản trả dư**: đã tất toán nhưng **không** đã xong (`BR-48`), nên
  không có ô chọn và chọn tất cả bỏ qua nó. Xoá nó cùng một loạt khoản khác là làm
  mất một khoản tiền còn treo giữa hai người mà không ai nhìn thấy (`BR-15`). Vẫn
  xoá từng khoản được theo `BF-DEBT-02`. Hệ quả: một đối tác có khoản trả dư
  **không bao giờ** được hỏi xoá luôn đối tác (`AF-03`), vì các khoản đang chọn
  không thể là mọi khoản của họ.
- **EC-03 — Khoản tất toán sau hạn**: là khoản đã xong (`BR-16`), chọn được như mọi
  khoản đã xong khác, không có cảnh báo hạn nào.
- **EC-04 — Cùng một người, khoản đã xong ở cả hai chiều**: chọn được cả hai. Xác
  nhận nêu tổng gốc **từng chiều riêng** — khoản mình cho vay một số, khoản mình
  vay một số. Không cộng cũng không trừ hai chiều thành một con số: một số gộp
  không cho người dùng biết mình đang xoá lịch sử của chiều nào (`BR-21`).
- **EC-05 — Đối tác không có khoản nào đã xong**: không có lối vào chế độ chọn để xoá.
- **EC-06 — Chưa chọn khoản nào**: không xoá được. Hệ thống không mở xác nhận cho
  0 khoản.
- **EC-07 — Đang ở chế độ chọn để tất toán** (`BF-PAY-02`): không bật được chế độ
  chọn để xoá cùng lúc, và ngược lại. Một danh sách có ô chọn cho hai việc khác nhau
  thì người dùng không biết mình đang tích để làm gì, và nhầm ở đây là mất dữ liệu.
- **EC-08 — Xoá thất bại giữa chừng**: không khoản nào bị xoá (`BR-51`). Hệ thống
  báo lỗi và giữ lựa chọn để người dùng thử lại.
- **EC-09 — Một khoản đang chọn không còn đã xong lúc xác nhận** (ví dụ một lần trả
  của nó vừa bị xoá, khoản đó mở lại): khoản đó rời khỏi lựa chọn. Xác nhận chỉ đếm
  và chỉ xoá những khoản **còn** đã xong.
- **EC-10 — Xoá hết khoản mà không chọn xoá đối tác**: đối tác ở lại với 0 khoản.
  Theo `BR-48` họ không còn "đã sạch nợ", nên họ rời nhóm thu gọn và hiện trong Sổ
  nợ như một người chưa có khoản. Đúng: người dùng đã được hỏi ở `AF-03` và chọn
  giữ lại.

## 7. Postconditions

- **Thành công**: các khoản đã chọn và **toàn bộ** lần trả của chúng biến mất,
  không hoàn tác được. **Mọi tổng tiền giữ nguyên**: phải thu, phải trả, quá hạn,
  số dư đối tác. Các khoản đã xong không còn gì để thu hay trả (`BR-22`). Chỉ các
  **số đếm** đổi: số khoản đã tất toán, số người đã sạch nợ.
- **Thành công kèm `AF-03`**: như trên, và đối tác cũng biến mất khỏi sổ.
- **Huỷ** (`AF-04`, `AF-05`) hoặc **thất bại** (`EC-08`): không có gì đổi.

## 8. Acceptance Criteria

- **AC-DEBT-05-01**
  - **Given** một đối tác có 3 khoản đã tất toán không trả dư, 1 khoản trả một phần
    và 1 khoản chưa trả
  - **When** người dùng bật chọn để xoá và chọn tất cả
  - **Then** đúng 3 khoản đã tất toán được chọn, hai khoản còn lại không có ô chọn

- **AC-DEBT-05-02**
  - **Given** một đối tác có 1 khoản gốc 1.000.000 đã trả 1.200.000, và 1 khoản gốc
    500.000 đã trả đủ 500.000
  - **When** người dùng bật chọn để xoá và chọn tất cả
  - **Then** chỉ khoản 500.000 được chọn; khoản trả dư không chọn được

- **AC-DEBT-05-03**
  - **Given** một khoản có hạn trả 2026-03-01, trả đủ ngày 2026-03-10
  - **When** người dùng bật chọn để xoá
  - **Then** khoản đó chọn được

- **AC-DEBT-05-04**
  - **Given** 2 khoản đã xong, tổng cộng có 5 lần trả đã ghi
  - **When** người dùng chọn cả hai và chọn xoá
  - **Then** xác nhận nêu **2 khoản** và **5 lần trả** sẽ mất, nói rõ không hoàn tác
    được, và mời xuất sổ ra trước

- **AC-DEBT-05-05**
  - **Given** một đối tác có 1 khoản mình cho vay đã xong, gốc 1.000.000, và 1 khoản
    mình vay đã xong, gốc 400.000
  - **When** người dùng chọn cả hai và chọn xoá
  - **Then** xác nhận nêu riêng 1.000.000 phía cho vay và 400.000 phía vay, và
    **không** có con số 1.400.000 hay 600.000 nào

- **AC-DEBT-05-06**
  - **Given** sổ có tổng phải thu 3.000.000 và phải trả 800.000, và một đối tác có 2
    khoản đã xong
  - **When** người dùng xác nhận xoá 2 khoản đó
  - **Then** 2 khoản và mọi lần trả của chúng không còn trong sổ; phải thu vẫn
    3.000.000, phải trả vẫn 800.000

- **AC-DEBT-05-07**
  - **Given** một đối tác chỉ có 2 khoản, cả hai đã xong
  - **When** người dùng chọn tất cả và chọn xoá
  - **Then** xác nhận có lựa chọn xoá luôn đối tác, và lựa chọn đó **đang tắt**

- **AC-DEBT-05-08**
  - **Given** tình huống của `AC-DEBT-05-07`
  - **When** người dùng xác nhận mà **không** bật xoá luôn đối tác
  - **Then** đối tác vẫn còn trong sổ với 0 khoản, và không nằm trong nhóm đã sạch nợ

- **AC-DEBT-05-09**
  - **Given** tình huống của `AC-DEBT-05-07`
  - **When** người dùng bật xoá luôn đối tác rồi xác nhận
  - **Then** đối tác, 2 khoản và mọi lần trả của chúng đều không còn trong sổ

- **AC-DEBT-05-10**
  - **Given** một đối tác có 2 khoản đã xong và 1 khoản còn nợ
  - **When** người dùng chọn cả 2 khoản đã xong và chọn xoá
  - **Then** xác nhận **không** có lựa chọn xoá luôn đối tác

- **AC-DEBT-05-11**
  - **Given** 3 khoản đã xong đang được chọn
  - **When** việc xoá thất bại sau khi đã bắt đầu
  - **Then** cả 3 khoản và mọi lần trả của chúng vẫn còn nguyên, và hệ thống báo lỗi

- **AC-DEBT-05-12**
  - **Given** xác nhận xoá đang hiện cho 2 khoản đã chọn
  - **When** người dùng huỷ
  - **Then** không có gì bị xoá, và 2 khoản đó vẫn đang được chọn

- **AC-DEBT-05-13**
  - **Given** 2 khoản đang được chọn để xoá
  - **When** người dùng thoát chế độ chọn rồi bật lại
  - **Then** không có gì bị xoá, và không khoản nào đang được chọn

- **AC-DEBT-05-14**
  - **Given** một đối tác không có khoản nào đã xong
  - **When** người dùng xem sổ của đối tác đó
  - **Then** không có lối vào chế độ chọn để xoá

- **AC-DEBT-05-15**
  - **Given** nhóm khoản đã tất toán của một đối tác đang thu gọn
  - **When** người dùng bật chọn để xoá
  - **Then** nhóm mở ra, và mọi khoản được chọn đều đang hiện trên màn hình

- **AC-DEBT-05-16**
  - **Given** người dùng đang chọn khoản để tất toán
  - **When** người dùng tìm cách bật chọn để xoá
  - **Then** hai chế độ không cùng bật: không dòng nào có ô chọn cho cả hai việc

- **AC-DEBT-05-17**
  - **Given** 2 khoản đã xong đang được chọn, và trước khi người dùng chọn xoá thì một
    trong hai không còn đã xong (ví dụ một lần trả của nó bị xoá nên nó mở lại)
  - **When** người dùng chọn xoá và xác nhận
  - **Then** xác nhận chỉ nêu **1 khoản**, và chỉ khoản còn đã xong bị xoá; khoản mở
    lại vẫn còn nguyên cùng mọi lần trả của nó

- **AC-DEBT-05-18**
  - **Given** chế độ chọn để xoá đang bật và chưa khoản nào được chọn
  - **When** người dùng tìm cách xoá
  - **Then** không có xác nhận nào hiện ra và không có gì bị xoá

## 9. Liên quan

- `BF-DEBT-02` — **mở rộng**: cùng hệ quả của xoá một khoản (mất mọi lần trả, không
  hoàn tác được), nhưng nhiều khoản trong một lần. Khoản còn nợ và khoản trả dư chỉ
  xoá được theo đường của `BF-DEBT-02` (`EC-01`, `EC-02`).
- `BF-OVW-05` — **tiếp nối**: thu gọn vẫn là câu trả lời mặc định cho sổ dài; đây là
  đường cho người vẫn muốn xoá thật, đúng câu hỏi §10 của nó để lại. Dùng chung định
  nghĩa "đã xong" (`BR-48`). Xoá hết khoản làm một người rời nhóm đã sạch nợ
  (`EC-10`).
- `BF-PAY-02` — **tương tác**: cùng kiểu chọn nhiều, nhưng hai tập chọn không bao
  giờ trùng (còn nợ với đã xong) và hai chế độ không bật cùng lúc (`EC-07`). **Khác**
  cách xử lý lỗi: tất toán giữ lại lần trả đã ghi được, còn xoá thì hết hoặc không
  (`BR-51`).
- `BF-CT-01` — **tương tác**: `AF-03` xoá đối tác theo đúng luật của nó (`BR-09`).
- `BF-EXP-01` — **phụ thuộc**: lời mời xuất sổ ra trước (`AF-02`) là cách duy nhất
  để lấy lại thứ vừa xoá.
- `BF-OVW-01`, `BF-OVW-02` — **bị ảnh hưởng ít**: không tổng tiền nào đổi, chỉ số
  đếm đổi.
- `BF-RMD-01` — **không bị ảnh hưởng**: khoản đã xong không còn nhắc hạn nào đang
  hẹn (`BR-40`), nên không có gì phải huỷ.
