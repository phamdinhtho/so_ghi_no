import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/app_providers.dart';

/// AppBar actions for "select debts to settle at once" (`BF-PAY-02`).
///
/// Two states, driven by [settleSelectionModeProvider]:
/// - Idle: a single "Chọn để tất toán" text button.
/// - Selecting: a "Xong" text button (exits selection) and a "Tất toán" action
///   button that is enabled only when at least one debt is selected.
///
/// The "Tất toán" button is `FilledButton` (not `TextButton`) so it reads as the
/// primary action of the mode, not a secondary link. It is **not** styled with
/// `scheme.error` — this creates payments, it does not destroy data, so an error
/// red would wrongly signal danger (`Rule 10`).
class SettleBar extends ConsumerWidget {
  const SettleBar({
    super.key,
    required this.selectedCount,
    required this.onToggleMode,
    required this.onSettle,
  });

  /// How many debts are currently checked. Drives whether "Tất toán" is enabled.
  final int selectedCount;

  /// Called when the user taps "Chọn để tất toán" (enters mode) or "Xong"
  /// (exits mode).
  final VoidCallback onToggleMode;

  /// Called when the user taps "Tất toán" with at least one debt selected.
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selecting = ref.watch(settleSelectionModeProvider);

    if (!selecting) {
      return TextButton.icon(
        onPressed: onToggleMode,
        icon: const Icon(AppIcons.selectMultiple),
        label: const Text('Chọn để tất toán'),
      );
    }

    // Selecting mode — two actions.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(onPressed: onToggleMode, child: const Text('Xong')),
        const SizedBox(width: AppSpacing.sm),
        FilledButton(
          onPressed: selectedCount > 0 ? onSettle : null,
          child: Text('Tất toán $selectedCount'),
        ),
      ],
    );
  }
}
