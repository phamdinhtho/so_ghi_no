---
description: Scaffold a new module across all layers (data → providers → screen)
---

This project is **layer-first for data/state**: a "feature" is not one folder,
it's one model + one repository + one provider, each living in its own top-level
layer directory. Only presentation is grouped per screen, under
`lib/features/<name>/`. Given a feature name (e.g. `reminder`), do the following.

## 0. Check for a spec first

Look for `specs/<name>/design.md`. If it doesn't exist, this is a genuinely new
feature (not a bug fix/refactor) — stop and suggest running `/spec-new <name>`
first instead of scaffolding blind. See CLAUDE.md's "Specs-Driven Workflow". If
`specs/<name>/design.md` already exists, follow its layer mapping instead of
re-deriving one from scratch here.

## 1. Data layer

- `lib/data/models/<name>.dart` — `@freezed` class for anything new (see
  [docs/conventions.md](../../docs/conventions.md)). Needs `toMap`/`fromMap` for
  sqflite if it's persisted.
- **Any money field is `int` (đồng)** — never `double`/`num`. See
  [docs/adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md).
- If it needs its own table: add the `CREATE TABLE` in
  `lib/data/db/app_database.dart`'s `onCreate`, bump `_version`, **and** add the
  matching `onUpgrade` step. Both, always — a `CREATE TABLE` without an
  `onUpgrade` branch works on a fresh install and crashes on every existing one,
  which is exactly the bug you won't see while developing.
- `lib/data/repositories/<name>_repository.dart` — constructor takes
  `AppDatabase`, CRUD methods only, no Riverpod import, no business logic beyond
  simple queries. Follow `debt_repository.dart` as the reference.

## 2. Derived values / calculations

Balance, remaining amount, and debt status are **not** repository concerns and
**not** widget concerns — they live in `lib/utils/debt_calc.dart` as pure
functions over models, so the same number can't be computed two different ways in
two places. If your feature needs a new derived value, add it there with a unit
test, then call it from the notifier or widget.

## 3. Providers

In `lib/providers/app_providers.dart` (all providers live in this one file —
don't create a new provider file per feature):

- `Provider<XRepository>` wiring the repository to `databaseProvider`.
- If the screen needs a loaded collection/entity: an `AsyncNotifier` +
  `AsyncNotifierProvider` that fetches via the repository in `build()` and
  reloads (`state = AsyncData(await _repo.getAll())`) after each mutation.
- If it's local, non-persisted UI state (selected tab, filter, expanded flag):
  a plain `StateProvider`.
- Decide which per [docs/state.md](../../docs/state.md) before writing it.

## 4. Screen

- `lib/features/<name>/<name>_screen.dart` — `ConsumerWidget` or
  `ConsumerStatefulWidget`. `ref.watch` the `AsyncNotifierProvider` and handle
  `.when(data:, error:, loading:)` — no bare `.value` access.
  Screen-local widgets (dialogs, list items, sheets used only by this screen) go
  in `lib/features/<name>/widgets/`.
- Compose from `core/widgets/app_*` — don't hand-roll a button/card/dialog that
  already exists there (check [docs/widgets.md](../../docs/widgets.md)).
- Money is rendered through `utils/number_format.dart`'s `formatMoney` — never
  `toString()` on a raw int, and never a hand-rolled thousands separator.
- If it's a new top-level tab, add it to `_screens`/`_items` in `lib/app.dart`'s
  `_RootShell`; otherwise push it with a plain
  `Navigator.push(MaterialPageRoute(...))` (no router package in this project).

## 5. Wiring failures into the UI

Mutations from notifier methods (not `build()`) don't auto-populate
`AsyncValue.error`. Wrap the call site in `try/catch` and show `AppToast` on
failure — see [docs/architecture.md](../../docs/architecture.md)'s "Error
handling".

## Checklist

- [ ] Model created (`@freezed`), money fields are `int`, with `toMap`/`fromMap`
- [ ] Table added to `app_database.dart` + `_version` bumped + `onUpgrade` step added
- [ ] Repository created, CRUD-only, no Riverpod imports
- [ ] Any derived/computed value added to `utils/debt_calc.dart`, not inline
- [ ] Repository `Provider` + Notifier/StateProvider added to `app_providers.dart`
- [ ] Screen built from `core/widgets`, uses `ref.watch` + `.when`
- [ ] Money rendered via `formatMoney`, both debt directions handled
- [ ] Mutations wrapped in `try/catch` with `AppToast` on error
- [ ] `dart run build_runner build --delete-conflicting-outputs` run
- [ ] Repository test against in-memory sqflite (see [docs/testing.md](../../docs/testing.md))
