/// Reads and writes the backup file that `BF-EXP-01` produces and `BF-EXP-02`
/// consumes.
///
/// ## Why JSON and not CSV
///
/// The roadmap originally guessed CSV. It is the wrong choice here for three
/// reasons, and the second one is the expensive one:
///
/// 1. This is **three related tables** plus settings. CSV means four files, or
///    one flattened file that cannot be loaded back.
/// 2. Notes are free text. A note containing a comma, a quote or a newline is
///    exactly what CSV escaping gets wrong, and it gets it wrong **silently** —
///    the file still parses, the note is just different (`EC-03`).
/// 3. JSON needs no dependency at all; `dart:convert` ships with the SDK.
///
/// What is given up: opening the file in a spreadsheet. Accepted, because the
/// purpose is restoring onto another device, not analysis.
///
/// ## What is NOT in the file
///
/// Only **stored** data goes in: contacts, debts, payments, settings. No
/// remaining balance, no status, no totals (`EC-01`, `BR-18`). Writing a derived
/// figure into the file would create a second source of truth, and a restored
/// book could then disagree with the very file it came from.
///
/// On the way back in, any such field is **ignored rather than trusted**
/// (`EC-02`): a hand-edited "remaining" must never get to redefine how much
/// somebody owes.
library;

import 'dart:convert';

import '../models/app_settings.dart';
import '../models/contact.dart';
import '../models/debt.dart';
import '../models/debt_direction.dart';
import '../models/interest_terms.dart';
import '../models/payee_account.dart';
import '../models/payment.dart';

/// Marks the file as this app's. Checked on the way in so a photo, a PDF or
/// another app's JSON is refused with a sentence a person can act on (`EC-01`)
/// rather than a parser error.
const String backupAppId = 'so_ghi_no';

/// Format version of the file — **not** the database schema version.
///
/// Kept separate on purpose: the file format can stay stable across a schema
/// migration, and a schema bump should not invalidate every backup a user has
/// already saved.
///
/// **2** adds each debt's optional `interest` (`BF-DEBT-04`). A `format` 1 file
/// has none and still restores — every debt in it is simply a debt without
/// interest. An older build reading a `format` 2 file refuses it (`EC-03`),
/// which is what stops a file with interest being restored by an app that would
/// silently drop the interest and report a different balance.
const int backupFormatVersion = 2;

/// Everything a backup file holds, after validation.
typedef BackupData = ({
  List<Contact> contacts,
  List<Debt> debts,
  List<Payment> payments,
  AppSettings settings,

  /// Epoch millis the file was written, or `null` in a file that omits it.
  /// Shown to the user before they overwrite their book — "exported 3 months
  /// ago" is the single most useful thing to know at that moment.
  int? exportedAt,
});

/// A file that cannot be used, with a reason meant **for the user**.
///
/// Unlike most exceptions in this project, [message] is display copy. Every case
/// is something the person chose a file to cause, so "không đọc được: FormatException"
/// tells them nothing they can act on.
class BackupError implements Exception {
  const BackupError(this.message);

  final String message;

  @override
  String toString() => message;
}

// ---------------------------------------------------------------------------
// Encode
// ---------------------------------------------------------------------------

