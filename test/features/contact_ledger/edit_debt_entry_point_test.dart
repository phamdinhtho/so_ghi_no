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
import 'package:so_ghi_no/features/contact_ledger/debt_detail_screen.dart';
import 'package:so_ghi_no/features/debt_edit/debt_edit_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// Regression for a feature that shipped **unreachable**.
///
/// `BF-DEBT-02` (edit / delete a debt) was implemented on 2026-08-22 with every
/// test green, and its wire-up — a button on the debt detail screen — was task
/// T13 of `specs/debt_edit/`, marked "blocked" because that screen belonged to a
/// slice being built in parallel. The block was never lifted: `DebtEditScreen`
/// had no caller anywhere in `lib/`, `feature-status.md` said ✅, and `1.0.0+2`
/// went to Closed testing that way. Found 2026-09-05 by tapping through the app
/// on an emulator, not by the suite.
///
/// Second time this project has shipped a working screen with no door
/// (`edit_entry_point_test.dart` is the first). Both tests exist so the door is
/// something the suite can see missing.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const anhNam = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);

  // No due date on purpose: nothing here depends on today, so the test needs no
  // pinned clock and cannot turn into a time bomb.
  const debt = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-10',
    createdAt: 0,
  );

  const tooltip = 'Sửa khoản nợ';

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => const [anhNam]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => const [debt]);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => const <Payment>[]);
  });

  Future<void> pump(
    WidgetTester tester, {
    bool dark = false,
    List<Override> extra = const [],
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
          ...extra,
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const DebtDetailScreen(debtId: 1),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('chi tiết khoản nợ có action Sửa THẤY ĐƯỢC trên AppBar', (
    tester,
  ) async {
    await pump(tester);

    // byTooltip: discoverable to the eye and to a screen reader alike.
    expect(find.byTooltip(tooltip), findsOneWidget);
  });

  testWidgets('bấm vào mở DebtEditScreen của ĐÚNG khoản đó', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();

    final screen = tester.widget<DebtEditScreen>(find.byType(DebtEditScreen));
    expect(screen.debtId, 1);
    // The edit screen's own title, and the figures it pre-fills from the debt.
    expect(find.text('Sửa khoản nợ'), findsWidgets);
    expect(find.text('1.000.000'), findsOneWidget);
  });

  testWidgets('chưa tải xong thì KHÔNG hiện action', (tester) async {
    // Same rule as "Ghi lần trả" beside it: with no debt loaded there is
    // nothing to edit, and a button into an empty form is worse than none.
    await pump(
      tester,
      settle: false,
      extra: [
        debtDetailProvider.overrideWith(
          (ref, id) => const AsyncLoading<DebtDetailView?>(),
        ),
      ],
    );

    expect(find.byTooltip(tooltip), findsNothing);
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    await pump(tester, dark: true);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip(tooltip), findsOneWidget);
  });
}
