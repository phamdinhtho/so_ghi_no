import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bank_directory.dart';
import '../data/backup/backup_codec.dart';
import '../data/db/app_database.dart';
import '../data/notifications/reminder_service.dart';
import '../data/models/app_settings.dart';
import '../data/models/contact.dart';
import '../data/models/currency.dart';
import '../data/models/debt.dart';
import '../data/models/debt_direction.dart';
import '../data/models/interest_terms.dart';
import '../data/models/payee_account.dart';
import '../data/models/payment.dart';
import '../data/repositories/contact_repository.dart';
import '../data/repositories/backup_repository.dart';
import '../data/repositories/debt_repository.dart';
import '../data/repositories/payment_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../utils/debt_calc.dart';
import '../utils/reminder_schedule.dart';
import '../utils/text_search.dart';
import '../utils/vietqr.dart';

/// Every provider in the app lives in this one file.
///
/// Plain `flutter_riverpod` — **no `riverpod_generator`/`@riverpod` codegen**.
/// Splitting providers per feature file adds navigation overhead without benefit
/// at this size; revisit only if this file passes a few hundred lines. See
/// `docs/state.md` and `.claude/commands/new-controller.md`.

// ---------------------------------------------------------------------------
// Dependency wiring
// ---------------------------------------------------------------------------

final databaseProvider = Provider<AppDatabase>((ref) => AppDatabase());

final contactRepositoryProvider = Provider<ContactRepository>(
  (ref) => ContactRepository(ref.watch(databaseProvider)),
);

final debtRepositoryProvider = Provider<DebtRepository>(
  (ref) => DebtRepository(ref.watch(databaseProvider)),
);

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

// ---------------------------------------------------------------------------
// Contacts
// ---------------------------------------------------------------------------

class ContactsNotifier extends AsyncNotifier<List<Contact>> {
  ContactRepository get _repo => ref.read(contactRepositoryProvider);

  @override
  Future<List<Contact>> build() => _repo.getAll();

  Future<Contact> add({
    required String name,
    String? phone,
    String? note,
    required int colorIndex,
  }) async {
    final created = await _repo.create(
      name: name,
      phone: phone,
      note: note,
      colorIndex: colorIndex,
    );
    state = AsyncData(await _repo.getAll());
    return created;
  }

  /// Named `edit`, not `update`: `AsyncNotifierBase` already declares an
  /// `update` with a different signature, so overriding it here is a compile
  /// error. The repository keeps `update` — the clash is only at this layer.
  Future<void> edit(Contact contact) async {
    await _repo.update(contact);
    state = AsyncData(await _repo.getAll());
  }

  /// Deleting a contact cascades to their debts and payments in the DB, so both
  /// of those providers must be invalidated — otherwise their caches keep
  /// serving rows that no longer exist, and every total stays wrong until the
  /// app restarts.
  Future<void> delete(int id) async {
    await _repo.delete(id);
    ref.invalidate(debtsProvider);
    ref.invalidate(paymentsProvider);
    state = AsyncData(await _repo.getAll());
  }
}

final contactsProvider = AsyncNotifierProvider<ContactsNotifier, List<Contact>>(
  ContactsNotifier.new,
);

// ---------------------------------------------------------------------------
// Debts
// ---------------------------------------------------------------------------

class DebtsNotifier extends AsyncNotifier<List<Debt>> {
  DebtRepository get _repo => ref.read(debtRepositoryProvider);

  @override
  Future<List<Debt>> build() => _repo.getAll();

  Future<Debt> add({
    required int contactId,
    required DebtDirection direction,
    required int principal,
    required String date,
    String? dueDate,
    String? note,
    InterestTerms? interest,
  }) async {
    final created = await _repo.create(
      contactId: contactId,
      direction: direction,
      principal: principal,
      date: date,
      dueDate: dueDate,
      note: note,
      interest: interest,
    );
    state = AsyncData(await _repo.getAll());
    return created;
  }

  /// See [ContactsNotifier.edit] for why this is not called `update`.
  Future<void> edit(Debt debt) async {
    await _repo.update(debt);
    state = AsyncData(await _repo.getAll());
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    ref.invalidate(paymentsProvider);
    state = AsyncData(await _repo.getAll());
  }

  /// See [DebtRepository.deleteMany] — all of [ids] or none (`BR-51`).
  ///
  /// Payments go with their debts in the DB, so the payment cache is dropped:
  /// otherwise every screen keeps counting payments that no longer exist
  /// (`docs/state.md`, "Deleting a debt"). If the repository throws, neither
  /// line after it runs and both caches stay as they were — which is right,
  /// because the transaction rolled the book back too.
  Future<void> deleteMany(Set<int> ids) async {
    await _repo.deleteMany(ids);
    ref.invalidate(paymentsProvider);
    state = AsyncData(await _repo.getAll());
  }
}

