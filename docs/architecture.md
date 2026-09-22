# Architecture

Layer-first, not feature-first. A "feature" here is not one folder: it's a model
+ a repository + a provider, each in its own top-level layer, with only the
presentation grouped per screen.

```
lib/
  main.dart          entry point: initializeDateFormatting() then ProviderScope
  app.dart           MaterialApp + _RootShell (bottom nav, tabs added here)

  core/
    theme/           app_colors, app_typography, app_spacing, app_theme,
                     context_ext — the ONLY place a Color()/TextStyle() literal
                     may appear
    widgets/         reusable widgets: MoneyText, DebtStatusBadge,
                     ContactAvatar, AppEmptyState, AppToast

  data/
    db/              AppDatabase — sqflite open/migrate. Single source of truth
    models/          Contact, Debt, Payment, AppSettings (@freezed)
                     + DebtDirection/DebtStatus (plain enums)
    repositories/    one per table, wraps AppDatabase, CRUD-only, no Riverpod

  utils/
    debt_calc.dart   the ONLY place money is calculated
    number_format.dart, date_format.dart   pure formatting, no Flutter deps

  providers/
    app_providers.dart   every provider in the app, one file

  features/
    overview/        Tổng quan — net balance, subtotals, overdue count
    contacts/        Sổ nợ — contact list with per-contact balances
    settings/        Cài đặt — theme, offline notice
```

## Data flow

```
sqflite  →  Repository  →  AsyncNotifier  →  ┬→  Provider (derived)  →  Widget
                                             └────────────────────────→  Widget
                                                        ↑
                                              utils/debt_calc.dart
```

One direction only. A widget never reaches back past its provider, and a
repository never knows a provider exists.

## The three rules this layout exists to enforce

### 1. Money is calculated in exactly one place

`utils/debt_calc.dart` owns `paid`, `remaining`, `status`, `isOverdue`,
`daysOverdue`, `totalReceivable`, `totalPayable`, `netBalance`,
`contactBalance`. Nothing else computes those — not a SQL `SUM`, not a notifier,
not a widget `build()`.

This is the single most important constraint in the codebase, because the failure
it prevents is invisible: two implementations of "how much is left" that agree on
every case you tried and disagree on the one the user hits. The headline balance
says one thing, the list under it says another, and there is no error anywhere.

Concretely, this is why `DebtRepository` has **no** `getOverdue()`. "Overdue"
depends on payments (a settled debt is never overdue), so a query over `debts`
alone would answer it wrongly, and it would answer confidently.

The functions are pure and take `today` as a parameter instead of reading the
clock, so every date boundary is testable — see `test/utils/debt_calc_test.dart`.

### 2. Derived values are `Provider`s, not `AsyncNotifier`s

`ledgerSummaryProvider` watches `debtsProvider` + `paymentsProvider` and computes
from what they already hold. It does not query the database for totals. Adding an
`AsyncNotifier` that runs `SELECT SUM(...)` would create the second source
rule 1 exists to prevent.

It also waits for **both** sources before reporting anything: a receivable
computed against a still-loading payment list would briefly show every debt as
fully unpaid.

### 3. Widgets get data, they don't fetch it

Screens `ref.watch` and handle `.when(data:, error:, loading:)` explicitly. Row
widgets take plain values through their constructor. `core/widgets` never imports
a repository or `AppDatabase`.

## Database

Five tables: `contacts`, `debts`, `payments`, `interest_terms` (v2, `BF-DEBT-04` —
0..1 per debt, **absent means no interest**, only the *terms* are stored; accrued
interest is derived, never a column), `settings` (key/value). Schema in
`lib/data/db/app_database.dart`.

Three details there that are easy to get wrong:

- **`PRAGMA foreign_keys = ON` in `onConfigure`.** sqflite does not enable
  foreign keys by default, and the setting is per *connection*. Without it the
  `ON DELETE CASCADE` clauses are decorative: deleting a contact leaves orphaned
  debts and payments that still count toward every total.
- **`CHECK (principal > 0)` / `CHECK (amount > 0)`.** The direction lives in the
  `direction` column, never in the sign of the money, so a non-positive amount is
  always bad data. The DB refuses it rather than trusting every call site.
- **`_version` and `onUpgrade` change together, always.** A `CREATE TABLE` in
  `onCreate` with no `onUpgrade` branch works perfectly on a fresh install and
  crashes every existing one — which is exactly the bug you cannot see while
  developing.

Dates are `yyyy-MM-dd` strings (comparable and sortable as text); timestamps are
epoch millis. No third representation.

## Error handling

No `Either`/`Failure` wrapper. Repositories let `DatabaseException` propagate.

- `AsyncNotifier.build()` errors → captured into `AsyncValue.error` automatically
  → rendered by `.when(error:)`.
- Imperative notifier methods (`add`, `edit`, `delete`) → **not** captured. They
  throw to the caller, and the calling widget must `try/catch` and show
  `AppToast.error(...)`. `settings_screen.dart` has the reference shape.

`AppToast` is `Overlay`-based rather than `ScaffoldMessenger`-based on purpose:
most failures here surface from inside a dialog or bottom sheet, and a snackbar
renders behind those — the user sees nothing and assumes it worked.

## What this architecture deliberately lacks

- **No network layer.** No `dio`, no `http`. See
  [adr/0003-offline-only.md](adr/0003-offline-only.md).
- **No `domain/` layer, no use-cases, no abstract repository interfaces.** One
  implementation each; an interface with a single implementor is indirection
  without a payer.
- **No router package.** `Navigator.push(MaterialPageRoute(...))`, or a new tab
  in `_RootShell`.
- **No `riverpod_generator`.** Plain providers — see [state.md](state.md).
- **No `shared_preferences`.** Settings are a key/value table in the same
  database, so there is one store to back up rather than two.
