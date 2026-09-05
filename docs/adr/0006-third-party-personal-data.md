# ADR-0006 — Dữ liệu cá nhân của người KHÔNG dùng app (đối tác trong sổ)

- **Ngày**: 2026-09-05
- **Trạng thái**: **Proposed** — chờ **pháp chế** xác nhận ba điểm đánh dấu
  ⚖️ bên dưới, rồi chủ dự án chuyển sang Accepted. Phần mô tả *app hiện làm gì*
  là sự thật đã kiểm trong code; phần *vai trò pháp lý* là cách đọc của người
  không phải luật sư.
- **Nguồn**: finding `F-008` + câu hỏi 7, 8 trong § 10 của
  `review-specs-so-ghi-no-20260829.md`.

## Bối cảnh

Mọi tài liệu về quyền riêng tư của app — ADR-0003, `BR-23`, privacy site — nói
về **dữ liệu của người dùng**: sổ của bạn nằm trên máy bạn, không rời đi. Đúng,
nhưng thiếu một nửa. Phần lớn dữ liệu trong sổ là **về người khác**: tên đối
tác (bắt buộc), số điện thoại (tuỳ chọn), ghi chú, và quan trọng nhất là *"người
này đang nợ tôi bao nhiêu"*. Những người đó không cài app, không đọc privacy
policy, không bấm đồng ý gì.

Pháp luật Việt Nam về dữ liệu cá nhân đang ở giai đoạn chuyển tiếp: Nghị định
13/2023/NĐ-CP (hiệu lực 01/07/2023) định nghĩa *Bên Kiểm soát*, *Bên Xử lý*,
*Bên Kiểm soát và xử lý*, và quyền của chủ thể dữ liệu (trong đó có quyền yêu
cầu xoá). Luật Bảo vệ dữ liệu cá nhân 2025 đã được Quốc hội thông qua và theo
tôi hiểu có hiệu lực từ 01/01/2026, kèm nghị định hướng dẫn thay thế/sửa NĐ 13.
⚖️ **Pháp chế xác nhận**: văn bản nào đang có hiệu lực tại thời điểm đọc, và
Luật 2025 có miễn trừ cho *xử lý phục vụ hoạt động cá nhân, gia đình* hay không
— đây là câu quyết định toàn bộ mục "Vai trò" bên dưới có áp dụng cho người dùng
app hay không.

Review ngày 2026-08-29 nêu đúng chỗ trống: không tài liệu nào trả lời (a) ai là
bên kiểm soát dữ liệu của người nợ, (b) cơ sở xử lý là gì, (c) người nợ yêu cầu
xoá thì sao. Privacy site chỉ nói *"gỡ app là xoá hết"* — đó là xoá của *chủ
sổ*, không phải câu trả lời cho *người trong sổ*.

## Quyết định

### 1. Vai trò

| Ai | Vai trò | Vì sao |
|---|---|---|
| **Người phát hành app** (chủ repo) | **Không có vai trò xử lý nào.** Không phải Bên Kiểm soát, không phải Bên Xử lý | Không một byte dữ liệu nào tới được người phát hành: không server, không tài khoản, không analytics, không crash report (ADR-0003, `BR-23`, manifest không có `INTERNET`). Không có gì để "xử lý thay" ai. Bên Xử lý là bên xử lý *thay mặt* Bên Kiểm soát — điều kiện tiên quyết là có nhận dữ liệu, và điều kiện đó không xảy ra |
| **Người dùng app** (chủ sổ) | Người **quyết định mục đích và phương tiện** xử lý — nếu luật áp dụng cho họ, họ là Bên Kiểm soát của dữ liệu đối tác | Họ quyết ghi ai, ghi gì, giữ bao lâu, xoá khi nào. App là công cụ, như một cuốn sổ giấy |
| **Đối tác trong sổ** | Chủ thể dữ liệu | Dữ liệu là về họ |

⚖️ **Pháp chế xác nhận**: (i) người phát hành app có đúng là **ngoài phạm vi**
khi hoàn toàn không tiếp cận dữ liệu; (ii) một cá nhân ghi sổ nợ cho việc vay
mượn cá nhân/hộ gia đình có thuộc **miễn trừ** nào không, hay vẫn là Bên Kiểm
soát đầy đủ; (iii) một **hộ kinh doanh** (tiệm tạp hoá ghi nợ khách) có bị đối
xử khác cá nhân không — đây là nhóm người dùng thật của app.

