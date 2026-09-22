import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_section_header.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_toast.dart';
import '../../providers/app_providers.dart';
import '../backup/backup_section.dart';
import 'widgets/currency_section.dart';
import 'widgets/interest_display_section.dart';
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
        // Each group is a card on the app background, the same surface the
        // other two tabs are built from. Before this, Cài đặt was the one screen
        // still drawing bare rows separated by full-bleed dividers — coherent on
        // its own, but visibly a different app from the two tabs beside it.
        data: (data) => ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            const AppSectionHeader('Giao diện'),
            _Group(
              child: RadioGroup<ThemeMode>(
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
            ),
            const AppSectionHeader('Đơn vị tiền'),
            _Group(child: CurrencySection(settings: data)),
            // `BF-DEBT-04` `BR-62`. Next to the currency because it is the same
            // kind of thing: how a number is written, not what it is.
            const AppSectionHeader('Hiển thị lãi'),
            _Group(child: InterestDisplaySection(settings: data)),
            // `BF-RMD-01`. Above the payee account because it is about the
            // ledger the user already has, not about a new piece of information
            // they have to go and look up.
            const AppSectionHeader('Nhắc hạn'),
            _Group(child: ReminderSection(settings: data)),
            // `BF-SET-03`. Sits above "Dữ liệu" because it is the only setting
            // that is the user's own information rather than a preference —
            // losing it loses something, where losing a theme choice does not.
            const AppSectionHeader('Tài khoản nhận tiền'),
            _Group(child: PayeeAccountSection(settings: data)),
            const AppSectionHeader('Dữ liệu'),
            // One card, not two: the warning and the thing you do about it are
            // one thought. Splitting them puts a gap between "mất máy là mất sổ"
            // and the export button that answers it.
            const _Group(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: _OfflineNotice(),
                  ),
                  BackupSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One settings group, boxed.
///
/// The vertical padding is on the card rather than on each row because the rows
/// are `ListTile`s, whose own height already includes their padding — adding
/// more per row is how the options ended up three to a screen.
class _Group extends StatelessWidget {
  const _Group({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: child,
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
