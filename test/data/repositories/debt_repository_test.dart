import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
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
}
