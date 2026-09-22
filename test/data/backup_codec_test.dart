import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/backup/backup_codec.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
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

  group('BF-DEBT-04 — lãi suất trong file sao lưu (format 2)', () {
    const withInterest = Debt(
      id: 12,
      contactId: 1,
      direction: DebtDirection.lend,
      principal: 10000000,
      date: '2026-09-21',
      dueDate: '2027-09-21',
      createdAt: 1700000000004,
      interest: InterestTerms(
        ratePpm: 27800,
        rateUnit: InterestRateUnit.month,
        method: InterestMethod.fixed,
        termMonths: 12,
      ),
    );

    test(
      'khoản có lãi: khứ hồi giữ đủ điều khoản, khoản không lãi vẫn null',
      () {
        final data = decodeBackup(encodeAll(debts: const [lend, withInterest]));

        expect(data.debts, [lend, withInterest]);
        expect(data.debts.first.interest, isNull);
      },
    );

    test('khoản không lãi KHÔNG có khoá interest — cùng byte với format 1', () {
      final root =
          jsonDecode(encodeAll(debts: const [lend])) as Map<String, Object?>;
      final debt = (root['debts']! as List).single as Map<String, Object?>;

      expect(debt.containsKey('interest'), isFalse);
      expect(root['format'], 2);
    });

    test(
      'file format 1 (không có lãi) vẫn nhập được — mọi khoản thành không lãi',
      () {
        final data = decodeWith((root) => root['format'] = 1);

        expect(data.debts, [lend, borrow]);
        expect(data.debts.every((d) => d.interest == null), isTrue);
      },
    );

    test('lãi có trong file thì lãi TÍCH LUỸ không có trong file (BR-55)', () {
      final root =
          jsonDecode(encodeAll(debts: const [withInterest]))
              as Map<String, Object?>;
      final interest =
          ((root['debts']! as List).single as Map<String, Object?>)['interest']
              as Map<String, Object?>;

      expect(interest.keys.toSet(), {
        'ratePpm',
        'rateUnit',
        'method',
        'termMonths',
      });
    });

    test('điều khoản hỏng thì từ chối CẢ file, không đoán lãi', () {
      Map<String, Object?> interestOf(Map<String, Object?> root) =>
          ((root['debts']! as List).first as Map<String, Object?>)['interest']
              as Map<String, Object?>;

      void corrupt(void Function(Map<String, Object?> interest) change) {
        expect(() {
          final root =
              jsonDecode(encodeAll(debts: const [withInterest]))
                  as Map<String, Object?>;
          change(interestOf(root));
          decodeBackup(jsonEncode(root));
        }, throwsBackupError());
      }

      corrupt((i) => i['ratePpm'] = 0);
      corrupt((i) => i['ratePpm'] = -5);
      corrupt((i) => i['ratePpm'] = 2.5);
      corrupt((i) => i['rateUnit'] = 'week');
      corrupt((i) => i['method'] = 'compound');
      corrupt((i) => i['termMonths'] = 0);
      corrupt((i) => i.remove('termMonths'));
    });

    test('interest không phải object thì bị từ chối', () {
      expect(
        () => decodeWith((root) {
          (root['debts']! as List<Object?>)
                  .cast<Map<String, Object?>>()
                  .first['interest'] =
              'cao';
        }),
        throwsBackupError('không đúng định dạng'),
      );
    });
  });

  group(
    'BF-DEBT-04 lát 2 — tuỳ chọn nâng cao trong file sao lưu (AC-DEBT-04-59)',
    () {
      const advanced = Debt(
        id: 13,
        contactId: 1,
        direction: DebtDirection.lend,
        principal: 10000000,
        date: '2026-06-21',
        dueDate: '2027-06-21',
        createdAt: 1700000000005,
        interest: InterestTerms(
          ratePpm: 27800,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 12,
          compound: true,
          startsFrom: InterestStart.dueDate,
        ),
      );
      const withOverdue = Debt(
        id: 14,
        contactId: 1,
        direction: DebtDirection.borrow,
        principal: 5000000,
        date: '2026-06-21',
        dueDate: '2027-06-21',
        createdAt: 1700000000006,
        interest: InterestTerms(
          ratePpm: 10000,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.fixed,
          termMonths: 6,
          overdueRatePpm: 500000,
          overdueRateUnit: InterestRateUnit.year,
        ),
      );

      Map<String, Object?> interestOf(String json, int index) {
        final root = jsonDecode(json) as Map<String, Object?>;
        final debt = (root['debts']! as List)[index] as Map<String, Object?>;
        return debt['interest']! as Map<String, Object?>;
      }

      test('khứ hồi: kép + từ hạn trả, và lãi quá hạn + cố định + đi vay', () {
        final data = decodeBackup(
          encodeAll(debts: const [advanced, withOverdue], payments: const []),
        );

        expect(data.debts, [advanced, withOverdue]);
      });

      test(
        'khoá mới CHỈ được ghi khi khác mặc định — khoản lát 1 ra đúng byte cũ',
        () {
          const basic = Debt(
            id: 15,
            contactId: 1,
            direction: DebtDirection.lend,
            principal: 1000000,
            date: '2026-06-21',
            createdAt: 1,
            interest: InterestTerms(
              ratePpm: 27800,
              rateUnit: InterestRateUnit.month,
              method: InterestMethod.declining,
              termMonths: 12,
            ),
          );

          final basicKeys = interestOf(encodeAll(debts: const [basic]), 0).keys;
          expect(basicKeys.toSet(), {
            'ratePpm',
            'rateUnit',
            'method',
            'termMonths',
          });

          final advancedKeys = interestOf(
            encodeAll(debts: const [advanced]),
            0,
          ).keys;
          expect(advancedKeys, containsAll(['compound', 'startsFrom']));
          expect(advancedKeys, isNot(contains('overdueRatePpm')));
        },
      );

      test(
        'file thiếu các khoá mới (bản trước lát 2) vẫn nhập được với MẶC ĐỊNH',
        () {
          final data = decodeWith((root) {
            (root['debts']! as List<Object?>)
                .cast<Map<String, Object?>>()
                .first['interest'] = {
              'ratePpm': 27800,
              'rateUnit': 'month',
              'method': 'declining',
              'termMonths': 12,
            };
          });

          final terms = data.debts.first.interest!;
          expect(terms.compound, isFalse);
          expect(terms.startsFrom, InterestStart.date);
          expect(terms.overdueRatePpm, isNull);
        },
      );

      test('giá trị sai từng khoá bị từ chối CẢ file', () {
        void corrupt(void Function(Map<String, Object?> interest) change) {
          expect(() {
            final root =
                jsonDecode(
                      encodeAll(debts: const [withOverdue], payments: const []),
                    )
                    as Map<String, Object?>;
            final debt = (root['debts']! as List).first as Map<String, Object?>;
            change(debt['interest']! as Map<String, Object?>);
            decodeBackup(jsonEncode(root));
          }, throwsBackupError());
        }

        corrupt((i) => i['compound'] = 'yes');
        corrupt((i) => i['startsFrom'] = 'someday');
        corrupt((i) => i['overdueRatePpm'] = 0);
        corrupt((i) => i['overdueRatePpm'] = -5);
        corrupt((i) => i['overdueRatePpm'] = 2.5);
        corrupt((i) => i['overdueRateUnit'] = 'week');
      });

      test(
        'tổ hợp MÂU THUẪN bị từ chối bằng BackupError, không phải AssertionError',
        () {
          // Từng khoá đều hợp lệ khi đứng một mình.
          void expectSelfContradictory(
            void Function(Map<String, Object?> i) change,
          ) {
            expect(() {
              final root =
                  jsonDecode(
                        encodeAll(
                          debts: const [withOverdue],
                          payments: const [],
                        ),
                      )
                      as Map<String, Object?>;
              final debt =
                  (root['debts']! as List).first as Map<String, Object?>;
              change(debt['interest']! as Map<String, Object?>);
              decodeBackup(jsonEncode(root));
            }, throwsBackupError('mâu thuẫn'));
          }

          // Kép + cố định (withOverdue là cố định).
          expectSelfContradictory((i) => i['compound'] = true);
          // Lãi quá hạn + mốc từ hạn trả.
          expectSelfContradictory((i) => i['startsFrom'] = 'due_date');
          // Lãi quá hạn thiếu đơn vị.
          expectSelfContradictory((i) => i.remove('overdueRateUnit'));
        },
      );

      test('lãi tính từ hạn trả mà khoản KHÔNG có hạn trả bị từ chối cả file '
          '(interestBalance sẽ không tính nổi)', () {
        expect(() {
          final root =
              jsonDecode(encodeAll(debts: const [advanced]))
                  as Map<String, Object?>;
          final debt = (root['debts']! as List).first as Map<String, Object?>;
          debt.remove('dueDate');
          decodeBackup(jsonEncode(root));
        }, throwsBackupError('hạn trả'));
      });

      test('mốc từ ngày phát sinh thì không có hạn trả vẫn là bình thường', () {
        final root =
            jsonDecode(
                  encodeAll(debts: const [withOverdue], payments: const []),
                )
                as Map<String, Object?>;
        final debt = (root['debts']! as List).first as Map<String, Object?>;
        debt.remove('dueDate');

        final data = decodeBackup(jsonEncode(root));

        expect(data.debts.single.dueDate, isNull);
        expect(data.debts.single.interest!.startsFrom, InterestStart.date);
      });
    },
  );

  group('công tắc "Hiện 4 số sau dấu phẩy" trong file sao lưu (BR-62)', () {
    Map<String, Object?> settingsOf(String json) =>
        (jsonDecode(json) as Map<String, Object?>)['settings']!
            as Map<String, Object?>;

    test(
      'TẮT (mặc định): không có khoá nào, file y hệt trước khi có công tắc',
      () {
        expect(
          settingsOf(encodeAll()).containsKey('showInterestDecimals'),
          isFalse,
        );
      },
    );

    test('BẬT: ghi khoá và khứ hồi giữ nguyên', () {
      final json = encodeAll(
        config: settings.copyWith(showInterestDecimals: true),
      );

      expect(settingsOf(json)['showInterestDecimals'], isTrue);
      expect(decodeBackup(json).settings.showInterestDecimals, isTrue);
    });

    test('file thiếu khoá (mọi file cũ) đọc ra TẮT', () {
      expect(decodeBackup(encodeAll()).settings.showInterestDecimals, isFalse);
    });

    test(
      'giá trị lạ đọc ra TẮT chứ không từ chối cả file (chỉ là tuỳ chọn hiển thị)',
      () {
        for (final bad in <Object?>['yes', 1, 'true', null, <String>[]]) {
          final data = decodeWith(
            (root) =>
                (root['settings']!
                        as Map<String, Object?>)['showInterestDecimals'] =
                    bad,
          );
          expect(data.settings.showInterestDecimals, isFalse, reason: '$bad');
        }
      },
    );
  });
}
