import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../utils/number_format.dart';

/// Confirms deleting a contact, stating **what and how much** will be destroyed.
///
/// Deleting a contact cascades to their debts and every payment against them,
/// with no undo and no copy anywhere (`BR-09`, `BR-23`). So a bare "Bạn có chắc
/// không?" is a defect here — the user has to be able to see what they are about
/// to lose.
///
/// Takes already-computed figures rather than a contact plus every debt and
/// payment: widgets in this project don't do money arithmetic, so the caller
/// computes with `DebtCalc` and passes the results in.
class DeleteContactDialog extends StatelessWidget {
  const DeleteContactDialog({
    super.key,
    required this.contactName,
    required this.debtCount,
    required this.receivable,
    required this.payable,
  });

  final String contactName;

  /// **Every** debt of this contact, settled ones included — they are all being
  /// destroyed, and a settled debt is still the user's evidence that it was
  /// paid.
  final int debtCount;

  /// Outstanding amount this contact still owes the user. Đồng.
  final int receivable;

  /// Outstanding amount the user still owes this contact. Đồng.
  final int payable;

  static Future<bool> show(
    BuildContext context, {
    required String contactName,
    required int debtCount,
    required int receivable,
    required int payable,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteContactDialog(
        contactName: contactName,
        debtCount: debtCount,
        receivable: receivable,
        payable: payable,
      ),
    );
    return confirmed ?? false;
  }

  bool get _bothDirections => receivable > 0 && payable > 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AlertDialog(
      title: Text(
        debtCount == 0
            ? 'Xoá $contactName?'
            : 'Xoá $contactName và $debtCount khoản nợ?',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (debtCount == 0)
            const Text('Đối tác này chưa có khoản nợ nào.')
          else ...[
            // Both figures, separately. A netted balance of zero can be hiding
            // two live 5-million debts, so netting here would tell the user they
            // are losing nothing (BR-21, AC-CT-01-05).
            if (receivable > 0)
              _AmountLine(
                label: '$contactName đang nợ bạn',
                amount: receivable,
                color: colors.receivable,
              ),
            if (payable > 0)
              _AmountLine(
                label: 'Bạn đang nợ $contactName',
                amount: payable,
                color: colors.payable,
              ),
            if (_bothDirections) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Cả hai khoản đều đang còn — số dư bù trừ không có nghĩa là '
                'không mất gì.',
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ],
            if (receivable == 0 && payable == 0) ...[
              Text(
                '$debtCount khoản nợ đã tất toán sẽ mất theo — đó là lịch sử '
                'chứng minh đã trả xong.',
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
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          // scheme.error, not colors.payable: the payable red is a *data*
          // colour meaning "I owe this", and reusing it for a destructive
          // action dilutes what it means.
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

class _AmountLine extends StatelessWidget {
  const _AmountLine({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          text: '$label ',
          style: context.text.bodyLarge,
          children: [
            TextSpan(
              text: formatMoney(amount),
              style: context.text.bodyLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
