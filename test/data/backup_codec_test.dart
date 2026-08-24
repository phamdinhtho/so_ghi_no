import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/backup/backup_codec.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payee_account.dart';
import 'package:so_ghi_no/data/models/payment.dart';

/// The file boundary is where this app's money is least protected.
///
/// Everywhere else, an amount is an `int` the type system guarantees. In a file
/// it is whatever somebody put there, and `jsonDecode` will happily hand back a
/// `double`. So the assertions here are mostly about **refusing** things:
/// decimals, zeroes, dangling references, another app's file. Each one is a way
/// a restore could quietly change what the user is owed.
void main() {
  const anhBa = Contact(
    id: 1,
    name: 'Anh Ba',
    phone: '0900000000',
    note: 'bạn cùng lớp',
    colorIndex: 2,
    createdAt: 1700000000000,
  );

  const chiTu = Contact(id: 2, name: 'Chị Tư', colorIndex: 0, createdAt: 1);

  const lend = Debt(
    id: 10,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    dueDate: '2026-09-01',
    note: 'cho vay mua xe',
    createdAt: 1700000000001,
  );

  const borrow = Debt(
    id: 11,
    contactId: 2,
    direction: DebtDirection.borrow,
    principal: 500000,
    date: '2026-08-05',
    createdAt: 1700000000002,
  );

  const paid = Payment(
    id: 100,
    debtId: 10,
    amount: 600000,
    date: '2026-08-10',
    note: 'chuyển khoản',
    createdAt: 1700000000003,
  );

  const settings = AppSettings(
    themeMode: ThemeMode.dark,
    currencyCode: 'VND',
    payee: PayeeAccount(
      bankBin: '970436',
      accountNumber: '10234567890',
      holderName: 'Phạm Đình Thọ',
    ),
  );

  String encodeAll({
    List<Contact> contacts = const [anhBa, chiTu],
    List<Debt> debts = const [lend, borrow],
    List<Payment> payments = const [paid],
    AppSettings config = settings,
  }) => encodeBackup(
    contacts: contacts,
    debts: debts,
    payments: payments,
    settings: config,
    exportedAt: 1756000000000,
  );

  /// Encodes, then edits one field of the JSON, then decodes. The way to test a
  /// hostile file without hand-writing a whole one for every case.
  BackupData decodeWith(void Function(Map<String, Object?> root) mutate) {
    final root = jsonDecode(encodeAll()) as Map<String, Object?>;
    mutate(root);
    return decodeBackup(jsonEncode(root));
  }

  Matcher throwsBackupError([Pattern? messageContains]) => throwsA(
    isA<BackupError>().having(
      (e) => e.message,
      'message',
      messageContains == null ? isNotEmpty : contains(messageContains),
    ),
  );

  group('round trip', () {
    test('every stored field comes back identical', () {
      final data = decodeBackup(encodeAll());

      expect(data.contacts, [anhBa, chiTu]);
      expect(data.debts, [lend, borrow]);
      expect(data.payments, [paid]);
      expect(data.settings, settings);
      expect(data.exportedAt, 1756000000000);
    });

    test('AC-EXP-01-06 — a note with commas, quotes and newlines survives', () {
      // The concrete reason this file is JSON and not CSV. A note like this is
      // exactly what CSV escaping mangles, and it mangles it **silently**: the
      // file still parses, the note is just different.
      const nasty = 'trả 1 phần, "đã hẹn"\nlần sau: 500k\tghi chú\\đặc biệt';
      final data = decodeBackup(
        encodeAll(payments: [paid.copyWith(note: nasty)]),
      );

      expect(data.payments.single.note, nasty);
    });

    test('an empty book round-trips as an empty book', () {
      // `AC-EXP-01-07` on the way out, `EC-07` on the way in. Valid, and the
      // riskiest valid file there is — which is why the counts must be shown
      // before anyone confirms an import.
      final data = decodeBackup(
        encodeAll(
          contacts: const [],
          debts: const [],
          payments: const [],
          config: const AppSettings(),
        ),
      );

      expect(data.contacts, isEmpty);
      expect(data.debts, isEmpty);
      expect(data.payments, isEmpty);
      expect(data.settings.payee, isNull);
    });

    test(
      'AC-EXP-01-05 — direction is a field, every amount stays positive',
      () {
        final root = jsonDecode(encodeAll()) as Map<String, Object?>;
        final debts = (root['debts']! as List).cast<Map<String, Object?>>();

        expect(debts.map((d) => d['direction']), ['lend', 'borrow']);
        // `BR-03`: no negative amount encodes "the other direction".
        for (final d in debts) {
          expect(d['principal'], isA<int>());
          expect(d['principal'] as int, greaterThan(0));
        }
      },
    );

    test('AC-EXP-01-04 — the payee account travels with the book', () {
      final data = decodeBackup(encodeAll());
      expect(data.settings.payee?.bankBin, '970436');
      expect(data.settings.payee?.accountNumber, '10234567890');
      expect(data.settings.payee?.holderName, 'Phạm Đình Thọ');
    });

    test('a book with no payee account round-trips with none', () {
      final data = decodeBackup(
        encodeAll(config: const AppSettings(currencyCode: 'VND')),
      );
      expect(data.settings.payee, isNull);
    });

    test('AC-EXP-01-03 — no derived value is written at all', () {
      // `EC-01` / `BR-18`. If any of these ever appear, a restored book could
      // disagree with the file it came from.
      final text = encodeAll();
      for (final banned in [
        'remaining',
        'status',
        'isOverdue',
        'daysOverdue',
        'paid',
        'totalReceivable',
        'balance',
      ]) {
        expect(text.contains('"$banned"'), isFalse, reason: banned);
      }
    });

    test('rows are written in id order, whatever order they arrive in', () {
      // The file is a canonical form of the book, so two exports of the same
      // data are the same bytes even if a screen changed how it sorts. That is
      // what lets a user diff two backups, and what lets the repository test
      // compare whole strings instead of field by field.
      final forward = encodeAll(contacts: const [anhBa, chiTu]);
      final reversed = encodeAll(contacts: const [chiTu, anhBa]);

      expect(reversed, forward);
      expect(decodeBackup(reversed).contacts.map((c) => c.id), [1, 2]);
    });

    test('a missing due date stays missing', () {
      // `BR-11` — never defaulted, because a default invents overdue debts.
      // `payments` cleared as well: the only payment in the fixture points at
      // `lend`, so leaving it in would trip the dangling-reference check
      // instead of testing the due date.
      final data = decodeBackup(
        encodeAll(debts: const [borrow], payments: const []),
      );
      expect(data.debts.single.dueDate, isNull);
    });
  });

  group('BR-33 — tiền phải là số nguyên đồng', () {
    test('rejects a decimal amount, and says so in the message', () {
      expect(
        () => decodeWith((root) {
          final row = (root['payments']! as List).first as Map<String, Object?>;
          row['amount'] = 600000.5;
        }),
        throwsBackupError('thập phân'),
      );
    });

    test('rejects a .0 double too — no silent rounding', () {
      // The subtle half of `BR-33`. `jsonDecode` gives a `double` for `600000.0`
      // just as it does for `600000.5`, and accepting the first would mean the
      // codec's tolerance depends on how some other tool wrote the file.
      expect(
        () => decodeWith((root) {
          final row = (root['payments']! as List).first as Map<String, Object?>;
          row['amount'] = 600000.0;
        }),
        throwsBackupError('thập phân'),
      );
    });

    test('rejects a decimal principal', () {
      expect(
        () => decodeWith((root) {
          final row = (root['debts']! as List).first as Map<String, Object?>;
          row['principal'] = 1000000.25;
        }),
        throwsBackupError('thập phân'),
      );
    });

    test('BR-02 — rejects zero and negative amounts', () {
      for (final bad in [0, -1, -600000]) {
        expect(
          () => decodeWith((root) {
            final row =
                (root['payments']! as List).first as Map<String, Object?>;
            row['amount'] = bad;
          }),
          throwsBackupError('dương'),
          reason: '$bad',
        );
      }
    });

    test('BR-03 — a negative principal is corrupt, not a reversed debt', () {
      expect(
        () => decodeWith((root) {
          final row = (root['debts']! as List).first as Map<String, Object?>;
          row['principal'] = -1000000;
        }),
        throwsBackupError('dương'),
      );
    });

    test('rejects an amount that is text', () {
      expect(
        () => decodeWith((root) {
          final row = (root['payments']! as List).first as Map<String, Object?>;
          row['amount'] = '600000';
        }),
        throwsBackupError(),
      );
    });
  });

  group('EC-05 / EC-06 — tham chiếu treo thì từ chối CẢ file', () {
    test('a payment pointing at a missing debt rejects everything', () {
      // Not "drop that row". Dropping a payment changes a debt's balance, and
      // the user is never told — they just find a different number than the one
      // they backed up.
      expect(
        () => decodeWith((root) {
          final row = (root['payments']! as List).first as Map<String, Object?>;
          row['debtId'] = 999;
        }),
        throwsBackupError('không có trong file'),
      );
    });

    test('a debt pointing at a missing contact rejects everything', () {
      expect(
        () => decodeWith((root) {
          final row = (root['debts']! as List).first as Map<String, Object?>;
          row['contactId'] = 999;
        }),
        throwsBackupError('không có trong file'),
      );
    });

    test('payments listed before their debt are still fine', () {
      // Order in the file must not matter — references are checked against the
      // whole set, not as the rows stream past.
      final data = decodeBackup(
        encodeAll(debts: const [borrow, lend], payments: const [paid]),
      );
      expect(data.payments.single.debtId, 10);
    });
  });

  group('EC-01 / EC-03 — file lạ và file mới hơn', () {
    test('another app JSON is refused by name, not by parser error', () {
      expect(
        () => decodeBackup('{"app":"other_app","format":1}'),
        throwsBackupError('không phải file sao lưu'),
      );
    });

    test('a bare JSON object with no marker is refused', () {
      expect(() => decodeBackup('{}'), throwsBackupError('không phải file'));
    });

    test('a JSON array is refused', () {
      expect(() => decodeBackup('[1,2,3]'), throwsBackupError());
    });

    test('EC-08 — truncated text is refused, and nothing is partial', () {
      final full = encodeAll();
      expect(
        () => decodeBackup(full.substring(0, full.length ~/ 2)),
        throwsBackupError('cắt ngang'),
      );
    });

    test('a file from a newer format tells the user to update', () {
      expect(
        () => decodeWith((root) => root['format'] = backupFormatVersion + 1),
        throwsBackupError('Cập nhật app'),
      );
    });

    test('the current format is accepted', () {
      expect(decodeBackup(encodeAll()).contacts, isNotEmpty);
    });
  });

  group('EC-02 — giá trị dẫn xuất trong file bị BỎ QUA', () {
    test('a hand-added "remaining" cannot redefine what is owed', () {
      // Someone edits the file and writes remaining: 0 on a debt that has
      // 400.000 left. Trusting that would let a text editor decide how much a
      // person owes.
      final data = decodeWith((root) {
        final row = (root['debts']! as List).first as Map<String, Object?>;
        row['remaining'] = 0;
        row['status'] = 'settled';
        row['paid'] = 999999;
      });

      final debt = data.debts.firstWhere((d) => d.id == 10);
      expect(debt.principal, 1000000);
      // The payments are what survive — status gets recomputed from them.
      expect(data.payments.single.amount, 600000);
    });

    test('unknown fields do not break the file', () {
      final data = decodeWith((root) {
        root['somethingFromTheFuture'] = {'a': 1};
        final row = (root['contacts']! as List).first as Map<String, Object?>;
        row['nickname'] = 'Ba';
      });
      expect(data.contacts.first.name, 'Anh Ba');
    });
  });

  group('EC-09 / BR-06 — trùng tên là hợp lệ', () {
    test('two contacts with the same name import as two people', () {
      // And this is exactly why import cannot merge (`BR-30`): "is this the same
      // person" has no answer.
      final data = decodeBackup(
        encodeAll(
          contacts: [anhBa, anhBa.copyWith(id: 3)],
          debts: const [lend],
          payments: const [paid],
        ),
      );

      expect(data.contacts, hasLength(2));
      expect(data.contacts.map((c) => c.name), ['Anh Ba', 'Anh Ba']);
      expect(data.contacts.map((c) => c.id), [1, 3]);
    });

    test('two rows sharing one id are refused', () {
      // Same name is fine; same id is not. After import one would overwrite the
      // other, so the restored book would be quietly smaller than the file.
      expect(
        () => decodeBackup(
          encodeAll(
            contacts: [anhBa, anhBa],
            debts: const [],
            payments: const [],
          ),
        ),
        throwsBackupError('trùng'),
      );
    });
  });

  group('trường bắt buộc và định dạng ngày', () {
    test('a contact with no name is refused', () {
      expect(
        () => decodeWith((root) {
          final row = (root['contacts']! as List).first as Map<String, Object?>;
          row['name'] = '  ';
        }),
        throwsBackupError('tên'),
      );
    });

    test('an unknown direction is refused rather than defaulted', () {
      // Defaulting would flip who owes whom on that row.
      expect(
        () => decodeWith((root) {
          final row = (root['debts']! as List).first as Map<String, Object?>;
          row['direction'] = 'giữa';
        }),
        throwsBackupError('Chiều nợ'),
      );
    });

    test('a date not in yyyy-MM-dd is refused', () {
      for (final bad in ['01/08/2026', '2026-8-1', '2026-08-01T00:00:00']) {
        expect(
          () => decodeWith((root) {
            final row = (root['debts']! as List).first as Map<String, Object?>;
            row['date'] = bad;
          }),
          throwsBackupError('yyyy-MM-dd'),
          reason: bad,
        );
      }
    });

    test('a malformed due date is refused, but an absent one is fine', () {
      expect(
        () => decodeWith((root) {
          final row = (root['debts']! as List).first as Map<String, Object?>;
          row['dueDate'] = 'tháng sau';
        }),
        throwsBackupError('yyyy-MM-dd'),
      );

      final data = decodeWith((root) {
        final row = (root['debts']! as List).first as Map<String, Object?>;
        row['dueDate'] = null;
      });
      expect(data.debts.first.dueDate, isNull);
    });

    test('a missing list is treated as empty, not as an error', () {
      // A file written by a build that had no payments table yet must still
      // restore its contacts.
      final data = decodeWith((root) => root.remove('payments'));
      expect(data.payments, isEmpty);
      expect(data.contacts, hasLength(2));
    });

    test('a list that is not a list is refused', () {
      expect(
        () => decodeWith((root) => root['contacts'] = 'Anh Ba'),
        throwsBackupError('không đúng định dạng'),
      );
    });
  });
}
