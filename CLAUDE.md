# Sổ Ghi Nợ

App quản lý **tiền mình cho người khác nợ** và **tiền mình đang nợ**, chạy hoàn
toàn offline. sqflite trên máy là nguồn sự thật duy nhất: không backend, không
tài khoản, không đồng bộ, không web — vì không gửi gì đi đâu cả. Xem
[docs/adr/0003-offline-only.md](docs/adr/0003-offline-only.md).

📌 Dòng trên **từng ghi thêm "không privacy policy"**; bỏ đi 2026-08-29. App
đúng là không thu thập gì, nhưng **Play Console vẫn bắt điền một URL chính
sách cho mọi app** — hai chuyện khác nhau. Trang đã có thật:
<https://so-ghi-no-lyart.vercel.app>, nội dung ở
[docs/privacy-site/index.html](docs/privacy-site/index.html) (**nguồn sự thật
duy nhất** — thêm gì chạm mạng là phải sửa trang đó trước).

Ba khái niệm: `Contact` (đối tác) · `Debt` (khoản nợ, có **chiều**) · `Payment`
(lần trả). Mọi giá trị dẫn xuất — số còn lại, trạng thái, quá hạn, các tổng — là
**dẫn xuất**, không lưu. Nghiệp vụ đầy đủ ở
[docs/domain_model.md](docs/domain_model.md).

Trạng thái: v1.0–v1.2 + `BF-PAY-02` + `BF-OVW-05` đã ship; `BF-DEBT-05` trong
`1.3.0+5` (tag `v1.3.0+5`, build + upload Closed testing 2026-09-17); 10 lát cắt đã đi trọn
vòng specs-driven (`node scripts/spec-status.js`), 6 `BF-*` ship theo quy trình rút
gọn vì lý do lịch sử (xem `specs/README.md`). **`BF-DEBT-04` lát cắt 1 (lãi cơ bản) và 2
(lãi nâng cao: kép · quá hạn · từ hạn trả) code xong 2026-09-21**, cùng công tắc
Cài đặt "Hiện 4 số sau dấu phẩy" (mặc định tắt = đồng nguyên) — DB `_version = 3`,
`backupFormatVersion = 2`; lát 3–4 (phí/giải ngân · lịch trả) chưa làm. Đã build + upload
**Closed testing (Alpha)** trong `1.4.0+6` 2026-09-22, sau khi rà lại khai báo Play
(ADR-0004 hàng 4) — giữ nguyên "Không cung cấp tính năng tài chính"; **chưa lên
Production**: đơn xin nộp 2026-09-23 **bị từ chối 2026-09-25** (tester ít tương
tác) — vòng 2 cần thêm 14 ngày, ≈ 2026-10-09 (xem `docs/play-production-application.md`).
Xem [docs/feature-status.md](docs/feature-status.md).

## Cấu trúc repo — phẳng, một tầng specs

Một Flutter project ở root. Đây là điểm **cố tình lệch** khỏi repo hàng xóm
`so_cham_cong` (workspace 5 repo, có cả `root/specs/` và `app/specs/` trùng tên
lệnh `/spec-*` — chính `CLAUDE.md` của nó gọi đó là một cái bẫy). App này có một
surface duy nhất nên không có lý do gì để nhân bản mô hình đó.

## Branch policy: làm trực tiếp trên `main`