/// Serialises the whole book. Pure — takes the data, returns the text.
///
/// [exportedAt] is passed in rather than read from the clock so the result is
/// reproducible and the tests do not depend on what time they run.
String encodeBackup({
  required List<Contact> contacts,
  required List<Debt> debts,
  required List<Payment> payments,
  required AppSettings settings,
  required int exportedAt,
}) {
  // Sorted by id, always. The file is a **canonical** form of the book: two
  // exports of the same data produce the same bytes, whatever order the screens
  // happened to be listing rows in. That gives a user who keeps several backups
  // files they can actually diff, and it means the round-trip test can compare
  // strings instead of hand-checking every field.
  //
  // Copies, not sorts in place — these lists belong to the providers.
  final sortedContacts = [...contacts]..sort((a, b) => a.id.compareTo(b.id));
  final sortedDebts = [...debts]..sort((a, b) => a.id.compareTo(b.id));
  final sortedPayments = [...payments]..sort((a, b) => a.id.compareTo(b.id));

  final map = {
    'app': backupAppId,
    'format': backupFormatVersion,
    'exportedAt': exportedAt,
    'contacts': [
      for (final c in sortedContacts)
        {
          'id': c.id,
          'name': c.name,
          'phone': c.phone,
          'note': c.note,
          'colorIndex': c.colorIndex,
          'createdAt': c.createdAt,
        },
    ],
    'debts': [
      for (final d in sortedDebts)
        {
          'id': d.id,
          'contactId': d.contactId,
          // `BR-03` — direction is its own field. The amount below is always
          // positive; a negative principal would be corrupt data, not a debt in
          // the other direction.
          'direction': d.direction.name,
          'principal': d.principal,
          'date': d.date,
          'dueDate': d.dueDate,
          'note': d.note,
          'createdAt': d.createdAt,
          // Absent, not `null`, for a debt without interest — the same bytes a
          // `format` 1 file would hold for it. Only the terms travel; accrued
          // interest is derived on the other side (`BR-55`).
          if (d.interest != null) 'interest': _encodeInterest(d.interest!),
        },
    ],
    'payments': [
      for (final p in sortedPayments)
        {
          'id': p.id,
          'debtId': p.debtId,
          'amount': p.amount,
          'date': p.date,
          'note': p.note,
          'createdAt': p.createdAt,
        },
    ],
    // `EC-02` of `BF-EXP-01` — the payee account travels with the book.
    // Omitting it would mean a user who restores still has to retype their own
    // account number, which is the exact digit `BF-SET-03` exists to protect.
    'settings': {
      'themeMode': settings.themeMode.name,
      'currencyCode': settings.currencyCode,
      // Written only when on, so a book that never touched it is the bytes it was.
      if (settings.showInterestDecimals) 'showInterestDecimals': true,
      'payee': settings.payee == null
          ? null
          : {
              'bankBin': settings.payee!.bankBin,
              'accountNumber': settings.payee!.accountNumber,
              'holderName': settings.payee!.holderName,
            },
    },
  };

  // Indented rather than compact. The file is something a user keeps for years
  // and may one day open in a text editor to check it is not empty; two spaces
  // buy that for a few percent of size.
  return const JsonEncoder.withIndent('  ').convert(map);
}

// ---------------------------------------------------------------------------
// Decode
// ---------------------------------------------------------------------------

/// Validates [text] completely and returns its contents, or throws
/// [BackupError].
///
/// **Nothing partial ever comes out of here** (`BR-32`). Either the whole file
/// is good, or the caller gets an error and the book is untouched. A half-old,
/// half-new ledger is a state nobody can unpick: the user cannot tell what they
/// lost or what they gained.
BackupData decodeBackup(String text) {
  final Object? root;
  try {
    root = jsonDecode(text);
  } on FormatException {
    // Covers a truncated download and a copy that stopped halfway (`EC-08`).
    // Safe by construction: nothing has been written.
    throw const BackupError(
      'File này không đọc được — có thể đã bị cắt ngang lúc tải hoặc sao chép.',
    );
  }

  if (root is! Map<String, Object?>) {
    throw const BackupError('Đây không phải file sao lưu của Sổ Ghi Nợ.');
  }

  // `EC-01` — refuse another app's JSON before looking at anything else, so the
  // message is about the file rather than about a missing field.
  if (root['app'] != backupAppId) {
    throw const BackupError('Đây không phải file sao lưu của Sổ Ghi Nợ.');
  }

  final format = root['format'];
  if (format is! int) {
    throw const BackupError(
      'File sao lưu thiếu thông tin phiên bản định dạng.',
    );
  }
  // `EC-03` — a file from a newer build. Refusing beats guessing: guessing
  // silently drops the fields this version does not know about, and the user
  // would only find out much later.
  if (format > backupFormatVersion) {
    throw BackupError(
      'File này được tạo bởi bản app mới hơn (định dạng $format, bản này đọc '
      'được tới $backupFormatVersion). Cập nhật app rồi thử lại.',
    );
  }

  final contacts = _decodeContacts(_list(root, 'contacts'));
  final debts = _decodeDebts(_list(root, 'debts'));
  final payments = _decodePayments(_list(root, 'payments'));

  _checkReferences(contacts: contacts, debts: debts, payments: payments);

  return (
    contacts: contacts,
    debts: debts,
    payments: payments,
    settings: _decodeSettings(root['settings']),
    exportedAt: root['exportedAt'] is int ? root['exportedAt'] as int : null,
  );
}

