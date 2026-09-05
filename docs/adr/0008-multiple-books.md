# ADR-0008 — Nhiều sổ độc lập (`BF-OVW-04`): cột `book_id` trên `contacts`, một sổ đang mở, không tổng toàn-sổ

- **Ngày**: 2026-09-05
- **Trạng thái**: **Proposed** — viết trước cho v2.0+. Bốn câu ở "Quyết định" có
  câu trả lời đề xuất; chủ dự án chốt rồi đổi sang Accepted.
- **Nguồn**: `roadmap_version.md` v2.0+ — *"Nhiều sổ đổi mọi truy vấn và mọi con
  số tổng trong app"*; task T-013 từ review 2026-08-29; liên quan `F-011`
  (archive đối tác).

## Bối cảnh

Hôm nay app là **một** sổ: mọi `Contact` thuộc về người dùng, mọi tổng
(`ledgerSummaryProvider`, `totalReceivable/Payable`, `netBalance`) là Σ toàn bộ
bảng. Không có cột nào nói "khoản này thuộc ngữ cảnh nào".

Yêu cầu "nhiều sổ" xuất hiện từ hai kiểu người dùng khác nhau, và **phải chọn
một** trước khi thiết kế:

- **Kiểu A — một người, nhiều ngữ cảnh**: chủ tiệm tạp hoá muốn tách *sổ tiệm*
  với *sổ cá nhân* (vay mượn bạn bè). Cùng một người cầm máy, không muốn hai
  con số trộn vào một dòng "Tổng phải thu".
- **Kiểu B — nhiều người dùng một máy**: hai vợ chồng, mỗi người một sổ, không
  muốn người kia thấy. Đây là **multi-tenant cục bộ**: cần khoá riêng từng sổ,
  và ADR-0006 phải viết lại (người dùng này là bên thứ ba của sổ kia).

## Quyết định

### Q1 — "Sổ" là gì? → **Kiểu A. Một người, nhiều ngữ cảnh. Không phải nhiều người.**

- `Book` = nhãn + màu + thứ tự. Không có mật khẩu riêng từng sổ, không có "chủ
  sổ". Người cầm máy thấy mọi sổ — như một người có hai cuốn sổ giấy trong ngăn
  kéo.
- Kiểu B **từ chối ở ADR này**. Lý do: nó không phải "nhiều sổ", nó là "nhiều
  người dùng", và kéo theo khoá riêng, ẩn dữ liệu chéo, vai trò pháp lý mới. Nếu
  có nhu cầu thật, đó là một ADR khác thay thế ADR này, không phải một cờ thêm
  vào đây. `BF-SET-02` (khoá app) vẫn là **một** khoá cho **cả** app.

### Q2 — Có tách user không? → **Không** (hệ quả trực tiếp của Q1).

Không có bảng `users`, không có đăng nhập, không có "đổi người". ADR-0003 và
ADR-0006 giữ nguyên từng chữ: một máy, một người, dữ liệu không rời máy.

### Q3 — Migration từ 1 sổ → nhiều sổ? → **Sổ mặc định ẩn danh, `book_id` trên `contacts`, không đụng `debts`/`payments`.**

- Bảng mới `books` (`id`, `name`, `color_index`, `sort_order`, `created_at`).
  Cột mới `contacts.book_id INTEGER NOT NULL REFERENCES books(id)`.
- **Chỉ `contacts` có `book_id`.** `Debt` thuộc `Contact`, `Payment` thuộc
  `Debt` (ADR-0001) — sổ của một khoản nợ suy ra qua đối tác. Một đối tác thuộc
  đúng một sổ; cùng một người ngoài đời xuất hiện ở hai sổ là **hai `Contact`**
  (`BR-06` đã cho trùng tên). Không có "chuyển đối tác sang sổ khác" ở bản đầu:
  chuyển là đổi ngữ cảnh của toàn bộ lịch sử nợ, và câu hỏi "tổng của sổ cũ
  tháng trước là bao nhiêu" không còn trả lời được.
- `onUpgrade` (rule 6): tạo `books`, chèn **một** sổ tên `"Sổ của tôi"`
  (`id = 1`), `ALTER TABLE contacts ADD COLUMN book_id ... DEFAULT 1`, rồi bỏ
  default. Người dùng cũ mở app lên thấy **y nguyên** — một sổ, cùng tên gợi ý,
  không có bước "hãy đặt tên sổ". Một sổ là trường hợp đặc biệt của nhiều sổ,
  và UI **ẩn toàn bộ khái niệm sổ khi chỉ có một**: không có tab, không có
  picker, không có tên sổ trên màn Tổng quan. Nhiều sổ chỉ hiện ra khi người
  dùng tự tạo sổ thứ hai trong Cài đặt.
