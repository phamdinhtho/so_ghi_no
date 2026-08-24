import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/debt_status_badge.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt_direction.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/number_format.dart';
import '../../../core/theme/app_icons.dart';

/// Gốc / Đã trả / Còn lại, at the top of the "ghi lần trả" sheet (REQ-1).
///
/// **Not `DebtAmountSummary`**, which renders the same three figures on the debt
/// detail screen. This one has a job that one deliberately does not: it must say
/// *đã tất toán* — and, when the debt is already overpaid, by exactly how much —
/// **before** the form underneath it is usable (`AF-02`, `AC-PAY-01-09`). A user
/// who opened the wrong debt has to find that out here, not after saving. The
/// detail card also carries a full `MoneySize.display` headline and an
/// explanatory note, which is the wrong weight for the top of a bottom sheet.
///
/// Every figure arrives already computed. There is **no arithmetic in this
/// `build()`** — not even negating an overpaid [remaining] to print the
/// overshoot, which is why [overpaidBy] is a separate parameter fed by
/// `DebtCalc.overpayBy` rather than a `-remaining` written here (Rule 2).
///
/// A `ConsumerWidget` only to read the currency symbol for a spoken label —
/// display config, not domain data, same as `MoneyText` itself.
class DebtBalanceHeader extends ConsumerWidget {
  const DebtBalanceHeader({
    super.key,
    required this.principal,
    required this.paid,
    required this.remaining,
    required this.overpaidBy,
    required this.direction,
    required this.status,
  });

  /// Đồng, always positive.
  final int principal;

  /// Đồng, from `DebtCalc.paid`.
  final int paid;

  /// Đồng, from `DebtCalc.remaining`. **Negative when overpaid** and never
  /// clamped — clamping it to `0` is losing the user's money in silence
  /// (`BR-15`, REQ-6.1).
  final int remaining;

  /// The overshoot already recorded against this debt, from
  /// `DebtCalc.overpayBy(debt, payments, 0)`. `0` when nothing is over.
  final int overpaidBy;

  final DebtDirection direction;
  final DebtStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbol = ref.watch(currencySymbolProvider);
    final isSettled = status == DebtStatus.settled;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Line(
              label: 'Gốc',
              amount: MoneyText(
                amount: principal,
                direction: direction,
                size: MoneySize.medium,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            _Line(
              label: 'Đã trả',
              // Neutral: money already repaid is history, so it gets neither a
              // sign nor a direction colour. The spoken label is set here
              // because `MoneyText` announces an unsigned positive amount as
              // "phải thu", and a repayment is not a new receivable.
              amount: Semantics(
                label: 'đã trả ${formatMoney(paid, currencySymbol: symbol)}',
                excludeSemantics: true,
                child: MoneyText(
                  amount: paid,
                  muted: true,
                  size: MoneySize.medium,
                ),
              ),
            ),
            const Divider(height: AppSpacing.xl),
            _Line(
              label: 'Còn lại',
              // One `MoneyText` for all three cases, and the direction is
              // rendered three ways at once — sign, word, colour (Rule 4).
              // A negative remaining stays negative: an overpaid receivable
              // reads `−200.000 đ, phải trả`, because you now owe them.
              amount: MoneyText(
                amount: remaining,
                direction: direction,
                size: MoneySize.large,
                showLabel: true,
                muted: remaining <= 0,
              ),
            ),
            if (isSettled) ...[
              const SizedBox(height: AppSpacing.lg),
              _SettledNotice(overpaidBy: overpaidBy, symbol: symbol),
            ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.amount});

  final String label;
  final Widget amount;

  @override
  Widget build(BuildContext context) {
    // Which child is flexed matters twice over, and both ways of getting it
    // wrong shipped here before this comment did:
    //
    // - `Expanded(label)` + `Flexible(amount)`: both carry flex 1, so the short
    //   word "Gốc" claimed half the row and the figure ellipsised at amounts
    //   that are not even large.
    // - label flexed, amount **unflexed**: a non-flex child in a `Row` is laid
    //   out with `maxWidth: infinity`, so `MoneyText`'s `maxLines: 1` +
    //   `ellipsis` never engages and a long amount overflows the row instead.
    //
    // The label is short and known, so it takes its intrinsic width; the amount
    // is `Expanded` so it gets all the rest **as a finite constraint** — which
    // is what lets it ellipsise as a last resort rather than overflow.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onSurfaceMuted,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: amount),
      ],
    );
  }
}

/// `AF-02` said out loud, before the form is used.
///
/// Recording another payment against a settled debt is legal — it is how a
/// forgotten instalment gets entered — so this never blocks. But "nhiều khi
/// người dùng đang mở sai khoản", so the badge alone is not enough: the sentence
/// names the state, and when the debt is already over, the exact overshoot.
class _SettledNotice extends StatelessWidget {
  const _SettledNotice({required this.overpaidBy, required this.symbol});

  final int overpaidBy;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final tint = context.colors.settled;
    final isOverpaid = overpaidBy > 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // Low-opacity tint of a palette colour rather than a new one, the same
        // way `DebtStatusBadge` does it, so this tracks both themes.
        color: tint.withValues(alpha: context.isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.info, size: 18, color: tint),
              const SizedBox(width: AppSpacing.sm),
              const DebtStatusBadge(status: DebtStatus.settled),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isOverpaid
                // The overshoot as a number, not "đã trả nhiều hơn": the user
                // needs to be able to check it against what they remember.
                ? 'Khoản này đã tất toán và đang trả dư '
                      '${formatMoney(overpaidBy, currencySymbol: symbol)}. '
                      'Vẫn ghi thêm được — kiểm tra bạn đang mở đúng khoản nợ.'
                : 'Khoản này đã tất toán. Vẫn ghi thêm được nếu bạn đang nhập '
                      'bù một lần trả bị bỏ sót — kiểm tra bạn đang mở đúng '
                      'khoản nợ.',
            style: context.text.bodyMedium,
          ),
        ],
      ),
    );
  }
}
