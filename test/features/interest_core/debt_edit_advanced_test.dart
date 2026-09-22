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
import 'package:so_ghi_no/features/interest_core/interest_draft.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _MockContactRepository extends Mock implements ContactRepository {}

class _FixedDate extends CurrentDateNotifier {
  @override
  DateTime build() => DateTime(2026, 9, 21);
}

/// The debt edit screen with the **advanced** interest options (`BF-DEBT-04` lát 2,
/// `REQ-3.1`, `REQ-8`, `AC-DEBT-04-55`, `-57`, `-58`): editable until the first
/// payment, then read-only with the reason.
void main() {
  late _MockDebtRepository debts;
  late _MockPaymentRepository payments;
  late _MockContactRepository contacts;

  const anhTuan = Contact(id: 1, name: 'Anh Tuấn', colorIndex: 2, createdAt: 0);

  const basic = InterestTerms(
    ratePpm: 20000,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  Debt debtWith(InterestTerms terms, {String? dueDate = '2027-06-21'}) => Debt(
    id: 7,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 10000000,
    date: '2026-06-21',
    dueDate: dueDate,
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
    registerFallbackValue(debtWith(basic));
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

    tester.view.physicalSize = const Size(800, 3200);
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

  Finder key(String name) => find.byKey(ValueKey(name));

  Debt captured() =>
      verify(() => debts.update(captureAny())).captured.single as Debt;

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  Future<void> advanced(
    WidgetTester tester,
    Future<void> Function() act,
  ) async {
    await tester.ensureVisible(key('interest-advanced-button'));
    await tester.pumpAndSettle();
    await tester.tap(key('interest-advanced-button'));
    await tester.pumpAndSettle();
    await act();
    await tester.tap(key('advanced-done'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
  }

  group('CHƯA có lần trả: sửa được cả tầng nâng cao', () {
    testWidgets('mở khoản có lãi kép: chip, số đếm, và màn nâng cao đúng '
        'trạng thái đã lưu', (tester) async {
      await pump(tester, debt: debtWith(basic.copyWith(compound: true)));

      expect(find.widgetWithText(ActionChip, 'Lãi kép'), findsOneWidget);
      expect(
        find.descendant(
          of: key('interest-advanced-count'),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(ActionChip, 'Lãi kép'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(key('advanced-compound')).value,
        isTrue,
      );
      // Điều khoản đã lưu là điều khoản đã xác nhận: không bắt tick lần nữa.
      expect(
        tester.widget<CheckboxListTile>(key('advanced-compound-agreed')).value,
        isTrue,
      );
    });

    testWidgets('thêm lãi quá hạn rồi lưu: điều khoản mới mang lãi quá hạn', (
      tester,
    ) async {
      await pump(tester, debt: debtWith(basic));

      await advanced(tester, () async {
        await tester.enterText(key('advanced-overdue-rate'), '5');
        await tester.pump();
      });
      await save(tester);

      final saved = captured();
      expect(saved.interest!.overdueRatePpm, 50000);
      expect(saved.interest!.overdueRateUnit, InterestRateUnit.month);
      expect(saved.interest!.compound, isFalse);
      await drainToast(tester);
    });

    testWidgets('gỡ lãi kép rồi lưu: về lãi thường, đủ mặc định', (
      tester,
    ) async {
      await pump(tester, debt: debtWith(basic.copyWith(compound: true)));

      await advanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
      });
      await save(tester);

      expect(captured().interest, basic);
      await drainToast(tester);
    });

    testWidgets('khoản đang "từ hạn trả": xoá hạn trả được, nhưng lưu thì bị '
        'chặn kèm lý do (AC-57)', (tester) async {
      await pump(
        tester,
        debt: debtWith(basic.copyWith(startsFrom: InterestStart.dueDate)),
      );

      await tester.tap(find.byTooltip('Bỏ hạn trả'));
      await tester.pumpAndSettle();
      await save(tester);

      verifyNever(() => debts.update(any()));
      expect(find.text(InterestDraft.dueDateRequired), findsOneWidget);
      expect(find.byType(DebtEditScreen), findsOneWidget);
    });

    testWidgets('bấm lưu hỏng rồi đổi mốc về "từ ngày phát sinh": lưu được, '
        'không hạn trả', (tester) async {
      await pump(
        tester,
        debt: debtWith(basic.copyWith(startsFrom: InterestStart.dueDate)),
      );
      await tester.tap(find.byTooltip('Bỏ hạn trả'));
      await tester.pumpAndSettle();
      await save(tester);
      verifyNever(() => debts.update(any()));

      await advanced(tester, () async {
        await tester.tap(find.textContaining('Từ ngày'));
        await tester.pump();
      });
      await save(tester);

      final saved = captured();
      expect(saved.dueDate, isNull);
      expect(saved.interest, basic);
      await drainToast(tester);
    });

    testWidgets('kép chưa xác nhận (bật trong lúc sửa): không lưu', (
      tester,
    ) async {
      await pump(tester, debt: debtWith(basic));

      await advanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
      });
      await save(tester);

      verifyNever(() => debts.update(any()));
      expect(
        find.textContaining('xác nhận hai bên đã thoả thuận'),
        findsOneWidget,
      );
    });
  });

  group('ĐÃ có lần trả: KHOÁ cả tầng nâng cao (REQ-8, AC-58)', () {
    testWidgets(
      'lãi kép + lãi quá hạn: chỉ đọc, nêu đủ, không có nút nâng cao, '
      'lý do nói tới cả các tuỳ chọn nâng cao',
      (tester) async {
        await pump(
          tester,
          debt: debtWith(
            basic.copyWith(
              compound: true,
              overdueRatePpm: 50000,
              overdueRateUnit: InterestRateUnit.month,
            ),
          ),
          paid: const [aPayment],
        );

        expect(key('interest-advanced-button'), findsNothing);
        expect(
          find.text(
            '2%/tháng · 12 tháng · giảm dần theo nợ hiện tại · lãi kép · '
            'quá hạn 5%/tháng',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('kể cả lãi kép, lãi quá hạn'),
          findsOneWidget,
        );
      },
    );

    testWidgets('lưu (đổi ghi chú): điều khoản nâng cao giữ NGUYÊN', (
      tester,
    ) async {
      final terms = basic.copyWith(
        compound: true,
        overdueRatePpm: 50000,
        overdueRateUnit: InterestRateUnit.month,
      );
      await pump(tester, debt: debtWith(terms), paid: const [aPayment]);

      await tester.enterText(
        find.widgetWithText(TextField, 'Ghi chú'),
        'ghi chú mới',
      );
      await tester.pumpAndSettle();
      await save(tester);

      expect(captured().interest, terms);
      await drainToast(tester);
    });

    testWidgets('mốc "từ hạn trả" đã khoá: hạn trả ĐỔI ĐƯỢC nhưng không XOÁ '
        'được — nếu không khoản sẽ không tính nổi', (tester) async {
      await pump(
        tester,
        debt: debtWith(basic.copyWith(startsFrom: InterestStart.dueDate)),
        paid: const [aPayment],
      );

      expect(find.textContaining('tính từ hạn trả'), findsOneWidget);
      expect(
        find.byTooltip('Bỏ hạn trả'),
        findsNothing,
        reason: 'không có nút xoá hạn trả',
      );
      expect(find.text('Không có hạn'), findsNothing);
    });

    testWidgets('khoản lãi thường đã có lần trả: hạn trả vẫn xoá được như '
        'trước', (tester) async {
      await pump(tester, debt: debtWith(basic), paid: const [aPayment]);

      expect(find.byTooltip('Bỏ hạn trả'), findsOneWidget);

      await tester.tap(find.byTooltip('Bỏ hạn trả'));
      await tester.pumpAndSettle();
      await save(tester);

      expect(captured().dueDate, isNull);
      await drainToast(tester);
    });

    testWidgets('khoản CHƯA có lần trả và từ hạn trả: hạn trả xoá được (rồi bị '
        'chặn ở bước lưu — ca trên)', (tester) async {
      await pump(
        tester,
        debt: debtWith(basic.copyWith(startsFrom: InterestStart.dueDate)),
      );

      expect(find.byTooltip('Bỏ hạn trả'), findsOneWidget);
    });
  });
}
