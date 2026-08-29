# Tokens

Mirror of `lib/core/theme/`. If these two disagree, **the Dart code is right and
this file is stale** — fix this file. (There is no build step keeping them in
sync; that's a deliberate trade-off for a one-surface app, but it means this file
can rot silently. Check it against `app_colors.dart` before trusting it.)

## Shared with `so_cham_cong`

Sổ Ghi Nợ and `so_cham_cong` are one product family. The **neutral ramp, the
surfaces, the type family and scale, the 4pt grid, the radii and the card
shadows** are that app's, copied rather than approximated — a "close enough"
neutral is what makes two apps look related-but-not-quite, which reads worse than
either extreme.

What is deliberately **not** shared is the accent. That app's brand is green;
green here means *phải thu*. Borrowing it would put a green Save button beside a
green receivable amount, so the accent stays indigo and the family resemblance is
carried by everything else. See the rule at the top of [SKILL.md](SKILL.md).

## Colour — neutral ramp

Every grey carries a trace of green, so a white card on the app background reads
as one warm-neutral system rather than two unrelated whites.

`n0 #FFFFFF` · `n50 #F6F8F7` · `n100 #EEF1F0` · `n200 #E1E6E4` · `n300 #C9D1CE` ·
`n400 #A6B1AD` · `n500 #7D8985` · `n600 #5B6663` · `n700 #414A47` ·
`n800 #272E2C` · `n900 #181D1B` · `n950 #101413`

## Colour — semantic roles

| Token | Light | Dark | Use |
|---|---|---|---|
| `primary` | `#3B4CB8` | `#A9B4F5` | Actions, selected state, FAB, links |
| `onPrimary` | `#FFFFFF` | `#152063` | Text/icon on `primary` |
| `primaryContainer` | `#E4E8FB` | `#2A357F` | Tonal button, selected nav pill |
| `receivable` | `#0C7A4B` | `#38BD80` | **Họ nợ mình / phải thu** |
| `payable` | `#C1373E` | `#F3767B` | **Mình nợ họ / phải trả** |
| `settled` | `#5B6663` | `#A6B1AD` | Đã tất toán |
| `overdue` | `#96600A` | `#F0B23F` | Quá hạn (badge, due-date text) |
| `dueSoon` | `#2C6AB6` | `#5D9BE6` | **Sắp tới hạn** (`BR-37`) |
| `error` | `#8E1D6B` | `#F5A9D6` | Form validation only — deliberately NOT `payable` |
| `background` | `#F6F8F7` | `#101413` | Screen background |
| `surface` | `#FFFFFF` | `#181D1B` | Cards, sheets, dialogs, inputs |
| `surfaceSunken` | `#F6F8F7` | `#0B0E0D` | Recessed panel, empty-state icon disc |
| `surfaceContainerHighest` | `#EEF1F0` | `#272E2C` | Subtle fills |
| `onSurface` | `#181D1B` | `#F2F5F4` | Primary text |
| `onSurfaceMuted` | `#5B6663` | `#8B9793` | Secondary text, labels, dates |
| `onSurfaceFaint` | `#A6B1AD` | `#616C68` | Placeholders and disabled labels **only** |
| `outline` | `#E1E6E4` | `#2F3432` | Dividers, input borders |
| `outlineSubtle` | `#EEF1F0` | `#232927` | The hairline on a card that also has a shadow |

The hues are the ecosystem's (its brand green, danger red, warning amber, info
blue); the **steps** are darker on light backgrounds than that app uses them.
There a warning tints a calendar cell; here it is the text of a badge saying a
debt is late, and text needs 4.5:1.

Contrast: every value above clears WCAG AA (4.5:1) on the card surface, on the
app background, **and on its own badge tint** — the three places each actually
lands. The single exception is `onSurfaceFaint`, which is below AA on purpose and
must never carry anything a user has to read.

`receivable`/`payable`/`overdue`/`dueSoon` are **tone-shifted between themes on
purpose** — the light values are too dark to read on a dark surface and the dark
ones fail on white. Don't collapse them to one value per role.

`statusTintAlpha` (`0.10` light / `0.16` dark) is the opacity used when a status
colour becomes a badge background. It is a token, not a call-site literal,
because the label is the same hue at full strength: raising it pushes label and
background together until the text stops clearing AA.

Contact avatars use a separate rotating palette (`avatarPalette`) keyed off the
contact's `colorIndex` — identity colours, the one place a colour carries no
meaning, and deliberately clear of the receivable/payable hues.

## Type scale

**Be Vietnam Pro**, bundled in `assets/fonts` — same family, sizes and weights as
`so_cham_cong`. Bundled rather than fetched via `google_fonts` because this app is
offline-only (`docs/adr/0003-offline-only.md`); a font downloaded on first run
would be the only network request in an app whose premise is that it makes none.

Material's slots are mapped by **role**, not by name — `bodyMedium` here is the
ecosystem's `caption`, because that is what the app uses it for.

