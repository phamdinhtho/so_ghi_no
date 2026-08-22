import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/models/currency.dart';
import '../../../utils/number_format.dart';

/// The amount the example is built from — one million đồng, big enough that an
/// exchange-rate conversion would be unmistakable if one ever happened.
///
/// `int` đồng like every other amount in this app (`BR-01`). The `$` symbol
/// suggests two decimal places; there are none, and there will not be any.
const int _exampleAmount = 1000000;

/// Confirms a currency change, and the point of it is the sentence the user does
/// **not** expect: nothing is converted.
///
/// This is not a destructive-action confirm — changing the label loses nothing
/// (`BR-04`), so there is no data to enumerate the way `DeleteContactDialog`
/// does. It exists for `EC-01`: someone switching `đ` to `$` sees `1.000.000 $`
/// where they expected roughly `40 $`, concludes the app has mangled every
/// number in their book, and stops trusting all of it. That loss of trust is
/// worse than not shipping the feature, and no confirm afterwards wins it back
/// — so the same number is shown under both symbols *before* anything is
/// written.
///
/// Returns `false` when cancelled or dismissed.
Future<bool> showCurrencyChangeConfirm(
  BuildContext context, {
  required Currency from,
  required Currency to,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _CurrencyChangeDialog(from: from, to: to),
  );
  return confirmed ?? false;
}

class _CurrencyChangeDialog extends StatelessWidget {
  const _CurrencyChangeDialog({required this.from, required this.to});

  final Currency from;
  final Currency to;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Đổi đơn vị sang ${to.label}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chỉ nhãn hiển thị đổi. Số tiền đã lưu KHÔNG được quy đổi theo tỷ '
            'giá — cùng một con số, chỉ khác ký hiệu.',
          ),
          const SizedBox(height: AppSpacing.md),
          // The example is the part that actually does the work: a sentence
          // about "no conversion" is abstract, two identical numbers are not.
          // Built with the real formatter — never by concatenating digits by
          // hand, which is how one screen ends up with a different separator
          // than the next.
          _ExampleLine(label: 'Đang hiển thị', currency: from),
          _ExampleLine(label: 'Sẽ hiển thị', currency: to),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Sổ này dùng một đơn vị duy nhất. Đổi đơn vị không phải cách ghi '
            'hai loại tiền trong cùng một sổ.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Huỷ'),
        ),
        // "Đổi nhãn", not "OK": the button says what actually happens, which is
        // the same claim the body makes. A button reading "Đổi" would quietly
        // suggest the amounts change too.
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Đổi nhãn'),
        ),
      ],
    );
  }
}

class _ExampleLine extends StatelessWidget {
  const _ExampleLine({required this.label, required this.currency});

  final String label;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      // Text.rich in one paragraph, not a Row: at a very large system font size
      // a Row would push the amount off the edge, while this wraps (`EC-04`).
      child: Text.rich(
        TextSpan(
          text: '$label: ',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onSurfaceMuted,
          ),
          children: [
            TextSpan(
              // Deliberately the only direct `formatMoney` call with an explicit
              // symbol in `lib/`: this line has to show two symbols at once, so
              // it cannot go through `MoneyText`, which always renders the one
              // currently in effect.
              text: formatMoney(
                _exampleAmount,
                currencySymbol: currency.symbol,
              ),
              style: context.text.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
