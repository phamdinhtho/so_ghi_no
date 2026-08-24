import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt_direction.dart';
import '../../../core/theme/app_icons.dart';

/// Every warning raised on the way to saving one payment, in **one** step.
///
/// **Warnings, not blocks.** Overpaying is allowed (`BR-15`) and so is a payment
/// dated before the debt itself (`EC-04`) — both are usually a typo and
/// occasionally the truth, so this says what will happen and lets the user
/// through. The confirm button is therefore an ordinary action, **not** styled
/// destructive: nothing is being lost.
///
/// One dialog even when both rules fire, never two in a row: two consecutive
/// confirmations train the user to tap through, and the overpayment warning is
/// the one in this app that must never be tapped through (requirements Open
/// Question 4).
///
/// Deliberately **not** `debt_edit`'s `SaveWarningsDialog`, which it otherwise
/// mirrors: this one also renders the resulting **số còn lại** through
/// `MoneyText`, so the number the user is about to create carries its sign, its
/// direction word and its colour rather than being buried in a sentence. That
/// preview is the whole point of `AC-PAY-01-03` — `−200.000 đ`, not `0 đ`.
///
/// The sentences and [remainingAfter] are computed by the caller from
/// `DebtCalc`; nothing here does arithmetic and nothing here reads a provider
/// for data.
class PaymentWarningDialog extends StatelessWidget {
  const PaymentWarningDialog({
    super.key,
    required this.warnings,
    required this.remainingAfter,
    required this.direction,
  });

  /// At least one — the caller only opens this when a rule fired. Not asserted:
  /// an assert on `warnings.isNotEmpty` is not a potentially-constant
  /// expression, so it would cost this widget its `const` constructor.
  /// Already formatted. A list, so each rule being overridden
  /// stays separately readable.
  final List<String> warnings;

  /// What `DebtCalc.remainingAfter` says the balance becomes. **Negative when
  /// this payment overpays** — shown as-is (`BR-15`, REQ-6.1).
  final int remainingAfter;

  final DebtDirection direction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AlertDialog(
      title: const Text('Kiểm tra lại trước khi ghi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final warning in warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    AppIcons.warning,
                    size: 18,
                    // colors.overdue, not scheme.error: nothing here is
                    // invalid, and an error red would say the save is refused.
                    color: colors.overdue,
                    semanticLabel: 'Cảnh báo',
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(warning, style: context.text.bodyLarge)),
                ],
              ),
            ),
          const Divider(height: AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Còn lại sau khi ghi',
                  style: context.text.bodyMedium?.copyWith(
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: MoneyText(
                  amount: remainingAfter,
                  direction: direction,
                  size: MoneySize.large,
                  showLabel: true,
                  muted: remainingAfter <= 0,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // "Xem lại", not "Huỷ": backing out returns to the sheet with the amount
        // and the note still typed in it — nothing is thrown away either way.
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Xem lại'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Vẫn ghi'),
        ),
      ],
    );
  }
}

/// Shows [PaymentWarningDialog] and returns whether the user chose *Vẫn ghi*.
///
/// A dismissed dialog counts as *Xem lại* — the payment is not written on a
/// barrier tap.
Future<bool> showPaymentWarningDialog(
  BuildContext context, {
  required List<String> warnings,
  required int remainingAfter,
  required DebtDirection direction,
}) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder: (_) => PaymentWarningDialog(
      warnings: warnings,
      remainingAfter: remainingAfter,
      direction: direction,
    ),
  );
  return proceed ?? false;
}
