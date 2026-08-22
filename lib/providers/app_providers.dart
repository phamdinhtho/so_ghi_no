import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/models/app_settings.dart';
import '../data/models/contact.dart';
import '../data/models/debt.dart';
import '../data/models/debt_direction.dart';
import '../data/models/payment.dart';
import '../data/repositories/contact_repository.dart';
import '../data/repositories/debt_repository.dart';
import '../data/repositories/payment_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../utils/debt_calc.dart';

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
  }) async {
    final created = await _repo.create(
      contactId: contactId,
      direction: direction,
      principal: principal,
      date: date,
      dueDate: dueDate,
      note: note,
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
  if (payments.hasError) return AsyncError(payments.error!, payments.stackTrace!);

  final debtList = debts.requireValue;
  final paymentList = payments.requireValue;

  return AsyncData((
    receivable: DebtCalc.totalReceivable(debtList, paymentList),
    payable: DebtCalc.totalPayable(debtList, paymentList),
    net: DebtCalc.netBalance(debtList, paymentList),
    overdueCount: DebtCalc.overdueCount(debtList, paymentList, today),
    // Every debt, settled included. The screen needs it to tell "no debts ever"
    // apart from "all debts settled" — two facts that must not share copy.
    debtCount: debtList.length,
  ));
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
enum LedgerFilter { all, receivable, payable, overdue }

final ledgerFilterProvider = StateProvider<LedgerFilter>(
  (ref) => LedgerFilter.all,
);
