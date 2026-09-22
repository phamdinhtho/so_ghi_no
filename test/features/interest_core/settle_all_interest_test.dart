import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/features/all_settle/settle_action.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);
  final DateTime _value;

  @override
  DateTime build() => _value;
}

/// "Tất toán nhiều khoản" with a debt that has interest (`BF-DEBT-04` `T17`,
/// `REQ-11.1`, `AC-DEBT-04-48`): every debt gets **one payment for what settles it
/// today, rounded to whole đồng**, and the confirmation shows the same total.
///
/// The interest debt is the interesting one: its amount depends on the date, so the
/// dialog, the total and the payment written must all be computed for the same day.
void main() {
  late _MockDebtRepository debtRepo;
  late _MockPaymentRepository paymentRepo;

  const terms = InterestTerms(
    ratePpm: 27800,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  /// 10.000.000đ từ 21/06/2026 → hôm nay 21/09/2026: 834.000 lãi → **10.834.000**.
  const withInterest = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 10000000,
    date: '2026-06-21',
    createdAt: 0,
    interest: terms,
  );

  const plain = Debt(
    id: 2,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 500000,
    date: '2026-06-21',
    createdAt: 1,
  );

  /// 4.000.000đ **đi vay** cùng lãi, cùng ngày → 4.000.000 + 333.600 = **4.333.600**.
  const borrowed = Debt(
    id: 3,
    contactId: 1,
    direction: DebtDirection.borrow,
    principal: 4000000,
    date: '2026-06-21',
    createdAt: 2,
    interest: terms,
  );

  setUpAll(() {
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    debtRepo = _MockDebtRepository();
    paymentRepo = _MockPaymentRepository();
    when(() => paymentRepo.getAll()).thenAnswer((_) async => const <Payment>[]);
    when(
      () => paymentRepo.create(
        debtId: any(named: 'debtId'),
        amount: any(named: 'amount'),
        date: any(named: 'date'),
        note: any(named: 'note'),
      ),
    ).thenAnswer(
      (_) async => const Payment(
        id: 1,
        debtId: 1,
        amount: 1,
        date: '2026-09-21',
        createdAt: 0,
      ),
    );
  });

  /// Pumps a screen with one button that runs the real action.
  Future<ProviderContainer> pumpAction(
    WidgetTester tester,
    List<Debt> debts,
    Set<int> ticked,
  ) async {
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
          currencySymbolProvider.overrideWithValue('đ'),
          currentDateProvider.overrideWith(
            () => _FixedDate(DateTime(2026, 9, 21)),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => runSettleSelected(context, ref),
                child: const Text('tất toán'),
              ),
            ),
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.text('tất toán')),
    );
    await container.read(debtsProvider.future);
    await container.read(paymentsProvider.future);
    container.read(settleSelectionProvider.notifier).state = ticked;
    return container;
  }

  VerificationResult verifyPaid(int debtId, int amount) => verify(
    () => paymentRepo.create(
      debtId: debtId,
      amount: amount,
      date: '2026-09-21',
      note: any(named: 'note'),
    ),
  );

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.text('tất toán'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tất toán').last);
    await tester.pumpAndSettle();
  }

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  testWidgets(
    'khoản có lãi + khoản không lãi: mỗi khoản một lần trả đúng số tất toán, làm tròn',
    (tester) async {
      await pumpAction(tester, [withInterest, plain], {1, 2});

      await confirm(tester);

      verifyPaid(1, 10834000).called(1);
      verifyPaid(2, 500000).called(1);
      await drainToast(tester);
    },
  );

  testWidgets(
    'hộp xác nhận hiện đúng tổng phải thu GỒM lãi, cùng số với các lần trả',
    (tester) async {
      await pumpAction(tester, [withInterest, plain], {1, 2});

      await tester.tap(find.text('tất toán'));
      await tester.pumpAndSettle();

      expect(find.text('Tất toán 2 khoản?'), findsOneWidget);
      // 10.834.000 + 500.000 = 11.334.000, đúng bằng tổng hai lần trả sẽ ghi.
      expect(find.text(plusMoney('11.334.000')), findsOneWidget);
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'hai chiều: khoản đi vay có lãi cũng đúng số, KHÔNG cộng lẫn với phải thu',
    (tester) async {
      await pumpAction(tester, [withInterest, borrowed], {1, 3});

      await tester.tap(find.text('tất toán'));
      await tester.pumpAndSettle();

      expect(find.text(plusMoney('10.834.000')), findsOneWidget);
      expect(find.text(minusMoney('4.333.600')), findsOneWidget);
      // Không có số nào là tổng hai chiều.
      expect(find.text(plusMoney('6.500.400')), findsNothing);

      await tester.tap(find.text('Tất toán').last);
      await tester.pumpAndSettle();

      verifyPaid(1, 10834000).called(1);
      verifyPaid(3, 4333600).called(1);
      await drainToast(tester);
    },
  );

  testWidgets('Huỷ không ghi gì', (tester) async {
    await pumpAction(tester, [withInterest], {1});

    await tester.tap(find.text('tất toán'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();

    verifyNever(
      () => paymentRepo.create(
        debtId: any(named: 'debtId'),
        amount: any(named: 'amount'),
        date: any(named: 'date'),
        note: any(named: 'note'),
      ),
    );
  });
}