final debtsProvider = AsyncNotifierProvider<DebtsNotifier, List<Debt>>(
  DebtsNotifier.new,
);

// ---------------------------------------------------------------------------
// Payments
// ---------------------------------------------------------------------------

class PaymentsNotifier extends AsyncNotifier<List<Payment>> {
  PaymentRepository get _repo => ref.read(paymentRepositoryProvider);

  @override
  Future<List<Payment>> build() => _repo.getAll();

  /// Writing a payment changes a debt's remaining balance and status, which
  /// every summary is derived from. Because those summaries are `Provider`s that
  /// watch this one (see below), reassigning `state` is enough to refresh them —
  /// there is no second cache to invalidate.
  Future<Payment> add({
    required int debtId,
    required int amount,
    required String date,
    String? note,
  }) async {
    final created = await _repo.create(
      debtId: debtId,
      amount: amount,
      date: date,
      note: note,
    );
    state = AsyncData(await _repo.getAll());
    return created;
  }

  /// See [ContactsNotifier.edit] for why this is not called `update`.
  Future<void> edit(Payment payment) async {
    await _repo.update(payment);
    state = AsyncData(await _repo.getAll());
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    state = AsyncData(await _repo.getAll());
  }
}

final paymentsProvider = AsyncNotifierProvider<PaymentsNotifier, List<Payment>>(
  PaymentsNotifier.new,
);

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  Future<AppSettings> build() => _repo.load();

  Future<void> save(AppSettings settings) async {
    await _repo.save(settings);
    state = AsyncData(settings);
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// The currency symbol every amount is rendered with.
///
/// A separate `Provider<String>` rather than having `MoneyText` watch
/// `settingsProvider` directly, for three reasons: `MoneyText` then doesn't
/// rebuild when the *theme* changes; a test overrides exactly one provider and
/// never touches sqflite; and anything else that needs the symbol later (an
/// amount input, a CSV export) already has one source.
///
/// `valueOrNull` rather than `.when(...)` — same reasoning as `themeMode` in
/// `app.dart`: one frame showing `đ` beats a spinner in the middle of a row of
/// money. Loading and error both fall back, which is also the right answer for
/// an unrecognised code written by a newer build.
final currencySymbolProvider = Provider<String>((ref) {
  final code = ref.watch(settingsProvider).valueOrNull?.currencyCode;
  return Currency.fromCode(code).symbol;
});

/// Whether interest is **shown** with its exact 4 decimals — the Cài đặt switch
/// (`BR-62`). Off (whole đồng) by default, and while settings are still loading.
///
/// Its own provider for the reason [currencySymbolProvider] is: a widget that only
/// needs this one flag should not rebuild when the theme changes, and a test
/// overrides exactly one provider.
final showInterestDecimalsProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).valueOrNull?.showInterestDecimals ?? false,
);

// ---------------------------------------------------------------------------
// Today
// ---------------------------------------------------------------------------

/// Today's date, with the time stripped, as a value that **changes on its own at
/// midnight**.
///
/// This exists because reading `todayDateOnly()` directly inside a `Provider`
/// body looks correct and isn't: a `Provider` only recomputes when something it
/// watches changes, so an app left open across midnight kept reporting the
/// previous day's overdue count until the next write. Nothing was wrong with the
/// arithmetic — the date it was given had simply gone stale.
///
/// Anything comparing against "today" (overdue checks, due-soon lists) must
/// watch this instead of calling the clock.
class CurrentDateNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    _scheduleMidnightRollover();
    return dateOnly(DateTime.now());
  }

  /// Recomputes now. Called on app resume, because a timer scheduled before the
  /// process was suspended may never have fired.
  void refresh() {
    final today = dateOnly(DateTime.now());
    if (today != state) state = today;
    _scheduleMidnightRollover();
  }

  void _scheduleMidnightRollover() {
    _timer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    // One second past midnight, so a timer that fires a hair early doesn't
    // recompute the same date and reschedule in a tight loop.
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _timer = Timer(delay, refresh);
  }

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

final currentDateProvider = NotifierProvider<CurrentDateNotifier, DateTime>(
  CurrentDateNotifier.new,
);

// ---------------------------------------------------------------------------
// Derived summaries
// ---------------------------------------------------------------------------

/// Everything the overview screen needs, computed once from the loaded debts and
/// payments.
///
/// These are `Provider`s watching the two `AsyncNotifier`s, **not** notifiers
/// that re-query the DB for a `SUM(...)`. A second source for the same number is
/// how the headline balance ends up disagreeing with the list under it. See
/// `.claude/commands/new-controller.md`, "Derived money values are NOT
/// providers".
typedef LedgerSummary = ({
  int receivable,
  int payable,
  int net,
  int overdueCount,

  /// `BR-37` — how many debts fall due within the next week. Independent of
  /// [overdueCount], not a subset of it: a debt is one or the other, never both
  /// (`BR-38`).
  int dueSoonCount,
  int debtCount,
});

