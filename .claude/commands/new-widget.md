---
description: Create a new shared or screen-local widget with the right base class
---

## 1. Pick the base class

- **No Riverpod, no state** → `StatelessWidget`.
- **Reads providers, no local state** → `ConsumerWidget` (override
  `build(BuildContext context, WidgetRef ref)`).
- **Reads providers AND needs local state** (`TextEditingController`,
  `AnimationController`, tab index, etc.) → `ConsumerStatefulWidget` +
  `ConsumerState`.
- Never `StatefulWidget` + a manually-passed `WidgetRef` — use
  `ConsumerStatefulWidget` instead.

## 2. Where it goes

- Reused across 2+ screens → `lib/core/widgets/<name>.dart`, named `App<Name>`
  (e.g. `AppButton`, `AppCard` — see [docs/widgets.md](../../docs/widgets.md) for
  the existing inventory before building a new one).
- Used by exactly one screen → colocate under `lib/features/<screen>/widgets/`,
  not in `core/widgets`.

## 3. Rules

- `const` constructor, `super.key` parameter.
- No repository/database calls inside a widget — if it needs data, it's handed in
  via constructor params or reads a provider with `ref.watch`.
- **Money**: render via `formatMoney` from `utils/number_format.dart`. A widget
  never computes a balance itself — it receives an already-computed `int` or
  calls `utils/debt_calc.dart`. No `+`/`-` on money inside a `build()`.
- **Debt direction**: any widget showing an amount that could be either
  direction must make the direction unmistakable — colour alone is not enough
  (colour-blind users, and "red = bad" doesn't map cleanly onto "I owe" vs
  "they owe"). Pair it with a sign, a label, or an icon.
- Colours and text styles come from the `core/theme` extensions in
  `context_ext.dart` — `context.colors` (semantic: receivable/payable/settled/
  overdue), `context.scheme` (Material), `context.text`. Spacing and radius are
  static consts: `AppSpacing.lg`, `AppRadius.md`. Never hardcode a
  `Color(0xFF...)` or a `TextStyle` outside `core/theme/`.
- Accessibility: every `Icon`/`Image` that conveys meaning gets a
  `semanticLabel` (or wrap in `Semantics(label: ...)`); interactive targets
  (`InkWell`, `IconButton`, custom tap areas) are at least 48x48 logical pixels;
  respect text scaling — no fixed-height `Text` containers that clip at larger
  scale factors. Amounts get long fast (`1.234.567.890 đ`) — make sure they
  ellipsize or wrap instead of overflowing.

## 4. Files to produce

- `lib/core/widgets/<name>.dart` (or screen-local location per above)
- `test/core/widgets/<name>_test.dart` — widget test wrapping the widget in a
  `MaterialApp` + `ProviderScope` (with overrides if it reads a provider); assert
  it renders and key interactions call the right callback.

## Checklist

- [ ] Correct base class chosen (Stateless / Consumer / ConsumerStateful)
- [ ] `const` constructor + `key`
- [ ] No direct repository/DB access, no money arithmetic in `build()`
- [ ] Money via `formatMoney`; direction conveyed by more than colour
- [ ] Colors/typography from `Theme`/`core/theme`, not hardcoded
- [ ] `semanticLabel` on meaningful icons/images, tap targets >= 48px
- [ ] Long amounts don't overflow at large text scale
- [ ] Widget test added
- [ ] Any controllers/subscriptions disposed in `dispose()`
