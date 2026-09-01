import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/debt_direction.dart';
import '../../utils/date_format.dart';

/// Confirms settling several debts at once (`BF-PAY-02`, REQ-3).
///
/// **Two figures, not one net.** The footer bar the user just tapped shows a
/// single signed total, which is right for a running indicator but wrong for the
/// moment of commitment: selecting a 300k *phải thu* and a 300k *phải trả* nets
/// to `0 đ`, and "Tất toán 2 khoản, tổng 0 đ?" describes nothing the user is
/// about to do. A netted zero can hide two live debts (`BR-21`), so this dialog
/// breaks the selection back into what comes **in** and what goes **out**, the
/// same way the contact header does.
///
/// It is not a destructive dialog — it writes payments, it deletes nothing — so
/// the confirm button is the ordinary indigo `FilledButton`, never
/// `scheme.error`. But it still names **what and how much** (`Rule 10`): there
/// is no group undo, and unwinding a mistake means deleting each payment by
/// hand, which is the sentence at the bottom.
///
/// Does no arithmetic. [receivable] and [payable] arrive from
/// `DebtCalc.totalReceivable` / `DebtCalc.totalPayable` over the selected debts
/// — `utils/debt_calc.dart` is the only place that adds money up (`Rule 2`).
class SettleConfirmDialog extends StatelessWidget {
  const SettleConfirmDialog({
    super.key,
    required this.debtCount,
    required this.receivable,
    required this.payable,
    required this.paymentDate,
  });

  /// How many debts are about to receive a payment. One payment each, never one
  /// payment spread across debts (`AC-PAY-02-04`).
  final int debtCount;

  /// Sum of the selected `lend` remainings, in đồng, from
  /// `DebtCalc.totalReceivable`. Zero when nothing receivable is selected.
  final int receivable;

  /// Sum of the selected `borrow` remainings, in đồng, from
  /// `DebtCalc.totalPayable`. Zero when nothing payable is selected.
  final int payable;

  /// The date every payment will carry, as `yyyy-MM-dd` (`Rule 12`). Today, and
  /// not editable here — a different date means one payment at a time through
  /// `BF-PAY-01`.
  final String paymentDate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasReceivable = receivable > 0;
    final hasPayable = payable > 0;

    return AlertDialog(
      title: Text('Tất toán $debtCount khoản?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Only the sides that actually have something in them. A "Trả đi
          // 0 đ" line in a confirmation reads as a bug and teaches the user to
          // skim the dialog — same reason `DeleteDebtDialog` never prints
          // "0 lần trả".
          if (hasReceivable)
            _SettleFigure(
              label: 'Thu về',
              amount: receivable,
              direction: DebtDirection.lend,
            ),
          if (hasReceivable && hasPayable)
            const SizedBox(height: AppSpacing.sm),
          if (hasPayable)
            _SettleFigure(
              label: 'Trả đi',
              amount: payable,
              direction: DebtDirection.borrow,
            ),
          const Divider(height: AppSpacing.xl),
          Text(
            'Mỗi khoản được ghi một lần trả bằng đúng số còn lại, ngày '
            '${formatDisplayDate(paymentDate)}.',
            style: context.text.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Không hoàn tác được cả nhóm — muốn bỏ thì phải xoá từng lần trả.',
            style: context.text.bodyMedium?.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Huỷ'),
        ),
        // Ordinary action colour: this creates data. Spending the danger red
        // here would leave nothing louder for the dialogs that destroy.
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Tất toán'),
        ),
      ],
    );
  }
}

/// One side of the selection: a word, and the amount with its direction.
class _SettleFigure extends StatelessWidget {
  const _SettleFigure({
    required this.label,
    required this.amount,
    required this.direction,
  });

  final String label;
  final int amount;
  final DebtDirection direction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            label,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // `direction`, not `signed`: each line is one side of the selection, so
        // a direction genuinely describes it — and `MoneyText` then carries the
        // sign, the colour and the *phải thu* / *phải trả* word together
        // (`Rule 4`).
        Flexible(
          child: MoneyText(
            amount: amount,
            direction: direction,
            size: MoneySize.large,
            showLabel: true,
          ),
        ),
      ],
    );
  }
}

/// Shows [SettleConfirmDialog] and returns whether the user confirmed.
///
/// A dismissed dialog (`null`) is a "no": no payment is written unless the user
/// taps *Tất toán* (REQ-4, `AC-PAY-02-07`).
Future<bool> showSettleConfirmDialog(
  BuildContext context, {
  required int debtCount,
  required int receivable,
  required int payable,
  required String paymentDate,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => SettleConfirmDialog(
      debtCount: debtCount,
      receivable: receivable,
      payable: payable,
      paymentDate: paymentDate,
    ),
  );
  return confirmed ?? false;
}
