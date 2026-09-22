import 'package:intl/intl.dart';

import 'debt_calc.dart' show Van;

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

/// Accrued interest, **4 decimal places always** — `1234,5678` vạn-exact:
/// `12345678` vạn -> `1.234,5678 đ` (`BR-54`, `BR-62`).
///
/// Thousands use `.` and the decimal separator is `,`, like every amount here.
/// The fraction is **never trimmed**: `400.000,0000 đ` keeps its zeros so a column
/// of interest lines up, and so a rounded and an unrounded figure are visibly
/// different things.
///
/// Only interest goes through this; principal and payments stay whole đồng and go
/// through [formatMoney] (ADR-0002's narrow exception).
String formatVan(Van amount, {String currencySymbol = 'đ'}) {
  final units = amount.units;
  final magnitude = units.abs();
  final whole = _grouped.format(magnitude ~/ Van.perDong);
  final fraction = (magnitude % Van.perDong).toString().padLeft(4, '0');
  final body = '$whole,$fraction$_nbsp$currencySymbol';
  return units < 0 ? '$_minus$body' : body;
}

/// [formatVan] with the sign always shown: `+1.234,5678 đ`, `−0,4322 đ`. Zero has
/// no sign, like [formatSignedMoney]. For interest next to a direction — the sign
/// is one of the three ways direction is said (rule 4).
/// [value] the way the user asked to see interest (`BR-62`): the exact 4 decimals
/// when [decimals], otherwise whole đồng, rounded once, half up.
///
/// One function so every screen that shows interest decides it the same way — a
/// ledger row saying `612.080` next to a detail screen saying `612.080,0000` for the
/// same debt would look like two different numbers.
String formatVanShown(
  Van value, {
  required bool decimals,
  String currencySymbol = 'đ',
}) => decimals
    ? formatVan(value, currencySymbol: currencySymbol)
    : formatMoney(value.roundedDong, currencySymbol: currencySymbol);

String formatSignedVan(Van amount, {String currencySymbol = 'đ'}) {
  final body = formatVan(
    Van(amount.units.abs()),
    currencySymbol: currencySymbol,
  );
  if (amount.units == 0) return body;
  return amount.units > 0 ? '+$body' : '$_minus$body';
}
