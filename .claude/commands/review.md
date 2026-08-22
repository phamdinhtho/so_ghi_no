---
description: Review the current diff against this project's conventions
---

Review the pending changes against these points, in order. Flag violations with
file:line, don't just approve.

## Money correctness (this project's highest-risk area)

- No `double`/`num` holding an amount, anywhere — model field, method parameter,
  local variable, or `Map` value read from sqflite. `BR-01`, and
  [docs/adr/0002-money-as-int.md](../../docs/adr/0002-money-as-int.md).
- No money arithmetic inside a widget `build()`. Balances/remaining/status come
  from `utils/debt_calc.dart`.
- No second implementation of a calculation `debt_calc.dart` already does — if
  the diff computes `principal - paid` inline, that's a finding even when the
  result happens to be right.
- Every new/changed money path handles: **partial payment** (`BR-14`), **payment
  exactly equal to remaining** (`BR-18`), **overpayment** (`BR-15` — and it must
  not clamp remaining to zero), and **both directions** (`BR-03`). Missing
  coverage of any of these is a finding. Rule text:
  [docs/business_specs/BR-registry.md](../../docs/business_specs/BR-registry.md).
- `int` division (`~/`, `/`) on amounts: flag it. Splitting money loses đồng;
  if it's intentional, it needs a comment saying where the remainder goes.

## Debt-direction correctness

- Any query, filter, sum, or list that touches debts either handles both
  `DebtDirection` values or documents why it's one-directional. A missing
  `direction` in a `WHERE` clause silently mixes "they owe me" into "I owe them".
- UI showing an amount conveys direction by more than colour (sign, label, or
  icon too).

## Null-safety & typing

- No `!` used to silence the analyzer without a preceding null-check — prefer
  `if (x != null)` / `?.` / pattern matching.
- No `dynamic` unless truly unavoidable (e.g. decoding an untyped
  `Map<String, Object?>` from sqflite, which is fine).
- No `// ignore:` without a one-line comment explaining why.

## Riverpod

- `ref.watch` only inside `build()`/widget `build` methods; `ref.read` inside
  notifier methods and callbacks.
- No `ProviderContainer()` created ad hoc in app code — that's a test-only
  pattern.
- `AsyncNotifier` mutation methods reload state from the repository afterward
  (see [docs/state.md](../../docs/state.md)); no manual in-place list mutation
  that could drift from the DB.
- `ref.invalidate` used where a mutation should refresh a different provider —
  specifically: deleting a contact must invalidate debts + payments; writing a
  payment must invalidate whatever displays a balance or debt status.

## Data / repository layer

- Widgets and screens never import `sqflite` or `AppDatabase` directly — only
  through a repository.
- `AsyncValue.when` (or `.map`) handles `loading`, `error`, and `data`
  explicitly — no bare `.value!`/`.requireValue` in UI code. Empty-data case
  ("chưa có khoản nợ nào") is handled distinctly from loading.
- Repository methods stay CRUD-only; business rules (remaining, status,
  overdue) live in `utils/debt_calc.dart`, not buried in a SQL query.
- Schema change: `_version` bumped **and** an `onUpgrade` branch added. A
  `CREATE TABLE`/`ALTER TABLE` in `onCreate` only is a crash on every existing
  install — flag it even though it works on the dev machine.

## Dates

- Dates stored/compared as `yyyy-MM-dd` strings; timestamps as epoch millis. No
  third representation.
- Overdue comparison uses date-only semantics — a debt due today is **not** yet
  overdue. Flag any `DateTime.now()` compared directly against a due date
  without truncating time.

## Offline-only

- No `http`, `dio`, `WebSocket`, or any network import. This app has no backend
  and no privacy policy to write because it sends nothing anywhere — see
  [docs/adr/0003-offline-only.md](../../docs/adr/0003-offline-only.md). A network
  call in a diff is an architecture change, not a feature detail.

## Accessibility

- Meaningful `Icon`/`Image` widgets have a `semanticLabel` or a wrapping
  `Semantics(label: ...)`.
- Interactive tap targets are >=48x48 logical pixels.
- No fixed-height text containers that would clip at larger system text scale
  factors; long amounts wrap/ellipsize.
- Sufficient contrast — colors come from `core/theme`, not one-off hex values.

## Performance

- `const` used on every widget constructor call where all arguments are const.
- Lists use `ListView.builder`/`SliverList.builder`, not `ListView(children:)`
  for anything unbounded.
- No heavy computation (sorting, filtering, summing the full debt list) inside
  `build()` — compute in a provider and watch the derived value.
- `dispose()` implemented for every `TextEditingController`,
  `AnimationController`, `FocusNode`, `StreamSubscription` created in the widget.

## freezed / codegen

- `dart run build_runner build --delete-conflicting-outputs` has been run after
  any `@freezed` change — no missing/stale `.freezed.dart`.
- No hand-edits to `*.freezed.dart` or `*.g.dart`.

## Context safety

- Every `BuildContext` use after an `await` is preceded by
  `if (!context.mounted) return;` (or the equivalent guard).

## Error handling into the UI

- Notifier mutation methods that can throw are called from the UI inside
  `try/catch`, with `AppToast.error(...)` on failure — they're not surfaced
  automatically like `build()` errors are.

## Spec Compliance

If the diff touches `lib/features/<name>/` and `specs/<name>/requirements.md`
exists — and read the `BF-*` file it links to, since that is where the business
intent actually lives:

- Go through each `REQ-x` in `requirements.md` — is it satisfied by this diff?
  Flag any `REQ-x` the diff claims to close (per `tasks.md`) but doesn't
  actually implement.
- Flag **scope creep**: behavior present in the diff that isn't covered by any
  `REQ-x` and isn't listed in requirements.md's "Out of Scope" as an intentional
  exception. Scope creep isn't automatically wrong — but it should be a
  conscious call, not something that slips in silently.
- If `specs/<name>/` doesn't exist at all for a new feature (not a bug fix),
  flag that too — see CLAUDE.md's "Specs-Driven Workflow".
