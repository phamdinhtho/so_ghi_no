# Tasks — `settings`

> Design: [design.md](design.md) · Nghiệp vụ:
> [`BF-SET-01` — Cài đặt cơ bản](../../docs/business_specs/BF-SET-01-cai-dat-co-ban.md)
>
> Thứ tự cố định: data/models → data/db (migration) → data/repositories →
> utils → providers → features → test → wire-up. Task cuối luôn là
> `dart analyze` + `flutter test`.
>
> **Không có task `data/db` và `data/repositories`**: bảng `settings` là
> key/value, khoá `currency_code` đã ghi/đọc được từ `_version = 1` — không cột
> mới, **không** bump `_version`, **không** thêm nhánh `onUpgrade`.
> **Không có task `build_runner`**: `Currency` là plain enum và `AppSettings`
> không đổi, nên không có class `@freezed` nào mới/sửa.

- [x] T1: Thêm enum `Currency` (code/symbol/label + `fallback` + `fromCode` trả fallback thay vì throw, kèm comment lý do lệch `DebtDirection.fromStorage`) | layer: data/models | files: `lib/data/models/currency.dart` (mới) | → REQ-1, REQ-4.1
- [x] T2: Thêm `currencySymbolProvider` (`Provider<String>`, `valueOrNull` → `Currency.fromCode(...).symbol`) ngay dưới block Settings; **không** thêm `invalidate` nào | layer: providers | files: `lib/providers/app_providers.dart` | → REQ-3, REQ-6
- [x] T3: `MoneyText` → `ConsumerWidget`, `ref.watch(currencySymbolProvider)`, truyền `currencySymbol` vào cả 3 nhánh format; giữ nguyên dấu/nhãn/màu/ellipsize/`semanticsLabel` | layer: core/widgets | files: `lib/core/widgets/money_text.dart` | → REQ-3, REQ-3.1, REQ-3.2
- [x] T4: Dialog `showCurrencyChangeConfirm(from, to)` — nêu rõ không quy đổi tỷ giá, ví dụ 1.000.000 ở hai ký hiệu dựng bằng `formatMoney`, nút "Huỷ"/"Đổi nhãn" | layer: features | files: `lib/features/settings/widgets/currency_change_dialog.dart` (mới) | → REQ-2
- [x] T5: `CurrencySection` — `RadioGroup<Currency>` trên `Currency.values` + ghi chú thường trực; bỏ qua khi chọn lại đơn vị đang dùng; xác nhận trước khi `save`; `try/catch` + `AppToast.error`; `context.mounted` sau mỗi `await`; nhãn tự wrap ở cỡ chữ lớn | layer: features | files: `lib/features/settings/widgets/currency_section.dart` (mới) | → REQ-1, REQ-1.1, REQ-1.2, REQ-2.1, REQ-2.2, REQ-2.3
- [x] T6: Gắn `Divider` + `_SectionHeader('Đơn vị tiền')` + `CurrencySection` giữa nhóm Giao diện và nhóm Dữ liệu; **không sửa** `_OfflineNotice` | layer: features | files: `lib/features/settings/settings_screen.dart` | → REQ-1, REQ-5
- [x] T7: Thêm tham số ký hiệu tuỳ chọn cho `money()`/`plusMoney()`/`minusMoney()` (mặc định `đ` để 47 test cũ không đổi) và test `formatMoney`/`formatSignedMoney` với ký hiệu khác — vẫn NBSP, vẫn U+2212, vẫn nhóm nghìn dấu chấm, hàm vẫn thuần (không `ProviderScope`) | layer: test | files: `test/support/money_chars.dart`, `test/utils/number_format_test.dart` | → REQ-3.1
- [x] T8: Unit test `Currency.fromCode` — `null`, chuỗi rỗng, `'BTC'`, chữ thường `'usd'` đều rơi về `fallback` và không throw (`EC-03`) | layer: test | files: `test/data/models/currency_test.dart` (mới) | → REQ-4.1
- [x] T9: Repository test `SettingsRepository` trên sqflite ffi in-memory — ghi rồi đọc lại giữ đúng cả `themeMode` và `currencyCode`; ghi lần hai ghi đè chứ không sinh dòng trùng; bảng rỗng trả về mặc định | layer: test | files: `test/data/repositories/settings_repository_test.dart` (mới) | → REQ-4, REQ-7
- [x] T10: Widget test `MoneyText` — bọc `pump` bằng `ProviderScope` với `currencySymbolProvider.overrideWithValue(...)`; 1.000.000 vẫn là 1.000.000 khi ký hiệu đổi; `lend`/`borrow` vẫn `+`/`−` + nhãn; số âm (trả dư) vẫn U+2212; 1 case dark mode | layer: test | files: `test/core/widgets/money_text_test.dart` | → REQ-3, REQ-3.1
- [x] T11: Widget test `CurrencySection` + dialog — ghi chú hiện sẵn không cần mở dialog; chọn đơn vị khác thì hiện xác nhận và chưa ghi; "Huỷ" thì không ghi và radio giữ giá trị cũ; chọn lại chính nó thì không có dialog; repo throw thì hiện `AppToast` | layer: test | files: `test/features/settings/currency_section_test.dart` (mới) | → REQ-1.1, REQ-2, REQ-2.1, REQ-2.2, REQ-2.3
- [x] T12: Widget test `_OfflineNotice` — khoá **cả hai** mệnh đề: dữ liệu chỉ trên máy này, và mất máy là mất sổ (`BR-24`) | layer: test | files: `test/features/settings/settings_screen_test.dart` (mới) | → REQ-5
- [x] T13: Test `AC-SET-01-06` — `ProviderContainer` với repo mock: đọc `ledgerSummaryProvider` trước, `save` đổi `currencyCode`, đọc lại; từng `int` (receivable/payable/net/overdueCount) phải **bằng chính nó**, và `debtRepository`/`paymentRepository` không nhận thêm lời gọi ghi nào | layer: test | files: `test/providers/settings_no_business_change_test.dart` (mới) | → REQ-6
- [x] T14: Cập nhật `docs/feature-status.md` — `BF-SET-01` sang trạng thái đã phủ `AC-01..06`, điền đường dẫn code mới, xoá "Known gaps" #1 (`formatMoney` hardcode `đ`), ghi lại "Known gaps" #2 vì T9 đã thêm repository test đầu tiên; thêm dòng `settings` vào `specs/README.md` | layer: wire-up | files: `docs/feature-status.md`, `specs/README.md` | → REQ-4
- [x] T15: `dart analyze` + `flutter test` — tất cả pass (không cần `build_runner`: không có class `@freezed` mới/sửa)

