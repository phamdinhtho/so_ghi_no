import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/repositories/backup_repository.dart';

/// What the user chose at the import gate.
enum ImportChoice {
  /// `AF-04` — leave the book alone.
  cancel,

  /// `AF-02` — save the current book first, then come back to this same gate.
  exportFirst,

  /// Go ahead and overwrite.
  replace,
}

final DateFormat _exportedOn = DateFormat('dd/MM/yyyy HH:mm');

/// Steps 4–7 of `BF-EXP-02`: what comes in, what goes away, and a way out.
///
/// The most destructive confirmation in the app, and the three things it does are
/// each required by a different rule:
///
/// - **What is coming in** (`AC-EXP-02-14`) — including when the count is zero,
///   because a valid empty file is the easiest way to lose a whole book while
///   everything behaves correctly.
/// - **What is going away**, by exact count (`BR-31`, and `BR-09`'s principle):
///   "Bạn có chắc không?" is worthless here.
/// - **A way to make it reversible** (`AF-02`). This is the part that actually
///   protects the user. Everything else only informs them.
Future<ImportChoice?> showImportConfirmDialog(
  BuildContext context, {
  required BookCounts incoming,
  required BookCounts current,
  required int? exportedAt,
  required bool incomingHasPayee,
}) {
  // `AF-01` — nothing to lose, so no destructive warning and no offer to export
  // an empty book. Still a confirmation: this is a write either way.
  final destructive = !isEmptyBook(current);
  final incomingEmpty = isEmptyBook(incoming);

  return showDialog<ImportChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(destructive ? 'Ghi đè toàn bộ sổ?' : 'Nhập sổ từ file?'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _Block(
              title: 'File này sẽ đưa vào',
              children: [
                if (incomingEmpty)
                  // The trap `EC-07` describes. A valid, empty file plus a
                  // confident confirmation equals a book deleted for nothing —
                  // so this sentence has to be impossible to skim past.
                  Text(
                    '⚠️ File KHÔNG có dòng nào. Nhập vào sẽ cho ra một sổ trống.',
                    style: context.text.bodyMedium?.copyWith(
                      color: context.scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else ...[
                  _Line('${incoming.contacts} đối tác'),
                  _Line('${incoming.debts} khoản nợ'),
                  _Line('${incoming.payments} lần trả'),
                  if (incomingHasPayee) const _Line('Tài khoản nhận tiền'),
                ],
                if (exportedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      // The single most useful fact at this moment: a file from
                      // last year is a very different decision from one from
                      // this morning.
                      'Xuất lúc ${_exportedOn.format(DateTime.fromMillisecondsSinceEpoch(exportedAt))}',
                      style: context.text.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),

            if (destructive) ...[
              const SizedBox(height: AppSpacing.lg),
              _Block(
                title: 'Sổ hiện tại sẽ MẤT',
                emphasis: true,
                children: [
                  _Line('${current.contacts} đối tác'),
                  _Line('${current.debts} khoản nợ'),
                  _Line('${current.payments} lần trả'),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      'Không hoàn tác được, và không có bản nào trên server.',
                      style: context.text.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                // `BR-31`. One tap, and the irreversible becomes reversible.
                'Xuất sổ hiện tại ra file trước là cách duy nhất lấy lại được '
                'nếu bạn nhập sai file.',
                style: context.text.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, ImportChoice.cancel),
          child: const Text('Huỷ'),
        ),
        if (destructive)
          TextButton(
            onPressed: () => Navigator.pop(context, ImportChoice.exportFirst),
            child: const Text('Xuất sổ hiện tại trước'),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(context, ImportChoice.replace),
          child: Text(destructive ? 'Ghi đè' : 'Nhập'),
        ),
      ],
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block({
    required this.title,
    required this.children,
    this.emphasis = false,
  });

  final String title;
  final List<Widget> children;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.text.labelLarge?.copyWith(
            color: emphasis
                ? context.scheme.error
                : context.scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ...children,
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text('· $text', style: context.text.bodyMedium);
}
