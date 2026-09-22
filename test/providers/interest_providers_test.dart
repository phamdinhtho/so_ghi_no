import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _MockContactRepository extends Mock implements ContactRepository {}

class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);
  final DateTime _value;

  @override
  DateTime build() => _value;
}

/// The providers that feed every screen — with **interest** (`BF-DEBT-04`
/// `T11`, `REQ-3`, `REQ-10.2`, `AC-DEBT-04-49`).
///
/// `DebtCalc` is pinned in `debt_calc_interest_test.dart`. What is pinned *here* is
/// the wiring: that each provider hands `DebtCalc` the date (a debt with interest
/// throws without it), and that what it returns is the number a screen shows.
///
/// The book: today is 21/09/2026 and every debt arose on 21/08/2026 at 1%/tháng, so
/// each has **exactly one month** of interest — 1.000.000đ carries 10.000đ.
void main() {
  late _MockDebtRepository debtRepo;
  late _MockPaymentRepository paymentRepo;
  late _MockContactRepository contactRepo;

  const oneP = InterestTerms(
    ratePpm: 10000,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  Debt debt({
    required int id,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    InterestTerms? interest = oneP,
    int contactId = 1,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-08-21',
    createdAt: id,
    interest: interest,
  );

  Payment pay(int debtId, int amount, {int id = 1}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-09-21',
    createdAt: id,
  );

  ProviderContainer containerWith({
    required List<Debt> debts,
    List<Payment> payments = const [],
  }) {
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);
    when(() => contactRepo.getAll()).thenAnswer(
      (_) async => const [
        Contact(id: 1, name: 'Anh Ba', colorIndex: 0, createdAt: 0),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        contactRepositoryProvider.overrideWithValue(contactRepo),
        currentDateProvider.overrideWith(
          () => _FixedDate(DateTime(2026, 9, 21)),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> settle(ProviderContainer c) async {
    await c.read(debtsProvider.future);
    await c.read(paymentsProvider.future);
    await c.read(contactsProvider.future);
  }

  setUpAll(() {
    registerFallbackValue(DebtDirection.lend);
    registerFallbackValue(oneP);
    registerFallbackValue(
      const Debt(
        id: 0,
        contactId: 0,
        direction: DebtDirection.lend,
        principal: 1,
        date: '2026-01-01',
        createdAt: 0,
      ),
    );
  });

  setUp(() {
    debtRepo = _MockDebtRepository();
    paymentRepo = _MockPaymentRepository();
    contactRepo = _MockContactRepository();
  });

  group('DebtsNotifier.add — điều khoản lãi đi tới repository (REQ-3)', () {
    test(
      'có lãi: interest được truyền nguyên vẹn, không đổi gì trên đường đi',
      () async {
        when(() => debtRepo.getAll()).thenAnswer((_) async => const <Debt>[]);
        when(
          () => debtRepo.create(
            contactId: any(named: 'contactId'),
            direction: any(named: 'direction'),
            principal: any(named: 'principal'),
            date: any(named: 'date'),
            dueDate: any(named: 'dueDate'),
            note: any(named: 'note'),
            interest: any(named: 'interest'),
          ),
        ).thenAnswer((_) async => debt(id: 1));
        final container = ProviderContainer(
          overrides: [debtRepositoryProvider.overrideWithValue(debtRepo)],
        );
        addTearDown(container.dispose);

        await container
            .read(debtsProvider.notifier)
            .add(
              contactId: 1,
              direction: DebtDirection.lend,
              principal: 10000000,
              date: '2026-09-21',
              dueDate: '2027-09-21',
              interest: oneP,
            );

        verify(
          () => debtRepo.create(
            contactId: 1,
            direction: DebtDirection.lend,
            principal: 10000000,
            date: '2026-09-21',
            dueDate: '2027-09-21',
            note: null,
            interest: oneP,
          ),
        ).called(1);
      },
    );

    test(
      'không lãi: interest == null (mặc định), y hệt trước khi có tính năng',
      () async {
        when(() => debtRepo.getAll()).thenAnswer((_) async => const <Debt>[]);
        when(
          () => debtRepo.create(
            contactId: any(named: 'contactId'),
            direction: any(named: 'direction'),
            principal: any(named: 'principal'),
            date: any(named: 'date'),
            dueDate: any(named: 'dueDate'),
            note: any(named: 'note'),
            interest: any(named: 'interest'),
          ),
        ).thenAnswer((_) async => debt(id: 1, interest: null));
        final container = ProviderContainer(
          overrides: [debtRepositoryProvider.overrideWithValue(debtRepo)],
        );
        addTearDown(container.dispose);

        await container
            .read(debtsProvider.notifier)
            .add(
              contactId: 1,
              direction: DebtDirection.lend,
              principal: 1000000,
              date: '2026-09-21',
            );

        verify(
          () => debtRepo.create(
            contactId: 1,
            direction: DebtDirection.lend,
            principal: 1000000,
            date: '2026-09-21',
            dueDate: null,
            note: null,
            interest: null,
          ),
        ).called(1);
      },
    );

    test(
      'edit ghi lại cả điều khoản: repository nhận Debt còn nguyên interest',
      () async {
        when(() => debtRepo.getAll()).thenAnswer((_) async => [debt(id: 1)]);
        when(() => debtRepo.update(any())).thenAnswer((_) async {});
        final container = ProviderContainer(
          overrides: [debtRepositoryProvider.overrideWithValue(debtRepo)],
        );
        addTearDown(container.dispose);

        await container.read(debtsProvider.notifier).edit(debt(id: 1));

        final sent =
            verify(() => debtRepo.update(captureAny())).captured.single as Debt;
        expect(sent.interest, oneP);
      },
    );
  });

  group(
    'ledgerSummaryProvider — tổng Tổng quan gộp gốc + lãi từng chiều (AC-49)',
    () {
      test(
        'phải thu và phải trả gồm lãi; đã tất toán không đóng góp; trả dư không trừ',
        () async {
          final container = containerWith(
            debts: [
              debt(id: 1), // cho vay 1.000.000 + 10.000 lãi
              debt(
                id: 2,
                direction: DebtDirection.borrow,
                principal: 400000,
              ), // 404.000
              debt(id: 3, principal: 500000), // tất toán: 505.000
              debt(id: 4, principal: 100000), // trả dư
            ],
            payments: [pay(3, 505000, id: 1), pay(4, 200000, id: 2)],
          );
          await settle(container);

          final summary = container.read(ledgerSummaryProvider).requireValue;

          expect(summary.receivable, 1010000);
          expect(summary.payable, 404000);
          expect(summary.net, 606000);
          expect(summary.debtCount, 4);
        },
      );

      test(
        'khoản không lãi cạnh khoản có lãi: mỗi khoản đi đúng đường của nó',
        () async {
          final container = containerWith(
            debts: [
              debt(id: 1),
              debt(id: 2, interest: null, principal: 2000000),
            ],
          );
          await settle(container);

          expect(
            container.read(ledgerSummaryProvider).requireValue.receivable,
            1010000 + 2000000,
          );
        },
      );

      test('lãi chạy theo NGÀY: hôm sau tổng đổi dù không ai trả gì', () async {
        final today = containerWith(debts: [debt(id: 1)]);
        await settle(today);
        final before = today
            .read(ledgerSummaryProvider)
            .requireValue
            .receivable;

        // Cùng sổ, sang ngày 22/09: thêm 1 ngày lãi = 1.000.000 × 1% ÷ 30 = 333,33 đ.
        when(() => debtRepo.getAll()).thenAnswer((_) async => [debt(id: 1)]);
        when(
          () => paymentRepo.getAll(),
        ).thenAnswer((_) async => const <Payment>[]);
        final tomorrow = ProviderContainer(
          overrides: [
            debtRepositoryProvider.overrideWithValue(debtRepo),
            paymentRepositoryProvider.overrideWithValue(paymentRepo),
            currentDateProvider.overrideWith(
              () => _FixedDate(DateTime(2026, 9, 22)),
            ),
          ],
        );
        addTearDown(tomorrow.dispose);
        await tomorrow.read(debtsProvider.future);
        await tomorrow.read(paymentsProvider.future);
        final after = tomorrow
            .read(ledgerSummaryProvider)
            .requireValue
            .receivable;

        expect(before, 1010000);
        // 10.333,33 làm tròn gần nhất = 1.010.333.
        expect(after, 1010333);
      });
    },
  );

  group('contactLedgerProvider — chia nhóm và tổng theo đối tác', () {
    test('khoản có lãi rơi đúng nhóm: còn nợ / đã xong / trả dư', () async {
      final container = containerWith(
        debts: [
          debt(id: 1),
          debt(id: 3, principal: 500000),
          debt(id: 4, principal: 100000),
        ],
        payments: [pay(3, 505000, id: 1), pay(4, 200000, id: 2)],
      );
      await settle(container);

      final view = container.read(contactLedgerProvider(1)).requireValue!;

      expect(view.outstanding.map((l) => l.debt.id), [1]);
      expect(view.settled.map((l) => l.debt.id), [3]);
      expect(view.overpaid.map((l) => l.debt.id), [4]);
      expect(view.totals.receivable, 1010000);
    });

    test(
      'figures của khoản có lãi: remaining là số gốc + lãi đã làm tròn',
      () async {
        final container = containerWith(debts: [debt(id: 1)]);
        await settle(container);

        final line = container
            .read(contactLedgerProvider(1))
            .requireValue!
            .outstanding
            .single;

        expect(line.figures.remaining, 1010000);
        expect(line.figures.status, DebtStatus.open);
      },
    );
  });

  group('debtDetailProvider và interestBalanceProvider', () {
    test(
      'chi tiết khoản có lãi: figures đúng và payments chỉ của khoản đó',
      () async {
        final container = containerWith(
          debts: [debt(id: 1), debt(id: 2)],
          payments: [pay(1, 10000, id: 1), pay(2, 999, id: 2)],
        );
        await settle(container);

        final view = container.read(debtDetailProvider(1)).requireValue!;

        // 10.000 trả vào lãi trước: gốc còn nguyên, lãi hết.
        expect(view.figures.remaining, 1000000);
        expect(view.figures.status, DebtStatus.partial);
        expect(view.payments.map((p) => p.id), [1]);
      },
    );

    test(
      'interestBalanceProvider: tách gốc và lãi chính xác; null nếu không lãi hoặc không có khoản',
      () async {
        final container = containerWith(
          debts: [debt(id: 1), debt(id: 2, interest: null)],
          payments: [pay(1, 4000)],
        );
        await settle(container);

        final split = container.read(interestBalanceProvider(1))!;
        expect(split.principal, Van.fromDong(1000000));
        // 10.000 lãi − 4.000 đã trả (vào lãi trước).
        expect(split.interest, Van.fromDong(6000));

        expect(
          container.read(interestBalanceProvider(2)),
          isNull,
          reason: 'không lãi',
        );
        expect(
          container.read(interestBalanceProvider(99)),
          isNull,
          reason: 'không có khoản',
        );
      },
    );

    test(
      'settleTotalsProvider chọn khoản có lãi: tổng gồm lãi, khoản đã tất toán rơi ra',
      () async {
        final container = containerWith(
          debts: [debt(id: 1), debt(id: 3, principal: 500000)],
          payments: [pay(3, 505000)],
        );
        await settle(container);
        container.read(settleSelectionProvider.notifier).state = {1, 3};

        final totals = container.read(settleTotalsProvider);

        expect(
          totals.count,
          1,
          reason: 'khoản 3 đã tất toán, không còn gì để tất toán',
        );
        expect(totals.receivable, 1010000);
      },
    );

    test('outstandingDebtIdsProvider bỏ khoản có lãi đã tất toán', () async {
      final container = containerWith(
        debts: [debt(id: 1), debt(id: 3, principal: 500000)],
        payments: [pay(3, 505000)],
      );
      await settle(container);

      expect(container.read(outstandingDebtIdsProvider), {
        1: [1],
      });
    });
  });
}