final ledgerSummaryProvider = Provider<AsyncValue<LedgerSummary>>((ref) {
  final debts = ref.watch(debtsProvider);
  final payments = ref.watch(paymentsProvider);
  // Watched, not read from the clock: see [CurrentDateNotifier] for why calling
  // todayDateOnly() here left the overdue count frozen past midnight.
  final today = ref.watch(currentDateProvider);

  // Both sources must have loaded before any total means anything — reporting a
  // receivable computed against zero payments would briefly show every debt as
  // fully unpaid.
  if (debts.isLoading || payments.isLoading) return const AsyncLoading();
  if (debts.hasError) return AsyncError(debts.error!, debts.stackTrace!);
  if (payments.hasError) {
    return AsyncError(payments.error!, payments.stackTrace!);
  }

  final debtList = debts.requireValue;
  final paymentList = payments.requireValue;

  return AsyncData((
    receivable: DebtCalc.totalReceivable(debtList, paymentList, today: today),
    payable: DebtCalc.totalPayable(debtList, paymentList, today: today),
    net: DebtCalc.netBalance(debtList, paymentList, today: today),
    overdueCount: DebtCalc.overdueCount(debtList, paymentList, today),
    dueSoonCount: DebtCalc.dueSoonCount(debtList, paymentList, today),
    // Every debt, settled included. The screen needs it to tell "no debts ever"
    // apart from "all debts settled" — two facts that must not share copy.
    debtCount: debtList.length,
  ));
});

/// One debt plus everything derived from it.
typedef DebtLine = ({Debt debt, DebtFigures figures});

/// One contact's ledger: their totals, plus their debts split three ways.
typedef ContactLedgerView = ({
  Contact contact,
  ContactTotals totals,

  /// Still owed — unpaid or partly paid.
  List<DebtLine> outstanding,

  /// Settled **by overpaying**. Kept out of [settled] so it is never folded out
  /// of sight: a negative remaining is money still hanging between two people
  /// (`BR-15`, `BR-48`, `BF-OVW-05` REQ-9.1).
  List<DebtLine> overpaid,

  /// Finished exactly — [DebtCalc.isDone]. The group that collapses.
  List<DebtLine> settled,
});

/// Everything one debt's detail screen needs.
typedef DebtDetailView = ({
  Debt debt,
  Contact contact,
  DebtFigures figures,
  List<Payment> payments,
});

/// Waits for all three sources, then folds their `AsyncValue`s into one.
///
/// A balance computed while `paymentsProvider` is still loading doesn't fail —
/// it returns a plausible, wrong number showing every debt as fully unpaid. So
/// loading has to propagate rather than be treated as "no payments".
AsyncValue<T>? _pendingOrError<T>(List<AsyncValue<Object?>> sources) {
  for (final source in sources) {
    if (source.isLoading) return const AsyncLoading();
  }
  for (final source in sources) {
    if (source.hasError) return AsyncError(source.error!, source.stackTrace!);
  }
  return null;
}

/// One contact's ledger. `AsyncData(null)` means the contact no longer exists.
///
/// `null` rather than `AsyncError` on purpose: the screen has to tell "this
/// person was deleted" (leave the screen) apart from "the read failed" (show an
/// error), and loading/error must never be mistaken for deleted.
///
/// `.autoDispose` here, against this project's default of keeping providers
/// alive: this is `.family`, so one entry accumulates per contact ever visited,
/// and none of them is read again after the screen closes.
final contactLedgerProvider = Provider.autoDispose
    .family<AsyncValue<ContactLedgerView?>, int>((ref, contactId) {
      final contacts = ref.watch(contactsProvider);
      final debts = ref.watch(debtsProvider);
      final payments = ref.watch(paymentsProvider);
      final today = ref.watch(currentDateProvider);

      final pending = _pendingOrError<ContactLedgerView?>([
        contacts,
        debts,
        payments,
      ]);
      if (pending != null) return pending;

      final contact = contacts.requireValue
          .where((c) => c.id == contactId)
          .firstOrNull;
      if (contact == null) return const AsyncData(null);

      final paymentList = payments.requireValue;
      final outstanding = <DebtLine>[];
      final overpaid = <DebtLine>[];
      final settled = <DebtLine>[];

      // Partitioned, not re-sorted: `debtsProvider` already orders by
      // `date DESC, created_at DESC`, so each group keeps that order for free.
      for (final debt in debts.requireValue) {
        if (debt.contactId != contactId) continue;
        final figures = DebtCalc.figures(debt, paymentList, today);
        final line = (debt: debt, figures: figures);
        // `isDone` first, and not `status == settled` alone: that is also true
        // of an overpaid debt, which must not land in the group that collapses
        // (`BR-48`).
        if (DebtCalc.isDone(debt, paymentList, today: today)) {
          settled.add(line);
        } else if (figures.status == DebtStatus.settled) {
          overpaid.add(line);
        } else {
          outstanding.add(line);
        }
      }

      return AsyncData((
        contact: contact,
        totals: DebtCalc.contactTotals(
          contactId,
          debts.requireValue,
          paymentList,
          today: today,
        ),
        outstanding: outstanding,
        overpaid: overpaid,
        settled: settled,
      ));
    });

