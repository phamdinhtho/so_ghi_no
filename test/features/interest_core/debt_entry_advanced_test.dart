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
import 'package:so_ghi_no/features/interest_core/interest_draft.dart';
import 'package:so_ghi_no/features/interest_core/interest_section.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/date_format.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockContactRepository extends Mock implements ContactRepository {}

/// The debt form with the **advanced** interest options wired in (`BF-DEBT-04`
/// lát 2, `REQ-3.1`, `REQ-5.1`, `AC-DEBT-04-24`, `-54`, `-55`, `-57`).
///
/// The advanced screen and the card are tested on their own; this file is about
/// what the *form* does with them — what reaches the repository, and what stops a
/// save.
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
  final termEnd12 = DebtCalc.termEnd(today, 12);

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
    tester.view.physicalSize = const Size(800, 3200);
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

    await tester.tap(find.text('Tôi cho vay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chưa chọn đối tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anh Tuấn'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '10000000');
    await tester.pumpAndSettle();
  }

  Finder key(String name) => find.byKey(ValueKey(name));

  /// 2%/tháng, 12 tháng — the basic card, filled.
  Future<void> basicInterest(WidgetTester tester) async {
    await tester.enterText(
      find
          .descendant(
            of: find.byType(InterestSection),
            matching: find.byType(TextField),
          )
          .first,
      '2',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '12'));
    await tester.pumpAndSettle();
  }

  /// Opens the advanced screen, runs [act], and taps Xong.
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

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  void verifyNotSaved() => verifyNever(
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

  VerificationResult verifyCreated({
    required InterestTerms interest,
    required String? dueDate,
  }) => verify(
    () => debts.create(
      contactId: 1,
      direction: DebtDirection.lend,
      principal: 10000000,
      date: any(named: 'date'),
      dueDate: dueDate,
      note: null,
      interest: interest,
    ),
  );

  const basic = InterestTerms(
    ratePpm: 20000,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  group('không mở tầng nâng cao: lưu y hệt lát 1 (BR-77 (a))', () {
    testWidgets('điều khoản lưu có đủ mặc định nâng cao', (tester) async {
      await pump(tester);
      await basicInterest(tester);

      await save(tester);

      verifyCreated(interest: basic, dueDate: termEnd12).called(1);
      await drainToast(tester);
    });
  });

  group('lãi kép (AC-24, AC-54, REQ-5.1)', () {
    testWidgets('bật + xác nhận: lưu kèm compound', (tester) async {
      await pump(tester);
      await basicInterest(tester);

      await advanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
        await tester.tap(key('advanced-compound-agreed'));
        await tester.pump();
      });
      await save(tester);

      verifyCreated(
        interest: basic.copyWith(compound: true),
        dueDate: termEnd12,
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('bật mà CHƯA xác nhận: KHÔNG lưu, thẻ nói cần xác nhận', (
      tester,
    ) async {
      await pump(tester);
      await basicInterest(tester);

      await advanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
      });
      await save(tester);

      verifyNotSaved();
      expect(
        find.textContaining('xác nhận hai bên đã thoả thuận'),
        findsOneWidget,
      );
      expect(find.byType(DebtEntryScreen), findsOneWidget);
    });

    testWidgets('xác nhận xong thì lỗi biến mất và lưu được', (tester) async {
      await pump(tester);
      await basicInterest(tester);
      await advanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
      });
      await save(tester);
      verifyNotSaved();

      await advanced(tester, () async {
        await tester.tap(key('advanced-compound-agreed'));
        await tester.pump();
      });
      expect(
        find.textContaining('xác nhận hai bên đã thoả thuận'),
        findsNothing,
      );
      await save(tester);

      verifyCreated(
        interest: basic.copyWith(compound: true),
        dueDate: termEnd12,
      ).called(1);
      await drainToast(tester);
    });

    testWidgets(
      'kép đang bật: "Cố định" ở thẻ mờ, nên không có tổ hợp kép + cố '
      'định nào để lưu (AC-54)',
      (tester) async {
        await pump(tester);
        await basicInterest(tester);
        await advanced(tester, () async {
          await tester.tap(key('advanced-compound'));
          await tester.pump();
          await tester.tap(key('advanced-compound-agreed'));
          await tester.pump();
        });

        await tester.tap(find.text('Cố định\ntrên nợ ban đầu'));
        await tester.pumpAndSettle();
        await save(tester);

        verifyCreated(
          interest: basic.copyWith(compound: true),
          dueDate: termEnd12,
        ).called(1);
        await drainToast(tester);
      },
    );
  });

  group('lãi quá hạn suất riêng (AC-25, AC-56)', () {
    testWidgets('gõ lãi quá hạn: lưu kèm đúng số và đơn vị', (tester) async {
      await pump(tester);
      await basicInterest(tester);

      await advanced(tester, () async {
        await tester.enterText(key('advanced-overdue-rate'), '5');
        await tester.pump();
      });
      await save(tester);

      verifyCreated(
        interest: basic.copyWith(
          overdueRatePpm: 50000,
          overdueRateUnit: InterestRateUnit.month,
        ),
        dueDate: termEnd12,
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('vượt trần 20%/năm chỉ CẢNH BÁO, vẫn lưu (AC-56)', (
      tester,
    ) async {
      await pump(tester);
      // Trong hạn 1%/tháng (12%/năm) — dưới trần.
      await tester.enterText(
        find
            .descendant(
              of: find.byType(InterestSection),
              matching: find.byType(TextField),
            )
            .first,
        '1',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '12'));
      await tester.pumpAndSettle();

      await advanced(tester, () async {
        await tester.enterText(key('advanced-overdue-rate'), '2');
        await tester.pump();
      });
      expect(
        find.textContaining('Lãi quá hạn 2%/tháng = 24%/năm'),
        findsOneWidget,
      );

      await save(tester);

      verifyCreated(
        interest: basic.copyWith(
          ratePpm: 10000,
          overdueRatePpm: 20000,
          overdueRateUnit: InterestRateUnit.month,
        ),
        dueDate: termEnd12,
      ).called(1);
      await drainToast(tester);
    });
  });

  group('mốc từ hạn trả (AC-07, AC-55, AC-57, REQ-3.1)', () {
    testWidgets('kỳ hạn điền sẵn hạn trả, nên "từ hạn trả" lưu được', (
      tester,
    ) async {
      await pump(tester);
      await basicInterest(tester);

      await advanced(tester, () async {
        await tester.tap(find.text('Từ hạn trả'));
        await tester.pump();
      });
      await save(tester);

      verifyCreated(
        interest: basic.copyWith(startsFrom: InterestStart.dueDate),
        dueDate: termEnd12,
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('xoá hạn trả rồi lưu: KHÔNG lưu, nói cần hạn trả (AC-57)', (
      tester,
    ) async {
      await pump(tester);
      await basicInterest(tester);
      await advanced(tester, () async {
        await tester.tap(find.text('Từ hạn trả'));
        await tester.pump();
      });

      await tester.tap(find.byTooltip('Bỏ hạn trả'));
      await tester.pumpAndSettle();
      await save(tester);

      verifyNotSaved();
      expect(find.text(InterestDraft.dueDateRequired), findsOneWidget);
      expect(find.byType(DebtEntryScreen), findsOneWidget);
    });

    testWidgets('đổi về "từ ngày phát sinh" thì hết lỗi và lưu được, không '
        'hạn trả', (tester) async {
      await pump(tester);
      await basicInterest(tester);
      await advanced(tester, () async {
        await tester.tap(find.text('Từ hạn trả'));
        await tester.pump();
      });
      await tester.tap(find.byTooltip('Bỏ hạn trả'));
      await tester.pumpAndSettle();
      await save(tester);
      verifyNotSaved();

      await advanced(tester, () async {
        await tester.tap(find.textContaining('Từ ngày'));
        await tester.pump();
      });
      expect(find.text(InterestDraft.dueDateRequired), findsNothing);
      await save(tester);

      verifyCreated(interest: basic, dueDate: null).called(1);
      await drainToast(tester);
    });

    testWidgets('đổi sang "từ hạn trả" bỏ lãi quá hạn đã gõ, không lưu nó '
        '(AC-55)', (tester) async {
      await pump(tester);
      await basicInterest(tester);
      await advanced(tester, () async {
        await tester.enterText(key('advanced-overdue-rate'), '5');
        await tester.pump();
        await tester.tap(find.text('Từ hạn trả'));
        await tester.pump();
      });
      await save(tester);

      verifyCreated(
        interest: basic.copyWith(startsFrom: InterestStart.dueDate),
        dueDate: termEnd12,
      ).called(1);
      await drainToast(tester);
    });
  });

  group('tắt lãi thì tầng nâng cao không còn liên quan', () {
    testWidgets(
      'bật kép (chưa xác nhận) rồi xoá lãi về 0: lưu được, không lãi',
      (tester) async {
        await pump(tester);
        await basicInterest(tester);
        await advanced(tester, () async {
          await tester.tap(key('advanced-compound'));
          await tester.pump();
        });

        await tester.enterText(
          find
              .descendant(
                of: find.byType(InterestSection),
                matching: find.byType(TextField),
              )
              .first,
          '',
        );
        await tester.pumpAndSettle();
        await save(tester);

        verify(
          () => debts.create(
            contactId: 1,
            direction: DebtDirection.lend,
            principal: 10000000,
            date: any(named: 'date'),
            dueDate: null,
            note: null,
            interest: null,
          ),
        ).called(1);
        await drainToast(tester);
      },
    );
  });

  group('bỏ dở form', () {
    testWidgets('chỉ bật một tuỳ chọn nâng cao (đã có lãi) vẫn hỏi trước khi '
        'mất', (tester) async {
      await pump(tester);
      await basicInterest(tester);
      await advanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
      });

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Bỏ khoản nợ đang ghi?'), findsOneWidget);
    });
  });
}
