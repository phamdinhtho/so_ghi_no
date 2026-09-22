import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/debt.dart';
import '../../providers/app_providers.dart';
import '../../utils/debt_calc.dart';
import 'interest_section.dart' show describeInterestTerms;

/// **Gốc còn lại · Lãi tích luỹ · Số tiền tất toán hôm nay** for a debt with
/// interest (`BF-DEBT-04` `REQ-10`, `BR-57`, `BR-69`) — the numbers someone opens
/// the debt to find out.
///
/// Principal and interest are **two lines, never one total**: whoever is owed has
/// a right to know how much of it is principal (`BR-57`). Direction is carried by
/// `MoneyText` on every line — sign, word and colour — exactly as everywhere else
/// (rule 4), interest included.
///
/// **No arithmetic here** (rule 2): the split arrives as an [InterestBalance] from
/// `DebtCalc.interestOf`; the settle line is that balance's own sum shown through
/// the same [Van] type. Interest shows exact to 4 decimals until the user presses
/// **Làm tròn** (`BR-62`), which rounds what is *shown* and nothing else — the
/// debt is settled or not on the rounded amount whichever way this is set.
///
/// Renders nothing for a debt without interest, so a caller can place it
/// unconditionally.
class InterestBreakdown extends ConsumerWidget {
  const InterestBreakdown({
    super.key,
    required this.debt,
    required this.balance,
  });

  final Debt debt;

  /// From `DebtCalc.interestOf`, or `null` for a debt without interest.
  final InterestBalance? balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terms = debt.interest;
    final split = balance;
    if (terms == null || split == null) return const SizedBox.shrink();

    final rounded = ref.watch(interestRoundedProvider);
    final colors = context.colors;
    // Nothing left to pay: the status badge and the overpaid notice already say
    // so, and a "settle for 0" line would only repeat them.
    final owes = split.dueRounded > 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lãi · ${describeInterestTerms(terms)}',
            style: context.text.bodyMedium?.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _Row(
            label: 'Gốc còn lại',
            amount: MoneyText.van(
              van: split.principal,
              direction: debt.direction,
              rounded: rounded,
              muted: split.principal.units <= 0,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _Row(
            label: 'Lãi tích luỹ',
            amount: MoneyText.van(
              van: split.interest,
              direction: debt.direction,
              rounded: rounded,
              muted: split.interest.units == 0,
            ),
          ),
          if (owes) ...[
            const Divider(height: AppSpacing.xl),
            _Row(
              label: 'Tất toán hôm nay',
              amount: MoneyText.van(
                van: split.principal + split.interest,
                direction: debt.direction,
                size: MoneySize.large,
                showLabel: true,
                rounded: rounded,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  rounded ? 'Đã làm tròn về đồng.' : 'Lãi giữ 4 số thập phân.',
                  style: context.text.bodyMedium?.copyWith(
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ),
              FilterChip(
                label: const Text('Làm tròn'),
                selected: rounded,
                onSelected: (value) =>
                    ref.read(interestRoundedProvider.notifier).state = value,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.amount});

  final String label;
  final Widget amount;

  @override
  Widget build(BuildContext context) {
    // The label takes its intrinsic width and the amount `Expanded` gets the rest
    // as a finite constraint — see `DebtBalanceHeader._Line` for the two ways of
    // getting this wrong that already shipped here once.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onSurfaceMuted,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: amount),
        ),
      ],
    );
  }
}
