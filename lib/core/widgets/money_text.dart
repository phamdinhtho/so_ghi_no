import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/debt_direction.dart';
import '../../providers/app_providers.dart';
import '../../utils/number_format.dart';
import '../theme/app_typography.dart';
import '../theme/context_ext.dart';

/// How much visual weight an amount gets.
enum MoneySize {
  /// The single headline balance on a screen. One per screen, maximum.
  display,

  /// An amount on a debt row or a detail header.
  large,

  /// An amount in a dense list.
  medium,
}

/// Renders an amount with its debt direction.
///
/// This widget exists so the direction rule is enforced in one place instead of
/// re-argued at every call site: an amount is **never** communicated by colour
/// alone. Colour-blind readers lose it entirely, and even for everyone else
/// "red = bad" does not map cleanly onto "I owe" — owing money is a fact, not an
/// error. So this always renders a sign, and optionally a word, alongside the
/// colour.
///
/// Pass [direction] when the amount belongs to one debt. Pass [signed] instead
/// for a netted balance, where the sign itself carries the direction.
///
/// It is a `ConsumerWidget` only to read the currency symbol — never to fetch
/// domain data, which `docs/widgets.md` forbids. A currency label is display
/// config, and this widget is the single chokepoint every amount in the app
/// passes through, which is exactly why the symbol is resolved here rather than
/// threaded through every call site: one forgotten parameter would compile fine
/// and render the wrong symbol, which is the `BR-04` violation itself.
class MoneyText extends ConsumerWidget {
  const MoneyText({
    super.key,
    required this.amount,
    this.direction,
    this.signed = false,
    this.size = MoneySize.medium,
    this.showLabel = false,
    this.muted = false,
  }) : assert(
         direction == null || !signed,
         'Dùng direction HOẶC signed, không dùng cả hai — hai cách mã hoá '
         'chiều nợ cùng lúc sẽ mâu thuẫn khi số dư âm.',
       );

  /// Đồng. May be negative (a netted balance, or an overpaid remaining).
  final int amount;

  /// The debt's direction, when this amount belongs to one debt.
  final DebtDirection? direction;

  /// For a netted balance: positive means the user is owed, negative means the
  /// user owes.
  final bool signed;

  final MoneySize size;

  /// Also render the direction as a word underneath — the third encoding, for
  /// the rows where getting it wrong matters most.
  final bool showLabel;

  /// Render in the neutral "settled" colour instead, for amounts that are
  /// historical rather than outstanding.
  final bool muted;

  /// [amount] resolved into a signed value where positive always means "owed to
  /// the user".
  ///
  /// A debt's stored amounts (`principal`, `Payment.amount`) are always
  /// positive, so for those the direction alone decides the sign. But a
  /// **derived** amount can legitimately be negative — `remaining` goes below
  /// zero on an overpaid debt — and then the direction is no longer the whole
  /// story: overpaying a debt someone owed you means you now owe *them*.
  ///
  /// An earlier version did `amount.abs()` and took the sign purely from the
  /// direction, so `MoneyText(amount: -200000, direction: lend)` rendered
  /// `+200.000 đ, phải thu` — the exact opposite of the truth, in the
  /// receivable colour. Multiplying instead keeps every case coherent.
  int get _signedValue => switch (direction) {
    DebtDirection.lend => amount,
    DebtDirection.borrow => -amount,
    null => amount,
  };

  bool get _isReceivable => _signedValue >= 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbol = ref.watch(currencySymbolProvider);
    final colors = context.colors;
    final color = muted
        ? colors.settled
        : (_isReceivable ? colors.receivable : colors.payable);

    final style = switch (size) {
      MoneySize.display => AppTypography.displayMoney,
      MoneySize.large => AppTypography.moneyLarge,
      MoneySize.medium => AppTypography.moneyMedium,
    };

    // A netted balance already carries its sign; a directional amount gets one
    // from [_signedValue]; a bare amount is rendered as-is.
    final text = signed
        ? formatSignedMoney(amount, currencySymbol: symbol)
        : direction == null
        ? formatMoney(amount, currencySymbol: symbol)
        : formatSignedMoney(_signedValue, currencySymbol: symbol);

    Widget amountText = Text(
      text,
      style: style.copyWith(color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      semanticsLabel: '$text, ${_isReceivable ? 'phải thu' : 'phải trả'}',
    );

    // The headline number shrinks rather than truncates.
    //
    // Ellipsis on an amount is not "shortening" it, it is **losing digits**:
    // `+1.234.567.890 đ` cut to `+1.234.56…` is a different number, silently,
    // and it is the one number the screen exists to show. At 34px a
    // ten-digit balance does not fit a phone's card width, so the only honest
    // options are a smaller number or a wrong one. `scaleDown` never enlarges,
    // so amounts that already fit are untouched. Where the constraints are
    // unbounded this is a no-op and the ellipsis above still applies.
    if (size == MoneySize.display) {
      amountText = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: amountText,
      );
    }

    if (!showLabel) return amountText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        amountText,
        Text(
          _isReceivable ? 'phải thu' : 'phải trả',
          style: context.text.labelMedium?.copyWith(
            color: colors.onSurfaceMuted,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
