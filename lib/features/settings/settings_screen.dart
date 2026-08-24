import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_toast.dart';
import '../../providers/app_providers.dart';
import '../backup/backup_section.dart';
import 'widgets/currency_section.dart';
import 'widgets/payee_account_section.dart';
import 'widgets/reminder_section.dart';

/// Cài đặt — theme, currency label, and the one thing users must understand
/// before they trust this app with 200 debts: the data lives here and nowhere
/// else.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Không đọc được cài đặt: $error')),
        data: (data) => ListView(
          children: [
            const _SectionHeader('Giao diện'),
            RadioGroup<ThemeMode>(
              groupValue: data.themeMode,
              // Imperative notifier methods do not funnel errors into
              // AsyncValue.error the way build() does, so the call site is
              // where a failure has to be caught and shown.
              onChanged: (value) async {
                if (value == null) return;
                try {
                  await ref
                      .read(settingsProvider.notifier)
                      .save(data.copyWith(themeMode: value));
                } catch (error) {
                  if (!context.mounted) return;
                  AppToast.error(context, 'Không lưu được cài đặt: $error');
                }
              },
              child: Column(
                children: [
                  for (final mode in ThemeMode.values)
                    RadioListTile<ThemeMode>(
                      value: mode,
                      title: Text(switch (mode) {
                        ThemeMode.system => 'Theo hệ thống',
                        ThemeMode.light => 'Sáng',
                        ThemeMode.dark => 'Tối',
                      }),
                    ),
                ],
              ),
            ),
            const Divider(),
            const _SectionHeader('Đơn vị tiền'),
            CurrencySection(settings: data),
            const Divider(),
            // `BF-RMD-01`. Above the payee account because it is about the
            // ledger the user already has, not about a new piece of information
            // they have to go and look up.
            const _SectionHeader('Nhắc hạn'),
            ReminderSection(settings: data),
            const Divider(),
            // `BF-SET-03`. Sits above "Dữ liệu" because it is the only setting
            // that is the user's own information rather than a preference —
            // losing it loses something, where losing a theme choice does not.
            const _SectionHeader('Tài khoản nhận tiền'),
            PayeeAccountSection(settings: data),
            const Divider(),
            const _SectionHeader('Dữ liệu'),
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.screenH,
                vertical: AppSpacing.sm,
              ),
              child: _OfflineNotice(),
            ),
            const BackupSection(),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.screenH,
        right: AppSpacing.screenH,
        top: AppSpacing.lg,
        bottom: AppSpacing.xs,
      ),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(
          color: context.scheme.primary,
        ),
      ),
    );
  }
}

/// Says the quiet part out loud.
///
/// Offline-only is a privacy feature (nothing to leak, nothing to breach) *and*
/// a risk the user carries alone: lose the phone, lose the book. They need to
/// know that before they enter 200 debts, not after — `BR-24`.
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Toàn bộ sổ nợ chỉ nằm trên máy này. Không có tài khoản, không đồng bộ, '
      'không gửi đi đâu — nên mất máy là mất sổ, TRỪ KHI bạn tự xuất ra file và '
      'giữ nó ở nơi khác.',
      style: context.text.bodyMedium?.copyWith(
        color: context.colors.onSurfaceMuted,
      ),
    );
  }
}
