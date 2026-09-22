# Shared widgets (`core/widgets`)

## Inventory

Everything that currently exists. Check this table before building a new
button/card/dialog — extend an existing widget with a parameter before creating a
near-duplicate.

| Widget | Purpose | Notes |
|---|---|---|
| `MoneyText` | An amount, with its debt direction | The main one. See below |
| `AppCard` | The app's card surface | Use instead of Material `Card`. See below |
| `AppSectionHeader` | The label over a group of rows or cards | One widget; three screens used to each have their own |
| `AppCollapseHeader` | A tappable, **counted** row that folds finished things away — "Đã sạch nợ · 3 người" | `BF-OVW-05`. Holds no state and counts nothing: the caller passes the whole sentence. Never folds without a count (`BR-47`). Re-declares `onTap` on its `Semantics` — `excludeSemantics` otherwise swallows the tap action and TalkBack's double-tap does nothing |
| `DebtStatusBadge` | `đã tất toán` / `quá hạn` / `sắp tới hạn` / `trả một phần` / `chưa trả` | One state at a time, ranked by `BR-38` — settled outranks overdue |
| `ContactAvatar` | A contact's initial in a coloured circle | Colour is identity only, carries no meaning |
| `AppEmptyState` | Icon in a disc + title + optional message + optional action | Copy comes from the caller, on purpose |
| `AppToast` | Transient success/error feedback | `Overlay`-based, not `ScaffoldMessenger` |

## `AppCard` — use this, not Material's `Card`

A card here is a `surface` fill at `AppRadius.lg`, a **two-layer** shadow, and an
`outlineSubtle` hairline. `CardTheme` can only express one blurred drop shadow,
so the shape lives in a widget.

It also owns the `Material` that ink ripples onto — **even when the card itself
isn't tappable**. An `InkWell` above a plain coloured `Container` splashes into
the screen behind it and is then covered by the container's own fill: the touch
feedback silently disappears, and nothing reports an error. A card with no
`onTap` of its own but tappable cells inside it (the Tổng quan summary) hits
exactly that.

```dart
AppCard(child: ...)                                  // default padding: lg
AppCard(onTap: ..., onLongPress: ..., child: ...)    // whole card is the target
AppCard(padding: EdgeInsets.zero, child: ...)        // content runs to the edge
AppCard(variant: AppCardVariant.sunken, child: ...)  // recessed panel, no shadow
```

A **list row** card uses `horizontal: lg, vertical: md` — dense enough for a
list without crowding the 20px corner.

## `MoneyText` — read this before rendering any amount

> Interest has its own constructor, `MoneyText.van(van: …)`, for the one amount kept to
> 4 decimals (`BF-DEBT-04`). Same sign, word and colour as any other amount — never
> render interest with `Text(formatVan(…))` next to a direction. It follows the Cài đặt
> switch **Hiện 4 số sau dấu phẩy** (`showInterestDecimalsProvider`, off = whole đồng)
> unless given an explicit `rounded:`; plain strings use `formatVanShown(…, decimals:)`.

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
