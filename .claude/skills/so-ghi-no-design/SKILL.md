---
name: so-ghi-no-design
description: Use this skill when designing or building any UI for Sổ Ghi Nợ (offline Vietnamese debt-tracking app) — screens, components, mockups, icons, or store assets. Contains the brand palette, the debt-direction colour semantics that the whole app hangs on, type scale, spacing, money-formatting rules, and the component inventory. Read it before writing a widget or drawing a mock.
user-invocable: true
---

# Sổ Ghi Nợ — design system

Offline app for tracking money you lent out and money you owe. Vietnamese-first,
single user, no account, no network. One phone-sized surface — there is no web
or desktop version to keep in sync (see `docs/adr/0003-offline-only.md`).

Read [tokens.md](tokens.md) for the exact values and
[guidelines.md](guidelines.md) for layout/component rules. Both are the source of
truth over anything remembered.

## One family with `so_cham_cong`

This app and `so_cham_cong` are one product family, and the resemblance is
deliberate: the **neutral ramp, surfaces, Be Vietnam Pro and its scale, the 4pt
grid, the radii and the card shadows** are copied from that app rather than
approximated. A "close enough" neutral is what makes two apps look
related-but-not-quite, which reads worse than either extreme.

The accent is the one thing **not** shared inside the app, and the rule below is
why.

**One exception, outside the UI: the launcher icon and the Play Store icon and
feature graphic.** Since 2026-09-21 they use `so_cham_cong`'s green (`#17A566`,
with its deep green `#0B5637` and mint `#D3F3E1`) — a book, a `$` and a pen. The
green-means-*phải thu* rule only bites where a debt amount is on screen, and the
home screen has none. Do **not** carry that green into the app: in-app, primary
stays indigo. Source is `tool/generate_app_icon.dart` (+
`tool/generate_store_assets.dart`), which document the reasoning.

## The one rule that shapes everything

**Green and red are data, not decoration.** In this app they carry meaning:

| Meaning | Vietnamese | Colour role |
|---|---|---|
| They owe me (receivable) | *phải thu* / *cho nợ* | `receivable` — green |
| I owe them (payable) | *phải trả* / *đang nợ* | `payable` — red |
| Settled | *đã tất toán* | `settled` — neutral grey |
| Past due date | *quá hạn* | `overdue` — amber |

Consequences you must respect:

1. **The brand primary is neither green nor red** — it's indigo. A green "Save"
   button next to a green "phải thu" amount makes the colour meaningless. Actions
   are indigo; money is green/red/grey/amber and nothing else is. This is also
   why the family resemblance to `so_cham_cong` stops at the accent: that app's
   brand *is* green, and adopting it here would spend the one colour this app
   cannot spend.
2. **Never encode direction in colour alone.** Colour-blind users lose it
   entirely, and even for everyone else "red = bad" doesn't map cleanly onto "I
   owe" (is that bad? it's just a fact). Always pair with a sign (`+`/`−`), a
   label (*phải thu* / *phải trả*), or a directional icon.
3. **Don't use green/red for validation.** A form error is `payable` red only by
   coincidence — use the `error` token, which is deliberately a different tone,
   so a failed field never reads as "you owe money".

## Working on production code

Tokens live in `lib/core/theme/`. Read colours and type through the
`context_ext.dart` extensions (`context.colors` for the semantic roles,
`context.scheme`, `context.text`); spacing and radius are static consts
(`AppSpacing.lg`, `AppRadius.md`). Never a literal `Color(0xFF...)` or inline
`TextStyle` outside `core/theme/`. If a value you need
isn't in the theme, add it to the theme rather than inlining it, and update
[tokens.md](tokens.md) in the same change.

Two silent failure modes, both of which have already happened here:

- **An undefined `ColorScheme` role** gets Material's own baseline — teal. The
  nav bar shipped with a teal pill because `secondaryContainer` was never set.
  `test/core/theme/app_theme_test.dart` guards this now.
- **An undefined `TextTheme` slot** gets Material's own size. `bodySmall`,
  `titleSmall` and `displaySmall` sat outside the design system across 25 call
  sites until a scale change made an undefined `titleSmall` render *smaller* than
  a defined `bodyLarge`. Every slot the app uses must be in
  `AppTypography.textTheme`.

## Working on mockups / throwaway prototypes

Produce static HTML with the tokens inlined as CSS custom properties (copy the
`:root` block from [tokens.md](tokens.md)) so a mock can't drift from a colour
that no longer exists. Mockups are good at catching layout and content bugs — a
money column that misaligns, a name that overflows, an empty state with nothing
in it. They cannot catch the bugs that actually hurt here: a balance summed in
the wrong direction, a payment applied to the wrong debt. Those need the real app
and a unit test on `utils/debt_calc.dart`.

## If invoked with no further guidance

Ask what's being built and who it's for, then act as the designer: propose a
layout, name the tokens you're using, and call out anything the request implies
about money display (direction, partial payments, overdue) that hasn't been
decided yet — those are the details that get missed.
