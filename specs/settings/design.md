# Design — `settings`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-SET-01` — Cài đặt cơ bản](../../docs/business_specs/BF-SET-01-cai-dat-co-ban.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/widgets.md](../../docs/widgets.md)

## Quyết định trung tâm: ký hiệu đi tới call site bằng đường nào

Đây là phần khó duy nhất của lát cắt. `formatMoney(int, {String currencySymbol =
'đ'})` là **hàm thuần, không Flutter, không provider** — và nó phải giữ nguyên
tính chất đó, vì `test/utils/number_format_test.dart` (và `test/support/
money_chars.dart`) dựa vào việc gọi nó trực tiếp mà không cần `ProviderScope`
nào. Câu hỏi thật là: ai truyền `currencySymbol` vào?

### Phương án A — `MoneyText` đọc provider (được chọn)

`MoneyText` thành `ConsumerWidget`, `ref.watch(currencySymbolProvider)`, rồi
truyền xuống `formatMoney`/`formatSignedMoney`. Hàm format không đổi chữ ký, không
biết Riverpod tồn tại.

- **Blast radius: 6 file** (3 trong `lib/`, 3 trong `test/`) —
  `lib/data/models/currency.dart` (mới), `lib/providers/app_providers.dart`
  (+1 provider), `lib/core/widgets/money_text.dart`, cộng
  `lib/features/settings/**` cho UI (2 file mới + screen), và ở tầng test
  `test/support/money_chars.dart` (thêm tham số ký hiệu), `test/core/widgets/
  money_text_test.dart` (bọc `ProviderScope` trong helper `pump`).
- **Không đổi một call site nào.** Cả 3 chỗ hiển thị tiền hiện có —
  `contacts_screen.dart:112`, `overview_screen.dart:99`, `overview_screen.dart:137`
  — không sửa một ký tự. Mọi `MoneyText` viết trong tương lai cũng đúng sẵn.
- **Có được phép không?** Có, và đúng chỗ:
  [docs/widgets.md](../../docs/widgets.md) "Rules" viết *"Being a `ConsumerWidget`
  for something like theme state is fine — fetching domain data is not."* Ký hiệu
  đơn vị tiền là **cấu hình hiển thị** cùng loại với `themeMode`, không phải dữ
  liệu nghiệp vụ. `MoneyText` vẫn nhận `amount` — con số, thứ duy nhất thuộc
  nghiệp vụ — qua constructor.
- **Vì sao đây là đúng chỗ để quyết định**: `MoneyText` tồn tại chính vì lý do
  *"the direction rule is enforced in one place instead of re-argued at every call
  site"*. Ký hiệu đơn vị là quy tắc thứ hai cùng dạng. Đặt nó ở đây là dùng lại
  đúng cái chokepoint đã có.
- **Giá phải trả**: mọi widget test render `MoneyText` cần một `ProviderScope`.
  Giảm nhẹ bằng cách để `currencySymbolProvider` là một `Provider<String>` riêng
  (xem dưới) — test override đúng **một** provider bằng `overrideWithValue('$')`
  và không bao giờ chạm tới `settingsProvider`, `AppDatabase` hay sqflite.

### Phương án B — truyền `currencySymbol` xuống qua constructor từ screen

Screen `ref.watch` cài đặt rồi truyền chuỗi ký hiệu qua tham số tới `MoneyText`.

- **Blast radius: 8+ file và tăng theo thời gian** —
  `money_text.dart`, `contacts_screen.dart` (+ `_ContactRow`),
  `overview_screen.dart` (+ `_BalanceCard`, `_SubtotalCard`), và **mỗi** widget
  dòng/thẻ mới sau này. Các widget con hiện là `StatelessWidget` nhận giá trị
  phẳng, nên ký hiệu phải xuyên qua từng constructor một.
- Nó **tuân thủ chữ** quy tắc "widget nhận dữ liệu qua constructor", nhưng trả
  giá bằng đúng thứ `MoneyText` được tạo ra để chặn: một quy tắc hiển thị phải
  được nhớ lại ở mọi call site. Quên một chỗ không gây lỗi biên dịch — nó chỉ
  hiển thị `đ` giữa một sổ `$`, tức là **trộn hai đơn vị trên màn hình**, đúng cái
  `BR-04` cấm.