| Token | Ecosystem name | Size / line | Weight | Use |
|---|---|---|---|---|
| `displayMoney` | — | 34 / 40 | 700 | The one headline balance on Tổng quan |
| `titleLarge` | `title` | 22 / 28 | 700 | Screen titles, app bar |
| `titleMedium` | `headline` | 17 / 24 | 600 | Card headers, contact names |
| `bodyLarge` | `body` | 15 / 22 | 400 | Body, list primary text |
| `bodyMedium` | `caption` | 13 / 18 | 400 | List secondary text |
| `labelLarge` | `bodySemibold` | 15 / 22 | 600 | Buttons |
| `labelMedium` | `captionSemibold` | 13 / 18 | 600 | Chips, status badges |
| `labelSmall` | `micro` | 11 / 14 | 600 | Section headers, nav labels |
| `moneyLarge` | — | 20 / 28 | 700 | Amount on a debt row/detail |
| `moneyMedium` | — | 15 / 22 | 600 | Amount in a dense list |

**Every money style uses tabular figures**
(`fontFeatures: [FontFeature.tabularFigures()]`). Without it, digit widths vary
and a column of amounts visibly jitters — the most common polish bug in an app
like this, and free to avoid.

## Icons

[Phosphor](https://phosphoricons.com) (`phosphor_flutter`), qua registry
`lib/core/theme/app_icons.dart` — call site dùng tên **semantic**
(`AppIcons.lend`, `AppIcons.overdue`), không bao giờ `Icons.*` của Material hay
`PhosphorIcons*` trực tiếp. Mặc định weight **regular**; bản **fill** chỉ dành
cho tab điều hướng đang chọn (giữ pattern outlined/filled cũ). Chiều nợ là mũi
tên (`arrowUpRight` cho vay / `arrowDownLeft` đi vay) — glyph phải tự mang nghĩa
vì nó đứng cạnh số tiền xanh/đỏ và màu không được là lớp mã hoá duy nhất.

## Spacing

4pt base, as static consts on `AppSpacing`: `xs 4`, `sm 8`, `md 12`, `lg 16`,
`page 20`, `xl 24`, `xxl 32`, `xxxl 40` — every step is one of the ecosystem's
`s1`…`s10`, so a card ported between the two apps lands on the same rhythm.

Screen horizontal padding is `page` (20) via `AppSpacing.screenH`. Card inner
padding `lg` (16); a **list row** card uses `horizontal: lg, vertical: md` so it
stays dense without crowding the 20px corner. Gap between cards `sm` (8).
Minimum tap target 48×48 regardless of visual size (`AppSpacing.controlH` is the
same 48). App bar 60, bottom nav 64.

## Radius & elevation

`AppRadius.sm 8` (small tints) · `md 12` (inputs, buttons) · `lg 20` (cards,
FAB) · `xl 28` (bottom sheets, dialogs) · `full 999` (status badges, pills).

A card is separated by **three weak cues at once** — surface colour, a two-layer
soft shadow (`shadowCard`), and an `outlineSubtle` hairline — rather than one
strong one, which is what keeps a list of cards from reading as a grid of boxes.
Dark mode leans on the surface steps instead and keeps only enough shadow to
define an edge. Sheets and dialogs get `shadowRaised`; the FAB gets a real
elevation.

Use `AppCard`, not Material's `Card`: the two-layer shadow needs a
`BoxDecoration`, and `AppCard` also owns the `Material` that any ink inside it
ripples onto.

## Money formatting

Vietnamese convention, handled by `utils/number_format.dart` — never hand-rolled:

- Thousands separator is `.` (a dot), decimal separator would be `,` — but VND
  has no sub-unit here, so **amounts are whole đồng with no decimals**.
- Suffix `đ` with a non-breaking space: `1.250.000 đ`.
- Zero renders as `0 đ`, not blank.
- Signed display (in a list mixing directions) puts the sign before the number:
  `+1.250.000 đ` for receivable, `−1.250.000 đ` for payable — using U+2212 minus,
  not a hyphen, so it lines up with the digits.
- Long amounts are the norm, not the edge case. Any amount `Text` must
  `ellipsis`/wrap; never assume it fits. At `MoneySize.display` `MoneyText`
  **scales the text down instead of ellipsising** — cutting an amount is not
  shortening it, it is losing digits, silently, on the one number the screen
  exists to show.

## CSS block for mockups

```css
:root {
  --font: 'Be Vietnam Pro', system-ui, sans-serif;
  --primary: #3B4CB8;  --on-primary: #FFFFFF;  --primary-container: #E4E8FB;
  --receivable: #0C7A4B;  --payable: #C1373E;  --settled: #5B6663;
  --overdue: #96600A;  --due-soon: #2C6AB6;  --error: #8E1D6B;
  --background: #F6F8F7;  --surface: #FFFFFF;  --surface-sunken: #F6F8F7;
  --on-surface: #181D1B;  --on-surface-muted: #5B6663;
  --outline: #E1E6E4;  --outline-subtle: #EEF1F0;
  --radius-sm: 8px;  --radius-md: 12px;  --radius-lg: 20px;  --radius-xl: 28px;
  --shadow-card: 0 4px 12px #1014130a, 0 1px 2px #1014130a;
}
@media (prefers-color-scheme: dark) {
  :root {
    --primary: #A9B4F5;  --on-primary: #152063;  --primary-container: #2A357F;
    --receivable: #38BD80;  --payable: #F3767B;  --settled: #A6B1AD;
    --overdue: #F0B23F;  --due-soon: #5D9BE6;  --error: #F5A9D6;
    --background: #101413;  --surface: #181D1B;  --surface-sunken: #0B0E0D;
    --on-surface: #F2F5F4;  --on-surface-muted: #8B9793;
    --outline: #2F3432;  --outline-subtle: #232927;
    --shadow-card: 0 1px 2px #0000004d;
  }
}
```