List<Map<String, Object?>> _list(Map<String, Object?> root, String key) {
  final value = root[key] ?? const [];
  if (value is! List) {
    throw BackupError('Mục "$key" trong file sao lưu không đúng định dạng.');
  }
  return [
    for (final (index, row) in value.indexed)
      if (row is Map<String, Object?>)
        row
      else
        throw BackupError('Dòng ${index + 1} của "$key" không đúng định dạng.'),
  ];
}

List<Contact> _decodeContacts(List<Map<String, Object?>> rows) {
  final seen = <int>{};
  return [
    for (final (index, row) in rows.indexed)
      () {
        final where = 'đối tác dòng ${index + 1}';
        final id = _requireId(row['id'], where, seen);
        return Contact(
          id: id,
          name: _requireText(row['name'], 'tên', where),
          phone: _optionalText(row['phone']),
          note: _optionalText(row['note']),
          colorIndex: row['colorIndex'] is int ? row['colorIndex'] as int : 0,
          createdAt: _requireMillis(row['createdAt'], where),
        );
      }(),
  ];
}

List<Debt> _decodeDebts(List<Map<String, Object?>> rows) {
  final seen = <int>{};
  return [
    for (final (index, row) in rows.indexed)
      () {
        final where = 'khoản nợ dòng ${index + 1}';
        final debt = Debt(
          id: _requireId(row['id'], where, seen),
          contactId: _requireRef(row['contactId'], 'đối tác', where),
          direction: switch (row['direction']) {
            'lend' => DebtDirection.lend,
            'borrow' => DebtDirection.borrow,
            // `BR-03` again: there is no third value and no default. Guessing a
            // direction would flip who owes whom.
            _ => throw BackupError('Chiều nợ của $where không hợp lệ.'),
          },
          principal: _requireMoney(row['principal'], 'số tiền gốc', where),
          date: _requireDate(row['date'], 'ngày phát sinh', where),
          // `BR-11` — no due date is a normal, common value. Absent stays absent;
          // inventing one would invent overdue debts.
          dueDate: _optionalDate(row['dueDate'], where),
          note: _optionalText(row['note']),
          createdAt: _requireMillis(row['createdAt'], where),
          interest: _decodeInterest(row['interest'], where),
        );
        // Two keys that are each fine alone and contradict each other: interest
        // counted from a due date the debt does not have. Refused here, because
        // the balance would refuse later — `interestBalance` throws rather than
        // guess a start date — and "later" is on the overview screen.
        if (debt.interest?.startsFrom == InterestStart.dueDate &&
            debt.dueDate == null) {
          throw BackupError(
            'Lãi của $where tính từ hạn trả nhưng khoản không có hạn trả.',
          );
        }
        return debt;
      }(),
  ];
}

/// The terms of one debt's interest as they go into the file.
///
/// The four advanced keys (`BR-59`, `BR-65`, `BR-66`) are written **only when they
/// differ from the default**, so a debt that never opened the advanced screen is
/// exactly the bytes it was before those keys existed — and a file from before them
/// still reads, every missing key meaning the plain behaviour.
///
/// `backupFormatVersion` stayed at 2 across this addition: no release has ever
/// shipped `format` 2, so there is no older build in the wild that could read a
/// file, ignore a key it does not know and report a different balance. If a build
/// carrying `format` 2 reaches testers before this ships, bump it.
Map<String, Object?> _encodeInterest(InterestTerms t) => {
  'ratePpm': t.ratePpm,
  'rateUnit': t.rateUnit.storageValue,
  'method': t.method.storageValue,
  'termMonths': t.termMonths,
  if (t.compound) 'compound': true,
  if (t.startsFrom != InterestStart.date)
    'startsFrom': t.startsFrom.storageValue,
  if (t.overdueRatePpm != null) 'overdueRatePpm': t.overdueRatePpm,
  if (t.overdueRateUnit != null)
    'overdueRateUnit': t.overdueRateUnit!.storageValue,
};

