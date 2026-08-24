import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../data/models/app_settings.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/debt_calc.dart';
import '../../../core/theme/app_icons.dart';

/// The switch for `BF-RMD-01`, and the only place this app asks for a permission.
///
/// Most of what follows is `BR-41`. Turning the switch on is what triggers the OS
/// prompt, so a refusal has to be handled as a normal outcome rather than a
/// failure: the switch goes back off, one sentence explains why, and the app
/// **never asks again**. Re-prompting is how an app spends its goodwill, and here
/// it would also be pointless — `BF-DEBT-03` already shows every deadline inside
/// the app, so notifications are a convenience, not the price of using the ledger.
class ReminderSection extends ConsumerStatefulWidget {
  const ReminderSection({super.key, required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<ReminderSection> createState() => _ReminderSectionState();
}

class _ReminderSectionState extends ConsumerState<ReminderSection> {
  bool _busy = false;

  Future<void> _onChanged(bool enable) async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      if (!enable) {
        // `AF-01` — off means nothing pending. Saving first, then cancelling, so
        // that if the cancel throws the setting still reads "off" and the next
        // plan (which is empty) clears the schedule anyway.
        await _save(false);
        await ref.read(reminderServiceProvider).cancelAll();
        return;
      }

      final granted = await ref
          .read(reminderServiceProvider)
          .requestPermission();

      if (!granted) {
        // `AF-02` / `AC-RMD-01-09`. The switch never turns on, so nothing is ever
        // scheduled, and there is no state left behind claiming otherwise.
        if (!mounted) return;
        AppToast.error(
          context,
          'Cần quyền thông báo để nhắc hạn. Cảnh báo trong app vẫn hoạt động '
          'bình thường.',
        );
        return;
      }

      // Saving is all it takes: `reminderPlanProvider` watches this setting, and
      // the listener at the app root pushes the new plan to the OS.
      await _save(true);
    } catch (error) {
      // Rule 9 — an imperative call's failure belongs to the call site.
      if (mounted) {
        AppToast.error(context, 'Không đổi được cài đặt nhắc hạn: $error');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(bool enabled) => ref
      .read(settingsProvider.notifier)
      .save(widget.settings.copyWith(remindersEnabled: enabled));

  @override
  Widget build(BuildContext context) {
    final enabled = widget.settings.remindersEnabled;
    // Shown so the switch is not a promise with nothing behind it: with no dated
    // debts there is genuinely nothing to schedule, and saying so beats leaving
    // the user waiting for a notification that will never come.
    final pending = ref.watch(reminderPlanProvider).length;

    return Column(
      children: [
        SwitchListTile(
          value: enabled,
          onChanged: _busy ? null : _onChanged,
          title: const Text('Nhắc hạn trả'),
          subtitle: Text(
            'Thông báo trước ${DebtCalc.dueSoonWindowDays} ngày và đúng ngày '
            'tới hạn. Không nhắc lại sau khi đã quá hạn.',
          ),
          secondary: const Icon(AppIcons.reminder),
        ),
        if (enabled && pending == 0)
          const ListTile(
            dense: true,
            leading: Icon(AppIcons.info),
            title: Text(
              'Chưa có lịch nhắc nào — sổ hiện không có khoản nợ nào còn hạn '
              'phía trước.',
            ),
          ),
      ],
    );
  }
}