- Bị loại vì lý do đó, không vì số file.

### Phương án C — `number_format.dart` tự đọc cài đặt

Bị loại ngay: nó biến hàm thuần thành hàm phụ thuộc global state, phá
`number_format_test.dart`, và đặt một provider vào `utils/` — tầng mà
[docs/architecture.md](../../docs/architecture.md) mô tả là *"pure formatting, no
Flutter deps"*. Ghi ở đây để lần sau không ai đề xuất lại.

## data/models

**Mới**: `lib/data/models/currency.dart` — plain enum (không `@freezed`, nên
**không** cần chạy `build_runner`), cùng hình dạng với `debt_direction.dart`:

```dart
enum Currency {
  vnd('VND', 'đ', 'Việt Nam đồng'),
  usd('USD', r'$', 'Đô la Mỹ'), // raw string: '$' trần là lỗi biên dịch Dart
  eur('EUR', '€', 'Euro'),
  jpy('JPY', '¥', 'Yên Nhật');

  const Currency(this.code, this.symbol, this.label);

  /// Giá trị lưu trong bảng `settings` (`AppSettings.currencyCode`).
  final String code;
  /// Nhãn hiển thị — thứ DUY NHẤT mà cài đặt này đổi (`BR-04`).
  final String symbol;
  final String label;

  static const fallback = Currency.vnd;

  /// Trả [fallback] cho mọi giá trị không nhận ra, kể cả `null` — KHÔNG throw.
  static Currency fromCode(String? code) => ...;
}
```

`fromCode` **không throw**, khác `DebtDirection.fromStorage` — và sự khác nhau đó
là có chủ ý: một `direction` lạ là **dữ liệu nghiệp vụ hỏng**, phải nổ để không ai
tính tiền trên nó; một `currency_code` lạ chỉ là **một cái nhãn không đọc được**,
và `EC-03` yêu cầu app vẫn mở được. Ghi comment lý do này trong file, vì nó trông
như một chỗ lệch convention.

**`AppSettings`: không đổi.** `currencyCode` giữ kiểu `String` với
`@Default('VND')`. Không đổi sang `Currency` — làm vậy phải sửa `fromRows` và chạy
lại `build_runner`, đổi lấy đúng con số 0 lợi ích: `String` là thứ chịu được một
giá trị lạ từ bảng, và `Currency.fromCode` mới là chỗ lọc.

**DB: không cột mới, không bump `_version`, không thêm nhánh `onUpgrade`** — trả
lời cả hai: bảng `settings` là key/value, khoá `currency_code` đã ghi/đọc được từ
`_version = 1` qua `AppSettings.toRows()`/`fromRows`. `toMap`/`fromMap`: không
đổi.

## data/repositories

**Không đổi.** `SettingsRepository.load()` / `save(AppSettings)` đã round-trip
`keyCurrencyCode` trong một transaction. Không thêm method.

Ràng buộc ghi rõ: repository này **không** được biết `Currency` tồn tại và
**không** được có bất kỳ phép quy đổi nào. Nó ghi một chuỗi vào một bảng
key/value, hết. Đó là một nửa lý do `AC-SET-01-06` đúng.

## utils/debt_calc.dart

**N/A** — lát cắt này không tính tiền. Không `paid`, không `remaining`, không
`status`, không tổng nào; không thêm hàm dẫn xuất nào.

Đây là điểm quan trọng nhất của design, không phải một dòng "N/A" cho đủ mục:
`BR-04` + `AC-SET-01-06` nói rằng đổi đơn vị **chỉ** đổi nhãn. Cho nên mọi
`int` đồng đi qua feature này phải là **cùng một `int`** ở đầu ra
(`BR-01`). Nếu design này có một phép nhân, một phép chia, hay một tỷ giá ở bất kỳ
đâu, nó sai.

### utils/number_format.dart

