import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// `EC-06` / `AC-PAY-01-12`, at the layer that actually guarantees it.
///
/// The sheet's first defence is `debtDetailProvider` returning `AsyncData(null)`,
/// which produces a kind sentence. The *guarantee* that no orphan payment is ever
/// written is the `payments.debt_id` foreign key, and that only holds while
/// `PRAGMA foreign_keys = ON` is set on every connection — something a refactor
/// can silently drop, with no error, leaving rows that keep counting toward every
/// total.
///
/// `tasks.md` T13 placed this in `test/data/repositories/payment_repository_test
/// .dart`. It lives here because this session does not own `test/data/**`, and
/// because the rest of T13 is already green in
/// `test/data/repositories/contact_repository_test.dart`: `create` + `getAll`,
/// `delete`, the two-level cascade, `CHECK (amount > 0)` refusing `0`, and
/// overpayment being allowed by the DB. Only the orphan case was missing.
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

  test('lần trả trỏ tới khoản nợ KHÔNG tồn tại bị từ chối — EC-06', () async {
    // Đây là race của EC-06: form đang mở, khoản nợ bị xoá ở nơi khác, người
    // dùng bấm lưu. FK phải từ chối insert — không có lần trả mồ côi.
    expect(
      () => payments.create(debtId: 999, amount: 300000, date: '2026-08-10'),
      throwsA(anything),
    );
    expect(await payments.getAll(), isEmpty);
  });

  test('xoá khoản nợ rồi ghi lần trả cho nó vẫn bị từ chối', () async {
    final contact = await contacts.create(name: 'Anh Nam', colorIndex: 0);
    final debt = await debts.create(
      contactId: contact.id,
      direction: DebtDirection.lend,
      principal: 1000000,
      date: '2026-08-01',
    );
    await payments.create(debtId: debt.id, amount: 300000, date: '2026-08-05');

    await debts.delete(debt.id);
    // Cascade đã dọn lần trả cũ...
    expect(await payments.getAll(), isEmpty);

    // ...và một lần trả mới cho cùng id đó không được phép ra đời.
    expect(
      () =>
          payments.create(debtId: debt.id, amount: 300000, date: '2026-08-10'),
      throwsA(anything),
    );
    expect(await payments.getAll(), isEmpty);
  });

  test('xoá một lần trả không chạm tới các lần trả khác — BR-17', () async {
    final contact = await contacts.create(name: 'Anh Nam', colorIndex: 0);
    final debt = await debts.create(
      contactId: contact.id,
      direction: DebtDirection.lend,
      principal: 1000000,
      date: '2026-08-01',
    );
    final first = await payments.create(
      debtId: debt.id,
      amount: 600000,
      date: '2026-08-05',
    );
    final second = await payments.create(
      debtId: debt.id,
      amount: 400000,
      date: '2026-08-10',
    );

    await payments.delete(second.id);

    expect(await payments.getAll(), [first]);
  });
}