/// `null` or absent → no interest (every debt in a `format` 1 file). Anything
/// else must be a complete, valid set of terms: a half-read rate would give a
/// debt an interest nobody agreed to, and the balance would be wrong with no
/// error anywhere.
InterestTerms? _decodeInterest(Object? value, String where) {
  if (value == null) return null;
  if (value is! Map<String, Object?>) {
    throw BackupError('Lãi suất của $where không đúng định dạng.');
  }
  final ratePpm = value['ratePpm'];
  if (ratePpm is! int || ratePpm <= 0) {
    throw BackupError('Lãi suất của $where không hợp lệ.');
  }
  final termMonths = value['termMonths'];
  if (termMonths is! int || termMonths < 1) {
    throw BackupError('Kỳ hạn của $where không hợp lệ.');
  }
  final compound = value['compound'];
  if (compound != null && compound is! bool) {
    throw BackupError('Lãi kép của $where không hợp lệ.');
  }
  final startsFrom = switch (value['startsFrom']) {
    null || 'date' => InterestStart.date,
    'due_date' => InterestStart.dueDate,
    _ => throw BackupError('Mốc bắt đầu tính lãi của $where không hợp lệ.'),
  };
  final overdueRate = value['overdueRatePpm'];
  if (overdueRate != null && (overdueRate is! int || overdueRate <= 0)) {
    throw BackupError('Lãi suất quá hạn của $where không hợp lệ.');
  }
  final overdueUnit = switch (value['overdueRateUnit']) {
    null => null,
    'month' => InterestRateUnit.month,
    'year' => InterestRateUnit.year,
    _ => throw BackupError('Đơn vị lãi quá hạn của $where không hợp lệ.'),
  };

  try {
    return InterestTerms(
      ratePpm: ratePpm,
      rateUnit: switch (value['rateUnit']) {
        'month' => InterestRateUnit.month,
        'year' => InterestRateUnit.year,
        _ => throw BackupError('Đơn vị lãi suất của $where không hợp lệ.'),
      },
      method: switch (value['method']) {
        'declining' => InterestMethod.declining,
        'fixed' => InterestMethod.fixed,
        _ => throw BackupError('Cách tính lãi của $where không hợp lệ.'),
      },
      termMonths: termMonths,
      compound: compound == true,
      startsFrom: startsFrom,
      overdueRatePpm: overdueRate as int?,
      overdueRateUnit: overdueUnit,
    );
  } on AssertionError {
    // Each field is fine alone but the combination has no meaning — compound with
    // a fixed method, an overdue rate on interest that starts from the due date, a
    // rate without its unit. Refused as a corrupt file, not left to crash later.
    throw BackupError('Điều khoản lãi của $where tự mâu thuẫn.');
  }
}

List<Payment> _decodePayments(List<Map<String, Object?>> rows) {
  final seen = <int>{};
  return [
    for (final (index, row) in rows.indexed)
      () {
        final where = 'lần trả dòng ${index + 1}';
        return Payment(
          id: _requireId(row['id'], where, seen),
          debtId: _requireRef(row['debtId'], 'khoản nợ', where),
          amount: _requireMoney(row['amount'], 'số tiền', where),
          date: _requireDate(row['date'], 'ngày trả', where),
          note: _optionalText(row['note']),
          createdAt: _requireMillis(row['createdAt'], where),
        );
      }(),
  ];
}

