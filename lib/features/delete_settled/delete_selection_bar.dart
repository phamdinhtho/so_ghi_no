import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';

/// Footer bar while picking settled debts to delete (`BF-DEBT-05`): how many are
/// ticked, a select-all toggle, and the button that opens the confirmation.
///
/// Shows **no money**. It is an indicator of what is ticked; what and how much
/// will be lost is the confirmation's job, where the user actually commits
/// (`BR-50`). Putting a total here as well would be a second place for that
/// number to be shown, and to drift.
///
/// Same shape as `SettleSelectionBar` — hairline top edge, no shadow — but its
/// own widget: the two bars say different things, and one widget serving both
/// would be a pile of flags.
class DeleteSelectionBar extends StatelessWidget {
  const DeleteSelectionBar({
    super.key,
    required this.selectedCount,
    required this.allSelected,
    required this.onToggleAll,
    required this.onDelete,
  });

  /// How many settled debts are ticked right now.
  final int selectedCount;

  /// Every settled debt of this contact is ticked — flips the toggle's label.
  final bool allSelected;

  final VoidCallback onToggleAll;

  /// Opens the confirmation. Never deletes anything itself.
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final enabled = selectedCount > 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.scheme.surface,
        // A hairline, not a shadow: in dark mode a shadow over a near-black
        // background separates nothing.
        border: Border(top: BorderSide(color: context.colors.outlineSubtle)),
      ),
      child: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.screenH),
        child: Row(
          children: [
            Expanded(
              child: Text(
                enabled
                    ? 'Đang chọn $selectedCount khoản'
                    : 'Chưa chọn khoản nào',
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurfaceMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: onToggleAll,
              child: Text(allSelected ? 'Bỏ chọn tất cả' : 'Chọn tất cả'),
            ),
            const SizedBox(width: AppSpacing.sm),
            // `scheme.error`, not `colors.payable`: the payable red is a *data*
            // colour meaning "I owe this". Disabled at zero rather than opening
            // a confirmation for nothing (REQ-3.2, `AC-DEBT-05-18`).
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.scheme.error,
                foregroundColor: context.scheme.onError,
              ),
              onPressed: enabled ? onDelete : null,
              child: const Text('Xoá'),
            ),
          ],
        ),
      ),
    );
  }
}
