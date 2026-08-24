import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/theme/app_icons.dart';

/// One box for every warning raised on the way to saving an edit.
///
/// **Warnings, not blocks** (REQ-4, REQ-7). Lowering the principal below what
/// has already been paid and back-dating a debt past its own payments are both
/// legal edits — they are just usually a sign the user meant to edit a
/// *payment*. So this says what will happen and lets them through.
///
/// One dialog even when both rules fire, never two in a row (REQ-7.1). Two
/// consecutive confirmations train the user to tap through without reading,
/// which is how the one that mattered gets dismissed.
///
/// The sentences are built by the screen from `DebtCalc` + `formatMoney`; this
/// widget only lays them out. No arithmetic and no provider here.
class SaveWarningsDialog extends StatelessWidget {
  const SaveWarningsDialog({super.key, required this.warnings});

  /// At least one, already formatted. Rendered as a list, so each rule the user
  /// is overriding stays separately readable.
  final List<String> warnings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AlertDialog(
      title: const Text('Kiểm tra lại trước khi lưu'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final warning in warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    AppIcons.warning,
                    size: 18,
                    // colors.overdue, not scheme.error: nothing here is
                    // invalid, and an error red would say the save is refused.
                    color: colors.overdue,
                    semanticLabel: 'Cảnh báo',
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(warning, style: context.text.bodyLarge)),
                ],
              ),
            ),
        ],
      ),
      actions: [
        // "Xem lại", not "Huỷ": backing out returns to the form with everything
        // still typed in it — nothing is thrown away either way (REQ-10).
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Xem lại'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Vẫn lưu'),
        ),
      ],
    );
  }
}

/// Shows [SaveWarningsDialog] and returns whether the user chose *Vẫn lưu*.
///
/// A dismissed dialog counts as *Xem lại* — the edit is not written on a
/// barrier tap.
Future<bool> showSaveWarningsDialog(
  BuildContext context, {
  required List<String> warnings,
}) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder: (_) => SaveWarningsDialog(warnings: warnings),
  );
  return proceed ?? false;
}
