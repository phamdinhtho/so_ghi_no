# Design — `debt_entry`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-DEBT-01` — Ghi khoản nợ (hai chiều)](../../docs/business_specs/BF-DEBT-01-ghi-khoan-no.md)
> Ràng buộc bắt buộc: [docs/conventions.md](../../docs/conventions.md),
> [docs/state.md](../../docs/state.md),
> [docs/architecture.md](../../docs/architecture.md),
> [docs/domain_model.md](../../docs/domain_model.md)

**Tóm tắt kiến trúc của lát cắt này**: nó **thuần presentation**. Tầng
`data/models`, `data/db`, `data/repositories`, `utils/debt_calc.dart` và
`providers/app_providers.dart` **không đổi một dòng nào** — đường ghi
`DebtsNotifier.add(...)` → `DebtRepository.create(...)` đã có sẵn và đã đúng
chiều, đúng `int` đồng. Việc còn lại là một form và các luật nhập liệu của nó.

## data/models

- **Model mới**: không có. `Debt` (`lib/data/models/debt.dart`) đã đủ:
  `direction`, `principal`, `date`, `dueDate`, `note`, `createdAt`.
- **Trường tiền**: `Debt.principal` — `int`, **đồng**, luôn dương (`BR-01`,
  `BR-02`, [adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md)).
  Form đọc số tiền qua `parseAmountInput` (trả `int?`), không bao giờ qua
  `double.parse`/`num`. Không có biến `double` nào trong lát cắt này.
- **Cột DB mới**: không có. → **không bump `_version`** và **không thêm nhánh
  `onUpgrade`** — trả lời cả hai: cả hai đều là *không*, vì không có thay đổi
  schema nào. (`CHECK (principal > 0)` và `CHECK (direction IN ('lend','borrow'))`
  đã có trong `app_database.dart` và là lưới an toàn cuối cho REQ-6.)
- **`toMap`/`fromMap`**: không đổi.
- `DebtDirection` (`lend`/`borrow`) và `DebtDirection.fromStorage` đã có. Form
  dùng `DebtDirection?` — **`null` = chưa chọn**, và đó chính là trạng thái khởi
  tạo mà REQ-1 đòi. Không thêm giá trị enum `unknown`: một chiều "không xác định"
  lọt được vào DB là đúng cái `BR-03` chặn.

## data/repositories

- **Repository mới**: không có. **Method mới**: không có.
- Dùng nguyên hai chữ ký đã tồn tại:

```dart
// lib/data/repositories/debt_repository.dart — đã có, không sửa
Future<Debt> create({
  required int contactId,
  required DebtDirection direction,
  required int principal,      // int đồng, dương
  required String date,        // yyyy-MM-dd
  String? dueDate,             // null = không có hạn (BR-11)
  String? note,
}) async { ... }

// lib/data/repositories/contact_repository.dart — đã có, không sửa (dùng cho AF-01)
Future<Contact> create({
  required String name,
  String? phone,
  String? note,
  required int colorIndex,
}) async { ... }
```

- Đặc biệt **không** thêm `getByName`/`search` vào `ContactRepository` cho ô tìm
  đối tác: `contactsProvider` đã giữ toàn bộ danh bạ trong bộ nhớ (vài KB), nên
  lọc theo tên là `where` trên list đã load, không phải một câu SQL `LIKE` thứ
  hai. Cũng **không** thêm gì kiểu `getTotalByDirection` — đó là `DebtCalc`.

## utils/debt_calc.dart

**Không thêm hàm mới, không sửa file này.** Lát cắt này không tự tính một con số
tiền nào.

- Hàm đã có mà postconditions của feature dựa vào (do màn hình khác gọi, sau khi
  `debtsProvider` cập nhật): `DebtCalc.totalReceivable`, `totalPayable`,
  `netBalance` (qua `ledgerSummaryProvider`, REQ-2/REQ-3/REQ-14) và
  `DebtCalc.contactBalance` (qua `ContactsScreen._ContactRow`, REQ-11).
