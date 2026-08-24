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
/// **Overdue wins.** A partially-paid debt that is past its due date shows
/// *quá hạn*, not *trả một phần* — that's the state the user has to act on
/// (`BR-19`).
class DebtStatusBadge extends StatelessWidget {
  const DebtStatusBadge({
    super.key,
    required this.status,
    this.isOverdue = false,
    this.daysOverdue = 0,
  });

  final DebtStatus status;
  final bool isOverdue;

  /// Only rendered when [isOverdue]; 0 otherwise.
  final int daysOverdue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (String label, Color color) = switch (this) {
      _ when isOverdue => (
        daysOverdue > 0 ? 'quá hạn $daysOverdue ngày' : 'quá hạn',
        colors.overdue,
      ),
      _ when status == DebtStatus.settled => ('đã tất toán', colors.settled),
      _ when status == DebtStatus.partial => (
        'trả một phần',
        colors.receivable,
      ),
      _ => ('chưa trả', colors.onSurfaceMuted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        // Low-opacity tint of the same hue rather than a second palette entry,
        // so the badge tracks the semantic colour automatically in both themes.
        color: color.withValues(alpha: context.isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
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
