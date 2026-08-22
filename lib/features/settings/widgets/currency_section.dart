import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/currency.dart';
import '../../../providers/app_providers.dart';
import 'currency_change_dialog.dart';

/// Picks the currency label every amount in the book is rendered with.
///
/// The label, and nothing else (`BR-04`): no exchange rate exists anywhere in
/// this app, and a book never holds two units. There is deliberately no free-text
/// symbol field either — a typed-in symbol is the shortest path to the app
/// writing a code it cannot read back (`EC-03`).
///
/// Takes [settings] through the constructor because the screen already watches
/// `settingsProvider`; it is a `ConsumerWidget` only to `ref.read` the notifier
/// when writing.
class CurrencySection extends ConsumerWidget {
  const CurrencySection({super.key, required this.settings});

  final AppSettings settings;

  /// The unit actually in effect — resolved, not the raw stored string, so a
  /// code this build doesn't know reads as the fallback here exactly as it does
  /// in every amount on screen.
  Currency get _current => Currency.fromCode(settings.currencyCode);

  Future<void> _onChanged(
    BuildContext context,
    WidgetRef ref,
    Currency? value,
  ) async {
    // A Material radio calls onChanged on every tap, including a tap on the
    // row that is already selected. Comparing against the *resolved* unit
    // rather than `settings.currencyCode` matters for one case: with an
    // unrecognised code stored, the radio already shows the fallback selected,
    // and a raw string comparison would answer "different" and pop a dialog
    // offering to change `đ` into `đ`.
    if (value == null || value == _current) return;

    final confirmed = await showCurrencyChangeConfirm(
      context,
      from: _current,
      to: value,
    );
    if (!context.mounted) return;
    if (!confirmed) return;

    try {
      // `save` with `copyWith` — the one write path, the same one the theme
      // rows use. Nothing here invalidates debts/payments/contacts: no row in
      // those tables changed, and writing that line would make a setting look
      // capable of moving a business number (`AC-SET-01-06`).
      await ref
          .read(settingsProvider.notifier)
          .save(settings.copyWith(currencyCode: value.code));
    } catch (error) {
      // Imperative notifier methods don't funnel failures into
      // AsyncValue.error, so the call site has to catch and show it. No manual
      // rollback needed: `groupValue` comes from the provider, so a failed save
      // leaves the radio on the old unit by itself.
      if (!context.mounted) return;
      AppToast.error(context, 'Không lưu được cài đặt: $error');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<Currency>(
          groupValue: _current,
          onChanged: (value) => _onChanged(context, ref, value),
          child: Column(
            children: [
              for (final currency in Currency.values)
                RadioListTile<Currency>(
                  value: currency,
                  // Name and symbol together: the symbol alone is what the user
                  // will see in the book, the name is what they can recognise.
                  // No maxLines and no fixed height anywhere on this row, so the
                  // label wraps instead of being clipped at a very large system
                  // font size (`EC-04`).
                  title: Text('${currency.label} (${currency.symbol})'),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenH,
            vertical: AppSpacing.sm,
          ),
          // Standing note, not only the confirm dialog. Someone who has already
          // switched once and dismissed the dialog still needs to be able to
          // find out why 1.000.000 đ became 1.000.000 $ — reading it here beats
          // concluding the app is broken.
          child: Text(
            'Đổi đơn vị chỉ đổi nhãn hiển thị. Số tiền trong sổ không được quy '
            'đổi theo tỷ giá.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ),
      ],
    );
  }
}