Không đổi chữ ký, không đổi mặc định `'đ'`, không thêm import. Giữ mặc định vì:
47 test hiện có gọi `formatMoney(...)` không tham số, và một caller ngoài widget
tree (dialog xác nhận dưới đây gọi nó với ký hiệu **tường minh**) vẫn cần một hành
vi xác định. Hàm vẫn thuần → vẫn test được không cần `ProviderScope`.

## providers/app_providers.dart

> ⚠️ File dùng chung, các spec khác cũng đang sửa. Thêm provider mới **ngay dưới
> block `Settings`** đã có, không sắp xếp lại gì khác.

**Mới** — `currencySymbolProvider`, `Provider<String>`
([docs/state.md](../../docs/state.md) case 3: *giá trị tính từ dữ liệu đã tải*):

```dart
/// Ký hiệu đơn vị tiền đang dùng. Đây là điểm override duy nhất trong test.
final currencySymbolProvider = Provider<String>((ref) {
  final code = ref.watch(settingsProvider).valueOrNull?.currencyCode;
  return Currency.fromCode(code).symbol;
});
```

- `valueOrNull` chứ không `.when(...)`: cùng lý lẽ đã ghi trong `app.dart` cho
  `themeMode` — một frame hiện `đ` tốt hơn một spinner ở giữa một dòng số tiền.
  `AsyncLoading` và `AsyncError` cùng rơi về `Currency.fallback`, và điều đó cũng
  đúng luôn cho `EC-03`.
- Là `Provider<String>` riêng, không phải `ref.watch(settingsProvider)` thẳng
  trong `MoneyText`: (1) `MoneyText` không rebuild khi *theme* đổi, (2) test
  override đúng một provider và không chạm sqflite, (3) nếu sau này một chỗ khác
  cần ký hiệu (ô nhập tiền, xuất CSV ở `BF-EXP-01`) thì đã có sẵn một nguồn.

**`SettingsNotifier`: không thêm method.** Dùng lại `save(AppSettings)` với
`data.copyWith(currencyCode: ...)`, đúng như đường theme đang làm — một đường ghi,
một transaction. (Và tên `save` là cố ý: `update` là **lỗi biên dịch** ở tầng
notifier vì `AsyncNotifierBase` đã khai báo nó — xem `docs/conventions.md`.)

**Invalidation: KHÔNG có, và đây là một quyết định chứ không phải bỏ sót.** Ghi
cài đặt **không** được `ref.invalidate(debtsProvider)` /
`paymentsProvider` / `contactsProvider`. Không có dòng nào trong ba bảng đó đổi,
nên invalidate vừa là một truy vấn DB vô ích, vừa làm code *trông như* cài đặt có
thể ảnh hưởng dữ liệu nghiệp vụ. `AC-SET-01-06` được bảo vệ bằng việc **không**
viết dòng đó.

`MoneyText` cập nhật được vì nó `watch` `currencySymbolProvider`, cái này `watch`
`settingsProvider`, và `save` đã gán `state = AsyncData(settings)` → rebuild lan
tới mọi số tiền đang hiển thị (REQ-3).

## core/widgets/

`lib/core/widgets/money_text.dart` — `StatelessWidget` → `ConsumerWidget`:

- `build(BuildContext context, WidgetRef ref)`;
  `final symbol = ref.watch(currencySymbolProvider);`
- Truyền `currencySymbol: symbol` vào cả 3 nhánh
  `formatSignedMoney`/`formatMoney` hiện có (dòng 88–91).
