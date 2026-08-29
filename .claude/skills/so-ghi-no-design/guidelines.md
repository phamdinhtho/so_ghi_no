# Layout & component guidelines

## Information hierarchy — what the user opens the app to find out

In priority order, for a debt-tracking app:

1. **Net position** — "am I owed, or do I owe, and how much overall?"
2. **Who** — which person, and how much for that person.
3. **What's urgent** — what's overdue or due soon.
4. **History** — the individual debts and payments behind a number.

Every screen should make its own level obvious and not compete with the others.
The most common failure is a Tổng quan screen that shows six numbers of equal
visual weight, so the user reads none of them. **One** `displayMoney` per screen,
maximum.

## Screen inventory (v1.0)

| Screen | Level | Notes |
|---|---|---|
| Tổng quan (Home) | 1 + 3 | One net-balance headline, then *phải thu* / *phải trả* subtotals side by side, then an "sắp đến hạn / quá hạn" section. Empty state must teach the first action. |
| Danh bạ / Sổ nợ | 2 | Contacts list, each row = name + that contact's net balance + direction. Sorted by absolute balance by default, not alphabetically — the biggest number is what people look for. |
| Chi tiết đối tác | 2 + 4 | Contact header with their net balance, then a chronological ledger of that contact's debts and payments interleaved. |
| Chi tiết khoản nợ | 4 | Principal, paid, remaining, due date, status; list of payments; action to add a payment. |
| Ghi nợ / Thêm khoản nợ | — | Form. Direction is the **first** field, not buried — it changes the meaning of everything below it. |
| Cài đặt | — | Currency, theme, and later reminder/lock. |

## Amount rows — the core repeated pattern

A row showing money has four parts, and they belong in this order left to right:
identity (avatar/name) → context (date, note, status badge) → amount → chevron.
The amount is **right-aligned** and the column right edge is shared across all
rows in a list, so the digits stack. This is why tabular figures matter.

```
┌──────────────────────────────────────────────┐
│ (A)  Nguyễn Văn A                +1.250.000 đ│
│      3 khoản · quá hạn 2 ngày        phải thu│
└──────────────────────────────────────────────┘
```

The second line under the amount repeats the direction as a word. Redundant with
the sign and the colour on purpose — three encodings, so losing any one still
leaves the meaning intact.

## Surfaces — what a card is

Everything that is not a full-bleed list lives on an `AppCard`: a `surface` fill,
`radiusLg`, a two-layer `shadowCard`, and an `outlineSubtle` hairline. Three weak
cues rather than one strong one — a single heavy border turns a list of cards
into a grid of boxes.

- Use **`AppCard`**, never Material's `Card`. The two-layer shadow needs a
  `BoxDecoration`, and `AppCard` also owns the `Material` that any ink inside it
  ripples onto. An `InkWell` over a plain coloured `Container` splashes into the
  screen behind it and the feedback disappears with no error anywhere.
- A card whose content runs to its edge (cells split by a full-bleed `Divider`)
  passes `padding: EdgeInsets.zero` and pads its own parts.
- A **list row** card uses `horizontal: lg, vertical: md`, not a uniform `lg` —
  dense enough for a list, but not crowding a 20px corner.
- Groups of settings rows are cards too. Every screen in this app is built from
  the same surface; a screen of bare rows separated by full-bleed dividers reads
  as a different app.

## Status badges

`labelMedium` type, `radiusFull`, tinted background from the semantic colour at
`statusTintAlpha` with the full-strength colour as text. Five states, ranked by
`BR-38` — *đã tất toán* → *quá hạn* → *sắp tới hạn* → *trả một phần* →
*chưa trả* — and exactly one shows at a time.

Settled ranks **above** overdue, which looks like a detail and is not: a debt
that has been paid escapes every deadline warning even when it was paid late
(`BR-16`), so *quá hạn* on it would be a warning about nothing left to do.

Don't hand-pick the tint opacity. It is a token because the label is the same hue
at full strength, so raising it pushes label and background together until the
text stops clearing AA.

## Forms

- Direction picker first, as a segmented control with both options fully
  spelled out (*Tôi cho vay* / *Tôi đi vay*) — not an abbreviation, and not a
  single toggle whose off-state meaning has to be inferred.
- Amount field: numeric keyboard, live thousands-separator formatting as the user
  types, no decimal key. Reject `0` and negatives at the field, not on submit.
- Due date is **optional**. Don't default it to a date — a wrong default silently
  creates fake overdue debts. Empty means "no deadline".
- Payment amount pre-fills with the remaining balance (the common case is paying
  it off) but stays editable, and warns rather than blocks on overpayment.

## Empty states

Three distinct ones, and they must not share copy:

- **No contacts at all** (first run) — explain what the app does in one line and
  put the primary action in the middle of the screen.
- **A contact with no debts** — offer "ghi nợ cho người này".
- **A filter with no results** (e.g. "chỉ quá hạn" and nothing is overdue) —
  this is *good news*, say so, and offer to clear the filter. Don't reuse the
  first-run illustration here; it reads as data loss.

Loading and empty are different states. A spinner where the answer is "you have
no debts" is a bug.

## Destructive actions

Deleting a contact cascades to their debts and payments. That's real data loss
with no undo and no cloud copy — the confirm dialog must say **what** and **how
much** will go ("Xoá Nguyễn Văn A và 3 khoản nợ (1.250.000 đ)?"), not a generic
"Bạn có chắc không?". Deleting a payment silently changes a balance, so it gets a
confirm too.

## Dark mode

Not an afterthought — check every screen. The specific things that break:
semantic colours (see `tokens.md` — they're tone-shifted per theme), tinted badge
backgrounds (low-opacity light-theme green on a dark surface goes muddy), and
anything relying on a shadow for separation — dark leans on the surface steps
(`background` → `surface` → `surfaceContainerHighest`) instead, because a shadow
on a near-black ground is invisible.

## Using a type slot that isn't in the scale

Don't. Material fills an omitted `TextTheme` slot with **its own** baseline and
says nothing, so the text renders — just at the wrong size, in the wrong system.
That is how `bodySmall`, `titleSmall` and `displaySmall` sat outside the design
system across 25 call sites until a scale change made an undefined `titleSmall`
smaller than a defined `bodyLarge`.

If a size is missing, add it to `AppTypography.textTheme` and to `tokens.md` in
the same change — never reach for a slot the scale doesn't define, and never
inline a `TextStyle` at the call site.