/// One debt's detail. `AsyncData(null)` means the debt — or its contact — is gone.
final debtDetailProvider = Provider.autoDispose
    .family<AsyncValue<DebtDetailView?>, int>((ref, debtId) {
      final contacts = ref.watch(contactsProvider);
      final debts = ref.watch(debtsProvider);
      final payments = ref.watch(paymentsProvider);
      final today = ref.watch(currentDateProvider);

      final pending = _pendingOrError<DebtDetailView?>([
        contacts,
        debts,
        payments,
      ]);
      if (pending != null) return pending;

      final debt = debts.requireValue.where((d) => d.id == debtId).firstOrNull;
      if (debt == null) return const AsyncData(null);

      final contact = contacts.requireValue
          .where((c) => c.id == debt.contactId)
          .firstOrNull;
      if (contact == null) return const AsyncData(null);

      final paymentList = payments.requireValue;

      return AsyncData((
        debt: debt,
        contact: contact,
        figures: DebtCalc.figures(debt, paymentList, today),
        payments: paymentList.where((p) => p.debtId == debtId).toList(),
      ));
    });

/// The gốc / lãi split of one debt **with interest**, on today's date — `null` for
/// a debt without interest, or one that is gone.
///
/// A provider so a row in a list can show the split (`BR-57`, `REQ-10.1`) without
/// being handed the whole payment list: a widget that held every payment would
/// have to be trusted not to do arithmetic on it. Everything comes from
/// `DebtCalc.interestOf`.
final interestBalanceProvider = Provider.autoDispose
    .family<InterestBalance?, int>((ref, debtId) {
      final debts = ref.watch(debtsProvider).valueOrNull;
      final payments = ref.watch(paymentsProvider).valueOrNull;
      final today = ref.watch(currentDateProvider);
      if (debts == null || payments == null) return null;

      final debt = debts.where((d) => d.id == debtId).firstOrNull;
      if (debt == null) return null;
      return DebtCalc.interestOf(debt, payments, today);
    });

// ---------------------------------------------------------------------------
// UI state — never persisted, resets on cold start
// ---------------------------------------------------------------------------

/// Which bottom-nav tab is showing.
///
/// Lives here rather than in `_RootShell`'s State because screens need to
/// navigate *between* tabs — the overview's "ghi khoản nợ đầu tiên" action sends
/// the user to Sổ nợ — and a screen cannot reach its shell's State. Not
/// persisted: a cold start always opens on Tổng quan.
final selectedTabProvider = StateProvider<int>((ref) => 0);

/// Which slice of the book the contact list is showing.
enum LedgerFilter { all, receivable, payable, dueSoon, overdue }

final ledgerFilterProvider = StateProvider<LedgerFilter>(
  (ref) => LedgerFilter.all,
);

/// Whether the "Đã sạch nợ" group at the bottom of Sổ nợ is open — `BR-47`.
///
/// In memory only, like [ledgerFilterProvider] beside it: closed on every launch
/// (`BF-OVW-05` REQ-5). App-scoped because Sổ nợ is one screen that lives for
/// the whole session inside the tab shell's `IndexedStack`. A contact's ledger
/// keeps its own open/closed flag in widget state instead — a shared provider
/// there would carry "open" from one person's book into the next one.
final ledgerSettledExpandedProvider = StateProvider<bool>((ref) => false);

/// The **Làm tròn** chip on interest figures (`BR-62`): whether they show as whole
/// đồng instead of the exact 4 decimals *on this screen right now*.
///
/// It **starts from the Cài đặt switch** ([showInterestDecimalsProvider]) — whole
/// đồng unless the user asked for 4 decimals — and the chip flips it for as long as
/// the screen lives. Not remembered: `autoDispose`, so the next visit starts from the
/// setting again, and changing the setting resets it. It changes how a number is
/// *shown* and nothing else: settlement is always decided on the rounded amount
/// whatever this says (`DebtCalc`), and nothing is stored. UI state, not business
/// state, so it is a plain provider.
final interestRoundedProvider = StateProvider.autoDispose<bool>(
  (ref) => !ref.watch(showInterestDecimalsProvider),
);

// ---------------------------------------------------------------------------
// Settle-all mode — BF-PAY-02
// ---------------------------------------------------------------------------