- File xuất (`BF-EXP-01`): thêm mảng `books`, `contacts[].book_id`; bump
  `backupFormatVersion`. File cũ không có `books` → nhập vào **một** sổ mặc
  định. Ghi đè (`BF-EXP-02`, `BR-30`) vẫn là ghi đè **cả DB**, tất cả sổ — không
  có "nhập vào sổ X"; đó là trộn, và trộn đã bị chốt bỏ ở `BF-EXP-02` mục 10.

### Q4 — Tổng toàn-sổ? → **Không có. Mỗi lúc chỉ một sổ "đang mở"; mọi con số là của sổ đó.**

- `currentBookProvider` (lưu trong bảng `settings`, key `current_book_id`).
  **Mọi** provider dẫn xuất — `ledgerSummary`, `ledgerRows`, `contactLedger`,
  `settleTotals`, `outstandingDebtIds`, `reminderPlan`, `bookSnapshot` cho
  phiếu — nhận danh sách đã lọc theo sổ đang mở **tại một chỗ** (một provider
  `currentBookContactsProvider`, và các provider khác lọc `debts` theo
  `contactId` thuộc tập đó). `debt_calc` **không đổi một dòng**: nó nhận
  `Iterable`, không biết sổ là gì. Đây là lý do rule 2 đáng giá.
- Không có màn "tổng tất cả sổ". Chủ tiệm tách sổ tiệm với sổ cá nhân chính vì
  **không muốn** cộng chúng; cộng lại là hoàn tác lý do tính năng tồn tại. Nếu
  ai cần con số đó, họ có hai sổ và một máy tính. Không làm là quyết định, không
  phải việc chưa làm — ghi vào `domain_model.md` § "Cố tình KHÔNG có" khi ship.
- Ngoại lệ duy nhất xuyên sổ: **thông báo nhắc hạn** (`BF-RMD-01`) hẹn cho mọi
  khoản ở **mọi** sổ — một khoản quá hạn ở sổ đang đóng vẫn là tiền của người
  dùng. Nội dung thông báo kèm tên sổ khi có > 1 sổ; bấm vào mở đúng sổ.
- Tìm kiếm (`BF-OVW-03`) trong sổ đang mở. Không tìm xuyên sổ ở bản đầu.

## Lý do

1. **`book_id` chỉ trên `contacts`** giữ ADR-0001 nguyên: cây `Contact → Debt →
   Payment` không đổi hình, cascade không đổi, `debt_calc` không đổi. Một cột ở
   gốc cây thay cho ba cột ở ba tầng (và ba chỗ có thể lệch).
2. **Ẩn khái niệm khi chỉ có một sổ** là điều kiện để ship mà không làm 100%
   người dùng hiện tại trả giá cho tính năng của 5%.
3. **Không tổng toàn-sổ** vì tính năng này tồn tại để *tách*, và vì "một con
   số cho tất cả" là chỗ hai chiều nợ đã đủ khó (`BR-21`) — thêm chiều "sổ" vào
   một dòng tổng là thêm một cách hiểu sai.
4. **Từ chối kiểu B rõ ràng** để không ai gắn "khoá từng sổ" vào đây rồi gọi đó
   là một cải tiến nhỏ.

## Hệ quả

- **Khác `F-011` (archive)**: review gợi ý `BF-CT-03` "lưu trữ đối tác" cho sổ
  phình. Đó là bài toán **khác** — ẩn người đã sạch nợ trong *cùng* ngữ cảnh.
  Nhiều sổ **không** thay thế archive, và archive không thay thế nhiều sổ; đừng
  gộp hai cái để "tiết kiệm". Nếu chỉ một trong hai được làm, archive rẻ hơn
  nhiều (một cột `archived_at` trên `contacts`, không đụng provider tổng).
- `BF-OVW-01/02/03`, `BF-PAY-02`, `BF-RMD-01/02`, `BF-EXP-01/02`, `BF-SET-01`
  đều thêm AC. Đúng như roadmap nói: *đổi mọi truy vấn và mọi con số tổng*. Nó
  ở v2.0+ vì thế, và chỉ đáng làm khi có người dùng thật hỏi — chưa ai hỏi tính
  đến 2026-09-05.
- ADR-0004 và ADR-0006 **không đổi** chừng nào Q1 giữ kiểu A. Nếu ai đổi Q1,
  hai ADR đó là việc đầu tiên phải mở lại.

## Liên quan

- [0001-debt-and-payment-tables.md](0001-debt-and-payment-tables.md) — vì sao
  `book_id` ở gốc cây.
- [../state.md](../state.md) — hai cascade invalidation hiện tại; thêm sổ là
  thêm cascade thứ ba (đổi sổ → mọi provider dẫn xuất).
- [../business_specs/BF-EXP-02-nhap-du-lieu.md](../business_specs/BF-EXP-02-nhap-du-lieu.md)
  mục 10 — "ghi đè, không trộn" áp dụng nguyên cho nhiều sổ.
