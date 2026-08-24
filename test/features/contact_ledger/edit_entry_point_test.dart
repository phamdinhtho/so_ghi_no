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
import 'package:so_ghi_no/features/contacts/widgets/contact_form_sheet.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// Regression for a defect that was not a bug in any function — the feature
/// worked, it was just unreachable.
///
/// Renaming a contact shipped in `BF-CT-01` behind a **long-press** on their row
/// in Sổ nợ, because at the time `onTap` was free and deliberately reserved for
/// the ledger screen that did not exist yet. When `BF-OVW-02` landed and claimed
/// `onTap`, the only route to renaming became a gesture with nothing hinting at
/// it — so the project owner reasonably reported the feature as missing.
///
/// The lesson worth keeping: "reserve this gesture for a future slice" leaves a
/// discoverability hole that closes silently, and nothing in the test suite
/// noticed because every unit still passed.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const anhBa = Contact(id: 3, name: 'Anh Ba', colorIndex: 0, createdAt: 0);

  const debt = Debt(
    id: 1,
    contactId: 3,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    createdAt: 0,
  );

  setUpAll(() {
    // mocktail needs a concrete instance before `any()` may stand in for a
    // non-nullable custom type.
    registerFallbackValue(
      const Contact(id: 0, name: '', colorIndex: 0, createdAt: 0),
    );
  });

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => [anhBa]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => [debt]);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => <Payment>[]);
  });

  Future<void> pump(WidgetTester tester, {bool dark = false}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const ContactLedgerScreen(contactId: 3),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sổ đối tác có action Sửa THẤY ĐƯỢC trên AppBar', (tester) async {
    await pump(tester);

    // byTooltip, not byIcon: the assertion is that the control is discoverable,
    // and a tooltip is part of being discoverable — it is also what a screen
    // reader announces.
    expect(find.byTooltip('Sửa đối tác'), findsOneWidget);
  });

  testWidgets('bấm vào nó mở form sửa, điền sẵn tên hiện tại', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Sửa đối tác'));
    await tester.pumpAndSettle();

    expect(find.byType(ContactFormSheet), findsOneWidget);
    expect(find.text('Sửa đối tác'), findsWidgets);
    expect(find.text('Anh Ba'), findsWidgets);
  });

  testWidgets('lưu tên mới gọi update, không gọi create', (tester) async {
    when(() => contactRepo.update(any())).thenAnswer((_) async {});

    await pump(tester);
    await tester.tap(find.byTooltip('Sửa đối tác'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Anh Ba Nhỏ');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    verify(() => contactRepo.update(any())).called(1);
    verifyNever(
      () => contactRepo.create(
        name: any(named: 'name'),
        phone: any(named: 'phone'),
        note: any(named: 'note'),
        colorIndex: any(named: 'colorIndex'),
      ),
    );
  });

  testWidgets('chưa tải xong thì KHÔNG hiện action', (tester) async {
    // Overrides the provider with `AsyncLoading` rather than pumping once and
    // hoping the mocks have not resolved yet. The first version did the latter
    // and failed: `thenAnswer((_) async => …)` completes on a microtask, which a
    // single `pump()` already flushes — so it was asserting on the harness's
    // timing, not on the screen's behaviour.
    //
    // What matters: with no contact there is nothing to edit, and a button that
    // opens an empty form is worse than no button.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
          contactLedgerProvider.overrideWith(
            (ref, id) => const AsyncLoading<ContactLedgerView?>(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ContactLedgerScreen(contactId: 3),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Sửa đối tác'), findsNothing);
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    await pump(tester, dark: true);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Sửa đối tác'), findsOneWidget);
  });
}