/// Whether the current ledger screen is in "select debts to settle at once" mode
/// (`BF-PAY-02`). Watched by both `ContactsScreen` and
/// `ContactLedgerScreen`; each holds its own `Set<int>` of selected debt ids locally
/// since the two views have different shapes (one per contact-row, one per
/// debt-row).
final settleSelectionModeProvider = StateProvider<bool>((ref) => false);

/// The debts ticked in settle mode, by id.
///
/// **Debt ids on both screens**, including Sổ nợ where the checkbox sits on a
/// *contact* row: ticking a person means ticking every debt of theirs that is
/// still outstanding. The design first called for two separate sets — contact
/// ids here, debt ids there — but the thing being settled is always a debt
/// (`AC-PAY-02-04`: one payment per debt, never one spread across debts), so two
/// selection models would have had to be converted into this one at the point of
/// writing anyway, and [settleTotalsProvider] would have needed two versions of
/// the same sum.
final settleSelectionProvider = StateProvider<Set<int>>((ref) => const <int>{});

/// What the ticked debts add up to. See [settleTotalsProvider].
typedef SettleTotals = ({int count, int receivable, int payable, int net});

/// The running total of the current selection.
///
/// A `Provider`, not arithmetic in a `build()` — the totals shown while ticking
/// and the amounts actually written must be the same numbers, from the same
/// call into `DebtCalc` (`Rule 2`).
///
/// Ticked-but-no-longer-outstanding debts drop out on their own: a debt deleted
/// or settled in another screen stops being counted the moment `debtsProvider`
/// or `paymentsProvider` changes, so a stale tick can never inflate the total or
/// the count (`EC-07`).
final settleTotalsProvider = Provider<SettleTotals>((ref) {
  final ids = ref.watch(settleSelectionProvider);
  final debts = ref.watch(debtsProvider).valueOrNull ?? const <Debt>[];
  final payments = ref.watch(paymentsProvider).valueOrNull ?? const <Payment>[];
  // A debt with interest owes a different amount tomorrow, so what settling it
  // costs depends on the date (`BF-DEBT-04`).
  final today = ref.watch(currentDateProvider);

  final chosen = debts
      .where(
        (d) =>
            ids.contains(d.id) &&
            DebtCalc.status(d, payments, today: today) != DebtStatus.settled,
      )
      .toList();

  return (
    count: chosen.length,
    receivable: DebtCalc.totalReceivable(chosen, payments, today: today),
    payable: DebtCalc.totalPayable(chosen, payments, today: today),
    net: DebtCalc.netBalance(chosen, payments, today: today),
  );
});

/// Which debts are still outstanding, grouped by contact — what a contact row's
/// checkbox ticks and unticks (`REQ-1`).
///
/// Settled debts are absent by construction, which is `AC-PAY-02-03` for the Sổ
/// nợ screen: a contact whose debts are all finished gets an empty list and
/// therefore no checkbox at all.
final outstandingDebtIdsProvider = Provider<Map<int, List<int>>>((ref) {
  final debts = ref.watch(debtsProvider).valueOrNull ?? const <Debt>[];
  final payments = ref.watch(paymentsProvider).valueOrNull ?? const <Payment>[];
  final today = ref.watch(currentDateProvider);

  final byContact = <int, List<int>>{};
  for (final debt in debts) {
    if (DebtCalc.status(debt, payments, today: today) == DebtStatus.settled) {
      continue;
    }
    (byContact[debt.contactId] ??= <int>[]).add(debt.id);
  }
  return byContact;
});

// ---------------------------------------------------------------------------
// Reminder slip — BF-RMD-02
// ---------------------------------------------------------------------------

/// Everything one reminder slip needs, assembled once.
///
/// [qrPayload] is `null` when no payee account is configured. That single
/// nullable field is `AF-02`: the slip still exists, with every figure on it,
/// and only the code is missing. Encoding that as "no slip at all" would send
/// the user off to settings in the middle of wanting to nudge someone.
typedef ReminderSlip = ({
  Debt debt,
  Contact contact,
  DebtFigures figures,
  PayeeAccount? payee,
  Bank? bank,
  String? qrPayload,

  /// The ASCII transfer description exactly as the payer's bank will show it.
  /// Shown on the slip rather than the accented original — `BR-26` means the
  /// user sees what the machine sees, not a prettier version of it.
  String purpose,

  /// What the user owes *this* contact, across every `borrow` debt with them.
  /// Greater than zero triggers the `AF-04` heads-up. The slip itself never
  /// nets the two (`BR-21`).
  int alsoOwedToContact,
});

