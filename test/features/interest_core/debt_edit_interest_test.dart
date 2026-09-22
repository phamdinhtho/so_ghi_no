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
import 'package:so_ghi_no/features/debt_edit/debt_edit_screen.dart';
import 'package:so_ghi_no/features/interest_core/interest_section.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _MockContactRepository extends Mock implements ContactRepository {}

class _FixedDate extends CurrentDateNotifier {
  @override
  DateTime build() => DateTime(2026, 9, 21);
}

/// The debt edit screen with interest (`BF-DEBT-04` `REQ-3.1`, `AC-DEBT-04-10`,
/// `EC-06`): the rate, unit and method are editable **until the first payment**, and
/// from then on they are shown read-only with the reason — changing them would
/// rewrite what every earlier payment was applied to (`BR-59`).
void main() {
  late _MockDebtRepository debts;
  late _MockPaymentRepository payments;
  late _MockContactRepository contacts;

  const anhTuan = Contact(id: 1, name: 'Anh Tuấn', colorIndex: 2, createdAt: 0);

  const terms = InterestTerms(
    ratePpm: 27800,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  const withInterest = Debt(
    id: 7,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 10000000,
    date: '2026-06-21',
    dueDate: '2027-06-21',
    createdAt: 0,
    interest: terms,
  );

  const aPayment = Payment(
    id: 1,
    debtId: 7,
    amount: 1000000,
    date: '2026-09-21',
    createdAt: 0,
  );

  setUpAll(() {
    registerFallbackValue(withInterest);
  });

  setUp(() {
    debts = _MockDebtRepository();
    payments = _MockPaymentRepository();
    contacts = _MockContactRepository();
    when(() => contacts.getAll()).thenAnswer((_) async => const [anhTuan]);
    when(() => debts.update(any())).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester, {
    required Debt debt,
    List<Payment> paid = const [],
  }) async {
    when(() => debts.getAll()).thenAnswer((_) async => [debt]);
    when(() => payments.getAll()).thenAnswer((_) async => paid);

    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          debtRepositoryProvider.overrideWithValue(debts),
          paymentRepositoryProvider.overrideWithValue(payments),
          contactRepositoryProvider.overrideWithValue(contacts),
          currencySymbolProvider.overrideWithValue('đ'),
          currentDateProvider.overrideWith(_FixedDate.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DebtEditScreen(debtId: 7),
                  ),
                ),
                child: const Text('mở form sửa'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở form sửa'));
    await tester.pumpAndSettle();
  }

  Debt captured() =>
      verify(() => debts.update(captureAny())).captured.single as Debt;

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  group('CHƯA có lần trả: sửa được lãi', () {
    testWidgets(
      'form mở với điều khoản đang lưu, đúng đơn vị đã nhập (BR-64)',
      (tester) async {
        await pump(tester, debt: withInterest);

        final rate = find.descendant(
          of: find.byType(InterestSection),
          matching: find.byType(TextField),
        );
        expect(tester.widget<TextField>(rate.first).controller!.text, '2,78');
        expect(find.widgetWithText(ChoiceChip, '12'), findsOneWidget);
        // Chưa khoá: không có câu giải thích khoá.
        expect(find.textContaining('không đổi được lãi suất'), findsNothing);
      },
    );

    testWidgets('đổi lãi 2,78 → 1,5, giữ nguyên các phần khác, rồi lưu', (
      tester,
    ) async {
      await pump(tester, debt: withInterest);

      final rate = find
          .descendant(
            of: find.byType(InterestSection),
            matching: find.byType(TextField),
          )
          .first;
      await tester.enterText(rate, '1,5');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      final saved = captured();
      expect(saved.interest!.ratePpm, 15000);
      expect(saved.interest!.termMonths, 12);
      expect(saved.interest!.rateUnit, InterestRateUnit.month);
      expect(saved.id, 7);
      await drainToast(tester);
    });

    testWidgets('xoá lãi về 0 → khoản không còn lãi (interest == null)', (
      tester,
    ) async {
      await pump(tester, debt: withInterest);

      final rate = find
          .descendant(
            of: find.byType(InterestSection),
            matching: find.byType(TextField),
          )
          .first;
      await tester.enterText(rate, '');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      expect(captured().interest, isNull);
      await drainToast(tester);
    });

    testWidgets('khoản chưa có lãi thêm lãi được khi chưa có lần trả', (
      tester,
    ) async {
      await pump(
        tester,
        debt: withInterest.copyWith(interest: null, dueDate: null),
      );

      final rate = find
          .descendant(
            of: find.byType(InterestSection),
            matching: find.byType(TextField),
          )
          .first;
      await tester.enterText(rate, '2');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '6'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      final saved = captured();
      expect(saved.interest!.ratePpm, 20000);
      expect(saved.interest!.termMonths, 6);
      // Hạn trả điền từ kỳ hạn: 21/06/2026 + 6 tháng.
      expect(saved.dueDate, '2026-12-21');
      await drainToast(tester);
    });
  });

  group('ĐÃ có lần trả: KHOÁ (REQ-3.1, AC-DEBT-04-10)', () {
    testWidgets('chỉ đọc, hiện điều khoản và LÝ DO, không có ô nhập lãi', (
      tester,
    ) async {
      await pump(tester, debt: withInterest, paid: const [aPayment]);

      expect(
        find.descendant(
          of: find.byType(InterestSection),
          matching: find.byType(TextField),
        ),
        findsNothing,
      );
      expect(
        find.text('2,78%/tháng · 12 tháng · giảm dần theo nợ hiện tại'),
        findsOneWidget,
      );
      expect(
        find.textContaining('không đổi được lãi suất hay cách tính'),
        findsOneWidget,
      );
    });

    testWidgets('sửa ghi chú rồi lưu: điều khoản lãi giữ NGUYÊN, không mất', (
      tester,
    ) async {
      await pump(tester, debt: withInterest, paid: const [aPayment]);

      await tester.enterText(
        find.widgetWithText(TextField, 'Ghi chú'),
        'sửa ghi chú',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      final saved = captured();
      expect(
        saved.interest,
        terms,
        reason: 'điều khoản bị khoá phải còn nguyên',
      );
      expect(saved.note, 'sửa ghi chú');
      await drainToast(tester);
    });

    testWidgets(
      'khoản KHÔNG lãi đã có lần trả: không thêm lãi được, nói rõ vì sao',
      (tester) async {
        await pump(
          tester,
          debt: withInterest.copyWith(interest: null),
          paid: const [aPayment],
        );

        expect(find.text('Không có lãi'), findsOneWidget);
        expect(
          find.textContaining('không đổi được lãi suất hay cách tính'),
          findsOneWidget,
        );

        await tester.tap(find.text('Lưu'));
        await tester.pumpAndSettle();
        expect(captured().interest, isNull);
        await drainToast(tester);
      },
    );
  });
}