- `DebtCalc.status` trả `open` cho khoản vừa tạo (chưa có `Payment` nào) —
  `BR-18`; và `DebtCalc.isOverdue` trả `false` khi `dueDate == null`, đó chính là
  nửa sau của `AC-DEBT-01-05` ("không bao giờ xuất hiện trong danh sách quá hạn")
  và nó **đã đúng sẵn**, không cần code mới.

⛔ Hai chỗ dễ trượt, nói rõ để không ai làm:

1. Form **không** hiển thị "số dư mới sau khi lưu" — cộng `principal` vào một
   tổng ngay trong `build()` là tạo bản thứ hai của phép tính. Muốn thấy số dư
   mới thì đóng form và đọc số dư do `DebtCalc` tính.
2. `validateAmountInput` (dưới) **không phải** phép tính tiền: nó phân giải một
   chuỗi thành `int` rồi so với 0, không cộng/trừ/tổng gì. Đó là validation nhập
   liệu, y hệt `CHECK (principal > 0)` trong schema — nên nó **không** thuộc
   `debt_calc.dart`, và đưa nó vào đó sẽ làm file "nơi duy nhất tính tiền" phình
   ra bằng các luật của một cái form.

## providers/app_providers.dart

**Không thêm, không sửa provider nào. File này không đổi.**

- Ghi khoản nợ: `ref.read(debtsProvider.notifier).add(...)` — `DebtsNotifier.add`
  đã có đúng chữ ký cần (`contactId`, `direction`, `principal`, `date`,
  `dueDate`, `note`) và đã tự `state = AsyncData(await _repo.getAll())`.
- Tạo đối tác trong luồng (`AF-01`):
  `ref.read(contactsProvider.notifier).add(name: ..., colorIndex: ...)` — trả về
  `Contact` vừa tạo, đúng thứ form cần để chọn luôn.
- Danh sách đối tác cho ô chọn: `ref.watch(contactsProvider)` trong bottom sheet.
- **Không đặt tên method nào là `update`.** Không cần method mới ở đây, nhưng nếu
  sau này có thì tên là `edit` — `AsyncNotifierBase` đã khai báo `update` với chữ
  ký khác, nên đó là lỗi biên dịch, không phải vấn đề style.
- **`ref.invalidate` cần cho mutation này**: *không cần gì cả*, và đây là kết
  luận có rà, không phải bỏ qua:
  - `debtsProvider` — `add` tự gán lại `state`.
  - `ledgerSummaryProvider` là một `Provider` **watch** `debtsProvider` +
    `paymentsProvider` → tự tính lại (`docs/state.md`, "reload after write").
  - `paymentsProvider` — **không** invalidate: một khoản nợ vừa tạo không có
    `Payment` nào, không có hàng nào trong cache thành sai. (`DebtsNotifier.delete`
    có `invalidate(paymentsProvider)` vì lý do ngược lại — DB cascade xoá payment
    của nó.)
  - `contactsProvider` — chỉ đổi khi `AF-01` tạo đối tác, và `ContactsNotifier.add`
    tự gán lại `state`.
