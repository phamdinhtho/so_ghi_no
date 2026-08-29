import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/payment.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/date_format.dart';
import '../../../utils/number_format.dart';
import '../../../core/theme/app_icons.dart';

/// One repayment against a debt: when, optionally why, and how much.
///
/// The amount is rendered **neutral — no sign, no direction**. A payment has no
/// direction of its own; it inherits its parent debt's. Rendering it as
/// `+300.000 đ` under a `lend` debt would read as a *new* receivable when in
/// fact it reduces one, which is the one thing this row must not say.
///
/// A `ConsumerWidget` only to read the currency symbol for the spoken label:
/// `MoneyText` announces an unsigned positive amount as "phải thu", and a
/// repayment is not a receivable.
class PaymentRow extends ConsumerWidget {
  const PaymentRow({super.key, required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbol = ref.watch(currencySymbolProvider);
    final note = payment.note;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(
            AppIcons.payment,
            color: context.colors.onSurfaceMuted,
            semanticLabel: null,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trả ngày ${formatDisplayDate(payment.date)}',
                  style: context.text.bodyMedium,
                ),
                if (note != null && note.trim().isNotEmpty)
                  Text(
                    note,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            label:
                'đã trả ${formatMoney(payment.amount, currencySymbol: symbol)}',
            excludeSemantics: true,
            child: MoneyText(
              amount: payment.amount,
              muted: true,
              size: MoneySize.medium,
            ),
          ),
        ],
      ),
    );
  }
}
