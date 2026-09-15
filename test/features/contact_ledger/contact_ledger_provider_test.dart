import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

/// `contactLedgerProvider` / `debtDetailProvider` (T14 của `specs/contact_ledger`).
///
/// Nằm ở `test/features/contact_ledger/` chứ không phải `test/providers/` như
/// `tasks.md` ghi: hai lát cắt khác đang sửa song song `test/providers/`, và lát
/// cắt này chỉ được sở hữu thư mục của chính nó. Nội dung không đổi.
class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// Ghim "hôm nay" để test không phụ thuộc đồng hồ và không để lại timer nửa đêm.
class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);

  final DateTime _value;

  @override
  DateTime build() => _value;
}

void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const anh = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);

  Debt debt({
    required int id,
    int contactId = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String date = '2026-08-01',
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: date,
    dueDate: dueDate,
    createdAt: 0,
  );

  Payment payment({int id = 1, int debtId = 1, required int amount}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
  });

  ProviderContainer containerWith({
    List<Contact> contacts = const [anh],
    List<Debt> debts = const [],
    List<Payment> payments = const [],
    Future<List<Payment>>? paymentsFuture,
    Object? contactsError,
  }) {
    if (contactsError != null) {
      when(() => contactRepo.getAll()).thenThrow(contactsError);
    } else {
      when(() => contactRepo.getAll()).thenAnswer((_) async => contacts);
    }
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(
      () => paymentRepo.getAll(),
    ).thenAnswer((_) => paymentsFuture ?? Future.value(payments));

    final container = ProviderContainer(
      overrides: [
        contactRepositoryProvider.overrideWithValue(contactRepo),
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        currentDateProvider.overrideWith(
          () => _FixedDate(DateTime(2026, 8, 22)),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Giữ một subscription: hai provider mới là `.autoDispose`, nên một
  /// `read` đơn lẻ bị dọn ngay sau khi trả giá trị.
  void keepAlive(ProviderContainer c, ProviderListenable<Object?> provider) {
    final sub = c.listen(provider, (_, _) {});
    addTearDown(sub.close);
  }

  group('chờ đủ ba nguồn — REQ-1.2', () {
    test('AsyncLoading khi payments chưa về', () async {
      // Một số dư tính khi payments chưa nạp không throw — nó ra một con số hợp
      // lý và sai, hiện mọi khoản như chưa trả đồng nào.
      final pending = Completer<List<Payment>>();
      final c = containerWith(
        debts: [debt(id: 1)],
        paymentsFuture: pending.future,
      );
      await c.read(contactsProvider.future);
      await c.read(debtsProvider.future);

      expect(c.read(contactLedgerProvider(1)), isA<AsyncLoading<void>>());
      expect(c.read(debtDetailProvider(1)), isA<AsyncLoading<void>>());

      pending.complete(const []);
    });

    test('AsyncError khi một nguồn lỗi', () async {
      final c = containerWith(contactsError: StateError('đọc lỗi'));
      await expectLater(c.read(contactsProvider.future), throwsStateError);
      await c.read(debtsProvider.future);
      await c.read(paymentsProvider.future);

      expect(c.read(contactLedgerProvider(1)).hasError, isTrue);
    });
  });

  group('không còn tồn tại thì AsyncData(null) — REQ-9', () {
    test('contactId không có trong sổ', () async {
      final c = containerWith();
      await c.read(contactsProvider.future);
      await c.read(debtsProvider.future);
      await c.read(paymentsProvider.future);

      // `AsyncData(null)`, không phải `AsyncError`: màn hình phải phân biệt được
      // "đã bị xoá" (rời màn hình) với "đọc lỗi" (hiện lỗi).
      final value = c.read(contactLedgerProvider(999));
      expect(value, isA<AsyncData<Object?>>());
      expect(value.requireValue, isNull);
    });

    test('debtId không có', () async {
      final c = containerWith(debts: [debt(id: 1)]);
      await c.read(contactsProvider.future);
      await c.read(debtsProvider.future);
      await c.read(paymentsProvider.future);

      expect(c.read(debtDetailProvider(42)).requireValue, isNull);
    });

    test('khoản còn nhưng đối tác của nó đã bị xoá', () async {
      final c = containerWith(
        contacts: const [],
        debts: [debt(id: 1, contactId: 7)],
      );
      await c.read(contactsProvider.future);
      await c.read(debtsProvider.future);
      await c.read(paymentsProvider.future);

      expect(c.read(debtDetailProvider(1)).requireValue, isNull);
    });
  });

  test('phân hoạch outstanding/settled và GIỮ thứ tự date DESC', () async {
    // Thứ tự là phụ thuộc ngầm vào `orderBy` của repository (`date DESC,
    // created_at DESC`). Provider chỉ phân hoạch, không sắp lại — nên nếu ai đổi
    // `orderBy` thì test này là chỗ duy nhất phát hiện.
    final c = containerWith(
      debts: [
        debt(id: 3, date: '2026-08-20'),
        debt(id: 2, date: '2026-08-10'),
        debt(id: 1, date: '2026-08-01'),
      ],
      payments: [payment(id: 1, debtId: 2, amount: 1000000)],
    );
    await c.read(contactsProvider.future);
    await c.read(debtsProvider.future);
    await c.read(paymentsProvider.future);

    final view = c.read(contactLedgerProvider(1)).requireValue!;
    expect(view.outstanding.map((l) => l.debt.id), [3, 1]);
    expect(view.settled.map((l) => l.debt.id), [2]);
    expect(view.overpaid, isEmpty);
    expect(view.totals.receivable, 2000000);
  });

  group('BF-OVW-05 — ba nhóm: còn nợ · trả dư · đã xong (BR-48)', () {
    Future<ContactLedgerView> viewOf(ProviderContainer c) async {
      await c.read(contactsProvider.future);
      await c.read(debtsProvider.future);
      await c.read(paymentsProvider.future);
      return c.read(contactLedgerProvider(1)).requireValue!;
    }

    test('AC-OVW-05-04 — khoản TRẢ DƯ vào overpaid, KHÔNG vào settled '
        '(REQ-9.1, BR-15)', () async {
      final view = await viewOf(
        containerWith(
          debts: [debt(id: 1, principal: 500000)],
          payments: [payment(id: 1, debtId: 1, amount: 550000)],
        ),
      );

      expect(view.overpaid.map((l) => l.debt.id), [1]);
      expect(view.settled, isEmpty);
      expect(view.outstanding, isEmpty);
      // Never clamped on the way through (`BR-15`).
      expect(view.overpaid.single.figures.remaining, -50000);
    });

    test('AC-OVW-05-06 — trả ĐÚNG BẰNG gốc vào settled (REQ-9)', () async {
      final view = await viewOf(
        containerWith(
          debts: [debt(id: 1, principal: 500000)],
          payments: [payment(id: 1, debtId: 1, amount: 500000)],
        ),
      );

      expect(view.settled.map((l) => l.debt.id), [1]);
      expect(view.overpaid, isEmpty);
    });

    test(
      'trả một phần ở outstanding, và mỗi khoản nằm trong ĐÚNG MỘT nhóm',
      () async {
        final view = await viewOf(
          containerWith(
            debts: [
              debt(id: 4, date: '2026-08-20'), // trả một phần
              debt(id: 3, date: '2026-08-15', principal: 500000), // trả dư
              debt(id: 2, date: '2026-08-10'), // đã xong
              debt(id: 1, date: '2026-08-01'), // chưa trả
            ],
            payments: [
              payment(id: 1, debtId: 4, amount: 100000),
              payment(id: 2, debtId: 3, amount: 600000),
              payment(id: 3, debtId: 2, amount: 1000000),
            ],
          ),
        );

        expect(view.outstanding.map((l) => l.debt.id), [4, 1]);
        expect(view.overpaid.map((l) => l.debt.id), [3]);
        expect(view.settled.map((l) => l.debt.id), [2]);
      },
    );
  });

  test('bỏ qua khoản của đối tác khác', () async {
    final c = containerWith(
      debts: [debt(id: 1), debt(id: 2, contactId: 99, principal: 7000000)],
    );
    await c.read(contactsProvider.future);
    await c.read(debtsProvider.future);
    await c.read(paymentsProvider.future);

    final view = c.read(contactLedgerProvider(1)).requireValue!;
    expect(view.outstanding.length, 1);
    expect(view.totals.receivable, 1000000);
  });

  test(
    'số cập nhật ngay sau PaymentsNotifier.add mà KHÔNG invalidate gì — REQ-7',
    () async {
      // Đây là nửa "cập nhật ngay" của AC-OVW-02-08: hai provider chỉ `watch`
      // `paymentsProvider`, nên không có cache thứ hai nào phải dọn.
      final c = containerWith(debts: [debt(id: 1, principal: 1000000)]);
      await c.read(contactsProvider.future);
      await c.read(debtsProvider.future);
      await c.read(paymentsProvider.future);

      keepAlive(c, contactLedgerProvider(1));
      keepAlive(c, debtDetailProvider(1));

      expect(
        c.read(contactLedgerProvider(1)).requireValue!.totals.net,
        1000000,
      );

      final created = payment(id: 1, debtId: 1, amount: 400000);
      when(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      ).thenAnswer((_) async => created);
      when(() => paymentRepo.getAll()).thenAnswer((_) async => [created]);

      await c
          .read(paymentsProvider.notifier)
          .add(debtId: 1, amount: 400000, date: '2026-08-10');

      expect(c.read(contactLedgerProvider(1)).requireValue!.totals.net, 600000);
      final detail = c.read(debtDetailProvider(1)).requireValue!;
      expect(detail.figures.paid, 400000);
      expect(detail.figures.remaining, 600000);
      expect(detail.payments.length, 1);
    },
  );

  test('lần trả của khoản khác không lọt vào chi tiết — REQ-10', () async {
    final c = containerWith(
      debts: [debt(id: 1), debt(id: 2)],
      payments: [
        payment(id: 1, debtId: 1, amount: 100000),
        payment(id: 2, debtId: 2, amount: 200000),
      ],
    );
    await c.read(contactsProvider.future);
    await c.read(debtsProvider.future);
    await c.read(paymentsProvider.future);

    final detail = c.read(debtDetailProvider(1)).requireValue!;
    expect(detail.payments.map((p) => p.id), [1]);
    expect(detail.figures.paid, 100000);
  });
}
