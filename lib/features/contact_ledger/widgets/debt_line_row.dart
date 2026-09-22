import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_card.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/debt_status_badge.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/debt_direction.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/date_format.dart';
import '../../../utils/number_format.dart';
import '../../../core/theme/app_icons.dart';

/// One debt in a contact's ledger: which way it goes, when it started, what is
/// still owed on it, and what state it is in.
///
/// Takes a [DebtLine] — the debt plus its already-computed [DebtFigures] — and
/// never the payment list. Hand this widget a `Debt` and every payment in the
/// app and its `build()` would have to call `DebtCalc` five times, which is one
/// review away from someone writing `principal - paid` right here instead.
class DebtLineRow extends ConsumerWidget {
  const DebtLineRow({
    super.key,
    required this.line,
    required this.onTap,
    this.showCheckbox = false,
    this.isChecked = false,
    this.onCheck,
  });

  final DebtLine line;

  /// Opens the debt normally; in settle mode the screen passes a callback that
  /// ticks the row instead. A row that navigated away mid-selection would lose
  /// every tick made so far.
  final VoidCallback onTap;

  /// Show the settle-mode checkbox (`BF-PAY-02`, REQ-1).
  ///
  /// The caller passes `false` for a settled debt, so a finished debt has no
  /// checkbox to tick (`REQ-6`, `AC-PAY-02-03`). No placeholder is drawn in its
  /// place: the ledger lists outstanding and settled debts in two separate
  /// sections, so the two kinds of row never sit next to each other and there is
  /// no column to keep aligned.
  final bool showCheckbox;

  final bool isChecked;

  /// Null when [showCheckbox] is false.
  final ValueChanged<bool?>? onCheck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debt = line.debt;
    final figures = line.figures;
    final isLend = debt.direction == DebtDirection.lend;
    final dueDate = debt.dueDate;
    final note = debt.note;
    // `status == settled` is the same condition as `remaining <= 0`; taken from
    // the record so this row never re-decides it.
    final isSettled = figures.status == DebtStatus.settled;
    // A debt with interest shows gốc and lãi as two figures, never one merged
    // total (`BR-57`, `REQ-10.1`). Read only when there is interest, so a debt
    // without it never touches the provider — or `Van`.
    final interest = debt.interest == null
        ? null
        : ref.watch(interestBalanceProvider(debt.id));
    final symbol = ref.watch(currencySymbolProvider);
    final decimals = ref.watch(showInterestDecimalsProvider);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          // Before the direction icon, so the tick column is the first thing
          // the eye lands on while picking — and so the icon keeps its place
          // relative to the text when the mode turns off.
          if (showCheckbox) ...[
            Checkbox(value: isChecked, onChanged: onCheck),
            const SizedBox(width: AppSpacing.xs),
          ],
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
                if (interest != null && !isSettled)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Wrap(
                      spacing: AppSpacing.md,
                      children: [
                        Text(
                          // U+00A0 between label and figure: they wrap together or
                          // not at all, so "gốc" is never left alone on a line.
                          'gốc ${formatVanShown(interest.principal, decimals: decimals, currencySymbol: symbol)}',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceMuted,
                          ),
                        ),
                        Text(
                          'lãi ${formatVanShown(interest.interest, decimals: decimals, currencySymbol: symbol)}',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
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
