import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/context_ext.dart';

/// A screen's empty state.
///
/// Takes its copy from the caller because **this app has several genuinely
/// different empty states and they must not share wording**: "you have no debts
/// yet" (teach the first action), "this person has no debts" (offer to add one
/// for them), and "your filter matched nothing" (good news — offer to clear it).
/// Reusing the first-run copy for a filter result reads as data loss.
///
/// Empty is also not the same as loading. A spinner where the answer is "you owe
/// nothing" is a bug, not a slow query.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel và onAction phải đi cùng nhau.',
       );

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding
      (
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 56,
              color: context.colors.onSurfaceMuted,
              // Decorative: the title right below says the same thing, so
              // announcing the icon too would just repeat it.
              semanticLabel: null,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: context.text.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (onAction != null) ...[
              const SizedBox(height: AppSpacing.xl),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
