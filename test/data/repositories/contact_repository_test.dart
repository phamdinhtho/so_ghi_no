import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';

/// Runs against a real in-memory sqflite database, not a mock: the things worth
/// catching here are actual SQL behaviours — a cascade that doesn't fire, a
/// CHECK constraint that doesn't hold — and a mocked DB would hide every one of
/// them.
void main() {
  late AppDatabase db;
  late ContactRepository contacts;
  late DebtRepository debts;
  late PaymentRepository payments;

  setUpAll(() {
    sqfliteFfiInit();
    // Set once, not per test: sqflite prints a loud warning every time the
    // default factory is swapped, and doing it 12 times buries the actual
    // test output.
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    db = AppDatabase(path: inMemoryDatabasePath);
    contacts = ContactRepository(db);
    debts = DebtRepository(db);
    payments = PaymentRepository(db);
  });

  tearDown(() => db.close());

  group('create / getAll', () {
    test('tạo đối tác chỉ với tên, các trường khác null', () async {
      final created = await contacts.create(
        name: 'Nguyễn Văn A',
        colorIndex: 0,
      );

      expect(created.id, greaterThan(0));
      expect(created.phone, isNull);
      expect(created.note, isNull);
      expect(await contacts.getAll(), [created]);
    });

    test('CHO PHÉP hai đối tác trùng tên (BR-06)', () async {
      // Hai người cùng tên "Anh Tuấn" là chuyện thật; chặn nó buộc người dùng
      // bịa tên giả cho người thật.
      final first = await contacts.create(name: 'Anh Tuấn', colorIndex: 0);
      final second = await contacts.create(name: 'Anh Tuấn', colorIndex: 1);

      expect(first.id, isNot(second.id));
      expect(await contacts.getAll(), hasLength(2));
    });

    test('sắp xếp theo tên, không phân biệt hoa thường', () async {
      await contacts.create(name: 'bình', colorIndex: 0);
      await contacts.create(name: 'An', colorIndex: 1);

      expect((await contacts.getAll()).map((c) => c.name), ['An', 'bình']);
    });

    test('getById trả null khi không có', () async {
      expect(await contacts.getById(999), isNull);
    });
  });

  group('edit', () {
    test('sửa tên và điện thoại, giữ nguyên id và createdAt', () async {
      final created = await contacts.create(name: 'A', colorIndex: 0);
      await contacts.update(created.copyWith(name: 'B', phone: '0900000000'));

      final loaded = await contacts.getById(created.id);
      expect(loaded!.name, 'B');
      expect(loaded.phone, '0900000000');
      expect(loaded.createdAt, created.createdAt);
    });
  });

  group('delete — cascade 2 tầng', () {
    test('xoá contact xoá theo debts VÀ payments của họ', () async {
      // Cascade phụ thuộc `PRAGMA foreign_keys = ON` được đặt ở
      // AppDatabase.onConfigure, và pragma đó là PER CONNECTION. Nếu ai đó bỏ
      // nó trong một lần refactor, mọi thứ vẫn chạy, không có lỗi nào — chỉ là
      // debts và payments thành mồ côi và vẫn được cộng vào mọi tổng. Test này
      // là thứ duy nhất chặn điều đó.
      final contact = await contacts.create(name: 'A', colorIndex: 0);
      final debt = await debts.create(
        contactId: contact.id,
        direction: DebtDirection.lend,
        principal: 1000000,
        date: '2026-08-01',
      );
      await payments.create(
        debtId: debt.id,
        amount: 300000,
        date: '2026-08-10',
      );

      await contacts.delete(contact.id);

      expect(await contacts.getAll(), isEmpty);
      expect(await debts.getAll(), isEmpty, reason: 'tầng 1: debts');
      expect(await payments.getAll(), isEmpty, reason: 'tầng 2: payments');
    });

    test('xoá contact KHÔNG ảnh hưởng dữ liệu của contact khác', () async {
      final a = await contacts.create(name: 'A', colorIndex: 0);
      final b = await contacts.create(name: 'B', colorIndex: 1);
      await debts.create(
        contactId: a.id,
        direction: DebtDirection.lend,
        principal: 1000000,
        date: '2026-08-01',
      );
      final keep = await debts.create(
        contactId: b.id,
        direction: DebtDirection.borrow,
        principal: 500000,
        date: '2026-08-02',
      );

      await contacts.delete(a.id);

      expect(await debts.getAll(), [keep]);
    });

    test('xoá debt xoá theo payments của nó, giữ contact', () async {
      final contact = await contacts.create(name: 'A', colorIndex: 0);
      final debt = await debts.create(
        contactId: contact.id,
        direction: DebtDirection.lend,
        principal: 1000000,
        date: '2026-08-01',
      );
      await payments.create(
        debtId: debt.id,
        amount: 100000,
        date: '2026-08-05',
      );

      await debts.delete(debt.id);

      expect(await payments.getAll(), isEmpty);
      expect(await contacts.getAll(), hasLength(1));
    });
  });

  group('ràng buộc schema', () {
    test('principal <= 0 bị DB từ chối (BR-02)', () async {
      // Chiều nợ nằm ở cột `direction`, không ở dấu của số tiền — nên một số
      // tiền không dương luôn là dữ liệu sai. DB từ chối thay vì tin mọi call
      // site đều kiểm đúng.
      final contact = await contacts.create(name: 'A', colorIndex: 0);

      for (final bad in [0, -1000]) {
        expect(
          () => debts.create(
            contactId: contact.id,
            direction: DebtDirection.lend,
            principal: bad,
            date: '2026-08-01',
          ),
          throwsA(anything),
          reason: 'principal = $bad',
        );
      }
    });

    test('amount <= 0 của payment bị DB từ chối (BR-02)', () async {
      final contact = await contacts.create(name: 'A', colorIndex: 0);
      final debt = await debts.create(
        contactId: contact.id,
        direction: DebtDirection.lend,
        principal: 1000000,
        date: '2026-08-01',
      );

      expect(
        () => payments.create(debtId: debt.id, amount: 0, date: '2026-08-01'),
        throwsA(anything),
      );
    });

    test('debt trỏ tới contact không tồn tại bị từ chối', () async {
      expect(
        () => debts.create(
          contactId: 999,
          direction: DebtDirection.lend,
          principal: 1000,
          date: '2026-08-01',
        ),
        throwsA(anything),
      );
    });

    test('TRẢ DƯ được DB cho phép (BR-15)', () async {
      // Nghiệp vụ cho phép trả dư — DB không được chặn. Nếu có ai thêm một
      // CHECK kiểu `amount <= remaining` thì test này đổ, và đó là đúng.
      final contact = await contacts.create(name: 'A', colorIndex: 0);
      final debt = await debts.create(
        contactId: contact.id,
        direction: DebtDirection.lend,
        principal: 1000000,
        date: '2026-08-01',
      );

      final over = await payments.create(
        debtId: debt.id,
        amount: 1200000,
        date: '2026-08-10',
      );

      expect(over.amount, 1200000);
    });
  });
}