/// Whether a debt can be reminded at all.
///
/// Two conditions, and both are `BR-25`/`BR-15` rather than UI preference:
/// the user must be the payee (so, a `lend` debt), and there must be something
/// left to ask for. An overpaid debt has a negative remaining, which is not
/// "nothing to remind" — it is the user owing money back (`EC-02`).
bool canRemind(Debt debt, DebtFigures figures) =>
    debt.direction == DebtDirection.lend && figures.remaining > 0;

/// The slip for one debt, or `AsyncData(null)` when the debt is gone.
///
/// Derived, never stored: a slip is a view of the debt at this moment, and
/// `EC-09` requires it to change under the user if the debt does — a slip built
/// once and held would keep offering a figure that is no longer true.
final reminderSlipProvider = Provider.autoDispose
    .family<AsyncValue<ReminderSlip?>, int>((ref, debtId) {
      final detail = ref.watch(debtDetailProvider(debtId));
      final settings = ref.watch(settingsProvider);
      final debts = ref.watch(debtsProvider);
      final payments = ref.watch(paymentsProvider);

      if (detail.isLoading || settings.isLoading) return const AsyncLoading();
      if (detail.hasError) {
        return AsyncError(detail.error!, detail.stackTrace!);
      }
      if (settings.hasError) {
        return AsyncError(settings.error!, settings.stackTrace!);
      }

      final view = detail.valueOrNull;
      if (view == null) return const AsyncData(null);

      // `EC-09` — the debt was settled or overpaid while this was open. Refusing
      // here is what stops a stale slip being shared: the screen watching this
      // provider sees the slip disappear rather than keeping a figure that has
      // since been paid.
      if (!canRemind(view.debt, view.figures)) return const AsyncData(null);

      final payee = settings.requireValue.payee;

      // Leads with the name so that truncation at the 25-character limit keeps
      // the part that identifies who paid (`EC-07`).
      final purpose = purposeFor('${view.contact.name} tra no');

      String? payload;
      if (payee != null && payee.isUsable) {
        try {
          payload = buildVietQrPayload(
            bankBin: payee.bankBin,
            accountNumber: payee.accountNumber,
            // `BR-14` / `EC-01` — the remaining balance, never the principal.
            // The figure comes from `DebtCalc`; nothing is recomputed here
            // (Rule 2).
            amount: view.figures.remaining,
            description: purpose,
          );
        } on VietQrError {
          // A saved account the builder rejects — a BIN whose bank left the
          // catalogue, say. Falling back to `AF-02` shows a slip with no code,
          // which is recoverable; throwing here would take the whole screen
          // down over a settings value.
          payload = null;
        }
      }

      // `AF-04`. Reuses the same helper the ledger header uses, so the figure
      // the warning quotes and the figure that screen shows cannot drift.
      final totals = DebtCalc.contactTotals(
        view.contact.id,
        debts.valueOrNull ?? const [],
        payments.valueOrNull ?? const [],
        today: ref.watch(currentDateProvider),
      );

      return AsyncData((
        debt: view.debt,
        contact: view.contact,
        figures: view.figures,
        payee: payee,
        bank: bankForBin(payee?.bankBin),
        qrPayload: payload,
        purpose: purpose,
        alsoOwedToContact: totals.payable,
      ));
    });

// ---------------------------------------------------------------------------
// Backup — BF-EXP-01 / BF-EXP-02
// ---------------------------------------------------------------------------

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => BackupRepository(ref.watch(databaseProvider)),
);

/// The whole book, as the four lists a backup file is built from.
///
/// A derived `Provider` over the caches the screens already watch, rather than a
/// second read straight from the database. Two read paths would be two answers
/// to "what is in the book", and the export would be the one nobody notices
/// drifting.
///
/// Loading propagates rather than resolving to empty — the difference matters
/// more here than anywhere else in the app: an export built while `payments` is
/// still loading would be a **backup with every payment missing**, and it would
/// look completely normal until the day someone restored it.
final bookSnapshotProvider = Provider<AsyncValue<BookSnapshot>>((ref) {
  final contacts = ref.watch(contactsProvider);
  final debts = ref.watch(debtsProvider);
  final payments = ref.watch(paymentsProvider);
  final settings = ref.watch(settingsProvider);

  final pending = _pendingOrError<BookSnapshot>([
    contacts,
    debts,
    payments,
    settings,
  ]);
  if (pending != null) return pending;

  return AsyncData((
    contacts: contacts.requireValue,
    debts: debts.requireValue,
    payments: payments.requireValue,
    settings: settings.requireValue,
  ));
});

typedef BookSnapshot = ({
  List<Contact> contacts,
  List<Debt> debts,
  List<Payment> payments,
  AppSettings settings,
});

/// Serialises [snapshot] into the text of a backup file.
///
/// [exportedAt] is a parameter rather than a clock read inside, matching
/// `debt_calc.dart`: the value that varies stays at the edge, so everything
/// below it is reproducible.
String encodeSnapshot(BookSnapshot snapshot, {required int exportedAt}) =>
    encodeBackup(
      contacts: snapshot.contacts,
      debts: snapshot.debts,
      payments: snapshot.payments,
      settings: snapshot.settings,
      exportedAt: exportedAt,
    );

