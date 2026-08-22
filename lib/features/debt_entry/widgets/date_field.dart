import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../utils/date_format.dart';

/// One tappable date field, used for **both** dates on the form.
///
/// The two differ only in their parameters, and that is the point: a separate
/// widget per date is two places to fix the next time a date rule changes, and
/// the rules here (`yyyy-MM-dd` in, `dd/MM/yyyy` out, no third representation —
/// Rule 12) are identical for both.
///
/// | | Ngày phát sinh | Hạn trả |
/// |---|---|---|
/// | starts as | today (REQ-7) | `null` (`BR-11`, REQ-8) |
/// | [clearable] | `false` — required (`BR-12`) | `true` (REQ-8.1) |
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    required this.initialPickerDate,
    this.emptyLabel,
    this.clearable = false,
    this.warningText,
  }) : assert(
         clearable || emptyLabel == null,
         'emptyLabel chỉ có nghĩa với field xoá được về null.',
       );

  final String label;

  /// `yyyy-MM-dd`, or `null` for a cleared optional date.
  final String? value;

  /// Receives `null` only when [clearable] and the user clears the field.
  final ValueChanged<String?> onChanged;

  final DateTime firstDate;
  final DateTime lastDate;

  /// Where the picker opens when [value] is `null` — `yyyy-MM-dd`. For the due
  /// date that is the debt's date, so the user starts next to the day they care
  /// about instead of at today.
  final String initialPickerDate;

  /// What to show instead of a date when [value] is `null`.
  ///
  /// *Không có hạn* — never a dash or a blank. "No deadline" is a meaningful
  /// value here (`BR-11`), not missing data, and rendering it as an empty box
  /// invites the user to go fill it in.
  final String? emptyLabel;

  /// Whether the date can be removed again (REQ-8.1).
  final bool clearable;

  /// An advisory line under the field — a warning, not a field error, so it
  /// never uses `scheme.error` (`EC-04`).
  final String? warningText;

  Future<void> _pick(BuildContext context) async {
    final anchor = parseStorageDate(value ?? initialPickerDate);
    final picked = await showDatePicker(
      context: context,
      // Clamped: an anchor outside the range makes showDatePicker assert, and
      // the caller's range is the authority on what is selectable.
      initialDate: anchor.isBefore(firstDate)
          ? firstDate
          : anchor.isAfter(lastDate)
          ? lastDate
          : anchor,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: label,
    );
    if (picked == null || !context.mounted) return;
    onChanged(toStorageDate(picked));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasValue = value != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.event_outlined),
              suffixIcon: clearable && hasValue
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Bỏ hạn trả',
                      // Clears just this field — the user must never have to
                      // abandon the whole form to undo one optional date.
                      onPressed: () => onChanged(null),
                    )
                  : null,
            ),
            child: Text(
              hasValue ? formatDisplayDate(value!) : emptyLabel ?? '',
              style: context.text.bodyLarge?.copyWith(
                color: hasValue ? null : colors.onSurfaceMuted,
              ),
            ),
          ),
        ),
        if (warningText != null)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xs,
              left: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  // colors.overdue, not scheme.error: nothing is invalid here.
                  // The pair of dates is almost certainly swapped, but a real
                  // agreement can look like this and it must stay saveable
                  // (`EC-04`). The icon plus the words carry the meaning, so
                  // the colour is not doing the work alone.
                  color: colors.overdue,
                  semanticLabel: 'Cảnh báo',
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    warningText!,
                    style: context.text.bodySmall?.copyWith(
                      color: colors.overdue,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
