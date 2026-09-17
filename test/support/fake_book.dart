import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/features/contact_ledger/contact_ledger_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);

  final DateTime _value;

  @override
  DateTime build() => _value;
}

/// A book held in memory behind mocked repositories, **with the database's
/// delete rules**: deleting debts takes their payments, deleting a contact takes
/// their debts and those debts' payments.
///
/// For widget tests of flows that delete (`BF-DEBT-05`). Real sqflite does not
/// run inside `testWidgets`' fake-async zone without `runAsync` on every await,
/// so the SQL itself — the `IN` clauses, the transaction, the cascade — is
/// pinned against a real in-memory database in
/// `test/data/repositories/debt_repository_test.dart` and
/// `contact_repository_test.dart`. What this fake pins is everything above it.
class FakeBook {
  FakeBook({
    required List<Contact> contacts,
    required List<Debt> debts,
    required List<Payment> payments,
  }) : contacts = [...contacts],
       debts = [...debts],
       payments = [...payments];

  final List<Contact> contacts;
  final List<Debt> debts;
  final List<Payment> payments;

  final contactRepo = MockContactRepository();
  final debtRepo = MockDebtRepository();
  final paymentRepo = MockPaymentRepository();
  final settingsRepo = MockSettingsRepository();

  /// When set, every delete throws this **before touching anything** — what a
  /// rolled-back transaction looks like from above.
  Object? failDeletesWith;

  List<Override> overrides() {
    when(() => contactRepo.getAll()).thenAnswer((_) async => [...contacts]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => [...debts]);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => [...payments]);
    when(
      () => settingsRepo.load(),
    ).thenAnswer((_) async => const AppSettings());

    when(() => debtRepo.deleteMany(any())).thenAnswer((invocation) async {
      final error = failDeletesWith;
      if (error != null) throw error;
      final ids = (invocation.positionalArguments.single as Iterable<int>)
          .toSet();
      payments.removeWhere((p) => ids.contains(p.debtId));
      debts.removeWhere((d) => ids.contains(d.id));
    });

    when(() => contactRepo.delete(any())).thenAnswer((invocation) async {
      final error = failDeletesWith;
      if (error != null) throw error;
      final id = invocation.positionalArguments.single as int;
      final theirDebts = {
        for (final d in debts)
          if (d.contactId == id) d.id,
      };
      payments.removeWhere((p) => theirDebts.contains(p.debtId));
      debts.removeWhere((d) => d.contactId == id);
      contacts.removeWhere((c) => c.id == id);
    });

    return [
      contactRepositoryProvider.overrideWithValue(contactRepo),
      debtRepositoryProvider.overrideWithValue(debtRepo),
      paymentRepositoryProvider.overrideWithValue(paymentRepo),
      settingsRepositoryProvider.overrideWithValue(settingsRepo),
      currentDateProvider.overrideWith(() => _FixedDate(DateTime(2026, 9, 17))),
    ];
  }
}

Debt bookDebt(
  int id, {
  int contactId = 1,
  DebtDirection direction = DebtDirection.lend,
  required int principal,
  required String note,
  String? dueDate,
}) => Debt(
  id: id,
  contactId: contactId,
  direction: direction,
  principal: principal,
  date: '2026-08-01',
  dueDate: dueDate,
  note: note,
  createdAt: id,
);

Payment bookPayment(int id, {required int debtId, required int amount}) =>
    Payment(
      id: id,
      debtId: debtId,
      amount: amount,
      date: '2026-08-10',
      createdAt: id,
    );

/// Opens [ContactLedgerScreen] **pushed over a home route**, so "leaving the
/// screen" and "back exits the mode, not the screen" are both observable. The
/// home route shows the text `mở sổ`.
///
/// A tall surface so the whole ledger is built without scrolling.
Future<void> pumpLedgerOver(
  WidgetTester tester,
  FakeBook book, {
  int contactId = 1,
}) async {
  tester.view.physicalSize = const Size(1000, 2800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: book.overrides(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ContactLedgerScreen(contactId: contactId),
                  ),
                ),
                child: const Text('mở sổ'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('mở sổ'));
  await tester.pumpAndSettle();
}
