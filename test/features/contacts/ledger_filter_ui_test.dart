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
import 'package:so_ghi_no/features/contacts/contacts_screen.dart';
import 'package:so_ghi_no/features/overview/overview_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);

  final DateTime _value;

  @override
  DateTime build() => _value;
}

/// The half of `BF-OVW-03` that only a rendered screen can answer.
///
/// Chiefly one thing: **which empty state**. This app has shipped the wrong one
/// twice — once telling a user with a full contact list that their book was
/// empty, once telling them a bank in the list was unsupported. Both times the
/// code was fine and the sentence was wrong, and a confidently worded sentence is
/// what turns a filter into a data-loss scare.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const anhBa = Contact(id: 1, name: 'Anh Ba', colorIndex: 0, createdAt: 1);
  const chiTu = Contact(id: 2, name: 'Chị Tư', colorIndex: 1, createdAt: 2);
  const chuNam = Contact(id: 3, name: 'Chú Năm', colorIndex: 2, createdAt: 3);
  const coSau = Contact(id: 4, name: 'Cô Sáu', colorIndex: 3, createdAt: 4);

  const lend = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    createdAt: 1,
  );

  const borrow = Debt(
    id: 2,
    contactId: 2,
    direction: DebtDirection.borrow,
    principal: 400000,
    date: '2026-08-01',
    createdAt: 2,
  );

  late ProviderContainer container;

  Future<void> pump(
    WidgetTester tester, {
    required Widget screen,
    List<Contact> contacts = const [anhBa, chiTu, chuNam, coSau],
    List<Debt> debts = const [lend, borrow],
    List<Payment> payments = const [],
  }) async {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => contacts);
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

    container = ProviderContainer(
      overrides: [
        contactRepositoryProvider.overrideWithValue(contactRepo),
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        currentDateProvider.overrideWith(
          () => _FixedDate(DateTime(2026, 8, 24)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder searchField() => find.byType(TextField);

  group('EC-01 — thông báo rỗng phải nói ĐÚNG chuyện gì đang xảy ra', () {
    testWidgets('AC-OVW-03-09 — no match says so, and names the book size', (
      tester,
    ) async {
      await pump(tester, screen: const ContactsScreen());

      await tester.enterText(searchField(), 'zzzzz');
      await tester.pumpAndSettle();

      expect(find.text('Không có đối tác nào khớp'), findsOneWidget);
      // Says the book still has four people. Without this the screen is
      // technically honest and practically alarming.
      expect(find.textContaining('4 đối tác'), findsOneWidget);

      // The sentence that must NOT appear. This is the regression: it is the
      // exact copy shown when the book really is empty.
      expect(find.text('Chưa có ai trong sổ'), findsNothing);
    });

    testWidgets('AF-01 — an empty book has no search box at all', (
      tester,
    ) async {
      await pump(
        tester,
        screen: const ContactsScreen(),
        contacts: const [],
        debts: const [],
      );

      // A search field over nothing is a control that cannot do anything.
      expect(searchField(), findsNothing);
      expect(find.text('Chưa có ai trong sổ'), findsOneWidget);
      // And the "no match" copy must not leak into the genuinely empty case
      // either — the mistake in the other direction.
      expect(find.text('Không có đối tác nào khớp'), findsNothing);
    });
  });

  group('AC-OVW-03-10 — bao nhiêu trên tổng bao nhiêu', () {
    testWidgets('shows the count while filtering', (tester) async {
      await pump(tester, screen: const ContactsScreen());

      await tester.enterText(searchField(), 'anh');
      await tester.pumpAndSettle();

      expect(find.text('Đang xem 1 trên 4'), findsOneWidget);
    });

    testWidgets('hides the count when nothing is narrowing the list', (
      tester,
    ) async {
      await pump(tester, screen: const ContactsScreen());

      // Not noise on an unfiltered list: "4 trên 4" tells nobody anything.
      expect(find.textContaining('Đang xem'), findsNothing);
    });

    testWidgets('a filter chip alone also shows the count', (tester) async {
      await pump(tester, screen: const ContactsScreen());

      await tester.tap(find.text('Phải thu'));
      await tester.pumpAndSettle();

      expect(find.text('Đang xem 1 trên 4'), findsOneWidget);
    });
  });

  group('AF-04 — quay lại đầy đủ trong MỘT hành động', () {
    testWidgets('"Xem tất cả" clears both the query and the filter', (
      tester,
    ) async {
      await pump(tester, screen: const ContactsScreen());

      await tester.enterText(searchField(), 'anh');
      await tester.tap(find.text('Phải trả'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xem tất cả').first);
      await tester.pumpAndSettle();

      // Both, not one. Leaving half of it on is how a user ends up staring at a
      // filtered book believing it is the whole one.
      expect(container.read(ledgerSearchProvider), '');
      expect(container.read(ledgerFilterProvider), LedgerFilter.all);
      expect(find.textContaining('Đang xem'), findsNothing);
    });

    testWidgets('the search box empties with the provider', (tester) async {
      // The controller lives in the widget while the query lives in a provider,
      // so clearing from elsewhere has to reach the box. A cleared list behind a
      // box that still shows a word is the same lie in miniature.
      await pump(tester, screen: const ContactsScreen());

      await tester.enterText(searchField(), 'anh');
      await tester.pumpAndSettle();
      expect(find.text('anh'), findsOneWidget);

      await tester.tap(find.text('Xem tất cả').first);
      await tester.pumpAndSettle();

      expect(find.text('anh'), findsNothing);
    });

    testWidgets('re-tapping the active chip returns to Tất cả', (tester) async {
      await pump(tester, screen: const ContactsScreen());

      await tester.tap(find.text('Phải thu'));
      await tester.pumpAndSettle();
      expect(container.read(ledgerFilterProvider), LedgerFilter.receivable);

      await tester.tap(find.text('Phải thu'));
      await tester.pumpAndSettle();
      expect(container.read(ledgerFilterProvider), LedgerFilter.all);
    });
  });

  group('AC-OVW-03-12 — chạm vào một tổng ở Tổng quan', () {
    testWidgets('"Phải thu" opens the ledger already filtered', (tester) async {
      // `BF-OVW-01` step 5, unimplemented since v1.0 for want of a way to
      // filter. Asserting on the providers rather than on a route, because what
      // matters is the state the ledger will read.
      await pump(tester, screen: const OverviewScreen());

      await tester.tap(find.text('Phải thu'));
      await tester.pumpAndSettle();

      expect(container.read(ledgerFilterProvider), LedgerFilter.receivable);
      expect(container.read(selectedTabProvider), 1);
    });

    testWidgets('"Phải trả" opens the payable slice', (tester) async {
      await pump(tester, screen: const OverviewScreen());

      await tester.tap(find.text('Phải trả'));
      await tester.pumpAndSettle();

      expect(container.read(ledgerFilterProvider), LedgerFilter.payable);
    });

    testWidgets('arriving from a total clears any stale query', (tester) async {
      // Otherwise the ledger opens narrowed by something the user did not choose
      // in this action, with no reason to suspect it.
      await pump(tester, screen: const OverviewScreen());
      container.read(ledgerSearchProvider.notifier).state = 'anh';

      await tester.tap(find.text('Phải thu'));
      await tester.pumpAndSettle();

      expect(container.read(ledgerSearchProvider), '');
    });

    testWidgets('the overdue card is NOT tappable when nothing is overdue', (
      tester,
    ) async {
      // An empty filtered list is a worse answer than the good news already on
      // the card.
      await pump(tester, screen: const OverviewScreen());

      expect(find.text('Không có khoản nào quá hạn'), findsOneWidget);
      await tester.tap(find.text('Không có khoản nào quá hạn'));
      await tester.pumpAndSettle();

      expect(container.read(selectedTabProvider), 0);
      expect(container.read(ledgerFilterProvider), LedgerFilter.all);
    });

    testWidgets('the overdue card IS tappable when something is overdue', (
      tester,
    ) async {
      await pump(
        tester,
        screen: const OverviewScreen(),
        debts: const [
          Debt(
            id: 1,
            contactId: 1,
            direction: DebtDirection.lend,
            principal: 1000000,
            date: '2026-08-01',
            dueDate: '2026-08-10',
            createdAt: 1,
          ),
        ],
      );

      await tester.tap(find.textContaining('quá hạn'));
      await tester.pumpAndSettle();

      expect(container.read(ledgerFilterProvider), LedgerFilter.overdue);
      expect(container.read(selectedTabProvider), 1);
    });
  });
}
