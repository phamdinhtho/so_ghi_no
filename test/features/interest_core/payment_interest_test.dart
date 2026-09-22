import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/features/payment_entry/payment_form_sheet.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class _MockContactRepository extends Mock implements ContactRepository {}

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);
  final DateTime _value;

  @override
  DateTime build() => _value;
}

/// Recording a payment against a debt **with interest** (`BF-DEBT-04` `T17`,
/// `REQ-11`, `AC-DEBT-04-44`): the amount field opens on **what settles it today,
/// rounded to whole đồng**, and overpaying is judged on that same rounded number.
///
/// Nobody can pay 0,4322 đồng, so paying the figure the field opens with must
/// *settle* the debt — not leave a sliver, not raise an overpayment warning.
void main() {
  late _MockContactRepository contactRepo;
  late _MockDebtRepository debtRepo;
  late _MockPaymentRepository paymentRepo;

  const anhNam = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);

  /// 10.000.000đ · 2,78%/tháng · từ 21/06/2026 → hôm nay 21/09/2026 = đúng 3 tháng
  /// = 834.000đ lãi → tất toán **10.834.000đ**.
  const threeMonths = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 10000000,
    date: '2026-06-21',
    dueDate: '2027-06-21',
    createdAt: 0,
    interest: InterestTerms(
      ratePpm: 27800,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
    ),
  );

  /// 1.000.000đ · 3,7037%/tháng · 1 ngày → lãi **1.234,5666đ**, tất toán chính xác
  /// 1.001.234,5666đ, làm tròn **1.001.235đ**.
  const oddCents = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-01-01',
    createdAt: 0,
    interest: InterestTerms(
      ratePpm: 37037,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
    ),
  );

  setUpAll(() {
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    contactRepo = _MockContactRepository();
    debtRepo = _MockDebtRepository();
    paymentRepo = _MockPaymentRepository();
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

  Future<void> pumpSheet(
    WidgetTester tester, {
    required Debt debt,
    required DateTime today,
  }) async {
    when(() => contactRepo.getAll()).thenAnswer((_) async => const [anhNam]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => [debt]);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => const <Payment>[]);

    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
          currentDateProvider.overrideWith(() => _FixedDate(today)),
          // These tests are about the 4-decimal figures: the switch turned on.
          showInterestDecimalsProvider.overrideWithValue(true),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: PaymentFormSheet(debtId: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder amountField() => find.widgetWithText(TextField, 'Số tiền *');

  String amountText(WidgetTester tester) =>
      tester.widget<TextField>(amountField()).controller!.text;

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  VerificationResult verifyPaid(int amount, String date) => verify(
    () => paymentRepo.create(debtId: 1, amount: amount, date: date, note: null),
  );

  group('ô số tiền mở ra đúng SỐ TẤT TOÁN đã làm tròn (REQ-11)', () {
    testWidgets(
      '3 tháng lãi: 10.000.000 + 834.000 = 10.834.000, kèm gốc/lãi tách riêng',
      (tester) async {
        await pumpSheet(
          tester,
          debt: threeMonths,
          today: DateTime(2026, 9, 21),
        );

        expect(amountText(tester), '10.834.000');
        // Hai số riêng, không chỉ một tổng (BR-57).
        expect(find.text('Gốc còn lại'), findsOneWidget);
        expect(find.text('Lãi tích luỹ'), findsOneWidget);
        expect(find.text(plusMoney('834.000,0000')), findsWidgets);
        expect(find.text('Tất toán hôm nay'), findsOneWidget);
      },
    );

    testWidgets(
      'lãi lẻ 1.234,5666: ô mở ra 1.001.235 — số nguyên, trả được thật',
      (tester) async {
        await pumpSheet(tester, debt: oddCents, today: DateTime(2026, 1, 2));

        expect(amountText(tester), '1.001.235');
        // Số chính xác vẫn hiện ở chi tiết, không bị mất.
        expect(find.text(plusMoney('1.234,5666')), findsWidgets);
      },
    );
  });

  group(
    'trả ĐÚNG số ô mở ra thì TẤT TOÁN, không cảnh báo trả dư (AC-DEBT-04-44)',
    () {
      testWidgets(
        'lưu số tiền điền sẵn: một lần trả, ngày hôm nay, không hộp cảnh báo',
        (tester) async {
          await pumpSheet(
            tester,
            debt: threeMonths,
            today: DateTime(2026, 9, 21),
          );

          await tester.tap(find.text('Lưu lần trả'));
          await tester.pumpAndSettle();

          verifyPaid(10834000, '2026-09-21').called(1);
          expect(find.textContaining('Số tiền vượt'), findsNothing);
          await drainToast(tester);
        },
      );

      testWidgets(
        'lãi lẻ: trả 1.001.235 (dư 0,4334) vẫn KHÔNG bị coi là trả dư',
        (tester) async {
          await pumpSheet(tester, debt: oddCents, today: DateTime(2026, 1, 2));

          await tester.tap(find.text('Lưu lần trả'));
          await tester.pumpAndSettle();

          verifyPaid(1001235, '2026-01-02').called(1);
          expect(find.textContaining('Số tiền vượt'), findsNothing);
          await drainToast(tester);
        },
      );

      testWidgets(
        'lãi lẻ: trả 1.001.234 (thiếu 0,5666) lưu được, không cảnh báo — còn 1 đ',
        (tester) async {
          await pumpSheet(tester, debt: oddCents, today: DateTime(2026, 1, 2));

          await tester.enterText(amountField(), '1001234');
          await tester.pumpAndSettle();
          await tester.tap(find.text('Lưu lần trả'));
          await tester.pumpAndSettle();

          verifyPaid(1001234, '2026-01-02').called(1);
          await drainToast(tester);
        },
      );
    },
  );

  group('trả DƯ được xét trên số đã làm tròn (BR-15, BR-62)', () {
    testWidgets('trả hơn số tất toán 1 đồng → cảnh báo, nêu đúng phần dư 1 đ', (
      tester,
    ) async {
      await pumpSheet(tester, debt: threeMonths, today: DateTime(2026, 9, 21));

      await tester.enterText(amountField(), '10834001');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Số tiền vượt số còn lại ${money('1')}'),
        findsOneWidget,
      );
      // Chưa lưu gì cho tới khi người dùng xác nhận.
      verifyNever(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      );
    });

    testWidgets('lãi lẻ: trả 1.001.236 → dư 1 đ (không phải 1,4334)', (
      tester,
    ) async {
      await pumpSheet(tester, debt: oddCents, today: DateTime(2026, 1, 2));

      await tester.enterText(amountField(), '1001236');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Số tiền vượt số còn lại ${money('1')}'),
        findsOneWidget,
      );
    });
  });

  group('ngày trả đổi số tất toán: lãi tính ĐẾN ngày ghi trên lần trả', () {
    testWidgets('form mở đúng ngày hôm nay; cảnh báo xét theo ngày đó', (
      tester,
    ) async {
      // Hôm nay 21/09 nhưng khoản mới phát sinh đúng hôm nay → chưa có lãi.
      final fresh = threeMonths.copyWith(
        date: '2026-09-21',
        dueDate: '2027-09-21',
      );
      await pumpSheet(tester, debt: fresh, today: DateTime(2026, 9, 21));

      expect(amountText(tester), '10.000.000');
      expect(
        find.text(plusMoney('0,0000')),
        findsNothing,
        reason: 'lãi 0 hiện muted, không dấu +',
      );
    });
  });
}
