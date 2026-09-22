import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../data/models/app_settings.dart';
import '../../../providers/app_providers.dart';

/// The switch for how interest is **shown** (`BF-DEBT-04` `BR-62`): whole đồng, or
/// the exact 4 decimals.
///
/// Off by default. It changes what the screens display and nothing else — the
/// interest is always calculated, stored and settled on at full precision, so
/// flipping this can never change what anyone owes. That is worth saying on the
/// switch itself, because "show fewer digits" reads like "keep fewer digits".
class InterestDisplaySection extends ConsumerWidget {
  const InterestDisplaySection({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SwitchListTile(
      key: const ValueKey('setting-interest-decimals'),
      title: const Text('Hiện 4 số sau dấu phẩy'),
      subtitle: const Text(
        'Bật: lãi hiện đủ 4 số thập phân, ví dụ 612.080,0000 đ. Tắt: làm tròn '
        'về đồng, ví dụ 612.080 đ. Chỉ đổi cách hiển thị — số tiền tính và '
        'tất toán không đổi.',
      ),
      value: settings.showInterestDecimals,
      onChanged: (value) async {
        // Rule 9: an imperative call's failure belongs to the call site.
        try {
          await ref
              .read(settingsProvider.notifier)
              .save(settings.copyWith(showInterestDecimals: value));
        } catch (error) {
          if (!context.mounted) return;
          AppToast.error(context, 'Không lưu được cài đặt: $error');
        }
      },
    );
  }
}
