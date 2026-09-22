import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../data/models/interest_terms.dart';
import 'interest_draft.dart';

/// Pieces shared by the **basic** interest card and the **advanced** screen
/// (`BF-DEBT-04`). Two rate fields with two copies of the same input rule would
/// eventually disagree about what may be typed; one copy cannot.

/// Only what a rate field may contain: `InterestDraft.isTypable`. A keystroke
/// that would make the text illegal — a fifth decimal, a second separator — is
/// simply not accepted, so nothing is ever rounded away behind the user's back
/// (`AC-DEBT-04-52`).
class InterestRateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => InterestDraft.isTypable(newValue.text) ? newValue : oldValue;
}

/// A warning in the `error` token — **not** the red of money owed, which must
/// never double as a form problem (docs/widgets.md). Warns; never blocks.
class InterestWarningBox extends StatelessWidget {
  const InterestWarningBox({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: context.colors.statusTintAlpha),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.warning, size: 18, color: scheme.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(color: scheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// `BR-58`: a warning above 20%/year, in the `error` token — **not** the red of
/// money owed, which must never double as a form problem (docs/widgets.md). It
/// never blocks saving.
///
/// [subject] names *which* rate is over: the in-term rate says nothing extra, the
/// overdue rate says so (`BR-66`, `AC-DEBT-04-56`) — a warning that does not say
/// which number it is about sends the user hunting.
class InterestCapWarning extends StatelessWidget {
  const InterestCapWarning({
    super.key,
    required this.entered,
    required this.ratePpm,
    required this.unit,
    this.subject,
  });

  /// The rate as typed, in percent — shown back exactly (`BR-64`).
  final String entered;
  final int ratePpm;
  final InterestRateUnit unit;

  /// e.g. `Lãi quá hạn`; `null` for the plain in-term rate.
  final String? subject;

  @override
  Widget build(BuildContext context) {
    final perYear = unit == InterestRateUnit.month ? ratePpm * 12 : ratePpm;
    final shown =
        '${entered.trim()}%/${unit == InterestRateUnit.month ? 'tháng' : 'năm'}';
    final lead = subject == null ? shown : '$subject $shown';

    return InterestWarningBox(
      text:
          '$lead = ${formatRatePpm(perYear)}%/năm, cao hơn 20%/năm. '
          'Phần vượt trần có thể không đòi được theo luật (Bộ luật Dân sự 2015, '
          'Điều 468). App không tư vấn pháp luật.',
    );
  }
}

/// One line under a field saying what is wrong — or, when [quiet], what is merely
/// not filled in yet.
class InterestErrorLine extends StatelessWidget {
  const InterestErrorLine({super.key, required this.text, this.quiet = false});

  final String text;

  /// Muted instead of `error`: the field simply has not been filled yet, and a
  /// screen that turns red before the user has touched anything reads as scolding.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final color = quiet ? context.colors.onSurfaceMuted : context.scheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          if (!quiet) ...[
            Icon(AppIcons.error, size: 16, color: color),
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
