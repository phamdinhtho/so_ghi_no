import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/debt_calc.dart';
import '../../../utils/number_format.dart';
import '../../../core/theme/app_icons.dart';

/// Gốc / Đã trả / Còn lại for one debt.
///
/// Every figure arrives already computed in [DebtFigures]; this widget does no
/// arithmetic, not even flipping the sign of an overpaid remaining —
/// `formatMoney` prints the minus sign itself, so there is nothing to negate.
///
/// A `ConsumerWidget` for one reason only: the neutral "Đã trả" amount needs the
/// currency symbol to build a spoken label. Same justification as `MoneyText`
/// itself — a currency symbol is display config, not domain data.
class DebtAmountSummary extends ConsumerWidget {
  const DebtAmountSummary({
    super.key,
    required this.debt,
    required this.figures,
    required this.contactName,
  });

  final Debt debt;
  final DebtFigures figures;

  /// Named in the overpayment note, so the two facts of `AC-OVW-02-07` are in
  /// one sentence instead of being left for the user to join up.
  final String contactName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbol = ref.watch(currencySymbolProvider);
    final isOverpaid = figures.remaining < 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AmountLine(
              label: 'Gốc',
              amount: MoneyText(
                amount: debt.principal,
                direction: debt.direction,
                size: MoneySize.large,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _AmountLine(
              label: 'Đã trả',
              // Neutral: money already repaid is history, not something
              // outstanding, so it gets neither a sign nor a direction colour.
              // The spoken label is set here because `MoneyText` would otherwise
              // announce a positive neutral amount as "phải thu", and a
              // repayment is not a new receivable.
              amount: Semantics(
                label:
                    'đã trả ${formatMoney(figures.paid, currencySymbol: symbol)}',
                excludeSemantics: true,
                child: MoneyText(
                  amount: figures.paid,
                  muted: true,
                  size: MoneySize.large,
                ),
              ),
            ),
            const Divider(height: AppSpacing.xl),
            // Stacked, not beside its label like the two rows above — and that
            // difference is the fix for a real defect.
            //
            // At `MoneySize.display` (32px) this figure does not fit next to a
            // label at phone width: the first version squeezed it into half the
            // row and ellipsised the headline number of the screen
            // (`+1.000.00…`), and simply giving the number layout priority
            // instead overflowed the row by 67px. Neither is acceptable, because
            // the font size is the thing that does not fit — so the number gets
            // its own line, exactly as the net balance does on Tổng quan.
            Text(
              'Còn lại',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            // One `MoneyText` for all three cases. Negative stays negative
            // (`BR-15`): clamping an overpaid remaining to 0 is losing the
            // user's money silently. `muted` once nothing is outstanding, and
            // the direction still decides the sign — an overpaid receivable
            // renders `−200.000 đ` because you now owe them.
            MoneyText(
              amount: figures.remaining,
              direction: debt.direction,
              size: MoneySize.display,
              muted: figures.remaining <= 0,
            ),
            if (isOverpaid) ...[
              const SizedBox(height: AppSpacing.lg),
              _OverpaidNote(contactName: contactName),
            ],
          ],
        ),
      ),
    );
  }
}

class _AmountLine extends StatelessWidget {
  const _AmountLine({required this.label, required this.amount});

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

/// The overpayment explanation.
///
/// Says both halves of `AC-OVW-02-07` in one sentence: the remaining figure is
/// negative *and* the contact's balance does not count this debt. Both are true
/// at once, and a user who reads only one of them concludes the app is wrong.
class _OverpaidNote extends StatelessWidget {
  const _OverpaidNote({required this.contactName});

  final String contactName;

  @override
  Widget build(BuildContext context) {
    final tint = context.colors.settled;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // Low-opacity tint of a palette colour rather than a new one, the same
        // way `DebtStatusBadge` does it, so this tracks both themes.
        color: tint.withValues(alpha: context.isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.info, color: tint, semanticLabel: null),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Đã trả dư', style: context.text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Số còn lại là số âm, và số dư của $contactName không tính '
                  'khoản này.',
                  style: context.text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
