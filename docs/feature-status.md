# Feature status — code map theo mã `BF-*`

Ảnh chụp **hiện trạng**: một tính năng đã xong chưa, và code của nó ở đâu. Không
phải kế hoạch (đó là [roadmap_version.md](roadmap_version.md)) và không phải
tiến độ từng task (đó là `node scripts/spec-status.js`, tính sống từ
`specs/*/tasks.md`).

⚠️ **File này cập nhật BẰNG TAY**, ở task cuối của mỗi feature — xem
`.claude/commands/spec-implement.md` bước 3.5. Nên nó là file dễ lệch nhất
trong repo. Trước khi tin bất kỳ dòng nào ở đây, đối chiếu
`node scripts/spec-status.js` — cái đó đếm và không thể lệch.

## Tình trạng chung: chưa có feature nào

Foundation đã dựng, **chưa tính năng nào đi qua vòng specs-driven**. Không có
`specs/<feature>/` nào tồn tại.

| Mã | Tính năng | Trạng thái | Code |
|---|---|---|---|
| `BF-CT-01` | Quản lý đối tác | ⬜ chưa làm | — |
| `BF-DEBT-01` | Ghi khoản nợ | ⬜ chưa làm | — |
| `BF-DEBT-02` | Sửa / xoá khoản nợ | ⬜ chưa làm | — |
| `BF-PAY-01` | Ghi lần trả nợ | ⬜ chưa làm | — |
| `BF-OVW-01` | Tổng quan số dư | 🟡 một phần | `features/overview/overview_screen.dart` |
| `BF-OVW-02` | Sổ nợ theo đối tác | 🟡 một phần | `features/contacts/contacts_screen.dart` |
| `BF-SET-01` | Cài đặt cơ bản | 🟡 một phần | `features/settings/settings_screen.dart` |
| v1.1+ | (xem roadmap) | ⬜ chưa làm | — |

## 🟡 "một phần" nghĩa là gì ở đây

Ba màn hình đó **tồn tại và chạy**, nhưng chúng là phần của foundation — dựng để
app có shell chạy được và để các doc dưới đây có file thật để trỏ tới. Chúng
**chưa** đi qua `/spec-new`, nên chưa được đối chiếu với `AC-*` nào.

Cụ thể còn thiếu so với file `BF-*` tương ứng:

- **`BF-OVW-01`** — có số dư ròng, hai tổng thành phần, đếm quá hạn, trạng thái
  rỗng lần đầu. **Chưa có**: phân biệt "bù trừ ra 0" với "mọi khoản đã tất toán"
  (AC-04 vs AC-09 dùng chung câu chữ hiện tại), và chạm vào một tổng chưa dẫn đi
  đâu (Main Flow bước 5).
- **`BF-OVW-02`** — có danh sách đối tác kèm số dư, sắp theo giá trị tuyệt đối
  giảm dần (AC-08 của `BF-CT-01`). **Chưa có**: toàn bộ màn hình chi tiết đối
  tác, danh sách khoản nợ, chi tiết khoản nợ, hai tổng thành phần khi một người
  có nợ hai chiều (AC-02).
- **`BF-SET-01`** — có chọn giao diện (3 lựa chọn, lưu và áp dụng ngay) và ghi
  chú offline. **Chưa có**: đổi đơn vị tiền (`AppSettings.currencyCode` đã có
  trong model và DB nhưng chưa có UI, và `formatMoney` vẫn hardcode `đ`).

## Foundation — có gì

Không map vào mã `BF-*` nào; đây là hạ tầng mọi feature dùng.

| Phần | File | Ghi chú |
|---|---|---|
| Theme | `core/theme/` | 2 theme, `AppSemanticColors` (ThemeExtension), tabular figures cho money style |
| Widget dùng chung | `core/widgets/` | `MoneyText`, `DebtStatusBadge`, `ContactAvatar`, `AppEmptyState`, `AppToast` |
| Schema | `data/db/app_database.dart` | 4 bảng, `_version = 1`, `PRAGMA foreign_keys = ON`, cascade 2 tầng |
| Model | `data/models/` | `Contact`, `Debt`, `Payment`, `AppSettings` (`@freezed`) + `DebtDirection`/`DebtStatus` |
| Repository | `data/repositories/` | 4 repo, CRUD-only |
| Tính tiền | `utils/debt_calc.dart` | Nơi **duy nhất**; hàm thuần, nhận `today` qua tham số |
| Định dạng | `utils/number_format.dart`, `date_format.dart` | `formatMoney` dùng NBSP + U+2212 |
| Provider | `providers/app_providers.dart` | Plain Riverpod, không codegen |
| Shell | `app.dart`, `main.dart` | 3 tab, `IndexedStack`, locale `vi` |
| Test | `test/` | 47 test: `debt_calc` (biên tiền), `number_format`, `MoneyText` |

## Known gaps — hạ tầng, không phải feature

Những thứ foundation còn thiếu và **sẽ chặn** một feature cụ thể khi tới lượt:

1. **`formatMoney` hardcode `đ`** — `AppSettings.currencyCode` đã lưu nhưng chưa
   ai đọc. Chặn `BF-SET-01` AC-04.
2. **Chưa có repository test nào.** `debt_calc` và formatter đã phủ tốt, nhưng
   cascade khi xoá contact — thứ phụ thuộc `PRAGMA foreign_keys` và làm mất dữ
   liệu nếu sai — **chưa có test nào chứng minh nó chạy**. Đây là khoảng trống
   đáng lo nhất hiện tại; xem [testing.md](testing.md) mục "Test the cascade
   explicitly".
3. **Chưa có l10n thật.** Chuỗi tiếng Việt hardcode trong widget. `pubspec.yaml`
   có `flutter_localizations` (cho date picker tiếng Việt) nhưng không có `.arb`.
   Chấp nhận được khi app chỉ có một ngôn ngữ; sẽ phải làm lại nếu thêm ngôn ngữ.
4. **Chưa có icon / tên app / signing.** `flutter create` mặc định. Chặn việc
   phát hành, không chặn feature nào.
5. **Chưa có đường sao lưu** (`BF-EXP-01`) — xem cảnh báo ở
   [roadmap_version.md](roadmap_version.md) v1.2.

## Cách cập nhật file này

Ở task **cuối** của mỗi feature (`/spec-implement` bước 3.5): đổi trạng thái mã
`BF-*`, điền đường dẫn code thật, và xoá dòng tương ứng ở "Known gaps" nếu đã
lấp. Nếu lát cắt vừa xong **không** phủ hết `AC-*` của mã đó, để `🟡` và ghi rõ
còn thiếu tiêu chí nào — giống mục "một phần" ở trên. Ghi `✅` khi chưa xong hết
là cách nhanh nhất làm file này thành vô dụng.
