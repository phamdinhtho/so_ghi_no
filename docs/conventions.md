# Conventions

## Naming

- Files: `snake_case.dart` (`debt_repository.dart`, `contacts_screen.dart`).
- Classes: `PascalCase`. Members/locals: `camelCase`.
- Shared widgets that wrap a Material concept get an `App` prefix (`AppToast`,
  `AppEmptyState`) so they are never confused with the Material widget of a
  similar name. Domain widgets keep their domain name (`MoneyText`,
  `DebtStatusBadge`, `ContactAvatar`) — an `AppMoneyText` would say less.
- Providers: `<thing>Provider` for the provider, `<Thing>Notifier` for the class
  behind it.

### One name to avoid: `update` on a notifier

`AsyncNotifierBase` already declares `update` with a completely different
signature, so a notifier method called `update` is a **compile error**, not a
style problem. This project uses `edit` for that method — see
`ContactsNotifier.edit`. Repositories keep `update`; the clash only exists at the
notifier layer.

## Money

**Every amount is `int`, in đồng.** Model field, function parameter, local
variable, map value out of sqflite — all `int`. Never `double`, never `num`, and
`REAL` never appears in the schema.

This is `BR-01` and [adr/0002-money-as-int.md](adr/0002-money-as-int.md). The
short version: summing 20 payments and then testing `remaining == 0` to decide
"settled" is a comparison that `double` gets wrong on data that looks completely
ordinary, and the symptom is *"the debt is paid off but still shows 0 đ
outstanding"* — a report nobody can reproduce.

Rendering goes through `utils/number_format.dart`. Never `toString()` on an
amount, never a hand-rolled thousands separator.

Don't divide money. `~/` loses đồng; if a split is genuinely needed, a comment
must say where the remainder goes.

## Models

New models use `freezed` (3.x syntax). Keep `toMap`/`fromMap` for sqflite so
repositories don't special-case one model.

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'payment.freezed.dart';

@freezed
abstract class Payment with _$Payment {
  const Payment._(); // lets you add getters/methods below

  const factory Payment({
    required int id,
    required int debtId,
    required int amount, // đồng — int, always
    required String date, // yyyy-MM-dd
    String? note,
    required int createdAt, // epoch millis
  }) = _Payment;

  factory Payment.fromMap(Map<String, Object?> map) => Payment(
    id: map['id'] as int,
    debtId: map['debt_id'] as int,
    amount: map['amount'] as int,
    date: map['date'] as String,
    note: map['note'] as String?,
    createdAt: map['created_at'] as int,
  );

  Map<String, Object?> toMap() => { /* snake_case keys */ };
}
```

Cast with `as int`, not `as num` then `.toInt()` — the latter hides the fact that
someone wrote a `REAL` into the column.

Then:

```
dart run build_runner build
```

Never hand-edit `*.freezed.dart`.

### Enums stored in sqflite

Store the **name**, not the index, and parse explicitly:

```dart
String get storageValue => name;

static DebtDirection fromStorage(String value) => switch (value) {
  'lend' => DebtDirection.lend,
  'borrow' => DebtDirection.borrow,
  _ => throw ArgumentError.value(value, 'value', 'Chiều nợ không hợp lệ'),
};
```

An index would silently reinterpret every existing row the day someone reorders
the enum. `DebtStatus` is **not** stored at all — it's derived (`BR-18`).

## Repository pattern

Plain classes taking `AppDatabase`. No Riverpod import. CRUD only.

```dart
class PaymentRepository {
  PaymentRepository(this._db);
  final AppDatabase _db;

  Future<List<Payment>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('payments', orderBy: 'date DESC, created_at DESC');
    return rows.map(Payment.fromMap).toList();
  }
}
```

**No derived values in a repository.** No `getRemaining`, no `getTotalByDirection`,
no `getOverdue`. Those belong in `utils/debt_calc.dart`. A repository that
computes a balance in SQL becomes a second implementation of the money rules, and
the two drift.

Errors are not caught here — they propagate.

## Provider/controller pattern

Plain Riverpod, no codegen. `AsyncNotifier` for repository-backed collections,
reloading fully after each mutation:

```dart
class PaymentsNotifier extends AsyncNotifier<List<Payment>> {
  PaymentRepository get _repo => ref.read(paymentRepositoryProvider);

  @override
  Future<List<Payment>> build() => _repo.getAll();

  Future<Payment> add({required int debtId, required int amount, ...}) async {
    final created = await _repo.create(debtId: debtId, amount: amount, ...);
    state = AsyncData(await _repo.getAll());
    return created;
  }
}
```

Reload-after-write rather than patching state in place: the data is a few KB, and
an in-place patch is a cache that can disagree with the DB.

Derived values are a `Provider` watching those notifiers — see
[state.md](state.md).

## Widgets

- `const` constructor, `super.key`.
- No repository/DB access, **no money arithmetic in `build()`**.
- Colours/type from `context.colors` / `context.scheme` / `context.text`;
  spacing and radius from `AppSpacing` / `AppRadius`. No literal
  `Color(0xFF...)` or `TextStyle` outside `core/theme/`.
- Money via `MoneyText` or `formatMoney`.
- **Debt direction is never conveyed by colour alone** — pair it with a sign, a
  label, or an icon. `MoneyText` does this for you; hand-rolling an amount
  `Text` skips it.
- `semanticLabel` on meaningful icons; tap targets ≥48px; long amounts
  ellipsize.
- Guard `BuildContext` after every `await`: `if (!context.mounted) return;`
- Dispose every controller, `FocusNode`, and subscription you create.

## Error handling into the UI

No `Either`/`Failure`/`fpdart`. Repositories throw; `build()` errors land in
`AsyncValue.error` automatically; imperative notifier methods propagate to the
caller for a `try/catch` + `AppToast.error(...)`. Keep this uniform — don't
introduce `Either<Failure, T>` in one corner.

## Destructive actions

Deleting a contact cascades to their debts and payments; deleting a debt cascades
to its payments; deleting a payment silently changes a balance. There is no undo
and no server copy.

So a confirmation must state **what and how much**: *"Xoá Nguyễn Văn A và 3 khoản
nợ (1.250.000 đ)?"* — not *"Bạn có chắc không?"*. For a contact with debts in both
directions, state **both** figures, because a netted balance of 0 can be hiding
two live 5-million debts (`BR-09`, `BR-17`, `BR-21`).
