import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt.dart';
import '../../../utils/number_format.dart';

/// Confirms deleting one debt, stating **what and how much** goes with it.
///
/// Deleting a debt cascades to every payment recorded against it, with no undo
/// and no copy anywhere. The payment count is the number that matters most here:
/// users do not remember how many times they logged a repayment, and that log is
/// the largest piece of work they are about to destroy (`EC-05`, REQ-6,
/// Rule 10). A bare "Bạn có chắc không?" is a defect in this dialog, not a copy
/// preference — same standard as `DeleteContactDialog`.
///
/// Takes already-computed figures. The count comes from filtering the payment
/// list and [paidTotal] from `DebtCalc.paid` — this widget does no arithmetic on
/// money and reads no provider for data (Rule 2, `docs/widgets.md`).
class DeleteDebtDialog extends StatelessWidget {
  const DeleteDebtDialog({
    super.key,
    required this.debt,
    required this.contactName,
    required this.paymentCount,
    required this.paidTotal,
    this.thenReenter = false,
  });

  final Debt debt;
  final String contactName;

  /// How many `Payment` rows belong to this debt. An element count, not money.
  final int paymentCount;

  /// Sum of those payments, in đồng, from `DebtCalc.paid`.
  final int paidTotal;

  /// True when this confirmation is the first half of `AF-02` — delete, then
  /// re-enter the debt the right way round (REQ-1.2). The user has to know the
  /// payments die on the way, because "sửa chiều nợ" does not sound destructive.
  final bool thenReenter;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasPayments = paymentCount > 0;

    return AlertDialog(
      title: Text(
        // Never "0 lần trả" — a count of nothing in a warning reads as a bug and
        // teaches the user to skim the dialog (REQ-6.1).
        hasPayments
            ? 'Xoá khoản nợ và $paymentCount lần trả?'
            : 'Xoá khoản nợ này?',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The principal with its direction, through MoneyText — the amount is
          // the only way the user can tell which debt this dialog is about.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Gốc ', style: context.text.bodyLarge),
              MoneyText(amount: debt.principal, direction: debt.direction),
              Text(' của $contactName.', style: context.text.bodyLarge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (hasPayments)
            Text(
              '$paymentCount lần trả đã ghi sẽ mất theo — tổng '
              '${formatMoney(paidTotal)}.',
              style: context.text.bodyLarge,
            )
          else
            Text(
              'Khoản này chưa có lần trả nào.',
              style: context.text.bodyLarge,
            ),
          if (thenReenter) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Sau khi xoá, form ghi khoản nợ mới sẽ mở để bạn ghi lại đúng '
              'chiều.',
              style: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Không thể hoàn tác.',
            style: context.text.bodyMedium?.copyWith(
              color: colors.onSurfaceMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          // scheme.error, not colors.payable: the payable red means "I owe this
          // much" and must not double as a danger colour (docs/widgets.md).
          style: FilledButton.styleFrom(
            backgroundColor: context.scheme.error,
            foregroundColor: context.scheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Xoá'),
        ),
      ],
    );
  }
}

/// Shows [DeleteDebtDialog] and returns whether the user confirmed.
///
/// A dismissed dialog (`null`) is a "no" — the destructive path only runs on an
/// explicit tap.
Future<bool> showDeleteDebtDialog(
  BuildContext context, {
  required Debt debt,
  required String contactName,
  required int paymentCount,
  required int paidTotal,
  bool thenReenter = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => DeleteDebtDialog(
      debt: debt,
      contactName: contactName,
      paymentCount: paymentCount,
      paidTotal: paidTotal,
      thenReenter: thenReenter,
    ),
  );
  return confirmed ?? false;
}
