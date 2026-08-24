import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/backup/backup_codec.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';

/// Writes the three backup files used to exercise `BF-EXP-02` on a device.
///
/// Run through `flutter test`, not `dart run`: `AppSettings` reaches
/// `flutter/material.dart` for `ThemeMode`, which pulls in `dart:ui`, which the
/// plain VM does not have. Same reason `tool/generate_app_icon.dart` is a test.
///
///     flutter test tool/gen_backup_fixtures.dart
void main() {
  test('write fixtures', () {
    final valid = encodeBackup(
      contacts: const [
        Contact(
          id: 1,
          name: 'Chị Tư',
          phone: '0911222333',
          colorIndex: 3,
          createdAt: 1,
        ),
        Contact(
          id: 2,
          name: 'Chú Năm',
          note: 'nhà kế bên',
          colorIndex: 5,
          createdAt: 2,
        ),
      ],
      debts: const [
        Debt(
          id: 1,
          contactId: 1,
          direction: DebtDirection.lend,
          principal: 2500000,
          date: '2026-06-01',
          dueDate: '2026-07-01',
          note: 'vay sửa nhà',
          createdAt: 3,
        ),
        Debt(
          id: 2,
          contactId: 2,
          direction: DebtDirection.borrow,
          principal: 800000,
          date: '2026-07-15',
          createdAt: 4,
        ),
      ],
      payments: const [
        Payment(
          id: 1,
          debtId: 1,
          amount: 1000000,
          date: '2026-06-20',
          note: 'trả 1 phần, "đã hẹn"\nlần sau 500k',
          createdAt: 5,
        ),
      ],
      settings: const AppSettings(currencyCode: 'VND'),
      exportedAt: 1750000000000,
    );
    File('valid.json').writeAsStringSync(valid);

    // `BR-33` — one decimal amount must reject the whole file.
    final decimal = jsonDecode(valid) as Map<String, Object?>;
    ((decimal['payments']! as List).first as Map<String, Object?>)['amount'] =
        1000000.5;
    File('decimal.json').writeAsStringSync(jsonEncode(decimal));

    // `EC-01` — another app's JSON.
    File(
      'foreign.json',
    ).writeAsStringSync(jsonEncode({'app': 'other_notes_app', 'format': 1}));
  });
}
