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

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// Pins "today" so the overdue tests do not depend on when they run.
class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);

  final DateTime _value;

  @override
  DateTime build() => _value;
}

/// `BF-OVW-03` where its rules actually live.
///
/// Every acceptance criterion this feature brought is a question about **which
/// rows** — who is in `phải thu`, who leaves `quá hạn` after a late payment,
/// whether a settled contact still shows up. Those are answerable here, without
/// pumping a widget, which is why the arithmetic moved out of the screen's
/// `build` when the feature landed.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  // Today, for every test in this file.
  final today = DateTime(2026, 8, 24);

  const anhBa = Contact(id: 1, name: 'Anh Ba', colorIndex: 0, createdAt: 1);
  const chiTu = Contact(
    id: 2,
    name: 'Chị Tư',
    phone: '0901234567',
    colorIndex: 1,
    createdAt: 2,
  );
  const chuNam = Contact(id: 3, name: 'Chú Năm', colorIndex: 2, createdAt: 3);
  // Saved without diacritics on purpose — `AC-OVW-03-03`.
  const nguyen = Contact(
    id: 4,
    name: 'Nguyen Van A',
    colorIndex: 3,
    createdAt: 4,
  );

  Debt debt({
    required int id,
    required int contactId,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    createdAt: id,
  );

  Payment pay({required int id, required int debtId, required int amount}) =>
      Payment(
        id: id,
        debtId: debtId,
        amount: amount,
        date: '2026-08-10',
        createdAt: id,
      );

  ProviderContainer given({
    List<Contact> contacts = const [],
    List<Debt> debts = const [],
    List<Payment> payments = const [],
  }) {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => contacts);
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

    final container = ProviderContainer(
      overrides: [
        contactRepositoryProvider.overrideWithValue(contactRepo),
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        currentDateProvider.overrideWith(() => _FixedDate(today)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<LedgerView> viewOf(
    ProviderContainer container, {
    String query = '',
    LedgerFilter filter = LedgerFilter.all,
  }) async {
    await container.read(contactsProvider.future);
    await container.read(debtsProvider.future);
    await container.read(paymentsProvider.future);

    container.read(ledgerSearchProvider.notifier).state = query;
    container.read(ledgerFilterProvider.notifier).state = filter;

    return container.read(ledgerRowsProvider).requireValue;
  }

  List<String> namesIn(LedgerView view) =>
      view.rows.map((r) => r.contact.name).toList();

  group('AC-OVW-03-01..03 — tìm kiếm', () {
    test('narrows to contacts whose name matches', () async {
      final container = given(contacts: const [anhBa, chiTu, chuNam]);
      final view = await viewOf(container, query: 'ch');

      expect(namesIn(view), containsAll(['Chị Tư', 'Chú Năm']));
      expect(namesIn(view), isNot(contains('Anh Ba')));
    });

    test('AC-OVW-03-02 — unaccented query finds an accented name', () async {
      final container = given(contacts: const [anhBa, chiTu]);
      expect(namesIn(await viewOf(container, query: 'chi tu')), ['Chị Tư']);
    });

    test(
      'AC-OVW-03-03 — accented query finds a name saved without dấu',
      () async {
        final container = given(contacts: const [anhBa, nguyen]);
        expect(namesIn(await viewOf(container, query: 'Nguyễn')), [
          'Nguyen Van A',
        ]);
      },
    );

    test('matches a phone number too', () async {
      final container = given(contacts: const [anhBa, chiTu]);
      expect(namesIn(await viewOf(container, query: '0901')), ['Chị Tư']);
    });

    test('EC-07 — a punctuation-only query is not a query', () async {
      final container = given(contacts: const [anhBa, chiTu, chuNam]);
      final view = await viewOf(container, query: '...');

      expect(view.rows, hasLength(3));
      // And the screen must not think it is filtering, or it would offer to
      // clear a filter that is not on.
      expect(view.filtering, isFalse);
    });

    test('BR-06 — two contacts with the same name both match', () async {
      final container = given(contacts: [anhBa, anhBa.copyWith(id: 9)]);
      expect(await viewOf(container, query: 'anh').then(namesIn), hasLength(2));
    });

    test(
      'EC-11 — a query longer than any name returns nothing, no error',
      () async {
        final container = given(contacts: const [anhBa]);
        final view = await viewOf(container, query: 'a' * 200);

        expect(view.rows, isEmpty);
        expect(view.total, 1);
        expect(view.filtering, isTrue);
      },
    );
  });

  group('AC-OVW-03-04..05 — lọc theo chiều', () {
    test('phải thu excludes a settled contact and a borrow-only one', () async {
      // `BR-22` — a settled debt contributes nothing to either total, so the
      // person who paid up is in neither money filter.
      final container = given(
        contacts: const [anhBa, chiTu, chuNam],
        debts: [
          debt(id: 1, contactId: 1), // Anh Ba: cho nợ 1tr, còn nguyên
          debt(id: 2, contactId: 2, direction: DebtDirection.borrow),
          debt(id: 3, contactId: 3), // Chú Năm: đã trả hết
        ],
        payments: [pay(id: 1, debtId: 3, amount: 1000000)],
      );

      expect(
        namesIn(await viewOf(container, filter: LedgerFilter.receivable)),
        ['Anh Ba'],
      );
      expect(namesIn(await viewOf(container, filter: LedgerFilter.payable)), [
        'Chị Tư',
      ]);
    });

    test('EC-02 — a settled contact is still in "tất cả"', () async {
      // `BR-08` — they stay in the book, and finding them again is the reason
      // this app keeps history at all.
      //
      // Changed on purpose by `BF-OVW-05` (2026-09-15): still in "tất cả", but
      // now inside the folded "Đã sạch nợ" group rather than the main list. The
      // rule this test guards — never dropped from the book — is unchanged.
      final container = given(
        contacts: const [chuNam],
        debts: [debt(id: 3, contactId: 3)],
        payments: [pay(id: 1, debtId: 3, amount: 1000000)],
      );

      final all = await viewOf(container);
      expect(namesIn(all), isEmpty);
      expect(all.settledRows.map((r) => r.contact.name), ['Chú Năm']);
      expect(
        await viewOf(
          container,
          filter: LedgerFilter.receivable,
        ).then((v) => v.rows),
        isEmpty,
      );
    });

    test('AC-OVW-03-05 — a two-way contact appears in BOTH filters', () async {
      // `BR-07` / `BR-21`. Not a duplicate: they really are on both sides, and
      // their displayed balance still nets out.
      final container = given(
        contacts: const [anhBa],
        debts: [
          debt(id: 1, contactId: 1, principal: 1000000),
          debt(
            id: 2,
            contactId: 1,
            direction: DebtDirection.borrow,
            principal: 500000,
          ),
        ],
      );

      expect(
        namesIn(await viewOf(container, filter: LedgerFilter.receivable)),
        ['Anh Ba'],
      );
      expect(namesIn(await viewOf(container, filter: LedgerFilter.payable)), [
        'Anh Ba',
      ]);
      expect((await viewOf(container)).rows.single.totals.net, 500000);
    });

    test('EC-04 — a partly paid debt keeps the contact in phải thu', () async {
      // `BR-14`. What decides the filter is the **remaining**, not the principal.
      final container = given(
        contacts: const [anhBa],
        debts: [debt(id: 1, contactId: 1, principal: 1000000)],
        payments: [pay(id: 1, debtId: 1, amount: 600000)],
      );

      final view = await viewOf(container, filter: LedgerFilter.receivable);
      expect(namesIn(view), ['Anh Ba']);
      expect(view.rows.single.totals.receivable, 400000);
    });

    test('EC-05 — an overpaid debt puts nobody in phải thu', () async {
      // `BR-15` — remaining is negative, and `BR-22` — it does not offset
      // anybody else. So this contact is only in "tất cả".
      final container = given(
        contacts: const [anhBa],
        debts: [debt(id: 1, contactId: 1, principal: 1000000)],
        payments: [pay(id: 1, debtId: 1, amount: 1200000)],
      );

      expect(
        (await viewOf(container, filter: LedgerFilter.receivable)).rows,
        isEmpty,
      );
      expect(
        (await viewOf(container, filter: LedgerFilter.payable)).rows,
        isEmpty,
      );
      expect(namesIn(await viewOf(container)), ['Anh Ba']);
    });
  });

  group('AC-OVW-03-06..07 — lọc quá hạn', () {
    test('due TODAY is not yet overdue', () async {
      // `BR-20`. The boundary this project gets wrong most often, and the one
      // that accuses somebody of being late while they are not.
      final container = given(
        contacts: const [anhBa, chiTu],
        debts: [
          debt(id: 1, contactId: 1, dueDate: '2026-08-23'), // quá hạn 1 ngày
          debt(id: 2, contactId: 2, dueDate: '2026-08-24'), // đến hạn hôm nay
        ],
      );

      expect(namesIn(await viewOf(container, filter: LedgerFilter.overdue)), [
        'Anh Ba',
      ]);
    });

    test(
      'AC-OVW-03-07 — settling a late debt leaves the filter at once',
      () async {
        // `BR-16` — a settled debt escapes every deadline warning, even paid late.
        final container = given(
          contacts: const [anhBa],
          debts: [debt(id: 1, contactId: 1, dueDate: '2026-08-01')],
          payments: [pay(id: 1, debtId: 1, amount: 1000000)],
        );

        expect(
          (await viewOf(container, filter: LedgerFilter.overdue)).rows,
          isEmpty,
        );
      },
    );

    test('a debt with no due date is never overdue', () async {
      // `BR-11` — no deadline is a normal value, not a missing one.
      final container = given(
        contacts: const [anhBa],
        debts: [debt(id: 1, contactId: 1)],
      );

      expect(
        (await viewOf(container, filter: LedgerFilter.overdue)).rows,
        isEmpty,
      );
      expect((await viewOf(container)).rows.single.hasOverdue, isFalse);
    });

    test('a partly paid overdue debt still counts as overdue', () async {
      // `BR-19` — overdue wins over "trả một phần", because overdue is the one
      // the user has to act on.
      final container = given(
        contacts: const [anhBa],
        debts: [debt(id: 1, contactId: 1, dueDate: '2026-08-10')],
        payments: [pay(id: 1, debtId: 1, amount: 400000)],
      );

      expect(namesIn(await viewOf(container, filter: LedgerFilter.overdue)), [
        'Anh Ba',
      ]);
    });
  });

  group('AC-OVW-03-08 — tìm kiếm và lọc áp CÙNG LÚC', () {
    test('both conditions must hold', () async {
      final container = given(
        contacts: const [anhBa, chiTu, chuNam],
        debts: [
          debt(id: 1, contactId: 1, dueDate: '2026-08-01'), // Anh Ba quá hạn
          debt(id: 2, contactId: 2, dueDate: '2026-08-01'), // Chị Tư quá hạn
          debt(id: 3, contactId: 3), // Chú Năm không hạn
        ],
      );

      // "ch" matches Chị Tư and Chú Năm; overdue matches Anh Ba and Chị Tư.
      final view = await viewOf(
        container,
        query: 'ch',
        filter: LedgerFilter.overdue,
      );
      expect(namesIn(view), ['Chị Tư']);
    });
  });

  group('AC-OVW-03-10 — bao nhiêu trên tổng bao nhiêu', () {
    test('total is the count BEFORE filtering', () async {
      final container = given(
        contacts: const [anhBa, chiTu, chuNam, nguyen],
        debts: [debt(id: 1, contactId: 1)],
      );

      final view = await viewOf(container, filter: LedgerFilter.receivable);
      expect(view.rows, hasLength(1));
      // Without this the screen cannot say "1 trên 4", and a one-row list inside
      // a four-person book reads as a one-person book.
      expect(view.total, 4);
      expect(view.filtering, isTrue);
    });

    test('filtering is false when nothing is narrowing the list', () async {
      final container = given(contacts: const [anhBa, chiTu]);
      final view = await viewOf(container);

      expect(view.rows, hasLength(2));
      expect(view.total, 2);
      expect(view.filtering, isFalse);
    });
  });

  group('thứ tự', () {
    test('sorted by absolute balance, largest first', () async {
      // Unchanged from before this feature: people open this looking for the big
      // number, and `abs()` because a large debt matters in either direction.
      final container = given(
        contacts: const [anhBa, chiTu, chuNam],
        debts: [
          debt(id: 1, contactId: 1, principal: 500000),
          debt(
            id: 2,
            contactId: 2,
            direction: DebtDirection.borrow,
            principal: 2000000,
          ),
          debt(id: 3, contactId: 3, principal: 1000000),
        ],
      );

      expect(namesIn(await viewOf(container)), ['Chị Tư', 'Chú Năm', 'Anh Ba']);
    });
  });

  group('BR-34 — lọc không đổi các tổng', () {
    test('ledgerSummaryProvider ignores the filter entirely', () async {
      final container = given(
        contacts: const [anhBa, chiTu],
        debts: [
          debt(id: 1, contactId: 1, principal: 1000000),
          debt(
            id: 2,
            contactId: 2,
            direction: DebtDirection.borrow,
            principal: 400000,
          ),
        ],
      );

      await viewOf(container, filter: LedgerFilter.receivable, query: 'anh');

      final summary = container.read(ledgerSummaryProvider).requireValue;
      // Still the whole book: a total that moves with the filter answers no
      // question, because the user cannot tell which one they are reading.
      expect(summary.receivable, 1000000);
      expect(summary.payable, 400000);
    });
  });

  // -------------------------------------------------------------------------
  // BF-OVW-05 — thu gọn người đã sạch nợ
  // -------------------------------------------------------------------------
  group('BF-OVW-05 — nhóm "Đã sạch nợ" (BR-47, BR-48)', () {
    List<String> settledNamesIn(LedgerView view) =>
        view.settledRows.map((r) => r.contact.name).toList();

    test(
      'AC-OVW-05-01 — người sạch nợ vào settledRows, người còn nợ ở rows',
      () async {
        final container = given(
          contacts: const [anhBa, chiTu, chuNam],
          debts: [
            debt(id: 1, contactId: 1), // Anh Ba — còn nợ
            debt(id: 2, contactId: 2), // Chị Tư — trả xong
            debt(id: 3, contactId: 3), // Chú Năm — trả xong
          ],
          payments: [
            pay(id: 1, debtId: 2, amount: 1000000),
            pay(id: 2, debtId: 3, amount: 1000000),
          ],
        );

        final view = await viewOf(container);
        expect(namesIn(view), ['Anh Ba']);
        expect(settledNamesIn(view), ['Chị Tư', 'Chú Năm']);
      },
    );

    test(
      'AC-OVW-05-03 — người CHƯA CÓ KHOẢN nào ở lại rows (REQ-2.1)',
      () async {
        final container = given(contacts: const [anhBa]);

        final view = await viewOf(container);
        expect(namesIn(view), ['Anh Ba']);
        expect(view.settledRows, isEmpty);
      },
    );

    test('AC-OVW-05-04 — người có khoản TRẢ DƯ ở lại rows (REQ-1.2)', () async {
      final container = given(
        contacts: const [chuNam],
        debts: [debt(id: 3, contactId: 3, principal: 500000)],
        payments: [pay(id: 1, debtId: 3, amount: 550000)],
      );

      final view = await viewOf(container);
      expect(namesIn(view), ['Chú Năm']);
      expect(view.settledRows, isEmpty);
    });

    test(
      'AC-OVW-05-11 — BÙ TRỪ VỀ 0 ở lại rows, dù số dư ròng bằng 0 (REQ-2.2)',
      () async {
        final container = given(
          contacts: const [anhBa],
          debts: [
            debt(id: 1, contactId: 1, principal: 300000),
            debt(
              id: 2,
              contactId: 1,
              direction: DebtDirection.borrow,
              principal: 300000,
            ),
          ],
        );

        final view = await viewOf(container);
        expect(view.rows.single.totals.net, 0);
        expect(namesIn(view), ['Anh Ba']);
        expect(view.settledRows, isEmpty);
      },
    );

    test(
      'AC-OVW-05-10 — hai chiều: cho vay xong, đi vay còn nợ → ở lại rows',
      () async {
        final container = given(
          contacts: const [anhBa],
          debts: [
            debt(id: 1, contactId: 1),
            debt(
              id: 2,
              contactId: 1,
              direction: DebtDirection.borrow,
              principal: 400000,
            ),
          ],
          payments: [pay(id: 1, debtId: 1, amount: 1000000)],
        );

        final view = await viewOf(container);
        expect(namesIn(view), ['Anh Ba']);
        expect(view.settledRows, isEmpty);
      },
    );

    test(
      'AC-OVW-05-05 — có từ khoá thì KHÔNG gom: người sạch nợ khớp nằm ở rows '
      '(REQ-6)',
      () async {
        final container = given(
          contacts: const [chuNam],
          debts: [debt(id: 3, contactId: 3)],
          payments: [pay(id: 1, debtId: 3, amount: 1000000)],
        );

        final view = await viewOf(container, query: 'nam');
        expect(namesIn(view), ['Chú Năm']);
        expect(view.settledRows, isEmpty);
      },
    );

    test('AF-02 — bộ lọc khác "tất cả" cho settledRows rỗng, không cần nhánh '
        'riêng (REQ-3.2)', () async {
      final container = given(
        contacts: const [anhBa, chuNam],
        debts: [debt(id: 1, contactId: 1), debt(id: 3, contactId: 3)],
        payments: [pay(id: 1, debtId: 3, amount: 1000000)],
      );

      for (final filter in LedgerFilter.values.where(
        (f) => f != LedgerFilter.all,
      )) {
        final view = await viewOf(container, filter: filter);
        expect(view.settledRows, isEmpty, reason: '$filter');
      }
    });

    test(
      'REQ-10, REQ-10.1 — thu gọn KHÔNG phải lọc: total và filtering giữ nguyên',
      () async {
        final container = given(
          contacts: const [anhBa, chuNam],
          debts: [debt(id: 1, contactId: 1), debt(id: 3, contactId: 3)],
          payments: [pay(id: 1, debtId: 3, amount: 1000000)],
        );

        final view = await viewOf(container);
        expect(view.settledRows, hasLength(1));
        expect(view.total, 2);
        expect(view.filtering, isFalse);
      },
    );

    test('AC-OVW-05-07 — tất toán khoản cuối thì chuyển sang settledRows NGAY '
        '(REQ-8)', () async {
      final container = given(
        contacts: const [anhBa],
        debts: [debt(id: 1, contactId: 1)],
      );
      expect(namesIn(await viewOf(container)), ['Anh Ba']);

      when(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      ).thenAnswer((_) async => pay(id: 9, debtId: 1, amount: 1000000));
      when(
        () => paymentRepo.getAll(),
      ).thenAnswer((_) async => [pay(id: 9, debtId: 1, amount: 1000000)]);
      await container
          .read(paymentsProvider.notifier)
          .add(debtId: 1, amount: 1000000, date: '2026-08-24');

      final after = container.read(ledgerRowsProvider).requireValue;
      expect(after.rows, isEmpty);
      expect(after.settledRows.map((r) => r.contact.name), ['Anh Ba']);
    });
  });
}
