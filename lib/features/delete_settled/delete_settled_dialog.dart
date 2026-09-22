import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/debt_direction.dart';
import '../../utils/debt_calc.dart' show Van;
import 'delete_settled_plan.dart';

/// What the user chose at the bulk-delete gate (`BF-DEBT-05`).
enum DeleteSettledChoice {
  /// `AF-04` — nothing is deleted; the ticks stay.
  cancel,

  /// `AF-02` — export the book, then come back to this same confirmation.
  exportFirst,

  /// Delete the planned debts and their payments.
  deleteDebts,

  /// `AF-03` — delete the contact, and with them every debt and payment.
  deleteDebtsAndContact,
}

/// Confirms deleting several settled debts, stating **what and how much** will
/// be lost (`BR-50`, Rule 10).
///
/// Every figure comes from a [DeleteSettledPlan] computed just before this was
/// shown — this widget adds nothing up (`Rule 2`).
///
/// The principal lines are **history**, not balances: these debts have nothing
/// left to collect or pay. So they are drawn `muted`, with the direction in
/// words beside the signed amount — and never with the *phải thu / phải trả*
/// label, which would claim money is still owed.
class DeleteSettledDialog extends StatefulWidget {
  const DeleteSettledDialog({
    super.key,
    required this.plan,
    required this.contactName,
    this.interestPaid,
  });

  final DeleteSettledPlan plan;
  final String contactName;

  /// Interest already paid on these debts, per direction (`BF-DEBT-04`
  /// `REQ-11.3`) — `null` when none of them has interest, and then the dialog is
  /// exactly what it was. It is history that is about to be lost, so it is named
  /// next to the principal it belongs to.
  final ({Van lend, Van borrow})? interestPaid;

  @override
  State<DeleteSettledDialog> createState() => _DeleteSettledDialogState();
}

class _DeleteSettledDialogState extends State<DeleteSettledDialog> {
  /// `AF-03`. Off by default — the app never removes a person on its own
  /// (`BR-08`); the user is asked, not decided for.
  bool _alsoContact = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final name = widget.contactName;
    final count = plan.debtIds.length;
    final colors = context.colors;
    final muted = context.text.bodyMedium?.copyWith(
      color: colors.onSurfaceMuted,
    );
    final withContact = plan.wholeContact && _alsoContact;

    return AlertDialog(
      title: Text(
        withContact
            ? 'Xoá $name và $count khoản?'
            : 'Xoá $count khoản đã tất toán?',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Never "0 lần trả": a finished debt has principal > 0 and
            // remaining == 0, so it always carries at least one payment.
            Text(
              'Kèm theo ${plan.paymentCount} lần trả đã ghi.',
              style: context.text.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            // Only the sides that have something in them, and never one line
            // for both: "1.400.000" or "600.000" would describe neither side
            // (`BR-21`, `AC-DEBT-05-05`).
            if (plan.lendPrincipal > 0)
              _PrincipalLine(
                label: 'Gốc $name vay của bạn',
                amount: plan.lendPrincipal,
                direction: DebtDirection.lend,
              ),
            if (widget.interestPaid case final paid?)
              if (paid.lend.units > 0)
                _InterestLine(
                  label: 'Trong đó lãi $name đã trả',
                  amount: paid.lend,
                  direction: DebtDirection.lend,
                ),
            if (plan.lendPrincipal > 0 && plan.borrowPrincipal > 0)
              const SizedBox(height: AppSpacing.sm),
            if (plan.borrowPrincipal > 0)
              _PrincipalLine(
                label: 'Gốc bạn vay của $name',
                amount: plan.borrowPrincipal,
                direction: DebtDirection.borrow,
              ),
            if (widget.interestPaid case final paid?)
              if (paid.borrow.units > 0)
                _InterestLine(
                  label: 'Trong đó lãi bạn đã trả $name',
                  amount: paid.borrow,
                  direction: DebtDirection.borrow,
                ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Các khoản này đã trả xong nên không tổng nào trong sổ thay đổi '
              '— chỉ mất lịch sử.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Không hoàn tác được.',
              style: muted?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (plan.wholeContact) ...[
              const SizedBox(height: AppSpacing.sm),
              CheckboxListTile(
                value: _alsoContact,
                onChanged: (value) =>
                    setState(() => _alsoContact = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text('Xoá luôn $name khỏi sổ'),
                subtitle: Text('Sau khi xoá, $name không còn khoản nào.'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () =>
              Navigator.of(context).pop(DeleteSettledChoice.exportFirst),
          icon: const Icon(AppIcons.exportFile),
          label: const Text('Xuất sổ trước'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(DeleteSettledChoice.cancel),
          child: const Text('Huỷ'),
        ),
        // `scheme.error`, not `colors.payable` — the payable red is a data
        // colour. The danger red is spent only here, at the commitment point.
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.scheme.error,
            foregroundColor: context.scheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(
            withContact
                ? DeleteSettledChoice.deleteDebtsAndContact
                : DeleteSettledChoice.deleteDebts,
          ),
          child: const Text('Xoá'),
        ),
      ],
    );
  }
}

/// One side of the history being deleted: who borrowed from whom, and how much.
class _PrincipalLine extends StatelessWidget {
  const _PrincipalLine({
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
        // `direction` + `muted`: the sign carries the direction, the words to
        // the left say it again (Rule 4), and the grey says "history". No
        // `showLabel` — *phải thu / phải trả* would be false for a finished debt.
        Flexible(
          child: MoneyText(amount: amount, direction: direction, muted: true),
        ),
      ],
    );
  }
}

/// The interest part of one side of the history being deleted — muted, like the
/// principal above it: paid history, never a balance. Exact to 4 decimals (`BR-54`).
class _InterestLine extends StatelessWidget {
  const _InterestLine({
    required this.label,
    required this.amount,
    required this.direction,
  });

  final String label;
  final Van amount;
  final DebtDirection direction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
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
          Flexible(
            child: MoneyText.van(
              van: amount,
              direction: direction,
              muted: true,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows [DeleteSettledDialog]. `null` — dismissed by tapping outside or back —
/// means nothing is deleted.
Future<DeleteSettledChoice?> showDeleteSettledDialog(
  BuildContext context, {
  required DeleteSettledPlan plan,
  required String contactName,
  ({Van lend, Van borrow})? interestPaid,
}) {
  return showDialog<DeleteSettledChoice>(
    context: context,
    builder: (_) => DeleteSettledDialog(
      plan: plan,
      contactName: contactName,
      interestPaid: interestPaid,
    ),
  );
}
