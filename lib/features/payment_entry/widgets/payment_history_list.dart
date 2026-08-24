import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/models/payment.dart';
import '../../../utils/date_format.dart';
import '../../contact_ledger/widgets/payment_row.dart';
import '../../../core/theme/app_icons.dart';

/// Every payment recorded against one debt, each with a delete action (REQ-11).
///
/// `AC-PAY-01-07` is only reachable if there is somewhere to tap, so this list
/// is the delete flow's entry point, not decoration.
///
/// **Reuses `PaymentRow`** from `contact_ledger` rather than re-rendering a
/// payment: that widget already settles the two things easy to get wrong — the
/// amount is neutral (a payment has no direction of its own, and `+300.000 đ`
/// under a `lend` debt would read as a *new* receivable) and its spoken label
/// says "đã trả" instead of "phải thu". A second row widget would be a second
/// place for both to drift. This one only adds the delete affordance beside it.
///
/// Order is whatever the caller passes, which is `date DESC, created_at DESC`
/// straight from `PaymentRepository.getAll` via `debtDetailProvider` — newest
/// first, because the newest payment is the one being checked (REQ-11). No
/// re-sorting here.
class PaymentHistoryList extends StatelessWidget {
  const PaymentHistoryList({
    super.key,
    required this.payments,
    required this.onDelete,
  });

  /// Already filtered to one debt.
  final List<Payment> payments;

  /// Fired with the row tapped. Confirmation and the write live at the call
  /// site — this widget owns no flow and reads no provider.
  final ValueChanged<Payment> onDelete;

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      // Its own wording (REQ-11.1). "Khoản nợ này không còn trong sổ" is a
      // different situation — data that is *gone*, not data not yet entered —
      // and sharing copy between the two would tell a user their debt had
      // vanished when in fact they simply have not paid anything yet.
      return const AppEmptyState(
        icon: AppIcons.payment,
        title: 'Chưa ghi lần trả nào',
        message:
            'Khoản này chưa được trả đồng nào. Ghi lần trả đầu tiên ở '
            'form phía trên.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(
            // An element count, not money.
            'Các lần trả đã ghi · ${payments.length} lần',
            style: context.text.titleMedium,
          ),
        ),
        for (final payment in payments)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(child: PaymentRow(payment: payment)),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  // The date is in the label, not just "Xoá": with several
                  // payments on one debt, a screen reader hearing "Xoá" four
                  // times cannot tell which row it is on. `tooltip` is what
                  // `IconButton` turns into its semantics label.
                  tooltip:
                      'Xoá lần trả ngày '
                      '${formatDisplayDate(payment.date)}',
                  // Decorative: the tooltip above already names the action.
                  icon: const Icon(AppIcons.delete, semanticLabel: null),
                  color: context.colors.onSurfaceMuted,
                  // Stated rather than inherited: the tap target must stay
                  // ≥48×48 even if a theme shrinks the icon (docs/widgets.md).
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTapTarget,
                    minHeight: AppSpacing.minTapTarget,
                  ),
                  onPressed: () => onDelete(payment),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
