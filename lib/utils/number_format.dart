import 'package:intl/intl.dart';

/// Vietnamese money formatting. Never build an amount string by hand — a
/// hand-rolled thousands separator is how `1.250.000` becomes `1,250,000` on one
/// screen and `1250000` on another.
final NumberFormat _grouped = NumberFormat.decimalPattern('vi_VN');

/// U+2212 MINUS SIGN, not a hyphen. It is the width of a digit, so a column of
/// signed amounts stays aligned.
const String _minus = '−';

/// Non-breaking space, so the currency symbol can never wrap onto its own line.
const String _nbsp = ' ';

/// `1250000` -> `1.250.000 đ`. Zero renders as `0 đ`, never blank.
///
/// A negative value renders with a minus sign — which happens legitimately, e.g.
/// the remaining balance of an overpaid debt.
String formatMoney(int amount, {String currencySymbol = 'đ'}) {
  final body = '${_grouped.format(amount.abs())}$_nbsp$currencySymbol';
  return amount < 0 ? '$_minus$body' : body;
}

/// `1250000` -> `+1.250.000 đ`, `-500000` -> `−500.000 đ`.
///
/// For lists that mix both debt directions, where an unsigned number is
/// ambiguous. Always pair with a label or icon too — a sign alone is easy to
/// miss, and colour alone is invisible to some readers.
String formatSignedMoney(int amount, {String currencySymbol = 'đ'}) {
  final body = formatMoney(amount.abs(), currencySymbol: currencySymbol);
  if (amount == 0) return body;
  return amount > 0 ? '+$body' : '$_minus$body';
}

/// Digits-only input (as typed into an amount field) -> grouped display.
///
/// Returns an empty string for empty or non-numeric input rather than throwing,
/// because this runs on every keystroke.
String formatAmountInput(String raw) {
  final digits = raw.replaceAll(RegExp('[^0-9]'), '');
  if (digits.isEmpty) return '';
  final value = int.tryParse(digits);
  return value == null ? '' : _grouped.format(value);
}

/// Parses what [formatAmountInput] produced back into đồng. `null` when there is
/// no number in there at all.
int? parseAmountInput(String formatted) {
  final digits = formatted.replaceAll(RegExp('[^0-9]'), '');
  return digits.isEmpty ? null : int.tryParse(digits);
}