**Không có task test riêng cho `utils/debt_calc.dart`** — và đây là quyết định có
lý do, không phải bỏ sót: lát cắt này **không tính tiền** (xem design.md mục
`utils/debt_calc.dart`). Trọng lượng đó chuyển sang hai task khác, và cả hai đều
bắt buộc:

- **T13** chứng minh đổi cài đặt không làm lệch một `int` đồng nào trong các tổng
  — đúng thứ mà một test `debt_calc` sẽ bảo vệ nếu feature này có tính toán.
- **T10** chứng minh **trả dư** (số âm → U+2212, không kẹp về 0) và **cả hai
  chiều** `lend`/`borrow` (dấu + nhãn, không chỉ màu) vẫn hiển thị đúng sau khi
  ký hiệu đổi.

Hai cái bẫy đã biết trước khi implement, ghi ra để không mất một lượt:

1. `'$'` trần trong Dart là lỗi biên dịch — dùng `r'$'` trong `Currency.usd`.
2. `money()` trong `test/support/money_chars.dart` đang hardcode `đ`. Viết một
   expectation `$` bằng ký tự thật sẽ tạo ra một fail có diff trông như hai chuỗi
   giống nhau (NBSP) — đó là lý do T7 phải làm **trước** T10.

## Session Log

> Claude ghi 1 dòng ngắn mỗi session: đã làm task nào, dừng ở đâu, quyết định
> lệch design (nếu có).