**Hệ quả của bảng này cho app**: app không thể và không cố "tuân thủ thay" người
dùng. Cái app *có thể* làm là (a) không tự tạo ra rủi ro (không thu, không gửi,
không giữ bản sao ở đâu), và (b) bảo đảm người dùng **có công cụ** để thực hiện
nghĩa vụ của họ nếu bị yêu cầu — đặc biệt là xoá.

### 2. Cơ sở xử lý (về phía người dùng)

Dữ liệu về đối tác được ghi **vì có một quan hệ nợ thật** giữa hai người — khoản
đã vay/mua trả chậm ngoài đời. Cách đọc của tôi: đây là xử lý cần thiết để
**thực hiện một thoả thuận dân sự** mà chủ thể dữ liệu là một bên, không phải
xử lý dựa trên "đồng ý" (không ai xin chữ ký người nợ trước khi ghi sổ, và bắt
họ ký là vô lý với một cuốn sổ tạp hoá).

⚖️ **Pháp chế xác nhận**: căn cứ nào trong các trường hợp *không cần đồng ý*
của NĐ 13/2023 (Điều 17) hoặc điều tương ứng của Luật 2025 khớp với tình huống
này. App **không** hỏi người dùng "bạn có cơ sở pháp lý không" — nó không có
cách nào kiểm được, và một hộp thoại như thế chỉ là làm màu.

### 3. Người trong sổ yêu cầu xoá — app đã có gì, thiếu gì

**Đã có, kiểm trong code và spec (2026-09-05):**

- **Xoá đối tác** (`BF-CT-01` AF-03): xoá một người là xoá **trọn** mọi khoản nợ
  và mọi lần trả của người đó — `ON DELETE CASCADE` trên `debts.contact_id` và
  `payments.debt_id` trong schema. Hộp xác nhận **nêu số khoản và tổng tiền sẽ
  mất** (EC-03), cả hai chiều nếu có (EC-04), theo rule 10 của `CLAUDE.md`.
  Không có "xoá mềm", không có thùng rác, không có bản sao trên server để khôi
  phục — xoá là xoá thật, và đó **đúng là điều một yêu cầu xoá cần**.
- **Xoá một khoản** (`BF-DEBT-02`): nếu chỉ một khoản bị tranh cãi.
- **Không có bản sao nào app tự tạo**: Android Auto Backup đã tắt (ADR-0003 bổ
  sung 2026-08-22), nên "xoá trong app" thật sự là xoá khỏi máy.

**Nằm ngoài tầm với của app — người dùng phải tự làm, và tài liệu phải nói rõ:**

- **File xuất** (`BF-EXP-01`, `BR-29`): mỗi bản xuất là một file người dùng tự
  giữ ở đâu đó, chứa **cả sổ**, tức cả dữ liệu người đã xoá. App không biết file
  đó ở đâu và không xoá được. Nếu người dùng nhận yêu cầu xoá, họ phải xoá/ghi
  đè các bản xuất cũ, hoặc xuất bản mới sau khi xoá rồi bỏ bản cũ.
- **Phiếu nhắc nợ đã gửi** (`BF-RMD-02`, `BR-27`): đã nằm trong tay người nhận
  (thường chính là người nợ). Không có gì để làm thêm.

**Cố tình không làm:**

- Không thêm luồng "tiếp nhận yêu cầu của chủ thể dữ liệu" trong app. Người yêu
  cầu không dùng app; yêu cầu tới qua lời nói/tin nhắn ngoài đời; hành động
  đáp ứng là **bấm xoá** — nút đã có. Một "quy trình" trong app cho việc này là
  UI không ai bấm.
- Không thêm thời hạn lưu tự động ("xoá đối tác sau N năm không nợ"). Sổ nợ có
  giá trị chính vì nó nhớ lâu; tự xoá là mất tiền của người dùng một cách im
  lặng — cùng loại lỗi với kẹp `remaining` về 0 (`BR-15`).
- Không phân xử mâu thuẫn giữa *quyền yêu cầu xoá* của người nợ và *nhu cầu giữ
  bằng chứng khoản còn nợ* của chủ sổ. ⚖️ Đây là câu hỏi pháp lý (nghĩa vụ xoá
  có ngoại lệ khi còn tranh chấp/nghĩa vụ dân sự chưa xong không?). App cho
  người dùng công cụ xoá và **không ép** họ giữ; quyết định là của họ.

## Lý do

1. **Nói đúng vai trò của mình thì mới nói đúng nghĩa vụ.** Nếu ghi mập mờ
   "chúng tôi bảo vệ dữ liệu người nợ" thì tự nhận một vai không có thật, và
   không có cách nào thực hiện lời hứa đó — người phát hành không chạm được dữ
   liệu để mà bảo vệ hay xoá.
