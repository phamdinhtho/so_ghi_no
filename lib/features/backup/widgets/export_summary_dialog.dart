import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/repositories/backup_repository.dart';

/// Step 3 of `BF-EXP-01`: what is actually in the file, before it goes anywhere.
///
/// This dialog exists to prevent one specific failure, and it is the worst one
/// this feature has: a confident "đã xuất xong!" over a file with nothing in it.
/// The user files that backup away believing they are safe, and finds out on the
/// single day it matters. Numbers they can check against the book they just had
/// open are the only defence.
Future<bool?> showExportSummaryDialog(
  BuildContext context, {
  required BookCounts counts,
  required bool hasPayeeAccount,
}) {
  final empty = isEmptyBook(counts);

  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(empty ? 'Sổ đang trống' : 'Bản sao lưu này gồm'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (empty)
            // `AF-02` — still allowed. Blocking here would teach the user that
            // this button "sometimes doesn't work", which is worse than a clearly
            // labelled empty file. But it must not be mistaken for a real backup.
            Text(
              'File sẽ được tạo nhưng không có dòng nào. Nếu bạn định sao lưu '
              'một sổ đã có dữ liệu thì đây không phải file bạn muốn giữ.',
              style: context.text.bodyMedium,
            )
          else ...[
            _CountRow(label: 'Đối tác', value: counts.contacts),
            _CountRow(label: 'Khoản nợ', value: counts.debts),
            _CountRow(label: 'Lần trả', value: counts.payments),
            const SizedBox(height: AppSpacing.md),
            Text(
              hasPayeeAccount
                  ? 'Có kèm tài khoản nhận tiền.'
                  : 'Chưa có tài khoản nhận tiền để kèm theo.',
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            // Says out loud what the file is for and what it is not. A user who
            // does not know the file must be kept somewhere else has not been
            // helped by exporting it.
            'File chỉ hữu ích nếu bạn giữ nó ở nơi khác — máy này mất là mất cả '
            'sổ lẫn file.',
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Chia sẻ file'),
        ),
      ],
    ),
  );
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.text.bodyMedium?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text('$value', style: context.text.titleSmall),
        ],
      ),
    );
  }
}
