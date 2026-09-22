import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/features/debt_entry/debt_entry_screen.dart';
import 'package:so_ghi_no/features/interest_core/interest_section.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/date_format.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockContactRepository extends Mock implements ContactRepository {}

/// The debt form with the **Lãi suất** card wired in (`BF-DEBT-04` `REQ-1`…`REQ-3`,
/// `AC-DEBT-04-01`, `-16`, `-17`, `-40`, `-41`).
///
/// Widget tests of the card alone are in `interest_section_test.dart`; this file
/// is about what the *screen* does with it — what reaches the repository, and what
/// the Hạn trả field becomes.
void main() {
  late _MockDebtRepository debts;
  late _MockContactRepository contacts;

  const anhTuan = Contact(id: 1, name: 'Anh Tuấn', colorIndex: 2, createdAt: 0);
  const saved = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 10000000,
    date: '2026-08-22',
    createdAt: 0,
  );

  final today = toStorageDate(todayDateOnly());

  setUpAll(() {
    registerFallbackValue(DebtDirection.lend);
    registerFallbackValue(
      const InterestTerms(
        ratePpm: 1,
        rateUnit: InterestRateUnit.month,
        method: InterestMethod.declining,
        termMonths: 1,
      ),
    );
  });

  setUp(() {
    debts = _MockDebtRepository();
    contacts = _MockContactRepository();
    when(() => debts.getAll()).thenAnswer((_) async => const <Debt>[]);
    when(() => contacts.getAll()).thenAnswer((_) async => [anhTuan]);
    when(
      () => debts.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
        interest: any(named: 'interest'),
      ),
    ).thenAnswer((_) async => saved);
  });

  Future<void> pump(WidgetTester tester) async {
    // Tall enough that the whole form is built: the card sits below Hạn trả, and a
    // `ListView` only builds what is near the viewport.
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          debtRepositoryProvider.overrideWithValue(debts),
          contactRepositoryProvider.overrideWithValue(contacts),
          currencySymbolProvider.overrideWithValue('đ'),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DebtEntryScreen()),
                ),
                child: const Text('mở form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở form'));
    await tester.pumpAndSettle();

    // The parts every case shares: direction, contact, amount.
    await tester.tap(find.text('Tôi cho vay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chưa chọn đối tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anh Tuấn'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '10000000');
    await tester.pumpAndSettle();
  }

  Finder rateField() => find
      .descendant(
        of: find.byType(InterestSection),
        matching: find.byType(TextField),
      )
      .first;

  Future<void> typeRate(WidgetTester tester, String text) async {
    await tester.enterText(rateField(), text);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
  }

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  VerificationResult verifyCreated({
    InterestTerms? interest,
    Object? dueDate = anything,
  }) => verify(
    () => debts.create(
      contactId: 1,
      direction: DebtDirection.lend,
      principal: 10000000,
      date: any(named: 'date'),
      dueDate: dueDate is Matcher ? any(named: 'dueDate') : dueDate as String?,
      note: null,
      interest: interest,
    ),
  );

  testWidgets(
    'lãi 0% (mặc định): lưu y hệt trước — interest == null (AC-DEBT-04-01)',
    (tester) async {
      await pump(tester);

      await save(tester);

      verifyCreated(interest: null, dueDate: null).called(1);
      await drainToast(tester);
    },
  );

  testWidgets(
    'lãi 2,78%/tháng + kỳ hạn 12: lưu kèm điều khoản, hạn trả tự điền (AC-DEBT-04-17, -40)',
    (tester) async {
      await pump(tester);

      await typeRate(tester, '2,78');
      await tester.tap(find.widgetWithText(ChoiceChip, '12'));
      await tester.pumpAndSettle();

      // Hạn trả điền theo kỳ hạn (REQ-2.3) và hiện rõ.
      final expectedDue = DebtCalc.termEnd(today, 12);
      expect(
        find.textContaining('Đáo hạn ${formatDisplayDate(expectedDue)}'),
        findsOneWidget,
      );

      await save(tester);

      verifyCreated(
        interest: const InterestTerms(
          ratePpm: 27800,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 12,
        ),
        dueDate: expectedDue,
      ).called(1);
      await drainToast(tester);
    },
  );

  testWidgets('đơn vị Năm và cách tính Cố định được lưu đúng', (tester) async {
    await pump(tester);

    await typeRate(tester, '12');
    await tester.tap(find.text('Năm'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '6'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Cố định'));
    await tester.pumpAndSettle();

    await save(tester);

    verifyCreated(
      interest: const InterestTerms(
        ratePpm: 120000,
        rateUnit: InterestRateUnit.year,
        method: InterestMethod.fixed,
        termMonths: 6,
      ),
      dueDate: DebtCalc.termEnd(today, 6),
    ).called(1);
    await drainToast(tester);
  });

  testWidgets(
    'có lãi mà chưa chọn kỳ hạn: KHÔNG lưu, báo lỗi tại thẻ (AC-DEBT-04-16)',
    (tester) async {
      await pump(tester);

      await typeRate(tester, '2,78');
      await save(tester);

      verifyNever(
        () => debts.create(
          contactId: any(named: 'contactId'),
          direction: any(named: 'direction'),
          principal: any(named: 'principal'),
          date: any(named: 'date'),
          dueDate: any(named: 'dueDate'),
          note: any(named: 'note'),
          interest: any(named: 'interest'),
        ),
      );
      expect(find.textContaining('Ghi hoặc chọn kỳ hạn'), findsOneWidget);
      // Vẫn ở form, giữ nguyên những gì đã gõ.
      expect(find.byType(DebtEntryScreen), findsOneWidget);
    },
  );

  testWidgets(
    'tắt lãi sau khi chọn kỳ hạn: hạn trả do kỳ hạn điền bị TRẢ LẠI, không tự đặt hạn (BR-11)',
    (tester) async {
      await pump(tester);

      await typeRate(tester, '2,78');
      await tester.tap(find.widgetWithText(ChoiceChip, '12'));
      await tester.pumpAndSettle();
      expect(find.text('Không có hạn'), findsNothing);

      // Xoá lãi về 0.
      await typeRate(tester, '');

      expect(find.text('Không có hạn'), findsOneWidget);
      await save(tester);
      verifyCreated(interest: null, dueDate: null).called(1);
      await drainToast(tester);
    },
  );

  testWidgets(
    'form có lãi mà bỏ dở thì hỏi trước khi mất (dirty tính cả lãi)',
    (tester) async {
      await pump(tester);
      await typeRate(tester, '1');

      // Quay lại bằng nút back hệ thống.
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Bỏ khoản nợ đang ghi?'), findsOneWidget);
    },
  );
}
