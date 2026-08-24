# Tokens

Mirror of `lib/core/theme/`. If these two disagree, **the Dart code is right and
this file is stale** — fix this file. (There is no build step keeping them in
sync; that's a deliberate trade-off for a one-surface app, but it means this file
can rot silently. Check it against `app_colors.dart` before trusting it.)

## Colour — semantic roles

| Token | Light | Dark | Use |
|---|---|---|---|
| `primary` | `#3B4CB8` | `#A9B4F5` | Actions, selected state, FAB, links |
| `onPrimary` | `#FFFFFF` | `#152063` | Text/icon on `primary` |
| `primaryContainer` | `#E4E8FB` | `#2A357F` | Tonal button, selected chip |
| `receivable` | `#0E8A5F` | `#3DD68C` | **Họ nợ mình / phải thu** |
| `payable` | `#B3261E` | `#FF8A80` | **Mình nợ họ / phải trả** |
| `settled` | `#6B7280` | `#9CA3AF` | Đã tất toán |
| `overdue` | `#B45309` | `#FBBF24` | Quá hạn (badge, due-date text) |
| `error` | `#8E1D6B` | `#F5A9D6` | Form validation only — deliberately NOT `payable` |
| `background` | `#F6F7FB` | `#12141A` | Screen background |
| `surface` | `#FFFFFF` | `#1B1E26` | Cards, sheets, dialogs |
| `surfaceVariant` | `#ECEEF4` | `#252932` | Subtle fills, dividers' backing |
| `onSurface` | `#1A1C23` | `#E7E9EE` | Primary text |
| `onSurfaceMuted` | `#5C6070` | `#A0A5B4` | Secondary text, labels, dates |
| `outline` | `#D8DBE4` | `#333845` | Borders, dividers |

Contrast: every foreground/background pair above clears WCAG AA (4.5:1) for body
text in its own theme. `receivable`/`payable`/`overdue` are **tone-shifted
between themes on purpose** — the light-theme values are too dark to read on a
dark surface and the dark-theme values fail on white. Don't collapse them to one
value per role.

Contact avatars use a separate rotating palette (`avatarPalette`) keyed off the
contact id — those are identity colours, not semantic, and are the one place a
colour carries no meaning.

## Type scale

System font (Roboto) — full Vietnamese diacritic coverage, no asset needed.
Be Vietnam Pro is the intended upgrade but is **not bundled yet**; don't
reference it in code or mocks until a spec adds the files.

| Token | Size / line | Weight | Use |
|---|---|---|---|
| `displayMoney` | 32 / 40 | 700 | The one headline balance on Tổng quan |
| `titleLarge` | 22 / 28 | 600 | Screen titles |
| `titleMedium` | 17 / 24 | 600 | Card headers, contact names |
| `bodyLarge` | 16 / 24 | 400 | Body, list primary text |
| `bodyMedium` | 14 / 20 | 400 | List secondary text |
| `label` | 12 / 16 | 500 | Chips, badges, table headers |
| `moneyLarge` | 20 / 28 | 600 | Amount on a debt row/detail |
| `moneyMedium` | 16 / 24 | 600 | Amount in a dense list |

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
`xl 24`, `xxl 32`.
Screen horizontal padding is `lg` (16). Card inner padding `lg`. Gap between
cards `md` (12). Minimum tap target 48x48 regardless of visual size.

## Radius & elevation

`radiusSm 8` (chips, badges), `radiusMd 12` (cards, inputs, buttons),
`radiusLg 20` (bottom sheets, dialogs). Elevation is used sparingly — cards are
distinguished by `surface` against `background` plus a 1px `outline`, not a
shadow. Only sheets/dialogs/FAB get a real shadow.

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
  `ellipsis`/wrap; never assume it fits.

## CSS block for mockups

```css
:root {
  --primary: #3B4CB8;  --on-primary: #FFFFFF;  --primary-container: #E4E8FB;
  --receivable: #0E8A5F;  --payable: #B3261E;  --settled: #6B7280;
  --overdue: #B45309;  --error: #8E1D6B;
  --background: #F6F7FB;  --surface: #FFFFFF;  --surface-variant: #ECEEF4;
  --on-surface: #1A1C23;  --on-surface-muted: #5C6070;  --outline: #D8DBE4;
  --radius-sm: 8px;  --radius-md: 12px;  --radius-lg: 20px;
}
@media (prefers-color-scheme: dark) {
  :root {
    --primary: #A9B4F5;  --on-primary: #152063;  --primary-container: #2A357F;
    --receivable: #3DD68C;  --payable: #FF8A80;  --settled: #9CA3AF;
    --overdue: #FBBF24;  --error: #F5A9D6;
    --background: #12141A;  --surface: #1B1E26;  --surface-variant: #252932;
    --on-surface: #E7E9EE;  --on-surface-muted: #A0A5B4;  --outline: #333845;
  }
}
```
