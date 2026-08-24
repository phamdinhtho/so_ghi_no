import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payee_account.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/vietqr.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// `BF-RMD-02` at the level where its rules actually live.
///
/// Almost every acceptance criterion of this feature is about **which figure**
/// and **which direction**, not about pixels — so this is the layer that can
/// prove them. A widget test could show that a screen renders; only this can
/// show that the number inside the QR code is the remaining balance and not the
/// principal.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;
  late MockSettingsRepository settingsRepo;

  const anhBa = Contact(id: 3, name: 'Anh Ba', colorIndex: 0, createdAt: 0);

  const payee = PayeeAccount(
    bankBin: '970436',
    accountNumber: '1234567890',
    holderName: 'Phạm Đình Thọ',
  );

  Debt debt({
    int id = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: 3,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    createdAt: 0,
  );

  Payment payment({int id = 1, int debtId = 1, int amount = 600000}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  setUpAll(() {
    registerFallbackValue(
      const Debt(
        id: 0,
        contactId: 0,
        direction: DebtDirection.lend,
        principal: 0,
        date: '2026-01-01',
        createdAt: 0,
      ),
    );
    registerFallbackValue(const AppSettings());
  });

  /// Builds a container with the given world.
  ProviderContainer given({
    required List<Debt> debts,
    List<Payment> payments = const [],
    PayeeAccount? account,
    List<Contact> contacts = const [anhBa],
  }) {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    settingsRepo = MockSettingsRepository();

    when(() => contactRepo.getAll()).thenAnswer((_) async => contacts);
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);
    when(
      () => settingsRepo.load(),
    ).thenAnswer((_) async => AppSettings(payee: account));

    final container = ProviderContainer(
      overrides: [
        contactRepositoryProvider.overrideWithValue(contactRepo),
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Resolves the slip, waiting out the four async sources behind it.
  Future<ReminderSlip?> slipFor(ProviderContainer container, int debtId) async {
    // Keeps the autoDispose family alive across the awaits below. Without a
    // listener it would be torn down between reads and never leave loading.
    final subscription = container.listen(
      reminderSlipProvider(debtId),
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    await container.read(contactsProvider.future);
    await container.read(debtsProvider.future);
    await container.read(paymentsProvider.future);
    await container.read(settingsProvider.future);

    return container.read(reminderSlipProvider(debtId)).value;
  }

  group('canRemind — ai được nhắc (BR-25, BR-15)', () {
    test('a lend debt with a balance can be reminded', () {
      final figures = (
        paid: 600000,
        remaining: 400000,
        status: DebtStatus.partial,
        isOverdue: false,
        daysOverdue: 0,
        isDueSoon: false,
        daysUntilDue: null,
      );
      expect(canRemind(debt(), figures), isTrue);
    });

    test('AC-RMD-02-04 — a BORROW debt can never be reminded', () {
      // `BR-25`. On a debt the user owes, the payee is the contact — a reminder
      // here would be a slip asking the creditor to pay the debtor, and the QR
      // would carry the wrong account entirely. There is no UI guard to get
      // wrong because the answer is no.
      final figures = (
        paid: 0,
        remaining: 1000000,
        status: DebtStatus.open,
        isOverdue: true,
        daysOverdue: 30,
        isDueSoon: false,
        daysUntilDue: null,
      );
      expect(
        canRemind(debt(direction: DebtDirection.borrow), figures),
        isFalse,
      );
    });

    test('AC-RMD-02-03 — a settled debt cannot be reminded', () {
      final figures = (
        paid: 1000000,
        remaining: 0,
        status: DebtStatus.settled,
        isOverdue: false,
        daysOverdue: 0,
        isDueSoon: false,
        daysUntilDue: null,
      );
      expect(canRemind(debt(), figures), isFalse);
    });

    test('AC-RMD-02-02 — an OVERPAID debt cannot be reminded', () {
      // `BR-15` — remaining is negative, not clamped to zero. Reminding here
      // would demand a negative sum from someone who has already paid too much.
      final figures = (
        paid: 1200000,
        remaining: -200000,
        status: DebtStatus.settled,
        isOverdue: false,
        daysOverdue: 0,
        isDueSoon: false,
        daysUntilDue: null,
      );
      expect(canRemind(debt(), figures), isFalse);
    });
  });

  group('reminderSlipProvider', () {
    test('AC-RMD-02-01 — asks for the REMAINING, not the principal', () async {
      // The costliest possible bug in this feature, and the reason `EC-01` is
      // written the way it is: a slip demanding 1.000.000 from someone who has
      // already paid 600.000 is both wrong and insulting, and the user only
      // finds out after sending it.
      final container = given(
        debts: [debt()],
        payments: [payment(amount: 600000)],
        account: payee,
      );

      final slip = await slipFor(container, 1);

      expect(slip, isNotNull);
      expect(slip!.figures.remaining, 400000);
      expect(slip.figures.paid, 600000);

      final fields = parseTlv(slip.qrPayload!);
      expect(fields['54'], '400000', reason: 'QR must carry the remaining');
    });

    test('the QR encodes the USER own account (BR-25)', () async {
      final container = given(debts: [debt()], account: payee);
      final slip = await slipFor(container, 1);

      final merchant = parseTlv(parseTlv(slip!.qrPayload!)['38']!);
      final beneficiary = parseTlv(merchant['01']!);

      expect(beneficiary['00'], '970436');
      expect(beneficiary['01'], '1234567890');
      expect(slip.bank?.shortName, 'Vietcombank');
    });

    test('AC-RMD-02-05 — no payee account still yields a slip, no QR', () async {
      // `AF-02`. Blocking here would send the user off to settings in the middle
      // of wanting to nudge someone; a slip without a code is still a slip.
      final container = given(debts: [debt()], payments: [payment()]);
      final slip = await slipFor(container, 1);

      expect(slip, isNotNull);
      expect(slip!.qrPayload, isNull);
      expect(slip.payee, isNull);
      // Every figure is still there — that is what makes `AF-02` worth having.
      expect(slip.figures.remaining, 400000);
    });

    test('AC-RMD-02-04 — a borrow debt produces no slip at all', () async {
      final container = given(
        debts: [debt(direction: DebtDirection.borrow)],
        account: payee,
      );
      expect(await slipFor(container, 1), isNull);
    });

    test('AC-RMD-02-03 — a settled debt produces no slip', () async {
      final container = given(
        debts: [debt()],
        payments: [payment(amount: 1000000)],
        account: payee,
      );
      expect(await slipFor(container, 1), isNull);
    });

    test('AC-RMD-02-02 — an overpaid debt produces no slip', () async {
      final container = given(
        debts: [debt()],
        payments: [payment(amount: 1200000)],
        account: payee,
      );
      expect(await slipFor(container, 1), isNull);
    });

    test('a deleted debt produces no slip', () async {
      final container = given(debts: [debt()], account: payee);
      expect(await slipFor(container, 999), isNull);
    });

    test('AC-RMD-02-09 — warns about the other direction, unnetted', () async {
      // `BR-21` + `AF-04`. The user is told they owe this person 500.000, and
      // the slip still asks for the full 1.000.000. Netting the two at the data
      // layer would erase history; netting them on the slip would ask for a
      // figure that matches no debt in the book.
      final container = given(
        debts: [
          debt(),
          debt(id: 2, direction: DebtDirection.borrow, principal: 500000),
        ],
        account: payee,
      );

      final slip = await slipFor(container, 1);

      expect(slip!.alsoOwedToContact, 500000);
      expect(slip.figures.remaining, 1000000);
      expect(parseTlv(slip.qrPayload!)['54'], '1000000');
    });

    test('no warning when the contact owes in one direction only', () async {
      final container = given(debts: [debt()], account: payee);
      final slip = await slipFor(container, 1);

      expect(slip!.alsoOwedToContact, 0);
    });

    test('AC-RMD-02-08 — a debt with no due date keeps none', () async {
      // `BR-11` — "no due date" is a normal, common value, and the slip must not
      // invent one. Asserting on the debt the slip carries, because the card
      // renders the line only when this is non-null.
      final container = given(debts: [debt()], account: payee);
      final slip = await slipFor(container, 1);

      expect(slip!.debt.dueDate, isNull);
    });

    test('the transfer description is ASCII and names the payer', () async {
      // `BR-26` + `EC-07`. The purpose is what shows up on the user's own
      // statement when the money lands, so it has to identify who paid.
      final container = given(debts: [debt()], account: payee);
      final slip = await slipFor(container, 1);

      expect(slip!.purpose, 'Anh Ba tra no');
      expect(parseTlv(parseTlv(slip.qrPayload!)['62']!)['08'], 'Anh Ba tra no');
    });

    test('a stored account the builder rejects falls back to no QR', () async {
      // A BIN whose bank has left the catalogue, or a value written by a newer
      // build. Degrading to `AF-02` is recoverable; throwing would take down the
      // whole screen over a settings value.
      final container = given(
        debts: [debt()],
        account: const PayeeAccount(bankBin: 'bad', accountNumber: '1'),
      );

      final slip = await slipFor(container, 1);

      expect(slip, isNotNull);
      expect(slip!.qrPayload, isNull);
    });

    test('AC-RMD-02-07 — building a slip writes nothing', () async {
      // A reminder is not a bookkeeping event. Verified by the absence of any
      // write on any repository: no payment recorded, no status moved, no due
      // date touched, however many times the slip is built.
      final container = given(
        debts: [debt()],
        payments: [payment()],
        account: payee,
      );

      await slipFor(container, 1);
      container.read(reminderSlipProvider(1));
      container.read(reminderSlipProvider(1));

      verifyNever(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      );
      verifyNever(() => debtRepo.update(any()));
      verifyNever(() => settingsRepo.save(any()));
    });
  });
}
