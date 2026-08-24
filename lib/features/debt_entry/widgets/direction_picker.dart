import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/models/debt_direction.dart';
import '../../../core/theme/app_icons.dart';

/// Chọn chiều nợ — the first field of the form, and the one that must never be
/// pre-filled.
///
/// A [SegmentedButton] with `emptySelectionAllowed`, rather than `Radio` or
/// `ToggleButtons`, for one reason: it represents **"nothing chosen yet"**
/// natively, so there is no way to accidentally ship a default. A default here
/// is not a convenience — it inverts the sign of that person's whole balance
/// whenever the user doesn't notice it (`BR-03`, `EC-01`).
///
/// Three encodings of the direction, never colour alone (Rule 4): an icon, the
/// words *Tôi cho vay* / *Tôi đi vay*, and — once chosen — the app's own
/// vocabulary (*phải thu* / *phải trả*) on the helper line.
class DirectionPicker extends StatelessWidget {
  const DirectionPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  /// `null` means nothing has been chosen — the state the form opens in
  /// (REQ-1).
  final DebtDirection? value;

  /// Receives `null` when the user clears the selection again.
  final ValueChanged<DebtDirection?> onChanged;

  /// Set by the screen after a failed save attempt (REQ-4).
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final colors = context.colors;
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chiều nợ *',
          style: context.text.labelLarge?.copyWith(
            color: hasError ? scheme.error : colors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<DebtDirection>(
            // The whole point of this widget: no selection is a legal state.
            emptySelectionAllowed: true,
            selected: value == null ? const {} : {value!},
            // Without this, Material swaps the leading icon for a checkmark on
            // the selected segment — which removes exactly the icon that
            // encodes the direction (Rule 4).
            showSelectedIcon: false,
            style: hasError
                ? SegmentedButton.styleFrom(
                    // scheme.error, not colors.payable: the payable red means
                    // "I owe this much" and must not double as a form error, or
                    // an unfilled field reads as a debt (docs/widgets.md).
                    side: BorderSide(color: scheme.error),
                  )
                : null,
            onSelectionChanged: (selection) =>
                onChanged(selection.isEmpty ? null : selection.first),
            segments: const [
              ButtonSegment(
                value: DebtDirection.lend,
                icon: Icon(AppIcons.lend),
                label: Text('Tôi cho vay'),
              ),
              ButtonSegment(
                value: DebtDirection.borrow,
                icon: Icon(AppIcons.borrow),
                label: Text('Tôi đi vay'),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              children: [
                Icon(AppIcons.error, size: 16, color: scheme.error),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    errorText!,
                    style: context.text.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (value != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              value == DebtDirection.lend
                  ? 'Họ nợ mình — phải thu'
                  : 'Mình nợ họ — phải trả',
              style: context.text.bodySmall?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ),
      ],
    );
  }
}
