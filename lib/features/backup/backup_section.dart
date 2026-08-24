import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import 'backup_flows.dart';
import '../../core/theme/app_icons.dart';

/// The "Dữ liệu" section of Cài đặt, once there is something to do there.
///
/// Until `BF-EXP-01` shipped, that section held one sentence — "mất máy là mất
/// sổ" — and no way to act on it. A warning with no remedy is worse than no
/// warning: it tells the user their data is at risk and leaves them there.
class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Export is disabled until the whole book has loaded. Not cosmetic: a file
    // built while `payments` is still loading is a backup with every payment
    // missing, and it looks perfectly normal until someone restores it.
    final ready = ref.watch(bookSnapshotProvider) is AsyncData;

    return Column(
      children: [
        ListTile(
          leading: const Icon(AppIcons.exportFile),
          title: const Text('Xuất sổ ra file'),
          subtitle: const Text(
            'Một file bạn tự giữ. Gửi cho chính mình, lưu ổ đĩa, hoặc cắm sang '
            'máy khác.',
          ),
          enabled: ready,
          onTap: ready ? () => exportBook(context, ref) : null,
        ),
        ListTile(
          leading: const Icon(AppIcons.importFile),
          title: const Text('Nhập sổ từ file'),
          // Says the destructive part in the subtitle, not only in the
          // confirmation. Someone should be able to decide not to tap this
          // without having to open it first.
          subtitle: const Text(
            'Thay thế TOÀN BỘ sổ trên máy này bằng nội dung file. Sổ hiện tại '
            'sẽ mất.',
          ),
          onTap: () => importBook(context, ref),
        ),
      ],
    );
  }
}
