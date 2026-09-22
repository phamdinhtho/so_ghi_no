import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';

/// `DebtRepository.deleteMany` — `BF-DEBT-05`, `BR-51`.
///
/// Real in-memory sqflite, not a mock: what can go wrong here is SQL — an `IN`
/// clause built wrong, payments left behind, a chunk boundary that drops the
/// 501st id — and a mocked database would hide every one of those.
///
/// ⚠️ What this file does **not** prove: that a failure mid-transaction rolls the
/// earlier statements back. sqflite ffi gives no clean way to make the third
/// statement of a transaction fail without mocking `Database` itself, which
/// would test the mock. All-or-nothing rests on `db.transaction`; the user-facing
/// consequence (nothing deleted, selection kept) is pinned at the screen level in
/// `test/features/delete_settled/delete_settled_flow_test.dart`.
void main() {
  late AppDatabase db;
  late ContactRepository contacts;
  late DebtRepository debts;
  late PaymentRepository payments;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    db = AppDatabase(path: inMemoryDatabasePath);
    contacts = ContactRepository(db);
    debts = DebtRepository(db);
    payments = PaymentRepository(db);
  });

  tearDown(() => db.close());

  Future<Debt> debtFor(
    int contactId, {
    DebtDirection direction = DebtDirection.lend,
    int principal = 100000,
  }) => debts.create(
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-09-01',
  );

  Future<List<int>> debtIds() async =>
      (await debts.getAll()).map((d) => d.id).toList();

  group('deleteMany — xoá đúng khoản và mọi lần trả của chúng (BR-51)', () {
    test('xoá các khoản được chọn KÈM lần trả của chúng', () async {
      final nam = await contacts.create(name: 'Nam', colorIndex: 0);
      final lend = await debtFor(nam.id);
      final borrow = await debtFor(nam.id, direction: DebtDirection.borrow);
      await payments.create(debtId: lend.id, amount: 60000, date: '2026-09-02');
      await payments.create(debtId: lend.id, amount: 40000, date: '2026-09-03');
      await payments.create(
        debtId: borrow.id,
        amount: 100000,
        date: '2026-09-04',
      );

      await debts.deleteMany([lend.id, borrow.id]);

      expect(await debts.getAll(), isEmpty);
      // Không còn lần trả mồ côi nào — chúng vẫn sẽ bị đếm nếu sót lại.
      expect(await payments.getAll(), isEmpty);
    });

    test('khoản + lần trả KHÔNG được chọn còn nguyên — cùng đối tác và đối tác '
        'khác', () async {
      final nam = await contacts.create(name: 'Nam', colorIndex: 0);
      final hung = await contacts.create(name: 'Hùng', colorIndex: 1);
      final gone = await debtFor(nam.id);
      final keptSamePerson = await debtFor(nam.id);
      final keptOtherPerson = await debtFor(hung.id);
      await payments.create(
        debtId: gone.id,
        amount: 100000,
        date: '2026-09-02',
      );
      final p1 = await payments.create(
        debtId: keptSamePerson.id,
        amount: 30000,
        date: '2026-09-02',
      );
      final p2 = await payments.create(
        debtId: keptOtherPerson.id,
        amount: 50000,
        date: '2026-09-02',
      );

      await debts.deleteMany([gone.id]);

      expect(
        await debtIds(),
        unorderedEquals([keptSamePerson.id, keptOtherPerson.id]),
      );
      expect(await payments.getAll(), unorderedEquals([p1, p2]));
      // Đối tác không bị động tới — xoá khoản không phải xoá người (BR-08).
      expect(await contacts.getAll(), hasLength(2));
    });

    test('danh sách rỗng: không lỗi, không đổi gì', () async {
      // `IN ()` là lỗi cú pháp SQL, không phải no-op — hàm phải tự dừng trước.
      final nam = await contacts.create(name: 'Nam', colorIndex: 0);
      final d = await debtFor(nam.id);
      final p = await payments.create(
        debtId: d.id,
        amount: 100000,
        date: '2026-09-02',
      );

      await debts.deleteMany(const []);

      expect(await debtIds(), [d.id]);
      expect(await payments.getAll(), [p]);
    });

    test(
      'id không tồn tại và id trùng: không lỗi, xoá đúng phần có thật',
      () async {
        final nam = await contacts.create(name: 'Nam', colorIndex: 0);
        final gone = await debtFor(nam.id);
        final kept = await debtFor(nam.id);

        await debts.deleteMany([gone.id, gone.id, 999999]);

        expect(await debtIds(), [kept.id]);
      },
    );

    test('501 khoản — qua ngưỡng chia nhóm 500 — xoá hết, kèm lần trả', () async {
      // Nhóm thứ hai chỉ có 1 id. Một vòng lặp sai biên sẽ bỏ sót đúng khoản đó
      // mà mọi ca nhỏ hơn đều không thấy.
      final nam = await contacts.create(name: 'Nam', colorIndex: 0);
      final survivor = await debtFor(nam.id);
      final survivorPayment = await payments.create(
        debtId: survivor.id,
        amount: 1,
        date: '2026-09-02',
      );

      final many = <int>[];
      for (var i = 0; i < 501; i++) {
        final d = await debtFor(nam.id, principal: 1);
        await payments.create(debtId: d.id, amount: 1, date: '2026-09-02');
        many.add(d.id);
      }

      await debts.deleteMany(many);

      expect(await debtIds(), [survivor.id]);
      expect(await payments.getAll(), [survivorPayment]);
    });
  });
  group('lãi suất (BF-DEBT-04) — điều khoản lưu cùng khoản nợ', () {
    const terms = InterestTerms(
      ratePpm: 27800,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
    );

    Future<int> interestRows() async =>
        (await (await db.database).query('interest_terms')).length;

    test(
      'không lãi → interest == null và KHÔNG tạo dòng nào (BR-52)',
      () async {
        final nam = await contacts.create(name: 'Nam', colorIndex: 0);
        final created = await debtFor(nam.id);

        expect(created.interest, isNull);
        expect((await debts.getById(created.id))!.interest, isNull);
        expect(await interestRows(), 0);
      },
    );

    test(
      'có lãi → đọc lại đúng điều khoản ở getAll, getByContact, getById',
      () async {
        final nam = await contacts.create(name: 'Nam', colorIndex: 0);
        final plain = await debtFor(nam.id);
        final withInterest = await debts.create(
          contactId: nam.id,
          direction: DebtDirection.borrow,
          principal: 10000000,
          date: '2026-09-21',
          dueDate: '2027-09-21',
          interest: terms,
        );

        expect(withInterest.interest, terms);
        expect((await debts.getById(withInterest.id))!.interest, terms);
        final all = await debts.getAll();
        expect(all.firstWhere((d) => d.id == withInterest.id).interest, terms);
        // Khoản không lãi đứng cạnh không bị gắn nhầm điều khoản.
        expect(all.firstWhere((d) => d.id == plain.id).interest, isNull);
        final byContact = await debts.getByContact(nam.id);
        expect(byContact.where((d) => d.interest != null), hasLength(1));
      },
    );

    test(
      'lưu khoản + lãi trong MỘT giao dịch: lãi hỏng → khoản cũng không lưu',
      () async {
        final nam = await contacts.create(name: 'Nam', colorIndex: 0);

        // ratePpm 0 vi phạm CHECK (rate_ppm > 0) ở câu lệnh THỨ HAI của giao dịch.
        await expectLater(
          debts.create(
            contactId: nam.id,
            direction: DebtDirection.lend,
            principal: 1000,
            date: '2026-09-21',
            interest: terms.copyWith(ratePpm: 0),
          ),
          throwsA(isA<DatabaseException>()),
        );

        expect(
          await debts.getAll(),
          isEmpty,
          reason: 'khoản không được mồ côi',
        );
        expect(await interestRows(), 0);
      },
    );

    test('update: thêm lãi, đổi lãi, gỡ lãi', () async {
      final nam = await contacts.create(name: 'Nam', colorIndex: 0);
      final debt = await debtFor(nam.id);

      await debts.update(debt.copyWith(interest: terms));
      expect((await debts.getById(debt.id))!.interest, terms);

      final changed = terms.copyWith(
        ratePpm: 200000,
        rateUnit: InterestRateUnit.year,
        method: InterestMethod.fixed,
        termMonths: 6,
      );
      await debts.update(debt.copyWith(interest: changed));
      expect((await debts.getById(debt.id))!.interest, changed);
      expect(
        await interestRows(),
        1,
        reason: 'đổi lãi là sửa dòng, không thêm dòng',
      );

      await debts.update(debt.copyWith(interest: null));
      expect((await debts.getById(debt.id))!.interest, isNull);
      expect(await interestRows(), 0);
    });

    test('delete và deleteMany xoá cả điều khoản lãi', () async {
      final nam = await contacts.create(name: 'Nam', colorIndex: 0);
      Future<Debt> withInterest() => debts.create(
        contactId: nam.id,
        direction: DebtDirection.lend,
        principal: 1000,
        date: '2026-09-21',
        interest: terms,
      );
      final a = await withInterest();
      final b = await withInterest();
      final keep = await withInterest();
      expect(await interestRows(), 3);

      await debts.delete(a.id);
      expect(await interestRows(), 2);

      await debts.deleteMany([b.id]);
      expect(await interestRows(), 1);
      expect((await debts.getById(keep.id))!.interest, terms);
    });
  });

  group('lãi nâng cao (BF-DEBT-04 lát 2) — khứ hồi qua SQLite', () {
    const advanced = InterestTerms(
      ratePpm: 27800,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
      compound: true,
      startsFrom: InterestStart.dueDate,
    );
    const withOverdue = InterestTerms(
      ratePpm: 10000,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.fixed,
      termMonths: 6,
      overdueRatePpm: 500000,
      overdueRateUnit: InterestRateUnit.year,
    );

    Future<Debt> make(int contactId, InterestTerms terms) => debts.create(
      contactId: contactId,
      direction: DebtDirection.lend,
      principal: 10000000,
      date: '2026-06-21',
      dueDate: '2027-06-21',
      interest: terms,
    );

    test(
      'tạo rồi đọc lại: kép + từ hạn trả, và lãi quá hạn + cố định',
      () async {
        final nam = await contacts.create(name: 'Nam', colorIndex: 0);
        final a = await make(nam.id, advanced);
        final b = await make(nam.id, withOverdue);

        expect((await debts.getById(a.id))!.interest, advanced);
        expect((await debts.getById(b.id))!.interest, withOverdue);
        final all = await debts.getAll();
        expect(all.firstWhere((d) => d.id == a.id).interest, advanced);
        expect(all.firstWhere((d) => d.id == b.id).interest, withOverdue);
      },
    );

    test(
      'update đổi từ lãi cơ bản sang nâng cao và ngược lại, vẫn MỘT dòng',
      () async {
        final nam = await contacts.create(name: 'Nam', colorIndex: 0);
        final debt = await make(
          nam.id,
          const InterestTerms(
            ratePpm: 20000,
            rateUnit: InterestRateUnit.month,
            method: InterestMethod.declining,
            termMonths: 12,
          ),
        );

        await debts.update(debt.copyWith(interest: advanced));
        expect((await debts.getById(debt.id))!.interest, advanced);

        await debts.update(debt.copyWith(interest: withOverdue));
        expect((await debts.getById(debt.id))!.interest, withOverdue);
        final rows = await (await db.database).query('interest_terms');
        expect(rows, hasLength(1));
        // Cột lãi quá hạn không bị "dính" giá trị cũ khi đổi sang điều khoản không có.
        await debts.update(debt.copyWith(interest: advanced));
        final after = (await (await db.database).query(
          'interest_terms',
        )).single;
        expect(after['overdue_rate_ppm'], isNull);
        expect(after['overdue_rate_unit'], isNull);
        expect(after['compound'], 1);
      },
    );
  });
}