/// Drops every cache after an import.
///
/// `BF-EXP-02` replaces all four tables at once, so all four caches are stale at
/// once — this is the third and largest of the cascades in `docs/state.md`, and
/// the only one where **every** id in the book changes. Missing one leaves a
/// screen showing rows that no longer exist, with totals to match.
void invalidateEverything(WidgetRef ref) {
  ref.invalidate(contactsProvider);
  ref.invalidate(debtsProvider);
  ref.invalidate(paymentsProvider);
  ref.invalidate(settingsProvider);
}

// ---------------------------------------------------------------------------
// Ledger search & filter — BF-OVW-03
// ---------------------------------------------------------------------------

/// What the user typed in the ledger's search box.
///
/// Deliberately **not** persisted, same as [ledgerFilterProvider] — `BR-35`. A
/// filtered book looks exactly like a book that lost data, and a user who opens
/// the app after two weeks to find 3 contacts instead of 40 draws the wrong
/// conclusion about the app, or about their own memory.
final ledgerSearchProvider = StateProvider<String>((ref) => '');

/// One row of the ledger list, with everything it needs already computed.
typedef LedgerRow = ({
  Contact contact,
  ContactTotals totals,
  int debtCount,

  /// Whether this contact has at least one overdue debt. Drives the `quá hạn`
  /// filter, and comes from `DebtCalc` — the screen never decides what "overdue"
  /// means (project rule 2).
  bool hasOverdue,

  /// At least one debt inside the due-soon window (`BR-37`).
  ///
  /// Independent of [hasOverdue], not an else-branch of it: `EC-10` — one person
  /// can have a late debt and a nearly-due one, and those are two separate jobs.
  bool hasDueSoon,
});

/// The ledger list after search and filter.
///
/// [total] is the count **before** filtering, and it is not decoration:
/// `AC-OVW-03-10`. Without it a 3-row list inside a 40-person book looks like a
/// 3-person book — the same misreading `BR-35` exists to prevent, just happening
/// during use instead of after a restart.
typedef LedgerView = ({
  /// The main list.
  List<LedgerRow> rows,

  /// Contacts whose whole book is finished ([DebtCalc.isContactDone]), folded
  /// under one counted row at the bottom — `BF-OVW-05`, `BR-47`. Always empty
  /// while a search is typed: someone searching a name is looking for *that
  /// person*, wherever their book stands.
  List<LedgerRow> settledRows,
  int total,

  /// Unchanged by folding. A collapsed group is not a filter, so it must not
  /// switch on the "showing N of M" line (`BF-OVW-05` REQ-10.1).
  bool filtering,
});

/// Builds the ledger list from the three caches, then narrows it.
///
/// Lives in a provider rather than in the screen's `build` so the acceptance
/// criteria can be tested without pumping a widget — every one of
/// `AC-OVW-03-01`..`-08` is a question about **which rows**, not about pixels.
final ledgerRowsProvider = Provider<AsyncValue<LedgerView>>((ref) {
  final contacts = ref.watch(contactsProvider);
  final debts = ref.watch(debtsProvider);
  final payments = ref.watch(paymentsProvider);
  // Watched, not read: `EC-09` — a debt due today becomes overdue **at
  // midnight**, and the `quá hạn` filter has to follow without a relaunch.
  final today = ref.watch(currentDateProvider);

  final pending = _pendingOrError<LedgerView>([contacts, debts, payments]);
  if (pending != null) return pending;

  final contactList = contacts.requireValue;
  final debtList = debts.requireValue;
  final paymentList = payments.requireValue;

  final query = ref.watch(ledgerSearchProvider);
  final filter = ref.watch(ledgerFilterProvider);

  final rows = <LedgerRow>[];
  final settledRows = <LedgerRow>[];
  final searching = !isBlankQuery(query);
  for (final contact in contactList) {
    // `EC-07` / `BR-36` — one shared matcher, so the ledger and the bank picker
    // cannot disagree about what "matches" means.
    if (!matchesAnySearch([contact.name, contact.phone], query)) continue;

    final theirDebts = debtList
        .where((d) => d.contactId == contact.id)
        .toList();
    final totals = DebtCalc.contactTotals(
      contact.id,
      debtList,
      paymentList,
      today: today,
    );
    final hasOverdue =
        DebtCalc.overdueCount(theirDebts, paymentList, today) > 0;
    final hasDueSoon =
        DebtCalc.dueSoonCount(theirDebts, paymentList, today) > 0;

    final keep = switch (filter) {
      LedgerFilter.all => true,
      // `BR-22` — a settled debt contributes nothing, so someone who has paid up
      // is not in either money filter. `EC-05`: an overpaid debt has a negative
      // remaining and does not put anyone in `phải thu` either.
      LedgerFilter.receivable => totals.receivable > 0,
      LedgerFilter.payable => totals.payable > 0,
      LedgerFilter.dueSoon => hasDueSoon,
      LedgerFilter.overdue => hasOverdue,
    };
    if (!keep) continue;

    final row = (
      contact: contact,
      totals: totals,
      debtCount: theirDebts.length,
      hasOverdue: hasOverdue,
      hasDueSoon: hasDueSoon,
    );
    // No branch per filter: every filter other than `all` has already dropped
    // settled contacts above, so for them this simply never fires and the group
    // stays empty (`AF-02`). Deciding by debt, not by `totals.net == 0`, is what
    // keeps a netted-to-zero contact in the main list (`REQ-2.2`).
    if (searching ||
        !DebtCalc.isContactDone(theirDebts, paymentList, today: today)) {
      rows.add(row);
    } else {
      settledRows.add(row);
    }
  }

  // Sorted by how much is at stake, largest first — the same order the list had
  // before this provider existed. `abs()` because a large debt matters whichever
  // direction it runs in (`BR-03`). [settledRows] is left in contact order: every
  // balance in it is zero, so sorting by amount would mean nothing.
  rows.sort((a, b) => b.totals.net.abs().compareTo(a.totals.net.abs()));

  return AsyncData((
    rows: rows,
    settledRows: settledRows,
    total: contactList.length,
    // Drives the difference between "nobody matches" and "the book is empty" —
    // `EC-01`, and the message the app got wrong twice before.
    filtering: !isBlankQuery(query) || filter != LedgerFilter.all,
  ));
});

