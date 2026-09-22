# State management

Plain `flutter_riverpod` — **no `riverpod_generator`/`@riverpod` codegen**. Every
provider lives in the single `lib/providers/app_providers.dart`. This project is
small enough that splitting per feature adds navigation overhead without benefit;
revisit only if that file passes a few hundred lines.

## Decision tree

1. **Wiring a dependency** (DB, repository) → `Provider<T>`.
   `databaseProvider`, `debtRepositoryProvider`.
2. **Data from a repository, with loading/error states** → `AsyncNotifier<T>` +
   `AsyncNotifierProvider`. `ContactsNotifier`, `DebtsNotifier`,
   `PaymentsNotifier`, `SettingsNotifier`.
3. **A value computed from data already loaded** → `Provider` that `ref.watch`es
   the notifiers above. `ledgerSummaryProvider`. **Not** an `AsyncNotifier`.
4. **In-memory UI state that's just a settable value** → `StateProvider`.
   `ledgerFilterProvider`.
5. **In-memory state with real transition logic** → `Notifier` +
   `NotifierProvider`. (Nothing needs this yet.)
6. **Local to one widget, never read elsewhere** → `setState` or a local
   `ValueNotifier`. Not a provider at all.

## Derived money values are case 3, never case 2

The totals — receivable, payable, net, overdue count — are **pure functions of
the debts and payments already in memory**. `ledgerSummaryProvider` is a
`Provider` that watches both `AsyncNotifier`s and calls `DebtCalc`.

It must not be an `AsyncNotifier` that runs `SELECT SUM(...)`. That would give
the app a second source for the same number, and two sources are how the headline
balance ends up disagreeing with the list beneath it — with no error anywhere to
point at it.

One detail worth copying when adding another derived provider: **wait for every
input.** `ledgerSummaryProvider` returns `AsyncLoading` while *either* debts or
payments are still loading. Computing a receivable against a not-yet-loaded
payment list doesn't fail — it returns a plausible, wrong number, showing every
debt as fully unpaid for one frame.

```dart
if (debts.isLoading || payments.isLoading) return const AsyncLoading();
if (debts.hasError) return AsyncError(debts.error!, debts.stackTrace!);
if (payments.hasError) return AsyncError(payments.error!, payments.stackTrace!);
```

## Reload after write, don't patch in place

Every mutating method re-queries and reassigns:

```dart
Future<void> delete(int id) async {
  await _repo.delete(id);
  state = AsyncData(await _repo.getAll());
}
```

Patching the in-memory list instead would be a cache that can disagree with the
database. The data is a few KB — re-reading it is cheaper than the class of bug
this avoids.

## Invalidation — the two cascades that matter

The database cascades on delete; the in-memory caches do not. Miss an
`invalidate` and a provider keeps serving rows that no longer exist, and every
total stays wrong until the app restarts.

**Deleting a contact** removes their debts and payments in the DB, so both
caches must be dropped:

```dart
Future<void> delete(int id) async {
  await _repo.delete(id);
  ref.invalidate(debtsProvider);
  ref.invalidate(paymentsProvider);
  state = AsyncData(await _repo.getAll());
}
```

**Deleting a debt** removes its payments the same way → invalidate
`paymentsProvider`.

**Writing a payment** needs no invalidation, because everything that displays a
balance is a `Provider` watching `paymentsProvider` — reassigning `state` is
enough. That only holds as long as rule 3 above is followed; the moment someone
adds a notifier that caches a total, this stops being true.

## `ref.watch` vs `ref.read`

`ref.watch` in `build()` (widget or notifier). `ref.read` inside notifier
methods and callbacks. Never `ref.watch` in a method body or a callback.

## autoDispose vs keepAlive

Nothing uses `.autoDispose` today. Contacts, debts, payments and settings are
small, cheap to hold, and read from nearly every screen, so there's no memory
pressure to dispose them when a screen unmounts. Reach for `.autoDispose` only
for state that is both expensive and genuinely screen-scoped — don't add it by
default.

## Interest — a derived value that depends on the date

A debt with interest (`BF-DEBT-04`) owes a different amount tomorrow, so every
`DebtCalc` call about it needs `today`. The rule is the same as for overdue: **watch
`currentDateProvider`, never read the clock**, and pass it down. A debt with interest
asked without `today` throws `StateError` on purpose — see `DebtCalc.remaining`.

- `interestBalanceProvider(debtId)` — the exact gốc / lãi split of one debt (or
  `null`), so a list row can show both without holding the payment list.
- `interestRoundedProvider` — the **Làm tròn** button. `autoDispose` and per screen:
  it changes how a number is *shown*, never what is stored or what settles a debt.

## Persistence

- `contacts`, `debts`, `payments` → their own sqflite tables.
- `settings` (theme mode, currency code) → a key/value table via
  `SettingsRepository`, loaded into one `AppSettings`. Key/value rather than
  columns so a new setting needs no migration.
- `AppSettings.fromRows` ignores unknown keys and falls back to defaults for
  missing ones, so a settings row written by a newer build can't stop an older
  one from launching.
- Nothing uses `shared_preferences` or `flutter_secure_storage`. One store means
  one thing to back up (`BF-EXP-01`) rather than two, and the export path is the
  only protection this app has against a lost phone.
- `ledgerFilterProvider` is intentionally **not** persisted — it resets on cold
  start.
