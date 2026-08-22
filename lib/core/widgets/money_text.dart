import 'package:flutter/material.dart';

import '../../data/models/debt_direction.dart';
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
class MoneyText extends StatelessWidget {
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

  bool get _isReceivable => switch (direction) {
    DebtDirection.lend => true,
    DebtDirection.borrow => false,
    null => amount >= 0,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = muted
        ? colors.settled
        : (_isReceivable ? colors.receivable : colors.payable);

    final style = switch (size) {
      MoneySize.display => AppTypography.displayMoney,
      MoneySize.large => AppTypography.moneyLarge,
      MoneySize.medium => AppTypography.moneyMedium,
    };

    // A debt's own amount is stored positive, so its sign has to be derived from
    // the direction. A netted balance already carries its sign.
    final text = signed
        ? formatSignedMoney(amount)
        : direction == null
        ? formatMoney(amount)
        : formatSignedMoney(_isReceivable ? amount.abs() : -amount.abs());

    final amountText = Text(
      text,
      style: style.copyWith(color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      semanticsLabel: '$text, ${_isReceivable ? 'phải thu' : 'phải trả'}',
    );

    if (!showLabel) return amountText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        amountText,
        Text(
          _isReceivable ? 'phải thu' : 'phải trả',
          style: context.text.labelMedium?.copyWith(color: colors.onSurfaceMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
