# Testing

`flutter_test` + `mocktail` + `sqflite_common_ffi`. No golden tests, no
`integration_test`/`patrol` yet.

Current suite: 47 tests — `test/utils/debt_calc_test.dart`,
`test/utils/number_format_test.dart`, `test/core/widgets/money_text_test.dart`.

```
flutter test
flutter test --coverage
flutter test test/utils/debt_calc_test.dart      # one file, while iterating
```

## Priority: `debt_calc.dart` above everything else

That file holds every money rule in the app, it's pure, and it has no
dependencies — so it's both the highest-risk and the cheapest thing to test.
Every feature touching money must extend `debt_calc_test.dart` with the
boundaries below. A green widget test does **not** substitute: a widget can
render a wrong number beautifully.

The five cases that must appear for any money change:

| Case | Why it's the one that breaks |
|---|---|
| Trả một phần | The state most code forgets exists between "unpaid" and "paid" |
| Trả **đúng bằng** số còn lại | The condition must be `paid >= principal`, not `>`. One character decides whether a fully-paid debt still shows as owing |
| **Trả dư** | `remaining` must go **negative**. Clamping it to 0 loses the user's money silently, and no test that only checks `status` will notice |
| Cả hai chiều `lend` / `borrow` | A missing `direction` filter mixes "they owe me" into "I owe them" and the total still looks like a number |
| Đến hạn **hôm nay** | Not yet overdue. Comparing a raw `DateTime.now()` makes the answer depend on what time the user opens the app |

`DebtCalc` takes `today` as a parameter rather than reading the clock, which is
what makes that last row testable at all:

```dart
final today = DateTime(2026, 8, 22);

test('đến hạn ĐÚNG HÔM NAY thì CHƯA quá hạn (BR-20)', () {
  final d = debt(dueDate: '2026-08-22');
  expect(DebtCalc.isOverdue(d, const [], today), isFalse);
});
```

Name the `BR-*` code in the test description. When it fails, the message then
points at the business rule that broke rather than at anonymous arithmetic.

## Invisible characters: use `test/support/money_chars.dart`

`formatMoney` emits U+00A0 (no-break space) before `đ` and U+2212 (minus sign)
for negatives. Both look **exactly** like a space and a hyphen in every editor.

Write an expectation with the ordinary characters and you get a failure whose
diff appears to compare two identical strings. That happened while writing these
tests. Escapes (` `) aren't a reliable fix either — an editor, a formatter,
or a script rewriting the file can normalise them back into the real character,
restoring the trap with no visible diff.

So build expectations from the helpers:

```dart
import '../support/money_chars.dart';

expect(formatMoney(1250000), money('1.250.000'));       // 1.250.000<nbsp>đ
expect(formatSignedMoney(1250000), plusMoney('1.250.000'));
expect(formatSignedMoney(-1250000), minusMoney('1.250.000'));
expect(find.text(money('0')), findsOneWidget);
```

## Unit-testing repositories

Repositories take `AppDatabase` in the constructor, and `AppDatabase` accepts a
`path` override — so tests run against a real in-memory sqflite database. Real
SQL, so real SQL mistakes get caught; mocking the DB would hide exactly the
errors worth finding (a bad `WHERE`, a missing cascade).

```dart
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

void main() {
  late AppDatabase db;
  late PaymentRepository repo;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    databaseFactory = databaseFactoryFfi;
    db = AppDatabase(path: inMemoryDatabasePath); // fresh per test
    repo = PaymentRepository(db);
  });

  tearDown(() => db.close());

  test('create then getAll trả về lần trả vừa ghi', () async {
    final created = await repo.create(debtId: 1, amount: 300000, date: '2026-08-10');
    expect(await repo.getAll(), contains(created));
  });
}
```

**Test the cascade explicitly.** It depends on `PRAGMA foreign_keys = ON` being
set per connection, which is easy to lose in a refactor and produces no error
when it is — just orphaned rows that keep counting toward every total:

```dart
test('xoá contact xoá theo debts và payments của họ', () async {
  // ... tạo contact + debt + payment
  await contactRepo.delete(contactId);
  expect(await debtRepo.getAll(), isEmpty);
  expect(await paymentRepo.getAll(), isEmpty); // cascade 2 tầng
});
```

## Unit-testing notifiers with `mocktail`

Mock the **repository**, not `AppDatabase` — a notifier should never know
whether the repository is backed by sqflite or a fake.

```dart
class MockPaymentRepository extends Mock implements PaymentRepository {}

setUp(() {
  repo = MockPaymentRepository();
  container = ProviderContainer(
    overrides: [paymentRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
});
```

## Widget tests

Wrap in `MaterialApp` with the real theme, plus `ProviderScope` overrides if the
widget reads a provider. Passing the real `AppTheme` matters: `MoneyText` reads
`AppSemanticColors` from a `ThemeExtension`, so a bare `MaterialApp()` throws.

**Run at least one case in dark mode.** The semantic colours are tone-shifted per
theme, so a widget can be correct in light and unreadable in dark:

```dart
await tester.pumpWidget(MaterialApp(
  theme: dark ? AppTheme.dark : AppTheme.light,
  home: Scaffold(body: Center(child: child)),
));
```

Two more things worth asserting on any amount widget, both already in
`money_text_test.dart`: that long amounts set `maxLines: 1` +
`TextOverflow.ellipsis` (amounts get long, and overflow is a layout crash), and
that the direction is present in the text — not only in the colour.

## Checklist for new repository/notifier/money code

- [ ] `debt_calc_test.dart` extended with all five boundary cases above
- [ ] Test descriptions name the `BR-*` they pin down
- [ ] Money expectations built from `money()` / `plusMoney()` / `minusMoney()`
- [ ] Repository test against in-memory sqflite, not a mocked DB
- [ ] Cascade asserted if the change touches a foreign key
- [ ] Notifier test mocks the repository via `ProviderContainer` overrides
- [ ] Widget test passes the real `AppTheme`, and at least one case is dark mode