/// Clears search and filter in one action — `AF-04`.
///
/// One call rather than two, because "show me everything again" is a single
/// intention and making it two taps invites leaving half of it on.
void clearLedgerView(WidgetRef ref) {
  ref.read(ledgerSearchProvider.notifier).state = '';
  ref.read(ledgerFilterProvider.notifier).state = LedgerFilter.all;
}

/// Opens Sổ nợ with [filter] already applied — `AF-02` / `AC-OVW-03-12`.
///
/// This is step 5 of `BF-OVW-01`'s main flow, which has been unimplemented since
/// v1.0 for want of a way to filter. A total you can read but not open is the
/// thing `BF-OVW-03` was written to fix: it tells the user there is something to
/// deal with and gives them no route to it.
///
/// Clears the search box on the way. Arriving with a stale query still in place
/// would narrow the list by something the user did not choose in this action, and
/// they would have no reason to suspect it.
void openLedgerFiltered(WidgetRef ref, LedgerFilter filter) {
  ref.read(ledgerSearchProvider.notifier).state = '';
  ref.read(ledgerFilterProvider.notifier).state = filter;
  // Index 1 is Sổ nợ — see the tab list in `app.dart`.
  ref.read(selectedTabProvider.notifier).state = 1;
}

// ---------------------------------------------------------------------------
// Reminders — BF-RMD-01
// ---------------------------------------------------------------------------

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

/// The reminders that **should** be pending right now.
///
/// Derived from the same three caches everything else reads, so it re-plans by
/// itself on every write. That is what makes `BR-40` fall out rather than being
/// remembered: settling a debt invalidates `paymentsProvider`, this list loses
/// two entries, and the sync that follows cancels them. `EC-06` — importing a
/// whole new book — is the same mechanism at a larger scale.
///
/// Empty when the switch is off, so "off" and "nothing to remind" take the same
/// path through the platform layer and there is only one way to end up with no
/// pending notifications.
final reminderPlanProvider = Provider<List<ReminderSlot>>((ref) {
  final settings = ref.watch(settingsProvider).valueOrNull;
  if (settings == null || !settings.remindersEnabled) return const [];

  final contacts = ref.watch(contactsProvider).valueOrNull;
  final debts = ref.watch(debtsProvider).valueOrNull;
  final payments = ref.watch(paymentsProvider).valueOrNull;
  // Loading is not "an empty book": planning against a half-loaded book would
  // schedule reminders computed as if nothing had been repaid.
  if (contacts == null || debts == null || payments == null) return const [];

  // Watched so the plan is redone after midnight. Without it, a debt whose
  // 7-days-before moment has just become reachable would stay unscheduled until
  // the next write.
  final today = ref.watch(currentDateProvider);

  return planReminders(
    debts: debts,
    payments: payments,
    contacts: contacts,
    // `planReminders` compares against a real instant, not just a date — it has
    // to know whether 08:00 today has passed (`AF-03`).
    now: DateTime.now().isAfter(today) ? DateTime.now() : today,
    currencySymbol: ref.watch(currencySymbolProvider),
  );
});
