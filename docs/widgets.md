# Shared widgets (`core/widgets`)

## Inventory

Everything that currently exists. Check this table before building a new
button/card/dialog — extend an existing widget with a parameter before creating a
near-duplicate.

| Widget | Purpose | Notes |
|---|---|---|
| `MoneyText` | An amount, with its debt direction | The main one. See below |
| `DebtStatusBadge` | `chưa trả` / `trả một phần` / `đã tất toán` / `quá hạn` | Overdue wins over the others (`BR-19`) |
| `ContactAvatar` | A contact's initial in a coloured circle | Colour is identity only, carries no meaning |
| `AppEmptyState` | Icon + title + optional message + optional action | Copy comes from the caller, on purpose |
| `AppToast` | Transient success/error feedback | `Overlay`-based, not `ScaffoldMessenger` |

Cards are plain Material `Card`s driven by `cardTheme` in `app_theme.dart` —
surface colour plus a 1px outline, no shadow. There's no `AppCard` wrapper
because there is nothing to wrap yet.

## `MoneyText` — read this before rendering any amount

It exists so the direction rule is enforced in one place rather than re-argued at
every call site. **An amount is never communicated by colour alone.**

Two reasons, and the second is the one people forget: colour-blind readers lose
it entirely, *and* "red = bad" doesn't map onto "I owe money" — owing is a fact,
not an error. So `MoneyText` always renders a sign, and optionally a word, next
to the colour.

```dart
// A single debt's amount — direction comes from the debt, and the widget
// derives the displayed sign from it. The stored amount is always positive.
MoneyText(amount: debt.principal, direction: debt.direction)

// A netted balance — the sign itself carries the direction.
MoneyText(amount: balance, signed: true)

// Third encoding: adds "phải thu"/"phải trả" underneath. Use it on rows where
// getting the direction wrong matters most.
MoneyText(amount: balance, signed: true, showLabel: true)
```

Passing both `direction` and `signed` throws an assertion: two encodings of the
same thing contradict each other as soon as the balance goes negative.

`muted: true` renders in the neutral `settled` colour, for amounts that are
historical rather than outstanding.

Sizes map to the type scale: `MoneySize.display` (one per screen, maximum),
`large` (a row or detail header), `medium` (dense list).

## Rules

- A widget in `core/widgets` never imports a repository, `AppDatabase`, or
  `app_providers.dart` for data it displays. Data comes in through constructor
  parameters; results go out through callbacks. (Being a `ConsumerWidget` for
  something like theme state is fine — fetching domain data is not.)
- **No money arithmetic in a widget.** No `+`/`-` on amounts inside `build()`.
  Receive an already-computed `int`, or call `utils/debt_calc.dart`.
  `DebtStatusBadge` takes `status`/`isOverdue`/`daysOverdue` rather than a `Debt`
  plus every payment, precisely so it can't grow its own copy of the rules.
- `const` constructor + `super.key`.
- Every new widget gets a test in `test/core/widgets/`, including one dark-mode
  case.

## Theming

Colours and type come from the `core/theme` extensions:

```dart
context.colors   // AppSemanticColors: receivable, payable, settled, overdue,
                 // onSurfaceMuted, outline
context.scheme   // Material ColorScheme: primary, surface, error, ...
context.text     // TextTheme
context.isDark
AppSpacing.lg    AppRadius.md    // static consts
```

Never a literal `Color(0xFF...)` or an inline `TextStyle` outside
`core/theme/`. The one legitimate exception is `avatarPalette`, which is user
identity rather than a theme token.

`context.scheme.error` is deliberately **not** the same red as
`context.colors.payable`, so a failed form field never reads as "you owe money".
Use `error` for validation, `payable` for debt.

## Accessibility

- `semanticLabel` on any icon that carries meaning; `ExcludeSemantics` on ones
  that only repeat adjacent text (see `ContactAvatar`).
- Tap targets ≥48×48 logical pixels (`AppSpacing.minTapTarget`).
- **Amounts get long** — `1.234.567.890 đ` is legitimate. Every amount `Text`
  sets `maxLines: 1` + `TextOverflow.ellipsis`, and a long contact name must
  yield space to the number rather than pushing it off the row.
- No fixed-height text containers that clip at large system text scale.
