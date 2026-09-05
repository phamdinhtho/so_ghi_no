import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/features/contact_ledger/contact_ledger_screen.dart';
import 'package:so_ghi_no/features/debt_entry/debt_entry_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// `AF-03` of `BF-OVW-02` — recording a debt **from** one person's ledger.
///
/// This was the last open door of `BF-OVW-02`: the screen shipped with the slot
/// for it deliberately empty because `BF-DEBT-01` had not landed yet, and the
/// feature sat at `🟡` for two weeks with 18/18 tasks done. The store listing,
/// meanwhile, already said "theo từng người" (review 2026-08-29, `F-001`).
///
/// What is locked in here:
/// - the entry point is **visible** (tooltip + label), not a hidden gesture —
///   the lesson of `edit_entry_point_test.dart` next door;
/// - it opens the ordinary `BF-DEBT-01` form with **this** contact already
///   chosen and the direction still blank (`AC-DEBT-01-03`);
/// - the whole thing is short: FAB → direction → amount → Lưu, three taps
///   (`BF-DEBT-01` mục 10, KPI "≤ 5 chạm từ sổ của người đó");
/// - it is absent exactly when it should be: before the contact has loaded, and
///   while picking debts to settle.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const anhBa = Contact(id: 3, name: 'Anh Ba', colorIndex: 0, createdAt: 0);

  const existing = Debt(
    id: 1,
    contactId: 3,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    createdAt: 0,
  );

  const saved = Debt(
    id: 2,
    contactId: 3,
    direction: DebtDirection.lend,
    principal: 500000,
    date: '2026-09-05',
    createdAt: 0,
  );

  const fabTooltip = 'Ghi khoản nợ cho người này';

  setUpAll(() {
    registerFallbackValue(
      const Contact(id: 0, name: '', colorIndex: 0, createdAt: 0),
    );
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => [anhBa]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => [existing]);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => <Payment>[]);
  });

  void stubCreate() {
    when(
      () => debtRepo.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => saved);
  }

  List<Override> baseOverrides() => [
    contactRepositoryProvider.overrideWithValue(contactRepo),
    debtRepositoryProvider.overrideWithValue(debtRepo),
    paymentRepositoryProvider.overrideWithValue(paymentRepo),
  ];

  Future<void> pump(
    WidgetTester tester, {
    bool dark = false,
    List<Override> extra = const [],
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...baseOverrides(), ...extra],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const ContactLedgerScreen(contactId: 3),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  /// AppToast removes its overlay entry on a delayed timer. Let it fire before
  /// the test ends, or the framework fails on a pending timer after teardown.
  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  Finder inForm(Finder matching) =>
      find.descendant(of: find.byType(DebtEntryScreen), matching: matching);

  group('đường vào — thấy được, đúng chỗ (AF-03, REQ-14)', () {
    testWidgets('sổ đối tác có nút Ghi nợ THẤY ĐƯỢC, có tooltip', (
      tester,
    ) async {
      await pump(tester);

      // byTooltip, not byIcon: the assertion is that the control is
      // discoverable, and a tooltip is part of being discoverable — it is also
      // what a screen reader announces.
      expect(find.byTooltip(fabTooltip), findsOneWidget);
      expect(
        find.widgetWithText(FloatingActionButton, 'Ghi nợ'),
        findsOneWidget,
      );
    });

    testWidgets(
      'bấm vào mở form ghi nợ, đối tác ĐÃ chọn sẵn, chiều còn trống',
      (tester) async {
        await pump(tester);
        await tester.tap(find.byTooltip(fabTooltip));
        await tester.pumpAndSettle();

        expect(find.byType(DebtEntryScreen), findsOneWidget);
        // The person is already in the contact field — that is the whole point
        // of this entry point (`REQ-14.1`).
        expect(inForm(find.text('Anh Ba')), findsOneWidget);
        expect(inForm(find.text('Chưa chọn đối tác')), findsNothing);
        // Both directions are on offer and neither is chosen for the user
        // (`AC-DEBT-01-03`): saving now must complain about the direction.
        expect(inForm(find.text('Tôi cho vay')), findsOneWidget);
        expect(inForm(find.text('Tôi đi vay')), findsOneWidget);
      },
    );

    testWidgets('trạng thái rỗng (REQ-11) có nút Ghi khoản nợ, cũng mở form', (
      tester,
    ) async {
      when(() => debtRepo.getAll()).thenAnswer((_) async => <Debt>[]);
      await pump(tester);

      expect(find.text('Chưa có khoản nợ nào với Anh Ba'), findsOneWidget);
      final action = find.widgetWithText(FilledButton, 'Ghi khoản nợ');
      expect(action, findsOneWidget);

      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(find.byType(DebtEntryScreen), findsOneWidget);
      expect(inForm(find.text('Anh Ba')), findsOneWidget);
    });
  });

  group('luồng ngắn — KPI BF-DEBT-01 mục 10', () {
    testWidgets(
      'FAB → chiều → số tiền → Lưu: 3 chạm, ghi đúng người, về lại sổ',
      (tester) async {
        stubCreate();
        await pump(tester);

        // Tap 1 — open the form from the ledger.
        await tester.tap(find.byTooltip(fabTooltip));
        await tester.pumpAndSettle();
        // Tap 2 — direction. The contact needs no tap at all.
        await tester.tap(inForm(find.text('Tôi cho vay')));
        await tester.pumpAndSettle();
        // Typing is not a tap.
        await tester.enterText(inForm(find.byType(TextField)).first, '500000');
        await tester.pumpAndSettle();
        // Tap 3 — save.
        await tester.tap(inForm(find.text('Lưu')));
        await tester.pumpAndSettle();

        verify(
          () => debtRepo.create(
            // The id the ledger was opened with, not whoever is first in the
            // list — the failure mode this guards against is a debt written
            // against the wrong person without anyone noticing.
            contactId: 3,
            direction: DebtDirection.lend,
            principal: 500000,
            date: any(named: 'date'),
            dueDate: null,
            note: null,
          ),
        ).called(1);

        // Back on the ledger, which re-reads from the providers (`REQ-7`).
        expect(find.byType(DebtEntryScreen), findsNothing);
        expect(find.byType(ContactLedgerScreen), findsOneWidget);
        expect(find.textContaining('Đã ghi khoản nợ'), findsOneWidget);
        await drainToast(tester);
      },
    );
  });

  group('vắng mặt đúng lúc', () {
    testWidgets('chưa tải xong thì KHÔNG hiện nút', (tester) async {
      // With no contact there is nobody to record a debt for, and a form that
      // opens on "Chưa chọn đối tác" would be the old flow wearing a new button.
      await pump(
        tester,
        settle: false,
        extra: [
          contactLedgerProvider.overrideWith(
            (ref, id) => const AsyncLoading<ContactLedgerView?>(),
          ),
        ],
      );

      expect(find.byTooltip(fabTooltip), findsNothing);
    });

    testWidgets('đang chọn để tất toán thì ẨN nút', (tester) async {
      // The FAB would sit on the settle bar, and nobody records a new debt
      // halfway through ticking old ones — same rule as `contacts_screen`.
      await pump(
        tester,
        extra: [settleSelectionModeProvider.overrideWith((ref) => true)],
      );

      expect(find.byTooltip(fabTooltip), findsNothing);
    });

    testWidgets('đối tác không còn thì KHÔNG hiện nút', (tester) async {
      when(() => contactRepo.getAll()).thenAnswer((_) async => <Contact>[]);
      await pump(tester);

      expect(find.byTooltip(fabTooltip), findsNothing);
    });
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    await pump(tester, dark: true);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip(fabTooltip), findsOneWidget);
  });
}
