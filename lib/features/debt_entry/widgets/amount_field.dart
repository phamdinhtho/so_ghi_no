import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/app_providers.dart';
import '../../../utils/number_format.dart';
import '../debt_entry_validation.dart';

/// Số tiền — a digits-only field that regroups itself as the user types.
///
/// Deliberately **not** a [MoneyText]: this is an input, not a rendered amount
/// belonging to a debt with a direction. The direction is a separate field, and
/// tinting the number the user is typing would be a fourth place the direction
/// gets encoded.
///
/// The controller and the error string are owned by the screen — the error has
/// to survive a failed save attempt, and the raw text is what `_submit` parses.
/// A `ConsumerWidget` only to read the currency symbol, for the same reason
/// `MoneyText` is one. An earlier version hardcoded `suffixText: 'đ'`, so
/// switching the currency relabelled every *rendered* amount while the three
/// amount **inputs** kept saying `đ` — a `BR-04` violation hiding in the one
/// place the user is actually typing a number.
class AmountField extends ConsumerWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.errorText,
    this.focusNode,
  });

  final TextEditingController controller;

  /// Fired on every keystroke so the screen can revalidate immediately — an
  /// amount of `0` must be rejected while the user is looking at the field, not
  /// on save (`EC-02`, REQ-6).
  final ValueChanged<String> onChanged;

  final String? errorText;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      onChanged: onChanged,
      inputFormatters: [
        // Order matters. digitsOnly runs first and strips the separators this
        // field itself inserted, so the last formatter always regroups a clean
        // digit string. It also means `−` and `.` can never be typed at all —
        // "a negative amount" is not a value the user can produce (`BR-02`).
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(amountMaxDigits),
        const _ThousandsInputFormatter(),
      ],
      decoration: InputDecoration(
        labelText: 'Số tiền *',
        // Spelled out rather than left to the user to infer: this app has one
        // currency (`BR-04`) and saying so costs nothing.
        suffixText: ref.watch(currencySymbolProvider),
        errorText: errorText,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

/// Rewrites the field as `1.250.000` on every keystroke (REQ-5).
class _ThousandsInputFormatter extends TextInputFormatter {
  const _ThousandsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatAmountInput(newValue.text);
    if (formatted == newValue.text) return newValue;

    // The caret goes to the end, always. The alternative — mapping the old
    // offset through the new separator positions — is more code and gets the
    // one case users actually hit wrong (backspacing over a `.`, where the
    // group boundaries shift under the caret). Amounts are typed left to right
    // and short, so the end is where the caret belongs anyway.
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
