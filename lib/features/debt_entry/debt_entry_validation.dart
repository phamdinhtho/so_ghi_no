/// Input rules for the "ghi khoản nợ" form — pure Dart, no Flutter, no DB, no
/// Riverpod.
///
/// They live outside the widgets because this is the branchiest part of the
/// feature and the part worth pinning down directly in a unit test: a widget
/// test that taps a button proves the wiring, not the rule.
///
/// **None of this is money arithmetic.** [validateAmountInput] parses a string
/// into an `int` and compares it to zero — it never adds, subtracts or totals
/// anything, which is why it does not belong in `utils/debt_calc.dart` (Rule 2).
/// It is the same guard as `CHECK (principal > 0)` in the schema, one layer up.
library;

import '../../data/models/debt_direction.dart';
import '../../utils/number_format.dart';

/// Maximum digits the amount field accepts.
///
/// 15 digits (999.999.999.999.999 đ — a thousand times Vietnam's GDP) is far
/// past any real debt and still an order of magnitude below the 64-bit `int`
/// ceiling. The limit exists for a display reason as much as an overflow one:
/// without it, `formatAmountInput` returns `''` for an unparseable 25-digit
/// string, so the field would silently erase what the user just typed
/// (`EC-03`).
const int amountMaxDigits = 15;

/// `null` when a direction has been chosen.
///
/// The direction is never inferred — not from the contact, not from their
/// current balance, not from the last debt entered. Guessing it wrong inverts
/// that person's entire balance (`BR-03`, `EC-01`).
String? validateDirection(DebtDirection? direction) =>
    direction == null ? 'Chọn chiều nợ trước' : null;

/// `null` when [raw] parses to a positive amount of đồng.
///
/// Two distinct messages on purpose: an empty field and a field holding `0` are
/// different mistakes, and "Số tiền phải lớn hơn 0" in front of an empty box
/// reads as an accusation about something the user hasn't typed yet.
String? validateAmountInput(String raw) {
  final value = parseAmountInput(raw);
  if (value == null) return 'Nhập số tiền';
  if (value <= 0) return 'Số tiền phải lớn hơn 0';
  return null;
}

/// `null` when a contact has been picked.
String? validateContact(int? contactId) =>
    contactId == null ? 'Chọn đối tác' : null;

/// True when [dueDate] falls strictly before [date] — almost always the two
/// dates entered the wrong way round (`EC-04`).
///
/// Compares the two `yyyy-MM-dd` strings directly: that format sorts as text, so
/// no `DateTime` parse is needed, and because both sides are bare dates the
/// comparison is already "by day" with no hour able to sneak in (Rule 12).
///
/// `null` — no deadline — is not "before" anything, so it returns false
/// (`BR-11`). Equal dates return false too: a debt due the day it is created is
/// unusual but coherent, and warning about it would train the user to dismiss
/// the warning.
bool dueDateBeforeDebtDate(String date, String? dueDate) {
  if (dueDate == null) return false;
  return dueDate.compareTo(date) < 0;
}

/// True when the form holds something the user typed and would lose on exit
/// (`EC-06`).
///
/// The debt date is deliberately **not** a parameter: it is pre-filled with
/// today by the system, so treating it as user input would make a form the user
/// only opened and closed ask them to confirm discarding nothing.
bool isDirty({
  DebtDirection? direction,
  int? contactId,
  required String amountRaw,
  String? dueDate,
  required String note,
}) {
  return direction != null ||
      contactId != null ||
      parseAmountInput(amountRaw) != null ||
      dueDate != null ||
      note.trim().isNotEmpty;
}