- **2026-08-22 — T1..T6, T8, T10..T13, T15.** Còn mở: **T7 (một nửa)**, **T9**,
  **T14** — cả ba nằm ngoài quyền sửa file của session này (xem dưới).
  - **T1/T2/T3/T8/T10 đã có sẵn khi session bắt đầu** (phần dùng chung của
    Phương án A do một agent khác làm). Đã đối chiếu với design: `Currency` đúng
    4 đơn vị + `r'$'` + `fromCode` không throw kèm comment lý do lệch
    `DebtDirection.fromStorage`; `currencySymbolProvider` là `Provider<String>`
    dùng `valueOrNull`, đặt ngay dưới block Settings, **không** có `invalidate`
    nào; `MoneyText` là `ConsumerWidget` truyền `currencySymbol` vào cả 3 nhánh
    format và giữ nguyên dấu/nhãn/màu/`semanticsLabel`. Không sửa lại gì.
  - **T4/T5/T6 (code mới của session này)** đúng design. Một chỗ **lệch có ý**:
    guard "chọn lại chính nó" so `value == Currency.fromCode(settings.currencyCode)`
    thay vì `value.code == settings.currencyCode` như design viết. Lý do: với một
    `currency_code` lạ trong DB (`'BTC'`), radio đã hiển thị VND là đang chọn, nên
    so chuỗi thô sẽ trả lời "khác nhau" và mở dialog đề nghị đổi `đ` thành `đ`.
    So theo đơn vị **đã resolve** khớp với câu chữ của REQ-2.2 ("đơn vị đang
    dùng"). Có test riêng cho case này.
  - **T13 nằm ở `test/features/settings/settings_no_business_change_test.dart`**,
    không phải `test/providers/` như design chỉ định — `test/providers/**` thuộc
    agent khác trong lượt này. Nội dung không đổi, và có thêm một test mà design
    không đòi: `getAll()` của debts/payments/contacts phải được gọi **đúng một
    lần** — đó là chỗ một dòng `ref.invalidate` thêm "cho chắc" sẽ đỏ.
  - **T7 còn thiếu nửa sau**: `money_chars.dart` đã có `moneyWith(grouped,
    symbol)`, nhưng `plusMoney`/`minusMoney` chưa có tham số ký hiệu và
    `test/utils/number_format_test.dart` chưa có test `formatMoney`/
    `formatSignedMoney` với ký hiệu khác `đ`. Hành vi đó **hiện đang được phủ gián
    tiếp** (qua `currency_test.dart` và dialog test của T11), nhưng chưa có unit
    test thuần. `test/support/**` và `test/utils/**` ngoài quyền sửa.
  - **T9 chưa làm**: `test/data/**` ngoài quyền sửa. `SettingsRepository` vì thế
    vẫn chưa có test round-trip nào (`docs/feature-status.md` "Known gaps" #2 vẫn
    đúng). REQ-7 hiện chỉ được phủ ở tầng widget (theme và currency cùng đi qua
    một `save`, có test), không ở tầng SQL.
  - **T14 chưa làm**: `docs/**` và `specs/README.md` ngoài quyền sửa.
  - Lát cắt sau cần biết: nhóm *Đơn vị tiền* nằm giữa *Giao diện* và *Dữ liệu*
    trong `ListView` của `SettingsScreen`, nên màn hình đã cao hơn 600px — mọi
    widget test của màn hình này phải nới `tester.view.physicalSize` (đang dùng
    `1000x2400`, `devicePixelRatio = 1`) chứ không thì `ListView` không dựng
    widget ngoài viewport và test "không tìm thấy" widget vẫn đang tồn tại.

- **2026-08-22, bổ sung** — T7 / T9 / T14 do người giữ file dùng chung làm, không
  phải người làm feature: cả ba nằm ở `test/support/`, `test/utils/`,
  `test/data/` và `docs/` — những chỗ bị chặn khi ba feature chạy song song.

  Đây là một mâu thuẫn thật trong quy trình, và người làm feature phát hiện ra
  chứ không phải người chia việc: `/spec-tasks` liệt kê task theo **layer**, nên
  nó gán task vào file dùng chung một cách hoàn toàn tự nhiên — trong khi phân
  vùng sở hữu lúc chạy song song lại cấm đúng những file đó. Đã ghi vào
  [specs/README.md](../README.md) mục "Nếu chạy nhiều feature song song".

  Nội dung đã làm:
  - `money_chars.dart`: `plusMoney`/`minusMoney` nhận `symbol` tuỳ chọn (mặc định
    `đ` nên mọi test cũ không đổi).
  - `number_format_test.dart`: 5 test **thuần** cho `formatMoney`/
    `formatSignedMoney` với ký hiệu khác. Cần ở tầng hàm chứ không chỉ qua
    widget: một widget test xanh không chứng minh được hàm đúng, và điểm của
    thiết kế này là `number_format.dart` **vẫn thuần** — nhận ký hiệu qua tham
    số, không đọc provider.
  - `money_text_test.dart`: 3 test lấp khoảng trống agent chỉ ra — nhánh
    `direction:` (suy dấu từ chiều nợ) với ký hiệu mới, gồm cả khoản trả dư.
  - `settings_repository_test.dart` (mới, 7 test): ghi lần hai **ghi đè** chứ
    không nhân dòng (mất `PRIMARY KEY` hoặc `ConflictAlgorithm.replace` thì cài
    đặt sẽ thỉnh thoảng "quay về giá trị cũ" mà không có lỗi nào), bảng rỗng ra
    mặc định, và mã tiền lạ được lưu **nguyên văn** — quy nó về mặc định là việc
    của `Currency.fromCode` ở tầng trên, repository tự "sửa" dữ liệu ở đây sẽ
    làm bản cũ ghi đè mất mã do bản mới hơn ghi.