- **Trạng thái của form không đi qua Riverpod.** Theo decision tree ở
  `docs/state.md` mục 6: draft của form chỉ sống trong một widget, không màn hình
  nào khác đọc → `State` của `DebtEntryScreen` (`setState`) +
  `TextEditingController`. Rule 7 (state nghiệp vụ đi qua Riverpod) vẫn được giữ:
  phần **nghiệp vụ** là hàng trong `debts`, và nó đi qua `DebtsNotifier`. Một
  `StateNotifier` cho bản nháp sẽ sống lâu hơn màn hình và làm form lần sau mở ra
  còn dữ liệu cũ — đúng cái `EC-06` nói là không được (huỷ thì "không có bản nháp
  nào được lưu").

## features/`debt_entry`/

```
lib/features/debt_entry/
  debt_entry_screen.dart              DebtEntryScreen (ConsumerStatefulWidget)
  debt_entry_validation.dart          hàm thuần: luật nhập liệu của form
  widgets/direction_picker.dart       DirectionPicker
  widgets/amount_field.dart           AmountField + _ThousandsInputFormatter
  widgets/date_field.dart             DateField (dùng cho cả 2 ngày)
  widgets/contact_picker_sheet.dart   ContactPickerSheet
```

### `debt_entry_validation.dart` — luật nhập liệu, thuần Dart

Tách khỏi widget vì đây là phần có nhiều nhánh nhất và là phần `tasks.md` sẽ ép
test trực tiếp. Chỉ import `debt_direction.dart` + `number_format.dart` — **không
import Flutter, không DB, không Riverpod**.

```dart
String? validateDirection(DebtDirection? direction);   // null -> 'Chọn chiều nợ...'
String? validateAmountInput(String raw);               // rỗng / ≤ 0 -> thông báo
String? validateContact(int? contactId);               // null -> 'Chọn đối tác'
bool dueDateBeforeDebtDate(String date, String? dueDate);
bool isDirty({DebtDirection? direction, int? contactId, required String amountRaw,
              String? dueDate, required String note});
const int amountMaxDigits = 15;
```

- `validateAmountInput` gọi `parseAmountInput` (đã có trong
  `lib/utils/number_format.dart`) rồi kiểm `value == null || value <= 0`.
- `dueDateBeforeDebtDate` so **hai chuỗi `yyyy-MM-dd`** bằng `compareTo` — chúng
  sắp xếp được như text (`docs/architecture.md`), và vì cả hai đều là ngày trần
  nên phép so đã là "theo ngày", không có giờ nào lọt vào (`Rule 12`). `null`
  (không có hạn) → `false`.
- `isDirty` phục vụ `EC-06`: ngày phát sinh mặc định **không** tính là dirty (nó
  do hệ thống điền), mọi trường còn lại thì có.

### `direction_picker.dart` — REQ-1, REQ-1.1, REQ-4

- `SegmentedButton<DebtDirection>` với `emptySelectionAllowed: true` và
  `selected: value == null ? const {} : {value!}`. Đây là lý do chọn
  `SegmentedButton` thay vì `Radio`/`ToggleButtons`: nó biểu diễn được **"chưa
  chọn"** một cách tự nhiên, và không có cách nào lỡ tay đặt giá trị mặc định.
- Hai segment: `Icons.call_made` + **"Tôi cho vay"**, `Icons.call_received` +
  **"Tôi đi vay"**. Có icon *và* chữ *và* màu → ba mã hoá, đúng Rule 4. Nhãn phụ
  *phải thu* / *phải trả* để dưới dạng `helperText` khi đã chọn, để nối chiều với
  từ vựng của phần còn lại của app.
- Là **trường đầu tiên** trong `Column` của form (REQ-1).
- `errorText` truyền từ ngoài vào; khi có lỗi thì viền + chữ dùng
  `context.scheme.error` (**không** `context.colors.payable` — theo
  `docs/widgets.md`, một field lỗi không được đọc thành "bạn đang nợ").

### `amount_field.dart` — REQ-5, REQ-6, REQ-6.1

- `TextField` + `keyboardType: TextInputType.number`, `inputFormatters`:
  1. `FilteringTextInputFormatter.digitsOnly` — dấu `−` và `.` **không nhập được
     vào field**, nên "số âm" không tồn tại như một giá trị người dùng gõ ra
     (`EC-02`, nửa "âm" của REQ-6).
  2. `LengthLimitingTextInputFormatter(amountMaxDigits)` — 15 chữ số, chặn trước
     ngưỡng `int` 64-bit. Không có cái này thì một chuỗi 25 chữ số làm
     `int.tryParse` trả `null` và `formatAmountInput` trả `''` — tức là **field
     tự xoá trắng** những gì người dùng vừa gõ (`EC-03`).
  3. `_ThousandsInputFormatter` — gọi `formatAmountInput(newValue.text)` và đặt
     `selection` về cuối. Con trỏ nhảy về cuối khi sửa giữa chuỗi là đánh đổi có
     chủ ý: cách còn lại là tự tính offset qua dấu phân cách, và nó sai ở đúng
     những ca người dùng gặp (xoá một dấu `.`).
- Lỗi hiển thị **ngay khi gõ** (`onChanged` → `setState`), không đợi submit
  (REQ-6). `suffixText: 'đ'` để không ai phải đoán đơn vị.
- **Không** dùng `MoneyText` ở đây — đây là ô nhập, không phải chỗ hiển thị một
  khoản đã có chiều. `MoneyText` chỉ xuất hiện ở dialog xác nhận bỏ form (dưới).

### `date_field.dart` — REQ-7, REQ-8, REQ-8.1, REQ-9

Một widget dùng cho cả hai ngày, khác nhau ở tham số:

| | Ngày phát sinh | Hạn trả |
|---|---|---|
| Giá trị đầu | `toStorageDate(todayDateOnly())` (REQ-7) | **`null`** — không bao giờ gán mặc định (`BR-11`, REQ-8) |
| Xoá được về `null` | không (bắt buộc, `BR-12`) | có, nút `Icons.close` (REQ-8.1) |
| `firstDate` | `DateTime(2000)` — quá khứ hợp lệ, không cảnh báo (`AF-02`) | `DateTime(2000)` — hạn trong quá khứ hợp lệ, không cảnh báo (`EC-05`) |
| `lastDate` | **hôm nay** — provisional, xem OQ-2 | `DateTime(today.year + 10)` |
| `warningText` | — | dòng cảnh báo `EC-04` khi `dueDateBeforeDebtDate` |

- Hiển thị qua `formatDisplayDate` (`dd/MM/yyyy`), lưu qua `toStorageDate` — không
  thêm cách biểu diễn ngày thứ ba (Rule 12).
- Khi chưa có hạn trả, field hiện chữ *Không có hạn* — **không** hiện `—` hay ô
  trống, vì "không có hạn" là một giá trị có nghĩa, không phải dữ liệu thiếu.
- `warningText` dùng `Icons.warning_amber_rounded` + chữ, màu
  `context.colors.overdue` — cảnh báo, không phải lỗi field, nên không dùng
  `scheme.error`; và vì có icon + chữ nên nó không phụ thuộc màu.

### `contact_picker_sheet.dart` — REQ-10, REQ-12

`showModalBottomSheet<Contact>` trả về `Contact?`. Là `ConsumerStatefulWidget`
(có `TextEditingController` cho ô tìm) và `ref.watch(contactsProvider)`.

- Lọc theo tên: `where((c) => c.name.toLowerCase().contains(query))` trên list đã
  load. Trùng tên được phép (`BR-06`) nên mỗi hàng hiện thêm số điện thoại (nếu
  có) để phân biệt.
- Mỗi hàng: `ContactAvatar(name:, colorIndex:)` + tên → `Navigator.pop(context, contact)`.
- **Tạo nhanh (`AF-01`)**: khi `query` không rỗng, hàng cuối luôn là
  `ListTile(leading: Icons.person_add_alt, title: 'Tạo đối tác "<query>"')`. Bấm
  vào:

```dart
try {
  final created = await ref.read(contactsProvider.notifier).add(
    name: query.trim(),
    colorIndex: existing.length % avatarPalette.length,  // chốt 1 lần lúc tạo
  );
  if (!context.mounted) return;
  Navigator.pop(context, created);
} catch (e) {
  if (!context.mounted) return;
  AppToast.error(context, 'Không tạo được đối tác: $e');
}
```

  Chỉ có **tên** — `phone`/`note` để `null` (`BR-05`). Form đầy đủ là `BF-CT-01`.
  `colorIndex` chốt tại lúc tạo nên không ai bị đổi màu về sau.
- **Vì sao không gọi thẳng `ContactFormSheet.show(...)` của `BF-CT-01`**:
  `show` trả `Future<bool?>` (đã lưu hay chưa), không trả `Contact` vừa tạo — mà
  `AF-01` cần đúng cái đó để chọn luôn vào form và tiếp tục ở bước 5. Đổi nó thành
  `Future<Contact?>` là sửa file `BF-CT-01` đang sở hữu, nên để đó là một việc
  phối hợp chứ không phải quyết định của spec này (xem OQ-5 trong
  `requirements.md`). Trong lúc chưa phối hợp: quick-create ở đây chỉ-tên, và một
  sheet ba trường mở lồng trong một sheet chọn đối tác cũng là UI tệ hơn.
- Sheet chỉ trả `Contact` về; **screen giữ nguyên mọi trường khác** → REQ-10 "giữ
  nguyên dữ liệu đã điền" là hệ quả của việc không rebuild lại form từ đầu.
- **Hai loại rỗng, hai câu chữ khác nhau**:
  - Sổ chưa có ai (`contacts.isEmpty`): `AppEmptyState(icon: person_add_alt_outlined,
    title: 'Chưa có ai trong sổ', message: 'Nhập tên vào ô trên để tạo đối tác đầu tiên.')`
    — luôn kèm hàng tạo nhanh, nếu không thì `AC-DEBT-01-07` không có đường đi.
  - Có người nhưng tìm không ra: **không** dùng `AppEmptyState`. Chỉ còn đúng
    hàng `Tạo đối tác "<query>"` — vì ở ngữ cảnh này "không tìm thấy" và "tạo
    mới" là cùng một hành động, thêm một khối rỗng ở giữa chỉ làm chậm nó lại.

### `debt_entry_screen.dart` — ghép form + submit

Thứ tự trường, cố định (Main Flow bước 2-7): **chiều nợ** → đối tác → số tiền →
ngày phát sinh → hạn trả → ghi chú. `AppBar(title: 'Ghi khoản nợ')`, nút lưu là
`FilledButton` ở cuối (và một `TextButton 'Lưu'` trong `AppBar` cho tay quen).

**Nút lưu luôn `enabled`.** Đây là quyết định có chủ ý, không phải sơ suất:
`AC-DEBT-01-03` đòi hành vi *bấm lưu → hệ thống chỉ ra chiều nợ còn thiếu*. Một
nút bị disable khi thiếu chiều thì không bao giờ nói được câu đó — người dùng chỉ
thấy nút xám và tự đoán mình thiếu gì. Nên: bấm được, và lần bấm đó chạy
validation, hiện hết lỗi, rồi `Scrollable.ensureVisible` tới field lỗi đầu tiên.

Luồng `_submit()`:

```
1. validate: direction (REQ-4) · contactId · amount (REQ-6)
   → có lỗi: setState hiện lỗi, ensureVisible field lỗi đầu, KHÔNG gọi notifier
2. dueDateBeforeDebtDate ? -> AlertDialog 'Hạn trả trước ngày phát sinh'
   (nêu rõ cả hai ngày) · [Sửa lại] / [Vẫn lưu]  -> huỷ thì dừng   (REQ-9)
3. EC-07: contact còn tồn tại không?
   ref.read(contactsProvider).valueOrNull?.any((c) => c.id == _contactId)
   → không: setState(_contactId = null; _contactError = 'Đối tác không còn
     trong sổ, chọn lại'), giữ nguyên mọi trường khác, dừng          (REQ-12)
4. await ref.read(debtsProvider.notifier).add(
       contactId:, direction:, principal: parseAmountInput(raw)!,
       date:, dueDate:, note: note.isEmpty ? null : note)            (REQ-2, -3, -11)
5. if (!context.mounted) return;
   AppToast.success(context, 'Đã ghi khoản nợ');  Navigator.pop(context);  (REQ-14)
```

- Bước 4 gọi `add` **một lần**, không đọc/không sửa khoản nào khác → `BR-21` /
  `AC-DEBT-01-06` được giữ *bằng cách không làm gì cả*, và điều đó cần được nói
  ra vì "tự bù trừ cho gọn" là một cải tiến rất dễ có người thêm vào sau.
- `principal` truyền vào là `int` từ `parseAmountInput`; không có `double` nào
  trong đường ghi.

**`EC-06` — thoát giữa lúc điền (REQ-13)**: `PopScope(canPop: !isDirty(...),
onPopInvokedWithResult: ...)` → nếu dirty thì `AlertDialog` nêu **cái gì sẽ mất**,
không phải "Bạn có chắc không?" (Rule 10):

> **Bỏ khoản nợ đang ghi?** · *Số tiền 1.000.000 đ cho Anh Tuấn sẽ không được
> lưu.* · [Tiếp tục điền] / [Bỏ]

Dòng số tiền dựng bằng `MoneyText(amount: ..., direction: _direction)` khi đã có
chiều, `formatMoney(...)` khi chưa — không `toString()`. Nút [Bỏ] là hành động
phá huỷ nên dùng style nguy hiểm; mặc định của dialog là [Tiếp tục điền].

### Entry point điều hướng

Không thêm tab. Thêm `FloatingActionButton.extended` (`Icons.add`, **"Ghi nợ"**)
vào `lib/features/overview/overview_screen.dart` (`Scaffold.floatingActionButton`):

```dart
Navigator.push(context, MaterialPageRoute(builder: (_) => const DebtEntryScreen()))
```

- **Vì sao tab *Tổng quan* mà không phải tab *Sổ nợ***: slot FAB của
  `contacts_screen.dart` **đã bị `BF-CT-01` chiếm** (`FloatingActionButton` →
  `ContactFormSheet.show`, "Thêm đối tác"). Hai FAB trên cùng một `Scaffold` là
  hai hành động chính tranh nhau một chỗ, và "thêm đối tác" là hành động của màn
  hình đó. *Tổng quan* là tab đầu tiên, chưa có FAB, và "ghi một khoản nợ" là
  hành động chính của cả app — nên nó ở đó, cách một lần bấm từ lúc mở app.
- `onTap` của một hàng đối tác **vẫn để trống** — nó thuộc `BF-OVW-02` (mở sổ của
  người đó); `BF-CT-01` cũng đã cố ý chỉ nhận `onLongPress` vì lý do này.
- FAB **hiện cả khi sổ hoàn toàn rỗng** (chưa có đối tác nào). Nếu ẩn lúc rỗng thì
  `AF-01` / `AC-DEBT-01-07` mất đường vào — và `AF-01` tồn tại chính vì tình huống
  đó.
- `DebtEntryScreen` là màn hình full-screen (không bottom sheet): form có 6
  trường, một date picker và một bottom sheet con — nhét vào sheet là đẩy bàn phím
  lên chồng lên chính field đang gõ.
- Không thêm `initialContact` cho lần này; khi `BF-OVW-02` cần mở form từ màn
  hình một đối tác, đó là một tham số của lát cắt đó (xem Out of Scope).

## API Contract

**N/A — offline-only.** App này không có backend. Lát cắt này không thêm
dependency nào vào `pubspec.yaml`, không import mạng, không gửi gì đi đâu
(`BR-23`, [adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md)).

## Error Handling

- `DebtRepository.create` / `ContactRepository.create` để `DatabaseException`
  propagate (không `Either`, không `Failure`). Cái có thật ở đây:
  `CHECK (principal > 0)`, `CHECK (direction IN ...)`, và **FK
  `contact_id`** khi đối tác vừa bị xoá ở nơi khác (`EC-07`).
- `DebtsNotifier.add` và `ContactsNotifier.add` là method **imperative** →
  `AsyncValue.error` **không** bắt hộ → UI phải `try/catch` + `AppToast.error(...)`.
  Shape tham chiếu: `settings_screen.dart`.
- `EC-07` được chặn **hai lớp**: kiểm trong `contactsProvider` trước khi gọi
  (bước 3 ở trên, cho được thông báo tử tế và giữ form), và `catch` quanh `add`
  làm lưới cuối nếu đối tác bị xoá đúng giữa hai bước. Cả hai nhánh **không** xoá
  trắng form.
- `if (!context.mounted) return;` sau **mọi** `await` trước khi dùng
  `BuildContext` (Rule 11) — trong `_submit`, trong quick-create, sau mỗi
  `showDatePicker`/`showDialog`.
- Dispose: `TextEditingController` của số tiền, của ghi chú, của ô tìm trong
  sheet, và mọi `FocusNode` dùng cho `ensureVisible`.
- **Thao tác phá huỷ**: lát cắt này không xoá gì trong DB. Thứ duy nhất mất được
  là **form đang điền** (`EC-06`) — và xác nhận của nó vẫn phải nêu cái gì + bao
  nhiêu, theo Rule 10, vì mất một form đã điền dở là lý do người dùng bỏ ghi lần
  sau.

## Requirements Traceability

| AC (nghiệp vụ) | REQ | Đáp ứng bởi |
|---|---|---|
| `AC-DEBT-01-01` | REQ-2, REQ-1.1, REQ-7, REQ-14 | `debt_entry_screen.dart` `_submit` bước 4 → `DebtsNotifier.add(direction: lend)`; tổng do `DebtCalc.totalReceivable` qua `ledgerSummaryProvider` |
| `AC-DEBT-01-02` | REQ-3, REQ-1.1, REQ-7, REQ-14 | cùng đường ghi, `direction: borrow`; tổng do `DebtCalc.totalPayable` |
| `AC-DEBT-01-03` | REQ-1, REQ-4 | `direction_picker.dart` (`emptySelectionAllowed`, không giá trị mặc định) + `validateDirection` + `_submit` bước 1 (dừng trước khi gọi notifier) |
| `AC-DEBT-01-04` | REQ-6, REQ-6.1 | `amount_field.dart` (`digitsOnly` + `LengthLimiting` + lỗi `onChanged`) + `validateAmountInput`; lưới cuối `CHECK (principal > 0)` |
| `AC-DEBT-01-05` | REQ-8, REQ-8.1 | `date_field.dart` (hạn trả khởi tạo `null`, nút xoá về `null`) → `dueDate: null`; "không bao giờ vào danh sách quá hạn" là `DebtCalc.isOverdue` trả `false` khi `dueDate == null` |
| `AC-DEBT-01-06` | REQ-11 | `_submit` gọi `add` đúng một lần, không chạm khoản cũ (`BR-21`); số dư 600.000 do `DebtCalc.contactBalance` trong `contacts_screen.dart` |
| `AC-DEBT-01-07` | REQ-10 | `contact_picker_sheet.dart` — hàng `Tạo đối tác "<query>"` → `ContactsNotifier.add`, `Navigator.pop(created)`, form giữ nguyên |
| `AC-DEBT-01-08` | REQ-9 | `dueDateBeforeDebtDate` + `date_field.dart` `warningText` + `_submit` bước 2 (dialog *Vẫn lưu*) |
| — (OQ-1) | REQ-5 | `amount_field.dart` `_ThousandsInputFormatter` → `formatAmountInput` |
| — (OQ-1, `EC-07`) | REQ-12 | `_submit` bước 3 + `catch` quanh `add` |
| — (OQ-1, `EC-06`) | REQ-13 | `debt_entry_screen.dart` `PopScope` + dialog nêu số tiền/đối tác |