2. **Offline-only là câu trả lời mạnh nhất cho bên thứ ba, không chỉ cho người
   dùng.** Dữ liệu của người nợ không nằm trong bất kỳ hệ thống nào ngoài chính
   cái máy của người họ đang nợ. Không có kho tập trung nào để lộ 10.000 người
   nợ cùng lúc. Đây là lý do ADR-0003 đáng giữ hơn nữa, không phải lý do để nới.
3. **Xoá phải là xoá thật, và đã là như vậy.** Cascade + không bản sao + xác
   nhận nêu rõ số lượng: ba thứ này được làm vì lý do khác (an toàn dữ liệu,
   UX), nhưng chúng cũng chính là thứ một yêu cầu xoá cần. Không phải làm thêm,
   chỉ phải **nói ra**.

## Hệ quả

- **Privacy site cần một đoạn mới** (vi + en) — đề xuất, **chưa sửa**, vì
  [../privacy-site/index.html](../privacy-site/index.html) là nguồn sự thật
  duy nhất và mọi sửa ở đó là chữ người dùng + Google đọc; chủ dự án duyệt câu
  chữ rồi mới deploy. Nội dung gợi ý, đặt ngay sau "Xoá dữ liệu":

  > **Dữ liệu của người khác trong sổ của bạn.** Tên, số điện thoại và các
  > khoản nợ bạn ghi là dữ liệu về người khác, và chỉ nằm trên máy của bạn —
  > chúng tôi không nhận, không thấy, không giữ. Bạn là người quyết định ghi gì
  > và giữ bao lâu. Nếu ai đó yêu cầu bạn xoá thông tin của họ, hãy xoá đối tác
  > đó trong app (mọi khoản nợ và lần trả của người đó sẽ xoá theo), và nhớ xoá
  > cả các file sổ bạn đã xuất trước đó.

- **`BR-23` giữ nguyên, không thêm BR mới lúc này.** Hành vi "xoá đối tác xoá
  trọn, có nêu rõ cái gì mất" đã được `BF-CT-01` EC-03/EC-04 và schema bảo đảm;
  viết thêm một luật lặp lại là tạo bản thứ hai. Nếu pháp chế kết luận người
  dùng có nghĩa vụ cụ thể mà app phải hỗ trợ thêm (ví dụ xuất *riêng* dữ liệu
  của một đối tác để trao cho họ — quyền truy cập), thì thêm `BR` và `BF-*`
  lúc đó, theo quy trình `business_specs/README.md`.
- **`BF-CT-02` (SMS/gọi) đã bỏ 2026-09-05, và đây là một trong các lý do**: nó
  dùng số điện thoại của bên thứ ba để **chủ động liên hệ** họ từ trong app —
  đổi bản chất từ "ghi" sang "tác động", và kéo theo NĐ 91/2020. Xem ADR-0004
  hàng 7 và `F-004`.
- **`BF-EXP-03` (ảnh chứng từ)** sẽ đưa thêm ảnh — có thể là ảnh CMND/CCCD, chữ
  ký, mặt người — vào cùng nhóm dữ liệu này. ADR cho tính năng đó phải mở lại
  mục 3 ở đây: ảnh có xoá theo cascade không, có lọt vào file xuất không.
  Xem [0007-debt-photo-evidence.md](0007-debt-photo-evidence.md).
- **`BF-OVW-04` (nhiều sổ)**: chừng nào mọi sổ vẫn của một người trên một máy,
  bảng vai trò không đổi. Nếu "sổ" bắt đầu chia cho người khác, ADR này phải
  viết lại từ đầu — và ADR-0003 cũng vậy.
- **Không có bước nào trong release-checklist thay đổi.** Data safety form vẫn
  "không thu thập" — form đó hỏi về dữ liệu *người phát hành* thu, và câu trả
  lời đó vẫn đúng cho cả dữ liệu người dùng lẫn dữ liệu đối tác.

## Liên quan

- [0003-offline-only.md](0003-offline-only.md) — vì sao người phát hành không có
  vai trò nào.
- [0004-financial-features-scope.md](0004-financial-features-scope.md) — câu hỏi
  đi trước câu này trong mọi lần review store.
- [../business_specs/BF-CT-01-quan-ly-doi-tac.md](../business_specs/BF-CT-01-quan-ly-doi-tac.md)
  AF-03, EC-03, EC-04 — công cụ xoá.
- [../business_specs/BR-registry.md](../business_specs/BR-registry.md) `BR-23`,
  `BR-27`, `BR-29` — dữ liệu ở đâu và được phép rời máy khi nào.