- **Không đổi gì khác**: `assert(direction == null || !signed)`, `_isReceivable`,
  bảng màu `receivable`/`payable`/`settled`, `maxLines: 1` +
  `TextOverflow.ellipsis`, `semanticsLabel` kèm *phải thu*/*phải trả*, và nhãn
  chữ khi `showLabel` — tất cả giữ nguyên (REQ-3.1). Chiều nợ vẫn **không** chỉ
  dựa vào màu.
- `const` constructor giữ nguyên được — `ConsumerWidget` không cản.

## features/`settings`/

- **`lib/features/settings/widgets/currency_section.dart` (mới)** —
  `ConsumerWidget`, nhận `AppSettings` qua constructor (screen đã `watch` sẵn),
  render:
  - `RadioGroup<Currency>` + một `RadioListTile<Currency>` cho mỗi
    `Currency.values`; `title` là `'${c.label} (${c.symbol})'` (REQ-1).
  - Một dòng ghi chú **thường trực** dưới danh sách: *"Đổi đơn vị chỉ đổi nhãn
    hiển thị. Số tiền trong sổ không được quy đổi theo tỷ giá."* — style
    `context.text.bodyMedium` + `context.colors.onSurfaceMuted`, cùng hình dạng
    với `_OfflineNotice` (REQ-1.1).
  - `onChanged`: nếu `value == null` hoặc `value.code == settings.currencyCode`
    → return, không dialog, không ghi (REQ-2.2). Ngược lại `await
    showCurrencyChangeConfirm(...)`; chỉ khi `true` mới gọi
    `ref.read(settingsProvider.notifier).save(settings.copyWith(currencyCode:
    value.code))`, trong `try/catch` + `AppToast.error` (REQ-2, REQ-2.3).
    `if (!context.mounted) return;` sau **mỗi** `await`.
- **`lib/features/settings/widgets/currency_change_dialog.dart` (mới)** —
  `Future<bool> showCurrencyChangeConfirm(BuildContext, {required Currency from,
  required Currency to})`, trả `false` khi huỷ hoặc dismiss.
  - Nội dung nêu **cái gì đổi và cái gì không**, không phải *"Bạn có chắc
    không?"* — cùng tinh thần Rule 10 dù đây không phải thao tác phá huỷ:
    tiêu đề *"Đổi đơn vị tiền?"*, thân bài nói rõ **không** quy đổi tỷ giá, kèm ví
    dụ dựng bằng chính formatter: `formatMoney(1000000, currencySymbol:
    from.symbol)` → `formatMoney(1000000, currencySymbol: to.symbol)`.
  - Đây là **chỗ duy nhất trong `lib/` gọi `formatMoney` trực tiếp với ký hiệu
    tường minh**, và nó chính đáng: nó phải hiện **hai** ký hiệu cùng lúc, nên
    không thể đi qua `MoneyText` (widget đó luôn dùng ký hiệu đang hiệu lực).
    Vẫn không được tự nối chuỗi số bằng tay (`docs/conventions.md`).
  - Nút: *"Huỷ"* / *"Đổi nhãn"* — nhãn nút nói hành động thật, không phải "OK".
- **`lib/features/settings/settings_screen.dart`** — thêm
  `const Divider()`, `_SectionHeader('Đơn vị tiền')`, `CurrencySection(settings:
  data)` giữa nhóm *Giao diện* và nhóm *Dữ liệu*. `_OfflineNotice` **không đổi
  một chữ** — câu chữ hiện tại đã đủ cho `AC-SET-01-05`; nó chỉ được thêm test
  giữ (REQ-5).
- Composed từ `core/widgets`: `AppToast` (lỗi ghi). Không dùng `MoneyText` trên
  màn hình này — không có số tiền nghiệp vụ nào ở đây, chỉ có một ví dụ minh hoạ
  trong dialog.
- **Chiều nợ hiển thị bằng gì**: không áp dụng — màn hình này không hiển thị
  khoản nợ nào. `MoneyText` vẫn là chỗ duy nhất quyết định điều đó, và lát cắt này
  không đổi nhánh nào của nó.
- **Entry point điều hướng**: không có gì mới. Tab thứ 3 của `_RootShell` trong
  `app.dart` đã trỏ tới `SettingsScreen` — **`app.dart` không sửa**.
- **`EC-04` (cỡ chữ hệ thống rất lớn)**: `RadioListTile` với `Text` tự wrap,
  không `maxLines`, không `SizedBox(height:)` bọc nhãn, không `Row` ép nhãn +
  ký hiệu vào một dòng cứng. Đây là ràng buộc thiết kế, không phải một dòng ghi
  chú (REQ-1.2).
- **Trạng thái rỗng**: không có. Màn hình cài đặt luôn có nội dung; danh sách
  `Currency.values` là hằng số nên không bao giờ rỗng. Ghi ra để rõ là đã xét.

## API Contract

**N/A — offline-only.** Đặc biệt đúng ở feature này: một đơn vị tiền "thật" sẽ
gợi ý gọi API tỷ giá, và đó vừa là vi phạm
[ADR-0003](../../docs/adr/0003-offline-only.md) vừa là vi phạm `BR-04`. Không có
tỷ giá nào tồn tại trong app này.

## Error Handling

- `SettingsRepository.save` có thể throw `DatabaseException` (transaction, disk
  full, DB bị khoá). Repository **để nó propagate** — không `Either`/`Failure`.
- `SettingsNotifier.save` là method **imperative** → lỗi **không** vào
  `AsyncValue.error`. Call site (`currency_section.dart`) phải `try/catch` +
  `AppToast.error(context, 'Không lưu được cài đặt: $error')` — copy đúng hình
  dạng đã có ở đường theme trong `settings_screen.dart`.
- Tính chất đẹp cần nói ra: vì `RadioGroup.groupValue` lấy từ `settings` (state
  của `settingsProvider`), một lần `save` thất bại **tự động** để radio ở giá trị
  cũ — không cần rollback tay (REQ-2.3).
- `SettingsNotifier.build()` lỗi thì `.when(error:)` của screen đã lo, và
  `currencySymbolProvider` rơi về `đ` thay vì làm mọi số tiền biến mất.
- **Thao tác phá huỷ: không có.** Đổi đơn vị không mất gì (`BR-04`) — đó chính là
  lý do dialog xác nhận là **thông tin**, không phải cảnh báo mất dữ liệu. Nó tồn
  tại vì `EC-01`: thứ bị mất nếu thiếu nó là **niềm tin của người dùng vào mọi
  con số trong app**, và cái đó không có confirm nào lấy lại được.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-SET-01-04` | REQ-1, REQ-1.2 | `lib/features/settings/widgets/currency_section.dart` — `RadioGroup<Currency>` trên `Currency.values`, nhãn tự wrap |
| `AC-SET-01-04` | REQ-1.1 | `currency_section.dart` — dòng ghi chú thường trực dưới danh sách |
| `AC-SET-01-04` | REQ-2, REQ-2.1, REQ-2.2 | `lib/features/settings/widgets/currency_change_dialog.dart` — `showCurrencyChangeConfirm`, ví dụ hai ký hiệu; `currency_section.dart` — bỏ qua khi chọn lại chính nó |
| `AC-SET-01-04` | REQ-2.3 | `currency_section.dart` — `try/catch` + `AppToast.error`; `groupValue` lấy từ provider nên tự giữ giá trị cũ |
| `AC-SET-01-04` | REQ-3, REQ-3.2 | `lib/providers/app_providers.dart` — `currencySymbolProvider`; `lib/core/widgets/money_text.dart` — `ref.watch` + truyền `currencySymbol` |
| `AC-SET-01-04` | REQ-3.1 | `lib/utils/number_format.dart` — **không đổi**; `money_text.dart` giữ nguyên nhánh dấu/nhãn/màu |
| `AC-SET-01-04` | REQ-4.1 | `lib/data/models/currency.dart` — `Currency.fromCode` trả `fallback`, không throw (`EC-03`) |
| `AC-SET-01-02`, `-04` | REQ-4, REQ-7 | `lib/data/repositories/settings_repository.dart` + `AppSettings.toRows`/`fromRows` — **không đổi**, chỉ được test khoá lại |
| `AC-SET-01-05` | REQ-5 | `lib/features/settings/settings_screen.dart` — `_OfflineNotice`, **không đổi**; test khoá cả hai mệnh đề (`BR-24`) |
| `AC-SET-01-06` | REQ-6 | `settings_repository.dart` chỉ chạm bảng `settings`; `app_providers.dart` — **không** `invalidate` provider nghiệp vụ nào; `debt_calc.dart` không được gọi ở đâu trong lát cắt này |
| `AC-SET-01-01`, `-03` | — | Đã đạt trước lát cắt này (`settings_screen.dart` + `app.dart`), không sửa gì |
