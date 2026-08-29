import 'package:flutter/material.dart';

import '../../data/models/debt_direction.dart';
import '../theme/app_spacing.dart';
import '../theme/context_ext.dart';

/// The status of one debt, as a tinted pill.
///
/// Takes already-computed values rather than a `Debt` plus every payment: the
/// caller has the payment list and [DebtCalc], this widget only renders. That
/// keeps the money rules in one place instead of leaking a second copy in here.
///
/// **One state only, and the order is `BR-38`:** đã tất toán → quá hạn → sắp
/// tới hạn → trả một phần → chưa trả.
///
/// Settled first, ahead of overdue. It looks like a detail and is not: a debt
/// that has been paid escapes every deadline warning even when it was paid late
/// (`BR-16`), so showing *quá hạn* on it would be a warning about nothing left
/// to do. The first version of this widget tested `isOverdue` first and only got
/// away with it because every caller passed a value that `DebtCalc` had already
/// guarded — a widget that depends on its callers being careful is a widget with
/// a latent bug in it.
class DebtStatusBadge extends StatelessWidget {
  const DebtStatusBadge({
    super.key,
    required this.status,
    this.isOverdue = false,
    this.daysOverdue = 0,
    this.isDueSoon = false,
    this.daysUntilDue,
  });

  final DebtStatus status;
  final bool isOverdue;

  /// Only rendered when [isOverdue]; 0 otherwise.
  final int daysOverdue;

  /// `BR-37` — inside the due-soon window, not yet overdue.
  final bool isDueSoon;

  /// Days left; `0` is **today**. Only rendered when [isDueSoon].
  final int? daysUntilDue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // `BR-38`, top to bottom. Settled before overdue — see the class doc.
    final (String label, Color color) = switch (this) {
      _ when status == DebtStatus.settled => ('đã tất toán', colors.settled),
      _ when isOverdue => (
        daysOverdue > 0 ? 'quá hạn $daysOverdue ngày' : 'quá hạn',
        colors.overdue,
      ),
      _ when isDueSoon => (
        // "đến hạn hôm nay" rather than "còn 0 ngày": zero days is arithmetic,
        // today is a fact the reader can act on.
        switch (daysUntilDue) {
          0 => 'đến hạn hôm nay',
          1 => 'còn 1 ngày',
          final days? => 'còn $days ngày',
          null => 'sắp tới hạn',
        },
        colors.dueSoon,
      ),
      _ when status == DebtStatus.partial => (
        'trả một phần',
        colors.receivable,
      ),
      _ => ('chưa trả', colors.onSurfaceMuted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        // Low-opacity tint of the same hue rather than a second palette entry,
        // so the badge tracks the semantic colour automatically in both themes.
        // The alpha is a token because it decides whether the label still clears
        // AA against its own background — see [AppSemanticColors.statusTintAlpha].
        color: color.withValues(alpha: colors.statusTintAlpha),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(color: color),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