AppSettings _decodeSettings(Object? value) {
  if (value is! Map<String, Object?>) return const AppSettings();

  final payee = value['payee'];
  return AppSettings.fromRows({
    AppSettings.keyThemeMode: _optionalText(value['themeMode']),
    AppSettings.keyCurrencyCode: _optionalText(value['currencyCode']),
    // A display preference, so anything that is not a plain `true` reads as off
    // rather than rejecting a whole backup over it.
    AppSettings.keyShowInterestDecimals: value['showInterestDecimals'] == true
        ? 'true'
        : 'false',
    if (payee is Map<String, Object?>) ...{
      PayeeAccount.keyBankBin: _optionalText(payee['bankBin']),
      PayeeAccount.keyAccountNumber: _optionalText(payee['accountNumber']),
      PayeeAccount.keyHolderName: _optionalText(payee['holderName']),
    },
  });
}

/// Every debt points at a contact in the file, and every payment at a debt.
///
/// `EC-05` / `EC-06` — a dangling row rejects the **whole** file rather than
/// being dropped. Dropping a payment changes a debt's balance, and the user
/// would never be told: they would just find a different number than the one
/// they backed up.
void _checkReferences({
  required List<Contact> contacts,
  required List<Debt> debts,
  required List<Payment> payments,
}) {
  final contactIds = {for (final c in contacts) c.id};
  for (final debt in debts) {
    if (!contactIds.contains(debt.contactId)) {
      throw BackupError(
        'Khoản nợ #${debt.id} trỏ tới một đối tác không có trong file.',
      );
    }
  }

  final debtIds = {for (final d in debts) d.id};
  for (final payment in payments) {
    if (!debtIds.contains(payment.debtId)) {
      throw BackupError(
        'Lần trả #${payment.id} trỏ tới một khoản nợ không có trong file.',
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Field helpers
// ---------------------------------------------------------------------------

int _requireId(Object? value, String where, Set<int> seen) {
  if (value is! int || value <= 0) {
    throw BackupError('Mã của $where không hợp lệ.');
  }
  if (!seen.add(value)) {
    // Two rows with one id: after import one would overwrite the other, so the
    // restored book would be quietly smaller than the file.
    throw BackupError('Mã $value bị trùng ở $where.');
  }
  return value;
}

int _requireRef(Object? value, String what, String where) {
  if (value is! int || value <= 0) {
    throw BackupError('$where thiếu mã $what hợp lệ.');
  }
  return value;
}

/// A money field: **`int` only**.
///
/// `BR-33`. `jsonDecode` returns a `double` for `1000.5` *and* for `1000.0`, so
/// this single type check catches both — and both are rejected, `.0` included.
/// Rounding at restore time would change the user's money at the exact moment
/// they trust most that it is being preserved.
int _requireMoney(Object? value, String what, String where) {
  if (value is double) {
    throw BackupError(
      '$what của $where có phần thập phân ($value). Tiền trong sổ này là số '
      'nguyên đồng, và app không tự làm tròn.',
    );
  }
  if (value is! int) {
    throw BackupError('$what của $where không phải một con số.');
  }
  // `BR-02` — zero and negative are corrupt, not "the other direction"
  // (`BR-03`).
  if (value <= 0) {
    throw BackupError('$what của $where phải là số dương, đang là $value.');
  }
  return value;
}

int _requireMillis(Object? value, String where) {
  if (value is! int) {
    throw BackupError('Thời điểm tạo của $where không hợp lệ.');
  }
  return value;
}

String _requireText(Object? value, String what, String where) {
  if (value is! String || value.trim().isEmpty) {
    throw BackupError('$where thiếu $what.');
  }
  return value;
}

/// `null` for anything absent, empty or not a string — never a partial value.
String? _optionalText(Object? value) {
  if (value is! String) return null;
  return value.isEmpty ? null : value;
}

final RegExp _storageDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// `BR-12` / project rule 12 — dates are stored as `yyyy-MM-dd`, and there is no
/// third representation. A date in any other shape would compare wrong against
/// every other date in the book, which is how a debt becomes overdue by accident.
String _requireDate(Object? value, String what, String where) {
  final text = _requireText(value, what, where);
  if (!_storageDate.hasMatch(text)) {
    throw BackupError(
      '$what của $where phải dạng yyyy-MM-dd, đang là "$text".',
    );
  }
  return text;
}

String? _optionalDate(Object? value, String where) {
  if (value == null) return null;
  if (value is String && value.isEmpty) return null;
  return _requireDate(value, 'hạn trả', where);
}
