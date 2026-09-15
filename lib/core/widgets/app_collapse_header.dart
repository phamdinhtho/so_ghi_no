import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/context_ext.dart';

/// The one counted row that folds finished things out of sight —
/// "Đã sạch nợ · 3 người" in Sổ nợ, "Đã tất toán · 8 khoản" in a contact's
/// ledger (`BF-OVW-05`, `BR-47`).
///
/// **The count is the point.** A list that silently drops rows looks exactly
/// like a book that lost data (`BR-35`); a row that says how many are folded
/// away turns "missing" into "tidied". So this never renders without a label,
/// and the caller always builds that label with the live number in it.
///
/// Holds no state and counts nothing: the screen owns whether it is open (a
/// provider in Sổ nợ, widget state in a ledger) and passes the finished sentence
/// in. Two screens deciding what "done" means differently is exactly the bug the
/// shared `DebtCalc.isDone` exists to prevent, and a widget that counted for
/// itself would be a third place to decide it.
class AppCollapseHeader extends StatelessWidget {
  const AppCollapseHeader({
    super.key,
    required this.label,
    required this.expanded,
    required this.onToggle,
  });

  /// The whole sentence, count included — e.g. `'Đã sạch nợ · 3 người'`.
  final String label;

  final bool expanded;

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceMuted;

    // The whole row is the target, not just the chevron — "mở được bằng một
    // chạm" (`REQ-4`) should not require aiming at a 20px glyph.
    return Semantics(
      button: true,
      expanded: expanded,
      label: label,
      // `excludeSemantics` drops the InkWell's own tap action along with its
      // text, so the action has to be re-declared here — otherwise TalkBack reads
      // "button, collapsed" and a double-tap does nothing.
      onTap: onToggle,
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  expanded ? AppIcons.dropdown : AppIcons.chevronRight,
                  size: 18,
                  color: muted,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    style: context.text.labelMedium?.copyWith(color: muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
