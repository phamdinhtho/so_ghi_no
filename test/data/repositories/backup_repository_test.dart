import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/backup/backup_codec.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payee_account.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/backup_repository.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Runs against a real in-memory sqflite database, because everything worth
/// catching here is SQL behaviour: whether the delete really cleared the table,
/// whether explicit ids survived the insert, whether the transaction actually
/// rolled back.
///
/// The strongest assertion in the file is the **export → restore → export**
/// round trip. Comparing the two JSON strings checks the codec and the
/// repository against each other in one shot: if either loses a field, changes a
/// relationship or reorders a row, the strings stop matching. No hand-written
/// expectation covers that much.
void main() {
  late AppDatabase db;
  late BackupRepository backup;
  late ContactRepository contacts;
  late DebtRepository debts;
  late PaymentRepository payments;
  late SettingsRepository settings;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    db = AppDatabase(path: inMemoryDatabasePath);
    backup = BackupRepository(db);
    contacts = ContactRepository(db);
    debts = DebtRepository(db);
    payments = PaymentRepository(db);
    settings = SettingsRepository(db);
  });

  tearDown(() => db.close());

  BackupData dataOf({
    List<Contact> contacts = const [],
    List<Debt> debts = const [],
    List<Payment> payments = const [],
    AppSettings config = const AppSettings(),
    int? exportedAt,
  }) => (
    contacts: contacts,
    debts: debts,
    payments: payments,
    settings: config,
    exportedAt: exportedAt,
  );

  const anhBa = Contact(id: 7, name: 'Anh Ba', colorIndex: 2, createdAt: 100);
  const chiTu = Contact(id: 8, name: 'Chị Tư', colorIndex: 0, createdAt: 200);

  const lend = Debt(
    id: 70,
    contactId: 7,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    dueDate: '2026-09-01',
    createdAt: 300,
  );

  const borrow = Debt(
    id: 71,
    contactId: 8,
    direction: DebtDirection.borrow,
    principal: 500000,
    date: '2026-08-05',
    createdAt: 400,
  );

  const paid = Payment(
    id: 700,
    debtId: 70,
    amount: 600000,
    date: '2026-08-10',
    note: 'chuyển khoản',
    createdAt: 500,
  );

  /// Puts a small book in the database the ordinary way, through the feature
  /// repositories — so the "before" state is one the app could really be in.
  Future<void> seedOtherBook() async {
    final person = await contacts.create(name: 'Người cũ', colorIndex: 1);
    final debt = await debts.create(
      contactId: person.id,
      direction: DebtDirection.lend,
      principal: 250000,
      date: '2026-07-01',
    );
    await payments.create(debtId: debt.id, amount: 50000, date: '2026-07-05');
    await settings.save(
      const AppSettings(
        themeMode: ThemeMode.light,
        payee: PayeeAccount(
          bankBin: '970422',
          accountNumber: '111',
          holderName: 'Cũ',
        ),
      ),
    );
  }

  group('restore — BR-30 thay thế, không trộn', () {
    test('AC-EXP-02-02 — the old book is gone, not merged with', () async {
      await seedOtherBook();
      expect(await backup.counts(), (contacts: 1, debts: 1, payments: 1));

      await backup.restore(
        dataOf(
          contacts: [anhBa, chiTu],
          debts: [lend, borrow],
          payments: [paid],
        ),
      );

      // Two contacts, not three. A merge would have kept "Người cũ" — and the
      // file's own contents are the whole point of a restore.
      expect(await backup.counts(), (contacts: 2, debts: 2, payments: 1));
      expect(
        (await contacts.getAll()).map((c) => c.name),
        containsAll(['Anh Ba', 'Chị Tư']),
      );
      expect(
        (await contacts.getAll()).map((c) => c.name),
        isNot(contains('Người cũ')),
      );
    });

    test(
      'AC-EXP-02-01 — restoring into an empty book works the same',
      () async {
        await backup.restore(
          dataOf(contacts: [anhBa], debts: [lend], payments: [paid]),
        );

        expect(await backup.counts(), (contacts: 1, debts: 1, payments: 1));
      },
    );

    test('ids survive, so the relationships survive', () async {
      // The reason ids are written explicitly instead of left to AUTOINCREMENT.
      // Letting SQLite assign new ones keeps every row and loses every link:
      // the payment would point at a debt id that no longer means anything.
      await seedOtherBook();
      await backup.restore(
        dataOf(
          contacts: [anhBa, chiTu],
          debts: [lend, borrow],
          payments: [paid],
        ),
      );

      final restoredDebts = await debts.getAll();
      final restoredPayments = await payments.getAll();

      expect(restoredDebts.map((d) => d.id), containsAll([70, 71]));
      expect(
        restoredDebts.firstWhere((d) => d.id == 70).contactId,
        7,
        reason: 'khoản nợ phải còn trỏ đúng đối tác của nó',
      );
      expect(restoredPayments.single.debtId, 70);
    });

    test('restoring an empty file empties the book', () async {
      // `EC-07`. Valid, destructive, and correct — which is exactly why the
      // confirmation has to show that the incoming count is zero.
      await seedOtherBook();
      await backup.restore(dataOf());

      expect(await backup.counts(), (contacts: 0, debts: 0, payments: 0));
    });

    test('two contacts with the same name both land (BR-06)', () async {
      await backup.restore(dataOf(contacts: [anhBa, anhBa.copyWith(id: 9)]));

      final all = await contacts.getAll();
      expect(all, hasLength(2));
      expect(all.map((c) => c.name), ['Anh Ba', 'Anh Ba']);
    });

    test('restoring twice is idempotent', () async {
      final data = dataOf(
        contacts: [anhBa, chiTu],
        debts: [lend, borrow],
        payments: [paid],
      );
      await backup.restore(data);
      await backup.restore(data);

      // Not doubled. Replace means replace, however many times it runs.
      expect(await backup.counts(), (contacts: 2, debts: 2, payments: 1));
    });
  });

  group('restore — cài đặt', () {
    test('AC-EXP-02-12 — the payee account comes from the file', () async {
      await backup.restore(
        dataOf(
          config: const AppSettings(
            themeMode: ThemeMode.dark,
            payee: PayeeAccount(
              bankBin: '970436',
              accountNumber: '10234567890',
              holderName: 'Phạm Đình Thọ',
            ),
          ),
        ),
      );

      final restored = await settings.load();
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.payee?.accountNumber, '10234567890');
      expect(restored.payee?.holderName, 'Phạm Đình Thọ');
    });

    test('a file with no payee account CLEARS the one already saved', () async {
      // The trap `PayeeAccount.toRows` exists to close. Skipping the keys would
      // leave the old account sitting in the table, so a restore would appear to
      // work and the previous owner's account number would still be in the app.
      await seedOtherBook();
      expect((await settings.load()).payee, isNotNull);

      await backup.restore(dataOf(config: const AppSettings()));

      expect((await settings.load()).payee, isNull);
    });
  });

  group('restore — BR-32 tất cả hoặc không gì', () {
    test('EC-11 — a failure mid-write leaves the OLD book intact', () async {
      await seedOtherBook();
      final before = await backup.counts();
      final settingsBefore = await settings.load();

      // Two rows sharing an id. `decodeBackup` would have refused this file, so
      // reaching the repository takes hand-built data — which is the point: the
      // transaction has to hold even when the layer above it has been bypassed.
      await expectLater(
        backup.restore(dataOf(contacts: [anhBa, anhBa])),
        throwsA(isA<Exception>()),
      );

      // Nothing half-done: the delete that ran first is rolled back too.
      expect(await backup.counts(), before);
      expect((await settings.load()).payee, settingsBefore.payee);
      expect((await contacts.getAll()).single.name, 'Người cũ');
    });
  });

  group('counts', () {
    test('reports zero for an untouched database', () async {
      expect(await backup.counts(), (contacts: 0, debts: 0, payments: 0));
      expect(isEmptyBook(await backup.counts()), isTrue);
    });

    test('counts every table separately', () async {
      await backup.restore(
        dataOf(
          contacts: [anhBa, chiTu],
          debts: [lend, borrow],
          payments: [paid],
        ),
      );

      final counts = await backup.counts();
      expect(counts.contacts, 2);
      expect(counts.debts, 2);
      expect(counts.payments, 1);
      expect(isEmptyBook(counts), isFalse);
    });
  });

  group('vòng tròn đầy đủ: xuất → nhập → xuất', () {
    test('the second export is byte-identical to the first', () async {
      // The assertion that covers the most ground in this whole feature. It ties
      // the codec and the repository together: if either drops a field, renames
      // one, changes a relationship or reorders rows, these strings diverge.
      const config = AppSettings(
        themeMode: ThemeMode.dark,
        currencyCode: 'VND',
        payee: PayeeAccount(
          bankBin: '970436',
          accountNumber: '10234567890',
          holderName: 'Phạm Đình Thọ',
        ),
      );

      final original = encodeBackup(
        contacts: const [anhBa, chiTu],
        debts: const [lend, borrow],
        payments: const [paid],
        settings: config,
        exportedAt: 1756000000000,
      );

      await backup.restore(decodeBackup(original));

      final again = encodeBackup(
        contacts: await contacts.getAll(),
        debts: await debts.getAll(),
        payments: await payments.getAll(),
        settings: await settings.load(),
        exportedAt: 1756000000000,
      );

      expect(again, original);
    });

    test('a note with quotes and newlines survives the whole loop', () async {
      // The CSV argument, proven end to end rather than asserted in the codec
      // alone: through JSON, through SQLite, and back out again.
      const nasty = 'trả 1 phần, "đã hẹn"\nlần sau 500k';
      final original = encodeBackup(
        contacts: const [anhBa],
        debts: const [lend],
        payments: [paid.copyWith(note: nasty)],
        settings: const AppSettings(),
        exportedAt: 1,
      );

      await backup.restore(decodeBackup(original));

      expect((await payments.getAll()).single.note, nasty);
    });

    test(
      'an overpaid debt round-trips as its payments, not as a balance',
      () async {
        // `BR-15` + `EC-01`. The file has no "remaining" in it, so a debt paid
        // 1.2m against 1m comes back as exactly that — and the negative balance is
        // recomputed by `debt_calc`, never restored from anywhere.
        final original = encodeBackup(
          contacts: const [anhBa],
          debts: const [lend],
          payments: const [
            Payment(
              id: 1,
              debtId: 70,
              amount: 700000,
              date: '2026-08-10',
              createdAt: 1,
            ),
            Payment(
              id: 2,
              debtId: 70,
              amount: 500000,
              date: '2026-08-11',
              createdAt: 2,
            ),
          ],
          settings: const AppSettings(),
          exportedAt: 1,
        );

        await backup.restore(decodeBackup(original));

        final restored = await payments.getAll();
        expect(restored.map((p) => p.amount).reduce((a, b) => a + b), 1200000);
        expect(restored, hasLength(2));
      },
    );
  });

  group('BF-DEBT-04 — lãi suất qua sao lưu và khôi phục', () {
    const terms = InterestTerms(
      ratePpm: 27800,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
    );
    final lendWithInterest = lend.copyWith(interest: terms);

    test('xuất → nhập → xuất: khoản có lãi khứ hồi byte-identical', () async {
      final original = encodeBackup(
        contacts: const [anhBa, chiTu],
        debts: [lendWithInterest, borrow],
        payments: const [paid],
        settings: const AppSettings(),
        exportedAt: 1756000000000,
      );

      await backup.restore(decodeBackup(original));

      final again = encodeBackup(
        contacts: await contacts.getAll(),
        debts: await debts.getAll(),
        payments: await payments.getAll(),
        settings: await settings.load(),
        exportedAt: 1756000000000,
      );
      expect(again, original);
      expect((await debts.getById(70))!.interest, terms);
      expect((await debts.getById(71))!.interest, isNull);
    });

    test(
      'khôi phục thay thế, không trộn: lãi của sổ cũ biến mất (BR-30)',
      () async {
        final person = await contacts.create(name: 'Người cũ', colorIndex: 1);
        await debts.create(
          contactId: person.id,
          direction: DebtDirection.lend,
          principal: 250000,
          date: '2026-07-01',
          interest: terms,
        );
        final rowsBefore = await (await db.database).query('interest_terms');
        expect(rowsBefore, hasLength(1));

        // Nhập một file KHÔNG có khoản nào: sổ trống, và bảng lãi cũng trống —
        // không dòng lãi mồ côi treo vào id khoản mà file mới có thể dùng lại.
        await backup.restore(dataOf());

        expect(await (await db.database).query('interest_terms'), isEmpty);
      },
    );

    test('file format 1 khôi phục được, không tạo dòng lãi nào', () async {
      final v1 = encodeBackup(
        contacts: const [anhBa, chiTu],
        debts: const [lend, borrow],
        payments: const [paid],
        settings: const AppSettings(),
        exportedAt: 1,
      ).replaceFirst('"format": 2', '"format": 1');
      expect(v1, contains('"format": 1'));

      await backup.restore(decodeBackup(v1));

      expect(await debts.getAll(), hasLength(2));
      expect(await (await db.database).query('interest_terms'), isEmpty);
    });
  });

  group('BF-DEBT-04 lát 2 — tuỳ chọn nâng cao qua sao lưu và khôi phục', () {
    final advanced = lend.copyWith(
      interest: const InterestTerms(
        ratePpm: 27800,
        rateUnit: InterestRateUnit.month,
        method: InterestMethod.declining,
        termMonths: 12,
        compound: true,
        startsFrom: InterestStart.dueDate,
      ),
    );
    final overdue = borrow.copyWith(
      interest: const InterestTerms(
        ratePpm: 10000,
        rateUnit: InterestRateUnit.month,
        method: InterestMethod.fixed,
        termMonths: 6,
        overdueRatePpm: 500000,
        overdueRateUnit: InterestRateUnit.year,
      ),
    );

    test(
      'xuất → nhập → xuất: kép + từ hạn trả và lãi quá hạn khứ hồi byte-identical',
      () async {
        final original = encodeBackup(
          contacts: const [anhBa, chiTu],
          debts: [advanced, overdue],
          payments: const [paid],
          settings: const AppSettings(),
          exportedAt: 1756000000000,
        );

        await backup.restore(decodeBackup(original));

        final again = encodeBackup(
          contacts: await contacts.getAll(),
          debts: await debts.getAll(),
          payments: await payments.getAll(),
          settings: await settings.load(),
          exportedAt: 1756000000000,
        );
        expect(again, original);
        expect((await debts.getById(70))!.interest!.compound, isTrue);
        expect((await debts.getById(71))!.interest!.overdueRatePpm, 500000);
      },
    );
  });
}
