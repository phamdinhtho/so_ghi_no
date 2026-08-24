import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt_direction.dart';
import '../../../data/models/payment.dart';
import '../../../utils/date_format.dart';
import '../../../core/theme/app_icons.dart';

/// Confirms deleting one payment, stating **what and how much** changes.
///
/// Deleting a payment moves money: the debt's remaining balance goes back up and
/// its status is recomputed from scratch (`BR-17`, `BR-18`). There is no undo and
/// no copy anywhere, so this sentence is the only protection the user gets — and
/// "Bạn có chắc không?" is a defect in this dialog, not a copy preference
/// (Rule 10). Same standard as `DeleteDebtDialog`.
///
/// Four facts, and the last two only when they apply:
///
/// 1. the amount and date of the payment being removed;
/// 2. what **số còn lại** becomes;
/// 3. that the debt goes from `đã tất toán` back to owing (REQ-12.1);
/// 4. that it therefore **reappears in the overdue list** (`EC-07`) — the one
///    consequence nobody predicts, because the overdue list is a different
///    screen from the one they are standing on.
///
/// Every figure arrives already computed. The caller gets them by filtering this
/// payment out of the list and calling `DebtCalc.remaining` / `status` /
/// `isOverdue` — list filtering, not money arithmetic, which is why it is
/// allowed at the call site. Nothing in this `build()` adds or subtracts.
class DeletePaymentDialog extends StatelessWidget {
  const DeletePaymentDialog({
    super.key,
    required this.payment,
    required this.direction,
    required this.remainingAfter,
    required this.backToOwing,
    required this.backToOverdue,
  });

  /// The row about to be destroyed. Its own amount is rendered neutral — a
  /// payment has no direction of its own, it inherits the parent debt's.
  final Payment payment;

  /// The parent debt's direction, for the resulting balance only.
  final DebtDirection direction;

  /// `DebtCalc.remaining` over the list **without** [payment]. Stays negative if
  /// the debt is still overpaid even after this deletion (`BR-15`).
  final int remainingAfter;

  /// True when the debt goes from `đã tất toán` back to `chưa trả`/`trả một
  /// phần`.
  final bool backToOwing;

  /// True when `DebtCalc.isOverdue` over the list without [payment] is true.
  final bool backToOverdue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final note = payment.note;

    return AlertDialog(
      title: const Text('Xoá lần trả này?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fact 1 — which payment. The amount is how the user tells one row
          // from another, so it is never left out of the sentence.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Lần trả ', style: context.text.bodyLarge),
              MoneyText(amount: payment.amount, muted: true),
              Text(
                ' ngày ${formatDisplayDate(payment.date)}.',
                style: context.text.bodyLarge,
              ),
            ],
          ),
          if (note != null && note.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              note,
              style: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          // Fact 2 — the number that changes, with its sign, its direction word
          // and its colour. Still negative if the debt stays overpaid.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Còn lại sẽ thành',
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
          // Fact 3.
          if (backToOwing) ...[
            const SizedBox(height: AppSpacing.md),
            const _Consequence(
              text:
                  'Khoản nợ quay từ đã tất toán về còn nợ, và tính lại vào '
                  'tổng của sổ.',
            ),
          ],
          // Fact 4 — the surprise. It lives on another screen, so it has to be
          // said here or it is not said at all (`EC-07`).
          if (backToOverdue) ...[
            const SizedBox(height: AppSpacing.sm),
            const _Consequence(
              text: 'Khoản nợ sẽ xuất hiện lại trong danh sách quá hạn.',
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
          child: const Text('Xoá lần trả'),
        ),
      ],
    );
  }
}

/// One consequence line: warning-coloured icon plus words.
///
/// `colors.overdue`, not `scheme.error` — the debt going back to owing is a
/// correct outcome the user asked for, not a failure.
class _Consequence extends StatelessWidget {
  const _Consequence({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          AppIcons.warning,
          size: 18,
          color: context.colors.overdue,
          semanticLabel: 'Cảnh báo',
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: context.text.bodyLarge)),
      ],
    );
  }
}

/// Shows [DeletePaymentDialog] and returns whether the user confirmed.
///
/// A dismissed dialog (`null`) is a "no" — a balance only changes on an explicit
/// tap.
Future<bool> showDeletePaymentDialog(
  BuildContext context, {
  required Payment payment,
  required DebtDirection direction,
  required int remainingAfter,
  required bool backToOwing,
  required bool backToOverdue,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => DeletePaymentDialog(
      payment: payment,
      direction: direction,
      remainingAfter: remainingAfter,
      backToOwing: backToOwing,
      backToOverdue: backToOverdue,
    ),
  );
  return confirmed ?? false;
}
