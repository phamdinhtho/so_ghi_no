import 'package:intl/intl.dart';

/// Dates are stored and compared as `yyyy-MM-dd` strings; timestamps as epoch
/// millis. Do not introduce a third representation.
const String storageDatePattern = 'yyyy-MM-dd';

final DateFormat _storage = DateFormat(storageDatePattern);
final DateFormat _display = DateFormat('dd/MM/yyyy');
final DateFormat _displayShort = DateFormat('dd/MM');

/// `DateTime` -> `2026-08-22`, the only form written to the DB.
String toStorageDate(DateTime value) => _storage.format(value);

/// `2026-08-22` -> `DateTime`.
///
/// Throws on malformed input, deliberately: a bad date string in the DB is a bug
/// to surface, not to paper over with a default.
DateTime parseStorageDate(String value) => DateTime.parse(value);

/// `2026-08-22` -> `22/08/2026`.
String formatDisplayDate(String storageDate) =>
    _display.format(parseStorageDate(storageDate));

/// `2026-08-22` -> `22/08`. For dense rows where the year is obvious.
String formatDisplayDateShort(String storageDate) =>
    _displayShort.format(parseStorageDate(storageDate));

/// Today with the time stripped — the correct left-hand side of any
/// "is this overdue?" comparison.
DateTime todayDateOnly() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}