Xác nhận bởi chủ dự án 2026-08-22: **không dùng `develop`.** Commit thẳng lên
`main`, remote là `origin`
([github.com/phamdinhtho/so_ghi_no](https://github.com/phamdinhtho/so_ghi_no)).

Đây cũng là điểm cố tình lệch khỏi `so_cham_cong` (policy của nó: làm trên
`develop`, `main` = "đã phát hành production"). Repo này một người làm, một
surface, chưa phát hành — thêm một nhánh dài hạn chỉ để merge qua lại là chi phí
không có ai trả. Ghi ở đây để session sau không hỏi lại hoặc tự tạo `develop`.

Điều đó **không** đổi quy tắc trong "Delivering work": chỉ commit/push khi được
yêu cầu, và vì `main` là nhánh duy nhất nên không có nhánh nháp nào để sửa sai —
`git push --force` lên `main` là thao tác phải hỏi trước, luôn luôn.

## Tech stack

- Flutter 3.41.6 / Dart 3.11.4
- State: `flutter_riverpod` ^2.6.1 — **plain providers, KHÔNG
  `riverpod_generator`/`@riverpod` codegen**. Tất cả trong
  `lib/providers/app_providers.dart`. Xem [docs/state.md](docs/state.md).
- Local storage: `sqflite` — không `shared_preferences`, không `hive`. Cài đặt là
  bảng `key/value` trong cùng DB, để chỉ có **một** thứ phải sao lưu.
- Models: `freezed` (`freezed_annotation` + `build_runner`).
- Navigation: `Navigator` (`MaterialPageRoute`) — không router package.
- Icons: `phosphor_flutter` — qua registry `lib/core/theme/app_icons.dart`,
  **không** dùng `Icons.*` của Material hay `PhosphorIcons*` trực tiếp ở call
  site. Mặc định weight regular; bản fill chỉ cho tab đang chọn.
- Font: **Be Vietnam Pro**, đóng gói local ở `assets/fonts/` — cùng font với
  `so_cham_cong`. **Không** `google_fonts`: app offline-only, một font tải về ở
  lần chạy đầu sẽ là request mạng duy nhất trong cả app.
- Khác: `intl` (định dạng số/ngày), `path`/`path_provider`.
- Test: `flutter_test` + `mocktail` + `sqflite_common_ffi`.

**Dependency của một feature do spec của feature đó thêm**, không thêm trước. Các
package cho nhắc hạn / xuất file / khoá app đã được scope ở
[docs/roadmap_version.md](docs/roadmap_version.md) nhưng chưa có trong
`pubspec.yaml`.

Không có `dio`/`http`, và một import mạng trong diff là **thay đổi kiến trúc**,
không phải chi tiết feature.

## Kiến trúc

Layer-first (không phải feature-first) — xem
[docs/architecture.md](docs/architecture.md):

```
lib/
  core/theme/       app_colors, app_typography, app_spacing, app_theme, app_icons,
                    context_ext — NƠI DUY NHẤT được có Color()/TextStyle() literal
                    hay icon glyph (Phosphor) literal
  core/widgets/     MoneyText, AppCard, AppSectionHeader, AppCollapseHeader,
                    DebtStatusBadge, ContactAvatar, AppEmptyState, AppToast
  data/db/          AppDatabase — sqflite open/migrate
  data/models/      Contact, Debt, Payment, AppSettings (@freezed) + enums
  data/repositories/ một repo mỗi bảng, CRUD-only, không import Riverpod
  utils/            debt_calc.dart (NƠI DUY NHẤT tính tiền), number_format, date_format
  providers/        app_providers.dart — toàn bộ provider của app
  features/         overview/ · contacts/ · settings/ — presentation, gom theo screen
```

## Commands

```
flutter run
flutter test                    # 1246 test (2026-09-21)
flutter test test/utils/debt_calc_test.dart
dart analyze
dart format .
dart run build_runner build     # freezed
dart run build_runner watch -d  # khi đang sửa class @freezed

node scripts/spec-status.js     # đếm tiến độ task từ specs/*/tasks.md
```

## Rules

1. **Mọi giá trị tiền là `int`, đơn vị đồng** — *một ngoại lệ hẹp*: lãi tích luỹ là `int`
   đơn vị **0,0001 đồng** (kiểu riêng `Van` trong `debt_calc.dart`), chỉ để hiện 4 số thập
   phân (`BR-54`, ADR-0002). Gốc, số tiền trả và mọi thứ lưu/nhập vẫn là đồng nguyên.
   Không `double`, không `num`, không
   `REAL` trong schema — kể cả tham số hàm và biến cục bộ. `BR-01` /
   [docs/adr/0002-money-as-int.md](docs/adr/0002-money-as-int.md).
2. **Chỉ `utils/debt_calc.dart` được tính tiền.** Số còn lại, trạng thái, quá
   hạn, các tổng — không tính trong SQL, không trong notifier, không trong
   `build()`. Hai chỗ tính cùng một số dư theo hai cách là kiểu bug tốn nhất của
   app này, và nó không báo lỗi ở đâu cả.
3. **Chiều nợ (`lend`/`borrow`) nằm ở thuộc tính riêng, không ở dấu của số
   tiền.** Số tiền lưu luôn dương. Mọi truy vấn/tổng/danh sách chạm tới `Debt`
   phải xử lý cả hai chiều hoặc nói rõ vì sao một chiều.
4. **Hiển thị chiều nợ không được chỉ dựa vào màu** — phải kèm dấu, nhãn, hoặc
   icon. Dùng `MoneyText`; nó đã lo phần này.
5. Widget và screen không bao giờ chạm `AppDatabase` hay viết SQL — chỉ qua
   repository trong `data/repositories/`.
6. Đổi schema thì bump `_version` **và** thêm nhánh `onUpgrade`, cả hai, luôn
   luôn. Thiếu `onUpgrade` thì chạy tốt trên máy mới và crash mọi máy đã cài.
7. State nghiệp vụ đi qua Riverpod, không `setState`. `setState` chỉ dành cho
   state UI cục bộ trong một widget (tab index, focus).
8. Model mới dùng `freezed`. Không tự viết `copyWith`/`==`/`toString`.
9. Repository để exception propagate — không `Either`/`Failure`.
   `AsyncNotifier.build()` tự bắt lỗi vào `AsyncValue.error`; **method imperative
   (`add`, `edit`, `delete`) thì không** — UI phải `try/catch` + `AppToast`.
10. Thao tác phá huỷ phải xác nhận có nêu **cái gì và bao nhiêu** sẽ mất, không
    phải "Bạn có chắc không?". Không có undo, không có bản trên server.
11. `const` ở mọi constructor có thể. Dispose mọi controller/`FocusNode`/
    subscription. `if (!context.mounted) return;` sau mọi `await` trước khi dùng
    `BuildContext`.
12. Ngày lưu/so sánh dạng `yyyy-MM-dd`; timestamp là epoch millis. Không thêm
    cách biểu diễn thứ ba. So sánh quá hạn **theo ngày** — đến hạn hôm nay chưa
    phải quá hạn.
13. Tránh `dynamic`. Không `// ignore:` mà không có một dòng lý do.
14. Không sửa tay file sinh (`*.freezed.dart`) — chạy lại `build_runner`.

## Docs

- [docs/domain_model.md](docs/domain_model.md) — **nghiệp vụ thuần**: 3 khái
  niệm, công thức dẫn xuất, 5 quy tắc biên, và những gì cố tình không có trong
  mô hình
- [docs/business_specs/](docs/business_specs/README.md) — **danh mục tính năng &
  hệ mã** `BF-*`; mỗi tính năng 1 file, 10 mục. Luật nghiệp vụ dùng chung ở
  [BR-registry.md](docs/business_specs/BR-registry.md)
- [docs/roadmap_version.md](docs/roadmap_version.md) — tính năng nào thuộc
  version nào, thứ tự làm, nguyên tắc scope
- [docs/feature-status.md](docs/feature-status.md) — code map theo mã `BF-*` +
  "Known gaps". Cập nhật **bằng tay** nên dễ lệch — đối chiếu
  `node scripts/spec-status.js`
- [docs/architecture.md](docs/architecture.md) — layer, data flow, và 3 ràng
  buộc mà layout này tồn tại để bảo vệ
- [docs/conventions.md](docs/conventions.md) — pattern model/repository/provider/
  widget
- [docs/state.md](docs/state.md) — decision tree provider, invalidation, 2
  cascade quan trọng
- [docs/testing.md](docs/testing.md) — 5 case biên bắt buộc cho mọi thay đổi
  chạm tiền
- [docs/widgets.md](docs/widgets.md) — inventory `core/widgets` + `MoneyText`
- **Phát hành lên CH Play** — [release-checklist.md](docs/release-checklist.md)
  (setup 1 lần + mỗi lần release) · [versioning.md](docs/versioning.md) ·
  [play-store-listing/](docs/play-store-listing/README.md) (chữ) ·
  [play-store-assets/](docs/play-store-assets/README.md) (ảnh + `.aab`).
  Cấu trúc chuyển từ `so_cham_cong`; chỗ nào khác thì file ghi rõ vì sao —
  app đó có backend, app này không, nên **đừng copy thêm bước từ nó sang**
- [docs/adr/](docs/adr/) — 8 ADR: 3 Accepted về kiến trúc (2 bảng
  debts+payments · tiền là int · offline-only), 1 Accepted về ranh giới
  **tính năng tài chính** trên Play (0004 — đọc trước mỗi lần khai App content),
  4 **Proposed** viết trước cho tính năng tương lai (0005 lãi suất · 0006 dữ liệu
  cá nhân bên thứ ba · 0007 ảnh chứng từ · 0008 nhiều sổ)
- [docs/permissions-manifest.md](docs/permissions-manifest.md) — quyền Android
  thật vs spec, và quyền **phải vắng mặt**; chạy lại khi thêm dependency
- [docs/edge-cases-cross-cutting.md](docs/edge-cases-cross-cutting.md) — edge
  case cắt ngang nhiều tính năng (ngày, tiền biên, dữ liệu mất giữa chừng, file)
  + cột "đã test?" — mở khi có bug kiểu "lúc X thì sao"
- [.claude/skills/so-ghi-no-design/](.claude/skills/so-ghi-no-design/SKILL.md) —
  design system (token, guideline). Xanh/đỏ là **dữ liệu**, nên brand primary cố
  tình là indigo

## Hai tầng spec — đừng nhầm

| | `docs/business_specs/` | `specs/<feature>/` |
|---|---|---|
| Cấp | Nghiệp vụ / BA | Implementation |
| Vòng đời | Lâu dài, ổn định | Theo session |
| Đơn vị | 1 file = 1 tính năng (`BF-*`) | 1 folder = 1 lát cắt code |
| Nhắc code? | **Không** | Có |
| Trả lời | "tính năng này để làm gì" | "code nó ở đâu" |

Một `BF-*` có thể sinh nhiều `specs/<feature>/`. Mỗi `specs/<feature>/` link về
đúng một `BF-*` và trace từng `REQ-x` về một `AC-*` — **không chép lại** nội
dung nghiệp vụ.

Hệ mã: `BF-<NHÓM>-<NN>` (tính năng) · `AC-<NHÓM>-<NN>-<nn>` (nghiệm thu) ·
`AF-nn`/`EC-nn` (trong phạm vi file) · `BR-nn` (luật, **dùng chung**, sống ở
`BR-registry.md`, file `BF-*` chỉ dẫn mã).

## Specs-Driven Workflow

Mọi tính năng **mới** hoặc **thay đổi hành vi** phải có spec trước khi có code.
Bug fix nhỏ / refactor không đổi hành vi thì không cần. Ranh giới: nếu người dùng
thấy hành vi khác đi, nó cần spec.

```
(có mã BF-* + file BF-* đã viết)
   ↓
/spec-new <feature>  → duyệt →  /spec-design <feature>  → duyệt →  /spec-tasks <feature>  →  /spec-implement <feature>
   (requirements.md)              (design.md)                        (tasks.md)                  (1 task/lượt)
```

Mỗi phase là một **gate** — lệnh tạo file xong phải DỪNG và chờ duyệt, không tự
chạy phase kế tiếp. `/spec-new` sẽ **dừng và bắt viết file `BF-*` trước** nếu
tính năng chưa có mã nghiệp vụ.

Khi làm việc trong `lib/features/<x>/`, đọc `specs/<x>/` trước nếu nó tồn tại.
`/spec-status` cho tổng quan tiến độ.

Lệnh khác: `/review` (rà diff theo convention của dự án — mục đầu tiên là tiền và
chiều nợ), `/new-feature`, `/new-controller`, `/new-widget`.

## Ba chỗ dự án này dễ sai nhất

Rà ba điều này ở mọi thay đổi chạm tới tiền hoặc trạng thái nợ:

1. **Trả một phần** — trạng thái giữa "chưa trả" và "đã trả hết". Code hay quên
   nó tồn tại (`BR-14`).
2. **Trả dư** — `remaining` phải **âm**, không được kẹp về 0. Kẹp là làm mất tiền
   của người dùng một cách im lặng (`BR-15`).
3. **Ranh giới ngày** — đến hạn **hôm nay** chưa phải quá hạn; đã tất toán thì
   thoát cảnh báo hạn kể cả khi trả muộn (`BR-16`, `BR-20`).
