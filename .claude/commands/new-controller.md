---
description: Add a new Riverpod provider/controller to app_providers.dart
---

All providers live in `lib/providers/app_providers.dart` — this project does not
use `riverpod_generator`/`@riverpod` codegen and does not split providers per
feature file. Add new providers to that file, grouped near related ones.

## Decision tree

1. **Is it just wiring a dependency (DB, repository, service)?**
   → `Provider<T>((ref) => ...)`. See `databaseProvider`,
   `debtRepositoryProvider`.
2. **Is it data loaded from a repository that a screen needs, with
   loading/error states?**
   → `AsyncNotifier<T>` + `AsyncNotifierProvider`. `build()` fetches via the
   repository. Every mutating method re-fetches and assigns
   `state = AsyncData(await _repo.getAll())` — this project reloads the full
   collection after a write rather than patching state in place (personal-scale
   data, a handful of KB). Follow `ContactsNotifier` / `DebtsNotifier`.
3. **Is it synchronous app state derived purely in-memory (no repo)?**
   → `Notifier<T>` + `NotifierProvider` if there's real logic in transitions,
   otherwise plain `StateProvider<T>` if it's just a settable value (selected
   filter, sort order, direction tab). See `debtFilterProvider`.
4. **Is it truly local to one widget and never read elsewhere (e.g. a
   `TextField`'s current value while typing)?**
   → Don't make it a provider at all — use `setState`/a local `ValueNotifier`.

## Derived money values are NOT providers

The total receivable / total payable / per-contact balance are **pure functions
of already-loaded data**, not separate state. Compute them with
`utils/debt_calc.dart` from what `debtsProvider`/`paymentsProvider` already hold
(a `Provider` that `ref.watch`es those and returns the computed value is fine) —
do **not** add an `AsyncNotifier` that re-queries the DB for a sum. Two sources
for the same number is how they drift apart.

## Cross-provider effects

Use `ref.invalidate(otherProvider)` when a mutation in one notifier should force
another to refetch. The important cases in this app:

- deleting a `Contact` must invalidate `debtsProvider` **and**
  `paymentsProvider` (its debts and their payments cascade away);
- adding/deleting a `Payment` must invalidate anything showing a balance or a
  debt status, because `remaining` changed.

## Error handling

`build()` errors are captured automatically into `AsyncValue.error` and render via
`.when(error: ...)`. Errors thrown from imperative methods (`add`, `update`,
`delete`, ...) are **not** captured — they propagate to the caller. The calling
widget must `try/catch` and show `AppToast.error(...)`; don't let it fail
silently.

## Checklist

- [ ] Correct provider type chosen per the decision tree above
- [ ] Added to `app_providers.dart` near related providers, not a new file
- [ ] Mutating methods reload state from the repository afterward
- [ ] Related providers invalidated if a mutation affects them (see cascade cases)
- [ ] No provider re-queries the DB for a value `debt_calc.dart` can derive
- [ ] UI call sites wrap imperative method calls in `try/catch` + `AppToast`
- [ ] `ref.watch` used in `build`, `ref.read` used inside notifier methods
      (never `ref.watch` inside a callback/method body)
