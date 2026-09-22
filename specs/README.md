# Implementation specs — index

Spec **cấp implementation**, một folder = một lát cắt code. Vòng đời:
`requirements.md` → `design.md` → `tasks.md` → implement, mỗi bước là một gate.

Đây **không** phải nơi ghi *vì sao* một tính năng tồn tại — cái đó ở
[../docs/business_specs/](../docs/business_specs/README.md), tầng nghiệp vụ, mã
`BF-*`. Mỗi folder ở đây phải link về đúng một mã `BF-*` và trace từng `REQ-x`
về một `AC-*` của mã đó. Một `BF-*` có thể chia thành nhiều folder ở đây.

Tiến độ **không** duy trì bằng tay trong file này — chạy:

```bash
node scripts/spec-status.js     # đếm checkbox trong specs/*/tasks.md
```

hoặc `/spec-status` để có thêm phần suy luận (phase, task kế tiếp, đối chiếu với
`lib/features/`). Lý do không có bảng tiến độ chép tay ở đây: một bảng như vậy
lệch ngay lần đầu ai đó tick một checkbox mà quên sửa bảng, và không có gì phát
hiện được.

## Hiện có

12 folder: 7 mã `BF-*` của v1.0, `all_settle` của v1.1, và ba của v1.3 —
`collapse_settled`, `split_payment` (đang code), `delete_settled`. **Đừng đọc
bảng tiến độ ở đây** — không có bảng nào, và đó là chủ đích: một bảng chép tay
lệch ngay lần đầu ai đó tick một checkbox mà quên sửa bảng. Chạy
`node scripts/spec-status.js`.

| Folder | Mã nghiệp vụ |
|---|---|
| `contacts` | `BF-CT-01` |
| `debt_entry` | `BF-DEBT-01` |
| `debt_edit` | `BF-DEBT-02` |
| `payment_entry` | `BF-PAY-01` |
| `all_settle` | `BF-PAY-02` (v1.1) |
| `overview` | `BF-OVW-01` |
| `contact_ledger` | `BF-OVW-02` |
| `settings` | `BF-SET-01` |
| `collapse_settled` | `BF-OVW-05` (v1.3) |
| `split_payment` | `BF-PAY-03` (v1.3) |
| `delete_settled` | `BF-DEBT-05` (v1.3) |
| `interest_core` | `BF-DEBT-04` — lát cắt 1, lãi cơ bản (v2.0, kéo sớm) |
| `interest_display` | `BF-DEBT-04` — công tắc "Hiện 4 số sau dấu phẩy" ở Cài đặt (v2.0) |
| `interest_advanced` | `BF-DEBT-04` — lát cắt 2, lãi nâng cao: lãi kép, lãi quá hạn, mốc từ hạn trả (v2.0) |

### Tại sao chỉ 8/15 `BF-*` đã ship có folder ở đây

📌 Số liệu mục này là ảnh chụp lúc viết, trước ba folder v1.3 ở bảng trên. Lý do
lệch vẫn đúng; ba folder mới đều đi trọn quy trình.

`feature-status.md` liệt kê 15 `BF-*` đã đi vào code, nhưng `specs/` chỉ có 8
folder. Sự lệch này **không phải lỗi workflow** — nó phản ánh lịch sử triển
khai, và tốt nhất nên hiểu một lần rồi thôi:

- **8 folder ở đây = những feature đi đầy đủ qua `/spec-new → /spec-design →
  /spec-tasks → /spec-implement`.** Tất cả 8 đều thuộc v1.0 và v1.1
  (`all_settle`).
- **6 `BF-*` còn lại** (`BF-OVW-03`, `BF-DEBT-03`, `BF-RMD-01`, `BF-RMD-02`,
  `BF-EXP-01`, `BF-EXP-02`) đi vào code theo **quy trình rút gọn**: viết
  `business_specs/BF-*.md` đầy đủ, viết code theo AC, ghi vào
  `feature-status.md` — nhưng không tạo folder ở đây. Lý do lịch sử là giữa
  lúc xây v1.0 (2026-08-09 đến 2026-08-24) workflow `specs/` chưa ổn định,
  và 6 feature này tình cờ rơi vào đúng quãng đó.

Khi làm việc với một `BF-*` không có folder ở đây:

- Đọc `docs/business_specs/BF-<...>.md` (nguồn sự thật nghiệp vụ) và
  `docs/feature-status.md` (đường dẫn code thật) — đủ để biết code ở đâu và
  phải cư xử ra sao.
- Nếu cần đối chiếu từng `REQ` về `AC` (cách mà folder ở đây cho phép), tra
  bảng ở `BF-*.md` mục 8 (Acceptance Criteria) — nó có cùng số `AC-*` mà
  folder này sẽ dẫn về.
- **Nếu sắp sửa code của một feature trong nhóm này**, cân nhắc tạo folder
  specs/ tương ứng để bám workflow, **trừ khi** chỉ là bug fix nhỏ không đổi
  hành vi (rule `specs/README.md` mục "Quy trình").

Lưu ý một chỗ tên không trùng: `specs/contact_ledger/` ↔ `BF-OVW-02` và
`specs/debt_entry/` ↔ `BF-DEBT-01`. Tên folder theo `lib/features/<x>/`, mã theo
NHÓM nghiệp vụ — hai hệ đặt tên khác nhau một cách có ý, nên đừng suy tên folder
từ mã hay ngược lại; dùng bảng này.

## Quy trình

```
/spec-new <feature>  → duyệt →  /spec-design <feature>  → duyệt →  /spec-tasks <feature>  →  /spec-implement <feature>
   (requirements.md)              (design.md)                        (tasks.md)                  (1 task/lượt)
```

Điều kiện trước khi gọi `/spec-new`: mã `BF-*` đã tồn tại **và** file `BF-*` đã
viết. `/spec-new` sẽ dừng và bắt viết file nghiệp vụ trước nếu chưa có — xem
`.claude/commands/spec-new.md` bước 1.

Bug fix nhỏ và refactor không đổi hành vi thì **không cần** spec. Ranh giới: nếu
người dùng nhìn thấy hành vi khác đi, nó cần spec.

## Nếu chạy nhiều feature song song

Kiến trúc của dự án cố tình tập trung: **một** `app_providers.dart` cho mọi
provider, **một** `debt_calc.dart` cho mọi phép tính tiền, `core/widgets/` dùng
chung. Đó là lựa chọn tốt cho một dự án nhỏ, nhưng nó có nghĩa là **file dùng
chung là điểm xung đột duy nhất** khi làm song song, và xung đột kiểu đó *âm
thầm*: analyze vẫn xanh, chỉ là mất code của người khác.

Cách đã dùng và chạy được: làm **hết** phần file dùng chung trước, một mình, rồi
mới chia việc theo `lib/features/<x>/` — mỗi người một folder, giao nhau bằng 0.

⚠️ **Một cái bẫy đã gặp thật**: `tasks.md` do `/spec-tasks` sinh ra liệt kê task
theo *layer*, nên nó tự nhiên gán task vào `app_providers.dart`,
`test/utils/`, `docs/`... — tức những file mà người làm feature **không** được
sửa khi chạy song song. Task list và phân vùng sở hữu mâu thuẫn nhau, và người
làm feature phát hiện ra chuyện đó chứ không phải người chia việc. Khi chia việc,
nói rõ task nào **đã** làm sẵn và task nào để lại cho người giữ file dùng chung.
