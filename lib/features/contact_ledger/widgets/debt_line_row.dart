import 'package:flutter/material.dart';

import '../../../core/widgets/app_card.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/debt_status_badge.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt_direction.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/date_format.dart';
import '../../../core/theme/app_icons.dart';

/// One debt in a contact's ledger: which way it goes, when it started, what is
/// still owed on it, and what state it is in.
///
/// Takes a [DebtLine] — the debt plus its already-computed [DebtFigures] — and
/// never the payment list. Hand this widget a `Debt` and every payment in the
/// app and its `build()` would have to call `DebtCalc` five times, which is one
/// review away from someone writing `principal - paid` right here instead.
class DebtLineRow extends StatelessWidget {
  const DebtLineRow({super.key, required this.line, required this.onTap});

  final DebtLine line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final debt = line.debt;
    final figures = line.figures;
    final isLend = debt.direction == DebtDirection.lend;
    final dueDate = debt.dueDate;
    final note = debt.note;
    // `status == settled` is the same condition as `remaining <= 0`; taken from
    // the record so this row never re-decides it.
    final isSettled = figures.status == DebtStatus.settled;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          // Encoding number one of four: the direction is in an icon, so it
          // survives both colour-blindness and a muted settled amount.
          Icon(
            isLend ? AppIcons.lend : AppIcons.borrow,
            color: isLend ? context.colors.receivable : context.colors.payable,
            semanticLabel: isLend ? 'phải thu' : 'phải trả',
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // `Wrap`, not `Row`, and the difference is a bug this shipped
                // with until store screenshots caught it.
                //
                // A `Row` of two unconstrained `Text`s has no give: at a real
                // ledger's widths — an 8-digit amount beside it, both dates
                // present — it overflowed and Flutter painted its yellow
                // "RIGHT OVERFLOWED BY" stripe across the row. Test data with
                // smaller numbers never reached that width, so nothing failed.
                //
                // Wrapping rather than ellipsising, on purpose: `hạn 05/0…` is
                // a truncated date, and a date the reader has to guess at is
                // the same class of harm as a truncated amount — the value is
                // gone, not shortened. Dropping "hạn …" onto a second line
                // costs a few pixels of height and keeps both dates whole.
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatDisplayDate(debt.date),
                      style: context.text.bodyMedium,
                    ),
                    // No due date means no deadline (`BR-11`), which is a
                    // valid and common state — so nothing is rendered, not
                    // an em dash standing in for a missing value.
                    if (dueDate != null)
                      Text(
                        'hạn ${formatDisplayDateShort(dueDate)}',
                        style: context.text.labelMedium?.copyWith(
                          color: context.colors.onSurfaceMuted,
                        ),
                      ),
                  ],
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
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  // Overdue already wins over "trả một phần" inside the
                  // badge (`BR-19`), so this row only has to pass the
                  // figures through rather than re-rank them.
                  child: DebtStatusBadge(
                    status: figures.status,
                    isOverdue: figures.isOverdue,
                    daysOverdue: figures.daysOverdue,
                    isDueSoon: figures.isDueSoon,
                    daysUntilDue: figures.daysUntilDue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // The direction is passed in both branches. `MoneyText` now
          // derives the sign from direction × amount, so an overpaid
          // receivable correctly renders `−200.000 đ` and is announced as
          // "phải trả": overpaying a debt owed to you means you owe them.
          // `muted` on a finished debt keeps it from reading as outstanding
          // while the leading icon still carries the direction.
          MoneyText(
            amount: figures.remaining,
            direction: debt.direction,
            size: MoneySize.medium,
            muted: isSettled,
          ),
          Icon(
            AppIcons.chevronRight,
            color: context.colors.onSurfaceMuted,
            semanticLabel: null,
          ),
        ],
      ),
    );
  }
}
